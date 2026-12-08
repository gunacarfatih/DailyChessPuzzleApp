class ProfileHistoryItem {
  final int id;
  final int puzzleId;

  final DateTime playedOn;
  final DateTime submittedAtUtc;

  final int seconds;
  final int wrongMoves;
  final bool usedHint;
  final int hintCount;
  final bool isScoreDepleted;
  final bool isSolved;

  final double score;
  final int rating;
  final String themes;

  final String kind;
  final int xp;

  const ProfileHistoryItem({
    required this.id,
    required this.puzzleId,
    required this.playedOn,
    required this.submittedAtUtc,
    required this.seconds,
    required this.wrongMoves,
    required this.usedHint,
    this.hintCount = 0,
    this.isScoreDepleted = false,
    this.isSolved = true,
    required this.score,
    required this.rating,
    required this.themes,
    required this.kind,
    required this.xp,
  });

  factory ProfileHistoryItem.fromJson(Map<String, dynamic> json) {
    return ProfileHistoryItem(
      id: (json['id'] as num).toInt(),
      puzzleId: (json['puzzleId'] as num).toInt(),

      playedOn: DateTime.parse('${json['playedOn']}T00:00:00Z'),
      submittedAtUtc: DateTime.parse(json['submittedAtUtc'] as String).toUtc(),

      seconds: (json['seconds'] as num).toInt(),
      wrongMoves: (json['wrongMoves'] as num).toInt(),
      usedHint: json['usedHint'] as bool,
      hintCount:
          (json['hintCount'] as num?)?.toInt() ??
          (json['usedHint'] == true ? 1 : 0),
      isScoreDepleted: json['isScoreDepleted'] == true,
      isSolved:
          (json['isSolved'] as bool?) ?? (json['isScoreDepleted'] != true),

      score: (json['score'] as num).toDouble(),
      rating: (json['rating'] as num).toInt(),
      themes: json['themes'] as String,

      kind: json['kind'] as String,
      xp: (json['xp'] as num).toInt(),
    );
  }

  bool get isDaily => kind == 'daily';

  bool get isBonus => kind == 'bonus';

  bool get isPerfect =>
      isSolved &&
      !isScoreDepleted &&
      wrongMoves == 0 &&
      hintCount == 0 &&
      !usedHint;

  bool get hasEarnedXp => isSolved && !isScoreDepleted && xp > 0;

  int get displayScore => score.round();

  Duration get solveDuration => Duration(seconds: seconds);

  DateTime get submittedAtLocal => submittedAtUtc.toLocal();

  List<String> get themeList => List.unmodifiable(
    themes.split(RegExp(r'\s+')).where((theme) => theme.isNotEmpty),
  );
}
