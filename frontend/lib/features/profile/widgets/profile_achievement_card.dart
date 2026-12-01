import '../localization/achievement_localizer.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../core/localization/app_formatters.dart';

import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../models/profile_achievement.dart';

class ProfileAchievementCard extends StatelessWidget {
  final ProfileAchievement achievement;

  const ProfileAchievementCard({super.key, required this.achievement});

  static const Color _gold = AppTheme.profileGoldColor;
  static const Color _background = AppTheme.profileSurfaceColor;
  static const Color _border = AppTheme.profileBorderColor;
  static const Color _muted = AppTheme.textMutedColor;
  static const Color _secondaryText = AppTheme.textSecondaryColor;

  IconData get _achievementIcon {
    final id = achievement.id.toLowerCase();

    if (id == 'first_solve') {
      return Icons.flag_rounded;
    }

    if (id.startsWith('daily_')) {
      return Icons.calendar_month_rounded;
    }

    if (id.startsWith('streak_')) {
      return Icons.local_fire_department_rounded;
    }

    if (id.startsWith('bonus_')) {
      return Icons.bolt_rounded;
    }

    if (id.startsWith('perfect_')) {
      return Icons.verified_rounded;
    }

    if (id.startsWith('solves_')) {
      return Icons.extension_rounded;
    }

    if (id.startsWith('xp_')) {
      return Icons.stars_rounded;
    }

    if (id.startsWith('hard_')) {
      return Icons.psychology_rounded;
    }

    if (id.startsWith('no_hint_')) {
      return Icons.lightbulb_outline;
    }

    if (id.startsWith('no_wrong_')) {
      return Icons.gps_fixed_rounded;
    }

    if (id.startsWith('mixed_')) {
      return Icons.auto_awesome_rounded;
    }

    return Icons.workspace_premium_rounded;
  }

  String _formatDate(BuildContext context, DateTime date) {
    return AppFormatters.date(date, Localizations.localeOf(context));
  }

  String _formatNumber(BuildContext context, int value) {
    return AppFormatters.integer(value, Localizations.localeOf(context));
  }

  @override
  Widget build(BuildContext context) {
    final unlocked = achievement.unlocked;

    final accentColor = unlocked ? _gold : _muted;

    return Container(
      margin: const EdgeInsets.only(bottom: AppTheme.spacingMd),
      padding: const EdgeInsets.all(AppTheme.spacingLg),
      decoration: BoxDecoration(
        color: _background,
        borderRadius: BorderRadius.circular(AppTheme.largeRadius),
        border: Border.all(
          color: unlocked ? _gold.withValues(alpha: 0.45) : _border,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHeader(context, accentColor),

          const SizedBox(height: AppTheme.spacingLg),

          _buildProgress(context, accentColor),

          if (unlocked) ...[
            const SizedBox(height: AppTheme.spacingMd),

            _buildUnlockedInformation(context),
          ],
        ],
      ),
    );
  }

  Widget _buildHeader(BuildContext context, Color accentColor) {
    final unlocked = achievement.unlocked;

    return LayoutBuilder(
      builder: (context, constraints) {
        final textScale = MediaQuery.textScalerOf(context).scale(14) / 14;

        final compact = constraints.maxWidth < 240 || textScale > 1.5;

        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: compact ? 42 : 52,
              height: compact ? 42 : 52,
              decoration: BoxDecoration(
                color: accentColor.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(AppTheme.mediumRadius),
                border: Border.all(color: accentColor.withValues(alpha: 0.25)),
              ),
              child: Icon(
                _achievementIcon,
                color: accentColor,
                size: compact ? 23 : 28,
              ),
            ),

            const SizedBox(width: AppTheme.spacingMd),

            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    AchievementLocalizer.title(
                      AppLocalizations.of(context),
                      achievement,
                    ),
                    style: TextStyle(
                      color: unlocked
                          ? const Color(0xFFE8C85A)
                          : _secondaryText,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),

                  const SizedBox(height: 5),

                  Text(
                    AchievementLocalizer.description(
                      AppLocalizations.of(context),
                      achievement,
                    ),
                    style: const TextStyle(
                      color: _secondaryText,
                      fontSize: 12,
                      height: 1.5,
                    ),
                  ),

                  if (compact) ...[
                    const SizedBox(height: AppTheme.spacingSm),

                    _buildStatusIcon(context, accentColor),
                  ],
                ],
              ),
            ),

            if (!compact) ...[
              const SizedBox(width: 10),

              _buildStatusIcon(context, accentColor),
            ],
          ],
        );
      },
    );
  }

  Widget _buildStatusIcon(BuildContext context, Color accentColor) {
    final unlocked = achievement.unlocked;

    return Icon(
      unlocked ? Icons.check_circle_rounded : Icons.lock_outline_rounded,
      color: accentColor,
      size: 22,
      semanticLabel: unlocked
          ? AppLocalizations.of(context).filterUnlocked
          : AppLocalizations.of(context).filterLocked,
    );
  }

  Widget _buildProgress(BuildContext context, Color accentColor) {
    final progress = achievement.progressRatio;
    final percentage = achievement.progressPercentage;

    final disableAnimations = MediaQuery.disableAnimationsOf(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TweenAnimationBuilder<double>(
          tween: Tween<double>(
            begin: disableAnimations ? progress : 0.0,
            end: progress,
          ),
          duration: disableAnimations
              ? Duration.zero
              : AppTheme.progressAnimation,
          curve: Curves.easeOutCubic,
          builder: (context, value, child) {
            return ClipRRect(
              borderRadius: BorderRadius.circular(AppTheme.smallRadius),
              child: LinearProgressIndicator(
                value: disableAnimations ? progress : value,
                minHeight: 7,
                backgroundColor: _border,
                valueColor: AlwaysStoppedAnimation<Color>(accentColor),
                semanticsLabel: AppLocalizations.of(context)
                    .achievementProgress,
                semanticsValue: AppFormatters.percentValue(
                  percentage,
                  Localizations.localeOf(context),
                ),
              ),
            );
          },
        ),

        const SizedBox(height: AppTheme.spacingSm),

        LayoutBuilder(
          builder: (context, constraints) {
            return SizedBox(
              width: constraints.maxWidth,
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: AppTheme.spacingMd,
                runSpacing: AppTheme.spacingXs,
                children: [
                  Text(
                    '${_formatNumber(context, achievement.progress)}'
                    ' / '
                    '${_formatNumber(context, achievement.goal)}',
                    style: const TextStyle(color: _secondaryText, fontSize: 12),
                  ),

                  Text(
                    AppFormatters.percentValue(
                      percentage,
                      Localizations.localeOf(context),
                    ),
                    style: TextStyle(
                      color: accentColor,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildUnlockedInformation(BuildContext context) {
    final unlockedAt = achievement.unlockedAtUtc;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          unlockedAt == null
              ? Icons.verified_outlined
              : Icons.calendar_today_outlined,
          color: _gold,
          size: 14,
        ),

        const SizedBox(width: 7),

        Expanded(
          child: Text(
            unlockedAt == null
                ? AppLocalizations.of(context).achievementUnlocked
                : AppLocalizations.of(context)
                      .achievementUnlockedOn(_formatDate(context, unlockedAt)),
            style: const TextStyle(
              color: AppTheme.secondaryColor,
              fontSize: 11,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }
}
