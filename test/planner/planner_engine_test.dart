import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_productivity/features/planner/domain/entities/planner_entities.dart';
import 'package:mobile_productivity/features/planner/domain/services/fractional_index.dart';
import 'package:mobile_productivity/features/planner/domain/services/hlc_clock.dart';
import 'package:mobile_productivity/features/planner/domain/services/local_nlp_parser.dart';
import 'package:mobile_productivity/features/planner/domain/services/local_planner_engine.dart';
import 'package:mobile_productivity/features/planner/domain/services/local_rrule_expander.dart';

void main() {
  group('LocalNlpParser', () {
    test('parses Indonesian + English blueprint example', () {
      final now = DateTime(2026, 12, 28, 8, 0);
      final parsed = LocalNlpParser.parse(
        'Finalisasi API Axum besok 09:00 90m #growth @deep !p1 every mon,wed',
        now: now,
      );
      expect(parsed.title, 'Finalisasi API Axum');
      expect(parsed.estimatedMinutes, 90);
      expect(parsed.projectTag, 'growth');
      expect(parsed.energyLevel, 'DEEP');
      expect(parsed.priority, 1);
      expect(parsed.rrule, 'FREQ=WEEKLY;BYDAY=MO,WE');
      expect(parsed.scheduledStart, DateTime(2026, 12, 29, 9, 0));
      expect(parsed.scheduledEnd, DateTime(2026, 12, 29, 10, 30));
      expect(parsed.tokens.length, greaterThanOrEqualTo(6));
    });
  });

  group('LocalRRuleExpander', () {
    test('expands weekly BYDAY with exception exclusion', () {
      final start = DateTime(2026, 12, 7, 9, 0); // Monday
      final end = DateTime(2026, 12, 13, 23, 59);
      final master = PlannerItem(
        id: 'm1',
        userId: 'u1',
        title: 'Standup',
        scheduledStart: start,
        scheduledEnd: start.add(const Duration(minutes: 30)),
        rrule: 'FREQ=WEEKLY;BYDAY=MO,WE,FR',
        hlcTimestamp: '1-0-d',
        createdAt: start,
        updatedAt: start,
      );
      final exception = PlannerItem(
        id: 'ex1',
        userId: 'u1',
        title: 'Standup Moved',
        scheduledStart: DateTime(2026, 12, 9, 11, 0),
        scheduledEnd: DateTime(2026, 12, 9, 11, 30),
        recurrenceMasterId: 'm1',
        originalOccurrenceAt: DateTime(2026, 12, 9, 9, 0),
        hlcTimestamp: '2-0-d',
        createdAt: start,
        updatedAt: start,
      );
      final occ = LocalRRuleExpander.expandItemsInRange([master, exception], start, end);
      expect(occ.length, 3);
      expect(occ.any((o) => o.item.title == 'Standup Moved' && o.start.hour == 11), isTrue);
      expect(occ.any((o) => o.item.title == 'Standup' && o.start.day == 9 && o.start.hour == 9), isFalse);
    });

    test('expands monthly last Friday (-1FR)', () {
      final start = DateTime(2026, 1, 1, 10, 0);
      final end = DateTime(2026, 3, 31, 23, 59);
      final dates = LocalRRuleExpander.expandRule(
        rrule: 'FREQ=MONTHLY;BYDAY=-1FR',
        dtstart: start,
        rangeStart: start,
        rangeEnd: end,
      );
      expect(dates.map((d) => DateTime(d.year, d.month, d.day)).toList(), [
        DateTime(2026, 1, 30),
        DateTime(2026, 2, 27),
        DateTime(2026, 3, 27),
      ]);
    });
  });

  group('LocalPlannerEngine', () {
    test('detects circular dependencies (DAG)', () {
      final now = DateTime.now();
      final deps = [
        PlannerDependency(id: 'd1', userId: 'u', predecessorId: 'a', successorId: 'b', createdAt: now),
        PlannerDependency(id: 'd2', userId: 'u', predecessorId: 'b', successorId: 'c', createdAt: now),
      ];
      expect(LocalPlannerEngine.wouldCreateCycle(deps, 'c', 'a'), isTrue);
      expect(LocalPlannerEngine.wouldCreateCycle(deps, 'a', 'a'), isTrue);
      expect(LocalPlannerEngine.wouldCreateCycle(deps, 'a', 'c'), isFalse);
    });

    test('autoPlanDay respects hard block buffer, energy match, and auto-split', () {
      final date = DateTime(2026, 12, 28);
      final now = DateTime(2026, 12, 28, 7, 0);
      final profile = EnergyProfile.defaultFor('u1');

      final meeting = PlannerItem(
        id: 'meet',
        userId: 'u1',
        title: 'Team Sync',
        isHardBlock: true,
        scheduledStart: DateTime(2026, 12, 28, 9, 0),
        scheduledEnd: DateTime(2026, 12, 28, 9, 30),
        estimatedMinutes: 30,
        hlcTimestamp: '1-0-d',
        createdAt: now,
        updatedAt: now,
      );
      final deep = PlannerItem(
        id: 'deep1',
        userId: 'u1',
        title: 'System Design',
        priority: 1,
        impactScore: 9,
        energyLevel: 'DEEP',
        estimatedMinutes: 120,
        hlcTimestamp: '1-0-d',
        createdAt: now,
        updatedAt: now,
      );
      final shallow = PlannerItem(
        id: 'sh1',
        userId: 'u1',
        title: 'Reply Emails',
        priority: 3,
        impactScore: 3,
        energyLevel: 'SHALLOW',
        estimatedMinutes: 30,
        hlcTimestamp: '1-0-d',
        createdAt: now,
        updatedAt: now,
      );

      final proposal = LocalPlannerEngine.autoPlanDay(
        date: date,
        now: now,
        items: [meeting, deep, shallow],
        deps: const [],
        mitIds: const {},
        profile: profile,
      );

      final deepChunks = proposal.placements.where((p) => p.itemId == 'deep1').toList();
      expect(deepChunks.length, greaterThanOrEqualTo(2));
      expect(deepChunks.every((c) => c.matchedEnergyWindow), isTrue);

      final bufStart = meeting.scheduledStart!.subtract(const Duration(minutes: 10));
      final bufEnd = meeting.scheduledEnd!.add(const Duration(minutes: 10));
      for (final p in proposal.placements) {
        final overlaps = p.scheduledStart.isBefore(bufEnd) && p.scheduledEnd.isAfter(bufStart);
        expect(overlaps, isFalse);
      }

      final shallowP = proposal.placements.firstWhere((p) => p.itemId == 'sh1');
      expect(shallowP.matchedEnergyWindow, isTrue);
    });

    test('capacityUtilization thresholds and HLC/Fractional helpers', () {
      expect(
        LocalPlannerEngine.capacityUtilization(plannedMinutes: 300, availableMinutes: 540, bufferMinutes: 60).status,
        'OPTIMAL',
      );
      expect(
        LocalPlannerEngine.capacityUtilization(plannedMinutes: 420, availableMinutes: 540, bufferMinutes: 60).status,
        'HIGH_LOAD',
      );
      expect(
        LocalPlannerEngine.capacityUtilization(plannedMinutes: 500, availableMinutes: 540, bufferMinutes: 60).status,
        'OVERCOMMITTED',
      );

      final clock = HlcClock(deviceId: 'dev-1');
      final h1 = clock.next();
      final h2 = clock.next();
      expect(HlcClock.compare(h1, h2), lessThan(0));
      expect(FractionalIndex.between(100.0, 200.0), 150.0);
    });
  });
}
