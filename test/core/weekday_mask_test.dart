import 'package:flutter_test/flutter_test.dart';
import 'package:tasktracker/core/utils/weekday_mask.dart';

void main() {
  group('WeekdayMask', () {
    test('everyDay содержит все дни', () {
      for (var day = DateTime.monday; day <= DateTime.sunday; day++) {
        expect(WeekdayMask.includesWeekday(WeekdayMask.everyDay, day), isTrue);
      }
      expect(WeekdayMask.weekdaysOf(WeekdayMask.everyDay).length, 7);
    });

    test('Пн/Ср/Пт — маска 21 (0b0010101)', () {
      var mask = 0;
      for (final day in [
        DateTime.monday,
        DateTime.wednesday,
        DateTime.friday,
      ]) {
        mask = WeekdayMask.withWeekday(mask, day);
      }
      expect(mask, 21);
      expect(WeekdayMask.includesWeekday(mask, DateTime.tuesday), isFalse);
      expect(WeekdayMask.weekdaysOf(mask), [
        DateTime.monday,
        DateTime.wednesday,
        DateTime.friday,
      ]);
    });

    test('будни — 31 (0b0011111), выходные — 96 (0b1100000)', () {
      expect(WeekdayMask.weekdaysOnly, 31);
      expect(WeekdayMask.weekend, 96);
      expect(
        WeekdayMask.includesWeekday(WeekdayMask.weekdaysOnly, DateTime.sunday),
        isFalse,
      );
      expect(
        WeekdayMask.includesWeekday(WeekdayMask.weekend, DateTime.saturday),
        isTrue,
      );
    });

    test('toggle и withoutWeekday убирают день', () {
      var mask = WeekdayMask.everyDay;
      mask = WeekdayMask.withoutWeekday(mask, DateTime.sunday);
      expect(WeekdayMask.includesWeekday(mask, DateTime.sunday), isFalse);
      mask = WeekdayMask.toggle(mask, DateTime.sunday);
      expect(WeekdayMask.includesWeekday(mask, DateTime.sunday), isTrue);
      expect(mask, WeekdayMask.everyDay);
    });

    test('includesDate учитывает день недели даты', () {
      // 8 декабря 2026 — вторник.
      final tuesday = DateTime(2026, 12, 8);
      final mondayOnly = WeekdayMask.bitForWeekday(DateTime.monday);
      expect(
        WeekdayMask.includesDate(WeekdayMask.weekdaysOnly, tuesday),
        isTrue,
      );
      expect(WeekdayMask.includesDate(WeekdayMask.weekend, tuesday), isFalse);
      expect(WeekdayMask.includesDate(mondayOnly, tuesday), isFalse);
    });

    test('валидация маски', () {
      expect(WeekdayMask.isValid(WeekdayMask.everyDay), isTrue);
      expect(WeekdayMask.isValid(0), isFalse);
      expect(WeekdayMask.isValid(0x80), isFalse);
    });
  });
}
