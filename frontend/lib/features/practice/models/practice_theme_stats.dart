class PracticeThemeStats {
  const PracticeThemeStats({
    required this.theme,
    required this.attempts,
    required this.solved,
    required this.perfect,
    required this.solveRate,
    required this.accuracy,
  });

  final String theme;
  final int attempts;
  final int solved;
  final int perfect;
  final double solveRate;
  final double accuracy;

  factory PracticeThemeStats.fromJson(
    Map<String, dynamic> json,
  ) {
    return PracticeThemeStats(
      theme: json['theme'] as String,
      attempts: json['attempts'] as int,
      solved: json['solved'] as int,
      perfect: json['perfect'] as int,
      solveRate: (json['solveRate'] as num).toDouble(),
      accuracy: (json['accuracy'] as num).toDouble(),
    );
  }
}