// Local SQLite database — upgraded with new columns for sync, notes, and categories

import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart' as path_helper;
import '../models/session.dart';

class SessionDatabase {
  static final SessionDatabase instance = SessionDatabase._init();
  static Database? _database;

  SessionDatabase._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('sessions.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = path_helper.join(dbPath, filePath);

    return await openDatabase(
      path,
      version: 4,
      onCreate: _createDB,
      onUpgrade: _upgradeDB,
    );
  }

  Future _createDB(Database db, int version) async {
    await db.execute('''
    CREATE TABLE sessions (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      supabase_id TEXT,
      start_time TEXT NOT NULL,
      total_seconds INTEGER NOT NULL,
      interval_seconds INTEGER NOT NULL,
      note TEXT,
      category TEXT,
      synced INTEGER DEFAULT 0
    )
    ''');
  }

  Future _upgradeDB(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      try {
        final result = await db.rawQuery('PRAGMA table_info(sessions)');
        final columns = result.map((col) => col['name'] as String).toList();

        if (columns.contains('timestamp') && !columns.contains('start_time')) {
          await db.execute('''
          CREATE TABLE sessions_new (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            start_time TEXT NOT NULL,
            total_seconds INTEGER NOT NULL,
            interval_seconds INTEGER NOT NULL
          )
          ''');

          final oldData = await db.query('sessions');
          for (final row in oldData) {
            await db.insert('sessions_new', {
              'id': row['id'],
              'start_time': row['timestamp'],
              'total_seconds': 3600,
              'interval_seconds': 180,
            });
          }

          await db.execute('DROP TABLE sessions');
          await db.execute('ALTER TABLE sessions_new RENAME TO sessions');
        }
      } catch (e) {
        await db.execute('DROP TABLE IF EXISTS sessions');
        await _createDB(db, newVersion);
      }
    }

    if (oldVersion < 3) {
      try {
        await db.execute('''
        CREATE TABLE IF NOT EXISTS sessions (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          start_time TEXT NOT NULL,
          total_seconds INTEGER NOT NULL,
          interval_seconds INTEGER NOT NULL
        )
        ''');
      } catch (e) {
        // Table already exists
      }
    }

    if (oldVersion < 4) {
      // Add new columns to sessions table
      try {
        final result = await db.rawQuery('PRAGMA table_info(sessions)');
        final columns = result.map((col) => col['name'] as String).toList();

        if (!columns.contains('supabase_id')) {
          await db.execute('ALTER TABLE sessions ADD COLUMN supabase_id TEXT');
        }
        if (!columns.contains('note')) {
          await db.execute('ALTER TABLE sessions ADD COLUMN note TEXT');
        }
        if (!columns.contains('category')) {
          await db.execute('ALTER TABLE sessions ADD COLUMN category TEXT');
        }
        if (!columns.contains('synced')) {
          await db.execute(
              'ALTER TABLE sessions ADD COLUMN synced INTEGER DEFAULT 0');
        }
      } catch (e) {
        // Columns may already exist
      }
    }
  }

  // ---- Sessions CRUD ----

  Future<int> create(Session session) async {
    final db = await instance.database;
    return await db.insert('sessions', session.toMap()..remove('id'));
  }

  Future<List<Session>> readAllSessions() async {
    final db = await instance.database;
    try {
      final result = await db.query('sessions', orderBy: 'start_time DESC');
      return result.map((json) => Session.fromMap(json)).toList();
    } catch (e) {
      return [];
    }
  }

  Future<List<Session>> readUnsyncedSessions() async {
    final db = await instance.database;
    try {
      final result = await db.query(
        'sessions',
        where: 'synced = ?',
        whereArgs: [0],
      );
      return result.map((json) => Session.fromMap(json)).toList();
    } catch (e) {
      return [];
    }
  }

  Future<void> markSynced(int localId, String supabaseId) async {
    final db = await instance.database;
    await db.update(
      'sessions',
      {'synced': 1, 'supabase_id': supabaseId},
      where: 'id = ?',
      whereArgs: [localId],
    );
  }

  Future<void> updateSession(Session session) async {
    final db = await instance.database;
    await db.update(
      'sessions',
      session.toMap(),
      where: 'id = ?',
      whereArgs: [session.id],
    );
  }

  Future<void> deleteSession(int id) async {
    final db = await instance.database;
    await db.delete('sessions', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> deleteAll() async {
    final db = await instance.database;
    await db.delete('sessions');
  }

  Future<void> resetDatabase() async {
    final db = await instance.database;
    await db.execute('DROP TABLE IF EXISTS sessions');
    await db.execute('DROP TABLE IF EXISTS timer_presets');
    await _createDB(db, 4);
  }
}
