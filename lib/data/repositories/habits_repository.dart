import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../core/errors.dart';
import '../../core/utils/date_key.dart';
import '../../core/utils/weekday_mask.dart';
import '../../domain/streak.dart';
import '../database/app_database.dart';
import '../database/daos/habits_dao.dart';

/// Р’Р°Р»РёРґР°С†РёСЏ Рё Р·Р°РїРёСЃСЊ РїСЂРёРІС‹С‡РµРє Рё РѕС‚РјРµС‚РѕРє (docs/05-architecture.md).
class HabitsRepository {
  HabitsRepository(this._dao);

  final HabitsDao _dao;
  static const _uuid = Uuid();

  Stream<List<Habit>> watchActive() => _dao.watchActive();

  Stream<List<HabitLog>> watchLogsSince(DateKey since) =>
      _dao.watchLogsSince(since.toString());

  Future<void> create({
    required String title,
    required String icon,
    required int color,
    required int type,
    int target = 1,
    String? unit,
    required int weekdays,
    String? reminderTime,
  }) async {
    final normalized = _validate(
      title: title,
      type: type,
      target: target,
      unit: unit,
      weekdays: weekdays,
      reminderTime: reminderTime,
    );
    final now = DateTime.now().millisecondsSinceEpoch;
    await _dao.insertHabit(
      HabitsCompanion.insert(
        id: _uuid.v4(),
        title: normalized.title,
        icon: icon,
        color: color,
        type: type,
        createdAt: now,
        target: Value(normalized.target),
        unit: Value(normalized.unit),
        weekdays: Value(weekdays),
        reminderTime: Value(normalized.reminderTime),
        sortOrder: Value(now),
      ),
    );
  }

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
  }) async {
    final normalized = _validate(
      title: title,
      type: type,
      target: target,
      unit: unit,
      weekdays: weekdays,
      reminderTime: reminderTime,
    );
    await _dao.updateHabit(
      habit.id,
      HabitsCompanion(
        title: Value(normalized.title),
        icon: Value(icon),
        color: Value(color),
        type: Value(type),
        target: Value(normalized.target),
        unit: Value(normalized.unit),
        weekdays: Value(weekdays),
        reminderTime: Value(normalized.reminderTime),
      ),
    );
  }

  Future<void> archive(String id) => _dao.updateHabit(
    id,
    HabitsCompanion(archivedAt: Value(DateTime.now().millisecondsSinceEpoch)),
  );

  Future<void> restore(String id) =>
      _dao.updateHabit(id, HabitsCompanion(archivedAt: Value(null)));

  /// РћС‚РјРµС‚РєР° Р·Р° РґРµРЅСЊ: Р±РёРЅР°СЂРЅР°СЏ РїРµСЂРµРєР»СЋС‡Р°РµС‚СЃСЏ, СЃС‡С‘С‚С‡РёРє +1 РґРѕ С†РµР»Рё.
  Future<void> toggle(Habit habit, {DateKey? date}) async {
    final day = date ?? DateKey.today();
    final log = await _dao.logFor(habit.id, day.toString());
    final current = log?.value ?? 0;

    if (habit.type == HabitType.counter) {
      final next = (current + 1).clamp(0, habit.target);
      if (next == current) return;
      await _write(habit.id, day, next);
    } else {
      if (current >= 1) {
        await _dao.deleteLog(habit.id, day.toString());
      } else {
        await _write(habit.id, day, 1);
      }
    }
  }

  /// РЎР±СЂРѕСЃ РѕС‚РјРµС‚РєРё Р·Р° РґРµРЅСЊ.
  Future<void> clear(Habit habit, {DateKey? date}) =>
      _dao.deleteLog(habit.id, (date ?? DateKey.today()).toString());

  Future<void> _write(String habitId, DateKey date, int value) {
    return _dao.upsertLog(
      HabitLogsCompanion.insert(
        id: _uuid.v4(),
        habitId: habitId,
        date: date.toString(),
        value: Value(value),
        updatedAt: DateTime.now().millisecondsSinceEpoch,
      ),
    );
  }

  ({String title, int target, String? unit, String? reminderTime}) _validate({
    required String title,
    required int type,
    required int target,
    required String? unit,
    required int weekdays,
    required String? reminderTime,
  }) {
    final cleanTitle = title.trim();
    if (cleanTitle.isEmpty) {
      throw const AppFailure(
        'РќР°Р·РІР°РЅРёРµ РїСЂРёРІС‹С‡РєРё РЅРµ РјРѕР¶РµС‚ Р±С‹С‚СЊ РїСѓСЃС‚С‹Рј',
      );
    }
    if (cleanTitle.length > 200) {
      throw const AppFailure(
        'РќР°Р·РІР°РЅРёРµ РґР»РёРЅРЅРµРµ 200 СЃРёРјРІРѕР»РѕРІ',
      );
    }
    if (!WeekdayMask.isValid(weekdays)) {
      throw const AppFailure(
        'Р’С‹Р±РµСЂРёС‚Рµ С…РѕС‚СЏ Р±С‹ РѕРґРёРЅ РґРµРЅСЊ РЅРµРґРµР»Рё',
      );
    }
    if (type == HabitType.counter && target < 1) {
      throw const AppFailure(
        'Р¦РµР»СЊ РґРѕР»Р¶РЅР° Р±С‹С‚СЊ РЅРµ РјРµРЅСЊС€Рµ 1',
      );
    }
    final cleanUnit = unit?.trim();
    final cleanReminder = reminderTime?.trim();
    if (cleanReminder != null && cleanReminder.isNotEmpty) {
      final match = RegExp(r'^([01]\d|2[0-3]):([0-5]\d)$')
          .firstMatch(cleanReminder);
      if (match == null) {
        throw const AppFailure('Время напоминания должно быть в формате ЧЧ:ММ');
      }
    }
    return (
      title: cleanTitle,
      target: type == HabitType.counter ? target : 1,
      unit: cleanUnit == null || cleanUnit.isEmpty ? null : cleanUnit,
      reminderTime: cleanReminder == null || cleanReminder.isEmpty
          ? null
          : cleanReminder,
    );
  }
}
