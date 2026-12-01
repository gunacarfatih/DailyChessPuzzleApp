import '../../../core/localization/chess_theme_localizer.dart';
import '../../../l10n/generated/app_localizations.dart';

import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../models/profile_history_item.dart';

class ProfileHistoryCard extends StatelessWidget {
  final ProfileHistoryItem item;
  final VoidCallback onWatch;

  const ProfileHistoryCard({
    super.key,
    required this.item,
    required this.onWatch,
  });

  static const Color _gold = AppTheme.profileGoldColor;
  static const Color _green = AppTheme.successColor;
  static const Color _red = AppTheme.errorColor;
  static const Color _purple = AppTheme.bonusColor;

  static const Color _background = AppTheme.profileSurfaceColor;
  static const Color _tileBackground = AppTheme.profileTileColor;
  static const Color _border = AppTheme.profileBorderColor;

  static const Color _primaryText = AppTheme.textPrimaryColor;
  static const Color _secondaryText = AppTheme.textSecondaryColor;
  static const Color _mutedText = AppTheme.textMutedColor;

  // ---------------------------------------------------------
  // PUZZLE DIFFICULTY
  // ---------------------------------------------------------

  String _difficultyName(BuildContext context) {
    if (item.rating <= 1000) return AppLocalizations.of(context).difficultyEasy;
    if (item.rating <= 2000) {
      return AppLocalizations.of(context).difficultyMedium;
    }

    return AppLocalizations.of(context).difficultyHard;
  }

  Color get _difficultyColor {
    if (item.rating <= 1000) return _green;
    if (item.rating <= 2000) return _gold;

    return _red;
  }

  Color get _kindColor => item.isBonus ? _purple : _gold;

  String _kindName(BuildContext context) {
    if (item.isBonus) return AppLocalizations.of(context).bonusPuzzle;
    if (item.isDaily) return AppLocalizations.of(context).dailyPuzzle;

    return AppLocalizations.of(context).puzzle;
  }

  // ---------------------------------------------------------
  // BUILD
  // ---------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: AppTheme.spacingMd),
      decoration: BoxDecoration(
        color: _background,
        borderRadius: BorderRadius.circular(AppTheme.largeRadius),
        border: Border.all(
          color: item.isPerfect ? _green.withValues(alpha: 0.35) : _border,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.all(AppTheme.spacingLg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildHeader(),

                if (item.isPerfect) ...[
                  const SizedBox(height: AppTheme.spacingMd),

                  _buildPerfectIndicator(context),
                ],

                const SizedBox(height: AppTheme.spacingLg),

                _buildScoreAndXp(),

                const SizedBox(height: AppTheme.spacingLg),

                _buildSolutionDetails(context),

                if (item.themeList.isNotEmpty) ...[
                  const SizedBox(height: AppTheme.spacingLg),

                  _buildThemes(context),
                ],
              ],
            ),
          ),

          const Divider(height: 1, color: _border),

