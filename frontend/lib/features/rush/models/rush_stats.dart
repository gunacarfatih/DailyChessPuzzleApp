class RushStats {
  final int durationSeconds;
  final int totalGames;
  final int bestScore;
  final int totalSolved;
  final int totalWrongMoves;
  final double averageScore;

  const RushStats({
    required this.durationSeconds,
    required this.totalGames,
    required this.bestScore,
    required this.totalSolved,
    required this.totalWrongMoves,
    required this.averageScore,
  });

  factory RushStats.fromJson(Map<String, dynamic> json) {
    return RushStats(
      durationSeconds: json['durationSeconds'] as int,
      totalGames: json['totalGames'] as int,
      bestScore: json['bestScore'] as int,
      totalSolved: json['totalSolved'] as int,
      totalWrongMoves: json['totalWrongMoves'] as int,
      averageScore: (json['averageScore'] as num).toDouble(),
    );
  }
}