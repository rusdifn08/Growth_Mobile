enum NlpTokenType { date, time, duration, project, energy, priority, recurrence }

class NlpToken {
  final NlpTokenType type;
  final String raw;
  final String displayLabel;
  final int start;
  final int end;

  const NlpToken({
    required this.type,
    required this.raw,
    required this.displayLabel,
    required this.start,
    required this.end,
  });
}

class LocalParsedInput {
  final String rawInput;
  final String title;
  final DateTime? scheduledStart;
  final DateTime? scheduledEnd;
  final int estimatedMinutes;
  final String? projectTag;
  final List<String> tags;
  final String energyLevel;
  final int priority;
  final String? rrule;
  final List<NlpToken> tokens;

  const LocalParsedInput({
    required this.rawInput,
    required this.title,
    this.scheduledStart,
    this.scheduledEnd,
    this.estimatedMinutes = 30,
    this.projectTag,
    this.tags = const [],
    this.energyLevel = 'MEDIUM',
    this.priority = 2,
    this.rrule,
    this.tokens = const [],
  });
}

/// Instant local NLP parser supporting English & Indonesian task capture.
/// Example: "Finalisasi API Axum besok 09:00 90m #growth @deep !p1 every mon,wed"
class LocalNlpParser {
  static LocalParsedInput parse(String input, {DateTime? now}) {
    final refNow = now ?? DateTime.now();
    final today = DateTime(refNow.year, refNow.month, refNow.day);

    var working = input.trim();
    DateTime? targetDate;
    int? targetHour;
    int? targetMinute;
    int estimatedMinutes = 30;
    String? projectTag;
    final tags = <String>[];
    String energyLevel = 'MEDIUM';
    int priority = 2;
    String? rrule;
    final tokens = <NlpToken>[];

    // 1. Extract trailing recurrence (`every ...` / `setiap ...`)
    final lowerAll = working.toLowerCase();
    for (final kw in const ['every ', 'setiap ']) {
      final pos = lowerAll.indexOf(kw);
      if (pos >= 0) {
        final tail = working.substring(pos + kw.length).trim();
        final parsedRule = _parseRecurrence(tail);
        if (parsedRule != null) {
          rrule = parsedRule;
          tokens.add(NlpToken(
            type: NlpTokenType.recurrence,
            raw: working.substring(pos),
            displayLabel: _humanizeRrule(parsedRule),
            start: pos,
            end: working.length,
          ));
          working = working.substring(0, pos).trim();
          break;
        }
      }
    }

    // 2. Token scan
    final wordRegex = RegExp(r'\S+');
    final titleParts = <String>[];
    for (final match in wordRegex.allMatches(working)) {
      final token = match.group(0)!;
      final low = token.toLowerCase();

      final p = _parsePriority(low);
      if (p != null) {
        priority = p;
        tokens.add(NlpToken(
          type: NlpTokenType.priority,
          raw: token,
          displayLabel: 'P$p',
          start: match.start,
          end: match.end,
        ));
        continue;
      }

      final e = _parseEnergy(low);
      if (e != null) {
        energyLevel = e;
        tokens.add(NlpToken(
          type: NlpTokenType.energy,
          raw: token,
          displayLabel: '@$e',
          start: match.start,
          end: match.end,
        ));
        continue;
      }

      if (token.startsWith('#') && token.length > 1) {
        final proj = token.substring(1);
        projectTag ??= proj;
        tags.add(proj.toLowerCase());
        tokens.add(NlpToken(
          type: NlpTokenType.project,
          raw: token,
          displayLabel: '#$proj',
          start: match.start,
          end: match.end,
        ));
        continue;
      }

      final dur = _parseDuration(low);
      if (dur != null) {
        estimatedMinutes = dur;
        tokens.add(NlpToken(
          type: NlpTokenType.duration,
          raw: token,
          displayLabel: '${dur}m',
          start: match.start,
          end: match.end,
        ));
        continue;
      }

      final time = _parseTime(low);
      if (time != null) {
        targetHour = time.$1;
        targetMinute = time.$2;
        tokens.add(NlpToken(
          type: NlpTokenType.time,
          raw: token,
          displayLabel:
              '${time.$1.toString().padLeft(2, '0')}:${time.$2.toString().padLeft(2, '0')}',
          start: match.start,
          end: match.end,
        ));
        continue;
      }

      final date = _parseDateKeyword(low, today);
      if (date != null) {
        targetDate = date;
        tokens.add(NlpToken(
          type: NlpTokenType.date,
          raw: token,
          displayLabel:
              '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}',
          start: match.start,
          end: match.end,
        ));
        continue;
      }

      titleParts.add(token);
    }

    DateTime? scheduledStart;
    if (targetDate != null && targetHour != null) {
      scheduledStart = DateTime(
        targetDate.year,
        targetDate.month,
        targetDate.day,
        targetHour,
        targetMinute ?? 0,
      );
    } else if (targetDate != null) {
      scheduledStart = DateTime(targetDate.year, targetDate.month, targetDate.day, 9, 0);
    } else if (targetHour != null) {
      scheduledStart = DateTime(today.year, today.month, today.day, targetHour, targetMinute ?? 0);
    }

    final scheduledEnd = scheduledStart?.add(Duration(minutes: estimatedMinutes));
    final cleanTitle = titleParts.join(' ').trim();

    return LocalParsedInput(
      rawInput: input,
      title: cleanTitle.isEmpty ? input.trim() : cleanTitle,
      scheduledStart: scheduledStart,
      scheduledEnd: scheduledEnd,
      estimatedMinutes: estimatedMinutes,
      projectTag: projectTag,
      tags: tags,
      energyLevel: energyLevel,
      priority: priority,
      rrule: rrule,
      tokens: tokens,
    );
  }

