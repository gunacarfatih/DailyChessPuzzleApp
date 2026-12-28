import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:dartchess/dartchess.dart' hide File;
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:daily_chess_puzzle/core/database/local_database.dart';
import 'package:daily_chess_puzzle/features/practice/models/offline_practice_pack.dart';
import 'package:daily_chess_puzzle/features/practice/models/offline_practice_puzzle.dart';
import 'package:daily_chess_puzzle/features/practice/models/practice_enums.dart';
import 'package:daily_chess_puzzle/features/practice/repositories/offline_practice_repository.dart';
import 'package:daily_chess_puzzle/features/practice/services/offline_practice_engine.dart';

final folder = Directory('../backend/DailyChessPuzzleApi/OfflinePracticePacks');

const bands = {
  'beginner-2500': (800, 1199),
  'easy-2500': (1200, 1599),
  'intermediate-2500': (1600, 1999),
  'hard-2500': (2000, 2399),
  'expert-2500': (2400, 3200),
};

List<OfflinePracticePack> readCatalog() {
  final json = jsonDecode(
    File('${folder.path}/catalog.json').readAsStringSync(),
  ) as Map<String, dynamic>;

  expect(json['format'], 'checkrix-offline-catalog-v2');

  return (json['packs'] as List)
      .map(
        (item) =>
            OfflinePracticePack.catalog(Map<String, dynamic>.from(item as Map)),
      )
      .toList();
}

List<OfflinePracticePuzzle> readPack(OfflinePracticePack pack) {
  final bytes = File('${folder.path}/${pack.id}-${pack.version}.json')
      .readAsBytesSync();

  expect(bytes.length, pack.sizeBytes);
  expect(sha256.convert(bytes).toString(), pack.sha256);

  final document = jsonDecode(utf8.decode(bytes)) as Map<String, dynamic>;

  expect(document['format'], 'checkrix-offline-v2');
  expect(document['id'], pack.id);
  expect(document['version'], pack.version);

  return (document['puzzles'] as List).map((raw) {
    final item = raw as Map<String, dynamic>;

    return OfflinePracticePuzzle(
      puzzleId: item['puzzleId'] as int,
      fen: item['fen'] as String,
      rating: item['rating'] as int,
      moves: List<String>.from(item['moves'] as List),
      themes: List<String>.from(item['themes'] as List),
      downloadedAtUtc: DateTime.utc(2026),
    );
  }).toList();
}

void main() {
  sqfliteFfiInit();

  test('six packs contain 15000 legal and unique puzzles', () {
    final catalog = readCatalog();

    expect(catalog.length, 6);
    expect(
      catalog.map((pack) => pack.id),
      unorderedEquals([...bands.keys, 'mixed-2500']),
    );

    final allIds = <int>{};

    for (final pack in catalog) {
      expect(pack.count, 2500);

      final puzzles = readPack(pack);
      expect(puzzles.length, 2500);

      final distribution = <String, int>{for (final id in bands.keys) id: 0};

      for (final puzzle in puzzles) {
        expect(
          allIds.add(puzzle.puzzleId),
          isTrue,
          reason: 'Duplicate puzzle ID: ${puzzle.puzzleId}',
        );

        expect(puzzle.puzzleId, inInclusiveRange(1100000000, 2147483647));

        final band = bands.entries.singleWhere(
          (entry) =>
              puzzle.rating >= entry.value.$1 &&
              puzzle.rating <= entry.value.$2,
        );

        distribution[band.key] = distribution[band.key]! + 1;

        if (pack.id != 'mixed-2500') {
          expect(band.key, pack.id);
        }

        Position position = Chess.fromSetup(Setup.parseFen(puzzle.fen));

        for (final uci in puzzle.moves) {
          final move = NormalMove.fromUci(uci);

          expect(
            position.isLegal(move),
            isTrue,
            reason: '${pack.id}: ${puzzle.puzzleId} / $uci',
          );

          position = position.play(move);
        }
      }

      if (pack.id == 'mixed-2500') {
        for (final count in distribution.values) {
          expect(count, 500);
        }
      }
    }

    expect(allIds.length, 15000);
  });

  test(
    'full 2500 puzzle session is unique and history survives deletion',
    () async {
      final local = LocalDatabase(
        factory: databaseFactoryFfi,
        path: inMemoryDatabasePath,
      );

      final repo = OfflinePracticeRepository(local);
      final db = await local.database;

      try {
        final catalog = readCatalog();

        final expert = catalog.singleWhere((pack) => pack.id == 'expert-2500');

        final mixed = catalog.singleWhere((pack) => pack.id == 'mixed-2500');

        final expertPuzzles = readPack(expert);
        final mixedPuzzles = readPack(mixed);

        await repo.installPack(expert, expertPuzzles);
        await repo.installPack(mixed, mixedPuzzles);

        expect((await repo.installedPacks()).length, 2);

        expect((await repo.candidatePuzzleIds(packId: expert.id)).length, 2500);

        expect((await repo.candidatePuzzleIds(packId: mixed.id)).length, 2500);

        final expertIds = expertPuzzles
            .map((puzzle) => puzzle.puzzleId)
            .toSet();

        final engine = OfflinePracticeEngine(
          repo,
          ownerKey: 'offline-test',
          packId: expert.id,
        );

        final used = <int>{};

        for (var i = 0; i < 2500; i++) {
          expect(await engine.nextPuzzle(), isTrue);

          final puzzle = engine.puzzle!;

          expect(engine.puzzleNumber, i + 1);
          expect(engine.totalPuzzles, 2500);
          expect(expertIds.contains(puzzle.puzzleId), isTrue);
          expect(used.add(puzzle.puzzleId), isTrue);

          if (i == 0) {
            final original = expertPuzzles.singleWhere(
              (item) => item.puzzleId == puzzle.puzzleId,
            );

            expect(await engine.useHint(), original.moves[1]);

            for (var j = 1; j < original.moves.length; j += 2) {
              final result = await engine.submitMove(original.moves[j]);

              expect(result.isCorrect, isTrue);
            }

            expect(engine.puzzle!.outcome, PracticePuzzleOutcome.solved);
          } else {
            await engine.skip();
          }
        }

        expect(await engine.nextPuzzle(), isFalse);
        expect(engine.finished, isTrue);
        expect(used.length, 2500);

        final attempts = await db.rawQuery(
          'SELECT COUNT(*) AS total FROM offline_attempts',
        );

        expect(attempts.single['total'], 2500);

        await repo.deletePack(expert.id);

        expect(await repo.candidatePuzzleIds(packId: expert.id), isEmpty);

        expect((await repo.candidatePuzzleIds(packId: mixed.id)).length, 2500);

        final remainingHistory = await db.rawQuery(
          'SELECT COUNT(*) AS total FROM offline_attempts',
        );

        expect(remainingHistory.single['total'], 2500);

        expect(await db.rawQuery('PRAGMA foreign_key_check'), isEmpty);
      } finally {
        await db.close();
      }
    },
    timeout: const Timeout(Duration(minutes: 5)),
  );
}
