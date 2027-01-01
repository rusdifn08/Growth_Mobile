import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../domain/entities/planner_entities.dart';
import '../../domain/services/fractional_index.dart';
import '../../domain/services/local_rrule_expander.dart';
import '../providers/planner_providers.dart';
import '../widgets/item_detail_sheet.dart';
import '../widgets/planner_theme.dart';
import '../widgets/time_block_canvas/time_block_canvas.dart';

class CalendarWorkspacePage extends ConsumerWidget {
  const CalendarWorkspacePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final view = ref.watch(plannerWorkspaceViewProvider);
    final selectedDate = ref.watch(selectedPlannerDateProvider);
    final items = ref.watch(plannerItemsProvider).valueOrNull ?? const [];
    final projects = ref.watch(plannerProjectsProvider).valueOrNull ?? const [];
    final deps = ref.watch(plannerDependenciesProvider).valueOrNull ?? const [];
    final repo = ref.watch(plannerRepositoryProvider);
    final profile = ref.watch(plannerEnergyProfileProvider).valueOrNull ??
        EnergyProfile.defaultFor(repo.userId);

    return Column(
      children: [
        // 8-view segmented strip
        SizedBox(
          height: 44,
          child: ListView.separated(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            scrollDirection: Axis.horizontal,
            itemCount: PlannerWorkspaceView.values.length,
            separatorBuilder: (_, __) => const SizedBox(width: 6),
            itemBuilder: (_, idx) {
              final v = PlannerWorkspaceView.values[idx];
              final selected = v == view;
              return ChoiceChip(
                label: Text(
                  v.label,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: selected ? Colors.white : PlannerTheme.textDark,
                  ),
                ),
                selected: selected,
                selectedColor: PlannerTheme.accent,
                backgroundColor: Colors.white.withValues(alpha: 0.8),
                showCheckmark: false,
                onSelected: (_) => ref.read(plannerWorkspaceViewProvider.notifier).state = v,
              );
            },
          ),
        ),
        const SizedBox(height: 6),
        Expanded(
          child: switch (view) {
            PlannerWorkspaceView.day => _buildMultiDayView(context, ref, items, profile, selectedDate, 1),
            PlannerWorkspaceView.threeDay => _buildMultiDayView(context, ref, items, profile, selectedDate, 3),
            PlannerWorkspaceView.workWeek => _buildWeekView(context, ref, items, profile, selectedDate, 5),
            PlannerWorkspaceView.fullWeek => _buildWeekView(context, ref, items, profile, selectedDate, 7),
            PlannerWorkspaceView.month => _MonthGridView(items: items, selectedDate: selectedDate),
            PlannerWorkspaceView.agenda => _AgendaListView(items: items, selectedDate: selectedDate),
            PlannerWorkspaceView.kanban => _KanbanBoardView(items: items),
            PlannerWorkspaceView.timeline => _TimelineGanttView(
                items: items,
                projects: projects,
                deps: deps,
                anchorDate: selectedDate,
              ),
          },
        ),
      ],
    );
  }

  Widget _buildWeekView(
    BuildContext context,
    WidgetRef ref,
    List<PlannerItem> items,
    EnergyProfile profile,
    DateTime selectedDate,
    int daysCount,
  ) {
    final monday = selectedDate.subtract(Duration(days: selectedDate.weekday - 1));
    return _buildMultiDayView(context, ref, items, profile, monday, daysCount);
  }

  Widget _buildMultiDayView(
    BuildContext context,
    WidgetRef ref,
    List<PlannerItem> items,
    EnergyProfile profile,
    DateTime startDate,
    int daysCount,
  ) {
    if (daysCount == 1) {
      final start = DateTime(startDate.year, startDate.month, startDate.day);
      final end = start.add(const Duration(hours: 23, minutes: 59));
      final occ = LocalRRuleExpander.expandItemsInRange(items, start, end);
      return SingleChildScrollView(
        padding: const EdgeInsets.only(bottom: 90),
        child: TimeBlockCanvas(
          date: start,
          occurrences: occ,
          energyProfile: profile,
          onScheduleChanged: (item, s, e) => ref
              .read(plannerRepositoryProvider)
              .scheduleTimeBlock(item, start: s, end: e),
          onOccurrenceTap: (o) => ItemDetailSheet.show(context, o.item, occurrenceStart: o.start),
          onToggleDone: (i) => ref.read(plannerRepositoryProvider).toggleItemDone(i),
        ),
      );
    }

    final rangeStart = DateTime(startDate.year, startDate.month, startDate.day);
    final rangeEnd = rangeStart.add(Duration(days: daysCount)).subtract(const Duration(seconds: 1));
    final allOcc = LocalRRuleExpander.expandItemsInRange(items, rangeStart, rangeEnd);

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 100),
      scrollDirection: Axis.horizontal,
      itemCount: daysCount,
      separatorBuilder: (_, __) => const SizedBox(width: 12),
      itemBuilder: (_, idx) {
        final day = rangeStart.add(Duration(days: idx));
        final dayOcc = allOcc
            .where((o) => o.start.year == day.year && o.start.month == day.month && o.start.day == day.day)
            .toList();
        return Container(
          width: 220,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.85),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    DateFormat('EEE, d MMM').format(day),
                    style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
                  ),
                  const Spacer(),
                  Text(
                    '${dayOcc.length}',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: PlannerTheme.accent,
                    ),
                  ),
                ],
              ),
              const Divider(height: 16),
              Expanded(
                child: dayOcc.isEmpty
                    ? const Center(
                        child: Text(
                          'Kosong',
                          style: TextStyle(fontSize: 12, color: PlannerTheme.textMuted),
                        ),
                      )
                    : ListView.separated(
                        itemCount: dayOcc.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 8),
                        itemBuilder: (_, oi) {
                          final o = dayOcc[oi];
                          final c = PlannerTheme.energyColor(o.item.energyLevel);
                          return InkWell(
                            onTap: () => ItemDetailSheet.show(context, o.item, occurrenceStart: o.start),
                            borderRadius: BorderRadius.circular(12),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: Container(
                                decoration: BoxDecoration(
                                  color: c.withValues(alpha: 0.12),
                                ),
                                child: IntrinsicHeight(
                                  child: Row(
                                    crossAxisAlignment: CrossAxisAlignment.stretch,
                                    children: [
                                      Container(width: 3, color: c),
                                      Expanded(
                                        child: Padding(
                                          padding: const EdgeInsets.all(10),
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                o.item.title,
                                                maxLines: 2,
                                                overflow: TextOverflow.ellipsis,
                                                style: TextStyle(
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.w700,
                                                  decoration: o.item.isCompleted ? TextDecoration.lineThrough : null,
                                                ),
                                              ),
                                              const SizedBox(height: 4),
                                              Text(
                                                '${PlannerTheme.formatTime(o.start)}–${PlannerTheme.formatTime(o.end)}',
                                                style: const TextStyle(fontSize: 10.5, color: PlannerTheme.textMuted),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _MonthGridView extends ConsumerWidget {
  final List<PlannerItem> items;
  final DateTime selectedDate;

  const _MonthGridView({required this.items, required this.selectedDate});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final first = DateTime(selectedDate.year, selectedDate.month, 1);
    final daysInMonth = DateTime(selectedDate.year, selectedDate.month + 1, 0).day;
    final leadingBlanks = first.weekday - 1;
    final monthEnd = DateTime(selectedDate.year, selectedDate.month, daysInMonth, 23, 59, 59);
    final expanded = LocalRRuleExpander.expandItemsInRange(items, first, monthEnd);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 100),
      children: [
        Center(
          child: Text(
            DateFormat('MMMM yyyy').format(selectedDate),
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
          ),
        ),
        const SizedBox(height: 10),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 7,
            crossAxisSpacing: 6,
            mainAxisSpacing: 6,
            childAspectRatio: 0.9,
          ),
          itemCount: leadingBlanks + daysInMonth,
          itemBuilder: (_, idx) {
            if (idx < leadingBlanks) return const SizedBox.shrink();
            final dayNum = idx - leadingBlanks + 1;
            final day = DateTime(selectedDate.year, selectedDate.month, dayNum);
            final count = expanded
                .where((o) => o.start.year == day.year && o.start.month == day.month && o.start.day == day.day)
                .length;
            final isSelected = day.year == selectedDate.year &&
                day.month == selectedDate.month &&
                day.day == selectedDate.day;
            return InkWell(
              onTap: () {
                ref.read(selectedPlannerDateProvider.notifier).state = day;
                ref.read(plannerWorkspaceViewProvider.notifier).state = PlannerWorkspaceView.day;
              },
              borderRadius: BorderRadius.circular(12),
              child: Container(
                decoration: BoxDecoration(
                  color: isSelected
                      ? PlannerTheme.accent
                      : Colors.white.withValues(alpha: 0.85),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      '$dayNum',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: isSelected ? Colors.white : PlannerTheme.textDark,
                      ),
                    ),
                    if (count > 0)
                      Container(
                        margin: const EdgeInsets.only(top: 3),
                        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? Colors.white.withValues(alpha: 0.3)
                              : PlannerTheme.accentSoft,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          '$count',
                          style: TextStyle(
                            fontSize: 9,
                            fontWeight: FontWeight.w800,
                            color: isSelected ? Colors.white : PlannerTheme.accent,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}

class _AgendaListView extends ConsumerWidget {
  final List<PlannerItem> items;
  final DateTime selectedDate;

  const _AgendaListView({required this.items, required this.selectedDate});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final start = DateTime(selectedDate.year, selectedDate.month, selectedDate.day);
    final end = start.add(const Duration(days: 14));
    final occurrences = LocalRRuleExpander.expandItemsInRange(items, start, end);

    if (occurrences.isEmpty) {
      return const Center(
        child: Text(
          'Tidak ada agenda dalam 14 hari ke depan.',
          style: TextStyle(color: PlannerTheme.textMuted),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 100),
      itemCount: occurrences.length,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (_, idx) {
        final o = occurrences[idx];
        final c = PlannerTheme.energyColor(o.item.energyLevel);
        return ListTile(
          tileColor: Colors.white.withValues(alpha: 0.88),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          leading: IconButton(
            icon: Icon(
              o.item.isCompleted ? Icons.check_circle_rounded : Icons.radio_button_unchecked,
              color: c,
            ),
            onPressed: () => ref.read(plannerRepositoryProvider).toggleItemDone(o.item),
          ),
          title: Text(
            o.item.title,
            style: TextStyle(
              fontWeight: FontWeight.w700,
              decoration: o.item.isCompleted ? TextDecoration.lineThrough : null,
            ),
          ),
          subtitle: Text(
            '${DateFormat('EEE d MMM').format(o.start)} · ${PlannerTheme.formatTime(o.start)}–${PlannerTheme.formatTime(o.end)}'
            '${o.isVirtual ? ' · Recurring' : ''}',
          ),
          trailing: Text(
            PlannerTheme.priorityLabel(o.item.priority),
            style: TextStyle(
              fontWeight: FontWeight.w800,
              color: PlannerTheme.priorityColor(o.item.priority),
            ),
          ),
          onTap: () => ItemDetailSheet.show(context, o.item, occurrenceStart: o.start),
        );
      },
    );
  }
}

class _KanbanBoardView extends ConsumerWidget {
  final List<PlannerItem> items;

  const _KanbanBoardView({required this.items});

  static const _columns = ['INBOX', 'TODO', 'IN_PROGRESS', 'DONE'];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final topLevel = items.where((i) => !i.isSubtask && i.status != 'CANCELED').toList();

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 100),
      scrollDirection: Axis.horizontal,
      itemCount: _columns.length,
      separatorBuilder: (_, __) => const SizedBox(width: 12),
      itemBuilder: (_, idx) {
        final colStatus = _columns[idx];
        final colItems = topLevel.where((i) => i.status == colStatus).toList();
        final colColor = PlannerTheme.statusColor(colStatus);

        return DragTarget<PlannerItem>(
          onAcceptWithDetails: (details) {
            final newOrder = FractionalIndex.between(
              colItems.isEmpty ? null : colItems.last.sortOrder,
              null,
            );
            ref.read(plannerRepositoryProvider).moveKanbanItem(details.data, colStatus, newOrder);
          },
          builder: (_, __, ___) => Container(
            width: 245,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.85),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(color: colColor, shape: BoxShape.circle),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      PlannerTheme.statusLabel(colStatus),
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                    const Spacer(),
                    Text(
                      '${colItems.length}',
                      style: const TextStyle(fontSize: 12, color: PlannerTheme.textMuted),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Expanded(
                  child: ListView.separated(
                    itemCount: colItems.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (_, ci) {
                      final item = colItems[ci];
                      final tile = InkWell(
                        onTap: () => ItemDetailSheet.show(context, item),
                        borderRadius: BorderRadius.circular(14),
                        child: Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF8FAFC),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: Colors.grey.shade200),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item.title,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                              ),
                              const SizedBox(height: 6),
                              Row(
                                children: [
                                  Text(
                                    '${PlannerTheme.priorityLabel(item.priority)} · ${item.estimatedMinutes}m',
                                    style: const TextStyle(fontSize: 10.5, color: PlannerTheme.textMuted),
                                  ),
                                  const Spacer(),
                                  if (colStatus != 'DONE')
                                    GestureDetector(
                                      onTap: () {
                                        final nextIdx = (_columns.indexOf(colStatus) + 1).clamp(0, 3);
                                        ref.read(plannerRepositoryProvider).moveKanbanItem(
                                              item,
                                              _columns[nextIdx],
                                              item.sortOrder + 1000,
                                            );
                                      },
                                      child: Icon(Icons.arrow_forward_rounded, size: 16, color: colColor),
                                    ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      );
                      return LongPressDraggable<PlannerItem>(
                        data: item,
                        feedback: Material(
                          elevation: 6,
                          borderRadius: BorderRadius.circular(14),
                          child: SizedBox(width: 220, child: tile),
                        ),
                        childWhenDragging: Opacity(opacity: 0.35, child: tile),
                        child: tile,
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _TimelineGanttView extends StatelessWidget {
  final List<PlannerItem> items;
  final List<PlannerProject> projects;
  final List<PlannerDependency> deps;
  final DateTime anchorDate;

  const _TimelineGanttView({
    required this.items,
    required this.projects,
    required this.deps,
    required this.anchorDate,
  });

  @override
  Widget build(BuildContext context) {
    final scheduled = items.where((i) => !i.isSubtask && i.scheduledStart != null).toList()
      ..sort((a, b) => a.scheduledStart!.compareTo(b.scheduledStart!));

    if (scheduled.isEmpty) {
      return const Center(
        child: Text(
          'Belum ada item terjadwal untuk tampilan Timeline / Gantt.',
          style: TextStyle(color: PlannerTheme.textMuted),
        ),
      );
    }

    final windowStart = DateTime(anchorDate.year, anchorDate.month, anchorDate.day)
        .subtract(const Duration(days: 1));
    const totalDays = 14;
    const dayWidth = 48.0;
    final projectById = {for (final p in projects) p.id: p};

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 100),
      child: SizedBox(
        width: 170 + totalDays * dayWidth,
        child: Column(
          children: [
            Row(
              children: [
                const SizedBox(
                  width: 170,
                  child: Text('Task / Project', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12)),
                ),
                ...List.generate(totalDays, (d) {
                  final day = windowStart.add(Duration(days: d));
                  return SizedBox(
                    width: dayWidth,
                    child: Center(
                      child: Text(
                        '${day.day}/${day.month}',
                        style: const TextStyle(fontSize: 10, color: PlannerTheme.textMuted),
                      ),
                    ),
                  );
                }),
              ],
            ),
            const Divider(height: 12),
            Expanded(
              child: ListView.separated(
                itemCount: scheduled.length,
                separatorBuilder: (_, __) => const SizedBox(height: 8),
                itemBuilder: (_, idx) {
                  final item = scheduled[idx];
                  final s = item.scheduledStart!.toLocal();
                  final e = (item.scheduledEnd ?? s.add(Duration(minutes: item.estimatedMinutes))).toLocal();
                  final startOffsetDays = s.difference(windowStart).inHours / 24.0;
                  final spanDays = (e.difference(s).inHours / 24.0).clamp(0.45, totalDays.toDouble());
                  final proj = item.projectId != null ? projectById[item.projectId] : null;
                  final color = proj != null
                      ? PlannerTheme.parseHex(proj.colorHex)
                      : PlannerTheme.energyColor(item.energyLevel);
                  final hasDep = deps.any((d) => d.successorId == item.id || d.predecessorId == item.id);

                  return InkWell(
                    onTap: () => ItemDetailSheet.show(context, item),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 170,
                          child: Row(
                            children: [
                              if (hasDep)
                                const Padding(
                                  padding: EdgeInsets.only(right: 4),
                                  child: Icon(Icons.account_tree_rounded, size: 13, color: PlannerTheme.accent),
                                ),
                              Expanded(
                                child: Text(
                                  item.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                                ),
                              ),
                            ],
                          ),
                        ),
                        SizedBox(
                          width: totalDays * dayWidth,
                          height: 26,
                          child: Stack(
                            children: [
                              Positioned(
                                left: (startOffsetDays.clamp(0.0, totalDays - 0.45)) * dayWidth,
                                width: spanDays * dayWidth,
                                top: 3,
                                bottom: 3,
                                child: Container(
                                  decoration: BoxDecoration(
                                    color: color.withValues(alpha: 0.85),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
