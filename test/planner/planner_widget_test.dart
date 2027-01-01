import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_productivity/features/planner/domain/entities/planner_entities.dart';
import 'package:mobile_productivity/features/planner/presentation/widgets/capacity_meter_bar.dart';
import 'package:mobile_productivity/features/planner/presentation/widgets/smart_quick_add_sheet.dart';
import 'package:mobile_productivity/features/planner/presentation/widgets/time_block_canvas/time_block_canvas.dart';

void main() {
  testWidgets('CapacityMeterBar displays utilization state and triggers callbacks', (tester) async {
    bool autoPlanTapped = false;
    bool rolloverTapped = false;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CapacityMeterBar(
            metrics: const CapacityMetrics(
              plannedMinutes: 510,
              availableMinutes: 540,
              bufferMinutes: 60,
              effectiveAvailableMinutes: 480,
              utilizationRatio: 1.06,
              status: 'OVERCOMMITTED',
            ),
            onAutoPlan: () => autoPlanTapped = true,
            onRollover: () => rolloverTapped = true,
          ),
        ),
      ),
    );

    expect(find.text('Capacity 106%'), findsOneWidget);
    expect(find.text('Overcommitted'), findsOneWidget);
    expect(find.text('Auto-Rebalance'), findsOneWidget);

    await tester.tap(find.text('Auto-Plan Day'));
    await tester.tap(find.text('Auto-Rebalance'));
    expect(autoPlanTapped, isTrue);
    expect(rolloverTapped, isTrue);
  });

  testWidgets('SmartQuickAddSheet shows live NLP parsed tokens', (tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(
          home: Scaffold(body: SmartQuickAddSheet()),
        ),
      ),
    );

    await tester.enterText(
      find.byType(TextField),
      'Deploy backend besok 09:00 90m @deep !p1 #growth',
    );
    await tester.pump();

    expect(find.text('P1'), findsOneWidget);
    expect(find.text('@DEEP'), findsOneWidget);
    expect(find.text('90m'), findsWidgets);
    expect(find.text('#growth'), findsWidgets);
    expect(find.text('09:00'), findsOneWidget);
    expect(find.text('Simpan "Deploy backend"'), findsOneWidget);
  });

  testWidgets('TimeBlockCanvas renders overlapping blocks without crashing', (tester) async {
    final day = DateTime(2026, 12, 28);
    final itemA = PlannerItem(
      id: 'a',
      userId: 'u',
      title: 'Deep Focus Block',
      energyLevel: 'DEEP',
      scheduledStart: DateTime(2026, 12, 28, 9, 0),
      scheduledEnd: DateTime(2026, 12, 28, 10, 30),
      hlcTimestamp: '1-0-d',
      createdAt: day,
      updatedAt: day,
    );
    final itemB = PlannerItem(
      id: 'b',
      userId: 'u',
      title: 'Parallel Sync',
      energyLevel: 'MEDIUM',
      scheduledStart: DateTime(2026, 12, 28, 9, 30),
      scheduledEnd: DateTime(2026, 12, 28, 10, 15),
      hlcTimestamp: '2-0-d',
      createdAt: day,
      updatedAt: day,
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: TimeBlockCanvas(
              date: day,
              occurrences: [
                CalendarOccurrence(
                  instanceKey: 'a',
                  item: itemA,
                  start: itemA.scheduledStart!,
                  end: itemA.scheduledEnd!,
                ),
                CalendarOccurrence(
                  instanceKey: 'b',
                  item: itemB,
                  start: itemB.scheduledStart!,
                  end: itemB.scheduledEnd!,
                ),
              ],
              energyProfile: EnergyProfile.defaultFor('u'),
              onScheduleChanged: (_, __, ___) {},
              onOccurrenceTap: (_) {},
              onToggleDone: (_) {},
            ),
          ),
        ),
      ),
    );

    expect(find.text('Deep Focus Block'), findsOneWidget);
    expect(find.text('Parallel Sync'), findsOneWidget);
  });
}
