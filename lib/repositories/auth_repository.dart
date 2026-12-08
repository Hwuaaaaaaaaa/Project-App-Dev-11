import 'package:sqflite/sqflite.dart';

import '../database/database_helper.dart';
import '../models/user.dart';

class EmailAlreadyRegisteredException implements Exception {
  const EmailAlreadyRegisteredException();

  @override
  String toString() => 'An account with this email already exists.';
}

class AuthRepository {
  AuthRepository({DatabaseHelper? databaseHelper})
    : _databaseHelper = databaseHelper ?? DatabaseHelper.instance;

  final DatabaseHelper _databaseHelper;

  Future<Map<String, Object?>?> credentialsForEmail(String email) async {
    final db = await _databaseHelper.database;
    final rows = await db.query(
      'users',
      columns: [
        'id',
        'full_name',
        'email',
        'created_at',
        'password_hash',
        'password_salt',
      ],
      where: 'email = ?',
      whereArgs: [email.trim().toLowerCase()],
      limit: 1,
    );
    return rows.isEmpty ? null : rows.first;
  }

  Future<User> register({
    required String fullName,
    required String email,
    required String passwordHash,
    required String passwordSalt,
  }) => _databaseHelper.runWrite((db) async {
    final normalizedEmail = email.trim().toLowerCase();
    return db.transaction((txn) async {
      final existing = await txn.query(
        'users',
        columns: ['id'],
        where: 'email = ?',
        whereArgs: [normalizedEmail],
        limit: 1,
      );
      if (existing.isNotEmpty) {
        throw const EmailAlreadyRegisteredException();
      }

      final priorUsers = await txn.query('users', columns: ['id'], limit: 1);
      final userId = await txn.insert('users', {
        'full_name': fullName.trim(),
        'email': normalizedEmail,
        'password_hash': passwordHash,
        'password_salt': passwordSalt,
        'created_at': DateTime.now().toIso8601String(),
      });

      if (priorUsers.isEmpty) {
        await txn.update('habits', {
          'user_id': userId,
        }, where: 'user_id IS NULL');
      }

      await _replaceSession(txn, userId);
      final rows = await txn.query(
        'users',
        where: 'id = ?',
        whereArgs: [userId],
        limit: 1,
      );
      return User.fromMap(rows.single);
    });
  });

  Future<User?> currentSession() async {
    final db = await _databaseHelper.database;
    final rows = await db.rawQuery('''
      SELECT u.id, u.full_name, u.email, u.created_at
      FROM user_sessions s
      INNER JOIN users u ON u.id = s.user_id
      WHERE s.id = 1
      LIMIT 1
    ''');
    return rows.isEmpty ? null : User.fromMap(rows.first);
  }

  Future<void> startSession(int userId) => _databaseHelper.runWrite(
    (db) => db.transaction((txn) => _replaceSession(txn, userId)),
  );

  Future<void> clearSession() => _databaseHelper.runWrite(
    (db) => db.transaction((txn) async {
      await txn.delete('user_sessions', where: 'id = ?', whereArgs: [1]);
    }),
  );

  Future<void> _replaceSession(Transaction txn, int userId) async {
    await txn.delete('user_sessions');
    await txn.insert('user_sessions', {
      'id': 1,
      'user_id': userId,
      'created_at': DateTime.now().toIso8601String(),
    });
  }
}
