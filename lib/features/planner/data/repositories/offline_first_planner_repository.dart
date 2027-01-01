import 'dart:async';
import '../../../../core/network/api_client.dart';
import '../../domain/entities/planner_entities.dart';
import '../../domain/services/fractional_index.dart';
import '../../domain/services/hlc_clock.dart';
import '../../domain/services/local_nlp_parser.dart';
import '../../domain/services/local_planner_engine.dart';
import '../../domain/services/local_rrule_expander.dart';
import '../local/planner_dao.dart';
import '../remote/planner_api_service.dart';

class CycleDependencyException implements Exception {
  final String message;
  const CycleDependencyException(this.message);
  @override
  String toString() => message;
}

class OfflineFirstPlannerRepository {
  final PlannerDao dao;
  final PlannerApiService api;
  final String userId;
  final HlcClock _clock;

  final StreamController<SyncStatus> _syncStatusController =
      StreamController<SyncStatus>.broadcast();
  SyncStatus _syncStatus = const SyncStatus();
  bool _syncing = false;

  OfflineFirstPlannerRepository({
    required this.dao,
    required String rawUserId,
    PlannerApiService? api,
    String deviceId = 'local-device',
  })  : userId = PlannerIdGenerator.normalizeUserId(rawUserId),
        api = api ?? PlannerApiService(),
        _clock = HlcClock(deviceId: deviceId);

  Stream<SyncStatus> get syncStatusStream => _syncStatusController.stream;
  SyncStatus get currentSyncStatus => _syncStatus;

  void dispose() {
    _syncStatusController.close();
  }

  void _emitStatus(SyncStatus next) {
    _syncStatus = next;
    if (!_syncStatusController.isClosed) {
      _syncStatusController.add(next);
    }
  }

  // ---------- Streams ----------

  Stream<List<PlannerItem>> watchItems() => dao.watchItems(userId);
  Stream<List<PlannerGoal>> watchGoals() => dao.watchGoals(userId);
  Stream<List<PlannerProject>> watchProjects() => dao.watchProjects(userId);
  Stream<List<PlannerDependency>> watchDependencies() => dao.watchDependencies(userId);
  Stream<List<PlannerRitual>> watchRituals() => dao.watchRituals(userId);
  Stream<EnergyProfile> watchEnergyProfile() => dao.watchEnergyProfile(userId);
  Stream<int> watchPendingOutboxCount() => dao.watchPendingOutboxCount(userId);

  Future<List<PlannerItem>> search(String query) => dao.searchItems(userId, query);

  // ---------- Item CRUD & NLP Quick Add ----------

  Future<PlannerItem> createFromNlp(String rawInput, {DateTime? now}) async {
    final parsed = LocalNlpParser.parse(rawInput, now: now);
    String? matchedProjectId;
    if (parsed.projectTag != null) {
      final projects = await dao.getProjects(userId);
      final target = parsed.projectTag!.toLowerCase();
      matchedProjectId = projects
          .where((p) => p.name.toLowerCase() == target || p.name.toLowerCase().contains(target))
          .firstOrNull
          ?.id;
    }

    return createItem(
      title: parsed.title,
      itemType: parsed.scheduledStart != null ? 'TIME_BLOCK' : 'TASK',
      status: parsed.scheduledStart != null ? 'TODO' : 'INBOX',
      priority: parsed.priority,
      energyLevel: parsed.energyLevel,
      estimatedMinutes: parsed.estimatedMinutes,
      scheduledStart: parsed.scheduledStart,
      scheduledEnd: parsed.scheduledEnd,
      projectId: matchedProjectId,
      tags: parsed.tags,
      rrule: parsed.rrule,
    );
  }

