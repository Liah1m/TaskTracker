import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tasktracker/app/app.dart';
import 'package:tasktracker/core/settings/settings_providers.dart';
import 'package:tasktracker/core/utils/weekday_mask.dart';
import 'package:tasktracker/data/database/app_database.dart';
import 'package:tasktracker/data/database/database_provider.dart';
import 'package:tasktracker/data/repositories/habits_repository.dart';
import 'package:tasktracker/data/repositories/tasks_repository.dart';
import 'package:tasktracker/domain/streak.dart';
import 'package:tasktracker/features/habits/habit_cell.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('ru');
  });

  late AppDatabase db;
  late SharedPreferences preferences;
  late TasksRepository tasks;
  late HabitsRepository habits;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    tasks = TasksRepository(db.tasksDao);
    habits = HabitsRepository(db.habitsDao);
    SharedPreferences.setMockInitialValues({});
    preferences = await SharedPreferences.getInstance();
  });

  tearDown(() => db.close());

  Future<void> pumpApp(WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          sharedPreferencesProvider.overrideWithValue(preferences),
        ],
        child: const TaskTrackerApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('отмечает задачу выполненной и возвращает обратно', (
    tester,
  ) async {
    await tasks.create(title: 'Позвонить маме');
    await pumpApp(tester);

    expect(find.text('Позвонить маме'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.check));
    await tester.pumpAndSettle();

    expect(find.text('Выполнено (1)'), findsOneWidget);
    expect((await db.tasksDao.all()).single.isDone, isTrue);

    await tasks.setDone((await db.tasksDao.all()).single.id, done: false);
    await tester.pumpAndSettle();
    expect(find.text('Позвонить маме'), findsOneWidget);
  });

  testWidgets('отмечает привычку и показывает прогресс дня', (tester) async {
    await habits.create(
      title: 'Вода',
      icon: 'water',
      color: 0xFF4C8DFF,
      type: HabitType.binary,
      weekdays: WeekdayMask.everyDay,
    );
    await pumpApp(tester);

    expect(find.text('Вода'), findsOneWidget);

    await tester.tap(find.byType(HabitCell));
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.check_circle), findsOneWidget);
    expect(find.text('1/1'), findsOneWidget);

    final logs = await db.habitsDao.allLogs();
    expect(logs.single.value, 1);
  });
}
