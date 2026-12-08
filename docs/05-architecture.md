# 05. Архитектура

## Обзор

Clean-ish архитектура в три слоя без оверинжиниринга:

```
UI (features/)  ──watch→  Providers (Riverpod)  ──→  Repositories  ──→  Drift DAO  ──→  SQLite
```

- **UI** не знает про SQL, получает готовые модели через `AsyncValue`.
- **Providers** связывают UI с репозиториями, кэшируют и трансформируют данные.
- **Repositories** — тонкая обёртка над DAO, единая точка записи и валидации.
- **DAO (Drift)** дают реактивные стримы (`watch…`), UI обновляется сам.

## Структура каталогов

```
lib/
  main.dart
  app/
    app.dart              # MaterialApp, тема, локализация
    router.dart           # go_router
    theme/
      app_theme.dart      # dark/light ThemeData из токенов
      tokens.dart         # цвета, отступы, радиусы (06-design.md)
  core/
    extensions/           # BuildContext, DateTime helpers
    utils/                # DateKey (YYYY-MM-DD), WeekdayMask
    widgets/              # общие: пустое состояние, прогресс-кольцо
  data/
    database/
      app_database.dart   # @DriftDatabase, миграции
      tables.dart         # определения таблиц
      daos/
        habits_dao.dart
        habit_logs_dao.dart
        tasks_dao.dart
    repositories/
      habits_repository.dart
      tasks_repository.dart
    models/               # доменные модели + мапперы из Drift rows
  domain/
    streak.dart           # расчёт стрика (чистая функция)
    day_progress.dart     # прогресс дня
  features/
    home/
      home_page.dart
      providers.dart
      widgets/
        habits_grid.dart
        habit_cell.dart
        tasks_section.dart
        task_tile.dart
        completed_group.dart
    habits/
      habit_edit_sheet.dart
      habit_providers.dart
    tasks/
      task_edit_sheet.dart
      task_providers.dart
```

## Зависимости (pubspec)

| Пакет | Зачем |
|---|---|
| `flutter_riverpod` | состояние, DI |
| `drift`, `drift_flutter`, `sqlite3` | БД и реактивные запросы (sqlite3 собирается нативно) |
| `go_router` | навигация (пока один маршрут, но готово к росту) |
| `intl` | русские даты/числа |
| `uuid` | идентификаторы |
| `flutter_local_notifications`, `timezone`, `flutter_timezone` | напоминания |
| `home_widget` | Android-виджет |
| `shared_preferences` | настройки |
| `path_provider`, `share_plus`, `file_picker` | экспорт/импорт |

Dev: `drift_dev`, `build_runner`, `flutter_lints`.

## Провайдеры (Riverpod)

```dart
final databaseProvider = Provider<AppDatabase>((ref) { ... });       // singleton

final todayProvider = Provider<DateTime>((ref) => DateKey.today());  // инвалидируется при смене суток

final habitsForTodayProvider = StreamProvider<List<HabitWithLog>>(...);
final tasksProvider          = StreamProvider<TasksView>(...);        // active + completed
final dayProgressProvider    = Provider<DayProgress>((ref) { ... });
final habitStreakProvider    = StreamProvider.family<int, String>(...);

// контроллеры записи
final taskController  = Provider<TaskController>(...);
final habitController = Provider<HabitController>(...);
```

Правила:

- Чтение — только `StreamProvider` (Drift watch). Никаких ручных `setState` для списков.
- Запись — через контроллеры: валидация → запись в БД → оптимистичный UI не нужен, стрим обновится сам.
- `todayProvider` обновляется по таймеру на ближайшую полночь и при `AppLifecycleState.resumed` (важно: приложение может провисеть в фоне ночь).

## Работа с датами

- `DateKey` — value object: `DateKey.from(DateTime)` в локальной зоне, `toString()` → `YYYY-MM-DD`, сравнение строк корректно лексикографически.
- Везде, где «день», используется `DateKey`, а не `DateTime` — исключает сдвиги из-за времени/UTC.
- Смена суток: слушаем `WidgetsBindingObserver.didChangeAppLifecycleState` + таймер до 00:00:05.

## Обработка ошибок

- Ошибки БД ловятся в репозиториях и превращаются в `AppFailure` (сообщение для SnackBar).
- `AsyncValue.error` показывается компактной плашкой с кнопкой «Повторить»; приложение не падает.
- Глобальный `FlutterError.onError` пишет в `debugPrint` (телеметрии нет по NFR-04).

## Миграции и кодогенерация

- `dart run build_runner build --delete-conflicting-outputs` для Drift.
- Версия схемы инкрементируется в `app_database.dart`, тесты миграций — `drift_dev`.
- Сгенерированные файлы (`*.g.dart`) коммитятся.

## Локализация

- Строки UI выносятся в `l10n/app_ru.arb` через `flutter_localizations` + `gen_l10n`, даже если язык один: это дешевле сделать сразу, чем рефакторить позже.
- Форматы дат — `intl` с локалью `ru_RU`.

## Тесты

| Уровень | Что покрываем |
|---|---|
| Unit | `WeekdayMask`, `DateKey`, расчёт стрика, прогресс дня |
| Repository | CRUD на in-memory Drift (`NativeDatabase.memory()`) |
| Widget | Главная: отметка задачи, отметка привычки, пустые состояния |

Цель MVP: ключевая доменная логика покрыта unit-тестами, остальное — смоук-тесты вручную.
