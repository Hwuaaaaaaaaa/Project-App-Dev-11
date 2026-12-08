import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

class DatabaseHelper {
  DatabaseHelper._();

  static final DatabaseHelper instance = DatabaseHelper._();

  Database? _database;
  Future<Database>? _databaseFuture;
  Future<void> _writeQueue = Future<void>.value();

  Future<Database> get database async {
    final openDatabase = _database;
    if (openDatabase != null) return openDatabase;

    final pendingOpen = _databaseFuture;
    if (pendingOpen != null) return pendingOpen;

    final opening = _openDatabase();
    _databaseFuture = opening;
    try {
      final database = await opening;
      _database = database;
      return database;
    } catch (_) {
      if (identical(_databaseFuture, opening)) {
        _databaseFuture = null;
      }
      rethrow;
    }
  }

  Future<T> runWrite<T>(Future<T> Function(Database database) operation) {
    final pending = _writeQueue.then((_) async => operation(await database));
    _writeQueue = pending.then<void>(
      (_) {},
      onError: (Object error, StackTrace stackTrace) {},
    );
    return pending;
  }

  Future<Database> _openDatabase() async {
    final databasesPath = await getDatabasesPath();
    final path = join(databasesPath, 'habitflow.db');

    return openDatabase(
      path,
      version: 2,
      onConfigure: (database) async {
        await database.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: (database, version) async {
        await _createUserTables(database);
        await database.execute('''
          CREATE TABLE habits (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL,
            description TEXT,
            category TEXT,
            color TEXT,
            created_at TEXT NOT NULL,
            is_archived INTEGER NOT NULL DEFAULT 0,
            user_id INTEGER REFERENCES users(id) ON DELETE CASCADE
          )
        ''');
        await _createCompletionTable(database);
      },
      onUpgrade: (database, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await _createUserTables(database);
          await database.execute('''
            ALTER TABLE habits
            ADD COLUMN user_id INTEGER REFERENCES users(id) ON DELETE CASCADE
          ''');
          await database.execute(
            'CREATE INDEX idx_habits_user_id ON habits (user_id)',
          );
        }
      },
    );
  }

  Future<void> _createUserTables(DatabaseExecutor database) async {
    await database.execute('''
      CREATE TABLE users (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        full_name TEXT NOT NULL,
        email TEXT NOT NULL UNIQUE,
        password_hash TEXT NOT NULL,
        password_salt TEXT NOT NULL,
        created_at TEXT NOT NULL
      )
    ''');
    await database.execute('''
      CREATE TABLE user_sessions (
        id INTEGER PRIMARY KEY,
        user_id INTEGER NOT NULL,
        created_at TEXT NOT NULL,
        FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
      )
    ''');
  }

  Future<void> _createCompletionTable(DatabaseExecutor database) async {
    await database.execute('''
      CREATE TABLE habit_completions (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        habit_id INTEGER NOT NULL,
        completion_date TEXT NOT NULL,
        created_at TEXT NOT NULL,
        FOREIGN KEY (habit_id) REFERENCES habits(id) ON DELETE CASCADE,
        UNIQUE (habit_id, completion_date)
      )
    ''');
    await database.execute('''
      CREATE INDEX idx_habit_completions_date
      ON habit_completions (completion_date)
    ''');
    await database.execute(
      'CREATE INDEX idx_habits_user_id ON habits (user_id)',
    );
  }
}
