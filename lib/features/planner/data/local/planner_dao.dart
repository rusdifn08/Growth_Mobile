import 'dart:async';
import 'dart:convert';
import 'package:sqflite/sqflite.dart';
import '../../domain/entities/planner_entities.dart';
import '../../domain/services/hlc_clock.dart';
import 'planner_database.dart';

class OutboxEntry {
  final String id;
  final String userId;
  final String entityType;
  final String entityId;
  final String operation;
  final Map<String, dynamic> payload;
  final String idempotencyKey;
  final String createdAt;
  final int retryCount;

  const OutboxEntry({
    required this.id,
    required this.userId,
    required this.entityType,
    required this.entityId,
    required this.operation,
    required this.payload,
    required this.idempotencyKey,
    required this.createdAt,
    required this.retryCount,
  });

  Map<String, dynamic> toMutationJson() => {
        'entity_type': entityType,
        'operation': operation,
        'entity_id': entityId,
        'payload': payload,
      };
}

class PlannerDao {
  final PlannerDatabase _plannerDb;
  final StreamController<void> _changes = StreamController<void>.broadcast();

  PlannerDao(this._plannerDb);

  Stream<void> get onChanged => _changes.stream;

  void _notify() {
    if (!_changes.isClosed) {
      _changes.add(null);
    }
  }

  void dispose() {
    _changes.close();
  }

  // ---------- Reactive Watch Streams ----------

  Stream<List<PlannerItem>> watchItems(String userId) async* {
    yield await getItems(userId);
    await for (final _ in _changes.stream) {
      yield await getItems(userId);
    }
  }

  Stream<List<PlannerGoal>> watchGoals(String userId) async* {
    yield await getGoals(userId);
    await for (final _ in _changes.stream) {
      yield await getGoals(userId);
    }
  }

  Stream<List<PlannerProject>> watchProjects(String userId) async* {
    yield await getProjects(userId);
    await for (final _ in _changes.stream) {
      yield await getProjects(userId);
    }
  }

  Stream<List<PlannerDependency>> watchDependencies(String userId) async* {
    yield await getDependencies(userId);
    await for (final _ in _changes.stream) {
      yield await getDependencies(userId);
    }
  }

  Stream<List<PlannerRitual>> watchRituals(String userId) async* {
    yield await getRituals(userId);
    await for (final _ in _changes.stream) {
      yield await getRituals(userId);
    }
  }

  Stream<EnergyProfile> watchEnergyProfile(String userId) async* {
    yield await getEnergyProfile(userId);
    await for (final _ in _changes.stream) {
      yield await getEnergyProfile(userId);
    }
  }

  Stream<int> watchPendingOutboxCount(String userId) async* {
    yield await getPendingOutboxCount(userId);
    await for (final _ in _changes.stream) {
      yield await getPendingOutboxCount(userId);
    }
  }

  // ---------- Reads ----------

  Future<List<PlannerItem>> getItems(String userId) async {
    final db = await _plannerDb.database;
    final rows = await db.query(
      'planner_items',
      where: 'user_id = ? AND deleted_at IS NULL',
      whereArgs: [userId],
      orderBy: 'sort_order ASC, created_at ASC',
    );
    return rows.map(PlannerItem.fromJson).toList();
  }

