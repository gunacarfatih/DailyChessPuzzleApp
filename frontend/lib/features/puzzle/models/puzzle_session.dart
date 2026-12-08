class PuzzleSession {
  final int? sessionId;
  final int puzzleId;
  final String? fen;
  final List<String> playedMoves;
  final int currentMoveIndex;
  final int wrongMoves;
  final bool usedHint;
  final int hintCount;
  final bool canUseHint;
  final bool isScoreDepleted;
  final double? remainingScore;
  final String? hintFromSquare;
  final String? hintToSquare;
  final bool isSolved;
  final bool isCompleted;
  final DateTime? startedAtUtc;
  final String? hintSquare;
  final double? score;

  const PuzzleSession({
    required this.sessionId,
    required this.puzzleId,
    required this.fen,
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
    required this.startedAtUtc,
    required this.hintSquare,
    required this.score,
  });

  factory PuzzleSession.fromJson(Map<String, dynamic> json) {
    dynamic read(String key) =>
        json[key] ?? json['${key[0].toUpperCase()}${key.substring(1)}'];
    int asInt(String key, [int fallback = 0]) =>
        (read(key) as num?)?.toInt() ??
        int.tryParse('${read(key)}') ??
        fallback;

    final moves = read('playedMoves');
    final started = read('startedAtUtc');
    return PuzzleSession(
      sessionId: int.tryParse('${read('sessionId')}'),
      puzzleId: asInt('puzzleId'),
      fen: read('fen')?.toString(),
      playedMoves: moves is List
          ? moves.map((move) => move.toString()).toList()
          : const [],
      currentMoveIndex: asInt('currentMoveIndex'),
      wrongMoves: asInt('wrongMoves'),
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
      startedAtUtc: started == null
          ? null
          : DateTime.tryParse('$started')?.toUtc(),
      hintSquare: read('hintSquare')?.toString(),
      score: double.tryParse('${read('score')}'),
    );
  }
}
