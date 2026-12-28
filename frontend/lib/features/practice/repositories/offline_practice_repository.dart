import 'dart:convert';

import 'package:sqflite/sqflite.dart';

import '../../../core/database/local_database.dart';
import '../models/offline_practice_puzzle.dart';
import '../models/offline_practice_attempt.dart';
import '../models/offline_practice_pack.dart';
import '../models/practice_enums.dart';

class OfflinePracticeRepository {
  OfflinePracticeRepository(this.local);
  final LocalDatabase local;

  Future<List<OfflinePracticePack>> installedPacks() async {
    final db = await local.database;
    final rows = await db.rawQuery(
      '''SELECT p.*, COUNT(m.puzzle_id) AS puzzle_count
      FROM offline_packs p JOIN offline_pack_puzzles m USING(pack_id)
      GROUP BY p.pack_id ORDER BY p.pack_id''',
    );
    return rows.map(OfflinePracticePack.installed).toList(growable: false);
  }

  Future<void> _prune(DatabaseExecutor db) => db.execute(
    'DELETE FROM offline_puzzles WHERE NOT EXISTS (SELECT 1 FROM offline_pack_puzzles m WHERE m.puzzle_id = offline_puzzles.puzzle_id)',
  );

  Future<void> _insertPuzzle(
    DatabaseExecutor txn,
    String id,
    OfflinePracticePuzzle puzzle,
  ) async {
    final old = await txn.query(
      'offline_puzzles',
      where: 'puzzle_id = ?',
      whereArgs: [puzzle.puzzleId],
    );
    if (old.isEmpty) {
      await txn.insert('offline_puzzles', puzzle.toRow());
    } else {
      final before = OfflinePracticePuzzle.fromRow(old.single);
      if (before.fen != puzzle.fen ||
          before.rating != puzzle.rating ||
          jsonEncode(before.moves) != jsonEncode(puzzle.moves) ||
          before.themes.toSet().length != puzzle.themes.toSet().length ||
          !before.themes.toSet().containsAll(puzzle.themes)) {
        throw const FormatException('Conflicting immutable puzzle ID');
      }
    }
    await txn.insert('offline_pack_puzzles', {
      'pack_id': id,
      'puzzle_id': puzzle.puzzleId,
    }, conflictAlgorithm: ConflictAlgorithm.ignore);
  }

  Future<void> installPack(
    OfflinePracticePack pack,
    List<OfflinePracticePuzzle> puzzles,
  ) async {
    if (puzzles.length != pack.count ||
        puzzles.map((p) => p.puzzleId).toSet().length != pack.count) {
      throw const FormatException('Pack count or IDs do not match');
    }
    final db = await local.database;
    await db.transaction((txn) async {
      final previous = await txn.query(
        'offline_packs',
        where: 'pack_id = ?',
        whereArgs: [pack.id],
      );
      if (previous.isNotEmpty &&
          (previous.single['version'] as int) >= pack.version) {
        throw StateError('Pack version is already installed or newer');
      }
      final row = <String, Object?>{
        'pack_id': pack.id,
        'version': pack.version,
        'names': jsonEncode(pack.names),
        'installed_at': DateTime.now().toUtc().millisecondsSinceEpoch,
      };
      if (previous.isEmpty) {
        await txn.insert('offline_packs', row);
      } else {
        await txn.update(
          'offline_packs',
          row,
          where: 'pack_id = ?',
          whereArgs: [pack.id],
        );
      }
      await txn.delete(
        'offline_pack_puzzles',
        where: 'pack_id = ?',
        whereArgs: [pack.id],
      );
      for (final puzzle in puzzles) {
        await _insertPuzzle(txn, pack.id, puzzle);
      }
      await _prune(txn);
    });
  }

  Future<void> deletePack(String id) async {
    final db = await local.database;
    await db.transaction((txn) async {
      await txn.delete('offline_packs', where: 'pack_id = ?', whereArgs: [id]);
      await _prune(txn);
    });
  }

