import 'package:drift/drift.dart';

/// Привычка. См. docs/04-data-model.md.
class Habits extends Table {
  TextColumn get id => text()();

  TextColumn get title => text().withLength(min: 1, max: 200)();

  /// Ключ иконки, например `water` или `book`.
  TextColumn get icon => text()();

  /// ARGB-цвет.
  IntColumn get color => integer()();

  /// 0 — бинарная, 1 — счётчик.
  IntColumn get type => integer()();

  /// Цель за день. Для бинарной всегда 1.
  IntColumn get target => integer().withDefault(const Constant(1))();

  TextColumn get unit => text().nullable()();

  /// Битовая маска дней недели, 1..127.
  IntColumn get weekdays => integer().withDefault(const Constant(127))();

  /// Время напоминания `HH:mm`, локально.
  TextColumn get reminderTime => text().nullable()();

  IntColumn get sortOrder => integer().withDefault(const Constant(0))();

  IntColumn get archivedAt => integer().nullable()();

  IntColumn get createdAt => integer()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Отметка привычки за конкретный день. Отсутствие строки = 0.
class HabitLogs extends Table {
  TextColumn get id => text()();

  TextColumn get habitId =>
      text().references(Habits, #id, onDelete: KeyAction.cascade)();

  /// Локальная дата `YYYY-MM-DD`.
  TextColumn get date => text().withLength(min: 10, max: 10)();

  IntColumn get value => integer().withDefault(const Constant(0))();

  IntColumn get updatedAt => integer()();

  @override
  Set<Column<Object>> get primaryKey => {id};

  @override
  List<Set<Column<Object>>> get uniqueKeys => [
    {habitId, date},
  ];
}

/// Задача. См. docs/04-data-model.md.
class Tasks extends Table {
  TextColumn get id => text()();

  TextColumn get title => text().withLength(min: 1, max: 200)();

  TextColumn get notes => text().nullable()();

  /// Локальная дата `YYYY-MM-DD`, опционально.
  TextColumn get dueDate => text().nullable()();

  BoolColumn get isDone => boolean().withDefault(const Constant(false))();

  IntColumn get completedAt => integer().nullable()();

  IntColumn get sortOrder => integer().withDefault(const Constant(0))();

  IntColumn get createdAt => integer()();

  /// Мягкое удаление под undo (ADR-009).
  IntColumn get deletedAt => integer().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}
