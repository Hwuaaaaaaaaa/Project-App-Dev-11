import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:habitflow/database/database_helper.dart';
import 'package:habitflow/repositories/auth_repository.dart';
import 'package:habitflow/repositories/completion_repository.dart';
import 'package:habitflow/repositories/habit_repository.dart';
import 'package:habitflow/services/auth_service.dart';
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';

void main() {
  setUpAll(() {
    if (kIsWeb) {
      databaseFactory = databaseFactoryFfiWebNoWebWorker;
    }
  });

  test('web auth sessions and habit data are isolated by user', () async {
    final helper = DatabaseHelper.instance;
    final db = await helper.database;
    final suffix = DateTime.now().microsecondsSinceEpoch;
    final email1 = 'web-test-$suffix@example.test';
    final email2 = 'web-other-$suffix@example.test';
    int? firstUserId;
    int? secondUserId;
    int? legacyHabitId;

    try {
      final legacyId = await helper.runWrite(
        (database) => database.insert('habits', {
          'name': 'Legacy habit $suffix',
          'description': '',
          'category': 'Health',
          'color': '4289363343',
          'created_at': DateTime.now().toIso8601String(),
          'is_archived': 0,
          'user_id': null,
        }),
      );
      legacyHabitId = legacyId;

      final auth = AuthService();
      final firstUser = await auth.register(
        fullName: 'First Web User',
        email: email1,
        password: 'TestPassphrase#1',
      );
      firstUserId = firstUser.id;
      expect((await auth.currentSession())?.id, firstUser.id);

      final stored = await db.query(
        'users',
        columns: ['password_hash', 'password_salt'],
        where: 'id = ?',
        whereArgs: [firstUser.id],
        limit: 1,
      );
      expect(stored.single['password_hash'], isNot('TestPassphrase#1'));
      expect(stored.single['password_salt'], isNotEmpty);

      final firstHabits = HabitRepository(userId: firstUser.id);
      final firstCompletions = CompletionRepository(userId: firstUser.id);
      final legacyHabits = await firstHabits.getActiveHabits();
      expect(legacyHabits.map((habit) => habit.id), contains(legacyHabitId));

      await expectLater(
        auth.register(
          fullName: 'Duplicate User',
          email: email1.toUpperCase(),
          password: 'AnotherPassphrase#2',
        ),
        throwsA(isA<EmailAlreadyRegisteredException>()),
      );

      final secondUser = await auth.register(
        fullName: 'Second Web User',
        email: email2,
        password: 'TestPassphrase#2',
      );
      secondUserId = secondUser.id;
      expect((await auth.currentSession())?.id, secondUser.id);

      final secondHabits = HabitRepository(userId: secondUser.id);
      final secondCompletions = CompletionRepository(userId: secondUser.id);
      expect(await secondHabits.getActiveHabits(), isEmpty);

      await expectLater(
        secondCompletions.markComplete(legacyId, DateTime.now()),
        throwsStateError,
      );

      final date = DateTime.now();
      await firstCompletions.markComplete(legacyId, date);
      expect(await firstCompletions.isCompleted(legacyId, date), isTrue);
      expect(await secondCompletions.getAll(), isEmpty);

      expect(
        await auth.login(email: email1, password: 'incorrect password'),
        isNull,
      );
      final loggedIn = await auth.login(
        email: email1,
        password: 'TestPassphrase#1',
      );
      expect(loggedIn?.id, firstUser.id);
      expect((await auth.currentSession())?.id, firstUser.id);
      await auth.logout();
      expect(await auth.currentSession(), isNull);
    } finally {
      final ids = [firstUserId, secondUserId].whereType<int>().toList();
      if (ids.isNotEmpty) {
        await helper.runWrite(
          (database) => database.delete(
            'users',
            where: 'id IN (${List.filled(ids.length, '?').join(', ')})',
            whereArgs: ids,
          ),
        );
      }
      if (legacyHabitId != null) {
        await helper.runWrite(
          (database) => database.delete(
            'habits',
            where: 'id = ? AND user_id IS NULL',
            whereArgs: [legacyHabitId],
          ),
        );
      }
    }
  }, skip: !kIsWeb);
}
