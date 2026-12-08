import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tasktracker/core/errors.dart';
import 'package:tasktracker/core/utils/date_key.dart';
import 'package:tasktracker/data/database/app_database.dart';
import 'package:tasktracker/data/repositories/tasks_repository.dart';

void main() {
  late AppDatabase db;
  late TasksRepository repo;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repo = TasksRepository(db.tasksDao);
  });

  tearDown(() => db.close());

  group('TasksRepository', () {
    test('создаёт задачу и отдаёт в активные', () async {
      await repo.create(title: '  Позвонить маме  ');
      final tasks = await repo.watchActive().first;
      expect(tasks, hasLength(1));
      expect(tasks.single.title, 'Позвонить маме');
      expect(tasks.single.isDone, isFalse);
      expect(tasks.single.deletedAt, isNull);
    });

    test('отклоняет пустое название', () async {
      expect(() => repo.create(title: '   '), throwsA(isA<AppFailure>()));
    });

    test('сортирует: с датой выше, затем без даты', () async {
      final today = DateKey.today();
      await repo.create(title: 'Без даты');
      await repo.create(title: 'Позже', dueDate: today.addDays(2));
      await repo.create(title: 'Сегодня', dueDate: today);

      final titles = (await repo.watchActive().first).map((t) => t.title);
      expect(titles, ['Сегодня', 'Позже', 'Без даты']);
    });

    test('выполнение переносит в завершённые', () async {
      await repo.create(title: 'Задача');
      final task = (await repo.watchActive().first).single;

      await repo.setDone(task.id, done: true);

      expect(await repo.watchActive().first, isEmpty);
      final completed = await repo.watchCompleted().first;
      expect(completed.single.isDone, isTrue);
      expect(completed.single.completedAt, isNotNull);

      await repo.setDone(task.id, done: false);
      expect(await repo.watchCompleted().first, isEmpty);
      expect(await repo.watchActive().first, hasLength(1));
    });

    test('удаление и восстановление', () async {
      await repo.create(title: 'Задача');
      final task = (await repo.watchActive().first).single;

      await repo.softDelete(task.id);
      expect(await repo.watchActive().first, isEmpty);

      await repo.restore(task.id);
      expect(await repo.watchActive().first, hasLength(1));
    });

    test('обновление меняет поля и очищает пустую заметку', () async {
      await repo.create(title: 'Старое', notes: 'заметка');
      final task = (await repo.watchActive().first).single;

      await repo.update(task, title: 'Новое', notes: '   ', dueDate: null);

      final updated = (await repo.watchActive().first).single;
      expect(updated.title, 'Новое');
      expect(updated.notes, isNull);
      expect(updated.dueDate, isNull);
    });
  });
}
