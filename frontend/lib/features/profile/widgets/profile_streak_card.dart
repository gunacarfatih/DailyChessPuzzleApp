import '../../../l10n/generated/app_localizations.dart';
import '../../../core/localization/app_formatters.dart';

import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';

import '../models/profile_summary.dart';

class ProfileStreakCard extends StatelessWidget {
  final ProfileSummary summary;

  const ProfileStreakCard({super.key, required this.summary});

  static const Color _gold = AppTheme.profileGoldColor;
  static const Color _orange = AppTheme.warningColor;
  static const Color _green = AppTheme.successColor;
  static const Color _background = AppTheme.profileSurfaceColor;
  static const Color _border = AppTheme.profileBorderColor;

  @override
  Widget build(BuildContext context) {
    final current = summary.currentStreak;
    final best = summary.bestStreak;
    final isActive = summary.hasActiveStreak;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: _background,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isActive ? _orange.withValues(alpha: 0.35) : _border,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHeader(context, isActive),

          const SizedBox(height: 20),

          Row(
            children: [
              Expanded(
                child: _buildStreakMetric(
                  context: context,
                  title: AppLocalizations.of(context).currentStreak,
                  days: current,
                  icon: Icons.local_fire_department_rounded,
                  color: isActive ? _orange : AppTheme.textMutedColor,
                ),
              ),

              const SizedBox(width: 12),

              Expanded(
                child: _buildStreakMetric(
                  context: context,
                  title: AppLocalizations.of(context).bestStreak,
                  days: best,
                  icon: Icons.emoji_events_rounded,
                  color: _gold,
                ),
              ),
            ],
          ),

          const SizedBox(height: 20),

          const Divider(color: _border, height: 1),

          const SizedBox(height: 18),

          Text(
            AppLocalizations.of(context).streakRewards,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 15,
              fontWeight: FontWeight.w700,
            ),
          ),

          const SizedBox(height: 12),

          _buildRewardCard(
            context: context,
            target: 7,
            rewardXp: 100,
            currentStreak: current,
            bestStreak: best,
          ),

          const SizedBox(height: 10),

          _buildRewardCard(
            context: context,
            target: 30,
            rewardXp: 500,
            currentStreak: current,
            bestStreak: best,
          ),

          const SizedBox(height: 16),

