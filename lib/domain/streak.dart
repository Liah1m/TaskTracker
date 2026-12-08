import '../core/utils/date_key.dart';
import '../core/utils/weekday_mask.dart';
import '../data/database/app_database.dart';

/// Тип привычки (docs/04-data-model.md).
abstract final class HabitType {
  static const int binary = 0;
  static const int counter = 1;
}

/// Стрик: число подряд выполненных запланированных дней.
///
/// Считается на лету из логов, не хранится (ADR-005).
/// Незапланированные дни не разрывают серию; сегодняшний день
/// не обнуляет стрик до полуночи.
int calculateStreak({
  required Habit habit,
  required Map<String, int> valuesByDate,
  required DateKey today,
}) {
  final target = habit.type == HabitType.counter ? habit.target : 1;

  bool isDone(DateKey date) => (valuesByDate[date.toString()] ?? 0) >= target;

  final created = DateKey.from(
    DateTime.fromMillisecondsSinceEpoch(habit.createdAt),
  );

  var cursor = today;
  if (!isDone(cursor)) cursor = cursor.addDays(-1);

  var streak = 0;
  while (!cursor.isBefore(created)) {
    if (!WeekdayMask.includesDate(habit.weekdays, cursor.toDateTime())) {
      cursor = cursor.addDays(-1);
      continue;
    }
    if (!isDone(cursor)) break;
    streak++;
    cursor = cursor.addDays(-1);
  }
  return streak;
}
