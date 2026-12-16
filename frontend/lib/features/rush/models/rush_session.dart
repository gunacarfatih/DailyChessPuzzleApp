import 'rush_puzzle.dart';
import 'rush_session_status.dart';

class RushSession {
  final String sessionId;
  final int durationSeconds;
  final int score;
  final int wrongMoves;
  final int? maximumWrongMoves;

  int get wrongMoveLimit =>
      maximumWrongMoves ?? (durationSeconds == 300 ? 5 : 3);

  int get remainingWrongMoves =>
      (wrongMoveLimit - wrongMoves).clamp(0, wrongMoveLimit).toInt();
  final DateTime startedAtUtc;
  final DateTime deadlineUtc;
  final RushSessionStatus status;
  final int version;
  final RushPuzzle? puzzle;
  final bool? isCorrect;
  final bool puzzleSolved;
  final String? opponentMove;

  const RushSession({
    required this.sessionId,
    required this.durationSeconds,
    required this.score,
    required this.wrongMoves,
    this.maximumWrongMoves,
    required this.startedAtUtc,
    required this.deadlineUtc,
    required this.status,
    required this.version,
    this.puzzle,
    this.isCorrect,
    this.puzzleSolved = false,
    this.opponentMove,
  });

  factory RushSession.fromJson(Map<String, dynamic> json) {
    final puzzleJson = json['puzzle'];

    return RushSession(
      sessionId: json['sessionId'] as String,
      durationSeconds: json['durationSeconds'] as int,
      score: json['score'] as int,
      wrongMoves: json['wrongMoves'] as int,
      maximumWrongMoves: json['maximumWrongMoves'] as int?,
      startedAtUtc: DateTime.parse(json['startedAtUtc'] as String).toUtc(),
      deadlineUtc: DateTime.parse(json['deadlineUtc'] as String).toUtc(),
      status: RushSessionStatus.fromJson(json['status']),
      version: json['version'] as int,
      puzzle: puzzleJson == null
          ? null
          : RushPuzzle.fromJson(Map<String, dynamic>.from(puzzleJson as Map)),
      isCorrect: json['isCorrect'] as bool?,
      puzzleSolved: json['puzzleSolved'] as bool? ?? false,
      opponentMove: json['opponentMove'] as String?,
    );
  }
}
