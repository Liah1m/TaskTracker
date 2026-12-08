import 'package:drift/drift.dart';

import '../app_database.dart';
import '../tables.dart';

part 'habits_dao.g.dart';

@DriftAccessor(tables: [Habits, HabitLogs])
class HabitsDao extends DatabaseAccessor<AppDatabase> with _$HabitsDaoMixin {
  HabitsDao(super.db);

  Stream<List<Habit>> watchActive() {
    final query = select(habits)
      ..where((h) => h.archivedAt.isNull())
      ..orderBy([
        (h) => OrderingTerm(expression: h.sortOrder, mode: OrderingMode.asc),
        (h) => OrderingTerm(expression: h.createdAt, mode: OrderingMode.asc),
      ]);
    return query.watch();
  }

  /// Логи начиная с даты `YYYY-MM-DD` (включительно).
  Stream<List<HabitLog>> watchLogsSince(String since) {
    final query = select(habitLogs)
      ..where((l) => l.date.isBiggerOrEqualValue(since))
      ..orderBy([
        (l) => OrderingTerm(expression: l.date, mode: OrderingMode.asc),
      ]);
    return query.watch();
  }

  Future<void> insertHabit(HabitsCompanion entry) => into(habits).insert(entry);

  Future<void> updateHabit(String id, HabitsCompanion entry) =>
      (update(habits)..where((h) => h.id.equals(id))).write(entry);

  Future<HabitLog?> logFor(String habitId, String date) {
    return (select(
      habitLogs,
    )..where((l) => l.habitId.equals(habitId) & l.date.equals(date)))
        .getSingleOrNull();
  }

  Future<void> upsertLog(HabitLogsCompanion entry) {
    return into(habitLogs).insert(
      entry,
      onConflict: DoUpdate(
        (old) => HabitLogsCompanion(
          value: entry.value,
          updatedAt: entry.updatedAt,
        ),
        target: [habitLogs.habitId, habitLogs.date],
      ),
    );
  }

  Future<void> deleteLog(String habitId, String date) {
    return (delete(
      habitLogs,
    )..where((l) => l.habitId.equals(habitId) & l.date.equals(date))).go();
  }
}
