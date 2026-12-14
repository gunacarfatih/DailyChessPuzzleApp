import 'package:flutter_test/flutter_test.dart';

import 'package:daily_chess_puzzle/features/practice/models/practice_action_request.dart';
import 'package:daily_chess_puzzle/features/practice/models/practice_enums.dart';
import 'package:daily_chess_puzzle/features/practice/models/practice_start_request.dart';
import 'package:daily_chess_puzzle/features/practice/models/practice_stats.dart';

void main() {
  group('PracticeStartRequest', () {
    test('supports unrestricted practice', () {
      final request = PracticeStartRequest();

      expect(request.toJson(), {'difficulty': null, 'themes': []});
    });

    test('preserves selected difficulty and themes', () {
      final request = PracticeStartRequest(
        difficulty: PracticeDifficulty.hard,
        themes: ['fork', 'pin'],
      );

      expect(request.toJson()['difficulty'], PracticeDifficulty.hard.wireValue);
      expect(request.toJson()['themes'], ['fork', 'pin']);
    });

    test('copies caller-owned theme list', () {
      final themes = ['fork'];
      final request = PracticeStartRequest(themes: themes);

      themes.add('pin');

      expect(request.themes, ['fork']);
    });

    test('themes cannot be mutated', () {
      final request = PracticeStartRequest(themes: ['fork']);

      expect(() => request.themes.add('pin'), throwsUnsupportedError);
    });
  });

  group('PracticeActionRequest', () {
    for (final action in PracticeActionType.values) {
      test('${action.name} survives serialization', () {
        final request = PracticeActionRequest(
          operationId: 'operation-1',
          version: 4,
          puzzleId: 42,
          action: action,
          move: action.name == 'move' ? 'e2e4' : null,
        );

        final restored = PracticeActionRequest.fromJson(request.toJson());

        expect(restored.operationId, request.operationId);
        expect(restored.version, 4);
        expect(restored.puzzleId, 42);
        expect(restored.action, action);
        expect(restored.move, request.move);
        expect(restored.toJson(), request.toJson());
      });
    }
  });

  group('PracticeStats', () {
    test('preserves fractional statistics', () {
      final stats = PracticeStats.fromJson({
        'totalAttempts': 10,
        'solvedCount': 7,
        'perfectCount': 4,
        'skippedCount': 2,
        'revealedCount': 1,
        'correctMoves': 20,
        'wrongMoves': 5,
        'hintCount': 3,
        'accuracy': 80.5,
        'solveRate': 70,
        'averageSolveSeconds': 12.75,
        'totalPracticeSeconds': 300,
      });

      expect(stats.totalAttempts, 10);
      expect(stats.solvedCount, 7);
      expect(stats.perfectCount, 4);
      expect(stats.hintCount, 3);
      expect(stats.accuracy, 80.5);
      expect(stats.solveRate, 70.0);
      expect(stats.averageSolveSeconds, 12.75);
      expect(stats.totalPracticeSeconds, 300.0);
    });
  });
}
