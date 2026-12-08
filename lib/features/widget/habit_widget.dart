import 'dart:convert';

import 'package:drift_flutter/drift_flutter.dart';
import 'package:home_widget/home_widget.dart';

import '../../core/utils/date_key.dart';
import '../../core/utils/weekday_mask.dart';
import '../../data/database/app_database.dart';
import '../../data/repositories/habits_repository.dart';
import '../../domain/streak.dart';
import '../habits/habit_icons.dart';

/// Мост между приложением и Android-виджетом (docs/09-platform.md, M5).
abstract final class HabitWidget {
  static const _provider = 'HabitWidgetProvider';
  static const _qualifiedProvider =
      'dev.liah1m.tasktracker.HabitWidgetProvider';
  static const _payloadKey = 'habit_widget_payload';

  /// Регистрирует фоновый обработчик нажатий на виджет.
  static Future<void> registerBackgroundCallback() async {
    try {
      await HomeWidget.registerInteractivityCallback(widgetToggleCallback);
    } catch (_) {
      // На платформах без виджета просто ничего не делаем.
    }
  }

  /// Публикует состояние привычек на сегодня в виджет.
  static Future<void> push(List<HabitViewLike> views, DateKey today) async {
    try {
      final habits = <Map<String, Object?>>[];
      for (final view in views) {
        habits.add({
          'id': view.id,
          'emoji': emojiForIcon(view.icon),
          'title': view.title,
          'done': view.isDone,
          'status': view.isCounter
              ? '${view.todayValue}/${view.target}'
              : view.streak > 0
              ? '🔥 ${view.streak}'
              : '',
        });
      }
      final payload = jsonEncode({'date': dateLabel(today), 'habits': habits});
      await HomeWidget.saveWidgetData<String>(_payloadKey, payload);
      await HomeWidget.updateWidget(
        name: _provider,
        qualifiedAndroidName: _qualifiedProvider,
      );
    } catch (_) {
      // Виджет недоступен (тесты, iOS без таргета) — не критично.
    }
  }

  /// Пересобирает виджет из базы. Используется фоновым обработчиком.
  static Future<void> pushFromDb(AppDatabase db) async {
    final today = DateKey.today();
    final repo = HabitsRepository(db.habitsDao);
    final habits = await repo.watchActive().first;
    final logs = await repo.watchLogsSince(today.addDays(-90)).first;

    final valuesByHabit = <String, Map<String, int>>{};
    for (final log in logs) {
      (valuesByHabit[log.habitId] ??= {})[log.date] = log.value;
    }

    final views = <HabitViewLike>[];
    for (final habit in habits) {
      if (!WeekdayMask.includesDate(habit.weekdays, today.toDateTime())) {
        continue;
      }
      final values = valuesByHabit[habit.id] ?? const <String, int>{};
      final todayValue = values[today.toString()] ?? 0;
      final target = habit.type == 1 ? habit.target : 1;
      views.add(
        HabitViewLike(
          id: habit.id,
          icon: habit.icon,
          title: habit.title,
          type: habit.type,
          target: target,
          todayValue: todayValue,
          streak: calculateStreak(
            habit: habit,
            valuesByDate: values,
            today: today,
          ),
        ),
      );
    }
    await push(views, today);
  }

  /// Русская дата без intl: фоновый изолят не грузит локали.
  static String dateLabel(DateKey day) {
    const months = [
      'янв',
      'фев',
      'мар',
      'апр',
      'мая',
      'июн',
      'июл',
      'авг',
      'сен',
      'окт',
      'ноя',
      'дек',
    ];
    const weekdays = [
      'понедельник',
      'вторник',
      'среда',
      'четверг',
      'пятница',
      'суббота',
      'воскресенье',
    ];
    final date = day.toDateTime();
    return '${date.day} ${months[date.month - 1]}, '
        '${weekdays[date.weekday - 1]}';
  }
}

/// Минимальная модель для виджета, чтобы не тянуть UI-слой.
class HabitViewLike {
  HabitViewLike({
    required this.id,
    required this.icon,
    required this.title,
    required this.type,
    required this.target,
    required this.todayValue,
    required this.streak,
  });

  final String id;
  final String icon;
  final String title;
  final int type;
  final int target;
  final int todayValue;
  final int streak;

  bool get isCounter => type == 1;

  bool get isDone => todayValue >= (isCounter ? target : 1);
}

/// Фоновое нажатие по привычке в виджете: отметить/снять.
@pragma('vm:entry-point')
Future<void> widgetToggleCallback(Uri? uri) async {
  if (uri == null) return;
  final habitId = uri.queryParameters['id'];
  if (habitId == null || habitId.isEmpty) return;

  final db = AppDatabase(driftDatabase(name: 'tasktracker'));
  try {
    final habit = await db.habitsDao.byId(habitId);
    if (habit == null) return;
    await HabitsRepository(db.habitsDao).toggle(habit);
    await HabitWidget.pushFromDb(db);
  } catch (_) {
    // Фоновый изолят не должен падать.
  } finally {
    await db.close();
  }
}
