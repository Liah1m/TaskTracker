import 'package:intl/intl.dart';

import 'date_key.dart';

/// Человекочитаемая подпись даты: «сегодня», «завтра», «8 дек».
String dueDateLabel(DateKey date, {DateTime? now}) {
  final today = DateKey.today(now);
  if (date == today) return 'сегодня';
  if (date == today.addDays(1)) return 'завтра';
  if (date == today.addDays(-1)) return 'вчера';

  final dateTime = date.toDateTime();
  final pattern = dateTime.year == today.year ? 'd MMM' : 'd MMM yyyy';
  return DateFormat(pattern, 'ru').format(dateTime);
}

/// Просрочена ли дата относительно сегодняшнего дня.
bool isOverdue(DateKey date, {DateTime? now}) =>
    date.isBefore(DateKey.today(now));
