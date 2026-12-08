import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../core/errors.dart';
import '../../core/utils/date_key.dart';
import '../database/app_database.dart';
import '../database/daos/tasks_dao.dart';

/// Единая точка валидации и записи задач (docs/05-architecture.md).
class TasksRepository {
  TasksRepository(this._dao);

  final TasksDao _dao;
  static const _uuid = Uuid();

  Stream<List<Task>> watchActive() => _dao.watchActive();

  Stream<List<Task>> watchCompleted() => _dao.watchCompleted();

  Future<void> create({
    required String title,
    String? notes,
    DateKey? dueDate,
  }) async {
    await _dao.insertTask(
      TasksCompanion.insert(
        id: _uuid.v4(),
        title: _validateTitle(title),
        createdAt: DateTime.now().millisecondsSinceEpoch,
        notes: Value(_normalizeNotes(notes)),
        dueDate: Value(dueDate?.toString()),
      ),
    );
  }

  Future<void> update(
    Task task, {
    required String title,
    String? notes,
    DateKey? dueDate,
  }) async {
    await _dao.updateTask(
      task.id,
      TasksCompanion(
        title: Value(_validateTitle(title)),
        notes: Value(_normalizeNotes(notes)),
        dueDate: Value(dueDate?.toString()),
      ),
    );
  }

  Future<void> setDone(String id, {required bool done}) => _dao.setDone(
    id,
    done: done,
    completedAt: done ? DateTime.now().millisecondsSinceEpoch : null,
  );

  Future<void> softDelete(String id) =>
      _dao.softDelete(id, DateTime.now().millisecondsSinceEpoch);

  Future<void> restore(String id) => _dao.restore(id);

  String _validateTitle(String value) {
    final title = value.trim();
    if (title.isEmpty) {
      throw const AppFailure('Название задачи не может быть пустым');
    }
    if (title.length > 200) {
      throw const AppFailure('Название длиннее 200 символов');
    }
    return title;
  }

  String? _normalizeNotes(String? value) {
    final notes = value?.trim();
    if (notes == null || notes.isEmpty) return null;
    if (notes.length > 2000) {
      throw const AppFailure('Заметка длиннее 2000 символов');
    }
    return notes;
  }
}
