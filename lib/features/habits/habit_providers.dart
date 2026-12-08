import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers/today_provider.dart';
import '../../core/utils/weekday_mask.dart';
import '../../data/database/app_database.dart';
import '../../data/database/database_provider.dart';
import '../../data/repositories/habits_repository.dart';
import '../../domain/streak.dart';
import 'habit_models.dart';

final habitsRepositoryProvider = Provider<HabitsRepository>((ref) {
  return HabitsRepository(ref.watch(appDatabaseProvider).habitsDao);
});

final activeHabitsProvider = StreamProvider<List<Habit>>((ref) {
  return ref.watch(habitsRepositoryProvider).watchActive();
});

/// Р›РѕРіРё Р·Р° РїРѕСЃР»РµРґРЅРёРµ 90 РґРЅРµР№: С…РІР°С‚Р°РµС‚ РґР»СЏ СЃС‚СЂРёРєРѕРІ РЅР° РіР»Р°РІРЅРѕР№.
final recentHabitLogsProvider = StreamProvider<List<HabitLog>>((ref) {
  final today = ref.watch(todayProvider);
  return ref.watch(habitsRepositoryProvider).watchLogsSince(today.addDays(-90));
});

/// РџСЂРёРІС‹С‡РєРё, Р·Р°РїР»Р°РЅРёСЂРѕРІР°РЅРЅС‹Рµ РЅР° СЃРµРіРѕРґРЅСЏ, СЃ РѕС‚РјРµС‚РєРѕР№ Рё СЃС‚СЂРёРєРѕРј.
final habitsTodayProvider = Provider<List<HabitView>>((ref) {
  final today = ref.watch(todayProvider);
  final habits = ref.watch(activeHabitsProvider).value ?? const <Habit>[];
  final logs = ref.watch(recentHabitLogsProvider).value ?? const <HabitLog>[];

  final valuesByHabit = <String, Map<String, int>>{};
  for (final log in logs) {
    (valuesByHabit[log.habitId] ??= {})[log.date] = log.value;
  }

  final views = <HabitView>[];
  for (final habit in habits) {
    if (!WeekdayMask.includesDate(habit.weekdays, today.toDateTime())) {
      continue;
    }
    final values = valuesByHabit[habit.id] ?? const <String, int>{};
    views.add(
      HabitView(
        habit: habit,
        todayValue: values[today.toString()] ?? 0,
        streak: calculateStreak(
          habit: habit,
          valuesByDate: values,
          today: today,
        ),
      ),
    );
  }
  return views;
});

/// Р”РµР№СЃС‚РІРёСЏ РЅР°Рґ РїСЂРёРІС‹С‡РєР°РјРё РґР»СЏ UI.
class HabitsController {
  HabitsController(this._repository);

  final HabitsRepository _repository;

  Future<void> create({
    required String title,
    required String icon,
    required int color,
    required int type,
    int target = 1,
    String? unit,
    required int weekdays,
    String? reminderTime,
  }) => _repository.create(
    title: title,
    icon: icon,
    color: color,
    type: type,
    target: target,
    unit: unit,
    weekdays: weekdays,
    reminderTime: reminderTime,
  );

  Future<void> update(
    Habit habit, {
    required String title,
    required String icon,
    required int color,
    required int type,
    int target = 1,
    String? unit,
    required int weekdays,
    String? reminderTime,
  }) => _repository.update(
    habit,
    title: title,
    icon: icon,
    color: color,
    type: type,
    target: target,
    unit: unit,
    weekdays: weekdays,
    reminderTime: reminderTime,
  );

  Future<void> toggle(Habit habit) => _repository.toggle(habit);

  Future<void> clear(Habit habit) => _repository.clear(habit);

  Future<void> archive(String id) => _repository.archive(id);

  Future<void> restore(String id) => _repository.restore(id);
}

final habitsControllerProvider = Provider<HabitsController>((ref) {
  return HabitsController(ref.watch(habitsRepositoryProvider));
});
