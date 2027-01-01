import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../domain/entities/planner_entities.dart';
import '../planner_theme.dart';

/// 120Hz-ready Time-Blocking Canvas with:
/// - RepaintBoundary 1: Static hour grid & Energy Profile bands (CustomPainter)
/// - RepaintBoundary 2: Live current-time needle ticking every minute
/// - RepaintBoundary 3: Sweep-line O(n log n) MultiChildLayout for overlapping blocks
/// - DragTarget with 15-minute magnetic snapping & haptic feedback
/// - Bottom resize handle adjusting block duration in 15-minute steps
class TimeBlockCanvas extends StatefulWidget {
  final DateTime date;
  final List<CalendarOccurrence> occurrences;
  final EnergyProfile energyProfile;
  final void Function(PlannerItem item, DateTime start, DateTime end) onScheduleChanged;
  final void Function(CalendarOccurrence occ) onOccurrenceTap;
  final void Function(PlannerItem item) onToggleDone;
  final int startHour;
  final int endHour;
  final double pixelsPerHour;

  const TimeBlockCanvas({
    super.key,
    required this.date,
    required this.occurrences,
    required this.energyProfile,
    required this.onScheduleChanged,
    required this.onOccurrenceTap,
    required this.onToggleDone,
    this.startHour = 5,
    this.endHour = 23,
    this.pixelsPerHour = 68.0,
  });

  @override
  State<TimeBlockCanvas> createState() => _TimeBlockCanvasState();
}

class _TimeBlockCanvasState extends State<TimeBlockCanvas> {
  static const double _labelWidth = 54.0;
  Timer? _clockTimer;
  DateTime _now = DateTime.now();
  int? _hoverSnapMinute;
  int _lastHapticSnap = -1;

  double get _totalHeight => (widget.endHour - widget.startHour) * widget.pixelsPerHour;

  @override
  void initState() {
    super.initState();
    _clockTimer = Timer.periodic(const Duration(minutes: 1), (_) {
      if (mounted) {
        setState(() => _now = DateTime.now());
      }
    });
  }

  @override
  void dispose() {
    _clockTimer?.cancel();
    super.dispose();
  }

  int _dyToSnappedMinute(double localY) {
    final rawMin = widget.startHour * 60 + (localY / widget.pixelsPerHour) * 60.0;
    final snapped = (rawMin / 15.0).round() * 15;
    return snapped.clamp(widget.startHour * 60, (widget.endHour * 60) - 15);
  }

  bool get _isToday =>
      _now.year == widget.date.year &&
      _now.month == widget.date.month &&
      _now.day == widget.date.day;

