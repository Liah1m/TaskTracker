# 09. Платформы: уведомления, виджеты, сборка

## Идентификаторы и версии

| Параметр | Значение |
|---|---|
| applicationId / bundleId | `dev.liah1m.tasktracker` |
| Название | TaskTracker |
| Android minSdk | 26 (Android 8.0) |
| Android compileSdk | 37 + core library desugaring (требование `flutter_local_notifications` 23) |
| Android targetSdk | актуальный на момент сборки |
| iOS deployment target | 14.0 |
| Версия | `0.3.0+4` (semver + build number) |

## Подпись

Сейчас release-APK подписывается debug-ключом: этого достаточно для личной установки и GitHub Releases,
но не для Google Play. Перед публикацией в стор — создать keystore и `signingConfigs.release`.

## Локальные уведомления (M4)

Пакеты: `flutter_local_notifications`, `timezone`, `flutter_timezone`.

- Инициализация `tz.initializeTimeZones()` + локальная зона устройства в `main()`.
- Разрешение запрашивается **не при старте**, а в момент первого включения напоминания у привычки (`requestNotificationsPermission`).
- Android 13+ — `POST_NOTIFICATIONS`; Android 12+ — `SCHEDULE_EXACT_ALARM` (или `USE_EXACT_ALARM`, если допустимо политикой). Без точного будильника используем `inexactAllowWhileIdle`.
- Android 14+ — проверка `canScheduleExactNotifications`, при отказе — мягкое предупреждение в UI.
- Планирование: для каждой привычки с `reminder_time` — повторяющееся уведомление по выбранным дням недели (`DateTimeComponents.dayOfWeekAndTime`).
- ID уведомления детерминирован: `habitId.hashCode & 0x7FFFFFFF` — позволяет отменять/перепланировать без хранения.
- Перепланирование при: изменении дней/времени, удалении привычки, импорте, смене часового пояса.
- iOS: `UNUserNotificationCenter`, те же правила; лимит 64 pending-уведомлений — недельный повтор укладывается в 1 на привычку.

## Виджет (M5)

### Android

- `home_widget` + собственный `AppWidgetProvider` (Kotlin) + `RemoteViews`-лейаут.
- Показываем до 5 привычек дня с состоянием; тап по привычке — `PendingIntent` → фоновая отметка через `HomeWidgetBackgroundIntent` и запись в БД.
- Обновление: после любого изменения в приложении вызываем `HomeWidget.updateWidget(...)`; плюс периодическое обновление при смене суток.
- Ограничения: нет анимаций, ограниченный набор вьюх, обновление не чаще системного лимита.
- iOS-виджет не реализован: нужен WidgetKit-таргет и Mac для сборки.

### iOS (отложено)

- Требуется WidgetKit-таргет на Swift + App Group для обмена данными.
- Реализуется только после Android-версии; оценка — отдельная задача.

## Сборка и релиз

### Android

```bash
flutter build appbundle --release
```

- Keystore генерируется один раз, **не коммитится**; путь и пароли — в `key.properties` (в `.gitignore`) и в GitHub Secrets для CI.
- Подпись: `signingConfigs.release` в `build.gradle`.

### iOS

Локально из Windows невозможно. Варианты:

1. CI на macOS-раннере (GitHub Actions `macos-latest`) — `flutter build ipa`, сертификаты через secrets.
2. Сборка на Mac (друг/аренда) — `flutter build ipa` вручную.

Для личного использования достаточно Android-сборки; iOS — по необходимости.

### CI (опционально, после M2)

GitHub Actions: `flutter analyze`, `flutter test`, сборка APK на push в `main`. Публикация в сторы не автоматизируется.

## Формат бэкапа (M6)

Один JSON-файл, версионированный:

```json
{
  "format": "tasktracker.backup",
  "version": 1,
  "exportedAt": "2026-12-08T12:00:00Z",
  "habits": [
    {
      "id": "uuid",
      "title": "Вода",
      "icon": "water",
      "color": 4283215359,
      "type": 1,
      "target": 8,
      "unit": "стаканов",
      "weekdays": 127,
      "reminderTime": "09:00",
      "sortOrder": 0,
      "createdAt": 1765200000000
    }
  ],
  "habitLogs": [
    { "habitId": "uuid", "date": "2026-12-08", "value": 3 }
  ],
  "tasks": [
    {
      "id": "uuid",
      "title": "Позвонить маме",
      "notes": null,
      "dueDate": "2026-12-08",
      "isDone": false,
      "completedAt": null,
      "sortOrder": 0,
      "createdAt": 1765200000000
    }
  ]
}
```

Правила импорта:

- `version` больше поддерживаемой — отказ с понятным сообщением.
- В файле также сохраняются `habitLogs[].id/updatedAt`, `habits[].archivedAt` и `tasks[].deletedAt` — чтобы восстановление было точным.
- Режим «дополнить»: записи с существующим `id` пропускаются (идемпотентность).
- Режим «заменить»: очистка таблиц в транзакции, затем вставка; при любой ошибке — откат.
- Логи привычек восстанавливаются по `(habitId, date)` с upsert.

## Приватность

- Нет сетевых вызовов, аналитики, Crashlytics.
- Файлы бэкапа создаются во временном каталоге и удаляются после шаринга.
- В манифесте нет `INTERNET`-разрешения, кроме необходимого для `share_plus` на некоторых устройствах (проверить и минимизировать).

## Чеклист релиза

- [ ] Версия и build number подняты
- [ ] `flutter analyze` и `flutter test` зелёные
- [ ] Тёмная и светлая темы проверены
- [ ] Уведомления проверены на реальном устройстве (не эмуляторе)
- [ ] Экспорт/импорт проверены
- [ ] Иконка и splash на месте
- [ ] Тег `v1.0.0` в git, релиз на GitHub
