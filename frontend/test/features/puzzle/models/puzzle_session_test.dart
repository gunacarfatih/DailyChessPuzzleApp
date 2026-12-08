import 'package:flutter_test/flutter_test.dart';
import 'package:daily_chess_puzzle/features/puzzle/models/puzzle_session.dart';

void main() {
  test('parses a resumed daily session', () {
    final session = PuzzleSession.fromJson({
      'sessionId': 42,
      'puzzleId': 9001,
      'playedMoves': ['e2e4'],
      'currentMoveIndex': 1,
      'wrongMoves': 2,
      'usedHint': false,
      'isSolved': false,
      'isCompleted': false,
      'startedAtUtc': '2026-11-20T10:00:00Z',
      'hintSquare': null,
      'score': null,
    });

    expect(session.sessionId, 42);
    expect(session.puzzleId, 9001);
    expect(session.playedMoves, ['e2e4']);
    expect(session.currentMoveIndex, 1);
    expect(session.wrongMoves, 2);
    expect(session.startedAtUtc, DateTime.utc(2026, 11, 20, 10));
  });

  test('resumed session restores hint count and active arrow', () {
    final session = PuzzleSession.fromJson({
      'sessionId': 42,
      'puzzleId': 9001,
      'playedMoves': ['e2e4', 'e7e5', 'g1f3'],
      'currentMoveIndex': 3,
      'usedHint': true,
      'hintCount': 2,
      'canUseHint': false,
      'hintFromSquare': 'b8',
      'hintToSquare': 'c6',
      'remainingScore': 250.1234,
      'isScoreDepleted': false,
    });

    expect(session.hintCount, 2);
    expect(session.usedHint, isTrue);
    expect(session.canUseHint, isFalse);
    expect(session.hintFromSquare, 'b8');
    expect(session.hintToSquare, 'c6');
    expect(session.remainingScore, 250.1234);
    expect(session.isScoreDepleted, isFalse);
  });

  test('resumed session preserves recorded zero score', () {
    final session = PuzzleSession.fromJson({
      'sessionId': 42,
      'puzzleId': 9001,
      'isCompleted': true,
      'isSolved': false,
      'isScoreDepleted': true,
      'canUseHint': false,
      'remainingScore': 0,
      'score': 0,
    });

    expect(session.isCompleted, isTrue);
    expect(session.isSolved, isFalse);
    expect(session.isScoreDepleted, isTrue);
    expect(session.canUseHint, isFalse);
    expect(session.remainingScore, 0);
    expect(session.score, 0);
  });

  test('legacy session restores hint count safely', () {
    final session = PuzzleSession.fromJson({
      'sessionId': 42,
      'puzzleId': 9001,
      'usedHint': true,
    });

    expect(session.hintCount, 1);
    expect(session.canUseHint, isFalse);
    expect(session.isScoreDepleted, isFalse);
  });
}
