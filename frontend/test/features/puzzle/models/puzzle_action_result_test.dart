import 'package:flutter_test/flutter_test.dart';
import 'package:daily_chess_puzzle/features/puzzle/models/puzzle_action_result.dart';

void main() {
  test('parses successful move response and score', () {
    final result = PuzzleActionResult.fromJson({
      'playedMoves': ['e2e4', 'e7e5'],
      'currentMoveIndex': 2,
      'wrongMoves': 1,
      'usedHint': true,
      'isSolved': true,
      'isCompleted': true,
      'isExpired': false,
      'hintSquare': 'e4',
      'score': 580,
    });

    expect(result.playedMoves, ['e2e4', 'e7e5']);
    expect(result.currentMoveIndex, 2);
    expect(result.wrongMoves, 1);
    expect(result.usedHint, isTrue);
    expect(result.isSolved, isTrue);
    expect(result.isCompleted, isTrue);
    expect(result.isExpired, isFalse);
    expect(result.hintSquare, 'e4');
    expect(result.score, 580);
  });

  test('accepts PascalCase server properties and totalScore fallback', () {
    final result = PuzzleActionResult.fromJson({
      'PlayedMoves': ['g1f3'],
      'WrongMoves': 0,
      'TotalScore': 900,
    });

    expect(result.playedMoves, ['g1f3']);
    expect(result.wrongMoves, 0);
    expect(result.score, 900);
    expect(result.usedHint, isFalse);
  });

  test('parses full hint response and remaining score', () {
    final result = PuzzleActionResult.fromJson({
      'currentMoveIndex': 1,
      'usedHint': true,
      'hintCount': 1,
      'canUseHint': false,
      'hintFromSquare': 'e7',
      'hintToSquare': 'e5',
      'remainingScore': 420.1254,
      'isScoreDepleted': false,
    });

    expect(result.hintCount, 1);
    expect(result.usedHint, isTrue);
    expect(result.canUseHint, isFalse);
    expect(result.hintFromSquare, 'e7');
    expect(result.hintToSquare, 'e5');
    expect(result.remainingScore, 420.1254);
    expect(result.isScoreDepleted, isFalse);
  });

  test('parses renewed hint availability after correct move', () {
    final result = PuzzleActionResult.fromJson({
      'currentMoveIndex': 3,
      'usedHint': true,
      'hintCount': 1,
      'canUseHint': true,
      'hintFromSquare': null,
      'hintToSquare': null,
      'remainingScore': 650.25,
    });

    expect(result.currentMoveIndex, 3);
    expect(result.hintCount, 1);
    expect(result.usedHint, isTrue);
    expect(result.canUseHint, isTrue);
    expect(result.hintFromSquare, isNull);
    expect(result.hintToSquare, isNull);
  });

  test('parses depleted score without marking puzzle solved', () {
    final result = PuzzleActionResult.fromJson({
      'isScoreDepleted': true,
      'isCompleted': true,
      'isSolved': false,
      'canUseHint': false,
      'remainingScore': 0,
      'score': 0,
      'wrongMoves': 5,
    });

    expect(result.isScoreDepleted, isTrue);
    expect(result.isCompleted, isTrue);
    expect(result.isSolved, isFalse);
    expect(result.canUseHint, isFalse);
    expect(result.remainingScore, 0);
    expect(result.score, 0);
    expect(result.wrongMoves, 5);
  });

  test('accepts PascalCase hint and score properties', () {
    final result = PuzzleActionResult.fromJson({
      'HintCount': 2,
      'UsedHint': true,
      'CanUseHint': false,
      'HintFromSquare': 'b8',
      'HintToSquare': 'c6',
      'RemainingScore': 123.4567,
      'IsScoreDepleted': false,
    });

    expect(result.hintCount, 2);
    expect(result.usedHint, isTrue);
    expect(result.canUseHint, isFalse);
    expect(result.hintFromSquare, 'b8');
    expect(result.hintToSquare, 'c6');
    expect(result.remainingScore, 123.4567);
    expect(result.isScoreDepleted, isFalse);
  });

  test('legacy usedHint payload preserves one hint', () {
    final result = PuzzleActionResult.fromJson({'usedHint': true});

    expect(result.hintCount, 1);
    expect(result.usedHint, isTrue);
  });
}
