import 'dart:collection';
import 'dart:math' as math;
import '../entities/planner_entities.dart';

class _FreeSlot {
  final int startMin;
  final int endMin;
  final String energyLevel;

  _FreeSlot(this.startMin, this.endMin, this.energyLevel);
}

/// Offline Dart mirror of the Rust Axum planner domain algorithms:
/// Priority Scoring, Burnout Capacity Guard, Kahn DAG Cycle Detection,
/// Constraint-Based Auto-Scheduler, Smart Rollover, and Executive Analytics.
class LocalPlannerEngine {
  static double urgencyScore(double hoursUntilDue) {
    return 10.0 / (1.0 + math.exp(0.25 * (hoursUntilDue - 24.0)));
  }

  static double priorityScore({
    required PlannerItem item,
    required DateTime now,
    bool isMit = false,
    int blockedDownstreamCount = 0,
  }) {
    final u = item.dueAt != null
        ? urgencyScore(item.dueAt!.difference(now).inMinutes / 60.0)
        : 2.0;
    final pVal = switch (item.priority) {
      1 => 10.0,
      2 => 7.5,
      3 => 5.0,
      _ => 2.5,
    };
    final m = (pVal + item.impactScore.clamp(1, 10)) / 2.0;
    final g = isMit ? 10.0 : (item.goalId != null ? 5.0 : 0.0);
    final d = (blockedDownstreamCount * 3.0).clamp(0.0, 10.0);
    return ((0.35 * u + 0.30 * m + 0.20 * g + 0.15 * d) * 100).round() / 100.0;
  }

  static CapacityMetrics capacityUtilization({
    required int plannedMinutes,
    required int availableMinutes,
    required int bufferMinutes,
  }) {
    final effective = math.max(1, availableMinutes - bufferMinutes);
    final ratio = math.max(0, plannedMinutes) / effective;
    final status = ratio > 1.0
        ? 'OVERCOMMITTED'
        : (ratio > 0.85 ? 'HIGH_LOAD' : 'OPTIMAL');
    return CapacityMetrics(
      plannedMinutes: math.max(0, plannedMinutes),
      availableMinutes: math.max(0, availableMinutes),
      bufferMinutes: math.max(0, bufferMinutes),
      effectiveAvailableMinutes: effective,
      utilizationRatio: (ratio * 1000).round() / 1000.0,
      status: status,
    );
  }

  static bool wouldCreateCycle(
    List<PlannerDependency> existingDeps,
    String predecessorId,
    String successorId,
  ) {
    if (predecessorId == successorId) return true;
    final adj = <String, List<String>>{};
    for (final dep in existingDeps) {
      if (dep.deletedAt != null) continue;
      adj.putIfAbsent(dep.predecessorId, () => []).add(dep.successorId);
    }
    final visited = <String>{successorId};
    final queue = Queue<String>()..add(successorId);
    while (queue.isNotEmpty) {
      final curr = queue.removeFirst();
      if (curr == predecessorId) return true;
      for (final next in adj[curr] ?? const <String>[]) {
        if (visited.add(next)) queue.add(next);
      }
    }
    return false;
  }

  static Map<String, int> downstreamBlockingCounts(List<PlannerDependency> deps) {
    final adj = <String, List<String>>{};
    final nodes = <String>{};
    for (final d in deps) {
      if (d.deletedAt != null) continue;
      adj.putIfAbsent(d.predecessorId, () => []).add(d.successorId);
      nodes.add(d.predecessorId);
    }
    final counts = <String, int>{};
    for (final node in nodes) {
      final visited = <String>{};
      final queue = Queue<String>()..add(node);
      while (queue.isNotEmpty) {
        final curr = queue.removeFirst();
        for (final n in adj[curr] ?? const <String>[]) {
          if (n != node && visited.add(n)) queue.add(n);
        }
      }
      counts[node] = visited.length;
    }
    return counts;
  }

