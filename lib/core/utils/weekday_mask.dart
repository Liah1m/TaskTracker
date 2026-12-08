/// Битовая маска дней недели привычки (docs/04-data-model.md).
///
/// bit 0 = Понедельник, ... bit 6 = Воскресенье.
abstract final class WeekdayMask {
  /// Все семь дней.
  static const int everyDay = 0x7F;

  /// Понедельник — пятница.
  static const int weekdaysOnly = 0x1F;

  /// Выходные: суббота и воскресенье.
  static const int weekend = 0x60;

  /// Бит для [DateTime.weekday] (1 = Пн ... 7 = Вс).
  static int bitForDate(DateTime date) => 1 << (date.weekday - 1);

  /// Бит для дня недели из `DateTime.weekday`.
  static int bitForWeekday(int weekday) {
    assert(weekday >= DateTime.monday && weekday <= DateTime.sunday);
    return 1 << (weekday - 1);
  }

  static bool includesDate(int mask, DateTime date) =>
      mask & bitForDate(date) != 0;

  static bool includesWeekday(int mask, int weekday) =>
      mask & bitForWeekday(weekday) != 0;

  static int withWeekday(int mask, int weekday) =>
      mask | bitForWeekday(weekday);

  static int withoutWeekday(int mask, int weekday) =>
      mask & ~bitForWeekday(weekday);

  static int toggle(int mask, int weekday) =>
      mask ^ bitForWeekday(weekday);

  /// Список включённых дней в порядке Пн..Вс.
  static List<int> weekdaysOf(int mask) => [
    for (var weekday = DateTime.monday; weekday <= DateTime.sunday; weekday++)
      if (includesWeekday(mask, weekday)) weekday,
  ];

  /// Валидна ли маска: хотя бы один день и нет лишних битов.
  static bool isValid(int mask) => mask != 0 && mask & ~everyDay == 0;
}
