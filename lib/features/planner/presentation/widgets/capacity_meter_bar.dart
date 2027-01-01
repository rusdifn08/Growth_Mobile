import 'package:flutter/material.dart';
import '../../domain/entities/planner_entities.dart';
import 'planner_theme.dart';

class CapacityMeterBar extends StatelessWidget {
  final CapacityMetrics metrics;
  final VoidCallback onAutoPlan;
  final VoidCallback onRollover;
  final bool isPlanning;

  const CapacityMeterBar({
    super.key,
    required this.metrics,
    required this.onAutoPlan,
    required this.onRollover,
    this.isPlanning = false,
  });

  @override
  Widget build(BuildContext context) {
    final pct = (metrics.utilizationRatio * 100).round();
    final Color barColor;
    final String badgeText;
    switch (metrics.status) {
      case 'OVERCOMMITTED':
        barColor = const Color(0xFFEF4444);
        badgeText = 'Overcommitted';
        break;
      case 'HIGH_LOAD':
        barColor = const Color(0xFFF59E0B);
        badgeText = 'High Load';
        break;
      default:
        barColor = const Color(0xFF10B981);
        badgeText = 'Balanced';
        break;
    }

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white, width: 1.5),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.speed_rounded, size: 18, color: barColor),
              const SizedBox(width: 6),
              Text(
                'Capacity $pct%',
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 13,
                  color: PlannerTheme.textDark,
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: barColor.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  badgeText,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: barColor,
                  ),
                ),
              ),
              const Spacer(),
              Text(
                '${PlannerTheme.formatMinutes(metrics.plannedMinutes)} / ${PlannerTheme.formatMinutes(metrics.effectiveAvailableMinutes)}',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: PlannerTheme.textMuted,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: metrics.utilizationRatio.clamp(0.0, 1.0),
              minHeight: 7,
              backgroundColor: const Color(0xFFE2E8F0),
              valueColor: AlwaysStoppedAnimation<Color>(barColor),
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              _ActionPill(
                icon: Icons.auto_awesome_rounded,
                label: isPlanning ? 'Planning...' : 'Auto-Plan Day',
                color: PlannerTheme.accent,
                onTap: isPlanning ? null : onAutoPlan,
              ),
              _ActionPill(
                icon: Icons.next_plan_rounded,
                label: metrics.status == 'OVERCOMMITTED'
                    ? 'Auto-Rebalance'
                    : 'Smart Rollover',
                color: metrics.status == 'OVERCOMMITTED'
                    ? const Color(0xFFEF4444)
                    : const Color(0xFF0EA5E9),
                onTap: onRollover,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ActionPill extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback? onTap;

  const _ActionPill({
    required this.icon,
    required this.label,
    required this.color,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: color.withValues(alpha: 0.12),
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 15, color: color),
              const SizedBox(width: 5),
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: color,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
