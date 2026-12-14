class RushLeaderboardEntry {
  final int rank;
  final String publicId;
  final String username;
  final String? countryCode;
  final int score;

  const RushLeaderboardEntry({
    required this.rank,
    required this.publicId,
    required this.username,
    required this.score,
    this.countryCode,
  });

  factory RushLeaderboardEntry.fromJson(
    Map<String, dynamic> json,
  ) {
    return RushLeaderboardEntry(
      rank: json['rank'] as int,
      publicId: json['publicId'] as String,
      username: json['username'] as String,
      countryCode: json['countryCode'] as String?,
      score: json['score'] as int,
    );
  }
}

class RushLeaderboard {
  final int durationSeconds;
  final String period;
  final String? countryCode;
  final List<RushLeaderboardEntry> entries;
  final RushLeaderboardEntry? currentUser;

  const RushLeaderboard({
    required this.durationSeconds,
    required this.period,
    required this.entries,
    this.countryCode,
    this.currentUser,
  });

  factory RushLeaderboard.fromJson(
    Map<String, dynamic> json,
  ) {
    final current = json['currentUser'];

    return RushLeaderboard(
      durationSeconds: json['durationSeconds'] as int,
      period: json['period'] as String,
      countryCode: json['countryCode'] as String?,
      entries: List.unmodifiable(
        (json['entries'] as List).map(
          (item) => RushLeaderboardEntry.fromJson(
            Map<String, dynamic>.from(item as Map),
          ),
        ),
      ),
      currentUser: current == null
          ? null
          : RushLeaderboardEntry.fromJson(
              Map<String, dynamic>.from(current as Map),
            ),
    );
  }
}