  static int? _parsePriority(String low) {
    switch (low) {
      case '!p1':
      case '!critical':
      case '!urgent':
        return 1;
      case '!p2':
      case '!high':
        return 2;
      case '!p3':
      case '!med':
      case '!medium':
        return 3;
      case '!p4':
      case '!low':
        return 4;
      default:
        return null;
    }
  }

  static String? _parseEnergy(String low) {
    switch (low) {
      case '@deep':
      case '@focus':
        return 'DEEP';
      case '@medium':
      case '@med':
        return 'MEDIUM';
      case '@shallow':
      case '@light':
        return 'SHALLOW';
      case '@admin':
        return 'ADMIN';
      default:
        return null;
    }
  }

  static int? _parseDuration(String low) {
    final minMatch = RegExp(r'^(\d+)(min|m)$').firstMatch(low);
    if (minMatch != null) {
      final v = int.tryParse(minMatch.group(1)!);
      if (v != null && v >= 5 && v <= 720) return v;
    }
    final hrMatch = RegExp(r'^(\d+(?:\.\d+)?)(hr|jam|h|j)$').firstMatch(low);
    if (hrMatch != null) {
      final v = double.tryParse(hrMatch.group(1)!);
      if (v != null) {
        final mins = (v * 60).round();
        if (mins >= 5 && mins <= 720) return mins;
      }
    }
    return null;
  }

  static (int, int)? _parseTime(String low) {
    final colonMatch = RegExp(r'^(\d{1,2}):(\d{2})$').firstMatch(low);
    if (colonMatch != null) {
      final h = int.parse(colonMatch.group(1)!);
      final m = int.parse(colonMatch.group(2)!);
      if (h >= 0 && h < 24 && m >= 0 && m < 60) return (h, m);
    }
    final ampmMatch = RegExp(r'^(\d{1,2})(am|pm)$').firstMatch(low);
    if (ampmMatch != null) {
      final rawH = int.parse(ampmMatch.group(1)!);
      final suffix = ampmMatch.group(2)!;
      if (rawH >= 1 && rawH <= 12) {
        final h = suffix == 'am'
            ? (rawH == 12 ? 0 : rawH)
            : (rawH == 12 ? 12 : rawH + 12);
        return (h, 0);
      }
    }
    return null;
  }