  static AutoPlanProposal autoPlanDay({
    required DateTime date,
    required DateTime now,
    required List<PlannerItem> items,
    required List<PlannerDependency> deps,
    required Set<String> mitIds,
    required EnergyProfile profile,
  }) {
    final dayStart = DateTime(date.year, date.month, date.day);
    final dayEnd = dayStart.add(const Duration(days: 1));

    final blocked = <(int, int)>[];
    int hardMinutes = 0;

    for (final item in items) {
      if (item.deletedAt != null || item.status == 'DONE' || item.status == 'CANCELED') {
        continue;
      }
      if (!item.isHardBlock || item.scheduledStart == null || item.scheduledEnd == null) {
        continue;
      }
      final s = item.scheduledStart!.toLocal();
      final e = item.scheduledEnd!.toLocal();
      if (e.isAfter(dayStart) && s.isBefore(dayEnd)) {
        final sMin = math.max(0, s.difference(dayStart).inMinutes);
        final eMin = math.min(24 * 60, e.difference(dayStart).inMinutes);
        if (eMin > sMin) {
          hardMinutes += eMin - sMin;
          final buf = math.max(0, profile.bufferMinutes);
          blocked.add((
            math.max(profile.workStartMinute, sMin - buf),
            math.min(profile.workEndMinute, eMin + buf),
          ));
        }
      }
    }

    var freeSlots = _computeFreeSlots(profile, blocked);
    final candidates = items
        .where((i) =>
            i.deletedAt == null &&
            !i.isHardBlock &&
            !i.isSubtask &&
            i.itemType != 'MILESTONE' &&
            (i.status == 'INBOX' || i.status == 'TODO' || i.status == 'IN_PROGRESS'))
        .toList();

    final blockedCounts = downstreamBlockingCounts(deps);
    final scores = <String, double>{
      for (final c in candidates)
        c.id: priorityScore(
          item: c,
          now: now,
          isMit: mitIds.contains(c.id),
          blockedDownstreamCount: blockedCounts[c.id] ?? 0,
        ),
    };

    candidates.sort((a, b) => (scores[b.id] ?? 0).compareTo(scores[a.id] ?? 0));

    final candidateIds = candidates.map((c) => c.id).toSet();
    final predMap = <String, List<String>>{};
    for (final d in deps) {
      if (d.deletedAt != null) continue;
      if (candidateIds.contains(d.predecessorId) && candidateIds.contains(d.successorId)) {
        predMap.putIfAbsent(d.successorId, () => []).add(d.predecessorId);
      }
    }

    final placements = <ScheduledPlacement>[];
    final unscheduled = <String>[];
    final endTimes = <String, int>{};
    int placedMinutes = 0;

    final remaining = List<PlannerItem>.from(candidates);
    int safety = 0;
    while (remaining.isNotEmpty && safety < 200) {
      safety++;
      final idx = remaining.indexWhere((item) {
        final preds = predMap[item.id];
        if (preds == null) return true;
        return preds.every((p) => endTimes.containsKey(p) || unscheduled.contains(p));
      });
      final item = remaining.removeAt(idx >= 0 ? idx : 0);
      final preds = predMap[item.id] ?? const <String>[];
      int earliest = profile.workStartMinute;
      for (final p in preds) {
        final pe = endTimes[p];
        if (pe != null && pe > earliest) earliest = pe;
      }

      final est = math.max(15, item.estimatedMinutes);
      final chunks = (profile.allowAutoSplit && est > 90) ? _splitChunks(est) : [est];
      final tempSlots = List<_FreeSlot>.from(freeSlots);
      final itemPlacements = <ScheduledPlacement>[];
      int cursor = earliest;
      bool allFit = true;

      for (int cIdx = 0; cIdx < chunks.length; cIdx++) {
        final len = chunks[cIdx];
        final alloc = _allocate(tempSlots, len, item.energyLevel, cursor);
        if (alloc == null) {
          allFit = false;
          break;
        }
        itemPlacements.add(ScheduledPlacement(
          itemId: item.id,
          title: item.title,
          energyLevel: item.energyLevel,
          priorityScore: scores[item.id] ?? 0.0,
          scheduledStart: dayStart.add(Duration(minutes: alloc.$1)),
          scheduledEnd: dayStart.add(Duration(minutes: alloc.$2)),
          chunkIndex: cIdx,
          chunkCount: chunks.length,
          matchedEnergyWindow: alloc.$3,
        ));
        cursor = cIdx + 1 < chunks.length ? alloc.$2 + 10 : alloc.$2;
      }

      if (allFit) {
        freeSlots = tempSlots;
        endTimes[item.id] = itemPlacements.last.scheduledEnd.difference(dayStart).inMinutes;
        placedMinutes += chunks.fold<int>(0, (s, v) => s + v);
        placements.addAll(itemPlacements);
      } else {
        unscheduled.add(item.id);
      }
    }

    placements.sort((a, b) => a.scheduledStart.compareTo(b.scheduledStart));
    final availTotal = math.max(60, profile.workEndMinute - profile.workStartMinute);
    final capacity = capacityUtilization(
      plannedMinutes: hardMinutes + placedMinutes,
      availableMinutes: availTotal,
      bufferMinutes: profile.bufferMinutes,
    );

    return AutoPlanProposal(
      date: dayStart,
      placements: placements,
      unscheduledItemIds: unscheduled,
      capacity: capacity,
      fromServer: false,
    );
  }

