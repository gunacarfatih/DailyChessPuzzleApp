import 'package:sqflite/sqflite.dart';

import 'local_database_platform_stub.dart'
    if (dart.library.io) 'local_database_platform_io.dart'
    as platform;

class LocalDatabase {
  LocalDatabase({this._factory, this._path});
  final DatabaseFactory? _factory;
  final String? _path;
  Future<Database>? _opening;
  Future<Database> get database => _opening ??= _open();

  static Future<void> _attempts(DatabaseExecutor db, String table) =>
      db.execute('''CREATE TABLE $table (
        attempt_id TEXT PRIMARY KEY, owner_key TEXT NOT NULL,
        session_id TEXT NOT NULL, puzzle_id INTEGER NOT NULL,
        rating INTEGER NOT NULL, themes TEXT NOT NULL,
        outcome INTEGER NOT NULL CHECK(outcome BETWEEN 1 AND 3),
        wrong_moves INTEGER NOT NULL CHECK(wrong_moves >= 0),
        correct_moves INTEGER NOT NULL CHECK(correct_moves >= 0),
        hint_count INTEGER NOT NULL CHECK(hint_count >= 0),
        duration_ms INTEGER NOT NULL CHECK(duration_ms >= 0),
        started_at INTEGER NOT NULL, completed_at INTEGER NOT NULL)''');

  static Future<void> _packs(DatabaseExecutor db) async {
    await db.execute('''CREATE TABLE offline_packs (
      pack_id TEXT PRIMARY KEY, version INTEGER NOT NULL CHECK(version > 0),
      names TEXT NOT NULL, installed_at INTEGER NOT NULL)''');
    await db.execute('''CREATE TABLE offline_pack_puzzles (
      pack_id TEXT NOT NULL REFERENCES offline_packs(pack_id) ON DELETE CASCADE,
      puzzle_id INTEGER NOT NULL REFERENCES offline_puzzles(puzzle_id) ON DELETE CASCADE,
      PRIMARY KEY(pack_id, puzzle_id))''');
    await db.execute(
      'CREATE INDEX offline_pack_puzzle_lookup ON offline_pack_puzzles(puzzle_id)',
    );
  }

  Future<Database> _open() async {
    try {
      final factory = _factory ?? platform.localFactory();
      final path = _path ?? await platform.localPath(factory);
      return await factory.openDatabase(
        path,
        options: OpenDatabaseOptions(
          version: 2,
          onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
          onCreate: (db, version) async {
            await db.execute('''CREATE TABLE offline_puzzles (
              puzzle_id INTEGER PRIMARY KEY, fen TEXT NOT NULL,
              moves TEXT NOT NULL, rating INTEGER NOT NULL CHECK(rating BETWEEN 800 AND 3200),
              themes TEXT NOT NULL, downloaded_at INTEGER NOT NULL)''');
            await db.execute(
              'CREATE INDEX offline_rating ON offline_puzzles(rating)',
            );
            await _attempts(db, 'offline_attempts');
            await db.execute(
              'CREATE INDEX offline_history ON offline_attempts(owner_key, completed_at DESC)',
            );
            await _packs(db);
          },
          onUpgrade: (db, oldVersion, newVersion) async {
            if (oldVersion != 1 || newVersion != 2) {
              throw StateError('Unsupported offline database upgrade');
            }
            // sqflite wraps onUpgrade in a transaction. Historical attempts
            // are snapshots, independent of the lifetime of downloaded puzzles.
            await _attempts(db, 'offline_attempts_v2');
            const columns =
                'attempt_id, owner_key, session_id, puzzle_id, rating, themes, outcome, wrong_moves, correct_moves, hint_count, duration_ms, started_at, completed_at';
            await db.execute(
              'INSERT INTO offline_attempts_v2 ($columns) SELECT $columns FROM offline_attempts',
            );
            await db.execute('DROP TABLE offline_attempts');
            await db.execute(
              'ALTER TABLE offline_attempts_v2 RENAME TO offline_attempts',
            );
            await db.execute(
              'CREATE INDEX offline_history ON offline_attempts(owner_key, completed_at DESC)',
            );
            await _packs(db);
            await db.execute('''INSERT INTO offline_packs(pack_id, version, names, installed_at)
              SELECT 'legacy-starter', 1, '{"en":"Existing puzzles","tr":"Mevcut bulmacalar","de":"Vorhandene Aufgaben","fr":"Exercices existants","es":"Ejercicios existentes"}', MAX(downloaded_at)
              FROM offline_puzzles HAVING COUNT(*) > 0''');
            await db.execute(
              "INSERT INTO offline_pack_puzzles(pack_id, puzzle_id) SELECT 'legacy-starter', puzzle_id FROM offline_puzzles",
            );
            if ((await db.rawQuery('PRAGMA foreign_key_check')).isNotEmpty) {
              throw StateError('Offline database integrity check failed');
            }
          },
        ),
      );
    } catch (_) {
      _opening = null;
      rethrow;
    }
  }
}
