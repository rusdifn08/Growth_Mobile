import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

/// Dedicated local-first SQLite database for GROWTH Pro Planner.
/// Configures WAL journaling, foreign keys, and optional FTS5 full-text search
/// with graceful fallback to LIKE queries on platforms without FTS5.
class PlannerDatabase {
  static final PlannerDatabase instance = PlannerDatabase._internal();

  Database? _db;
  bool _ftsEnabled = false;
  final bool _isTesting;

  PlannerDatabase._internal() : _isTesting = false;

  PlannerDatabase.forTesting(Database db, {bool ftsEnabled = false})
      : _db = db,
        _ftsEnabled = ftsEnabled,
        _isTesting = true;

  bool get ftsEnabled => _ftsEnabled;

  Future<Database> get database async {
    if (_db != null && _db!.isOpen) return _db!;
    if (_isTesting) {
      throw StateError('Test database is closed');
    }
    _db = await _initDb('planner_pro.db');
    return _db!;
  }

  Future<Database> _initDb(String fileName) async {
    final dir = await getApplicationDocumentsDirectory();
    final path = p.join(dir.path, fileName);
    return openDatabase(
      path,
      version: 1,
      onConfigure: (db) async {
        try {
          await db.execute('PRAGMA foreign_keys = ON');
        } catch (_) {}
        try {
          await db.rawQuery('PRAGMA journal_mode = WAL');
        } catch (_) {}
      },
      onCreate: (db, version) async {
        await createSchema(db);
        _ftsEnabled = await tryCreateFts(db);
      },
      onOpen: (db) async {
        _ftsEnabled = await checkFtsExists(db);
        if (!_ftsEnabled) {
          _ftsEnabled = await tryCreateFts(db);
        }
      },
    );
  }

