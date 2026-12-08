# TaskTracker

Трекер привычек и список задач в одном приложении: один главный экран, привычки плитками сверху, задачи списком снизу. Flutter, Android и iOS, все данные локально.

> Статус: ранняя разработка. Готов каркас (M0); задачи и привычки — в работе.
> Android APK уже можно установить и посмотреть.

## Скачать

- **Последний APK:** [TaskTracker-0.0.1.apk](https://github.com/Liah1m/TaskTracker/releases/download/v0.0.1/TaskTracker-0.0.1.apk)
- **Все релизы:** https://github.com/Liah1m/TaskTracker/releases
- **Исходный код:** https://github.com/Liah1m/TaskTracker

> ⚠️ Текущая сборка — каркас: главный экран с датой и пустыми секциями. Добавление задач и привычек появится в следующих версиях.

## Установка на Android

1. Открой ссылку на APK **в браузере телефона** (не на компьютере).
2. Скачай файл `TaskTracker-0.0.1.apk`.
3. Открой загруженный файл. Если система спросит — разреши установку из этого источника:
   - Настройки → Приложения → Специальный доступ → Установка неизвестных приложений → выбрать браузер → «Разрешить».
4. Нажми «Установить», затем «Открыть».

Требования: Android 8.0 (API 26) и выше.

## Запуск из исходников

Нужно: Flutter 3.50.2 (stable), Android SDK 36, JDK 17+ (подойдёт JDK из Android Studio), git.

```bash
git clone https://github.com/Liah1m/TaskTracker.git
cd TaskTracker
flutter pub get
flutter run
```

Сборка APK:

```bash
# универсальный APK
flutter build apk --release

# файл появится здесь:
# build/app/outputs/flutter-apk/app-release.apk
```

Проверки перед коммитом:

```bash
flutter analyze
flutter test
```

### Если `flutter` не найден

Добавь `C:\Development\flutter\bin` в `PATH` и перезапусти терминал и редактор.

## Структура проекта

```
lib/
  app/           тема, токены, корневой виджет
  core/          утилиты: DateKey, WeekdayMask
  data/          Drift: таблицы, база, DAO, репозитории
  domain/        стрики, прогресс дня
  features/      home, habits, tasks
docs/            проектная документация
test/            unit- и widget-тесты
```

## Документация

- [Оглавление docs](docs/README.md)
- [Продукт](docs/01-product.md)
- [Требования](docs/02-requirements.md)
- [UX и экраны](docs/03-ux-flows.md)
- [Модель данных](docs/04-data-model.md)
- [Архитектура](docs/05-architecture.md)
- [Дизайн-система](docs/06-design.md)
- [Дорожная карта](docs/07-roadmap.md)
- [Журнал решений](docs/08-decisions.md)
- [Платформы и релиз](docs/09-platform.md)

## План

| Этап | Содержание | Статус |
|---|---|---|
| M0 | Каркас Flutter + Drift, тема, экран-скелет | ✅ готово |
| M1 | Задачи: создание, редактирование, удаление, отметка | 🔜 следующее |
| M2 | Привычки, стрики, прогресс дня | ⏳ |
| M3 | Полировка, анимации, доступность | ⏳ |
| M4 | Напоминания | ⏳ |
| M5 | Виджет на домашний экран | ⏳ |
| M6 | Экспорт и импорт данных | ⏳ |

Подробнее — в [roadmap](docs/07-roadmap.md).

## Лицензия

Личный проект, лицензия не задана.
