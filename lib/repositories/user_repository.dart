import '../database/database_helper.dart';
import '../models/user.dart';

class UserProfileData {
  const UserProfileData({
    required this.user,
    required this.activeHabits,
    required this.completedHabits,
  });

  final User user;
  final int activeHabits;
  final int completedHabits;
}

class UserRepository {
  UserRepository({DatabaseHelper? databaseHelper})
    : _databaseHelper = databaseHelper ?? DatabaseHelper.instance;

  final DatabaseHelper _databaseHelper;

  Future<UserProfileData> getProfile(int userId) async {
    final db = await _databaseHelper.database;
    final users = await db.query(
      'users',
      columns: ['id', 'full_name', 'email', 'created_at'],
      where: 'id = ?',
      whereArgs: [userId],
      limit: 1,
    );
    if (users.isEmpty) {
      throw StateError('The signed-in user no longer exists.');
    }

    final activeHabitResult = await db.rawQuery(
      'SELECT COUNT(*) AS count FROM habits WHERE user_id = ? AND is_archived = 0',
      [userId],
    );
    final completedHabitResult = await db.rawQuery(
      '''
      SELECT COUNT(DISTINCT c.habit_id) AS count
      FROM habit_completions c
      INNER JOIN habits h ON h.id = c.habit_id
      WHERE h.user_id = ?
    ''',
      [userId],
    );

    return UserProfileData(
      user: User.fromMap(users.single),
      activeHabits: _count(activeHabitResult),
      completedHabits: _count(completedHabitResult),
    );
  }

  int _count(List<Map<String, Object?>> rows) =>
      (rows.single['count'] as int?) ?? 0;
}
