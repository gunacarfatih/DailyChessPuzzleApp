import '../../../l10n/generated/app_localizations.dart';
import '../../../core/localization/app_formatters.dart';

import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../models/profile_summary.dart';

class ProfileAchievementSummaryCard extends StatelessWidget {
  final ProfileSummary summary;
  final VoidCallback onTap;

  const ProfileAchievementSummaryCard({
    super.key,
    required this.summary,
    required this.onTap,
  });

  static const Color _gold = AppTheme.profileGoldColor;
  static const Color _background = AppTheme.profileSurfaceColor;
  static const Color _border = AppTheme.profileBorderColor;
  static const Color _primaryText = AppTheme.textPrimaryColor;
  static const Color _secondaryText = AppTheme.textSecondaryColor;

  @override
  Widget build(BuildContext context) {
    final unlocked = summary.unlockedAchievementCount;
    final total = summary.achievementCount;
    final progress = summary.achievementProgress;
    final percentage = summary.achievementPercentage;

    final borderRadius = BorderRadius.circular(AppTheme.largeRadius);

    return Material(
      color: _background,
      borderRadius: borderRadius,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        borderRadius: borderRadius,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(AppTheme.spacingLg),
          decoration: BoxDecoration(
            borderRadius: borderRadius,
            border: Border.all(color: _gold.withValues(alpha: 0.35)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeader(
                context,
                unlocked: unlocked,
                total: total,
                percentage: percentage,
              ),

              const SizedBox(height: AppTheme.spacingLg),

              _buildProgress(
                context,
                progress: progress,
                percentage: percentage,
              ),

              const SizedBox(height: AppTheme.spacingMd),

              _buildNavigationRow(context),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(
    BuildContext context, {
    required int unlocked,
    required int total,
    required int percentage,
  }) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final textScale = MediaQuery.textScalerOf(context).scale(14) / 14;

        final compact = constraints.maxWidth < 260 || textScale > 1.3;

        return Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            _buildAchievementIcon(compact: compact),

            const SizedBox(width: AppTheme.spacingMd),

            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    AppLocalizations.of(context).achievements,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: _primaryText,
                    ),
                  ),

                  const SizedBox(height: AppTheme.spacingXs),

                  Text(
                    AppFormatters.formatNumbersInText(
                      AppLocalizations.of(context)
                          .achievementUnlockedCount(unlocked, total),
                      [unlocked, total],
                      Localizations.localeOf(context),
                    ),
                    style: const TextStyle(color: _secondaryText, fontSize: 12),
                  ),

                  if (compact) ...[
                    const SizedBox(height: AppTheme.spacingSm),

                    _buildPercentage(context, percentage),
                  ],
                ],
              ),
            ),

            if (!compact) ...[
              const SizedBox(width: AppTheme.spacingSm),

              _buildPercentage(context, percentage),
            ],
          ],
        );
      },
    );
  }

  Widget _buildAchievementIcon({bool compact = false}) {
    return Container(
      width: compact ? 44 : 52,
      height: compact ? 44 : 52,
      decoration: BoxDecoration(
        color: _gold.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(AppTheme.mediumRadius),
      ),
      child: ExcludeSemantics(
        child: Icon(
          Icons.emoji_events_rounded,
          color: _gold,
          size: compact ? 25 : 30,
        ),
      ),
    );
  }

  Widget _buildPercentage(BuildContext context, int percentage) {
    return Text(
      AppFormatters.percentValue(percentage, Localizations.localeOf(context)),
      semanticsLabel: AppFormatters.percentValue(
        percentage,
        Localizations.localeOf(context),
      ),
      style: const TextStyle(
        color: _gold,
        fontSize: 18,
        fontWeight: FontWeight.w800,
      ),
    );
  }

  Widget _buildProgress(
    BuildContext context, {
    required double progress,
    required int percentage,
  }) {
    final disableAnimations = MediaQuery.disableAnimationsOf(context);

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(
        begin: disableAnimations ? progress : 0.0,
        end: progress,
      ),
      duration: disableAnimations ? Duration.zero : AppTheme.progressAnimation,
      curve: Curves.easeOutCubic,
      builder: (context, value, child) {
        return ClipRRect(
          borderRadius: BorderRadius.circular(AppTheme.smallRadius),
          child: LinearProgressIndicator(
            value: disableAnimations ? progress : value,
            minHeight: 8,
            color: _gold,
            backgroundColor: _border,
            semanticsLabel: AppLocalizations.of(context).achievementProgress,
            semanticsValue: AppFormatters.percentValue(
              percentage,
              Localizations.localeOf(context),
            ),
          ),
        );
      },
    );
  }

  Widget _buildNavigationRow(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Text(
            AppLocalizations.of(context).allAchievements,
            style: const TextStyle(
              color: _gold,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),

        const SizedBox(width: AppTheme.spacingSm),

        const ExcludeSemantics(
          child: Icon(Icons.arrow_forward_ios_rounded, color: _gold, size: 14),
        ),
      ],
    );
  }
}