  static List<ScheduledPlacement> smartRollover({
    required DateTime now,
    required List<PlannerItem> items,
    required List<PlannerDependency> deps,
    required EnergyProfile profile,
  }) {
    final overdueIds = items
        .where((i) =>
            i.deletedAt == null &&
            !i.isHardBlock &&
            (i.status == 'TODO' || i.status == 'IN_PROGRESS') &&
            (i.scheduledEnd ?? i.dueAt)?.isBefore(now) == true)
        .map((i) => i.id)
        .toSet();
    if (overdueIds.isEmpty) return const [];

    final remaining = Set<String>.from(overdueIds);
    final out = <ScheduledPlacement>[];
    for (int dayOffset = 0; dayOffset <= 1 && remaining.isNotEmpty; dayOffset++) {
      final targetDate = DateTime(now.year, now.month, now.day).add(Duration(days: dayOffset));
      final subset = items.where((i) => i.isHardBlock || remaining.contains(i.id)).toList();
      final proposal = autoPlanDay(
        date: targetDate,
        now: now,
        items: subset,
        deps: deps,
        mitIds: const {},
        profile: profile,
      );
      for (final p in proposal.placements) {
        remaining.remove(p.itemId);
        out.add(p);
      }
    }
    return out;
  }

  static PlannerAnalyticsSummary computeAnalytics({
    required List<PlannerItem> items,
    required List<PlannerGoal> goals,
    required EnergyProfile profile,
    required DateTime start,
    required DateTime end,
  }) {
    final active = items.where((i) {
      if (i.deletedAt != null || i.isSubtask) return false;
      final anchor = (i.scheduledStart ?? i.completedAt ?? i.createdAt).toLocal();
      return !anchor.isBefore(start) && !anchor.isAfter(end);
    }).toList();

    int planned = 0;
    int actual = 0;
    int completed = 0;
    int deepWork = 0;
    final energyMap = <String, int>{
      'DEEP': 0,
      'MEDIUM': 0,
      'SHALLOW': 0,
      'ADMIN': 0,
    };
    final goalAgg = <String, (int, int, int, int)>{};

    for (final item in active) {
      planned += item.estimatedMinutes;
      actual += item.actualMinutes;
      if (item.status == 'DONE') completed++;
      final eff = item.actualMinutes > 0 ? item.actualMinutes : item.estimatedMinutes;
      energyMap[item.energyLevel] = (energyMap[item.energyLevel] ?? 0) + eff;
      if (item.energyLevel == 'DEEP') deepWork += eff;

      if (item.goalId != null) {
        final prev = goalAgg[item.goalId!] ?? (0, 0, 0, 0);
        goalAgg[item.goalId!] = (
          prev.$1 + item.estimatedMinutes,
          prev.$2 + item.actualMinutes,
          prev.$3 + (item.status == 'DONE' ? 1 : 0),
          prev.$4 + 1,
        );
      }
    }

    final totalEnergy = energyMap.values.fold<int>(0, (a, b) => a + b);
    final deepRatio = totalEnergy > 0 ? (deepWork / totalEnergy) : 0.0;
    final accuracy = (planned > 0 && actual > 0)
        ? ((1.0 - (actual - planned).abs() / planned).clamp(0.0, 1.0) * 100.0)
        : (planned == 0 ? 100.0 : 0.0);
    final completionRate = active.isNotEmpty ? (completed / active.length) : 0.0;
    final focusScore = ((deepRatio * 60.0 + completionRate * 40.0) * 10).round() / 10.0;

    final contributions = <GoalContribution>[];
    for (final g in goals.where((g) => g.deletedAt == null)) {
      final stats = goalAgg[g.id];
      if (stats == null) continue;
      contributions.add(GoalContribution(
        goalId: g.id,
        title: g.title,
        colorHex: g.colorHex ?? '#6B4EFF',
        plannedMinutes: stats.$1,
        actualMinutes: stats.$2,
        completedCount: stats.$3,
        totalCount: stats.$4,
      ));
    }

    final days = math.max(1, end.difference(start).inDays);
    final availTotal = math.max(60, profile.workEndMinute - profile.workStartMinute) * days;

    return PlannerAnalyticsSummary(
      plannedMinutes: planned,
      actualMinutes: actual,
      estimationAccuracyPct: (accuracy * 10).round() / 10.0,
      completedTasks: completed,
      totalTasks: active.length,
      deepWorkMinutes: deepWork,
      deepWorkRatio: (deepRatio * 1000).round() / 1000.0,
      focusScore: focusScore,
      energyBreakdownMinutes: energyMap,
      goalContributions: contributions,
      capacity: capacityUtilization(
        plannedMinutes: planned,
        availableMinutes: availTotal,
        bufferMinutes: profile.bufferMinutes * days,
      ),
    );
  }

