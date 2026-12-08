import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tasktracker/core/errors.dart';
import 'package:tasktracker/core/utils/date_key.dart';
import 'package:tasktracker/core/utils/weekday_mask.dart';
import 'package:tasktracker/data/database/app_database.dart';
import 'package:tasktracker/data/repositories/habits_repository.dart';
import 'package:tasktracker/domain/streak.dart';

void main() {
  late AppDatabase db;
  late HabitsRepository repo;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repo = HabitsRepository(db.habitsDao);
  });

  tearDown(() => db.close());

  Future<Habit> createHabit({
    String title = 'Вода',
    int type = HabitType.binary,
    int target = 1,
    int weekdays = WeekdayMask.everyDay,
    String? reminderTime,
  }) async {
    await repo.create(
      title: title,
      icon: 'water',
      color: 0xFF4C8DFF,
      type: type,
      target: target,
      weekdays: weekdays,
      reminderTime: reminderTime,
    );
    return (await repo.watchActive().first).single;
  }

  test('создаёт привычку', () async {
    final habit = await createHabit();
    expect(habit.title, 'Вода');
    expect(habit.type, HabitType.binary);
    expect(habit.target, 1);
    expect(habit.archivedAt, isNull);
  });

  test('валидация: пустое название и пустые дни', () async {
    expect(
      () => repo.create(
        title: ' ',
        icon: 'water',
        color: 0,
        type: HabitType.binary,
        weekdays: WeekdayMask.everyDay,
      ),
      throwsA(isA<AppFailure>()),
    );
    expect(
      () => repo.create(
        title: 'Вода',
        icon: 'water',
        color: 0,
        type: HabitType.binary,
        weekdays: 0,
      ),
      throwsA(isA<AppFailure>()),
    );
  });

  test('бинарная: отметка и снятие', () async {
    final habit = await createHabit();
    final day = DateKey(2026, 12, 8);

    await repo.toggle(habit, date: day);
    var logs = await repo.watchLogsSince(DateKey(2026, 1, 1)).first;
    expect(logs.single.value, 1);

    await repo.toggle(habit, date: day);
    logs = await repo.watchLogsSince(DateKey(2026, 1, 1)).first;
    expect(logs, isEmpty);
  });

  test('счётчик растёт до цели и не превышает её', () async {
    final habit = await createHabit(
      type: HabitType.counter,
      target: 3,
      title: 'Вода',
    );
    final day = DateKey(2026, 12, 8);

    for (var i = 0; i < 5; i++) {
      await repo.toggle(habit, date: day);
    }

    final logs = await repo.watchLogsSince(DateKey(2026, 1, 1)).first;
    expect(logs, hasLength(1));
    expect(logs.single.value, 3);

    await repo.clear(habit, date: day);
    expect(await repo.watchLogsSince(DateKey(2026, 1, 1)).first, isEmpty);
  });

  test('логи уникальны по привычке и дате', () async {
    final habit = await createHabit(type: HabitType.counter, target: 10);
    final day = DateKey(2026, 12, 8);

    await repo.toggle(habit, date: day);
    await repo.toggle(habit, date: day);

    final logs = await repo.watchLogsSince(DateKey(2026, 1, 1)).first;
    expect(logs, hasLength(1));
    expect(logs.single.value, 2);
  });

  test('архивирование и восстановление', () async {
    final habit = await createHabit();

    await repo.archive(habit.id);
    expect(await repo.watchActive().first, isEmpty);

    await repo.restore(habit.id);
    expect(await repo.watchActive().first, hasLength(1));
  });

  test('напоминание сохраняется и валидируется', () async {
    final habit = await createHabit(reminderTime: '08:15');
    expect(habit.reminderTime, '08:15');

    await repo.update(
      habit,
      title: habit.title,
      icon: habit.icon,
      color: habit.color,
      type: habit.type,
      weekdays: habit.weekdays,
      reminderTime: null,
    );
    expect((await repo.watchActive().first).single.reminderTime, isNull);

    expect(
      () => repo.create(
        title: 'Вода',
        icon: 'water',
        color: 0,
        type: HabitType.binary,
        weekdays: WeekdayMask.everyDay,
        reminderTime: '25:00',
      ),
      throwsA(isA<AppFailure>()),
    );
  });

  test('обновление меняет поля', () async {
    final habit = await createHabit();

    await repo.update(
      habit,
      title: 'Чтение',
      icon: 'book',
      color: 0xFF3FB950,
      type: HabitType.counter,
      target: 20,
      unit: 'страниц',
      weekdays: WeekdayMask.weekdaysOnly,
    );

    final updated = (await repo.watchActive().first).single;
    expect(updated.title, 'Чтение');
    expect(updated.icon, 'book');
    expect(updated.type, HabitType.counter);
    expect(updated.target, 20);
    expect(updated.unit, 'страниц');
    expect(updated.weekdays, WeekdayMask.weekdaysOnly);
  });
}
