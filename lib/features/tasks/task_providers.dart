import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/utils/date_key.dart';
import '../../data/database/app_database.dart';
import '../../data/database/database_provider.dart';
import '../../data/repositories/tasks_repository.dart';

final tasksRepositoryProvider = Provider<TasksRepository>((ref) {
  return TasksRepository(ref.watch(appDatabaseProvider).tasksDao);
});

/// Активные задачи (не выполнены, не удалены).
final activeTasksProvider = StreamProvider<List<Task>>((ref) {
  return ref.watch(tasksRepositoryProvider).watchActive();
});

/// Выполненные задачи, свежие сверху.
final completedTasksProvider = StreamProvider<List<Task>>((ref) {
  return ref.watch(tasksRepositoryProvider).watchCompleted();
});

/// Прогресс дня по задачам: запланировано на сегодня (и просрочено) / выполнено.
final tasksDayProgressProvider = Provider<({int done, int total})>((ref) {
  final today = DateKey.today().toString();
  final active = ref.watch(activeTasksProvider).value ?? const <Task>[];
  final completed = ref.watch(completedTasksProvider).value ?? const <Task>[];

  var total = 0;
  var done = 0;

  for (final task in active) {
    final due = task.dueDate;
    if (due != null && due.compareTo(today) <= 0) total++;
  }
  for (final task in completed) {
    final due = task.dueDate;
    if (due != null && due.compareTo(today) <= 0) {
      total++;
      done++;
    }
  }

  return (done: done, total: total);
});

/// Действия над задачами для UI.
class TasksController {
  TasksController(this._repository);

  final TasksRepository _repository;

  Future<void> create({
    required String title,
    String? notes,
    DateKey? dueDate,
  }) => _repository.create(title: title, notes: notes, dueDate: dueDate);

  Future<void> update(
    Task task, {
    required String title,
    String? notes,
    DateKey? dueDate,
  }) => _repository.update(task, title: title, notes: notes, dueDate: dueDate);

  Future<void> setDone(String id, {required bool done}) =>
      _repository.setDone(id, done: done);

  Future<void> delete(String id) => _repository.softDelete(id);

  Future<void> restore(String id) => _repository.restore(id);
}

final tasksControllerProvider = Provider<TasksController>((ref) {
  return TasksController(ref.watch(tasksRepositoryProvider));
});
