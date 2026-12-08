import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import 'daos/habits_dao.dart';
import 'daos/tasks_dao.dart';
import 'tables.dart';

part 'app_database.g.dart';

@DriftDatabase(tables: [Habits, HabitLogs, Tasks], daos: [TasksDao, HabitsDao])
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.e);

  /// Боевая база приложения.
  AppDatabase.open() : super(driftDatabase(name: 'tasktracker'));

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );
}