          _buildWatchButton(context),
        ],
      ),
    );
  }

  // ---------------------------------------------------------
  // HEADER
  // ---------------------------------------------------------

  Widget _buildHeader() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final textScale = MediaQuery.textScalerOf(context).scale(14) / 14;

        final compact = constraints.maxWidth < 280 || textScale > 1.3;

        return Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Container(
              width: compact ? 42 : 48,
              height: compact ? 42 : 48,
              decoration: BoxDecoration(
                color: _kindColor.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(AppTheme.mediumRadius),
              ),
              child: ExcludeSemantics(
                child: Icon(
                  item.isBonus
                      ? Icons.bolt_rounded
                      : Icons.calendar_month_rounded,
                  color: _kindColor,
                  size: compact ? 23 : 26,
                ),
              ),
            ),

            const SizedBox(width: AppTheme.spacingMd),

            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _kindName(context),
                    style: const TextStyle(
                      color: _primaryText,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),

                  const SizedBox(height: AppTheme.spacingXs),

                  Text(
                    _formatDate(item.submittedAtLocal),
                    style: const TextStyle(color: _mutedText, fontSize: 12),
                  ),

                  if (compact) ...[
                    const SizedBox(height: AppTheme.spacingSm),

                    _buildDifficultyInformation(context, compact: true),
                  ],
                ],
              ),
            ),

            if (!compact) ...[
              const SizedBox(width: AppTheme.spacingSm),

              _buildDifficultyInformation(context),
            ],
          ],
        );
      },
    );
  }

  Widget _buildDifficultyInformation(
    BuildContext context, {
    bool compact = false,
  }) {
    return Column(
      crossAxisAlignment: compact
          ? CrossAxisAlignment.start
          : CrossAxisAlignment.end,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: _difficultyColor.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(AppTheme.smallRadius),
          ),
          child: Text(
            _difficultyName(context),
            semanticsLabel: AppLocalizations.of(context)
                .difficultyValue(_difficultyName(context)),
            style: TextStyle(
              color: _difficultyColor,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),

        const SizedBox(height: AppTheme.spacingXs),

        Text(
          AppLocalizations.of(context).puzzleRatingValue(item.rating),
          semanticsLabel: AppLocalizations.of(context)
              .puzzleRatingValue(item.rating),
          style: const TextStyle(color: _mutedText, fontSize: 11),
        ),
      ],
    );
  }

  // ---------------------------------------------------------
  // PERFECT SOLUTION
  // ---------------------------------------------------------

  Widget _buildPerfectIndicator(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        const ExcludeSemantics(
          child: Icon(Icons.verified_rounded, color: _green, size: 17),
        ),

        const SizedBox(width: AppTheme.spacingSm),

        Expanded(
          child: Text(
            AppLocalizations.of(context).perfectSolution,
            style: const TextStyle(
              color: _green,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }

  // ---------------------------------------------------------
  // SCORE AND XP
  // ---------------------------------------------------------

  Widget _buildScoreAndXp() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final textScale = MediaQuery.textScalerOf(context).scale(14) / 14;

        final compact = constraints.maxWidth < 240 || textScale > 1.5;

        final scoreTile = _buildMetricTile(
          label: AppLocalizations.of(context).score,
          value: _formatNumber(item.displayScore),
          icon: Icons.stars_rounded,
          color: _gold,
        );

        final xpTile = _buildMetricTile(
          label: AppLocalizations.of(context).earnedXp,
          value: item.hasEarnedXp ? '+${_formatNumber(item.xp)}' : '0',
          icon: Icons.auto_awesome_rounded,
          color: item.hasEarnedXp ? _green : _mutedText,
        );

        if (compact) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              scoreTile,

              const SizedBox(height: AppTheme.spacingSm),

              xpTile,
            ],
          );
        }

        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: scoreTile),

            const SizedBox(width: AppTheme.spacingSm),

            Expanded(child: xpTile),
          ],
        );
      },
    );
  }

  Widget _buildMetricTile({
    required String label,
    required String value,
    required IconData icon,
    required Color color,
  }) {
    return Semantics(
      container: true,
      label: label,
      value: value,
      child: ExcludeSemantics(
        child: Container(
          padding: const EdgeInsets.all(AppTheme.spacingMd),
          decoration: BoxDecoration(
            color: _tileBackground,
            borderRadius: BorderRadius.circular(AppTheme.mediumRadius),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Icon(icon, color: color, size: 15),

                  const SizedBox(width: 6),

                  Expanded(
                    child: Text(
                      label,
                      style: const TextStyle(
                        color: _secondaryText,
                        fontSize: 11,
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: AppTheme.spacingSm),

              SizedBox(
                width: double.infinity,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    value,
                    style: TextStyle(
                      color: color,
                      fontSize: 25,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------
  // SOLUTION DETAILS
  // ---------------------------------------------------------

  Widget _buildSolutionDetails(BuildContext context) {
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      spacing: AppTheme.spacingMd,
      runSpacing: AppTheme.spacingMd,
      children: [
        _buildDetail(
          icon: Icons.timer_outlined,
          label: _formatDuration(item.seconds),
          color: _mutedText,
          semanticLabel: AppLocalizations.of(context)
              .solutionDurationValue(_formatDuration(item.seconds)),
        ),

        _buildDetail(
          icon: item.wrongMoves == 0
              ? Icons.check_circle_outline_rounded
              : Icons.cancel_outlined,
          label: AppLocalizations.of(context).wrongMoveCount(item.wrongMoves),
          color: item.wrongMoves == 0 ? _green : _red,
        ),

        _buildDetail(
          icon: Icons.lightbulb_outline_rounded,
          label: item.usedHint
              ? AppLocalizations.of(context).hintAvailable
              : AppLocalizations.of(context).hintUnavailable,
          color: item.usedHint ? _gold : _green,
          semanticLabel: item.usedHint
              ? AppLocalizations.of(context).hintUsed
              : AppLocalizations.of(context).hintUnavailable,
        ),
      ],
    );
  }

  Widget _buildDetail({
    required IconData icon,
    required String label,
    required Color color,
    String? semanticLabel,
  }) {
    return Semantics(
      label: semanticLabel ?? label,
      child: ExcludeSemantics(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Icon(icon, color: color, size: 17),

            const SizedBox(width: AppTheme.spacingXs),

            Flexible(
              child: Text(
                label,
                style: const TextStyle(color: _secondaryText, fontSize: 12),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------
  // PUZZLE THEMES
  // ---------------------------------------------------------

  Widget _buildThemes(BuildContext context) {
    final themes = item.themeList.toSet().toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          AppLocalizations.of(context).puzzleThemes,
          style: const TextStyle(color: _mutedText, fontSize: 11),
        ),

        const SizedBox(height: AppTheme.spacingSm),

        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: themes.map((theme) {
            return Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
              decoration: BoxDecoration(
                color: _tileBackground,
                borderRadius: BorderRadius.circular(AppTheme.smallRadius),
                border: Border.all(color: _border),
              ),
              child: Text(
                ChessThemeLocalizer.nameOf(AppLocalizations.of(context), theme),
                style: const TextStyle(color: _secondaryText, fontSize: 11),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  // ---------------------------------------------------------
  // WATCH BUTTON
  // ---------------------------------------------------------

  Widget _buildWatchButton(BuildContext context) {
    const borderRadius = BorderRadius.vertical(
      bottom: Radius.circular(AppTheme.largeRadius),
    );

    return Material(
      color: Colors.transparent,
      borderRadius: borderRadius,
      clipBehavior: Clip.antiAlias,
      child: Semantics(
        button: true,
        child: InkWell(
          onTap: onWatch,
          borderRadius: borderRadius,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: AppTheme.minimumTouchSize,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppTheme.spacingLg,
                vertical: AppTheme.spacingMd,
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  const ExcludeSemantics(
                    child: Icon(
                      Icons.play_circle_outline_rounded,
                      color: _gold,
                      size: 23,
                    ),
                  ),

                  const SizedBox(width: AppTheme.spacingMd),

                  Expanded(
                    child: Text(
                      AppLocalizations.of(context).watchSolutionAgain,
                      style: const TextStyle(
                        color: _gold,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),

                  const SizedBox(width: AppTheme.spacingSm),

                  const ExcludeSemantics(
                    child: Icon(
                      Icons.chevron_right_rounded,
                      color: _gold,
                      size: 22,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------
  // FORMATTING HELPERS
  // ---------------------------------------------------------

  String _formatDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');

    return '$day.$month.${date.year}';
  }

  String _formatNumber(int value) {
    return value.toString().replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (_) => '.',
    );
  }

  String _formatDuration(int seconds) {
    final safeSeconds = seconds < 0 ? 0 : seconds;

    if (safeSeconds < 60) {
      return '$safeSeconds sn';
    }

    final minutes = safeSeconds ~/ 60;
    final remainingSeconds = safeSeconds % 60;

    if (minutes < 60) {
      return remainingSeconds == 0
          ? '$minutes dk'
          : '$minutes dk $remainingSeconds sn';
    }

    final hours = minutes ~/ 60;
    final remainingMinutes = minutes % 60;

    return remainingMinutes == 0
        ? '$hours sa'
        : '$hours sa $remainingMinutes dk';
  }
}
