import 'practice_enums.dart';

class PracticePuzzle {
  const PracticePuzzle({
    required this.puzzleId,
    required this.fen,
    required this.rating,
    required this.playedMoves,
    required this.currentMoveIndex,
    required this.wrongMoves,
    required this.hintCount,
    required this.outcome,
  });

  final int puzzleId;
  final String fen;
  final int rating;
  final List<String> playedMoves;
  final int currentMoveIndex;
  final int wrongMoves;
  final int hintCount;
  final PracticePuzzleOutcome? outcome;

  bool get isCompleted => outcome != null;

  factory PracticePuzzle.fromJson(
    Map<String, dynamic> json,
  ) {
    return PracticePuzzle(
      puzzleId: json['puzzleId'] as int,
      fen: json['fen'] as String,
      rating: json['rating'] as int,
      playedMoves: List<String>.unmodifiable(
        json['playedMoves'] as List,
      ),
      currentMoveIndex: json['currentMoveIndex'] as int,
      wrongMoves: json['wrongMoves'] as int,
      hintCount: json['hintCount'] as int,
      outcome: json['outcome'] == null
          ? null
          : PracticePuzzleOutcome.fromJson(json['outcome']),
    );
  }
}