  Future<PlannerItem> createItem({
    required String title,
    String itemType = 'TASK',
    String status = 'TODO',
    String? notesMd,
    int priority = 2,
    int impactScore = 5,
    String energyLevel = 'MEDIUM',
    bool isHardBlock = false,
    DateTime? scheduledStart,
    DateTime? scheduledEnd,
    DateTime? dueAt,
    String timezone = 'Asia/Jakarta',
    bool isFloatingTime = false,
    bool isAllDay = false,
    int estimatedMinutes = 30,
    String? rrule,
    String? projectId,
    String? goalId,
    String? parentItemId,
    List<String> tags = const [],
    double? sortOrder,
  }) async {
    final now = DateTime.now().toUtc();
    final hlc = _clock.next();
    final id = PlannerIdGenerator.nextId();
    final existing = await dao.getItems(userId);
    final nextSort = sortOrder ??
        FractionalIndex.between(
          existing.isEmpty ? null : existing.last.sortOrder,
          null,
        );
    final resolvedEnd = scheduledStart != null
        ? (scheduledEnd ?? scheduledStart.add(Duration(minutes: estimatedMinutes)))
        : scheduledEnd;
    final parentPath = parentItemId != null
        ? '$parentItemId/$id'
        : id;

    final item = PlannerItem(
      id: id,
      userId: userId,
      projectId: projectId,
      goalId: goalId,
      parentItemId: parentItemId,
      materializedPath: parentPath,
      itemType: itemType,
      title: title.trim(),
      notesMd: notesMd,
      status: status,
      priority: priority.clamp(1, 4),
      impactScore: impactScore.clamp(1, 10),
      energyLevel: energyLevel,
      isHardBlock: isHardBlock,
      scheduledStart: scheduledStart?.toUtc(),
      scheduledEnd: resolvedEnd?.toUtc(),
      dueAt: dueAt?.toUtc(),
      timezone: timezone,
      isFloatingTime: isFloatingTime,
      isAllDay: isAllDay,
      estimatedMinutes: estimatedMinutes.clamp(5, 720),
      actualMinutes: 0,
      rrule: rrule,
      tags: tags,
      sortOrder: nextSort,
      fieldTimestamps: {
        'title': hlc,
        'status': hlc,
        'priority': hlc,
        'energy_level': hlc,
        'scheduled_start': hlc,
        'scheduled_end': hlc,
      },
      hlcTimestamp: hlc,
      version: 1,
      createdAt: now,
      updatedAt: now,
    );

    await dao.upsertItem(item);
    return item;
  }

  Future<PlannerItem> updateItem(
    PlannerItem updated, {
    List<String> changedFields = const ['title', 'status', 'scheduled_start', 'scheduled_end'],
    RecurrenceEditScope recurrenceScope = RecurrenceEditScope.all,
    DateTime? occurrenceStart,
  }) async {
    final now = DateTime.now().toUtc();
    final hlc = _clock.next();

    // Handle recurring edit scopes
    if (updated.isRecurring && occurrenceStart != null && recurrenceScope != RecurrenceEditScope.all) {
      if (recurrenceScope == RecurrenceEditScope.thisOnly) {
        final exceptionId = PlannerIdGenerator.nextId();
        final dur = updated.scheduledEnd != null && updated.scheduledStart != null
            ? updated.scheduledEnd!.difference(updated.scheduledStart!)
            : Duration(minutes: updated.estimatedMinutes);
        final exception = PlannerItem(
          id: exceptionId,
          userId: userId,
          projectId: updated.projectId,
          goalId: updated.goalId,
          itemType: updated.itemType,
          title: updated.title,
          notesMd: updated.notesMd,
          status: updated.status,
          priority: updated.priority,
          impactScore: updated.impactScore,
          energyLevel: updated.energyLevel,
          isHardBlock: updated.isHardBlock,
          scheduledStart: (updated.scheduledStart ?? occurrenceStart).toUtc(),
          scheduledEnd: (updated.scheduledEnd ?? occurrenceStart.add(dur)).toUtc(),
          dueAt: updated.dueAt,
          timezone: updated.timezone,
          isFloatingTime: updated.isFloatingTime,
          estimatedMinutes: updated.estimatedMinutes,
          actualMinutes: updated.actualMinutes,
          rrule: null,
          recurrenceMasterId: updated.id,
          originalOccurrenceAt: occurrenceStart.toUtc(),
          tags: updated.tags,
          sortOrder: updated.sortOrder,
          fieldTimestamps: {for (final f in changedFields) f: hlc},
          hlcTimestamp: hlc,
          version: 1,
          createdAt: now,
          updatedAt: now,
        );
        await dao.upsertItem(exception);
        return exception;
      }

      if (recurrenceScope == RecurrenceEditScope.thisAndFollowing) {
        final original = await dao.getItemById(userId, updated.id);
        if (original != null && original.rrule != null) {
          final cutoff = occurrenceStart.subtract(const Duration(days: 1));
          final stripped = original.rrule!
              .split(';')
              .where((s) => !s.toUpperCase().startsWith('UNTIL=') && !s.toUpperCase().startsWith('COUNT='))
              .toList();
          stripped.add('UNTIL=${LocalRRuleExpander.formatUntilDate(cutoff)}');
          final cappedMaster = original.copyWith(
            rrule: stripped.join(';'),
            hlcTimestamp: hlc,
            updatedAt: now,
            version: original.version + 1,
            fieldTimestamps: Map<String, String>.from(original.fieldTimestamps)..['rrule'] = hlc,
          );
          await dao.upsertItem(cappedMaster);
        }
        return createItem(
          title: updated.title,
          itemType: updated.itemType,
          status: updated.status,
          notesMd: updated.notesMd,
          priority: updated.priority,
          impactScore: updated.impactScore,
          energyLevel: updated.energyLevel,
          isHardBlock: updated.isHardBlock,
          scheduledStart: updated.scheduledStart ?? occurrenceStart,
          scheduledEnd: updated.scheduledEnd,
          dueAt: updated.dueAt,
          timezone: updated.timezone,
          isFloatingTime: updated.isFloatingTime,
          estimatedMinutes: updated.estimatedMinutes,
          rrule: updated.rrule,
          projectId: updated.projectId,
          goalId: updated.goalId,
          tags: updated.tags,
        );
      }
    }

    final mergedTs = Map<String, String>.from(updated.fieldTimestamps);
    for (final f in changedFields) {
      mergedTs[f] = hlc;
    }
    final next = updated.copyWith(
      fieldTimestamps: mergedTs,
      hlcTimestamp: hlc,
      updatedAt: now,
      version: updated.version + 1,
      completedAt: updated.status == 'DONE' ? (updated.completedAt ?? now) : null,
      clearCompletedAt: updated.status != 'DONE',
    );
    await dao.upsertItem(next);
    return next;
  }