  @override
  Widget build(BuildContext context) {
    final dayStart = DateTime(widget.date.year, widget.date.month, widget.date.day);
    final placed = _computeOverlapLayout(widget.occurrences, widget.startHour, widget.endHour);

    return DragTarget<PlannerItem>(
      onMove: (details) {
        final box = context.findRenderObject() as RenderBox?;
        if (box == null) return;
        final local = box.globalToLocal(details.offset);
        final snapped = _dyToSnappedMinute(local.dy);
        if (snapped != _lastHapticSnap) {
          _lastHapticSnap = snapped;
          HapticFeedback.selectionClick();
          setState(() => _hoverSnapMinute = snapped);
        }
      },
      onLeave: (_) => setState(() {
        _hoverSnapMinute = null;
        _lastHapticSnap = -1;
      }),
      onAcceptWithDetails: (details) {
        final box = context.findRenderObject() as RenderBox?;
        if (box == null) return;
        final local = box.globalToLocal(details.offset);
        final snapMin = _dyToSnappedMinute(local.dy);
        final start = dayStart.add(Duration(minutes: snapMin));
        final end = start.add(Duration(minutes: details.data.estimatedMinutes.clamp(15, 480)));
        setState(() {
          _hoverSnapMinute = null;
          _lastHapticSnap = -1;
        });
        HapticFeedback.mediumImpact();
        widget.onScheduleChanged(details.data, start, end);
      },
      builder: (context, candidateData, rejectedData) {
        return SizedBox(
          height: _totalHeight,
          child: Stack(
            children: [
              // Layer 1: Static Grid + Energy Bands
              Positioned.fill(
                child: RepaintBoundary(
                  child: CustomPaint(
                    painter: _HourGridPainter(
                      startHour: widget.startHour,
                      endHour: widget.endHour,
                      pixelsPerHour: widget.pixelsPerHour,
                      labelWidth: _labelWidth,
                      windows: widget.energyProfile.windows,
                    ),
                  ),
                ),
              ),

              // Layer 2: Drop snap guide
              if (_hoverSnapMinute != null)
                Positioned(
                  left: _labelWidth,
                  right: 8,
                  top: ((_hoverSnapMinute! - widget.startHour * 60) / 60.0) * widget.pixelsPerHour,
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: PlannerTheme.accent,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          PlannerTheme.formatTime(dayStart.add(Duration(minutes: _hoverSnapMinute!))),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      Expanded(
                        child: Container(height: 2, color: PlannerTheme.accent),
                      ),
                    ],
                  ),
                ),

              // Layer 3: Interactive Time-Blocks with sweep-line overlap layout
              Positioned(
                left: _labelWidth + 4,
                right: 8,
                top: 0,
                bottom: 0,
                child: RepaintBoundary(
                  child: CustomMultiChildLayout(
                    delegate: _TimeBlockLayoutDelegate(
                      placements: placed,
                      startHour: widget.startHour,
                      pixelsPerHour: widget.pixelsPerHour,
                    ),
                    children: placed.map((p) {
                      return LayoutId(
                        id: p.occurrence.instanceKey,
                        child: _TimeBlockCard(
                          occurrence: p.occurrence,
                          pixelsPerHour: widget.pixelsPerHour,
                          onTap: () => widget.onOccurrenceTap(p.occurrence),
                          onToggleDone: () => widget.onToggleDone(p.occurrence.item),
                          onResizeEnd: (deltaMinutes) {
                            final nextEnd = p.occurrence.end.add(Duration(minutes: deltaMinutes));
                            if (nextEnd.difference(p.occurrence.start).inMinutes >= 15) {
                              HapticFeedback.selectionClick();
                              widget.onScheduleChanged(
                                p.occurrence.item,
                                p.occurrence.start,
                                nextEnd,
                              );
                            }
                          },
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ),

              // Layer 4: Live Current-Time Needle
              if (_isToday &&
                  _now.hour >= widget.startHour &&
                  _now.hour < widget.endHour)
                Positioned(
                  left: _labelWidth - 6,
                  right: 4,
                  top: ((_now.hour * 60 + _now.minute - widget.startHour * 60) / 60.0) *
                      widget.pixelsPerHour,
                  child: RepaintBoundary(
                    child: IgnorePointer(
                      child: Row(
                        children: [
                          Container(
                            width: 10,
                            height: 10,
                            decoration: const BoxDecoration(
                              color: Color(0xFFEF4444),
                              shape: BoxShape.circle,
                            ),
                          ),
                          Expanded(
                            child: Container(height: 2, color: const Color(0xFFEF4444)),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _PlacedBlock {
  final CalendarOccurrence occurrence;
  final int startMin;
  final int endMin;
  final int column;
  final int totalColumns;

  const _PlacedBlock({
    required this.occurrence,
    required this.startMin,
    required this.endMin,
    required this.column,
    required this.totalColumns,
  });
}

/// Sweep-line O(n log n) column assignment for overlapping calendar blocks.
List<_PlacedBlock> _computeOverlapLayout(
  List<CalendarOccurrence> occurrences,
  int startHour,
  int endHour,
) {
  if (occurrences.isEmpty) return const [];
  final minBound = startHour * 60;
  final maxBound = endHour * 60;

  final sorted = occurrences
      .map((o) {
        final s = (o.start.hour * 60 + o.start.minute).clamp(minBound, maxBound - 15);
        final e = (o.end.hour * 60 + o.end.minute).clamp(s + 15, maxBound);
        return (occ: o, s: s, e: e);
      })
      .toList()
    ..sort((a, b) {
      final c = a.s.compareTo(b.s);
      return c != 0 ? c : b.e.compareTo(a.e);
    });

  final results = <_PlacedBlock>[];
  final cluster = <({CalendarOccurrence occ, int s, int e, int col})>[];
  int clusterMaxEnd = -1;

  void flushCluster() {
    if (cluster.isEmpty) return;
    final maxCols = cluster.fold<int>(0, (m, x) => math.max(m, x.col + 1));
    for (final c in cluster) {
      results.add(_PlacedBlock(
        occurrence: c.occ,
        startMin: c.s,
        endMin: c.e,
        column: c.col,
        totalColumns: maxCols,
      ));
    }
    cluster.clear();
  }

  final activeColEnds = <int>[];
  for (final item in sorted) {
    if (cluster.isNotEmpty && item.s >= clusterMaxEnd) {
      flushCluster();
      activeColEnds.clear();
      clusterMaxEnd = -1;
    }
    int assignedCol = activeColEnds.indexWhere((end) => end <= item.s);
    if (assignedCol < 0) {
      assignedCol = activeColEnds.length;
      activeColEnds.add(item.e);
    } else {
      activeColEnds[assignedCol] = item.e;
    }
    cluster.add((occ: item.occ, s: item.s, e: item.e, col: assignedCol));
    clusterMaxEnd = math.max(clusterMaxEnd, item.e);
  }
  flushCluster();
  return results;
}

class _TimeBlockLayoutDelegate extends MultiChildLayoutDelegate {
  final List<_PlacedBlock> placements;
  final int startHour;
  final double pixelsPerHour;

  _TimeBlockLayoutDelegate({
    required this.placements,
    required this.startHour,
    required this.pixelsPerHour,
  });

  @override
  void performLayout(Size size) {
    final baseMin = startHour * 60;
    for (final p in placements) {
      final colWidth = size.width / p.totalColumns;
      final top = ((p.startMin - baseMin) / 60.0) * pixelsPerHour;
      final height = math.max(28.0, ((p.endMin - p.startMin) / 60.0) * pixelsPerHour - 2.0);
      final left = p.column * colWidth + 2.0;
      final width = math.max(40.0, colWidth - 4.0);
      if (hasChild(p.occurrence.instanceKey)) {
        layoutChild(
          p.occurrence.instanceKey,
          BoxConstraints.tightFor(width: width, height: height),
        );
        positionChild(p.occurrence.instanceKey, Offset(left, top));
      }
    }
  }

  @override
  bool shouldRelayout(covariant _TimeBlockLayoutDelegate oldDelegate) {
    return oldDelegate.placements != placements ||
        oldDelegate.pixelsPerHour != pixelsPerHour ||
        oldDelegate.startHour != startHour;
  }
}

class _TimeBlockCard extends StatefulWidget {
  final CalendarOccurrence occurrence;
  final double pixelsPerHour;
  final VoidCallback onTap;
  final VoidCallback onToggleDone;
  final void Function(int deltaMinutes) onResizeEnd;

  const _TimeBlockCard({
    required this.occurrence,
    required this.pixelsPerHour,
    required this.onTap,
    required this.onToggleDone,
    required this.onResizeEnd,
  });

  @override
  State<_TimeBlockCard> createState() => _TimeBlockCardState();
}

class _TimeBlockCardState extends State<_TimeBlockCard> {
  double _resizeAccumPx = 0.0;

  @override
  Widget build(BuildContext context) {
    final item = widget.occurrence.item;
    final color = item.isHardBlock
        ? const Color(0xFF334155)
        : PlannerTheme.energyColor(item.energyLevel);
    final isDone = item.isCompleted;
    final progress = (item.metadata['subtask_progress'] as num?)?.toInt();

    final cardContent = Material(
      color: color.withValues(alpha: isDone ? 0.08 : 0.14),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: widget.onTap,
        borderRadius: BorderRadius.circular(14),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: color.withValues(alpha: 0.25)),
            ),
            child: Stack(
              children: [
                Positioned(
                  left: 0,
                  top: 0,
                  bottom: 0,
                  width: 4,
                  child: ColoredBox(color: color),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(10, 4, 8, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        GestureDetector(
                          onTap: widget.onToggleDone,
                          child: Icon(
                            isDone ? Icons.check_circle_rounded : Icons.radio_button_unchecked,
                            size: 14,
                            color: isDone ? PlannerTheme.statusColor('DONE') : color,
                          ),
                        ),
                        const SizedBox(width: 5),
                        Expanded(
                          child: Text(
                            item.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: PlannerTheme.textDark.withValues(alpha: isDone ? 0.5 : 1.0),
                              decoration: isDone ? TextDecoration.lineThrough : null,
                            ),
                          ),
                        ),
                        if (item.isHardBlock)
                          const Icon(Icons.lock_rounded, size: 12, color: Color(0xFF475569)),
                        if (item.isRecurring)
                          Padding(
                            padding: const EdgeInsets.only(left: 2),
                            child: Icon(Icons.repeat_rounded, size: 12, color: color),
                          ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${PlannerTheme.formatTime(widget.occurrence.start)}–${PlannerTheme.formatTime(widget.occurrence.end)}'
                      ' · ${PlannerTheme.priorityLabel(item.priority)}'
                      '${item.actualMinutes > 0 ? ' · ${item.actualMinutes}/${item.estimatedMinutes}m' : ''}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 10, color: PlannerTheme.textMuted),
                    ),
                    if (progress != null) ...[
                      const Spacer(),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(999),
                        child: LinearProgressIndicator(
                          value: (progress / 100.0).clamp(0.0, 1.0),
                          minHeight: 3,
                          backgroundColor: Colors.white.withValues(alpha: 0.6),
                          valueColor: AlwaysStoppedAnimation<Color>(color),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              // Bottom resize handle (15-min steps)
              if (!item.isHardBlock)
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  height: 10,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onVerticalDragStart: (_) => _resizeAccumPx = 0.0,
                    onVerticalDragUpdate: (details) {
                      _resizeAccumPx += details.delta.dy;
                    },
                    onVerticalDragEnd: (_) {
                      final rawMins = (_resizeAccumPx / widget.pixelsPerHour) * 60.0;
                      final snapped = (rawMins / 15.0).round() * 15;
                      if (snapped != 0) {
                        widget.onResizeEnd(snapped);
                      }
                      _resizeAccumPx = 0.0;
                    },
                    child: Center(
                      child: Container(
                        width: 24,
                        height: 3,
                        decoration: BoxDecoration(
                          color: color.withValues(alpha: 0.45),
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        ),
      ),
    );

    if (item.isHardBlock) return cardContent;

    return LongPressDraggable<PlannerItem>(
      data: item,
      feedback: Material(
        elevation: 6,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          width: 190,
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: color, width: 1.5),
          ),
          child: Text(
            item.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
          ),
        ),
      ),
      childWhenDragging: Opacity(opacity: 0.35, child: cardContent),
      child: cardContent,
    );
  }
}

class _HourGridPainter extends CustomPainter {
  final int startHour;
  final int endHour;
  final double pixelsPerHour;
  final double labelWidth;
  final List<EnergyWindow> windows;

  const _HourGridPainter({
    required this.startHour,
    required this.endHour,
    required this.pixelsPerHour,
    required this.labelWidth,
    required this.windows,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final baseMin = startHour * 60;
    final maxMin = endHour * 60;

    // Subtle energy window bands
    for (final w in windows) {
      final s = w.startMinute.clamp(baseMin, maxMin);
      final e = w.endMinute.clamp(baseMin, maxMin);
      if (e <= s) continue;
      final top = ((s - baseMin) / 60.0) * pixelsPerHour;
      final bottom = ((e - baseMin) / 60.0) * pixelsPerHour;
      final bandPaint = Paint()
        ..color = PlannerTheme.energyColor(w.energyLevel).withValues(alpha: 0.055);
      canvas.drawRect(
        Rect.fromLTRB(labelWidth, top, size.width, bottom),
        bandPaint,
      );
      final labelPainter = TextPainter(
        text: TextSpan(
          text: w.energyLevel,
          style: TextStyle(
            fontSize: 9,
            fontWeight: FontWeight.w800,
            color: PlannerTheme.energyColor(w.energyLevel).withValues(alpha: 0.55),
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      labelPainter.paint(canvas, Offset(size.width - labelPainter.width - 10, top + 4));
    }

    // Hour lines & labels
    final hourPaint = Paint()
      ..color = const Color(0xFFCBD5E1).withValues(alpha: 0.65)
      ..strokeWidth = 1.0;
    final halfPaint = Paint()
      ..color = const Color(0xFFE2E8F0).withValues(alpha: 0.6)
      ..strokeWidth = 0.7;

    for (int h = startHour; h <= endHour; h++) {
      final y = (h - startHour) * pixelsPerHour;
      canvas.drawLine(Offset(labelWidth, y), Offset(size.width, y), hourPaint);

      final tp = TextPainter(
        text: TextSpan(
          text: '${h.toString().padLeft(2, '0')}:00',
          style: const TextStyle(
            fontSize: 10.5,
            fontWeight: FontWeight.w600,
            color: PlannerTheme.textMuted,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(8, y - 6));

      if (h < endHour) {
        final halfY = y + pixelsPerHour / 2;
        canvas.drawLine(Offset(labelWidth, halfY), Offset(size.width, halfY), halfPaint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _HourGridPainter oldDelegate) {
    return oldDelegate.startHour != startHour ||
        oldDelegate.endHour != endHour ||
        oldDelegate.pixelsPerHour != pixelsPerHour ||
        oldDelegate.windows != windows;
  }
}
