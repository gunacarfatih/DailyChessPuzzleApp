import 'dart:convert';

import 'practice_enums.dart';

class OfflinePracticeAttempt {
  OfflinePracticeAttempt({
    required this.attemptId,
    required this.ownerKey,
    required this.sessionId,
    required this.puzzleId,
    required this.rating,
    required List<String> themes,
    required this.outcome,
    required this.wrongMoves,
    required this.correctMoves,
    required this.hintCount,
    required this.durationMilliseconds,
    required this.startedAtUtc,
    required this.completedAtUtc,
  }) : themes = List.unmodifiable(themes) {
    if (attemptId.isEmpty ||
        ownerKey.isEmpty ||
        sessionId.isEmpty ||
        puzzleId <= 0 ||
        wrongMoves < 0 ||
        correctMoves < 0 ||
        hintCount < 0 ||
        durationMilliseconds < 0) {
      throw const FormatException('Invalid offline attempt');
    }
  }
  final String attemptId, ownerKey, sessionId;
  final int puzzleId,
      rating,
      wrongMoves,
      correctMoves,
      hintCount,
      durationMilliseconds;
  final List<String> themes;
  final PracticePuzzleOutcome outcome;
  final DateTime startedAtUtc, completedAtUtc;
  Map<String, Object?> toRow() => {
    'attempt_id': attemptId,
    'owner_key': ownerKey,
    'session_id': sessionId,
    'puzzle_id': puzzleId,
    'rating': rating,
    'themes': jsonEncode(themes),
    'outcome': outcome.wireValue,
    'wrong_moves': wrongMoves,
    'correct_moves': correctMoves,
    'hint_count': hintCount,
    'duration_ms': durationMilliseconds,
    'started_at': startedAtUtc.millisecondsSinceEpoch,
    'completed_at': completedAtUtc.millisecondsSinceEpoch,
  };
  factory OfflinePracticeAttempt.fromRow(Map<String, Object?> r) =>
      OfflinePracticeAttempt(
        attemptId: r['attempt_id'] as String,
        ownerKey: r['owner_key'] as String,
        sessionId: r['session_id'] as String,
        puzzleId: r['puzzle_id'] as int,
        rating: r['rating'] as int,
        themes: List<String>.from(jsonDecode(r['themes'] as String) as List),
        outcome: PracticePuzzleOutcome.fromJson(r['outcome']),
        wrongMoves: r['wrong_moves'] as int,
        correctMoves: r['correct_moves'] as int,
        hintCount: r['hint_count'] as int,
        durationMilliseconds: r['duration_ms'] as int,
        startedAtUtc: DateTime.fromMillisecondsSinceEpoch(
          r['started_at'] as int,
          isUtc: true,
        ),
        completedAtUtc: DateTime.fromMillisecondsSinceEpoch(
          r['completed_at'] as int,
          isUtc: true,
        ),
      );
}
