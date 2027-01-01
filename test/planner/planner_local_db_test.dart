import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_productivity/features/planner/data/local/planner_dao.dart';
import 'package:mobile_productivity/features/planner/data/local/planner_database.dart';
import 'package:mobile_productivity/features/planner/data/repositories/offline_first_planner_repository.dart';
import 'package:mobile_productivity/features/planner/domain/entities/planner_entities.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();

  late Database db;
  late PlannerDatabase plannerDb;
  late PlannerDao dao;
  late OfflineFirstPlannerRepository repo;

  setUp(() async {
    db = await databaseFactoryFfi.openDatabase(
      inMemoryDatabasePath,
      options: OpenDatabaseOptions(
        version: 1,
        onCreate: (d, v) async {
          await PlannerDatabase.createSchema(d);
        },
      ),
    );
    final ftsOk = await PlannerDatabase.tryCreateFts(db);
    plannerDb = PlannerDatabase.forTesting(db, ftsEnabled: ftsOk);
    dao = PlannerDao(plannerDb);
    repo = OfflineFirstPlannerRepository(
      dao: dao,
      rawUserId: 'offline-uuid',
      deviceId: 'test-device',
    );
  });

  tearDown(() async {
    repo.dispose();
    dao.dispose();
    await plannerDb.close();
  });

  test('offline NLP creation writes atomically to planner_items and sync_outbox', () async {
    final created = await repo.createFromNlp('Ship v2 API besok 10:00 60m @deep !p1 #growth');
    final items = await dao.getItems(repo.userId);
    expect(items.length, 1);
    expect(items.first.id, created.id);
    expect(items.first.energyLevel, 'DEEP');
    expect(items.first.priority, 1);

    final outboxCount = await dao.getPendingOutboxCount(repo.userId);
    expect(outboxCount, 1);

    final found = await repo.search('Ship');
    expect(found.length, 1);
    expect(found.first.id, created.id);
  });

  test('DAG cycle check rejects circular dependency', () async {
    final a = await repo.createItem(title: 'Task A');
    final b = await repo.createItem(title: 'Task B');
    await repo.addDependency(predecessorId: a.id, successorId: b.id);
    await expectLater(
      () => repo.addDependency(predecessorId: b.id, successorId: a.id),
      throwsA(isA<CycleDependencyException>()),
    );
  });

  test('subtask toggle updates parent progress metadata and focus log increments actual_minutes', () async {
    final parent = await repo.createItem(title: 'Parent Task', estimatedMinutes: 60);
    final sub1 = await repo.createItem(title: 'Sub 1', parentItemId: parent.id);
    await repo.createItem(title: 'Sub 2', parentItemId: parent.id);

    await repo.toggleItemDone(sub1);
    final refreshedParent = await dao.getItemById(repo.userId, parent.id);
    expect(refreshedParent?.metadata['subtask_progress'], 50);

    await repo.logActualMinutes(parent.id, 25);
    final afterFocus = await dao.getItemById(repo.userId, parent.id);
    expect(afterFocus?.actualMinutes, 25);
  });

  test('blueprint cloning creates project and scheduled items', () async {
    final count = await repo.cloneBlueprint(
      PlannerBlueprint.builtIns.first,
      DateTime(2026, 12, 28),
    );
    expect(count, PlannerBlueprint.builtIns.first.tasks.length);
    final projects = await dao.getProjects(repo.userId);
    expect(projects.length, 1);
    final items = await dao.getItems(repo.userId);
    expect(items.length, count);
  });
}
