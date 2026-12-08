import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tasktracker/app/app.dart';
import 'package:tasktracker/core/settings/settings_providers.dart';
import 'package:tasktracker/data/database/app_database.dart';
import 'package:tasktracker/features/habits/habit_providers.dart';
import 'package:tasktracker/features/tasks/task_providers.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('ru');
  });

  testWidgets('главный экран показывает обе секции', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final preferences = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(preferences),
          activeTasksProvider.overrideWith((ref) => Stream.value(<Task>[])),
          completedTasksProvider.overrideWith((ref) => Stream.value(<Task>[])),
          activeHabitsProvider.overrideWith((ref) => Stream.value(<Habit>[])),
          recentHabitLogsProvider.overrideWith(
            (ref) => Stream.value(<HabitLog>[]),
          ),
        ],
        child: const TaskTrackerApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('ПРИВЫЧКИ'), findsOneWidget);
    expect(find.text('ЗАДАЧИ'), findsOneWidget);
    expect(find.text('Задач нет. Нажмите +, чтобы добавить.'), findsOneWidget);
  });
}
