import 'package:sqflite/sqflite.dart';

import '../database/database_helper.dart';
import '../models/habit_completion.dart';
import '../utils/date_utils.dart';

class CompletionRepository {
  CompletionRepository({required this.userId, DatabaseHelper? databaseHelper})
    : _databaseHelper = databaseHelper ?? DatabaseHelper.instance;

  final int userId;
  final DatabaseHelper _databaseHelper;

  Future<Set<String>> datesForHabit(int habitId) async {
    final db = await _databaseHelper.database;
    final rows = await db.rawQuery(
      '''
      SELECT c.completion_date
      FROM habit_completions c
      INNER JOIN habits h ON h.id = c.habit_id
      WHERE c.habit_id = ? AND h.user_id = ?
      ORDER BY c.completion_date
      ''',
      [habitId, userId],
    );
    return rows.map((row) => row['completion_date'] as String).toSet();
  }

  Future<bool> isCompleted(int habitId, DateTime date) async {
    final db = await _databaseHelper.database;
    final rows = await db.rawQuery(
      '''
      SELECT c.id
      FROM habit_completions c
      INNER JOIN habits h ON h.id = c.habit_id
      WHERE c.habit_id = ? AND c.completion_date = ? AND h.user_id = ?
      LIMIT 1
      ''',
      [habitId, HabitDateUtils.dateKey(date), userId],
    );
    return rows.isNotEmpty;
  }

  Future<void> markComplete(int habitId, DateTime date) =>
      _databaseHelper.runWrite((db) async {
        await db.transaction((txn) async {
          final habit = await txn.query(
            'habits',
            columns: ['id'],
            where: 'id = ? AND user_id = ?',
            whereArgs: [habitId, userId],
            limit: 1,
          );
          if (habit.isEmpty) {
            throw StateError('Cannot complete a habit owned by another user.');
          }
          await txn.insert('habit_completions', {
            'habit_id': habitId,
            'completion_date': HabitDateUtils.dateKey(date),
            'created_at': DateTime.now().toIso8601String(),
          }, conflictAlgorithm: ConflictAlgorithm.ignore);
        });
      });

  Future<void> undoCompletion(int habitId, DateTime date) =>
      _databaseHelper.runWrite((db) async {
        await db.transaction((txn) async {
          await txn.delete(
            'habit_completions',
            where: '''
              habit_id = ? AND completion_date = ?
              AND habit_id IN (
                SELECT id FROM habits WHERE user_id = ?
              )
            ''',
            whereArgs: [habitId, HabitDateUtils.dateKey(date), userId],
          );
        });
      });

  Future<List<HabitCompletion>> getAll() async {
    final db = await _databaseHelper.database;
    final rows = await db.rawQuery(
      '''
      SELECT c.id, c.habit_id, c.completion_date, c.created_at, h.name AS habit_name
      FROM habit_completions c
      INNER JOIN habits h ON h.id = c.habit_id
      WHERE h.user_id = ?
      ORDER BY c.completion_date DESC, c.id DESC
    ''',
      [userId],
    );
    return rows.map(HabitCompletion.fromMap).toList();
  }

  Future<List<HabitCompletion>> between(DateTime start, DateTime end) async {
    final db = await _databaseHelper.database;
    final rows = await db.rawQuery(
      '''
      SELECT c.habit_id, c.completion_date
      FROM habit_completions c
      INNER JOIN habits h ON h.id = c.habit_id
      WHERE h.user_id = ? AND c.completion_date >= ? AND c.completion_date <= ?
    ''',
      [userId, HabitDateUtils.dateKey(start), HabitDateUtils.dateKey(end)],
    );
    return rows
        .map(
          (row) => HabitCompletion(
            id: null,
            habitId: row['habit_id'] as int,
            completionDate: row['completion_date'] as String,
            createdAt: '',
          ),
        )
        .toList();
  }

  Future<int> countAll() async {
    final db = await _databaseHelper.database;
    final result = await db.rawQuery(
      '''
      SELECT COUNT(*) AS count
      FROM habit_completions c
      INNER JOIN habits h ON h.id = c.habit_id
      WHERE h.user_id = ?
      ''',
      [userId],
    );
    return Sqflite.firstIntValue(result) ?? 0;
  }

  Future<int> countCompletedOn(DateTime date) async {
    final db = await _databaseHelper.database;
    final result = await db.rawQuery(
      '''
      SELECT COUNT(*) AS count
      FROM habit_completions c
      INNER JOIN habits h ON h.id = c.habit_id
      WHERE h.user_id = ? AND c.completion_date = ?
      ''',
      [userId, HabitDateUtils.dateKey(date)],
    );
    return Sqflite.firstIntValue(result) ?? 0;
  }
}
