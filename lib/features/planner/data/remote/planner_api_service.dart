import 'package:dio/dio.dart';
import '../../../../core/network/api_client.dart';
import '../../domain/entities/planner_entities.dart';

class PlannerPushResponse {
  final int appliedCount;
  final int latestSyncSeq;
  final bool idempotentReplay;

  const PlannerPushResponse({
    required this.appliedCount,
    required this.latestSyncSeq,
    this.idempotentReplay = false,
  });
}

class PlannerPullResponse {
  final List<PlannerItem> items;
  final List<PlannerProject> projects;
  final List<PlannerGoal> goals;
  final List<PlannerDependency> dependencies;
  final List<PlannerRitual> rituals;
  final int latestSyncSeq;
  final bool hasMore;

  const PlannerPullResponse({
    required this.items,
    required this.projects,
    required this.goals,
    required this.dependencies,
    required this.rituals,
    required this.latestSyncSeq,
    required this.hasMore,
  });
}

class ExternalConnectResult {
  final String provider;
  final bool configured;
  final String status;
  final String? authUrl;
  final String message;

  const ExternalConnectResult({
    required this.provider,
    required this.configured,
    required this.status,
    this.authUrl,
    required this.message,
  });
}

class PlannerApiService {
  final Dio _dio;

  PlannerApiService({Dio? dio}) : _dio = dio ?? ApiClient.dio;

  Future<PlannerPushResponse> pushBatch({
    required List<Map<String, dynamic>> mutations,
    required String idempotencyKey,
  }) async {
    final res = await _dio.post(
      '/v1/planner/sync/push',
      data: {'mutations': mutations},
      options: Options(headers: {'X-Idempotency-Key': idempotencyKey}),
    );
    final data = res.data as Map<String, dynamic>;
    return PlannerPushResponse(
      appliedCount: (data['applied_count'] as num?)?.toInt() ?? 0,
      latestSyncSeq: (data['latest_sync_seq'] as num?)?.toInt() ?? 0,
      idempotentReplay: data['idempotent_replay'] == true,
    );
  }

  Future<PlannerPullResponse> pullDelta({
    required int sinceSeq,
    int limit = 500,
  }) async {
    final res = await _dio.get(
      '/v1/planner/sync/pull',
      queryParameters: {'since_seq': sinceSeq, 'limit': limit},
    );
    final data = res.data as Map<String, dynamic>;
    return PlannerPullResponse(
      items: _parseList(data['items'], PlannerItem.fromJson),
      projects: _parseList(data['projects'], PlannerProject.fromJson),
      goals: _parseList(data['goals'], PlannerGoal.fromJson),
      dependencies: _parseList(data['dependencies'], PlannerDependency.fromJson),
      rituals: _parseList(data['rituals'], PlannerRitual.fromJson),
      latestSyncSeq: (data['latest_sync_seq'] as num?)?.toInt() ?? sinceSeq,
      hasMore: data['has_more'] == true,
    );
  }

  Future<AutoPlanProposal> autoPlan({
    required DateTime date,
    bool dryRun = true,
  }) async {
    final dateStr =
        '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
    final res = await _dio.post(
      '/v1/planner/scheduler/auto-plan',
      data: {'date': dateStr, 'dry_run': dryRun},
    );
    final data = res.data as Map<String, dynamic>;
    final plan = data['plan'] as Map<String, dynamic>;
    final cap = plan['capacity'] as Map<String, dynamic>;
    final placements = ((plan['placements'] as List?) ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(ScheduledPlacement.fromJson)
        .toList();
    final unscheduled = ((plan['unscheduled_item_ids'] as List?) ?? const [])
        .map((e) => e.toString())
        .toList();
    return AutoPlanProposal(
      date: date,
      placements: placements,
      unscheduledItemIds: unscheduled,
      capacity: CapacityMetrics(
        plannedMinutes: (cap['planned_minutes'] as num?)?.toInt() ?? 0,
        availableMinutes: (cap['available_minutes'] as num?)?.toInt() ?? 0,
        bufferMinutes: (cap['buffer_minutes'] as num?)?.toInt() ?? 0,
        effectiveAvailableMinutes:
            (cap['effective_available_minutes'] as num?)?.toInt() ?? 1,
        utilizationRatio: (cap['utilization_ratio'] as num?)?.toDouble() ?? 0.0,
        status: cap['status']?.toString() ?? 'OPTIMAL',
      ),
      fromServer: true,
    );
  }

  Future<List<ScheduledPlacement>> rollover({bool dryRun = true}) async {
    final res = await _dio.post(
      '/v1/planner/scheduler/rollover',
      data: {'dry_run': dryRun},
    );
    final data = res.data as Map<String, dynamic>;
    final rollover = data['rollover'] as Map<String, dynamic>;
    return ((rollover['placements'] as List?) ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(ScheduledPlacement.fromJson)
        .toList();
  }

  Future<void> logFocusMinutes(String itemId, int minutes) async {
    await _dio.post(
      '/v1/planner/items/$itemId/focus-log',
      data: {'minutes': minutes},
    );
  }

  Future<void> updateEnergyProfile(EnergyProfile profile) async {
    await _dio.put(
      '/v1/planner/energy-profile',
      data: {
        'work_start_minute': profile.workStartMinute,
        'work_end_minute': profile.workEndMinute,
        'buffer_minutes': profile.bufferMinutes,
        'allow_auto_split': profile.allowAutoSplit,
        'windows': profile.windows.map((w) => w.toJson()).toList(),
      },
    );
  }

  Future<ExternalConnectResult> connectExternalCalendar(String provider) async {
    final res = await _dio.post(
      '/v1/planner/integrations/${provider.toLowerCase()}/connect',
      data: <String, dynamic>{},
    );
    final data = res.data as Map<String, dynamic>;
    return ExternalConnectResult(
      provider: data['provider']?.toString() ?? provider.toUpperCase(),
      configured: data['configured'] == true,
      status: data['status']?.toString() ?? 'UNKNOWN',
      authUrl: data['auth_url']?.toString(),
      message: data['message']?.toString() ?? '',
    );
  }

  static List<T> _parseList<T>(
    dynamic raw,
    T Function(Map<String, dynamic>) fromJson,
  ) {
    if (raw is! List) return const [];
    return raw.whereType<Map<String, dynamic>>().map(fromJson).toList();
  }
}
