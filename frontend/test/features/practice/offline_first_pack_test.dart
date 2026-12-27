import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:dartchess/dartchess.dart' hide File;
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('server starter contains exactly 1000 legal unique IDs and mate positions', () {
    final folder = Directory(
      '../backend/DailyChessPuzzleApi/OfflinePracticePacks',
    );
    final catalog = jsonDecode(
      File('${folder.path}/catalog.json').readAsStringSync(),
    ) as Map;
    final entry = (catalog['packs'] as List).singleWhere(
      (p) => p['id'] == 'starter-1000',
    ) as Map;
    final bytes = File('${folder.path}/starter-1000-1.json').readAsBytesSync();
    expect(entry['sizeBytes'], bytes.length);
    expect(entry['sha256'], sha256.convert(bytes).toString());
    expect(entry['count'], 1000);
    final pack = jsonDecode(utf8.decode(bytes)) as Map;
    final puzzles = pack['puzzles'] as List;
    expect(puzzles.length, 1000);
    expect(puzzles.map((p) => p['puzzleId']).toSet().length, 1000);
    expect(puzzles.map((p) => p['fen']).toSet().length, 1000);
    for (final puzzle in puzzles) {
      Position position = Chess.fromSetup(
        Setup.parseFen(puzzle['fen'] as String),
      );
      for (final uci in puzzle['moves'] as List) {
        final move = NormalMove.fromUci(uci as String);
        expect(
          position.isLegal(move),
          isTrue,
          reason: 'Puzzle ${puzzle['puzzleId']}',
        );
        position = position.play(move);
      }
      expect(position.isCheck, isTrue);
      // The generated material consists of a defending king and pawn.
      // Enumerate all potential replies from their locations, including promotions.
      final fen = puzzle['fen'] as String;
      final rows = fen.split(' ').first.split('/');
      final defenderKing = fen.split(' ')[1] == 'w' ? 'K' : 'k';
      const files = 'abcdefgh';
      String? king;
      for (var row = 0; row < rows.length; row++) {
        var file = 0;
        for (final char in rows[row].split('')) {
          final empty = int.tryParse(char);
          if (empty != null) {
            file += empty;
          } else {
            if (char == defenderKing) king = '${files[file]}${8 - row}';
            file++;
          }
        }
      }
      expect(king, isNotNull);
      final defenderPawn = (puzzle['moves'] as List).first.toString().substring(
        2,
        4,
      );
      for (final from in [king!, defenderPawn]) {
        for (var file = 0; file < 8; file++) {
          for (var rank = 1; rank <= 8; rank++) {
            final to = '${files[file]}$rank';
            if (to == from) continue;
            for (final suffix in [
              '',
              if (rank == 1 || rank == 8) ...['q', 'r', 'b', 'n'],
            ]) {
              expect(
                position.isLegal(NormalMove.fromUci('$from$to$suffix')),
                isFalse,
                reason:
                    'Legal reply in puzzle ${puzzle['puzzleId']}: $from$to$suffix',
              );
            }
          }
        }
      }
    }
  });
}
