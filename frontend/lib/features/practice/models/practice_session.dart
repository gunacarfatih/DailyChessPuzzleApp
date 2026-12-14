import 'practice_enums.dart';
import 'practice_puzzle.dart';

class PracticeSession {
  const PracticeSession({
    required this.sessionId,
    required this.version,
    required this.status,
    required this.difficulty,
    required this.themes,
    required this.solvedCount,
    required this.perfectCount,
    required this.skippedCount,
    required this.revealedCount,
    required this.totalWrongMoves,
    required this.totalCorrectMoves,
    required this.totalHints,
    required this.puzzle,
    this.isCorrect,
    this.opponentMove,
    this.hintMove,
    this.solution,
  });

  final String sessionId;
  final int version;
  final PracticeSessionStatus status;
  final PracticeDifficulty? difficulty;
  final List<String> themes;

  final int solvedCount;
  final int perfectCount;
  final int skippedCount;
  final int revealedCount;

  final int totalWrongMoves;
  final int totalCorrectMoves;
  final int totalHints;

  final PracticePuzzle? puzzle;

  final bool? isCorrect;
  final String? opponentMove;
  final String? hintMove;
  final List<String>? solution;

  bool get isActive => status.isActive;

  bool get isCompleted => status.isCompleted;

  int get totalAttempts =>
      solvedCount + skippedCount + revealedCount;

  factory PracticeSession.fromJson(
    Map<String, dynamic> json,
  ) {
    return PracticeSession(
      sessionId: json['sessionId'] as String,
      version: json['version'] as int,
      status: PracticeSessionStatus.fromJson(
        json['status'],
      ),
      difficulty: json['difficulty'] == null
          ? null
          : PracticeDifficulty.fromJson(json['difficulty']),
      themes: List<String>.unmodifiable(
        json['themes'] as List,
      ),
      solvedCount: json['solvedCount'] as int,
      perfectCount: json['perfectCount'] as int,
      skippedCount: json['skippedCount'] as int,
      revealedCount: json['revealedCount'] as int,
      totalWrongMoves: json['totalWrongMoves'] as int,
      totalCorrectMoves: json['totalCorrectMoves'] as int,
      totalHints: json['totalHints'] as int,
      puzzle: json['puzzle'] == null
          ? null
          : PracticePuzzle.fromJson(
              Map<String, dynamic>.from(
                json['puzzle'] as Map,
              ),
            ),
      isCorrect: json['isCorrect'] as bool?,
      opponentMove: json['opponentMove'] as String?,
      hintMove: json['hintMove'] as String?,
      solution: json['solution'] == null
          ? null
          : List<String>.unmodifiable(
              json['solution'] as List,
            ),
    );
  }
}