  Future<void> toggleItemDone(PlannerItem item) async {
    final nextStatus = item.status == 'DONE' ? 'TODO' : 'DONE';
    await updateItem(
      item.copyWith(status: nextStatus),
      changedFields: ['status', 'completed_at'],
    );
    if (item.parentItemId != null) {
      await _recalculateParentProgress(item.parentItemId!);
    }
    if (item.goalId != null) {
      await _recalculateGoalProgress(item.goalId!);
    }
  }

  Future<void> scheduleTimeBlock(
    PlannerItem item, {
    required DateTime start,
    required DateTime end,
  }) async {
    final safeEnd = end.difference(start).inMinutes < 15
        ? start.add(const Duration(minutes: 15))
        : end;
    await updateItem(
      item.copyWith(
        itemType: item.itemType == 'TASK' ? 'TIME_BLOCK' : item.itemType,
        status: item.status == 'INBOX' ? 'TODO' : item.status,
        scheduledStart: start.toUtc(),
        scheduledEnd: safeEnd.toUtc(),
        estimatedMinutes: safeEnd.difference(start).inMinutes,
      ),
      changedFields: [
        'item_type',
        'status',
        'scheduled_start',
        'scheduled_end',
        'estimated_minutes',
      ],
    );
  }

  Future<void> moveKanbanItem(PlannerItem item, String targetStatus, double newSortOrder) async {
    await updateItem(
      item.copyWith(status: targetStatus, sortOrder: newSortOrder),
      changedFields: ['status', 'sort_order', 'completed_at'],
    );
  }

  Future<void> deleteItem(String itemId) async {
    final hlc = _clock.next();
    await dao.softDeleteItem(userId, itemId, hlc);
  }

  Future<void> logActualMinutes(String itemId, int minutes) async {
    final existing = await dao.getItemById(userId, itemId);
    if (existing == null || minutes <= 0) return;
    final hlc = _clock.next();
    final updated = existing.copyWith(
      actualMinutes: existing.actualMinutes + minutes,
      hlcTimestamp: hlc,
      updatedAt: DateTime.now().toUtc(),
      version: existing.version + 1,
      fieldTimestamps: Map<String, String>.from(existing.fieldTimestamps)
        ..['actual_minutes'] = hlc,
    );
    await dao.upsertItem(updated);

    if (_hasOnlineAuth()) {
      try {
        await api.logFocusMinutes(itemId, minutes);
      } catch (_) {}
    }
  }

