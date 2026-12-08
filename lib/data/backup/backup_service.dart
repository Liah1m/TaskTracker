import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart';
import 'package:path_provider/path_provider.dart';

import '../../core/errors.dart';
import '../../core/utils/date_key.dart';
import '../database/app_database.dart';

/// Экспорт и импорт всех данных в JSON (docs/09-platform.md, M6).
class BackupService {
  BackupService(this._db);

  final AppDatabase _db;

  static const format = 'tasktracker.backup';
  static const version = 1;

  /// Собирает снимок базы в формате бэкапа.
  Future<Map<String, Object?>> buildBackup() async {
    final habits = await _db.habitsDao.all();
    final logs = await _db.habitsDao.allLogs();
    final tasks = await _db.tasksDao.all();

    return {
      'format': format,
      'version': version,
      'exportedAt': DateTime.now().toUtc().toIso8601String(),
      'habits': [
        for (final habit in habits)
          {
            'id': habit.id,
            'title': habit.title,
            'icon': habit.icon,
            'color': habit.color,
            'type': habit.type,
            'target': habit.target,
            'unit': habit.unit,
            'weekdays': habit.weekdays,
            'reminderTime': habit.reminderTime,
            'sortOrder': habit.sortOrder,
            'archivedAt': habit.archivedAt,
            'createdAt': habit.createdAt,
          },
      ],
      'habitLogs': [
        for (final log in logs)
          {
            'id': log.id,
            'habitId': log.habitId,
            'date': log.date,
            'value': log.value,
            'updatedAt': log.updatedAt,
          },
      ],
      'tasks': [
        for (final task in tasks)
          {
            'id': task.id,
            'title': task.title,
            'notes': task.notes,
            'dueDate': task.dueDate,
            'isDone': task.isDone,
            'completedAt': task.completedAt,
            'sortOrder': task.sortOrder,
            'deletedAt': task.deletedAt,
            'createdAt': task.createdAt,
          },
      ],
    };
  }

  /// Пишет бэкап во временный файл и возвращает его.
  Future<File> exportToFile() async {
    final directory = await getTemporaryDirectory();
    final stamp = DateKey.today().toString();
    final file = File('${directory.path}/tasktracker-$stamp.json');
    final data = await buildBackup();
    await file.writeAsString(
      const JsonEncoder.withIndent('  ').convert(data),
      flush: true,
    );
    return file;
  }

  /// Импортирует бэкап из файла. Возвращает число восстановленных записей.
  Future<int> importFromFile(File file, {required bool replace}) async {
    final raw = await file.readAsString();
    return importFromJson(raw, replace: replace);
  }

  /// Импортирует бэкап из строки JSON.
  Future<int> importFromJson(String raw, {required bool replace}) async {
    final data = _parse(raw);
    final habits = _list(data, 'habits');
    final logs = _list(data, 'habitLogs');
    final tasks = _list(data, 'tasks');

    var imported = 0;
    try {
      await _db.transaction(() async {
        if (replace) {
          await _db.habitsDao.deleteAllLogs();
          await _db.habitsDao.deleteAll();
          await _db.tasksDao.deleteAll();
        }

        for (final item in habits) {
          final habit = _habit(item);
          await _db.habitsDao.insertHabitRaw(
            habit,
            mode: replace
                ? InsertMode.insertOrAbort
                : InsertMode.insertOrIgnore,
          );
          imported++;
        }

        final habitIds = {
          for (final habit in await _db.habitsDao.all()) habit.id,
        };

        for (final item in logs) {
          final map = _map(item);
          final habitId = _string(map, 'habitId');
          final date = _string(map, 'date');
          if (!habitIds.contains(habitId)) continue;
          if (!RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(date)) continue;

          final existing = await _db.habitsDao.logFor(habitId, date);
          final value = _int(map, 'value', fallback: 0);
          final updatedAt = _int(
            map,
            'updatedAt',
            fallback: DateTime.now().millisecondsSinceEpoch,
          );

          if (existing == null) {
            await _db.habitsDao.insertLogRaw(
              HabitLogsCompanion.insert(
                id: _optionalString(map, 'id') ?? '$habitId-$date',
                habitId: habitId,
                date: date,
                value: Value(value),
                updatedAt: updatedAt,
              ),
            );
          } else if (!replace) {
            await _db.habitsDao.updateLog(
              existing.id,
              HabitLogsCompanion(
                value: Value(value),
                updatedAt: Value(updatedAt),
              ),
            );
          }
          imported++;
        }

        for (final item in tasks) {
          await _db.tasksDao.insertTaskRaw(
            _task(item),
            mode: replace
                ? InsertMode.insertOrAbort
                : InsertMode.insertOrIgnore,
          );
          imported++;
        }
      });
    } on AppFailure {
      rethrow;
    } catch (_) {
      throw const AppFailure('Не удалось импортировать данные из файла');
    }
    return imported;
  }

