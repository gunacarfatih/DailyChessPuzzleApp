class PuzzleActionResult {
  final List<String> playedMoves;
  final int? currentMoveIndex;
  final int? wrongMoves;
  final bool usedHint;
  final int hintCount;
  final bool canUseHint;
  final bool isScoreDepleted;
  final double? remainingScore;
  final String? hintFromSquare;
  final String? hintToSquare;
  final bool isSolved;
  final bool isCompleted;
  final bool isExpired;
  final String? hintSquare;
  final double? score;

  const PuzzleActionResult({
    required this.playedMoves,
    required this.currentMoveIndex,
    required this.wrongMoves,
    required this.usedHint,
    this.hintCount = 0,
    this.canUseHint = false,
    this.isScoreDepleted = false,
    this.remainingScore,
    this.hintFromSquare,
    this.hintToSquare,
    required this.isSolved,
    required this.isCompleted,
    required this.isExpired,
    required this.hintSquare,
    required this.score,
  });

  factory PuzzleActionResult.fromJson(Map<String, dynamic> json) {
    dynamic read(String key) =>
        json[key] ?? json['${key[0].toUpperCase()}${key.substring(1)}'];
    int? asInt(dynamic value) =>
        value is num ? value.toInt() : int.tryParse(value?.toString() ?? '');

    final moves = read('playedMoves');
    return PuzzleActionResult(
      playedMoves: moves is List
          ? moves.map((move) => move.toString()).toList()
          : const [],
      currentMoveIndex: asInt(read('currentMoveIndex')),
      wrongMoves: asInt(read('wrongMoves')),
      usedHint: read('usedHint') == true,
      hintCount:
          int.tryParse('${read('hintCount')}') ??
          (read('usedHint') == true ? 1 : 0),
      canUseHint: read('canUseHint') == true,
      isScoreDepleted: read('isScoreDepleted') == true,
      remainingScore: double.tryParse('${read('remainingScore')}'),
      hintFromSquare: read('hintFromSquare')?.toString(),
      hintToSquare: read('hintToSquare')?.toString(),
      isSolved: read('isSolved') == true,
      isCompleted: read('isCompleted') == true,
      isExpired: read('isExpired') == true,
      hintSquare: read('hintSquare')?.toString(),
      score:
          double.tryParse('${read('score')}') ??
          double.tryParse('${read('totalScore')}'),
    );
  }
}
