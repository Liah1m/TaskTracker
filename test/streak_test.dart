import 'package:flutter_test/flutter_test.dart';
import 'package:tasktracker/core/utils/date_key.dart';
import 'package:tasktracker/core/utils/weekday_mask.dart';
import 'package:tasktracker/data/database/app_database.dart';
import 'package:tasktracker/domain/streak.dart';

Habit habit({
  required int type,
  int target = 1,
  int weekdays = WeekdayMask.everyDay,
  DateTime? createdAt,
}) {
  return Habit(
    id: 'h',
    title: 'Привычка',
    icon: 'water',
    color: 0xFF4C8DFF,
    type: type,
    target: target,
    weekdays: weekdays,
    sortOrder: 0,
    createdAt: (createdAt ?? DateTime(2020, 1, 1)).millisecondsSinceEpoch,
  );
}

Map<String, int> logs(List<String> dates) => {for (final d in dates) d: 1};

void main() {
  group('calculateStreak', () {
    final today = const DateKey(2026, 12, 8); // вторник

    test('ежедневная бинарная: считает подряд идущие дни', () {
      final value = calculateStreak(
        habit: habit(type: HabitType.binary),
        valuesByDate: logs(['2026-12-08', '2026-12-07', '2026-12-06']),
        today: today,
      );
      expect(value, 3);
    });

    test('сегодня не отмечено — стрик не обнуляется', () {
      final value = calculateStreak(
        habit: habit(type: HabitType.binary),
        valuesByDate: logs(['2026-12-07', '2026-12-06', '2026-12-05']),
        today: today,
      );
      expect(value, 3);
    });

    test('незапланированные дни не разрывают серию', () {
      // Пн–Пт: сегодня вторник 8-е, впереди понедельник 7-е,
      // затем выходные 5–6 (пропуск), пятница 4-е.
      final value = calculateStreak(
        habit: habit(
          type: HabitType.binary,
          weekdays: WeekdayMask.weekdaysOnly,
        ),
        valuesByDate: logs([
          '2026-12-08',
          '2026-12-07',
          '2026-12-04',
          '2026-12-03',
          '2026-12-02',
          '2026-12-01',
        ]),
        today: today,
      );
      expect(value, 6);
    });

    test('счётчик: цель должна быть достигнута', () {
      final view = habit(type: HabitType.counter, target: 8);

      expect(
        calculateStreak(
          habit: view,
          valuesByDate: {'2026-12-08': 5, '2026-12-07': 8},
          today: today,
        ),
        1,
      );
      expect(
        calculateStreak(
          habit: view,
          valuesByDate: {'2026-12-08': 8, '2026-12-07': 8},
          today: today,
        ),
        2,
      );
    });

    test('не считает дни раньше создания привычки', () {
      final value = calculateStreak(
        habit: habit(type: HabitType.binary, createdAt: DateTime(2026, 12, 7)),
        valuesByDate: logs(['2026-12-08', '2026-12-07', '2026-12-06']),
        today: today,
      );
      expect(value, 2);
    });
  });
}
