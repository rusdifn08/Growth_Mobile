import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/providers/auth_provider.dart';
import '../../data/local/planner_dao.dart';
import '../../data/local/planner_database.dart';
import '../../data/remote/planner_ws_client.dart';
import '../../data/repositories/offline_first_planner_repository.dart';
import '../../domain/entities/planner_entities.dart';
import '../../domain/services/local_planner_engine.dart';
import '../../domain/services/local_rrule_expander.dart';

final plannerDatabaseProvider = Provider<PlannerDatabase>((ref) {
  return PlannerDatabase.instance;
});

final plannerDaoProvider = Provider<PlannerDao>((ref) {
  final dao = PlannerDao(ref.watch(plannerDatabaseProvider));
  ref.onDispose(dao.dispose);
  return dao;
});

final plannerRepositoryProvider = Provider<OfflineFirstPlannerRepository>((ref) {
  final dao = ref.watch(plannerDaoProvider);
  final user = ref.watch(authProvider);
  final rawUserId = user?.id ?? 'offline-uuid';
  final repo = OfflineFirstPlannerRepository(dao: dao, rawUserId: rawUserId);
  ref.onDispose(repo.dispose);
  return repo;
});

final plannerWsClientProvider = Provider<PlannerWsClient>((ref) {
  final repo = ref.watch(plannerRepositoryProvider);
  final ws = PlannerWsClient(onRemoteSyncRequired: () => repo.syncNow());
  ref.onDispose(ws.dispose);
  return ws;
});

final plannerItemsProvider = StreamProvider<List<PlannerItem>>((ref) {
  return ref.watch(plannerRepositoryProvider).watchItems();
});

final plannerGoalsProvider = StreamProvider<List<PlannerGoal>>((ref) {
  return ref.watch(plannerRepositoryProvider).watchGoals();
});

final plannerProjectsProvider = StreamProvider<List<PlannerProject>>((ref) {
  return ref.watch(plannerRepositoryProvider).watchProjects();
});

final plannerDependenciesProvider = StreamProvider<List<PlannerDependency>>((ref) {
  return ref.watch(plannerRepositoryProvider).watchDependencies();
});

final plannerRitualsProvider = StreamProvider<List<PlannerRitual>>((ref) {
  return ref.watch(plannerRepositoryProvider).watchRituals();
});

final plannerEnergyProfileProvider = StreamProvider<EnergyProfile>((ref) {
  return ref.watch(plannerRepositoryProvider).watchEnergyProfile();
});

final plannerPendingOutboxCountProvider = StreamProvider<int>((ref) {
  return ref.watch(plannerRepositoryProvider).watchPendingOutboxCount();
});

final plannerSyncStatusProvider = StreamProvider<SyncStatus>((ref) async* {
  final repo = ref.watch(plannerRepositoryProvider);
  yield repo.currentSyncStatus;
  yield* repo.syncStatusStream;
});

final selectedPlannerDateProvider = StateProvider<DateTime>((ref) {
  final now = DateTime.now();
  return DateTime(now.year, now.month, now.day);
});

final plannerWorkspaceViewProvider = StateProvider<PlannerWorkspaceView>((ref) {
  return PlannerWorkspaceView.threeDay;
});

final dailyOccurrencesProvider = Provider<List<CalendarOccurrence>>((ref) {
  final date = ref.watch(selectedPlannerDateProvider);
  final items = ref.watch(plannerItemsProvider).valueOrNull ?? const [];
  final dayStart = DateTime(date.year, date.month, date.day);
  final dayEnd = DateTime(date.year, date.month, date.day, 23, 59, 59);
  return LocalRRuleExpander.expandItemsInRange(items, dayStart, dayEnd);
});

final dailyCapacityProvider = Provider<CapacityMetrics>((ref) {
  final occ = ref.watch(dailyOccurrencesProvider);
  final repo = ref.watch(plannerRepositoryProvider);
  final profile = ref.watch(plannerEnergyProfileProvider).valueOrNull ??
      EnergyProfile.defaultFor(repo.userId);
  final planned = occ
      .where((o) => o.item.status != 'CANCELED' && !o.item.isSubtask)
      .fold<int>(0, (sum, o) => sum + o.durationMinutes);
  final available = (profile.workEndMinute - profile.workStartMinute).clamp(60, 1440);
  return LocalPlannerEngine.capacityUtilization(
    plannedMinutes: planned,
    availableMinutes: available,
    bufferMinutes: profile.bufferMinutes,
  );
});

final plannerAnalyticsProvider = Provider<PlannerAnalyticsSummary>((ref) {
  final items = ref.watch(plannerItemsProvider).valueOrNull ?? const [];
  final goals = ref.watch(plannerGoalsProvider).valueOrNull ?? const [];
  final repo = ref.watch(plannerRepositoryProvider);
  final profile = ref.watch(plannerEnergyProfileProvider).valueOrNull ??
      EnergyProfile.defaultFor(repo.userId);
  final now = DateTime.now();
  final start = DateTime(now.year, now.month, now.day).subtract(const Duration(days: 6));
  final end = DateTime(now.year, now.month, now.day, 23, 59, 59);
  return LocalPlannerEngine.computeAnalytics(
    items: items,
    goals: goals,
    profile: profile,
    start: start,
    end: end,
  );
});
