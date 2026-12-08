import 'package:flutter_test/flutter_test.dart';
import 'package:tasktracker/core/utils/date_key.dart';

void main() {
  group('DateKey', () {
    test('форматирует с ведущими нулями', () {
      expect(const DateKey(2026, 12, 8).toString(), '2026-12-08');
      expect(const DateKey(2026, 1, 5).toString(), '2026-01-05');
    });

    test('создаётся из DateTime без времени', () {
      final key = DateKey.from(DateTime(2026, 12, 8, 23, 59, 59));
      expect(key, const DateKey(2026, 12, 8));
    });

    test('парсит и валидирует строку', () {
      expect(DateKey.parse('2026-12-08'), const DateKey(2026, 12, 8));
      expect(() => DateKey.parse('2026-13-01'), throwsFormatException);
      expect(() => DateKey.parse('2026-02-30'), throwsFormatException);
      expect(() => DateKey.parse('08.12.2026'), throwsFormatException);
    });

    test('прибавляет дни через границу месяца и года', () {
      expect(const DateKey(2026, 12, 31).addDays(1), const DateKey(2027, 1, 1));
      expect(const DateKey(2026, 2, 28).addDays(1), const DateKey(2026, 3, 1));
      expect(const DateKey(2026, 3, 1).addDays(-1), const DateKey(2026, 2, 28));
    });

    test('сравнивается лексикографически', () {
      expect(
        const DateKey(2026, 1, 9).isBefore(const DateKey(2026, 1, 10)),
        isTrue,
      );
      expect(
        const DateKey(2027, 1, 1).isAfter(const DateKey(2026, 12, 31)),
        isTrue,
      );
      expect(const DateKey(2026, 5, 5).compareTo(const DateKey(2026, 5, 5)), 0);
    });
  });
}
