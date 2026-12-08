# 04. Модель данных

Хранилище — SQLite через Drift. Все даты, относящиеся к дням, хранятся как **локальная дата** в формате `YYYY-MM-DD` (TEXT), без времени и без UTC — это ключ «дня привычки». Моменты времени (создание, выполнение) — ISO-8601 UTC или unix ms.

## Таблицы

### habits

| Поле | Тип | Ограничения | Описание |
|---|---|---|---|
| id | TEXT | PK, uuid v4 | |
| title | TEXT | NOT NULL, len ≤ 200 | Название |
| icon | TEXT | NOT NULL | Ключ иконки (например, `water`, `book`) |
| color | INTEGER | NOT NULL | ARGB |
| type | INTEGER | NOT NULL, 0/1 | 0 = binary, 1 = counter |
| target | INTEGER | NOT NULL, default 1 | Для counter — цель за день |
| unit | TEXT | NULL | «стаканов», только counter |
| weekdays | INTEGER | NOT NULL, 1..127 | Битовая маска, см. ниже |
| reminder_time | TEXT | NULL | `HH:mm` локально (P1) |
| sort_order | INTEGER | NOT NULL, default 0 | Порядок в сетке |
| archived_at | INTEGER | NULL | Мягкое удаление |
| created_at | INTEGER | NOT NULL | unix ms |

Индексы: `idx_habits_active` по `(archived_at, sort_order)`.

### habit_logs

| Поле | Тип | Ограничения | Описание |
|---|---|---|---|
| id | TEXT | PK | |
| habit_id | TEXT | NOT NULL, FK → habits(id) ON DELETE CASCADE | |
| date | TEXT | NOT NULL, `YYYY-MM-DD` | День |
| value | INTEGER | NOT NULL, ≥ 0 | 0/1 для binary; прогресс для counter |
| updated_at | INTEGER | NOT NULL | unix ms |

Ограничение: `UNIQUE(habit_id, date)`, индекс `idx_logs_date (date)`.

Правило: **отсутствие строки = 0** (не выполнено). Строка создаётся при первой отметке. Для binary значение всегда 1; снятие отметки — удаление строки.

### tasks

| Поле | Тип | Ограничения | Описание |
|---|---|---|---|
| id | TEXT | PK | |
| title | TEXT | NOT NULL, len ≤ 200 | |
| notes | TEXT | NULL, len ≤ 2000 | |
| due_date | TEXT | NULL, `YYYY-MM-DD` | Дедлайн-день |
| is_done | INTEGER | NOT NULL, default 0 | 0/1 |
| completed_at | INTEGER | NULL | unix ms |
| sort_order | INTEGER | NOT NULL, default 0 | Ручной порядок (P2) |
| created_at | INTEGER | NOT NULL | unix ms |
| deleted_at | INTEGER | NULL | Мягкое удаление под undo |

Индексы: `idx_tasks_done (is_done, deleted_at)`, `idx_tasks_due (due_date)`.

## Битовая маска дней недели

```
bit 0 = Понедельник
bit 1 = Вторник
...
bit 6 = Воскресенье
```

| Значение | Смысл |
|---|---|
| 0b1111111 = 127 | Каждый день |
| 0b0010101 = 21 | Пн, Ср, Пт |
| 0b0111110 = 62 | Будни |

Хелперы: `WeekdayMask.includes(DateTime)`, `WeekdayMask.everyDay`, `WeekdayMask.weekdaysOnly`.

## Стрики

Стрик **не хранится в БД** — вычисляется из `habit_logs` при чтении. Это исключает рассинхрон при правке истории и упрощает модель.

```
streak(habit, today):
  if habit.type == binary: цель = 1
  else: цель = habit.target

  выполнено(дата) = log(habit, дата).value >= цель

  курсор = today
  # если сегодня ещё не выполнено — начинаем со вчера,
  # чтобы текущий стрик не обнулялся до конца дня
  if not выполнено(курсор): курсор = курсор - 1 день

  count = 0
  while курсор >= habit.created_date:
      if not habit.weekdays.includes(курсор):
          курсор -= 1 день; continue      # пропуск неломающих дней
      if выполнено(курсор):
          count += 1; курсор -= 1 день
      else:
          break
  return count
```

Следствия:

- Незапланированные дни не разрывают серию (привычка «пн/ср/пт» не обнуляется в воскресенье).
- Текущий день не обнуляет стрик до наступления полуночи.
- Стрик считается по последним `N` дням; для главного экрана достаточно запроса логов за 90 дней.

## Прогресс дня

```
запланировано = привычки(сегодня).count + задачи(на сегодня или просроченные).count
выполнено     = отмеченные привычки + выполненные из этого набора
```

Показывается в шапке как `выполнено/запланировано`.

## Инварианты

1. У привычки всегда ≥ 1 установленный бит в `weekdays`.
2. `target = 1` для binary; `value ≤ target` для counter (зажать на цели).
3. Задача без `title` не существует (валидация до записи).
4. `completed_at` заполнен тогда и только тогда, когда `is_done = 1`.
5. Удалённые сущности (`archived_at`/`deleted_at`) не попадают в выборки главного экрана.

## Миграции

Drift `schemaVersion` начинается с 1. Каждое изменение схемы — новая версия + `MigrationStrategy` с явным тестом `drift_dev schema`. Понижение версии не поддерживается.
