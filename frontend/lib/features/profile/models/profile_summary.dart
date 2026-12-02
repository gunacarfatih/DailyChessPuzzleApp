import 'profile_achievement.dart';

class ProfileSummary {
  final int xp;
  final int level;
  final String rank;

  final int currentStreak;
  final int bestStreak;

  final int solved;
  final int dailySolved;
  final int bonusSolved;

  final int perfect;
  final int noHint;
  final int noWrong;
  final int hardSolved;

  final int averageSeconds;
  final double averageWrongMoves;

  final double levelProgress;

  final List<ProfileAchievement> achievements;
  final int achievementCount;

  ProfileSummary({
    required this.xp,
    required this.level,
    required this.rank,
    required this.currentStreak,
    required this.bestStreak,
    required this.solved,
    required this.dailySolved,
    required this.bonusSolved,
    required this.perfect,
    required this.noHint,
    required this.noWrong,
    required this.hardSolved,
    required this.averageSeconds,
    required this.averageWrongMoves,
    required this.levelProgress,
    required List<ProfileAchievement> achievements,
    required this.achievementCount,
  }) : achievements = List.unmodifiable(achievements);

  factory ProfileSummary.fromJson(Map<String, dynamic> json) {
    return ProfileSummary(
      xp: (json['xp'] as num).toInt(),
      level: (json['level'] as num).toInt(),
      rank: json['rank'] as String,

      currentStreak: (json['currentStreak'] as num).toInt(),
      bestStreak: (json['bestStreak'] as num).toInt(),

      solved: (json['solved'] as num).toInt(),
      dailySolved: (json['dailySolved'] as num).toInt(),
      bonusSolved: (json['bonusSolved'] as num).toInt(),

      perfect: (json['perfect'] as num).toInt(),
      noHint: (json['noHint'] as num).toInt(),
      noWrong: (json['noWrong'] as num).toInt(),
      hardSolved: (json['hardSolved'] as num).toInt(),

      averageSeconds: (json['averageSeconds'] as num).toInt(),
      averageWrongMoves: (json['averageWrongMoves'] as num).toDouble(),

      levelProgress: (json['levelProgress'] as num).toDouble(),

      achievements: (json['achievements'] as List)
          .map(
            (item) => ProfileAchievement.fromJson(
              Map<String, dynamic>.from(item as Map),
            ),
          )
          .toList(),

      achievementCount: (json['achievementCount'] as num).toInt(),
    );
  }

  int get unlockedAchievementCount {
    return achievements.where((achievement) => achievement.unlocked).length;
  }

  double get achievementProgress {
    if (achievementCount <= 0) return 0.0;

    return (unlockedAchievementCount / achievementCount)
        .clamp(0.0, 1.0)
        .toDouble();
  }

  int get achievementPercentage {
    return (achievementProgress * 100).round();
  }

  double get levelProgressRatio {
    return levelProgress.clamp(0.0, 1.0).toDouble();
  }

  int get levelProgressPercentage {
    return (levelProgressRatio * 100).round();
  }

  bool get hasActiveStreak => currentStreak > 0;
}
