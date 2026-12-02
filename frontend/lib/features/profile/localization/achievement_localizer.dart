import '../../../l10n/generated/app_localizations.dart';
import '../models/profile_achievement.dart';

/// Resolves achievement translations using stable backend identifiers.
///
/// Unknown achievements fall back to the original API-provided texts.
class AchievementLocalizer {
  const AchievementLocalizer._();

  /// Returns the localized achievement title.
  static String title(AppLocalizations l10n, ProfileAchievement achievement) {
    return switch (achievement.id.trim().toLowerCase()) {
      'first_solve' => l10n.achievementFirstSolveTitle,

      'daily_10' => l10n.achievementDaily10Title,
      'daily_50' => l10n.achievementDaily50Title,
      'daily_100' => l10n.achievementDaily100Title,
      'daily_365' => l10n.achievementDaily365Title,

      'streak_3' => l10n.achievementStreak3Title,
      'streak_7' => l10n.achievementStreak7Title,
      'streak_14' => l10n.achievementStreak14Title,
      'streak_30' => l10n.achievementStreak30Title,
      'streak_60' => l10n.achievementStreak60Title,
      'streak_100' => l10n.achievementStreak100Title,

      'bonus_1' => l10n.achievementBonus1Title,
      'bonus_10' => l10n.achievementBonus10Title,
      'bonus_50' => l10n.achievementBonus50Title,

      'perfect_1' => l10n.achievementPerfect1Title,
      'perfect_10' => l10n.achievementPerfect10Title,
      'perfect_50' => l10n.achievementPerfect50Title,

      'solves_25' => l10n.achievementSolves25Title,
      'solves_250' => l10n.achievementSolves250Title,
      'solves_1000' => l10n.achievementSolves1000Title,

      'xp_500' => l10n.achievementXp500Title,
      'xp_2500' => l10n.achievementXp2500Title,
      'xp_10000' => l10n.achievementXp10000Title,
      'xp_50000' => l10n.achievementXp50000Title,

      'hard_1' => l10n.achievementHard1Title,
      'hard_10' => l10n.achievementHard10Title,
      'hard_50' => l10n.achievementHard50Title,

      'no_hint_25' => l10n.achievementNoHint25Title,
      'no_wrong_25' => l10n.achievementNoWrong25Title,

      'mixed_10' => l10n.achievementMixed10Title,

      _ => achievement.title,
    };
  }

  /// Returns the localized achievement description.
  static String description(
    AppLocalizations l10n,
    ProfileAchievement achievement,
  ) {
    return switch (achievement.id.trim().toLowerCase()) {
      'first_solve' => l10n.achievementFirstSolveDescription,

      'daily_10' => l10n.achievementDaily10Description,
      'daily_50' => l10n.achievementDaily50Description,
      'daily_100' => l10n.achievementDaily100Description,
      'daily_365' => l10n.achievementDaily365Description,

      'streak_3' => l10n.achievementStreak3Description,
      'streak_7' => l10n.achievementStreak7Description,
      'streak_14' => l10n.achievementStreak14Description,
      'streak_30' => l10n.achievementStreak30Description,
      'streak_60' => l10n.achievementStreak60Description,
      'streak_100' => l10n.achievementStreak100Description,

      'bonus_1' => l10n.achievementBonus1Description,
      'bonus_10' => l10n.achievementBonus10Description,
      'bonus_50' => l10n.achievementBonus50Description,

      'perfect_1' => l10n.achievementPerfect1Description,
      'perfect_10' => l10n.achievementPerfect10Description,
      'perfect_50' => l10n.achievementPerfect50Description,

      'solves_25' => l10n.achievementSolves25Description,
      'solves_250' => l10n.achievementSolves250Description,
      'solves_1000' => l10n.achievementSolves1000Description,

      'xp_500' => l10n.achievementXp500Description,
      'xp_2500' => l10n.achievementXp2500Description,
      'xp_10000' => l10n.achievementXp10000Description,
      'xp_50000' => l10n.achievementXp50000Description,

      'hard_1' => l10n.achievementHard1Description,
      'hard_10' => l10n.achievementHard10Description,
      'hard_50' => l10n.achievementHard50Description,

      'no_hint_25' => l10n.achievementNoHint25Description,
      'no_wrong_25' => l10n.achievementNoWrong25Description,

      'mixed_10' => l10n.achievementMixed10Description,

      _ => achievement.description,
    };
  }
}
