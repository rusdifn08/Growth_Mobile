import '../entities/planner_entities.dart';

/// RFC 5545 virtual recurrence expander for local-first zero-latency calendar rendering.
/// Supports DAILY, WEEKLY, MONTHLY, YEARLY, INTERVAL, COUNT, UNTIL, BYDAY (incl. -1FR), BYMONTHDAY.
class LocalRRuleExpander {
  static List<CalendarOccurrence> expandItemsInRange(
    List<PlannerItem> items,
    DateTime rangeStart,
    DateTime rangeEnd,
  ) {
    // Collect overridden or canceled occurrence keys per master
    final excludedByMaster = <String, Set<String>>{};
    for (final item in items) {
      if (item.deletedAt != null) continue;
      if (item.recurrenceMasterId != null && item.originalOccurrenceAt != null) {
        final key = _dayMinuteKey(item.originalOccurrenceAt!.toLocal());
        excludedByMaster.putIfAbsent(item.recurrenceMasterId!, () => {}).add(key);
      }
    }

    final result = <CalendarOccurrence>[];
    for (final item in items) {
      if (item.deletedAt != null || item.status == 'CANCELED') continue;
      if (item.scheduledStart == null) continue;

      final start = item.scheduledStart!.toLocal();
      final duration = item.scheduledEnd != null
          ? item.scheduledEnd!.toLocal().difference(start)
          : Duration(minutes: item.estimatedMinutes.clamp(15, 720));
      final safeDuration = duration.inMinutes < 15 ? const Duration(minutes: 15) : duration;

      if (item.isRecurring) {
        final excluded = excludedByMaster[item.id] ?? const <String>{};
        final starts = expandRule(
          rrule: item.rrule!,
          dtstart: start,
          rangeStart: rangeStart,
          rangeEnd: rangeEnd,
          excludedKeys: excluded,
        );
        for (final occStart in starts) {
          final isOriginal = occStart.isAtSameMomentAs(start);
          result.add(CalendarOccurrence(
            instanceKey: '${item.id}:${occStart.millisecondsSinceEpoch}',
            item: item,
            start: occStart,
            end: occStart.add(safeDuration),
            isVirtual: !isOriginal,
          ));
        }
      } else {
        final end = start.add(safeDuration);
        if (!end.isBefore(rangeStart) && !start.isAfter(rangeEnd)) {
          result.add(CalendarOccurrence(
            instanceKey: item.id,
            item: item,
            start: start,
            end: end,
            isVirtual: false,
          ));
        }
      }
    }

    result.sort((a, b) => a.start.compareTo(b.start));
    return result;
  }

  static List<DateTime> expandRule({
    required String rrule,
    required DateTime dtstart,
    required DateTime rangeStart,
    required DateTime rangeEnd,
    Set<String> excludedKeys = const {},
  }) {
    final cleaned = rrule.trim().replaceFirst(RegExp(r'^RRULE:', caseSensitive: false), '');
    String? freq;
    int interval = 1;
    int? count;
    DateTime? until;
    final byDay = <(int?, int)>[]; // (ordinal, DateTime.weekday)
    final byMonthDay = <int>[];

    for (final segment in cleaned.split(';')) {
      final idx = segment.indexOf('=');
      if (idx <= 0) continue;
      final k = segment.substring(0, idx).trim().toUpperCase();
      final v = segment.substring(idx + 1).trim();
      switch (k) {
        case 'FREQ':
          freq = v.toUpperCase();
          break;
        case 'INTERVAL':
          interval = (int.tryParse(v) ?? 1).clamp(1, 365);
          break;
        case 'COUNT':
          count = int.tryParse(v);
          break;
        case 'UNTIL':
          until = _parseUntil(v);
          break;
        case 'BYDAY':
          for (final tok in v.split(',')) {
            final parsed = _parseByDay(tok.trim());
            if (parsed != null) byDay.add(parsed);
          }
          break;
        case 'BYMONTHDAY':
          for (final tok in v.split(',')) {
            final d = int.tryParse(tok.trim());
            if (d != null && d != 0 && d >= -31 && d <= 31) byMonthDay.add(d);
          }
          break;
      }
    }

    if (freq == null || rangeEnd.isBefore(rangeStart) || rangeEnd.isBefore(dtstart)) {
      return const [];
    }

    final maxDate = until != null && until.isBefore(rangeEnd) ? until : rangeEnd;
    final results = <DateTime>[];
    int totalEmitted = 0;

    if (freq == 'DAILY') {
      var cursor = DateTime(dtstart.year, dtstart.month, dtstart.day, dtstart.hour, dtstart.minute);
      for (int i = 0; i < 1500 && !cursor.isAfter(maxDate); i++) {
        final matchDay = byDay.isEmpty || byDay.any((r) => r.$2 == cursor.weekday);
        if (matchDay) {
          totalEmitted++;
          if (!cursor.isBefore(rangeStart) &&
              !cursor.isAfter(rangeEnd) &&
              !excludedKeys.contains(_dayMinuteKey(cursor))) {
            results.add(cursor);
          }
          if (count != null && totalEmitted >= count) break;
        }
        cursor = cursor.add(Duration(days: interval));
      }
    } else if (freq == 'WEEKLY') {
      final days = byDay.isEmpty ? [dtstart.weekday] : byDay.map((r) => r.$2).toSet().toList()..sort();
      final monday = DateTime(dtstart.year, dtstart.month, dtstart.day)
          .subtract(Duration(days: dtstart.weekday - 1));
      for (int w = 0; w < 500; w++) {
        final weekBase = monday.add(Duration(days: w * 7 * interval));
        if (weekBase.isAfter(maxDate)) break;
        for (final wd in days) {
          final candDate = weekBase.add(Duration(days: wd - 1));
          final cand = DateTime(candDate.year, candDate.month, candDate.day, dtstart.hour, dtstart.minute);
          if (cand.isBefore(dtstart)) continue;
          if (cand.isAfter(maxDate)) return results;
          totalEmitted++;
          if (!cand.isBefore(rangeStart) &&
              !cand.isAfter(rangeEnd) &&
              !excludedKeys.contains(_dayMinuteKey(cand))) {
            results.add(cand);
          }
          if (count != null && totalEmitted >= count) return results;
        }
      }
    } else if (freq == 'MONTHLY') {
      int year = dtstart.year;
      int month = dtstart.month;
      for (int i = 0; i < 240; i++) {
        final first = DateTime(year, month, 1);
        if (first.isAfter(maxDate)) break;
        final candidates = _monthlyDates(year, month, dtstart.day, byDay, byMonthDay);
        for (final d in candidates) {
          final cand = DateTime(d.year, d.month, d.day, dtstart.hour, dtstart.minute);
          if (cand.isBefore(dtstart)) continue;
          if (cand.isAfter(maxDate)) return results;
          totalEmitted++;
          if (!cand.isBefore(rangeStart) &&
              !cand.isAfter(rangeEnd) &&
              !excludedKeys.contains(_dayMinuteKey(cand))) {
            results.add(cand);
          }
          if (count != null && totalEmitted >= count) return results;
        }
        final totalMonths = year * 12 + (month - 1) + interval;
        year = totalMonths ~/ 12;
        month = (totalMonths % 12) + 1;
      }
    } else if (freq == 'YEARLY') {
      int year = dtstart.year;
      for (int i = 0; i < 50; i++) {
        final lastDay = DateTime(year, dtstart.month + 1, 0).day;
        if (dtstart.day <= lastDay) {
          final cand = DateTime(year, dtstart.month, dtstart.day, dtstart.hour, dtstart.minute);
          if (cand.isAfter(maxDate)) break;
          if (!cand.isBefore(dtstart)) {
            totalEmitted++;
            if (!cand.isBefore(rangeStart) &&
                !cand.isAfter(rangeEnd) &&
                !excludedKeys.contains(_dayMinuteKey(cand))) {
              results.add(cand);
            }
            if (count != null && totalEmitted >= count) break;
          }
        }
        year += interval;
      }
    }

    return results;
  }

