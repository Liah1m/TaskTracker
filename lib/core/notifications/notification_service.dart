import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../../core/utils/weekday_mask.dart';
import '../../data/database/app_database.dart';

/// Локальные напоминания о привычках (docs/09-platform.md).
class NotificationService {
  NotificationService._();

  static final instance = NotificationService._();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  bool _initialized = false;

  static const _details = NotificationDetails(
    android: AndroidNotificationDetails(
      'habits',
      'Привычки',
      channelDescription: 'Напоминания о привычках',
      importance: Importance.defaultImportance,
      priority: Priority.defaultPriority,
    ),
    iOS: DarwinNotificationDetails(),
  );

  /// Вызывается один раз при старте приложения.
  Future<void> initialize() async {
    if (_initialized) return;
    try {
      tzdata.initializeTimeZones();
      final local = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(local.identifier));
    } catch (_) {
      // Часовой пояс не определился — работаем в UTC, напоминания всё равно
      // запланируются на ближайшее локальное время.
    }

    try {
      await _plugin.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('@mipmap/ic_launcher'),
          iOS: DarwinInitializationSettings(
            requestAlertPermission: false,
            requestBadgePermission: false,
            requestSoundPermission: false,
          ),
        ),
      );
      _initialized = true;
    } catch (_) {
      _initialized = false;
    }
  }

  /// Запрашивает разрешения. Вызывается при включении напоминания.
  Future<void> requestPermissions() async {
    if (!_initialized) return;
    try {
      final android = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      await android?.requestNotificationsPermission();
      await android?.requestExactAlarmsPermission();
      await _plugin
          .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin
          >()
          ?.requestPermissions(alert: true, badge: true, sound: true);
    } catch (_) {
      // Пользователь отказал или платформа не поддерживает — молча продолжаем.
    }
  }

  /// Пересоздаёт все напоминания по актуальному списку привычек.
  Future<void> rescheduleAll(List<Habit> habits) async {
    if (!_initialized) return;
    try {
      await _plugin.cancelAll();
      var mode = AndroidScheduleMode.exactAllowWhileIdle;
      try {
        final android = _plugin
            .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin
            >();
        if (android != null &&
            await android.canScheduleExactNotifications() == false) {
          mode = AndroidScheduleMode.inexactAllowWhileIdle;
        }
      } catch (_) {}

      for (final habit in habits) {
        final time = _parseTime(habit.reminderTime);
        if (time == null) continue;

        for (
          var weekday = DateTime.monday;
          weekday <= DateTime.sunday;
          weekday++
        ) {
          if (!WeekdayMask.includesWeekday(habit.weekdays, weekday)) continue;

          await _plugin.zonedSchedule(
            id: _notificationId(habit.id, weekday),
            title: habit.title,
            body: 'Пора выполнить привычку',
            scheduledDate: _nextInstance(weekday, time.$1, time.$2),
            notificationDetails: _details,
            androidScheduleMode: mode,
            matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
            payload: habit.id,
          );
        }
      }
    } catch (_) {
      // Не роняем приложение из-за уведомлений.
    }
  }

  /// Отменяет все запланированные уведомления.
  Future<void> cancelAll() async {
    if (!_initialized) return;
    try {
      await _plugin.cancelAll();
    } catch (_) {
      // Плагин недоступен — ничего не делаем.
    }
  }

  Future<void> cancelForHabit(String habitId) async {
    if (!_initialized) return;
    for (var weekday = DateTime.monday; weekday <= DateTime.sunday; weekday++) {
      try {
        await _plugin.cancel(id: _notificationId(habitId, weekday));
      } catch (_) {}
    }
  }

  int _notificationId(String habitId, int weekday) {
    final base = habitId.hashCode.abs() % 100000000;
    return base * 10 + weekday;
  }

  (int, int)? _parseTime(String? raw) {
    if (raw == null) return null;
    final parts = raw.split(':');
    if (parts.length != 2) return null;
    final hour = int.tryParse(parts[0]);
    final minute = int.tryParse(parts[1]);
    if (hour == null || minute == null) return null;
    if (hour < 0 || hour > 23 || minute < 0 || minute > 59) return null;
    return (hour, minute);
  }

  tz.TZDateTime _nextInstance(int weekday, int hour, int minute) {
    final now = tz.TZDateTime.now(tz.local);
    var date = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      hour,
      minute,
    );
    while (date.weekday != weekday || !date.isAfter(now)) {
      date = date.add(const Duration(days: 1));
    }
    return date;
  }
}
