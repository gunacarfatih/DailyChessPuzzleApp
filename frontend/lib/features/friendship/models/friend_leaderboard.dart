import 'social_user.dart';

class FriendLeaderboardEntry {
  const FriendLeaderboardEntry({
    required this.rank,
    required this.user,
    required this.score,
    required this.isCurrentUser,
    this.solvedCount,
  });

  final int rank;
  final SocialUser user;
  final double score;
  final int? solvedCount;
  final bool isCurrentUser;

  factory FriendLeaderboardEntry.fromJson(Map<String, dynamic> json) {
    return FriendLeaderboardEntry(
      rank: json['rank'] as int,
      user: SocialUser.fromJson(Map<String, dynamic>.from(json['user'] as Map)),
      score: (json['score'] as num).toDouble(),
      solvedCount: json['solvedCount'] as int?,
      isCurrentUser: json['isCurrentUser'] as bool,
    );
  }
}

class FriendLeaderboard {
  FriendLeaderboard({
    required this.mode,
    required this.period,
    required this.rankedUserCount,
    required List<FriendLeaderboardEntry> entries,
    this.durationSeconds,
    this.currentUser,
  }) : entries = List.unmodifiable(entries);

  final String mode;
  final String period;
  final int? durationSeconds;
  final int rankedUserCount;
  final List<FriendLeaderboardEntry> entries;
  final FriendLeaderboardEntry? currentUser;

  factory FriendLeaderboard.fromJson(Map<String, dynamic> json) {
    final current = json['currentUser'];

    return FriendLeaderboard(
      mode: json['mode'] as String,
      period: json['period'] as String,
      durationSeconds: json['durationSeconds'] as int?,
      rankedUserCount: json['rankedUserCount'] as int,
      entries: (json['entries'] as List)
          .map(
            (item) => FriendLeaderboardEntry.fromJson(
              Map<String, dynamic>.from(item as Map),
            ),
          )
          .toList(),
      currentUser: current == null
          ? null
          : FriendLeaderboardEntry.fromJson(
              Map<String, dynamic>.from(current as Map),
            ),
    );
  }
}