  static String formatUntilDate(DateTime date) {
    final u = date.toUtc();
    return '${u.year.toString().padLeft(4, '0')}'
        '${u.month.toString().padLeft(2, '0')}'
        '${u.day.toString().padLeft(2, '0')}T235959Z';
  }

  static String _dayMinuteKey(DateTime d) =>
      '${d.year}-${d.month}-${d.day}-${d.hour}-${d.minute}';

  static List<DateTime> _monthlyDates(
    int year,
    int month,
    int defaultDay,
    List<(int?, int)> byDay,
    List<int> byMonthDay,
  ) {
    final lastDay = DateTime(year, month + 1, 0).day;
    final out = <DateTime>[];
    if (byDay.isNotEmpty) {
      for (final rule in byDay) {
        final matching = <DateTime>[];
        for (int day = 1; day <= lastDay; day++) {
          final d = DateTime(year, month, day);
          if (d.weekday == rule.$2) matching.add(d);
        }
        final ord = rule.$1;
        if (ord == null) {
          out.addAll(matching);
        } else if (ord > 0 && ord <= matching.length) {
          out.add(matching[ord - 1]);
        } else if (ord < 0 && -ord <= matching.length) {
          out.add(matching[matching.length + ord]);
        }
      }
    } else if (byMonthDay.isNotEmpty) {
      for (final md in byMonthDay) {
        final resolved = md > 0 ? md : lastDay + md + 1;
        if (resolved >= 1 && resolved <= lastDay) out.add(DateTime(year, month, resolved));
      }
    } else if (defaultDay <= lastDay) {
      out.add(DateTime(year, month, defaultDay));
    }
    out.sort();
    return out;
  }

  static (int?, int)? _parseByDay(String token) {
    final up = token.toUpperCase();
    if (up.length < 2) return null;
    final ordStr = up.substring(0, up.length - 2);
    final wdStr = up.substring(up.length - 2);
    final ord = ordStr.isEmpty ? null : int.tryParse(ordStr);
    const map = {
      'MO': DateTime.monday,
      'TU': DateTime.tuesday,
      'WE': DateTime.wednesday,
      'TH': DateTime.thursday,
      'FR': DateTime.friday,
      'SA': DateTime.saturday,
      'SU': DateTime.sunday,
    };
    final wd = map[wdStr];
    if (wd == null) return null;
    return (ord, wd);
  }

  static DateTime? _parseUntil(String v) {
    final direct = DateTime.tryParse(v);
    if (direct != null) return direct.toLocal();
    final compact = RegExp(r'^(\d{4})(\d{2})(\d{2})(?:T(\d{2})(\d{2})(\d{2})Z?)?$').firstMatch(v);
    if (compact != null) {
      return DateTime(
        int.parse(compact.group(1)!),
        int.parse(compact.group(2)!),
        int.parse(compact.group(3)!),
        int.parse(compact.group(4) ?? '23'),
        int.parse(compact.group(5) ?? '59'),
        int.parse(compact.group(6) ?? '59'),
      );
    }
    return null;
  }
}