  // Legacy import API, retained for older callers and tests.
  Future<void> savePuzzles(Iterable<OfflinePracticePuzzle> puzzles) async {
    final incoming = puzzles.toList();
    if (incoming.isEmpty) return;
    final db = await local.database;
    await db.transaction((txn) async {
      const id = 'legacy-starter';
      final names = jsonEncode({
        'tr': 'Mevcut bulmacalar',
        'en': 'Existing puzzles',
        'de': 'Vorhandene Aufgaben',
        'fr': 'Exercices existants',
        'es': 'Ejercicios existentes',
      });
      await txn.insert('offline_packs', {
        'pack_id': id,
        'version': 1,
        'names': names,
        'installed_at': DateTime.now().toUtc().millisecondsSinceEpoch,
      }, conflictAlgorithm: ConflictAlgorithm.ignore);
      for (final puzzle in incoming) {
        await _insertPuzzle(txn, id, puzzle);
      }
    });
  }

  Future<List<String>> availableThemes({String? packId}) async {
    final db = await local.database;
    final rows = await db.query(
      'offline_puzzles',
      where: packId == null ? null : 'EXISTS (SELECT 1 FROM offline_pack_puzzles m WHERE m.puzzle_id = offline_puzzles.puzzle_id AND m.pack_id = ?)',
      whereArgs: packId == null ? null : [packId],
    );
    return (rows
        .expand((r) => OfflinePracticePuzzle.fromRow(r).themes)
        .toSet()
        .toList()
      ..sort());
  }

  Future<List<int>> candidatePuzzleIds({
    PracticeDifficulty? difficulty,
    List<String> themes = const [],
    String? packId,
  }) async {
    final (min, max) = switch (difficulty) {
      null => (800, 3200),
      PracticeDifficulty.beginner => (800, 1199),
      PracticeDifficulty.easy => (1200, 1599),
      PracticeDifficulty.intermediate => (1600, 1999),
      PracticeDifficulty.hard => (2000, 2399),
      PracticeDifficulty.expert => (2400, 2799),
      PracticeDifficulty.master => (2800, 3200),
    };

    final db = await local.database;

    final rows = await db.query(
      'offline_puzzles',
      columns: ['puzzle_id', if (themes.isNotEmpty) 'themes'],
      where: packId == null ? 'rating BETWEEN ? AND ?' : 'rating BETWEEN ? AND ? AND EXISTS (SELECT 1 FROM offline_pack_puzzles m WHERE m.puzzle_id = offline_puzzles.puzzle_id AND m.pack_id = ?)',
      whereArgs: [min, max, ?packId],
      orderBy: 'RANDOM()',
    );

    return rows
        .where((row) {
          if (themes.isEmpty) return true;

          final puzzleThemes = List<String>.from(
            jsonDecode(row['themes'] as String) as List,
          );

          return themes.every(puzzleThemes.contains);
        })
        .map((row) => row['puzzle_id'] as int)
        .toList(growable: false);
  }

  Future<OfflinePracticePuzzle?> loadPuzzle(int puzzleId) async {
    final db = await local.database;

    final rows = await db.query(
      'offline_puzzles',
      where: 'puzzle_id = ?',
      whereArgs: [puzzleId],
      limit: 1,
    );

    return rows.isEmpty ? null : OfflinePracticePuzzle.fromRow(rows.single);
  }

  Future<OfflinePracticePuzzle?> selectPuzzle({
    PracticeDifficulty? difficulty,
    List<String> themes = const [],
    Set<int> excludedIds = const {},
    String? packId,
  }) async {
    final ids = await candidatePuzzleIds(
      difficulty: difficulty,
      themes: themes,
      packId: packId,
    );

    for (final id in ids) {
      if (excludedIds.contains(id)) continue;

      final puzzle = await loadPuzzle(id);

      if (puzzle != null) return puzzle;
    }

    return null;
  }

  Future<void> saveAttempt(OfflinePracticeAttempt attempt) async {
    final db = await local.database;
    await db.insert(
      'offline_attempts',
      attempt.toRow(),
      conflictAlgorithm: ConflictAlgorithm.ignore,
    );
  }

  Future<List<OfflinePracticeAttempt>> history(
    String ownerKey, {
    int limit = 50,
    int offset = 0,
  }) async {
    if (ownerKey.isEmpty || limit < 1 || limit > 200 || offset < 0) {
      throw ArgumentError('Invalid history query');
    }
    final db = await local.database;
    final rows = await db.query(
      'offline_attempts',
      where: 'owner_key = ?',
      whereArgs: [ownerKey],
      orderBy: 'completed_at DESC, attempt_id DESC',
      limit: limit,
      offset: offset,
    );
    return rows.map(OfflinePracticeAttempt.fromRow).toList(growable: false);
  }
}
