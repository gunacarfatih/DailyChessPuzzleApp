class Puzzle {
  final int id;
  final String difficulty;
  final bool isSolved;
  final bool isScoreDepleted;
  final bool hasRecordedAttempt;
  final double? previousScore;
  final int? resettableSessionId;

  const Puzzle({
    required this.id,
    required this.difficulty,
    required this.isSolved,
    this.isScoreDepleted = false,
    this.hasRecordedAttempt = false,
    this.previousScore,
    this.resettableSessionId,
  });

  factory Puzzle.fromJson(Map<String, dynamic> json) {
    final rawPreviousScore = json['previousScore'] ?? json['PreviousScore'];

    double? previousScore;

    if (rawPreviousScore is num) {
      previousScore = rawPreviousScore.toDouble();
    } else if (rawPreviousScore != null) {
      previousScore = double.tryParse(rawPreviousScore.toString());
    }

    return Puzzle(
      id: ((json['id'] ?? json['Id']) as num).toInt(),
      difficulty:
          (json['difficulty'] ?? json['Difficulty'])?.toString() ??
          'Bilinmiyor',
      isSolved: (json['isSolved'] ?? json['IsSolved']) == true,
      isScoreDepleted:
          (json['isScoreDepleted'] ?? json['IsScoreDepleted']) == true,
      hasRecordedAttempt:
          (json['hasRecordedAttempt'] ??
              json['HasRecordedAttempt'] ??
              json['isSolved'] ??
              json['IsSolved']) ==
          true,
      previousScore: previousScore,
      resettableSessionId:
          (json['resettableSessionId'] ?? json['ResettableSessionId']) as int?,
    );
  }
}