  Future<PlannerItem?> getItemById(String userId, String id) async {
    final db = await _plannerDb.database;
    final rows = await db.query(
      'planner_items',
      where: 'user_id = ? AND id = ?',
      whereArgs: [userId, id],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return PlannerItem.fromJson(rows.first);
  }

  Future<List<PlannerGoal>> getGoals(String userId) async {
    final db = await _plannerDb.database;
    final rows = await db.query(
      'planner_goals',
      where: 'user_id = ? AND deleted_at IS NULL',
      whereArgs: [userId],
      orderBy: 'target_date ASC, title ASC',
    );
    return rows.map(PlannerGoal.fromJson).toList();
  }

  Future<List<PlannerProject>> getProjects(String userId) async {
    final db = await _plannerDb.database;
    final rows = await db.query(
      'planner_projects',
      where: 'user_id = ? AND deleted_at IS NULL',
      whereArgs: [userId],
      orderBy: 'sort_order ASC, name ASC',
    );
    return rows.map(PlannerProject.fromJson).toList();
  }

  Future<List<PlannerDependency>> getDependencies(String userId) async {
    final db = await _plannerDb.database;
    final rows = await db.query(
      'planner_dependencies',
      where: 'user_id = ? AND deleted_at IS NULL',
      whereArgs: [userId],
    );
    return rows.map(PlannerDependency.fromJson).toList();
  }

  Future<List<PlannerRitual>> getRituals(String userId) async {
    final db = await _plannerDb.database;
    final rows = await db.query(
      'planner_rituals',
      where: 'user_id = ?',
      whereArgs: [userId],
      orderBy: 'ritual_date DESC',
    );
    return rows.map(PlannerRitual.fromJson).toList();
  }

  Future<EnergyProfile> getEnergyProfile(String userId) async {
    final db = await _plannerDb.database;
    final rows = await db.query(
      'planner_energy_profiles',
      where: 'user_id = ?',
      whereArgs: [userId],
      limit: 1,
    );
    if (rows.isEmpty) return EnergyProfile.defaultFor(userId);
    return EnergyProfile.fromJson(rows.first);
  }

  Future<List<PlannerItem>> searchItems(String userId, String query) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return const [];
    final db = await _plannerDb.database;

    if (_plannerDb.ftsEnabled) {
      try {
        final safe = trimmed.replaceAll('"', ' ').trim();
        if (safe.isNotEmpty) {
          final matches = await db.rawQuery(
            '''
            SELECT i.* FROM planner_items i
            INNER JOIN planner_items_fts f ON i.id = f.item_id
            WHERE f.user_id = ? AND i.deleted_at IS NULL AND planner_items_fts MATCH ?
            ORDER BY i.updated_at DESC
            LIMIT 50
            ''',
            [userId, '$safe*'],
          );
          return matches.map(PlannerItem.fromJson).toList();
        }
      } catch (_) {
        // Fallback to LIKE query below.
      }
    }

    final pattern = '%${trimmed.toLowerCase()}%';
    final rows = await db.rawQuery(
      '''
      SELECT * FROM planner_items
      WHERE user_id = ? AND deleted_at IS NULL
        AND (LOWER(title) LIKE ? OR LOWER(COALESCE(notes_md, '')) LIKE ? OR LOWER(tags) LIKE ?)
      ORDER BY updated_at DESC
      LIMIT 50
      ''',
      [userId, pattern, pattern, pattern],
    );
    return rows.map(PlannerItem.fromJson).toList();
  }

  // ---------- Transactional Local-First Writes + Outbox ----------

