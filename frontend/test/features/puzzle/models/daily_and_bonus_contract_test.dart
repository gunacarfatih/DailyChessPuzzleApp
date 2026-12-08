import 'package:daily_chess_puzzle/features/puzzle/models/bonus_puzzle.dart';
import 'package:daily_chess_puzzle/features/puzzle/models/puzzle.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Older daily payloads do not invent a reset target and new payloads preserve it', () {
    final old = Puzzle.fromJson({
      'Id': 9,
      'Difficulty': 'Kolay',
      'IsSolved': true,
      'PreviousScore': '910.125',
    });
    expect(old.previousScore, 910.125);
    expect(old.resettableSessionId, isNull);
    final current = Puzzle.fromJson({
      'id': 9,
      'isSolved': false,
      'resettableSessionId': 12,
    });
    expect(current.resettableSessionId, 12);
    expect(current.isSolved, isFalse);
  });
  test(
    'Bonus resume restores server moves, deadline offset and remaining seconds',
    () {
      final bonus = BonusPuzzle.fromJson({
        'IsEligible': true,
        'IsCompleted': false,
        'PuzzleId': '7',
        'PlayedMoves': ['e2e4', 'e7e5'],
        'CurrentMoveIndex': '2',
        'UsedHint': true,
        'WrongMoves': '1',
        'StartedAtUtc': '2028-01-02T00:01:00+03:00',
        'RemainingSeconds': '0',
        'Score': '502.375',
      });
      expect(bonus.playedMoves, ['e2e4', 'e7e5']);
      expect(bonus.currentMoveIndex, 2);
      expect(bonus.startedAtUtc!.toUtc(), DateTime.utc(2028, 1, 1, 21, 1));
      expect(bonus.remainingSeconds, 0);
      expect(bonus.usedHint, isTrue);
      expect(bonus.wrongMoves, 1);
      expect(bonus.score, 502.375);
    },
  );
  test(
    'Malformed optional bonus data does not create score, time or moves',
    () {
      final bonus = BonusPuzzle.fromJson({
        'playedMoves': 'invalid',
        'startedAtUtc': 'invalid',
        'remainingSeconds': 'unknown',
        'score': 'unknown',
      });
      expect(bonus.playedMoves, isEmpty);
      expect(bonus.startedAtUtc, isNull);
      expect(bonus.remainingSeconds, isNull);
      expect(bonus.score, isNull);
    },
  );

  test('daily zero score is recorded but not solved', () {
    final puzzle = Puzzle.fromJson({
      'id': 9,
      'isSolved': false,
      'hasRecordedAttempt': true,
      'isScoreDepleted': true,
      'previousScore': 0,
      'resettableSessionId': 12,
    });

    expect(puzzle.hasRecordedAttempt, isTrue);
    expect(puzzle.isScoreDepleted, isTrue);
    expect(puzzle.isSolved, isFalse);
    expect(puzzle.previousScore, 0);
    expect(puzzle.resettableSessionId, 12);
  });

  test('legacy solved daily payload has a recorded attempt', () {
    final puzzle = Puzzle.fromJson({
      'id': 9,
      'isSolved': true,
      'previousScore': 850,
    });

    expect(puzzle.hasRecordedAttempt, isTrue);
    expect(puzzle.isScoreDepleted, isFalse);
  });

  test('bonus resume preserves hint and score state', () {
    final bonus = BonusPuzzle.fromJson({
      'isEligible': true,
      'isCompleted': false,
      'usedHint': true,
      'hintCount': 2,
      'canUseHint': false,
      'hintFromSquare': 'b8',
      'hintToSquare': 'c6',
      'remainingScore': 123.4567,
      'remainingSeconds': 60,
    });

    expect(bonus.hintCount, 2);
    expect(bonus.usedHint, isTrue);
    expect(bonus.canUseHint, isFalse);
    expect(bonus.hintFromSquare, 'b8');
    expect(bonus.hintToSquare, 'c6');
    expect(bonus.remainingScore, 123.4567);
    expect(bonus.remainingSeconds, 60);
    expect(bonus.isScoreDepleted, isFalse);
  });

  test('bonus score depletion is distinct from time expiration', () {
    final bonus = BonusPuzzle.fromJson({
      'isEligible': true,
      'isCompleted': true,
      'isExpired': false,
      'isScoreDepleted': true,
      'canUseHint': false,
      'remainingSeconds': 45,
      'remainingScore': 0,
      'score': 0,
    });

    expect(bonus.isCompleted, isTrue);
    expect(bonus.isExpired, isFalse);
    expect(bonus.isScoreDepleted, isTrue);
    expect(bonus.canUseHint, isFalse);
    expect(bonus.remainingScore, 0);
    expect(bonus.score, 0);
  });
}