  static DateTime? _parseDateKeyword(String low, DateTime today) {
    switch (low) {
      case 'today':
      case 'hariini':
        return today;
      case 'tomorrow':
      case 'besok':
        return today.add(const Duration(days: 1));
      case 'lusa':
        return today.add(const Duration(days: 2));
      case 'mon':
      case 'monday':
      case 'senin':
        return _nextWeekday(today, DateTime.monday);
      case 'tue':
      case 'tuesday':
      case 'selasa':
        return _nextWeekday(today, DateTime.tuesday);
      case 'wed':
      case 'wednesday':
      case 'rabu':
        return _nextWeekday(today, DateTime.wednesday);
      case 'thu':
      case 'thursday':
      case 'kamis':
        return _nextWeekday(today, DateTime.thursday);
      case 'fri':
      case 'friday':
      case 'jumat':
        return _nextWeekday(today, DateTime.friday);
      case 'sat':
      case 'saturday':
      case 'sabtu':
        return _nextWeekday(today, DateTime.saturday);
      case 'sun':
      case 'sunday':
      case 'minggu':
        return _nextWeekday(today, DateTime.sunday);
      default:
        return null;
    }
  }

  static DateTime _nextWeekday(DateTime today, int targetWeekday) {
    final diff = (targetWeekday - today.weekday) % 7;
    final days = diff <= 0 ? diff + 7 : diff;
    return today.add(Duration(days: days));
  }

  static String? _parseRecurrence(String tail) {
    final low = tail.toLowerCase();
    if (low.startsWith('day') || low.startsWith('hari') || low.startsWith('daily')) {
      return 'FREQ=DAILY';
    }
    if (low.startsWith('weekday') || low.startsWith('hari kerja')) {
      return 'FREQ=WEEKLY;BYDAY=MO,TU,WE,TH,FR';
    }
    if (low.startsWith('week') || low.startsWith('minggu')) {
      return 'FREQ=WEEKLY';
    }
    if (low.startsWith('month') || low.startsWith('bulan')) {
      return 'FREQ=MONTHLY';
    }
    final days = <String>[];
    for (final raw in low.split(RegExp(r'[,\s]+'))) {
      String? code;
      switch (raw) {
        case 'mon':
        case 'monday':
        case 'sen':
        case 'senin':
          code = 'MO';
          break;
        case 'tue':
        case 'tuesday':
        case 'sel':
        case 'selasa':
          code = 'TU';
          break;
        case 'wed':
        case 'wednesday':
        case 'rab':
        case 'rabu':
          code = 'WE';
          break;
        case 'thu':
        case 'thursday':
        case 'kam':
        case 'kamis':
          code = 'TH';
          break;
        case 'fri':
        case 'friday':
        case 'jum':
        case 'jumat':
          code = 'FR';
          break;
        case 'sat':
        case 'saturday':
        case 'sab':
        case 'sabtu':
          code = 'SA';
          break;
        case 'sun':
        case 'sunday':
        case 'min':
        case 'minggu':
          code = 'SU';
          break;
      }
      if (code != null && !days.contains(code)) days.add(code);
    }
    if (days.isNotEmpty) {
      return 'FREQ=WEEKLY;BYDAY=${days.join(',')}';
    }
    return null;
  }

  static String _humanizeRrule(String rrule) {
    if (rrule == 'FREQ=DAILY') return 'Daily';
    if (rrule == 'FREQ=WEEKLY;BYDAY=MO,TU,WE,TH,FR') return 'Weekdays';
    if (rrule.startsWith('FREQ=WEEKLY;BYDAY=')) {
      return 'Weekly (${rrule.split('BYDAY=').last})';
    }
    if (rrule == 'FREQ=WEEKLY') return 'Weekly';
    if (rrule == 'FREQ=MONTHLY') return 'Monthly';
    return rrule;
  }
}
