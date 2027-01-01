import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/planner_providers.dart';
import '../widgets/planner_theme.dart';

class AnalyticsDashboardPage extends ConsumerWidget {
  const AnalyticsDashboardPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summary = ref.watch(plannerAnalyticsProvider);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
      children: [
        // Top KPI Row
        Row(
          children: [
            Expanded(
              child: _kpiCard(
                'Focus Score',
                summary.focusScore.toStringAsFixed(0),
                Icons.bolt_rounded,
                PlannerTheme.accent,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _kpiCard(
                'Deep Work',
                '${(summary.deepWorkRatio * 100).round()}%',
                Icons.psychology_rounded,
                const Color(0xFF0EA5E9),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _kpiCard(
                'Accuracy',
                '${summary.estimationAccuracyPct.round()}%',
                Icons.track_changes_rounded,
                const Color(0xFF10B981),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),

        // Planned vs Actual Chart
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.92),
            borderRadius: BorderRadius.circular(22),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Planned vs Actual Time (7 Hari)',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 6),
              Text(
                'Planned ${PlannerTheme.formatMinutes(summary.plannedMinutes)} · Actual ${PlannerTheme.formatMinutes(summary.actualMinutes)}',
                style: const TextStyle(fontSize: 12, color: PlannerTheme.textMuted),
              ),
              const SizedBox(height: 14),
              SizedBox(
                height: 120,
                child: CustomPaint(
                  size: const Size(double.infinity, 120),
                  painter: _PlannedActualBarPainter(
                    planned: summary.plannedMinutes.toDouble(),
                    actual: summary.actualMinutes.toDouble(),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Energy Distribution Breakdown
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.92),
            borderRadius: BorderRadius.circular(22),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Distribusi Energi Mingguan',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 12),
              ...summary.energyBreakdownMinutes.entries.map((entry) {
                final total = summary.energyBreakdownMinutes.values.fold<int>(0, (a, b) => a + b);
                final ratio = total > 0 ? entry.value / total : 0.0;
                final color = PlannerTheme.energyColor(entry.key);
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Text(entry.key, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12)),
                          const Spacer(),
                          Text(
                            '${PlannerTheme.formatMinutes(entry.value)} (${(ratio * 100).round()}%)',
                            style: const TextStyle(fontSize: 11.5, color: PlannerTheme.textMuted),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(999),
                        child: LinearProgressIndicator(
                          value: ratio.clamp(0.0, 1.0),
                          minHeight: 7,
                          backgroundColor: const Color(0xFFE2E8F0),
                          valueColor: AlwaysStoppedAnimation<Color>(color),
                        ),
                      ),
                    ],
                  ),
                );
              }),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Goal Contributions
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.92),
            borderRadius: BorderRadius.circular(22),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Kontribusi ke Goal / OKR',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 10),
              if (summary.goalContributions.isEmpty)
                const Text(
                  'Tautkan tugas ke Goal agar kontribusi waktu terlihat di sini.',
                  style: TextStyle(fontSize: 12, color: PlannerTheme.textMuted),
                )
              else
                ...summary.goalContributions.map((gc) => Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        children: [
                          Container(
                            width: 10,
                            height: 10,
                            decoration: BoxDecoration(
                              color: PlannerTheme.parseHex(gc.colorHex),
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              gc.title,
                              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                            ),
                          ),
                          Text(
                            '${gc.completedCount}/${gc.totalCount} · ${PlannerTheme.formatMinutes(gc.plannedMinutes)}',
                            style: const TextStyle(fontSize: 11.5, color: PlannerTheme.textMuted),
                          ),
                        ],
                      ),
                    )),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Two-Way External Calendar Sync Panel
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.92),
            borderRadius: BorderRadius.circular(22),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Two-Way Calendar Sync',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 8),
              ...['GOOGLE', 'OUTLOOK', 'APPLE'].map((provider) {
                return ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(
                    provider == 'GOOGLE'
                        ? Icons.calendar_today_rounded
                        : (provider == 'OUTLOOK' ? Icons.mail_outline_rounded : Icons.event_note_rounded),
                    color: PlannerTheme.accent,
                  ),
                  title: Text('$provider Calendar'),
                  trailing: OutlinedButton(
                    child: const Text('Connect'),
                    onPressed: () async {
                      final res = await ref
                          .read(plannerRepositoryProvider)
                          .connectExternalCalendar(provider);
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(res.message)),
                        );
                      }
                    },
                  ),
                );
              }),
            ],
          ),
        ),
      ],
    );
  }

  Widget _kpiCard(String label, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 18),
          const SizedBox(height: 6),
          Text(
            value,
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: color),
          ),
          Text(label, style: const TextStyle(fontSize: 10.5, color: PlannerTheme.textMuted)),
        ],
      ),
    );
  }
}

class _PlannedActualBarPainter extends CustomPainter {
  final double planned;
  final double actual;

  const _PlannedActualBarPainter({required this.planned, required this.actual});

  @override
  void paint(Canvas canvas, Size size) {
    final maxVal = math.max(60.0, math.max(planned, actual));
    const barHeight = 26.0;

    // Planned
    final plannedWidth = (planned / maxVal) * (size.width - 70);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(64, 18, math.max(8, plannedWidth), barHeight),
        const Radius.circular(8),
      ),
      Paint()..color = PlannerTheme.accent,
    );
    _drawLabel(canvas, 'Planned', const Offset(0, 23));

    // Actual
    final actualWidth = (actual / maxVal) * (size.width - 70);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(64, 62, math.max(8, actualWidth), barHeight),
        const Radius.circular(8),
      ),
      Paint()..color = const Color(0xFF10B981),
    );
    _drawLabel(canvas, 'Actual', const Offset(0, 67));
  }

  void _drawLabel(Canvas canvas, String text, Offset offset) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: const TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
          color: PlannerTheme.textDark,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, offset);
  }

  @override
  bool shouldRepaint(covariant _PlannedActualBarPainter oldDelegate) {
    return oldDelegate.planned != planned || oldDelegate.actual != actual;
  }
}
