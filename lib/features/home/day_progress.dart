import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../tasks/task_providers.dart';
import '../habits/habit_providers.dart';

/// Общий прогресс дня: привычки (запланированные на сегодня) + задачи.
final dayProgressProvider = Provider<({int done, int total})>((ref) {
  final tasks = ref.watch(tasksDayProgressProvider);
  final habits = ref.watch(habitsTodayProvider);
  final habitsDone = habits.where((h) => h.isDone).length;

  return (
    done: tasks.done + habitsDone,
    total: tasks.total + habits.length,
  );
});
