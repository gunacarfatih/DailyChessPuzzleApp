import 'profile_section.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../core/localization/app_formatters.dart';

import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';

import '../models/profile_summary.dart';

class ProfileStatisticsCard extends StatelessWidget {
  final ProfileSummary summary;
  final double? totalScore;
  final int? globalRank;

  const ProfileStatisticsCard({
    super.key,
    required this.summary,
    required this.totalScore,
    required this.globalRank,
  });

  static const Color _gold = AppTheme.profileGoldColor;
  static const Color _green = AppTheme.successColor;
  static const Color _blue = AppTheme.infoColor;
  static const Color _red = AppTheme.errorColor;
  static const Color _purple = AppTheme.bonusColor;

  static const Color _tileBackground = AppTheme.profileTileColor;
  static const Color _border = AppTheme.profileBorderColor;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildGeneralPerformance(context),

        const SizedBox(height: 12),

        _buildPuzzleStatistics(context),

        const SizedBox(height: 12),

        _buildSolutionQuality(context),

        const SizedBox(height: 12),

        _buildSolutionPerformance(context),
      ],
    );
  }

  // ---------------------------------------------------------
  // GENERAL PERFORMANCE
  // ---------------------------------------------------------

  Widget _buildGeneralPerformance(BuildContext context) {
    final scoreText = totalScore == null
        ? '—'
        : _formatNumber(context, totalScore!.round());

    final rankText = globalRank == null || globalRank! <= 0
        ? '—'
        : '#${_formatNumber(context, globalRank!)}';

    return _buildSection(
      title: AppLocalizations.of(context).generalPerformance,
      icon: Icons.emoji_events_rounded,
      highlighted: false,
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final compact =
                constraints.maxWidth < 260 ||
                MediaQuery.textScalerOf(context).scale(13) >= 19.5;

            final first = _buildMetricTile(
              label: AppLocalizations.of(context).totalScore,
              value: scoreText,
              icon: Icons.stars_rounded,
              color: _gold,
            );
            final second = _buildMetricTile(
              label: AppLocalizations.of(context).globalRanking,
              value: rankText,
              icon: Icons.leaderboard_rounded,
              color: _gold,
            );

            if (compact) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [first, const SizedBox(height: 12), second],
              );
            }

            return Row(
              children: [
                Expanded(child: first),
                const SizedBox(width: 12),
                Expanded(child: second),
              ],
            );
          },
        ),
      ],
    );
  }

  // ---------------------------------------------------------
  // PUZZLE STATISTICS
  // ---------------------------------------------------------

  Widget _buildPuzzleStatistics(BuildContext context) {
    return _buildSection(
      title: AppLocalizations.of(context).puzzleStatistics,
      icon: Icons.extension_rounded,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: _tileBackground,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Column(
            children: [
              Text(
                _formatNumber(context, summary.solved),
                style: const TextStyle(
                  color: _gold,
                  fontSize: 32,
                  fontWeight: FontWeight.w800,
                ),
              ),

              const SizedBox(height: 6),

              Text(
                AppLocalizations.of(context).totalSolvedPuzzles,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AppTheme.textSecondaryColor,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 12),

        LayoutBuilder(
          builder: (context, constraints) {
            final compact =
                constraints.maxWidth < 260 ||
                MediaQuery.textScalerOf(context).scale(13) >= 19.5;

            final first = _buildMetricTile(
              label: AppLocalizations.of(context).dailyPuzzle,
              value: _formatNumber(context, summary.dailySolved),
              icon: Icons.calendar_month_rounded,
              color: _gold,
            );
            final second = _buildMetricTile(
              label: AppLocalizations.of(context).bonusPuzzle,
              value: _formatNumber(context, summary.bonusSolved),
              icon: Icons.bolt_rounded,
              color: _purple,
            );

            if (compact) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [first, const SizedBox(height: 12), second],
              );
            }

            return Row(
              children: [
                Expanded(child: first),
                const SizedBox(width: 12),
                Expanded(child: second),
              ],
            );
          },
        ),

        const SizedBox(height: 18),

        _buildPuzzleDistribution(context),
      ],
    );
  }

  Widget _buildPuzzleDistribution(BuildContext context) {
    final daily = summary.dailySolved;
    final bonus = summary.bonusSolved;
    final total = daily + bonus;

    final dailyRatio = _ratio(daily, total);

    final dailyPercentage = (dailyRatio * 100).round();

    final bonusPercentage = total > 0 ? 100 - dailyPercentage : 0;

    return Column(
      children: [
        TweenAnimationBuilder<double>(
          tween: Tween<double>(begin: 0, end: dailyRatio),
          duration: MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : AppTheme.progressAnimation,
          curve: Curves.easeOutCubic,
          builder: (context, value, child) {
            return Semantics(
              label: AppLocalizations.of(context).puzzleDistribution,
              value:
                  "${AppLocalizations.of(context).dailyPercentage(AppFormatters.percentValue(dailyPercentage, Localizations.localeOf(context)))}, ${AppLocalizations.of(context).bonusPercentage(AppFormatters.percentValue(bonusPercentage, Localizations.localeOf(context)))}",
              child: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final width = constraints.maxWidth;

                    return Container(
                      height: 9,
                      color: total > 0 ? _purple : _border,
                      alignment: Alignment.centerLeft,
                      child: SizedBox(
                        width: width * value,
                        height: 9,
                        child: const ColoredBox(color: _gold),
                      ),
                    );
                  },
                ),
              ),
            );
          },
        ),

        const SizedBox(height: 10),

        Row(
          children: [
            Expanded(
              child: _buildLegendItem(
                label: AppLocalizations.of(context).dailyPercentage(
                  AppFormatters.percentValue(
                    dailyPercentage,
                    Localizations.localeOf(context),
                  ),
                ),
                color: _gold,
              ),
            ),

            Expanded(
              child: Align(
                alignment: Alignment.centerRight,
                child: _buildLegendItem(
                  label: AppLocalizations.of(context).bonusPercentage(
                    AppFormatters.percentValue(
                      bonusPercentage,
                      Localizations.localeOf(context),
                    ),
                  ),
                  color: _purple,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildLegendItem({required String label, required Color color}) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),

        const SizedBox(width: 6),

        Flexible(
          child: Text(
            label,
            style: const TextStyle(
              color: AppTheme.textSecondaryColor,
              fontSize: 11,
            ),
          ),
        ),
      ],
    );
  }

  // ---------------------------------------------------------
  // SOLUTION QUALITY
  // ---------------------------------------------------------

  Widget _buildSolutionQuality(BuildContext context) {
    final total = summary.solved;

    return _buildSection(
      title: AppLocalizations.of(context).solutionQuality,
      icon: Icons.track_changes_rounded,
      children: [
        _buildQualityMetric(
          context: context,
          label: AppLocalizations.of(context).perfectSolution,
          value: summary.perfect,
          total: total,
          icon: Icons.verified_rounded,
          color: _gold,
        ),

        const SizedBox(height: 18),

        _buildQualityMetric(
          context: context,
          label: AppLocalizations.of(context).noWrongSolution,
          value: summary.noWrong,
          total: total,
          icon: Icons.check_circle_outline_rounded,
          color: _green,
        ),

        const SizedBox(height: 18),

        _buildQualityMetric(
          context: context,
          label: AppLocalizations.of(context).noHintSolution,
          value: summary.noHint,
          total: total,
          icon: Icons.lightbulb_outline_rounded,
          color: _blue,
        ),

        const SizedBox(height: 18),

        _buildQualityMetric(
          context: context,
          label: AppLocalizations.of(context).hardPuzzleSolution,
          value: summary.hardSolved,
          total: total,
          icon: Icons.psychology_rounded,
          color: _red,
        ),

        const SizedBox(height: 16),

        Text(
          AppLocalizations.of(context).solutionQualityDescription,
          style: const TextStyle(
            color: AppTheme.textMutedColor,
            fontSize: 11,
            height: 1.5,
          ),
        ),
      ],
    );
  }

  Widget _buildQualityMetric({
    required BuildContext context,
    required String label,
    required int value,
    required int total,
    required IconData icon,
    required Color color,
  }) {
    final progress = _ratio(value, total);
    final percentage = (progress * 100).round();

    return Column(
      children: [
        Row(
          children: [
            Icon(icon, color: color, size: 20),

            const SizedBox(width: 8),

            Expanded(
              child: Text(
                label,
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),

            const SizedBox(width: 8),

            Text(
              '${_formatNumber(context, value)} / '
              '${_formatNumber(context, total)}',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),

        const SizedBox(height: 10),

        TweenAnimationBuilder<double>(
          tween: Tween<double>(begin: 0, end: progress),
          duration: MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : AppTheme.progressAnimation,
          curve: Curves.easeOutCubic,
          builder: (context, animatedValue, child) {
            return ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: animatedValue,
                minHeight: 7,
                color: color,
                backgroundColor: Colors.white12,
                semanticsLabel: label,
                semanticsValue: AppFormatters.percentValue(
                  percentage,
                  Localizations.localeOf(context),
                ),
              ),
            );
          },
        ),

        const SizedBox(height: 6),

        Align(
          alignment: Alignment.centerRight,
          child: Text(
            AppFormatters.percentValue(
              percentage,
              Localizations.localeOf(context),
            ),
            style: TextStyle(
              color: color,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }

  // ---------------------------------------------------------
  // SOLUTION PERFORMANCE
  // ---------------------------------------------------------

  Widget _buildSolutionPerformance(BuildContext context) {
    final hasSolutions = summary.solved > 0;

    final duration = hasSolutions
        ? _formatDuration(context, summary.averageSeconds)
        : '—';

    final wrongMoves = hasSolutions
        ? AppFormatters.decimal(
            summary.averageWrongMoves,
            Localizations.localeOf(context),
            decimalDigits: 1,
          )
        : '—';

    return _buildSection(
      title: AppLocalizations.of(context).solutionPerformance,
      icon: Icons.speed_rounded,
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final compact =
                constraints.maxWidth < 260 ||
                MediaQuery.textScalerOf(context).scale(13) >= 19.5;

            final first = _buildMetricTile(
              label: AppLocalizations.of(context).averageSolutionTime,
              value: duration,
              icon: Icons.timer_outlined,
              color: _gold,
            );
            final second = _buildMetricTile(
              label: AppLocalizations.of(context).averageWrongMoves,
              value: wrongMoves,
              icon: Icons.cancel_outlined,
              color: _red,
            );

            if (compact) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [first, const SizedBox(height: 12), second],
              );
            }

            return Row(
              children: [
                Expanded(child: first),
                const SizedBox(width: 12),
                Expanded(child: second),
              ],
            );
          },
        ),

        if (!hasSolutions) ...[
          const SizedBox(height: 12),

          Text(
            AppLocalizations.of(context).emptyPerformanceDescription,
            style: const TextStyle(
              color: AppTheme.textMutedColor,
              fontSize: 11,
              height: 1.5,
            ),
          ),
        ],
      ],
    );
  }

  // ---------------------------------------------------------
  // SHARED SECTION
  // ---------------------------------------------------------

  Widget _buildSection({
    required String title,
    required IconData icon,
    required List<Widget> children,
    bool highlighted = false,
  }) {
    return ProfileSection(
      key: PageStorageKey(title),
      initiallyExpanded: highlighted,
      icon: icon,
      title: Text(title),
      children: children,
    );
  }

  // ---------------------------------------------------------
  // SHARED METRIC TILE
  // ---------------------------------------------------------

  Widget _buildMetricTile({
    required String label,
    required String value,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _tileBackground,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 24),

          const SizedBox(height: 12),

          SizedBox(
            width: double.infinity,
            child: Text(
              value,
              style: TextStyle(
                color: color,
                fontSize: 24,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),

          const SizedBox(height: 6),

          Text(
            label,
            style: const TextStyle(
              color: AppTheme.textSecondaryColor,
              fontSize: 11,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------
  // FORMATTING HELPERS
  // ---------------------------------------------------------

  double _ratio(int value, int total) {
    if (total <= 0) return 0.0;

    return (value / total).clamp(0.0, 1.0).toDouble();
  }

  String _formatNumber(BuildContext context, int value) {
    return AppFormatters.integer(value, Localizations.localeOf(context));
  }

  String _formatDuration(BuildContext context, int seconds) =>
      AppFormatters.duration(seconds, Localizations.localeOf(context));
}
