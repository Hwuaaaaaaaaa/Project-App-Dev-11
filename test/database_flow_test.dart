import 'package:flutter_test/flutter_test.dart';
import 'package:habitflow/database/database_helper.dart';
import 'package:habitflow/models/habit.dart';
import 'package:habitflow/repositories/completion_repository.dart';
import 'package:habitflow/repositories/habit_repository.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  test(
    'shared database supports habit CRUD, completion, undo, and cascade',
    () async {
      final helper = DatabaseHelper.instance;
      final databases = await Future.wait([
        helper.database,
        helper.database,
        helper.database,
      ]);
      expect(identical(databases[0], databases[1]), isTrue);
      expect(identical(databases[1], databases[2]), isTrue);

      final suffix = DateTime.now().microsecondsSinceEpoch;
      final userIds = await helper.runWrite((db) async {
        final first = await db.insert('users', {
          'full_name': 'Test User',
          'email': 'test-$suffix@example.com',
          'password_hash': 'test-hash',
          'password_salt': 'test-salt',
          'created_at': DateTime.now().toIso8601String(),
        });
        final second = await db.insert('users', {
          'full_name': 'Other User',
          'email': 'other-$suffix@example.com',
          'password_hash': 'test-hash',
          'password_salt': 'test-salt',
          'created_at': DateTime.now().toIso8601String(),
        });
        return [first, second];
      });
      final userId = userIds.first;
      final otherUserId = userIds.last;
      try {
        final habits = HabitRepository(userId: userId);
        final otherHabits = HabitRepository(userId: otherUserId);
        final completions = CompletionRepository(userId: userId);
        final otherCompletions = CompletionRepository(userId: otherUserId);

        final id = await habits.insert(
          Habit(
            id: null,
            name: 'Test habit $suffix',
            description: '',
            category: 'Health',
            color: 0xFF2A9D8F,
            createdAt: DateTime.now().toIso8601String(),
            isArchived: false,
            userId: userId,
          ),
        );
        expect(await otherHabits.getActiveHabits(), isEmpty);
        await expectLater(
          otherCompletions.markComplete(id, DateTime.now()),
          throwsStateError,
        );

        final created = (await habits.getActiveHabits()).singleWhere(
          (habit) => habit.id == id,
        );
        await habits.update(
          Habit(
            id: id,
            name: 'Updated test habit $suffix',
            description: 'Updated description',
            category: 'Fitness',
            color: 0xFF4F8DCB,
            createdAt: created.createdAt,
            isArchived: false,
          ),
        );
        expect(
          (await habits.getActiveHabits())
              .singleWhere((habit) => habit.id == id)
              .name,
          'Updated test habit $suffix',
        );

        final today = DateTime.now();
        await completions.markComplete(id, today);
        expect(await completions.isCompleted(id, today), isTrue);
        await completions.undoCompletion(id, today);
        expect(await completions.isCompleted(id, today), isFalse);

        await completions.markComplete(id, today);
        await habits.delete(id);
        expect(
          (await habits.getActiveHabits()).any((habit) => habit.id == id),
          isFalse,
        );
        expect(
          (await completions.getAll()).any((entry) => entry.habitId == id),
          isFalse,
        );
      } finally {
        await helper.runWrite(
          (db) => db.delete(
            'users',
            where: 'id IN (?, ?)',
            whereArgs: [userId, otherUserId],
          ),
        );
      }
    },
  );
}
