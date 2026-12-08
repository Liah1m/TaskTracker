import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers/today_provider.dart';
import '../habits/habit_providers.dart';
import 'habit_widget.dart';

/// Обновляет Android-виджет при каждом изменении привычек или смене суток.
final habitWidgetSyncProvider = Provider<void>((ref) {
  void push() {
    final today = ref.read(todayProvider);
    final views = ref.read(habitsTodayProvider);
    HabitWidget.push([
      for (final view in views)
        HabitViewLike(
          id: view.habit.id,
          icon: view.habit.icon,
          title: view.habit.title,
          type: view.habit.type,
          target: view.habit.target,
          todayValue: view.todayValue,
          streak: view.streak,
        ),
    ], today);
  }

  ref.listen(habitsTodayProvider, (_, _) => push());
  ref.listen(todayProvider, (_, _) => push());
  Future<void>.microtask(push);
});
