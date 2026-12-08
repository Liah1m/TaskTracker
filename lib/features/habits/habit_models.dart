import '../../data/database/app_database.dart';
import '../../domain/streak.dart';

/// Привычка, подготовленная к показу на главной.
class HabitView {
  const HabitView({
    required this.habit,
    required this.todayValue,
    required this.streak,
  });

  final Habit habit;
  final int todayValue;
  final int streak;

  bool get isCounter => habit.type == HabitType.counter;

  bool get isDone => todayValue >= (isCounter ? habit.target : 1);
}