  static List<int> _splitChunks(int total) {
    int rem = total;
    final out = <int>[];
    while (rem > 0) {
      if (rem > 60) {
        final chunk = rem <= 90 ? rem ~/ 2 : 45;
        final safe = math.max(15, chunk);
        out.add(safe);
        rem -= safe;
      } else {
        out.add(math.max(15, rem));
        rem = 0;
      }
    }
    return out;
  }

  static List<_FreeSlot> _computeFreeSlots(EnergyProfile profile, List<(int, int)> blocked) {
    final sorted = List<(int, int)>.from(blocked)..sort((a, b) => a.$1.compareTo(b.$1));
    final merged = <(int, int)>[];
    for (final b in sorted) {
      if (b.$2 <= b.$1) continue;
      if (merged.isNotEmpty && b.$1 <= merged.last.$2) {
        final last = merged.removeLast();
        merged.add((last.$1, math.max(last.$2, b.$2)));
      } else {
        merged.add(b);
      }
    }

    final rawFree = <(int, int)>[];
    int cursor = profile.workStartMinute;
    for (final b in merged) {
      if (b.$1 > cursor) rawFree.add((cursor, math.min(profile.workEndMinute, b.$1)));
      cursor = math.max(cursor, b.$2);
    }
    if (cursor < profile.workEndMinute) rawFree.add((cursor, profile.workEndMinute));

    final tagged = <_FreeSlot>[];
    for (final f in rawFree) {
      final pts = <int>{f.$1, f.$2};
      for (final w in profile.windows) {
        if (w.startMinute > f.$1 && w.startMinute < f.$2) pts.add(w.startMinute);
        if (w.endMinute > f.$1 && w.endMinute < f.$2) pts.add(w.endMinute);
      }
      final list = pts.toList()..sort();
      for (int i = 0; i < list.length - 1; i++) {
        final s = list[i];
        final e = list[i + 1];
        if (e - s < 15) continue;
        final mid = (s + e) ~/ 2;
        final win = profile.windows
            .where((w) => mid >= w.startMinute && mid < w.endMinute)
            .firstOrNull;
        tagged.add(_FreeSlot(s, e, win?.energyLevel ?? 'MEDIUM'));
      }
    }
    return tagged;
  }

  static (int, int, bool)? _allocate(
    List<_FreeSlot> slots,
    int duration,
    String energy,
    int earliestMin,
  ) {
    final exact = _findSlot(slots, duration, energy, earliestMin);
    if (exact != null) {
      _carve(slots, exact.$1, exact.$2, exact.$2 + duration);
      return (exact.$2, exact.$2 + duration, true);
    }
    final fallback = _findSlot(slots, duration, null, earliestMin);
    if (fallback != null) {
      _carve(slots, fallback.$1, fallback.$2, fallback.$2 + duration);
      return (fallback.$2, fallback.$2 + duration, false);
    }
    return null;
  }

  static (int, int)? _findSlot(
    List<_FreeSlot> slots,
    int duration,
    String? energy,
    int earliestMin,
  ) {
    for (int i = 0; i < slots.length; i++) {
      final slot = slots[i];
      if (energy != null && slot.energyLevel.toUpperCase() != energy.toUpperCase()) {
        continue;
      }
      final s = math.max(slot.startMin, earliestMin);
      if (slot.endMin - s >= duration) return (i, s);
    }
    return null;
  }

  static void _carve(List<_FreeSlot> slots, int idx, int start, int end) {
    final orig = slots.removeAt(idx);
    int insertIdx = idx;
    if (start - orig.startMin >= 15) {
      slots.insert(insertIdx++, _FreeSlot(orig.startMin, start, orig.energyLevel));
    }
    if (orig.endMin - end >= 15) {
      slots.insert(insertIdx, _FreeSlot(end, orig.endMin, orig.energyLevel));
    }
  }
}
