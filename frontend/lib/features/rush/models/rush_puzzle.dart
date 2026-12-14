class RushPuzzle {
  final int puzzleId;
  final String fen;
  final int rating;
  final List<String> playedMoves;
  final int currentMoveIndex;

  const RushPuzzle({
    required this.puzzleId,
    required this.fen,
    required this.rating,
    required this.playedMoves,
    required this.currentMoveIndex,
  });

  factory RushPuzzle.fromJson(Map<String, dynamic> json) {
    return RushPuzzle(
      puzzleId: json['puzzleId'] as int,
      fen: json['fen'] as String,
      rating: json['rating'] as int,
      playedMoves: List<String>.unmodifiable(
        (json['playedMoves'] as List).cast<String>(),
      ),
      currentMoveIndex: json['currentMoveIndex'] as int,
    );
  }
}