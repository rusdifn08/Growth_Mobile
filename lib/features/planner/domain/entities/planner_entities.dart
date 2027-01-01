import 'dart:convert';

enum PlannerWorkspaceView {
  day('Day'),
  threeDay('3-Day'),
  workWeek('Work-Week'),
  fullWeek('Week'),
  month('Month'),
  agenda('Agenda'),
  kanban('Kanban'),
  timeline('Gantt');

  final String label;
  const PlannerWorkspaceView(this.label);
}

enum RecurrenceEditScope {
  thisOnly('Hanya kejadian ini'),
  thisAndFollowing('Kejadian ini & seterusnya'),
  all('Semua kejadian');

  final String label;
  const RecurrenceEditScope(this.label);
}

class SyncStatus {
  final bool isSyncing;
  final int pendingCount;
  final int lastSyncSeq;
  final DateTime? lastSyncedAt;
  final bool isConnected;
  final String? error;

  const SyncStatus({
    this.isSyncing = false,
    this.pendingCount = 0,
    this.lastSyncSeq = 0,
    this.lastSyncedAt,
    this.isConnected = false,
    this.error,
  });

  SyncStatus copyWith({
    bool? isSyncing,
    int? pendingCount,
    int? lastSyncSeq,
    DateTime? lastSyncedAt,
    bool? isConnected,
    String? error,
    bool clearError = false,
  }) {
    return SyncStatus(
      isSyncing: isSyncing ?? this.isSyncing,
      pendingCount: pendingCount ?? this.pendingCount,
      lastSyncSeq: lastSyncSeq ?? this.lastSyncSeq,
      lastSyncedAt: lastSyncedAt ?? this.lastSyncedAt,
      isConnected: isConnected ?? this.isConnected,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

class PlannerGoal {
  final String id;
  final String userId;
  final String? parentGoalId;
  final String title;
  final String? description;
  final String horizon; // YEARLY | QUARTERLY | MONTHLY
  final DateTime? targetDate;
  final int progressPct;
  final String? colorHex;
  final String status; // ACTIVE | COMPLETED | ARCHIVED
  final int version;
  final DateTime updatedAt;
  final DateTime? deletedAt;

  const PlannerGoal({
    required this.id,
    required this.userId,
    this.parentGoalId,
    required this.title,
    this.description,
    this.horizon = 'QUARTERLY',
    this.targetDate,
    this.progressPct = 0,
    this.colorHex,
    this.status = 'ACTIVE',
    this.version = 1,
    required this.updatedAt,
    this.deletedAt,
  });

  PlannerGoal copyWith({
    String? parentGoalId,
    bool clearParentGoalId = false,
    String? title,
    String? description,
    String? horizon,
    DateTime? targetDate,
    int? progressPct,
    String? colorHex,
    String? status,
    int? version,
    DateTime? updatedAt,
    DateTime? deletedAt,
  }) {
    return PlannerGoal(
      id: id,
      userId: userId,
      parentGoalId: clearParentGoalId ? null : (parentGoalId ?? this.parentGoalId),
      title: title ?? this.title,
      description: description ?? this.description,
      horizon: horizon ?? this.horizon,
      targetDate: targetDate ?? this.targetDate,
      progressPct: progressPct ?? this.progressPct,
      colorHex: colorHex ?? this.colorHex,
      status: status ?? this.status,
      version: version ?? this.version,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: deletedAt ?? this.deletedAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'user_id': userId,
        'parent_goal_id': parentGoalId,
        'title': title,
        'description': description,
        'horizon': horizon,
        'target_date': targetDate != null ? _formatDateOnly(targetDate!) : null,
        'progress_pct': progressPct,
        'color_hex': colorHex,
        'status': status,
        'version': version,
        'updated_at': updatedAt.toUtc().toIso8601String(),
        'deleted_at': deletedAt?.toUtc().toIso8601String(),
      };

  Map<String, dynamic> toDbMap() => toJson();

  factory PlannerGoal.fromJson(Map<String, dynamic> json) => PlannerGoal(
        id: json['id'] as String,
        userId: json['user_id'] as String,
        parentGoalId: json['parent_goal_id'] as String?,
        title: json['title'] as String? ?? '',
        description: json['description'] as String?,
        horizon: json['horizon'] as String? ?? 'QUARTERLY',
        targetDate: _parseDate(json['target_date']),
        progressPct: (json['progress_pct'] as num?)?.toInt() ?? 0,
        colorHex: json['color_hex'] as String?,
        status: json['status'] as String? ?? 'ACTIVE',
        version: (json['version'] as num?)?.toInt() ?? 1,
        updatedAt: _parseDate(json['updated_at']) ?? DateTime.now().toUtc(),
        deletedAt: _parseDate(json['deleted_at']),
      );
}

class PlannerProject {
  final String id;
  final String userId;
  final String? goalId;
  final String name;
  final String? icon;
  final String? colorHex;
  final String defaultView; // LIST | KANBAN | TIMELINE
  final bool isArchived;
  final double sortOrder;
  final int version;
  final DateTime updatedAt;
  final DateTime? deletedAt;

  const PlannerProject({
    required this.id,
    required this.userId,
    this.goalId,
    required this.name,
    this.icon,
    this.colorHex,
    this.defaultView = 'LIST',
    this.isArchived = false,
    this.sortOrder = 0.0,
    this.version = 1,
    required this.updatedAt,
    this.deletedAt,
  });

  PlannerProject copyWith({
    String? goalId,
    bool clearGoalId = false,
    String? name,
    String? icon,
    String? colorHex,
    String? defaultView,
    bool? isArchived,
    double? sortOrder,
    int? version,
    DateTime? updatedAt,
    DateTime? deletedAt,
  }) {
    return PlannerProject(
      id: id,
      userId: userId,
      goalId: clearGoalId ? null : (goalId ?? this.goalId),
      name: name ?? this.name,
      icon: icon ?? this.icon,
      colorHex: colorHex ?? this.colorHex,
      defaultView: defaultView ?? this.defaultView,
      isArchived: isArchived ?? this.isArchived,
      sortOrder: sortOrder ?? this.sortOrder,
      version: version ?? this.version,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: deletedAt ?? this.deletedAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'user_id': userId,
        'goal_id': goalId,
        'name': name,
        'icon': icon,
        'color_hex': colorHex,
        'default_view': defaultView,
        'is_archived': isArchived,
        'sort_order': sortOrder,
        'version': version,
        'updated_at': updatedAt.toUtc().toIso8601String(),
        'deleted_at': deletedAt?.toUtc().toIso8601String(),
      };

  Map<String, dynamic> toDbMap() => {
        ...toJson(),
        'is_archived': isArchived ? 1 : 0,
      };

  factory PlannerProject.fromJson(Map<String, dynamic> json) => PlannerProject(
        id: json['id'] as String,
        userId: json['user_id'] as String,
        goalId: json['goal_id'] as String?,
        name: json['name'] as String? ?? '',
        icon: json['icon'] as String?,
        colorHex: json['color_hex'] as String?,
        defaultView: json['default_view'] as String? ?? 'LIST',
        isArchived: json['is_archived'] == true || json['is_archived'] == 1,
        sortOrder: (json['sort_order'] as num?)?.toDouble() ?? 0.0,
        version: (json['version'] as num?)?.toInt() ?? 1,
        updatedAt: _parseDate(json['updated_at']) ?? DateTime.now().toUtc(),
        deletedAt: _parseDate(json['deleted_at']),
      );
}

class PlannerItem {
  final String id;
  final String userId;
  final String? projectId;
  final String? goalId;
  final String? parentItemId;
  final String? materializedPath;

  final String itemType; // TASK | EVENT | TIME_BLOCK | MILESTONE | HABIT_SLOT
  final String title;
  final String? notesMd;
  final String status; // INBOX | TODO | IN_PROGRESS | DONE | CANCELED

  final int priority; // 1..4
  final int impactScore; // 1..10
  final String energyLevel; // DEEP | MEDIUM | SHALLOW | ADMIN
  final bool isHardBlock;

  final DateTime? scheduledStart;
  final DateTime? scheduledEnd;
  final DateTime? dueAt;
  final String timezone;
  final bool isFloatingTime;
  final bool isAllDay;
  final int estimatedMinutes;
  final int actualMinutes;

  final String? rrule;
  final String? recurrenceMasterId;
  final DateTime? originalOccurrenceAt;

  final String? externalProvider;
  final String? externalEventId;
  final String? externalEtag;

  final List<String> tags;
  final Map<String, dynamic> metadata;
  final double sortOrder;
  final Map<String, String> fieldTimestamps;
  final String hlcTimestamp;
  final int version;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? completedAt;
  final DateTime? deletedAt;

  const PlannerItem({
    required this.id,
    required this.userId,
    this.projectId,
    this.goalId,
    this.parentItemId,
    this.materializedPath,
    this.itemType = 'TASK',
    required this.title,
    this.notesMd,
    this.status = 'TODO',
    this.priority = 2,
    this.impactScore = 5,
    this.energyLevel = 'MEDIUM',
    this.isHardBlock = false,
    this.scheduledStart,
    this.scheduledEnd,
    this.dueAt,
    this.timezone = 'Asia/Jakarta',
    this.isFloatingTime = false,
    this.isAllDay = false,
    this.estimatedMinutes = 30,
    this.actualMinutes = 0,
    this.rrule,
    this.recurrenceMasterId,
    this.originalOccurrenceAt,
    this.externalProvider,
    this.externalEventId,
    this.externalEtag,
    this.tags = const [],
    this.metadata = const {},
    this.sortOrder = 0.0,
    this.fieldTimestamps = const {},
    required this.hlcTimestamp,
    this.version = 1,
    required this.createdAt,
    required this.updatedAt,
    this.completedAt,
    this.deletedAt,
  });

  bool get isCompleted => status == 'DONE';
  bool get isRecurring => rrule != null && rrule!.trim().isNotEmpty;
  bool get isScheduled => scheduledStart != null;
  bool get isSubtask => parentItemId != null;

  PlannerItem copyWith({
    String? projectId,
    bool clearProjectId = false,
    String? goalId,
    bool clearGoalId = false,
    String? parentItemId,
    bool clearParentItemId = false,
    String? materializedPath,
    String? itemType,
    String? title,
    String? notesMd,
    bool clearNotesMd = false,
    String? status,
    int? priority,
    int? impactScore,
    String? energyLevel,
    bool? isHardBlock,
    DateTime? scheduledStart,
    bool clearScheduledStart = false,
    DateTime? scheduledEnd,
    bool clearScheduledEnd = false,
    DateTime? dueAt,
    bool clearDueAt = false,
    String? timezone,
    bool? isFloatingTime,
    bool? isAllDay,
    int? estimatedMinutes,
    int? actualMinutes,
    String? rrule,
    bool clearRrule = false,
    String? recurrenceMasterId,
    DateTime? originalOccurrenceAt,
    String? externalProvider,
    String? externalEventId,
    String? externalEtag,
    List<String>? tags,
    Map<String, dynamic>? metadata,
    double? sortOrder,
    Map<String, String>? fieldTimestamps,
    String? hlcTimestamp,
    int? version,
    DateTime? updatedAt,
    DateTime? completedAt,
    bool clearCompletedAt = false,
    DateTime? deletedAt,
  }) {
    return PlannerItem(
      id: id,
      userId: userId,
      projectId: clearProjectId ? null : (projectId ?? this.projectId),
      goalId: clearGoalId ? null : (goalId ?? this.goalId),
      parentItemId: clearParentItemId ? null : (parentItemId ?? this.parentItemId),
      materializedPath: materializedPath ?? this.materializedPath,
      itemType: itemType ?? this.itemType,
      title: title ?? this.title,
      notesMd: clearNotesMd ? null : (notesMd ?? this.notesMd),
      status: status ?? this.status,
      priority: priority ?? this.priority,
      impactScore: impactScore ?? this.impactScore,
      energyLevel: energyLevel ?? this.energyLevel,
      isHardBlock: isHardBlock ?? this.isHardBlock,
      scheduledStart: clearScheduledStart ? null : (scheduledStart ?? this.scheduledStart),
      scheduledEnd: clearScheduledEnd ? null : (scheduledEnd ?? this.scheduledEnd),
      dueAt: clearDueAt ? null : (dueAt ?? this.dueAt),
      timezone: timezone ?? this.timezone,
      isFloatingTime: isFloatingTime ?? this.isFloatingTime,
      isAllDay: isAllDay ?? this.isAllDay,
      estimatedMinutes: estimatedMinutes ?? this.estimatedMinutes,
      actualMinutes: actualMinutes ?? this.actualMinutes,
      rrule: clearRrule ? null : (rrule ?? this.rrule),
      recurrenceMasterId: recurrenceMasterId ?? this.recurrenceMasterId,
      originalOccurrenceAt: originalOccurrenceAt ?? this.originalOccurrenceAt,
      externalProvider: externalProvider ?? this.externalProvider,
      externalEventId: externalEventId ?? this.externalEventId,
      externalEtag: externalEtag ?? this.externalEtag,
      tags: tags ?? this.tags,
      metadata: metadata ?? this.metadata,
      sortOrder: sortOrder ?? this.sortOrder,
      fieldTimestamps: fieldTimestamps ?? this.fieldTimestamps,
      hlcTimestamp: hlcTimestamp ?? this.hlcTimestamp,
      version: version ?? this.version,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      completedAt: clearCompletedAt ? null : (completedAt ?? this.completedAt),
      deletedAt: deletedAt ?? this.deletedAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'user_id': userId,
        'project_id': projectId,
        'goal_id': goalId,
        'parent_item_id': parentItemId,
        'materialized_path': materializedPath,
        'item_type': itemType,
        'title': title,
        'notes_md': notesMd,
        'status': status,
        'priority': priority,
        'impact_score': impactScore,
        'energy_level': energyLevel,
        'is_hard_block': isHardBlock,
        'scheduled_start': scheduledStart?.toUtc().toIso8601String(),
        'scheduled_end': scheduledEnd?.toUtc().toIso8601String(),
        'due_at': dueAt?.toUtc().toIso8601String(),
        'timezone': timezone,
        'is_floating_time': isFloatingTime,
        'is_all_day': isAllDay,
        'estimated_minutes': estimatedMinutes,
        'actual_minutes': actualMinutes,
        'rrule': rrule,
        'recurrence_master_id': recurrenceMasterId,
        'original_occurrence_at': originalOccurrenceAt?.toUtc().toIso8601String(),
        'external_provider': externalProvider,
        'external_event_id': externalEventId,
        'external_etag': externalEtag,
        'tags': tags,
        'metadata': metadata,
        'sort_order': sortOrder,
        'field_timestamps': fieldTimestamps,
        'hlc_timestamp': hlcTimestamp,
        'version': version,
        'created_at': createdAt.toUtc().toIso8601String(),
        'updated_at': updatedAt.toUtc().toIso8601String(),
        'completed_at': completedAt?.toUtc().toIso8601String(),
        'deleted_at': deletedAt?.toUtc().toIso8601String(),
      };

  Map<String, dynamic> toDbMap() => {
        ...toJson(),
        'is_hard_block': isHardBlock ? 1 : 0,
        'is_floating_time': isFloatingTime ? 1 : 0,
        'is_all_day': isAllDay ? 1 : 0,
        'tags': jsonEncode(tags),
        'metadata': jsonEncode(metadata),
        'field_timestamps': jsonEncode(fieldTimestamps),
      };

  factory PlannerItem.fromJson(Map<String, dynamic> json) {
    final now = DateTime.now().toUtc();
    return PlannerItem(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      projectId: json['project_id'] as String?,
      goalId: json['goal_id'] as String?,
      parentItemId: json['parent_item_id'] as String?,
      materializedPath: json['materialized_path'] as String?,
      itemType: json['item_type'] as String? ?? 'TASK',
      title: json['title'] as String? ?? '',
      notesMd: json['notes_md'] as String?,
      status: json['status'] as String? ?? 'TODO',
      priority: (json['priority'] as num?)?.toInt() ?? 2,
      impactScore: (json['impact_score'] as num?)?.toInt() ?? 5,
      energyLevel: json['energy_level'] as String? ?? 'MEDIUM',
      isHardBlock: json['is_hard_block'] == true || json['is_hard_block'] == 1,
      scheduledStart: _parseDate(json['scheduled_start']),
      scheduledEnd: _parseDate(json['scheduled_end']),
      dueAt: _parseDate(json['due_at']),
      timezone: json['timezone'] as String? ?? 'Asia/Jakarta',
      isFloatingTime: json['is_floating_time'] == true || json['is_floating_time'] == 1,
      isAllDay: json['is_all_day'] == true || json['is_all_day'] == 1,
      estimatedMinutes: (json['estimated_minutes'] as num?)?.toInt() ?? 30,
      actualMinutes: (json['actual_minutes'] as num?)?.toInt() ?? 0,
      rrule: json['rrule'] as String?,
      recurrenceMasterId: json['recurrence_master_id'] as String?,
      originalOccurrenceAt: _parseDate(json['original_occurrence_at']),
      externalProvider: json['external_provider'] as String?,
      externalEventId: json['external_event_id'] as String?,
      externalEtag: json['external_etag'] as String?,
      tags: _parseStringList(json['tags']),
      metadata: _parseMap(json['metadata']),
      sortOrder: (json['sort_order'] as num?)?.toDouble() ?? 0.0,
      fieldTimestamps: _parseStringMap(json['field_timestamps']),
      hlcTimestamp: json['hlc_timestamp'] as String? ?? '0-0-local',
      version: (json['version'] as num?)?.toInt() ?? 1,
      createdAt: _parseDate(json['created_at']) ?? now,
      updatedAt: _parseDate(json['updated_at']) ?? now,
      completedAt: _parseDate(json['completed_at']),
      deletedAt: _parseDate(json['deleted_at']),
    );
  }
}

class PlannerDependency {
  final String id;
  final String userId;
  final String predecessorId;
  final String successorId;
  final String dependencyType; // FS | SS | FF
  final int lagMinutes;
  final DateTime createdAt;
  final DateTime? deletedAt;

  const PlannerDependency({
    required this.id,
    required this.userId,
    required this.predecessorId,
    required this.successorId,
    this.dependencyType = 'FS',
    this.lagMinutes = 0,
    required this.createdAt,
    this.deletedAt,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'user_id': userId,
        'predecessor_id': predecessorId,
        'successor_id': successorId,
        'dependency_type': dependencyType,
        'lag_minutes': lagMinutes,
        'created_at': createdAt.toUtc().toIso8601String(),
        'deleted_at': deletedAt?.toUtc().toIso8601String(),
      };

  Map<String, dynamic> toDbMap() => toJson();

  factory PlannerDependency.fromJson(Map<String, dynamic> json) => PlannerDependency(
        id: json['id'] as String,
        userId: json['user_id'] as String,
        predecessorId: json['predecessor_id'] as String,
        successorId: json['successor_id'] as String,
        dependencyType: json['dependency_type'] as String? ?? 'FS',
        lagMinutes: (json['lag_minutes'] as num?)?.toInt() ?? 0,
        createdAt: _parseDate(json['created_at']) ?? DateTime.now().toUtc(),
        deletedAt: _parseDate(json['deleted_at']),
      );
}

class PlannerRitual {
  final String id;
  final String userId;
  final String ritualType; // DAILY_STARTUP | DAILY_SHUTDOWN | WEEKLY_REVIEW
  final DateTime ritualDate;
  final List<String> mitItemIds;
  final int? energyRating;
  final String? reflectionMd;
  final int plannedMinutes;
  final int completedMinutes;
  final DateTime? completedAt;
  final DateTime updatedAt;

  const PlannerRitual({
    required this.id,
    required this.userId,
    required this.ritualType,
    required this.ritualDate,
    this.mitItemIds = const [],
    this.energyRating,
    this.reflectionMd,
    this.plannedMinutes = 0,
    this.completedMinutes = 0,
    this.completedAt,
    required this.updatedAt,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'user_id': userId,
        'ritual_type': ritualType,
        'ritual_date': _formatDateOnly(ritualDate),
        'mit_item_ids': mitItemIds,
        'energy_rating': energyRating,
        'reflection_md': reflectionMd,
        'planned_minutes': plannedMinutes,
        'completed_minutes': completedMinutes,
        'completed_at': completedAt?.toUtc().toIso8601String(),
        'updated_at': updatedAt.toUtc().toIso8601String(),
      };

  Map<String, dynamic> toDbMap() => {
        ...toJson(),
        'mit_item_ids': jsonEncode(mitItemIds),
      };

  factory PlannerRitual.fromJson(Map<String, dynamic> json) => PlannerRitual(
        id: json['id'] as String,
        userId: json['user_id'] as String,
        ritualType: json['ritual_type'] as String? ?? 'DAILY_STARTUP',
        ritualDate: _parseDate(json['ritual_date']) ?? DateTime.now(),
        mitItemIds: _parseStringList(json['mit_item_ids']),
        energyRating: (json['energy_rating'] as num?)?.toInt(),
        reflectionMd: json['reflection_md'] as String?,
        plannedMinutes: (json['planned_minutes'] as num?)?.toInt() ?? 0,
        completedMinutes: (json['completed_minutes'] as num?)?.toInt() ?? 0,
        completedAt: _parseDate(json['completed_at']),
        updatedAt: _parseDate(json['updated_at']) ?? DateTime.now().toUtc(),
      );
}

class EnergyWindow {
  final String label;
  final String energyLevel; // DEEP | MEDIUM | SHALLOW | ADMIN
  final int startMinute;
  final int endMinute;

  const EnergyWindow({
    required this.label,
    required this.energyLevel,
    required this.startMinute,
    required this.endMinute,
  });

  Map<String, dynamic> toJson() => {
        'label': label,
        'energy_level': energyLevel,
        'start_minute': startMinute,
        'end_minute': endMinute,
      };

  factory EnergyWindow.fromJson(Map<String, dynamic> json) => EnergyWindow(
        label: json['label'] as String? ?? 'Focus',
        energyLevel: json['energy_level'] as String? ?? 'MEDIUM',
        startMinute: (json['start_minute'] as num?)?.toInt() ?? 480,
        endMinute: (json['end_minute'] as num?)?.toInt() ?? 660,
      );
}

class EnergyProfile {
  final String userId;
  final int workStartMinute;
  final int workEndMinute;
  final int bufferMinutes;
  final bool allowAutoSplit;
  final List<EnergyWindow> windows;
  final DateTime updatedAt;

  const EnergyProfile({
    required this.userId,
    this.workStartMinute = 480,
    this.workEndMinute = 1080,
    this.bufferMinutes = 10,
    this.allowAutoSplit = true,
    required this.windows,
    required this.updatedAt,
  });

  factory EnergyProfile.defaultFor(String userId) => EnergyProfile(
        userId: userId,
        workStartMinute: 8 * 60,
        workEndMinute: 18 * 60,
        bufferMinutes: 10,
        allowAutoSplit: true,
        windows: const [
          EnergyWindow(
            label: 'Peak Deep Work',
            energyLevel: 'DEEP',
            startMinute: 8 * 60,
            endMinute: 11 * 60 + 30,
          ),
          EnergyWindow(
            label: 'Collaborative / Medium',
            energyLevel: 'MEDIUM',
            startMinute: 13 * 60,
            endMinute: 16 * 60,
          ),
          EnergyWindow(
            label: 'Shallow & Admin',
            energyLevel: 'SHALLOW',
            startMinute: 16 * 60,
            endMinute: 18 * 60,
          ),
        ],
        updatedAt: DateTime.now().toUtc(),
      );

  EnergyProfile copyWith({
    int? workStartMinute,
    int? workEndMinute,
    int? bufferMinutes,
    bool? allowAutoSplit,
    List<EnergyWindow>? windows,
    DateTime? updatedAt,
  }) {
    return EnergyProfile(
      userId: userId,
      workStartMinute: workStartMinute ?? this.workStartMinute,
      workEndMinute: workEndMinute ?? this.workEndMinute,
      bufferMinutes: bufferMinutes ?? this.bufferMinutes,
      allowAutoSplit: allowAutoSplit ?? this.allowAutoSplit,
      windows: windows ?? this.windows,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'user_id': userId,
        'work_start_minute': workStartMinute,
        'work_end_minute': workEndMinute,
        'buffer_minutes': bufferMinutes,
        'allow_auto_split': allowAutoSplit,
        'windows': windows.map((w) => w.toJson()).toList(),
        'updated_at': updatedAt.toUtc().toIso8601String(),
      };

  Map<String, dynamic> toDbMap() => {
        'user_id': userId,
        'work_start_minute': workStartMinute,
        'work_end_minute': workEndMinute,
        'buffer_minutes': bufferMinutes,
        'allow_auto_split': allowAutoSplit ? 1 : 0,
        'windows': jsonEncode(windows.map((w) => w.toJson()).toList()),
        'updated_at': updatedAt.toUtc().toIso8601String(),
      };

  factory EnergyProfile.fromJson(Map<String, dynamic> json) {
    final rawWindows = json['windows'];
    List<EnergyWindow> parsedWindows = [];
    if (rawWindows is String && rawWindows.isNotEmpty) {
      final decoded = jsonDecode(rawWindows);
      if (decoded is List) {
        parsedWindows = decoded
            .whereType<Map<String, dynamic>>()
            .map(EnergyWindow.fromJson)
            .toList();
      }
    } else if (rawWindows is List) {
      parsedWindows = rawWindows
          .whereType<Map<String, dynamic>>()
          .map(EnergyWindow.fromJson)
          .toList();
    }
    return EnergyProfile(
      userId: json['user_id'] as String,
      workStartMinute: (json['work_start_minute'] as num?)?.toInt() ?? 480,
      workEndMinute: (json['work_end_minute'] as num?)?.toInt() ?? 1080,
      bufferMinutes: (json['buffer_minutes'] as num?)?.toInt() ?? 10,
      allowAutoSplit: json['allow_auto_split'] == true || json['allow_auto_split'] == 1,
      windows: parsedWindows.isEmpty
          ? EnergyProfile.defaultFor(json['user_id'] as String).windows
          : parsedWindows,
      updatedAt: _parseDate(json['updated_at']) ?? DateTime.now().toUtc(),
    );
  }
}

class CalendarOccurrence {
  final String instanceKey;
  final PlannerItem item;
  final DateTime start;
  final DateTime end;
  final bool isVirtual;

  const CalendarOccurrence({
    required this.instanceKey,
    required this.item,
    required this.start,
    required this.end,
    this.isVirtual = false,
  });

  int get durationMinutes => end.difference(start).inMinutes.clamp(15, 24 * 60);
}

class CapacityMetrics {
  final int plannedMinutes;
  final int availableMinutes;
  final int bufferMinutes;
  final int effectiveAvailableMinutes;
  final double utilizationRatio;
  final String status; // OPTIMAL | HIGH_LOAD | OVERCOMMITTED

  const CapacityMetrics({
    required this.plannedMinutes,
    required this.availableMinutes,
    required this.bufferMinutes,
    required this.effectiveAvailableMinutes,
    required this.utilizationRatio,
    required this.status,
  });
}

class ScheduledPlacement {
  final String itemId;
  final String title;
  final String energyLevel;
  final double priorityScore;
  final DateTime scheduledStart;
  final DateTime scheduledEnd;
  final int chunkIndex;
  final int chunkCount;
  final bool matchedEnergyWindow;

  const ScheduledPlacement({
    required this.itemId,
    required this.title,
    required this.energyLevel,
    required this.priorityScore,
    required this.scheduledStart,
    required this.scheduledEnd,
    this.chunkIndex = 0,
    this.chunkCount = 1,
    this.matchedEnergyWindow = true,
  });

  factory ScheduledPlacement.fromJson(Map<String, dynamic> json) => ScheduledPlacement(
        itemId: json['item_id'] as String,
        title: json['title'] as String? ?? '',
        energyLevel: json['energy_level'] as String? ?? 'MEDIUM',
        priorityScore: (json['priority_score'] as num?)?.toDouble() ?? 0.0,
        scheduledStart: DateTime.parse(json['scheduled_start'] as String).toLocal(),
        scheduledEnd: DateTime.parse(json['scheduled_end'] as String).toLocal(),
        chunkIndex: (json['chunk_index'] as num?)?.toInt() ?? 0,
        chunkCount: (json['chunk_count'] as num?)?.toInt() ?? 1,
        matchedEnergyWindow: json['matched_energy_window'] == true,
      );
}

class AutoPlanProposal {
  final DateTime date;
  final List<ScheduledPlacement> placements;
  final List<String> unscheduledItemIds;
  final CapacityMetrics capacity;
  final bool fromServer;

  const AutoPlanProposal({
    required this.date,
    required this.placements,
    required this.unscheduledItemIds,
    required this.capacity,
    this.fromServer = false,
  });
}

class GoalContribution {
  final String goalId;
  final String title;
  final String colorHex;
  final int plannedMinutes;
  final int actualMinutes;
  final int completedCount;
  final int totalCount;

  const GoalContribution({
    required this.goalId,
    required this.title,
    required this.colorHex,
    required this.plannedMinutes,
    required this.actualMinutes,
    required this.completedCount,
    required this.totalCount,
  });
}

class PlannerAnalyticsSummary {
  final int plannedMinutes;
  final int actualMinutes;
  final double estimationAccuracyPct;
  final int completedTasks;
  final int totalTasks;
  final int deepWorkMinutes;
  final double deepWorkRatio;
  final double focusScore;
  final Map<String, int> energyBreakdownMinutes;
  final List<GoalContribution> goalContributions;
  final CapacityMetrics capacity;

  const PlannerAnalyticsSummary({
    required this.plannedMinutes,
    required this.actualMinutes,
    required this.estimationAccuracyPct,
    required this.completedTasks,
    required this.totalTasks,
    required this.deepWorkMinutes,
    required this.deepWorkRatio,
    required this.focusScore,
    required this.energyBreakdownMinutes,
    required this.goalContributions,
    required this.capacity,
  });
}

class PlannerBlueprintTask {
  final String title;
  final int dayOffset;
  final int startHour;
  final int durationMinutes;
  final int priority;
  final String energyLevel;

  const PlannerBlueprintTask({
    required this.title,
    required this.dayOffset,
    required this.startHour,
    required this.durationMinutes,
    this.priority = 2,
    this.energyLevel = 'MEDIUM',
  });
}

class PlannerBlueprint {
  final String id;
  final String title;
  final String description;
  final String colorHex;
  final List<PlannerBlueprintTask> tasks;

  const PlannerBlueprint({
    required this.id,
    required this.title,
    required this.description,
    required this.colorHex,
    required this.tasks,
  });

  static const List<PlannerBlueprint> builtIns = [
    PlannerBlueprint(
      id: 'bp_launch_sprint',
      title: 'Product Launch Sprint',
      description: '5-day workflow from architecture QA to release & retro.',
      colorHex: '#6B4EFF',
      tasks: [
        PlannerBlueprintTask(
          title: 'Finalize release scope & blockers',
          dayOffset: 0,
          startHour: 9,
          durationMinutes: 60,
          priority: 1,
          energyLevel: 'DEEP',
        ),
        PlannerBlueprintTask(
          title: 'Run end-to-end QA checklist',
          dayOffset: 1,
          startHour: 10,
          durationMinutes: 90,
          priority: 1,
          energyLevel: 'MEDIUM',
        ),
        PlannerBlueprintTask(
          title: 'Prepare launch notes & assets',
          dayOffset: 2,
          startHour: 14,
          durationMinutes: 60,
          priority: 2,
          energyLevel: 'SHALLOW',
        ),
        PlannerBlueprintTask(
          title: 'Deploy & monitor production metrics',
          dayOffset: 3,
          startHour: 9,
          durationMinutes: 90,
          priority: 1,
          energyLevel: 'DEEP',
        ),
        PlannerBlueprintTask(
          title: 'Post-launch retrospective',
          dayOffset: 4,
          startHour: 15,
          durationMinutes: 45,
          priority: 3,
          energyLevel: 'ADMIN',
        ),
      ],
    ),
    PlannerBlueprint(
      id: 'bp_deep_research',
      title: 'Deep Research Paper',
      description: 'Structured literature synthesis, outline, draft, and review.',
      colorHex: '#0EA5E9',
      tasks: [
        PlannerBlueprintTask(
          title: 'Literature scan & key citations',
          dayOffset: 0,
          startHour: 8,
          durationMinutes: 90,
          priority: 2,
          energyLevel: 'DEEP',
        ),
        PlannerBlueprintTask(
          title: 'Outline thesis & evidence map',
          dayOffset: 1,
          startHour: 8,
          durationMinutes: 60,
          priority: 1,
          energyLevel: 'DEEP',
        ),
        PlannerBlueprintTask(
          title: 'Draft core sections',
          dayOffset: 2,
          startHour: 9,
          durationMinutes: 120,
          priority: 1,
          energyLevel: 'DEEP',
        ),
        PlannerBlueprintTask(
          title: 'Edit clarity & format references',
          dayOffset: 3,
          startHour: 14,
          durationMinutes: 60,
          priority: 2,
          energyLevel: 'MEDIUM',
        ),
      ],
    ),
    PlannerBlueprint(
      id: 'bp_content_pipeline',
      title: 'Weekly Content Pipeline',
      description: 'Ideation, scripting, production, and distribution.',
      colorHex: '#F97316',
      tasks: [
        PlannerBlueprintTask(
          title: 'Brainstorm hooks & topic angle',
          dayOffset: 0,
          startHour: 9,
          durationMinutes: 45,
          priority: 2,
          energyLevel: 'MEDIUM',
        ),
        PlannerBlueprintTask(
          title: 'Write script & outline visuals',
          dayOffset: 1,
          startHour: 9,
          durationMinutes: 90,
          priority: 1,
          energyLevel: 'DEEP',
        ),
        PlannerBlueprintTask(
          title: 'Record / design draft',
          dayOffset: 2,
          startHour: 13,
          durationMinutes: 90,
          priority: 2,
          energyLevel: 'MEDIUM',
        ),
        PlannerBlueprintTask(
          title: 'Schedule publishing & community reply',
          dayOffset: 4,
          startHour: 16,
          durationMinutes: 30,
          priority: 3,
          energyLevel: 'SHALLOW',
        ),
      ],
    ),
  ];
}

String _formatDateOnly(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

DateTime? _parseDate(dynamic value) {
  if (value == null) return null;
  if (value is DateTime) return value;
  final s = value.toString();
  if (s.isEmpty) return null;
  return DateTime.tryParse(s);
}

List<String> _parseStringList(dynamic value) {
  if (value == null) return const [];
  if (value is List) return value.map((e) => e.toString()).toList();
  if (value is String && value.isNotEmpty) {
    try {
      final decoded = jsonDecode(value);
      if (decoded is List) return decoded.map((e) => e.toString()).toList();
    } catch (_) {}
  }
  return const [];
}

Map<String, dynamic> _parseMap(dynamic value) {
  if (value == null) return const {};
  if (value is Map<String, dynamic>) return value;
  if (value is Map) return value.map((k, v) => MapEntry(k.toString(), v));
  if (value is String && value.isNotEmpty) {
    try {
      final decoded = jsonDecode(value);
      if (decoded is Map) {
        return decoded.map((k, v) => MapEntry(k.toString(), v));
      }
    } catch (_) {}
  }
  return const {};
}

Map<String, String> _parseStringMap(dynamic value) {
  final raw = _parseMap(value);
  return raw.map((k, v) => MapEntry(k, v?.toString() ?? ''));
}