  Future<void> upsertItem(PlannerItem item, {bool enqueueOutbox = true}) async {
    final db = await _plannerDb.database;
    await db.transaction((txn) async {
      await txn.insert(
        'planner_items',
        item.toDbMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      await _syncFtsRow(txn, item);
      if (enqueueOutbox) {
        await _enqueue(
          txn,
          userId: item.userId,
          entityType: 'ITEM',
          entityId: item.id,
          operation: item.deletedAt != null ? 'DELETE' : 'UPSERT',
          payload: item.toJson(),
        );
      }
    });
    _notify();
  }

  Future<void> upsertItemsBatch(List<PlannerItem> items, {bool enqueueOutbox = true}) async {
    if (items.isEmpty) return;
    final db = await _plannerDb.database;
    await db.transaction((txn) async {
      for (final item in items) {
        await txn.insert(
          'planner_items',
          item.toDbMap(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
        await _syncFtsRow(txn, item);
        if (enqueueOutbox) {
          await _enqueue(
            txn,
            userId: item.userId,
            entityType: 'ITEM',
            entityId: item.id,
            operation: item.deletedAt != null ? 'DELETE' : 'UPSERT',
            payload: item.toJson(),
          );
        }
      }
    });
    _notify();
  }

  Future<void> softDeleteItem(String userId, String itemId, String hlc) async {
    final existing = await getItemById(userId, itemId);
    if (existing == null) return;
    final now = DateTime.now().toUtc();
    final updatedTs = Map<String, String>.from(existing.fieldTimestamps)
      ..['deleted_at'] = hlc;
    final tombstone = existing.copyWith(
      deletedAt: now,
      updatedAt: now,
      hlcTimestamp: hlc,
      fieldTimestamps: updatedTs,
      version: existing.version + 1,
    );
    await upsertItem(tombstone);
  }

  Future<void> upsertGoal(PlannerGoal goal, {bool enqueueOutbox = true}) async {
    final db = await _plannerDb.database;
    await db.transaction((txn) async {
      await txn.insert(
        'planner_goals',
        goal.toDbMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      if (enqueueOutbox) {
        await _enqueue(
          txn,
          userId: goal.userId,
          entityType: 'GOAL',
          entityId: goal.id,
          operation: goal.deletedAt != null ? 'DELETE' : 'UPSERT',
          payload: goal.toJson(),
        );
      }
    });
    _notify();
  }

  Future<void> upsertProject(PlannerProject project, {bool enqueueOutbox = true}) async {
    final db = await _plannerDb.database;
    await db.transaction((txn) async {
      await txn.insert(
        'planner_projects',
        project.toDbMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      if (enqueueOutbox) {
        await _enqueue(
          txn,
          userId: project.userId,
          entityType: 'PROJECT',
          entityId: project.id,
          operation: project.deletedAt != null ? 'DELETE' : 'UPSERT',
          payload: project.toJson(),
        );
      }
    });
    _notify();
  }

  Future<void> upsertDependency(PlannerDependency dep, {bool enqueueOutbox = true}) async {
    final db = await _plannerDb.database;
    await db.transaction((txn) async {
      await txn.insert(
        'planner_dependencies',
        dep.toDbMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      if (enqueueOutbox) {
        await _enqueue(
          txn,
          userId: dep.userId,
          entityType: 'DEPENDENCY',
          entityId: dep.id,
          operation: dep.deletedAt != null ? 'DELETE' : 'UPSERT',
          payload: dep.toJson(),
        );
      }
    });
    _notify();
  }

  Future<void> deleteDependency(String userId, String depId) async {
    final db = await _plannerDb.database;
    await db.transaction((txn) async {
      final rows = await txn.query(
        'planner_dependencies',
        where: 'user_id = ? AND id = ?',
        whereArgs: [userId, depId],
        limit: 1,
      );
      if (rows.isEmpty) return;
      final existing = PlannerDependency.fromJson(rows.first);
      final tombstone = PlannerDependency(
        id: existing.id,
        userId: existing.userId,
        predecessorId: existing.predecessorId,
        successorId: existing.successorId,
        dependencyType: existing.dependencyType,
        lagMinutes: existing.lagMinutes,
        createdAt: existing.createdAt,
        deletedAt: DateTime.now().toUtc(),
      );
      await txn.update(
        'planner_dependencies',
        tombstone.toDbMap(),
        where: 'id = ? AND user_id = ?',
        whereArgs: [depId, userId],
      );
      await _enqueue(
        txn,
        userId: userId,
        entityType: 'DEPENDENCY',
        entityId: depId,
        operation: 'DELETE',
        payload: tombstone.toJson(),
      );
    });
    _notify();
  }

  Future<void> upsertRitual(PlannerRitual ritual, {bool enqueueOutbox = true}) async {
    final db = await _plannerDb.database;
    await db.transaction((txn) async {
      await txn.insert(
        'planner_rituals',
        ritual.toDbMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      if (enqueueOutbox) {
        await _enqueue(
          txn,
          userId: ritual.userId,
          entityType: 'RITUAL',
          entityId: ritual.id,
          operation: 'UPSERT',
          payload: ritual.toJson(),
        );
      }
    });
    _notify();
  }

  Future<void> saveEnergyProfile(EnergyProfile profile) async {
    final db = await _plannerDb.database;
    await db.insert(
      'planner_energy_profiles',
      profile.toDbMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    _notify();
  }

  // ---------- Outbox & Delta Sync Cursor ----------

  Future<int> getPendingOutboxCount(String userId) async {
    final db = await _plannerDb.database;
    final result = await db.rawQuery(
      'SELECT COUNT(*) AS cnt FROM sync_outbox WHERE user_id = ?',
      [userId],
    );
    return (result.first['cnt'] as num?)?.toInt() ?? 0;
  }

  Future<List<OutboxEntry>> getPendingOutbox(String userId, {int limit = 100}) async {
    final db = await _plannerDb.database;
    final rows = await db.query(
      'sync_outbox',
      where: 'user_id = ?',
      whereArgs: [userId],
      orderBy: 'created_at ASC',
      limit: limit,
    );
    return rows.map((r) {
      final rawPayload = r['payload'] as String? ?? '{}';
      final decoded = jsonDecode(rawPayload);
      return OutboxEntry(
        id: r['id'] as String,
        userId: r['user_id'] as String,
        entityType: r['entity_type'] as String,
        entityId: r['entity_id'] as String,
        operation: r['operation'] as String,
        payload: decoded is Map<String, dynamic> ? decoded : <String, dynamic>{},
        idempotencyKey: r['idempotency_key'] as String,
        createdAt: r['created_at'] as String,
        retryCount: (r['retry_count'] as num?)?.toInt() ?? 0,
      );
    }).toList();
  }

  Future<void> removeOutboxEntries(List<String> ids) async {
    if (ids.isEmpty) return;
    final db = await _plannerDb.database;
    await db.transaction((txn) async {
      final placeholders = List.filled(ids.length, '?').join(',');
      await txn.delete(
        'sync_outbox',
        where: 'id IN ($placeholders)',
        whereArgs: ids,
      );
    });
    _notify();
  }

  Future<int> getLastSyncSeq(String userId) async {
    final db = await _plannerDb.database;
    final rows = await db.query(
      'sync_meta',
      where: 'user_id = ?',
      whereArgs: [userId],
      limit: 1,
    );
    if (rows.isEmpty) return 0;
    return (rows.first['last_sync_seq'] as num?)?.toInt() ?? 0;
  }

  Future<void> applyServerDelta({
    required String userId,
    required List<PlannerItem> items,
    required List<PlannerProject> projects,
    required List<PlannerGoal> goals,
    required List<PlannerDependency> dependencies,
    required List<PlannerRitual> rituals,
    required int latestSyncSeq,
  }) async {
    final db = await _plannerDb.database;
    await db.transaction((txn) async {
      for (final g in goals) {
        await txn.insert('planner_goals', g.toDbMap(),
            conflictAlgorithm: ConflictAlgorithm.replace);
      }
      for (final p in projects) {
        await txn.insert('planner_projects', p.toDbMap(),
            conflictAlgorithm: ConflictAlgorithm.replace);
      }
      for (final i in items) {
        await txn.insert('planner_items', i.toDbMap(),
            conflictAlgorithm: ConflictAlgorithm.replace);
        await _syncFtsRow(txn, i);
      }
      for (final d in dependencies) {
        await txn.insert('planner_dependencies', d.toDbMap(),
            conflictAlgorithm: ConflictAlgorithm.replace);
      }
      for (final r in rituals) {
        await txn.insert('planner_rituals', r.toDbMap(),
            conflictAlgorithm: ConflictAlgorithm.replace);
      }
      await txn.insert(
        'sync_meta',
        {
          'user_id': userId,
          'last_sync_seq': latestSyncSeq,
          'last_synced_at': DateTime.now().toUtc().toIso8601String(),
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    });
    _notify();
  }

  Future<void> _enqueue(
    Transaction txn, {
    required String userId,
    required String entityType,
    required String entityId,
    required String operation,
    required Map<String, dynamic> payload,
  }) async {
    final id = PlannerIdGenerator.nextId();
    await txn.insert('sync_outbox', {
      'id': id,
      'user_id': userId,
      'entity_type': entityType,
      'entity_id': entityId,
      'operation': operation,
      'payload': jsonEncode(payload),
      'idempotency_key': PlannerIdGenerator.nextId(),
      'created_at': DateTime.now().toUtc().toIso8601String(),
      'retry_count': 0,
    });
  }

  Future<void> _syncFtsRow(Transaction txn, PlannerItem item) async {
    if (!_plannerDb.ftsEnabled) return;
    try {
      await txn.delete(
        'planner_items_fts',
        where: 'item_id = ?',
        whereArgs: [item.id],
      );
      if (item.deletedAt == null) {
        await txn.insert('planner_items_fts', {
          'item_id': item.id,
          'user_id': item.userId,
          'title': item.title,
          'notes_md': item.notesMd ?? '',
          'tags': item.tags.join(' '),
        });
      }
    } catch (_) {
      // Never break core writes if FTS index update fails on platform SQLite.
    }
  }
}
