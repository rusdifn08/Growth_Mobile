import 'package:flutter/material.dart';

class PlannerTheme {
  static const Color accent = Color(0xFF6B4EFF);
  static const Color accentSoft = Color(0xFFEDE9FE);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color textDark = Color(0xFF1E293B);
  static const Color textMuted = Color(0xFF64748B);

  static const LinearGradient backgroundGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0xFFFFF0E5),
      Color(0xFFF3E7FC),
      Color(0xFFEAF4FF),
    ],
  );

  static Color priorityColor(int priority) {
    switch (priority) {
      case 1:
        return const Color(0xFFEF4444);
      case 2:
        return const Color(0xFFF97316);
      case 3:
        return const Color(0xFF3B82F6);
      default:
        return const Color(0xFF94A3B8);
    }
  }

  static String priorityLabel(int priority) => 'P${priority.clamp(1, 4)}';

  static Color energyColor(String energy) {
    switch (energy.toUpperCase()) {
      case 'DEEP':
        return const Color(0xFF6B4EFF);
      case 'MEDIUM':
        return const Color(0xFF0EA5E9);
      case 'SHALLOW':
        return const Color(0xFF10B981);
      case 'ADMIN':
        return const Color(0xFFF59E0B);
      default:
        return const Color(0xFF64748B);
    }
  }

  static IconData energyIcon(String energy) {
    switch (energy.toUpperCase()) {
      case 'DEEP':
        return Icons.psychology_rounded;
      case 'MEDIUM':
        return Icons.bolt_rounded;
      case 'SHALLOW':
        return Icons.eco_rounded;
      case 'ADMIN':
        return Icons.inbox_rounded;
      default:
        return Icons.circle;
    }
  }

  static Color statusColor(String status) {
    switch (status.toUpperCase()) {
      case 'INBOX':
        return const Color(0xFF64748B);
      case 'TODO':
        return const Color(0xFF3B82F6);
      case 'IN_PROGRESS':
        return const Color(0xFFF59E0B);
      case 'DONE':
        return const Color(0xFF22C55E);
      case 'CANCELED':
        return const Color(0xFF94A3B8);
      default:
        return const Color(0xFF64748B);
    }
  }

  static String statusLabel(String status) {
    switch (status.toUpperCase()) {
      case 'INBOX':
        return 'Inbox';
      case 'TODO':
        return 'To Do';
      case 'IN_PROGRESS':
        return 'In Progress';
      case 'DONE':
        return 'Done';
      case 'CANCELED':
        return 'Canceled';
      default:
        return status;
    }
  }

  static Color parseHex(String? hex, {Color fallback = accent}) {
    if (hex == null || hex.trim().isEmpty) return fallback;
    final clean = hex.replaceAll('#', '').trim();
    if (clean.length == 6) {
      final val = int.tryParse('FF$clean', radix: 16);
      if (val != null) return Color(val);
    } else if (clean.length == 8) {
      final val = int.tryParse(clean, radix: 16);
      if (val != null) return Color(val);
    }
    return fallback;
  }

  static String formatTime(DateTime dt) =>
      '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';

  static String formatMinutes(int minutes) {
    if (minutes <= 0) return '0m';
    final h = minutes ~/ 60;
    final m = minutes % 60;
    if (h == 0) return '${m}m';
    if (m == 0) return '${h}h';
    return '${h}h ${m}m';
  }
}
