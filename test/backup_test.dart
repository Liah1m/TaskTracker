import 'dart:convert';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tasktracker/core/errors.dart';
import 'package:tasktracker/core/utils/date_key.dart';
import 'package:tasktracker/core/utils/weekday_mask.dart';
import 'package:tasktracker/data/backup/backup_service.dart';
import 'package:tasktracker/data/database/app_database.dart';
import 'package:tasktracker/data/repositories/habits_repository.dart';
import 'package:tasktracker/data/repositories/tasks_repository.dart';
import 'package:tasktracker/domain/streak.dart';

void main() {
  late AppDatabase db;
  late BackupService backup;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    backup = BackupService(db);
  });

  tearDown(() => db.close());

  Future<void> seed() async {
    final habits = HabitsRepository(db.habitsDao);
    await habits.create(
      title: 'Вода',
      icon: 'water',
      color: 0xFF4C8DFF,
      type: HabitType.counter,
      target: 8,
      unit: 'стаканов',
      weekdays: WeekdayMask.everyDay,
      reminderTime: '09:30',
    );
    final habit = (await habits.watchActive().first).single;
    await habits.toggle(habit, date: const DateKey(2026, 12, 8));
    await habits.toggle(habit, date: const DateKey(2026, 12, 8));

    final tasks = TasksRepository(db.tasksDao);
    await tasks.create(
      title: 'Позвонить маме',
      notes: 'спросить про дачу',
      dueDate: const DateKey(2026, 12, 9),
    );
    await tasks.create(title: 'Купить хлеб');
    final task = (await tasks.watchActive().first).last;
    await tasks.setDone(task.id, done: true);
  }

  test('экспорт и импорт заменой восстанавливают данные', () async {
    await seed();
    final raw = jsonEncode(await backup.buildBackup());

    final fresh = AppDatabase(NativeDatabase.memory());
    addTearDown(fresh.close);
    final restored = await BackupService(fresh)
        .importFromJson(raw, replace: true);

    expect(restored, greaterThan(0));
    final habits = await fresh.habitsDao.all();
    expect(habits.single.reminderTime, '09:30');
    expect(habits.single.target, 8);

    final logs = await fresh.habitsDao.allLogs();
    expect(logs.single.value, 2);

    final tasks = await fresh.tasksDao.all();
    expect(tasks, hasLength(2));
    expect(tasks.where((task) => task.isDone), hasLength(1));
    expect(
      tasks.firstWhere((task) => task.title == 'Позвонить маме').notes,
      'спросить про дачу',
    );
  });

  test('повторный импорт в режиме «дополнить» идемпотентен', () async {
    await seed();
    final raw = jsonEncode(await backup.buildBackup());

    await backup.importFromJson(raw, replace: false);
    await backup.importFromJson(raw, replace: false);

    expect(await db.habitsDao.all(), hasLength(1));
    expect(await db.habitsDao.allLogs(), hasLength(1));
    expect(await db.tasksDao.all(), hasLength(2));
  });

  test('режим «заменить» очищает прежние данные', () async {
    await seed();
    final raw = jsonEncode(await backup.buildBackup());

    final tasks = TasksRepository(db.tasksDao);
    await tasks.create(title: 'Лишняя задача');
    expect(await db.tasksDao.all(), hasLength(3));

    await backup.importFromJson(raw, replace: true);
    expect(await db.tasksDao.all(), hasLength(2));
  });

  test('отклоняет чужой и будущий формат', () async {
    expect(
      () => backup.importFromJson('{"format":"other"}', replace: true),
      throwsA(isA<AppFailure>()),
    );
    expect(
      () => backup.importFromJson(
        '{"format":"tasktracker.backup","version":99}',
        replace: true,
      ),
      throwsA(isA<AppFailure>()),
    );
    expect(
      () => backup.importFromJson('не json', replace: true),
      throwsA(isA<AppFailure>()),
    );
  });
}