          _buildFooter(context),
        ],
      ),
    );
  }

  // ---------------------------------------------------------
  // HEADER
  // ---------------------------------------------------------

  Widget _buildHeader(BuildContext context, bool isActive) {
    final accent = isActive ? _orange : AppTheme.textMutedColor;

    return Row(
      children: [
        Container(
          width: 52,
          height: 52,
          decoration: BoxDecoration(
            color: accent.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Icon(
            Icons.local_fire_department_rounded,
            color: accent,
            size: 34,
          ),
        ),

        const SizedBox(width: 12),

        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                AppLocalizations.of(context).solutionStreak,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),

              const SizedBox(height: 5),

              Text(
                isActive
                    ? AppLocalizations.of(context).keepStreakGoing
                    : AppLocalizations.of(context).startNewStreak,
                style: const TextStyle(
                  color: AppTheme.textSecondaryColor,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),

        const SizedBox(width: 8),

        _buildStatusBadge(context, isActive),
      ],
    );
  }

  Widget _buildStatusBadge(BuildContext context, bool isActive) {
    final color = isActive ? _green : AppTheme.textMutedColor;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Text(
        isActive
            ? AppLocalizations.of(context).statusActive
            : AppLocalizations.of(context).statusInactive,
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  // ---------------------------------------------------------
  // STREAK METRICS
  // ---------------------------------------------------------

  Widget _buildStreakMetric({
    required BuildContext context,
    required String title,
    required int days,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 16),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.15)),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 24),

          const SizedBox(height: 10),

          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              AppFormatters.formatNumbersInText(
                AppLocalizations.of(context).streakDays(days),
                [days],
                Localizations.localeOf(context),
              ),
              style: TextStyle(
                color: color,
                fontSize: 24,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),

          const SizedBox(height: 6),

          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppTheme.textSecondaryColor,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------
  // REWARD CARD
  // ---------------------------------------------------------

  Widget _buildRewardCard({
    required BuildContext context,
    required int target,
    required int rewardXp,
    required int currentStreak,
    required int bestStreak,
  }) {
    final isUnlocked = bestStreak >= target;

    final completedDays = isUnlocked
        ? target
        : currentStreak.clamp(0, target).toInt();

    final remainingDays = target - completedDays;

    final progress = (completedDays / target).clamp(0.0, 1.0).toDouble();

    final accent = isUnlocked ? _green : _gold;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.profileTileColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isUnlocked ? _green.withValues(alpha: 0.25) : _border,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  isUnlocked
                      ? Icons.check_circle_rounded
                      : Icons.card_giftcard_rounded,
                  color: accent,
                  size: 23,
                ),
              ),

              const SizedBox(width: 10),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      AppFormatters.formatNumbersInText(
                        AppLocalizations.of(context).streakTarget(target),
                        [target],
                        Localizations.localeOf(context),
                      ),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),

                    const SizedBox(height: 5),

                    Text(
                      isUnlocked
                          ? AppLocalizations.of(context).rewardUnlocked
                          : AppFormatters.formatNumbersInText(
                              AppLocalizations.of(context)
                                  .streakRemainingDays(remainingDays),
                              [remainingDays],
                              Localizations.localeOf(context),
                            ),
                      style: TextStyle(
                        color: isUnlocked ? _green : AppTheme.textMutedColor,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(width: 8),

              Text(
                '+$rewardXp XP',
                style: const TextStyle(
                  color: _gold,
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),

          const SizedBox(height: 14),

          TweenAnimationBuilder<double>(
            tween: Tween<double>(begin: 0, end: progress),
            duration: MediaQuery.disableAnimationsOf(context)
                ? Duration.zero
                : AppTheme.progressAnimation,
            curve: Curves.easeOutCubic,
            builder: (context, value, child) {
              return ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: value,
                  minHeight: 7,
                  color: accent,
                  backgroundColor: Colors.white12,
                  semanticsLabel: AppFormatters.formatNumbersInText(
                    AppLocalizations.of(context).streakRewardTarget(target),
                    [target],
                    Localizations.localeOf(context),
                  ),
                  semanticsValue: AppFormatters.formatNumbersInText(
                    AppLocalizations.of(context)
                        .streakRewardProgress(completedDays, target),
                    [completedDays, target],
                    Localizations.localeOf(context),
                  ),
                ),
              );
            },
          ),

          const SizedBox(height: 8),

          Row(
            children: [
              Expanded(
                child: Text(
                  AppFormatters.formatNumbersInText(
                    AppLocalizations.of(context)
                        .streakRewardProgress(completedDays, target),
                    [completedDays, target],
                    Localizations.localeOf(context),
                  ),
                  style: const TextStyle(
                    color: AppTheme.textMutedColor,
                    fontSize: 11,
                  ),
                ),
              ),

              const SizedBox(width: 8),

              Text(
                AppFormatters.percent(
                  progress,
                  Localizations.localeOf(context),
                ),
                style: TextStyle(
                  color: accent,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------
  // FOOTER
  // ---------------------------------------------------------

  Widget _buildFooter(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(
          Icons.info_outline_rounded,
          color: AppTheme.textMutedColor,
          size: 16,
        ),

        const SizedBox(width: 8),

        Expanded(
          child: Text(
            AppLocalizations.of(context).streakRewardsDescription,
            style: const TextStyle(
              color: AppTheme.textMutedColor,
              fontSize: 11,
              height: 1.5,
            ),
          ),
        ),
      ],
    );
  }
}