  // ---------- Goals & Projects ----------

  Future<PlannerGoal> createGoal({
    required String title,
    String? description,
    String horizon = 'QUARTERLY',
    String? parentGoalId,
    DateTime? targetDate,
    String colorHex = '#6B4EFF',
  }) async {
    final goal = PlannerGoal(
      id: PlannerIdGenerator.nextId(),
      userId: userId,
      parentGoalId: parentGoalId,
      title: title.trim(),
      description: description,
      horizon: horizon,
      targetDate: targetDate,
      colorHex: colorHex,
      updatedAt: DateTime.now().toUtc(),
    );
    await dao.upsertGoal(goal);
    return goal;
  }

  Future<void> updateGoal(PlannerGoal goal) async {
    await dao.upsertGoal(
      goal.copyWith(version: goal.version + 1, updatedAt: DateTime.now().toUtc()),
    );
  }

  Future<PlannerProject> createProject({
    required String name,
    String? goalId,
    String? icon,
    String colorHex = '#3B82F6',
    String defaultView = 'LIST',
  }) async {
    final existing = await dao.getProjects(userId);
    final project = PlannerProject(
      id: PlannerIdGenerator.nextId(),
      userId: userId,
      goalId: goalId,
      name: name.trim(),
      icon: icon,
      colorHex: colorHex,
      defaultView: defaultView,
      sortOrder: FractionalIndex.between(
        existing.isEmpty ? null : existing.last.sortOrder,
        null,
      ),
      updatedAt: DateTime.now().toUtc(),
    );
    await dao.upsertProject(project);
    return project;
  }

  // ---------- DAG Dependencies ----------

  Future<PlannerDependency> addDependency({
    required String predecessorId,
    required String successorId,
    String dependencyType = 'FS',
  }) async {
    final deps = await dao.getDependencies(userId);
    if (LocalPlannerEngine.wouldCreateCycle(deps, predecessorId, successorId)) {
      throw const CycleDependencyException(
        'Relasi ini menciptakan circular dependency (siklus) antar tugas.',
      );
    }
    final dep = PlannerDependency(
      id: PlannerIdGenerator.nextId(),
      userId: userId,
      predecessorId: predecessorId,
      successorId: successorId,
      dependencyType: dependencyType,
      createdAt: DateTime.now().toUtc(),
    );
    await dao.upsertDependency(dep);
    return dep;
  }

  Future<void> removeDependency(String depId) => dao.deleteDependency(userId, depId);

  // ---------- Rituals & Energy Profile ----------

  Future<PlannerRitual> saveRitual({
    required String ritualType,
    required DateTime ritualDate,
    List<String> mitItemIds = const [],
    int? energyRating,
    String? reflectionMd,
    int plannedMinutes = 0,
    int completedMinutes = 0,
  }) async {
    final existing = await dao.getRituals(userId);
    final dateOnly = DateTime(ritualDate.year, ritualDate.month, ritualDate.day);
    final match = existing
        .where((r) =>
            r.ritualType == ritualType &&
            r.ritualDate.year == dateOnly.year &&
            r.ritualDate.month == dateOnly.month &&
            r.ritualDate.day == dateOnly.day)
        .firstOrNull;
    final now = DateTime.now().toUtc();
    final ritual = PlannerRitual(
      id: match?.id ?? PlannerIdGenerator.nextId(),
      userId: userId,
      ritualType: ritualType,
      ritualDate: dateOnly,
      mitItemIds: mitItemIds,
      energyRating: energyRating,
      reflectionMd: reflectionMd,
      plannedMinutes: plannedMinutes,
      completedMinutes: completedMinutes,
      completedAt: now,
      updatedAt: now,
    );
    await dao.upsertRitual(ritual);
    return ritual;
  }

  Future<void> saveEnergyProfile(EnergyProfile profile) async {
    await dao.saveEnergyProfile(profile.copyWith(updatedAt: DateTime.now().toUtc()));
    if (_hasOnlineAuth()) {
      try {
        await api.updateEnergyProfile(profile);
      } catch (_) {}
    }
  }

  // ---------- Auto-Scheduler, Rollover & Blueprints ----------

