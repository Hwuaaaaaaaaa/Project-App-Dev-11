import 'package:sqflite/sqflite.dart';

import '../database/database_helper.dart';
import '../models/habit.dart';

class HabitRepository {
  HabitRepository({required this.userId, DatabaseHelper? databaseHelper})
    : _databaseHelper = databaseHelper ?? DatabaseHelper.instance;

  final int userId;
  final DatabaseHelper _databaseHelper;

  Future<List<Habit>> getActiveHabits() async {
    final db = await _databaseHelper.database;
    final rows = await db.query(
      'habits',
      where: 'is_archived = ? AND user_id = ?',
      whereArgs: [0, userId],
      orderBy: 'created_at DESC, id DESC',
    );
    return rows.map(Habit.fromMap).toList();
  }

  Future<int> insert(Habit habit) => _databaseHelper.runWrite(
    (db) => db.insert(
      'habits',
      habit.toMap()..['user_id'] = userId,
      conflictAlgorithm: ConflictAlgorithm.abort,
    ),
  );

  Future<int> update(Habit habit) {
    final id = habit.id;
    if (id == null) throw ArgumentError('Cannot update a habit without an id.');
    return _databaseHelper.runWrite(
      (db) => db.update(
        'habits',
        habit.toMap()
          ..remove('id')
          ..['user_id'] = userId,
        where: 'id = ? AND user_id = ?',
        whereArgs: [id, userId],
      ),
    );
  }

  Future<int> delete(int id) => _databaseHelper.runWrite(
    (db) => db.delete(
      'habits',
      where: 'id = ? AND user_id = ?',
      whereArgs: [id, userId],
    ),
  );
}
