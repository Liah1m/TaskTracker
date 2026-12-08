import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:tasktracker/core/utils/date_key.dart';
import 'package:tasktracker/core/utils/date_labels.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('ru');
  });

  group('dueDateLabel', () {
    final now = DateTime(2026, 12, 8, 15, 30);

    test('сегодня, завтра, вчера', () {
      expect(dueDateLabel(const DateKey(2026, 12, 8), now: now), 'сегодня');
      expect(dueDateLabel(const DateKey(2026, 12, 9), now: now), 'завтра');
      expect(dueDateLabel(const DateKey(2026, 12, 7), now: now), 'вчера');
    });

    test('другая дата в этом году — без года', () {
      expect(dueDateLabel(const DateKey(2026, 12, 20), now: now), '20 дек.');
      expect(dueDateLabel(const DateKey(2026, 1, 5), now: now), '5 янв.');
    });

    test('другой год — с годом', () {
      expect(
        dueDateLabel(const DateKey(2025, 5, 3), now: now),
        '3 мая 2025',
      );
    });
  });

  group('isOverdue', () {
    final now = DateTime(2026, 12, 8);

    test('вчера просрочено, сегодня и завтра нет', () {
      expect(isOverdue(const DateKey(2026, 12, 7), now: now), isTrue);
      expect(isOverdue(const DateKey(2026, 12, 8), now: now), isFalse);
      expect(isOverdue(const DateKey(2026, 12, 9), now: now), isFalse);
    });
  });
}