  Future<AutoPlanProposal> previewAutoPlan(DateTime date) async {
    if (_hasOnlineAuth()) {
      try {
        return await api.autoPlan(date: date, dryRun: true);
      } catch (_) {
        // Offline fallback to local engine.
      }
    }
    final items = await dao.getItems(userId);
    final deps = await dao.getDependencies(userId);
    final profile = await dao.getEnergyProfile(userId);
    final rituals = await dao.getRituals(userId);
    final mitIds = rituals
        .where((r) =>
            r.ritualType == 'DAILY_STARTUP' &&
            r.ritualDate.year == date.year &&
            r.ritualDate.month == date.month &&
            r.ritualDate.day == date.day)
        .expand((r) => r.mitItemIds)
        .toSet();

    return LocalPlannerEngine.autoPlanDay(
      date: date,
      now: DateTime.now(),
      items: items,
      deps: deps,
      mitIds: mitIds,
      profile: profile,
    );
  }

  Future<int> applyPlacements(List<ScheduledPlacement> placements) async {
    if (placements.isEmpty) return 0;
    final items = await dao.getItems(userId);
    final byId = {for (final i in items) i.id: i};
    final now = DateTime.now().toUtc();
    final appliedIds = <String>{};
    final updates = <PlannerItem>[];

    for (final p in placements) {
      if (p.chunkIndex != 0 || !appliedIds.add(p.itemId)) continue;
      final existing = byId[p.itemId];
      if (existing == null) continue;
      final hlc = _clock.next();
      updates.add(existing.copyWith(
        itemType: existing.itemType == 'TASK' ? 'TIME_BLOCK' : existing.itemType,
        status: existing.status == 'INBOX' ? 'TODO' : existing.status,
        scheduledStart: p.scheduledStart.toUtc(),
        scheduledEnd: p.scheduledEnd.toUtc(),
        hlcTimestamp: hlc,
        updatedAt: now,
        version: existing.version + 1,
        fieldTimestamps: Map<String, String>.from(existing.fieldTimestamps)
          ..['scheduled_start'] = hlc
          ..['scheduled_end'] = hlc
          ..['status'] = hlc,
      ));
    }

    await dao.upsertItemsBatch(updates);
    return updates.length;
  }

  Future<int> smartRollover() async {
    List<ScheduledPlacement> placements;
    if (_hasOnlineAuth()) {
      try {
        placements = await api.rollover(dryRun: false);
        if (placements.isNotEmpty) {
          await syncNow();
          return placements.map((p) => p.itemId).toSet().length;
        }
      } catch (_) {}
    }
    final items = await dao.getItems(userId);
    final deps = await dao.getDependencies(userId);
    final profile = await dao.getEnergyProfile(userId);
    placements = LocalPlannerEngine.smartRollover(
      now: DateTime.now(),
      items: items,
      deps: deps,
      profile: profile,
    );
    return applyPlacements(placements);
  }

  Future<int> cloneBlueprint(PlannerBlueprint blueprint, DateTime startDate) async {
    final project = await createProject(
      name: blueprint.title,
      colorHex: blueprint.colorHex,
      defaultView: 'TIMELINE',
    );
    final baseDay = DateTime(startDate.year, startDate.month, startDate.day);
    final now = DateTime.now().toUtc();
    final batch = <PlannerItem>[];
    for (int idx = 0; idx < blueprint.tasks.length; idx++) {
      final t = blueprint.tasks[idx];
      final hlc = _clock.next();
      final s = baseDay.add(Duration(days: t.dayOffset, hours: t.startHour));
      final e = s.add(Duration(minutes: t.durationMinutes));
      final id = PlannerIdGenerator.nextId();
      batch.add(PlannerItem(
        id: id,
        userId: userId,
        projectId: project.id,
        itemType: 'TIME_BLOCK',
        title: t.title,
        status: 'TODO',
        priority: t.priority,
        energyLevel: t.energyLevel,
        scheduledStart: s.toUtc(),
        scheduledEnd: e.toUtc(),
        estimatedMinutes: t.durationMinutes,
        sortOrder: (idx + 1) * 1000.0,
        fieldTimestamps: {'title': hlc, 'scheduled_start': hlc},
        hlcTimestamp: hlc,
        createdAt: now,
        updatedAt: now,
      ));
    }
    await dao.upsertItemsBatch(batch);
    return batch.length;
  }

