/// Локальная дата без времени — ключ «дня» (docs/04-data-model.md, ADR-006).
///
/// Хранится и сравнивается как строка `YYYY-MM-DD` в локальной зоне устройства.
class DateKey implements Comparable<DateKey> {
  const DateKey(this.year, this.month, this.day);

  final int year;
  final int month;
  final int day;

  factory DateKey.from(DateTime dateTime) =>
      DateKey(dateTime.year, dateTime.month, dateTime.day);

  factory DateKey.today([DateTime? now]) => DateKey.from(now ?? DateTime.now());

  factory DateKey.parse(String value) {
    final parts = value.split('-');
    if (parts.length != 3) {
      throw FormatException('Ожидался формат YYYY-MM-DD', value);
    }
    final year = int.parse(parts[0]);
    final month = int.parse(parts[1]);
    final day = int.parse(parts[2]);
    final normalized = DateTime(year, month, day);
    if (normalized.year != year ||
        normalized.month != month ||
        normalized.day != day) {
      throw FormatException('Некорректная дата', value);
    }
    return DateKey(year, month, day);
  }

  static String _two(int value) => value.toString().padLeft(2, '0');

  DateTime toDateTime() => DateTime(year, month, day);

  DateKey addDays(int days) {
    final shifted = DateTime(year, month, day + days);
    return DateKey.from(shifted);
  }

  bool isBefore(DateKey other) => compareTo(other) < 0;

  bool isAfter(DateKey other) => compareTo(other) > 0;

  @override
  int compareTo(DateKey other) {
    if (year != other.year) return year.compareTo(other.year);
    if (month != other.month) return month.compareTo(other.month);
    return day.compareTo(other.day);
  }

  @override
  String toString() => '$year-${_two(month)}-${_two(day)}';

  @override
  bool operator ==(Object other) =>
      other is DateKey &&
      other.year == year &&
      other.month == month &&
      other.day == day;

  @override
  int get hashCode => Object.hash(year, month, day);
}