  static Future<void> createSchema(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS planner_goals (
        id TEXT PRIMARY KEY,
        user_id TEXT NOT NULL,
        parent_goal_id TEXT,
        title TEXT NOT NULL,
        description TEXT,
        horizon TEXT NOT NULL DEFAULT 'QUARTERLY',
        target_date TEXT,
        progress_pct INTEGER NOT NULL DEFAULT 0,
        color_hex TEXT,
        status TEXT NOT NULL DEFAULT 'ACTIVE',
        version INTEGER NOT NULL DEFAULT 1,
        updated_at TEXT NOT NULL,
        deleted_at TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS planner_projects (
        id TEXT PRIMARY KEY,
        user_id TEXT NOT NULL,
        goal_id TEXT,
        name TEXT NOT NULL,
        icon TEXT,
        color_hex TEXT,
        default_view TEXT NOT NULL DEFAULT 'LIST',
        is_archived INTEGER NOT NULL DEFAULT 0,
        sort_order REAL NOT NULL DEFAULT 0.0,
        version INTEGER NOT NULL DEFAULT 1,
        updated_at TEXT NOT NULL,
        deleted_at TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS planner_items (
        id TEXT PRIMARY KEY,
        user_id TEXT NOT NULL,
        project_id TEXT,
        goal_id TEXT,
        parent_item_id TEXT,
        materialized_path TEXT,
        item_type TEXT NOT NULL DEFAULT 'TASK',
        title TEXT NOT NULL,
        notes_md TEXT,
        status TEXT NOT NULL DEFAULT 'TODO',
        priority INTEGER NOT NULL DEFAULT 2,
        impact_score INTEGER NOT NULL DEFAULT 5,
        energy_level TEXT NOT NULL DEFAULT 'MEDIUM',
        is_hard_block INTEGER NOT NULL DEFAULT 0,
        scheduled_start TEXT,
        scheduled_end TEXT,
        due_at TEXT,
        timezone TEXT NOT NULL DEFAULT 'Asia/Jakarta',
        is_floating_time INTEGER NOT NULL DEFAULT 0,
        is_all_day INTEGER NOT NULL DEFAULT 0,
        estimated_minutes INTEGER NOT NULL DEFAULT 30,
        actual_minutes INTEGER NOT NULL DEFAULT 0,
        rrule TEXT,
        recurrence_master_id TEXT,
        original_occurrence_at TEXT,
        external_provider TEXT,
        external_event_id TEXT,
        external_etag TEXT,
        tags TEXT NOT NULL DEFAULT '[]',
        metadata TEXT NOT NULL DEFAULT '{}',
        sort_order REAL NOT NULL DEFAULT 0.0,
        field_timestamps TEXT NOT NULL DEFAULT '{}',
        hlc_timestamp TEXT NOT NULL,
        version INTEGER NOT NULL DEFAULT 1,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        completed_at TEXT,
        deleted_at TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS planner_dependencies (
        id TEXT PRIMARY KEY,
        user_id TEXT NOT NULL,
        predecessor_id TEXT NOT NULL,
        successor_id TEXT NOT NULL,
        dependency_type TEXT NOT NULL DEFAULT 'FS',
        lag_minutes INTEGER NOT NULL DEFAULT 0,
        created_at TEXT NOT NULL,
        deleted_at TEXT,
        UNIQUE(predecessor_id, successor_id)
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS planner_rituals (
        id TEXT PRIMARY KEY,
        user_id TEXT NOT NULL,
        ritual_type TEXT NOT NULL,
        ritual_date TEXT NOT NULL,
        mit_item_ids TEXT NOT NULL DEFAULT '[]',
        energy_rating INTEGER,
        reflection_md TEXT,
        planned_minutes INTEGER NOT NULL DEFAULT 0,
        completed_minutes INTEGER NOT NULL DEFAULT 0,
        completed_at TEXT,
        updated_at TEXT NOT NULL,
        UNIQUE(user_id, ritual_type, ritual_date)
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS planner_energy_profiles (
        user_id TEXT PRIMARY KEY,
        work_start_minute INTEGER NOT NULL DEFAULT 480,
        work_end_minute INTEGER NOT NULL DEFAULT 1080,
        buffer_minutes INTEGER NOT NULL DEFAULT 10,
        allow_auto_split INTEGER NOT NULL DEFAULT 1,
        windows TEXT NOT NULL DEFAULT '[]',
        updated_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS sync_outbox (
        id TEXT PRIMARY KEY,
        user_id TEXT NOT NULL,
        entity_type TEXT NOT NULL,
        entity_id TEXT NOT NULL,
        operation TEXT NOT NULL,
        payload TEXT NOT NULL,
        idempotency_key TEXT NOT NULL,
        created_at TEXT NOT NULL,
        retry_count INTEGER NOT NULL DEFAULT 0
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS sync_meta (
        user_id TEXT PRIMARY KEY,
        last_sync_seq INTEGER NOT NULL DEFAULT 0,
        last_synced_at TEXT
      )
    ''');

    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_p_items_user_schedule ON planner_items(user_id, scheduled_start, scheduled_end)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_p_items_user_status ON planner_items(user_id, status, sort_order)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_p_outbox_user_created ON sync_outbox(user_id, created_at)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_p_deps_user ON planner_dependencies(user_id)',
    );
  }

  static Future<bool> tryCreateFts(Database db) async {
    try {
      await db.execute('''
        CREATE VIRTUAL TABLE IF NOT EXISTS planner_items_fts USING fts5(
          item_id UNINDEXED,
          user_id UNINDEXED,
          title,
          notes_md,
          tags
        )
      ''');
      return true;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> checkFtsExists(Database db) async {
    try {
      final rows = await db.rawQuery(
        "SELECT name FROM sqlite_master WHERE type='table' AND name='planner_items_fts'",
      );
      return rows.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  Future<void> close() async {
    if (_db != null && _db!.isOpen) {
      await _db!.close();
      _db = null;
    }
  }
}