  Future<ExternalConnectResult> connectExternalCalendar(String provider) async {
    if (!_hasOnlineAuth()) {
      return ExternalConnectResult(
        provider: provider.toUpperCase(),
        configured: false,
        status: 'OFFLINE_MODE',
        message: 'Masuk dengan akun online (JWT) untuk mengaktifkan sinkronisasi kalender eksternal.',
      );
    }
    return api.connectExternalCalendar(provider);
  }

  // ---------- Deterministic Delta Sync Engine ----------

  Future<void> syncNow() async {
    if (_syncing) return;
    final pending = await dao.getPendingOutboxCount(userId);
    final lastSeq = await dao.getLastSyncSeq(userId);

    if (!_hasOnlineAuth()) {
      _emitStatus(_syncStatus.copyWith(
        isSyncing: false,
        isConnected: false,
        pendingCount: pending,
        lastSyncSeq: lastSeq,
        clearError: true,
      ));
      return;
    }

    _syncing = true;
    _emitStatus(_syncStatus.copyWith(
      isSyncing: true,
      pendingCount: pending,
      lastSyncSeq: lastSeq,
      clearError: true,
    ));

    try {
      // 1. Batch Push from Transactional Outbox
      final outbox = await dao.getPendingOutbox(userId, limit: 200);
      if (outbox.isNotEmpty) {
        final pushRes = await api.pushBatch(
          mutations: outbox.map((e) => e.toMutationJson()).toList(),
          idempotencyKey: outbox.first.idempotencyKey,
        );
        await dao.removeOutboxEntries(outbox.map((e) => e.id).toList());
        _emitStatus(_syncStatus.copyWith(lastSyncSeq: pushRes.latestSyncSeq));
      }

      // 2. Delta Pull loop using monotonic cursor
      int cursor = await dao.getLastSyncSeq(userId);
      bool hasMore = true;
      int guard = 0;
      while (hasMore && guard < 10) {
        guard++;
        final pull = await api.pullDelta(sinceSeq: cursor, limit: 500);
        for (final i in pull.items) {
          _clock.observe(i.hlcTimestamp);
        }
        await dao.applyServerDelta(
          userId: userId,
          items: pull.items,
          projects: pull.projects,
          goals: pull.goals,
          dependencies: pull.dependencies,
          rituals: pull.rituals,
          latestSyncSeq: pull.latestSyncSeq,
        );
        cursor = pull.latestSyncSeq;
        hasMore = pull.hasMore;
      }

      final remaining = await dao.getPendingOutboxCount(userId);
      _emitStatus(SyncStatus(
        isSyncing: false,
        isConnected: true,
        pendingCount: remaining,
        lastSyncSeq: cursor,
        lastSyncedAt: DateTime.now(),
      ));
    } catch (e) {
      final remaining = await dao.getPendingOutboxCount(userId);
      _emitStatus(_syncStatus.copyWith(
        isSyncing: false,
        isConnected: false,
        pendingCount: remaining,
        error: e.toString(),
      ));
    } finally {
      _syncing = false;
    }
  }

  // ---------- Helpers ----------

  bool _hasOnlineAuth() {
    final token = ApiClient.getAuthToken();
    return token != null && token.isNotEmpty;
  }

  Future<void> _recalculateParentProgress(String parentId) async {
    final all = await dao.getItems(userId);
    final parent = all.where((i) => i.id == parentId).firstOrNull;
    if (parent == null) return;
    final subs = all.where((i) => i.parentItemId == parentId).toList();
    if (subs.isEmpty) return;
    final doneCount = subs.where((s) => s.status == 'DONE').length;
    final pct = ((doneCount / subs.length) * 100).round();
    final meta = Map<String, dynamic>.from(parent.metadata)..['subtask_progress'] = pct;
    await dao.upsertItem(parent.copyWith(metadata: meta, updatedAt: DateTime.now().toUtc()));
  }

  Future<void> _recalculateGoalProgress(String goalId) async {
    final goals = await dao.getGoals(userId);
    final goal = goals.where((g) => g.id == goalId).firstOrNull;
    if (goal == null) return;
    final items = (await dao.getItems(userId)).where((i) => i.goalId == goalId && !i.isSubtask).toList();
    if (items.isEmpty) return;
    final done = items.where((i) => i.status == 'DONE').length;
    final pct = ((done / items.length) * 100).round().clamp(0, 100);
    await dao.upsertGoal(goal.copyWith(progressPct: pct, updatedAt: DateTime.now().toUtc()));
  }
}
