import 'package:drift/drift.dart';

import '../app_database.dart';
import '../tables.dart';

part 'tasks_dao.g.dart';

@DriftAccessor(tables: [Tasks])
class TasksDao extends DatabaseAccessor<AppDatabase> with _$TasksDaoMixin {
  TasksDao(super.db);

  /// Активные задачи: с датой — выше, по возрастанию даты,
  /// затем без даты, по времени создания (docs/02-requirements.md, FR-35).
  Stream<List<Task>> watchActive() {
    final query = select(tasks)
      ..where((t) => t.isDone.equals(false) & t.deletedAt.isNull())
      ..orderBy([
        (t) => OrderingTerm(
          expression: t.dueDate.isNull(),
          mode: OrderingMode.asc,
        ),
        (t) => OrderingTerm(expression: t.dueDate, mode: OrderingMode.asc),
        (t) => OrderingTerm(expression: t.createdAt, mode: OrderingMode.asc),
      ]);
    return query.watch();
  }

  /// Выполненные задачи, свежие сверху.
  Stream<List<Task>> watchCompleted() {
    final query = select(tasks)
      ..where((t) => t.isDone.equals(true) & t.deletedAt.isNull())
      ..orderBy([
        (t) => OrderingTerm(expression: t.completedAt, mode: OrderingMode.desc),
      ]);
    return query.watch();
  }

  Future<void> insertTask(TasksCompanion entry) => into(tasks).insert(entry);

  Future<void> insertTaskRaw(
    TasksCompanion entry, {
    InsertMode mode = InsertMode.insertOrAbort,
  }) => into(tasks).insert(entry, mode: mode);

  Future<List<Task>> all() => select(tasks).get();

  Future<void> deleteAll() => delete(tasks).go();

  Future<void> updateTask(String id, TasksCompanion entry) =>
      (update(tasks)..where((t) => t.id.equals(id))).write(entry);

  Future<void> setDone(String id, {required bool done, int? completedAt}) =>
      updateTask(
        id,
        TasksCompanion(
          isDone: Value(done),
          completedAt: Value(done ? completedAt : null),
        ),
      );

  Future<void> softDelete(String id, int deletedAt) =>
      updateTask(id, TasksCompanion(deletedAt: Value(deletedAt)));

  Future<void> restore(String id) =>
      updateTask(id, const TasksCompanion(deletedAt: Value(null)));
}
