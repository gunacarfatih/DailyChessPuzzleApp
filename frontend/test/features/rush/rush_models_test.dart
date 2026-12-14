import 'package:flutter_test/flutter_test.dart';

import 'package:daily_chess_puzzle/features/rush/models/rush_move_request.dart';
import 'package:daily_chess_puzzle/features/rush/models/rush_puzzle.dart';
import 'package:daily_chess_puzzle/features/rush/models/rush_leaderboard.dart';

void main() {
  group('RushMoveRequest', () {
    test('serializes the exact API contract', () {
      const request = RushMoveRequest(
        operationId: 'operation-1',
        puzzleId: 42,
        version: 3,
        move: 'e2e4',
      );

      expect(request.toJson(), {
        'operationId': 'operation-1',
        'puzzleId': 42,
        'version': 3,
        'move': 'e2e4',
      });
    });
  });

  group('RushPuzzle', () {
    Map<String, dynamic> fixture() => {
      'puzzleId': 42,
      'fen': 'test-fen',
      'rating': 1500,
      'playedMoves': ['e2e4', 'e7e5'],
      'currentMoveIndex': 2,
    };

    test('parses all puzzle fields', () {
      final puzzle = RushPuzzle.fromJson(fixture());

      expect(puzzle.puzzleId, 42);
      expect(puzzle.fen, 'test-fen');
      expect(puzzle.rating, 1500);
      expect(puzzle.playedMoves, ['e2e4', 'e7e5']);
      expect(puzzle.currentMoveIndex, 2);
    });

    test('parsed moves cannot be modified', () {
      final puzzle = RushPuzzle.fromJson(fixture());

      expect(() => puzzle.playedMoves.add('g1f3'), throwsUnsupportedError);
    });

    test('invalid puzzle identity is rejected', () {
      final json = fixture()..['puzzleId'] = 'invalid';

      expect(() => RushPuzzle.fromJson(json), throwsA(isA<TypeError>()));
    });

    test('missing rating is rejected', () {
      final json = fixture()..remove('rating');

      expect(() => RushPuzzle.fromJson(json), throwsA(isA<TypeError>()));
    });
  });

  group('RushLeaderboard', () {
    test('parses empty leaderboard without current user', () {
      final result = RushLeaderboard.fromJson({
        'durationSeconds': 180,
        'period': 'daily',
        'entries': [],
        'currentUser': null,
      });

      expect(result.durationSeconds, 180);
      expect(result.period, 'daily');
      expect(result.entries, isEmpty);
      expect(result.currentUser, isNull);
    });

    test('preserves ranking and country', () {
      final result = RushLeaderboard.fromJson({
        'durationSeconds': 300,
        'period': 'weekly',
        'countryCode': 'TR',
        'entries': [
          {
            'rank': 1,
            'publicId': 'player-1',
            'username': 'player',
            'countryCode': 'TR',
            'score': 25,
          },
        ],
      });

      expect(result.countryCode, 'TR');
      expect(result.entries.single.rank, 1);
      expect(result.entries.single.score, 25);
      expect(result.entries.single.username, 'player');
      expect(() => result.entries.clear(), throwsUnsupportedError);
    });
  });
}
