import 'dart:io';

import 'package:daily_chess_puzzle/core/database/local_database.dart';
import 'package:daily_chess_puzzle/features/practice/models/offline_practice_pack.dart';
import 'package:daily_chess_puzzle/features/practice/models/offline_practice_puzzle.dart';
import 'package:daily_chess_puzzle/features/practice/repositories/offline_practice_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();
  final factory = databaseFactoryFfi;
  final names = {
    for (final lang in OfflinePracticePack.languages) lang: 'Test',
  };
  OfflinePracticePack pack(String id, int version, int count) =>
      OfflinePracticePack(id: id, version: version, names: names, count: count);
  OfflinePracticePuzzle puzzle(int id) => OfflinePracticePuzzle(
    puzzleId: id,
    fen: '7k/p4Q2/5K2/8/8/8/8/8 b - - 0 1',
    rating: 800,
    moves: ['a7a6', 'f7g7'],
    themes: ['mate', 'mateIn1'],
    downloadedAtUtc: DateTime.utc(2026),
  );

  test('fresh database contains zero packs and puzzles', () async {
    final local = LocalDatabase(factory: factory, path: inMemoryDatabasePath);
    final repo = OfflinePracticeRepository(local);
    final db = await local.database;
    try {
      expect(await repo.installedPacks(), isEmpty);
      expect(await repo.selectPuzzle(), isNull);
    } finally {
      await db.close();
    }
  });

  test('shared puzzle, update rollback and package removal', () async {
    final local = LocalDatabase(factory: factory, path: inMemoryDatabasePath);
    final repo = OfflinePracticeRepository(local);
    final db = await local.database;
    const a = 1000001001, b = 1000001002, c = 1000001003;
    try {
      await repo.installPack(pack('alpha', 1, 2), [puzzle(a), puzzle(b)]);
      await repo.installPack(pack('beta', 1, 1), [puzzle(b)]);
      expect((await repo.selectPuzzle(packId: 'beta'))?.puzzleId, b);
      await repo.installPack(pack('alpha', 2, 1), [puzzle(c)]);
      expect((await repo.selectPuzzle(packId: 'alpha'))?.puzzleId, c);
      expect((await repo.selectPuzzle(packId: 'beta'))?.puzzleId, b);
      expect(
        await db.query(
          'offline_puzzles',
          where: 'puzzle_id = ?',
          whereArgs: [a],
        ),
        isEmpty,
      );
      final conflicting = OfflinePracticePuzzle(
        puzzleId: b,
        fen: puzzle(b).fen,
        rating: 900,
        moves: puzzle(b).moves,
        themes: puzzle(b).themes,
        downloadedAtUtc: DateTime.utc(2026),
      );
      await expectLater(
        repo.installPack(pack('beta', 2, 1), [conflicting]),
        throwsFormatException,
      );
      expect(
        (await repo.installedPacks())
            .singleWhere((p) => p.id == 'beta')
            .version,
        1,
      );
      await repo.deletePack('alpha');
      expect((await repo.selectPuzzle())?.puzzleId, b);
      await repo.deletePack('beta');
      expect(await repo.selectPuzzle(), isNull);
      expect(await db.rawQuery('PRAGMA foreign_key_check'), isEmpty);
    } finally {
      await db.close();
    }
  });

  test('v1 attempts survive migration and deletion', () async {
    final temp = await Directory.systemTemp.createTemp(
      'checkrix-offline-migration-',
    );
    final path = '${temp.path}/migration.db';
    final old = await factory.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: 1,
        onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
        onCreate: (db, _) async {
          await db.execute('''CREATE TABLE offline_puzzles (
          puzzle_id INTEGER PRIMARY KEY, fen TEXT NOT NULL,
          moves TEXT NOT NULL, rating INTEGER NOT NULL,
          themes TEXT NOT NULL, downloaded_at INTEGER NOT NULL)''');
          await db.execute(
            'CREATE INDEX offline_rating ON offline_puzzles(rating)',
          );
          await db.execute('''CREATE TABLE offline_attempts (
          attempt_id TEXT PRIMARY KEY, owner_key TEXT NOT NULL, session_id TEXT NOT NULL,
          puzzle_id INTEGER NOT NULL REFERENCES offline_puzzles(puzzle_id),
          rating INTEGER NOT NULL, themes TEXT NOT NULL, outcome INTEGER NOT NULL,
          wrong_moves INTEGER NOT NULL, correct_moves INTEGER NOT NULL,
          hint_count INTEGER NOT NULL, duration_ms INTEGER NOT NULL,
          started_at INTEGER NOT NULL, completed_at INTEGER NOT NULL)''');
          await db.execute(
            'CREATE INDEX offline_history ON offline_attempts(owner_key, completed_at DESC)',
          );
        },
      ),
    );
    const id = 1000001001;
    final attempt = <String, Object?>{
      'attempt_id': 'attempt',
      'owner_key': 'offline_device',
      'session_id': 'session',
      'puzzle_id': id,
      'rating': 800,
      'themes': '["mate"]',
      'outcome': 1,
      'wrong_moves': 0,
      'correct_moves': 1,
      'hint_count': 0,
      'duration_ms': 10,
      'started_at': 1,
      'completed_at': 2,
    };
    await old.insert('offline_puzzles', puzzle(id).toRow());
    await old.insert('offline_attempts', attempt);
    await old.close();
    final local = LocalDatabase(factory: factory, path: path);
    final db = await local.database;
    final repo = OfflinePracticeRepository(local);
    try {
      expect((await repo.installedPacks()).single.id, 'legacy-starter');
      expect(await db.query('offline_attempts'), [attempt]);
      await repo.deletePack('legacy-starter');
      expect(await db.query('offline_puzzles'), isEmpty);
      expect(await db.query('offline_attempts'), [attempt]);
      expect(await db.rawQuery('PRAGMA foreign_key_check'), isEmpty);
    } finally {
      await db.close();
      await factory.deleteDatabase(path);
      await temp.delete(recursive: true);
    }
  });
}
