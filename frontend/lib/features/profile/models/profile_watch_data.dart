class ProfileWatchData {
  final int id;
  final int puzzleId;

  final String fen;
  final String moves;

  final int rating;
  final String themes;

  final DateTime playedOn;
  final DateTime submittedAtUtc;

  const ProfileWatchData({
    required this.id,
    required this.puzzleId,
    required this.fen,
    required this.moves,
    required this.rating,
    required this.themes,
    required this.playedOn,
    required this.submittedAtUtc,
  });

  factory ProfileWatchData.fromJson(Map<String, dynamic> json) {
    return ProfileWatchData(
      id: (json['id'] as num).toInt(),
      puzzleId: (json['puzzleId'] as num).toInt(),

      fen: json['fen'] as String,
      moves: json['moves'] as String,

      rating: (json['rating'] as num).toInt(),
      themes: json['themes'] as String,

      playedOn: DateTime.parse('${json['playedOn']}T00:00:00Z'),
      submittedAtUtc: DateTime.parse(json['submittedAtUtc'] as String).toUtc(),
    );
  }

  List<String> get moveList => List.unmodifiable(
    moves.split(RegExp(r'\s+')).where((move) => move.isNotEmpty),
  );

  List<String> get themeList => List.unmodifiable(
    themes.split(RegExp(r'\s+')).where((theme) => theme.isNotEmpty),
  );

  int get moveCount => moveList.length;

  bool get hasMoves => moveList.isNotEmpty;

  DateTime get submittedAtLocal => submittedAtUtc.toLocal();
}