  Map<String, Object?> _parse(String raw) {
    Object? decoded;
    try {
      decoded = jsonDecode(raw);
    } catch (_) {
      throw const AppFailure('Файл не похож на бэкап TaskTracker');
    }
    final map = _map(decoded);
    if (map['format'] != format) {
      throw const AppFailure('Это не файл бэкапа TaskTracker');
    }
    final fileVersion = _int(map, 'version', fallback: 0);
    if (fileVersion < 1 || fileVersion > version) {
      throw AppFailure(
        'Версия бэкапа $fileVersion не поддерживается. Обновите приложение.',
      );
    }
    return map;
  }

  HabitsCompanion _habit(Object? raw) {
    final map = _map(raw);
    return HabitsCompanion.insert(
      id: _string(map, 'id'),
      title: _string(map, 'title'),
      icon: _string(map, 'icon'),
      color: _int(map, 'color'),
      type: _int(map, 'type'),
      createdAt: _int(map, 'createdAt'),
      target: Value(_int(map, 'target', fallback: 1)),
      unit: Value(_optionalString(map, 'unit')),
      weekdays: Value(_int(map, 'weekdays', fallback: 127)),
      reminderTime: Value(_optionalString(map, 'reminderTime')),
      sortOrder: Value(_int(map, 'sortOrder', fallback: 0)),
      archivedAt: Value(_optionalInt(map, 'archivedAt')),
    );
  }

  TasksCompanion _task(Object? raw) {
    final map = _map(raw);
    return TasksCompanion.insert(
      id: _string(map, 'id'),
      title: _string(map, 'title'),
      createdAt: _int(map, 'createdAt'),
      notes: Value(_optionalString(map, 'notes')),
      dueDate: Value(_optionalString(map, 'dueDate')),
      isDone: Value(map['isDone'] == true),
      completedAt: Value(_optionalInt(map, 'completedAt')),
      sortOrder: Value(_int(map, 'sortOrder', fallback: 0)),
      deletedAt: Value(_optionalInt(map, 'deletedAt')),
    );
  }

  List<Object?> _list(Map<String, Object?> map, String key) {
    final value = map[key];
    if (value == null) return const [];
    if (value is! List) {
      throw const AppFailure('Повреждённая структура бэкапа');
    }
    return value;
  }

  Map<String, Object?> _map(Object? value) {
    if (value is Map<String, Object?>) return value;
    if (value is Map) return value.cast<String, Object?>();
    throw const AppFailure('Повреждённая структура бэкапа');
  }

  String _string(Map<String, Object?> map, String key) {
    final value = map[key];
    if (value is String && value.isNotEmpty) return value;
    throw AppFailure('В бэкапе не хватает поля «$key»');
  }

  String? _optionalString(Map<String, Object?> map, String key) {
    final value = map[key];
    return value is String && value.isNotEmpty ? value : null;
  }

  int _int(Map<String, Object?> map, String key, {int? fallback}) {
    final value = map[key];
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (fallback != null) return fallback;
    throw AppFailure('В бэкапе не хватает числа «$key»');
  }

  int? _optionalInt(Map<String, Object?> map, String key) {
    final value = map[key];
    if (value is int) return value;
    if (value is num) return value.toInt();
    return null;
  }
}
