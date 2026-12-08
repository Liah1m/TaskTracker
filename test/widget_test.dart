import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:tasktracker/app/app.dart';
import 'package:tasktracker/data/database/app_database.dart';
import 'package:tasktracker/features/habits/habit_providers.dart';
import 'package:tasktracker/features/tasks/task_providers.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('ru');
  });

  testWidgets('главный экран показывает обе секции', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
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
