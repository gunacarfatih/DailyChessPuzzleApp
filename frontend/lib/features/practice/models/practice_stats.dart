class PracticeStats {
  const PracticeStats({
    required this.totalAttempts,
    required this.solvedCount,
    required this.perfectCount,
    required this.skippedCount,
    required this.revealedCount,
    required this.correctMoves,
    required this.wrongMoves,
    required this.hintCount,
    required this.accuracy,
    required this.solveRate,
    required this.averageSolveSeconds,
    required this.totalPracticeSeconds,
  });

  final int totalAttempts;
  final int solvedCount;
  final int perfectCount;
  final int skippedCount;
  final int revealedCount;
  final int correctMoves;
  final int wrongMoves;
  final int hintCount;

  final double accuracy;
  final double solveRate;
  final double averageSolveSeconds;
  final double totalPracticeSeconds;

  factory PracticeStats.fromJson(
    Map<String, dynamic> json,
  ) {
    return PracticeStats(
      totalAttempts: json['totalAttempts'] as int,
      solvedCount: json['solvedCount'] as int,
      perfectCount: json['perfectCount'] as int,
      skippedCount: json['skippedCount'] as int,
      revealedCount: json['revealedCount'] as int,
      correctMoves: json['correctMoves'] as int,
      wrongMoves: json['wrongMoves'] as int,
      hintCount: json['hintCount'] as int,
      accuracy: (json['accuracy'] as num).toDouble(),
      solveRate: (json['solveRate'] as num).toDouble(),
      averageSolveSeconds:
          (json['averageSolveSeconds'] as num).toDouble(),
      totalPracticeSeconds:
          (json['totalPracticeSeconds'] as num).toDouble(),
    );
  }
}