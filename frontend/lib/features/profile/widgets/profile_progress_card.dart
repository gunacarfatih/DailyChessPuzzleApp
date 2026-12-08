import '../../../l10n/generated/app_localizations.dart';
import '../../../core/localization/app_formatters.dart';

import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../models/profile_summary.dart';

class ProfileProgressCard extends StatelessWidget {
  final ProfileSummary summary;

  final bool compact;
  final bool embedded;

  const ProfileProgressCard({
    super.key,
    required this.summary,
    this.compact = false,
    this.embedded = false,
  });

  static const Color _gold = AppTheme.profileGoldColor;
  static const Color _background = AppTheme.profileSurfaceColor;
  static const Color _border = AppTheme.profileBorderColor;
  static const Color _primaryText = AppTheme.textPrimaryColor;
  static const Color _secondaryText = AppTheme.textSecondaryColor;
  static const Color _mutedText = AppTheme.textMutedColor;

  static const Map<String, _RankStyle> _rankStyles = {
    'bronze': _RankStyle(color: Color(0xFFCD8C52), icon: Icons.shield_outlined),
    'silver': _RankStyle(
      color: Color(0xFFC0C0C0),
      icon: Icons.verified_user_outlined,
    ),
    'gold': _RankStyle(color: _gold, icon: Icons.military_tech),
    'platinum': _RankStyle(
      color: Color(0xFF8DD8D3),
      icon: Icons.workspace_premium,
    ),
    'diamond': _RankStyle(
      color: Color(0xFF79C8FF),
      icon: Icons.diamond_outlined,
    ),
    'master': _RankStyle(color: Color(0xFFB794F6), icon: Icons.stars_rounded),
    'grandmaster': _RankStyle(
      color: Color(0xFFFF827D),
      icon: Icons.emoji_events_rounded,
    ),
    'legend': _RankStyle(color: Color(0xFFFFD166), icon: Icons.auto_awesome),
  };

  _RankStyle get _rankStyle {
    return _rankStyles[summary.rank.trim().toLowerCase()] ??
        const _RankStyle(color: _gold, icon: Icons.shield_outlined);
  }

  String _localizedRank(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return switch (summary.rank.trim().toLowerCase()) {
      'bronze' => l10n.rankBronze,
      'silver' => l10n.rankSilver,
      'gold' => l10n.rankGold,
      'platinum' => l10n.rankPlatinum,
      'diamond' => l10n.rankDiamond,
      'master' => l10n.rankMaster,
      'grandmaster' => l10n.rankGrandmaster,
      'legend' => l10n.rankLegend,
      _ => summary.rank,
    };
  }

  String _formatXp(BuildContext context, int value) {
    return AppFormatters.integer(value, Localizations.localeOf(context));
  }

  Widget buildRankBadge(BuildContext context) {
    final style = _rankStyle;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(style.icon, color: style.color, size: 18),
        const SizedBox(width: 5),
        Flexible(
          child: Text(
            _localizedRank(context),
            style: TextStyle(
              color: style.color,
              fontWeight: FontWeight.w700,
              fontSize: 13,
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final rankStyle = _rankStyle;
    if (embedded) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Divider(color: Colors.white24, height: 12),
          _buildLevelProgress(context),
        ],
      );
    }
    if (compact) {
      return Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: _background,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: rankStyle.color.withValues(alpha: 0.45)),
        ),
        child: Column(
          children: [
            Row(
              children: [
                Icon(rankStyle.icon, color: rankStyle.color, size: 20),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    _localizedRank(context),
                    style: TextStyle(
                      color: rankStyle.color,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Text(
                  '${_formatXp(context, summary.xp)} XP',
                  style: const TextStyle(
                    color: _gold,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            _buildLevelProgress(context),
          ],
        ),
      );
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppTheme.spacingLg),
      decoration: BoxDecoration(
        color: _background,
        borderRadius: BorderRadius.circular(AppTheme.largeRadius),
        border: Border.all(color: rankStyle.color.withValues(alpha: 0.45)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHeader(context, rankStyle),

          const SizedBox(height: AppTheme.spacingLg),

          const Divider(color: _border, height: 1),

          const SizedBox(height: AppTheme.spacingLg),

          _buildLevelProgress(context),
        ],
      ),
    );
  }

  Widget _buildHeader(BuildContext context, _RankStyle rankStyle) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final textScale = MediaQuery.textScalerOf(context).scale(14) / 14;

        final compact = constraints.maxWidth < 300 || textScale > 1.3;

        if (compact) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  _buildRankIcon(rankStyle, compact: true),

                  const SizedBox(width: AppTheme.spacingMd),

                  Expanded(child: _buildRankInformation(context, rankStyle)),
                ],
              ),

              const SizedBox(height: AppTheme.spacingLg),

              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(AppTheme.spacingMd),
                decoration: BoxDecoration(
                  color: AppTheme.profileTileColor,
                  borderRadius: BorderRadius.circular(AppTheme.mediumRadius),
                  border: Border.all(color: _border),
                ),
                child: _buildXpInformation(context, compact: true),
              ),
            ],
          );
        }

        return Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            _buildRankIcon(rankStyle),

            const SizedBox(width: AppTheme.spacingMd),

            Expanded(flex: 3, child: _buildRankInformation(context, rankStyle)),

            const SizedBox(width: AppTheme.spacingSm),

            Flexible(flex: 2, child: _buildXpInformation(context)),
          ],
        );
      },
    );
  }

  Widget _buildRankIcon(_RankStyle rankStyle, {bool compact = false}) {
    return Container(
      width: compact ? 52 : 60,
      height: compact ? 52 : 60,
      decoration: BoxDecoration(
        color: rankStyle.color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(AppTheme.largeRadius),
        border: Border.all(color: rankStyle.color.withValues(alpha: 0.35)),
      ),
      child: ExcludeSemantics(
        child: Icon(
          rankStyle.icon,
          color: rankStyle.color,
          size: compact ? 28 : 34,
        ),
      ),
    );
  }

  Widget _buildRankInformation(BuildContext context, _RankStyle rankStyle) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          AppLocalizations.of(context).playerRank,
          style: const TextStyle(
            color: _mutedText,
            fontSize: 10,
            fontWeight: FontWeight.w600,
            letterSpacing: 1,
          ),
        ),

        const SizedBox(height: AppTheme.spacingXs),

        Text(
          _localizedRank(context),
          style: TextStyle(
            color: rankStyle.color,
            fontSize: 18,
            fontWeight: FontWeight.w800,
          ),
        ),

        const SizedBox(height: AppTheme.spacingXs),

        Text(
          AppFormatters.formatNumbersInText(
            AppLocalizations.of(context).levelNumber(summary.level),
            [summary.level],
            Localizations.localeOf(context),
          ),
          style: const TextStyle(color: _secondaryText, fontSize: 13),
        ),
      ],
    );
  }

  Widget _buildXpInformation(BuildContext context, {bool compact = false}) {
    return Semantics(
      container: true,
      label: AppLocalizations.of(context).totalExperience,
      value: _formatXp(context, summary.xp),
      child: ExcludeSemantics(
        child: Column(
          crossAxisAlignment: compact
              ? CrossAxisAlignment.start
              : CrossAxisAlignment.end,
          children: [
            if (compact)
              Text(
                _formatXp(context, summary.xp),
                style: const TextStyle(
                  color: _gold,
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                ),
              )
            else
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  _formatXp(context, summary.xp),
                  style: const TextStyle(
                    color: _gold,
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),

            const SizedBox(height: AppTheme.spacingXs),

            Text(
              AppLocalizations.of(context).totalXp,
              textAlign: compact ? TextAlign.start : TextAlign.end,
              style: const TextStyle(color: _mutedText, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLevelProgress(BuildContext context) {
    final progressColor = embedded ? const Color(0xFFE5C76B) : _gold;
    final progress = summary.levelProgressRatio;
    final percentage = summary.levelProgressPercentage;

    final disableAnimations = MediaQuery.disableAnimationsOf(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: double.infinity,
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: AppTheme.spacingMd,
            runSpacing: AppTheme.spacingXs,
            children: [
              Text(
                AppFormatters.formatNumbersInText(
                  AppLocalizations.of(context).levelNumber(summary.level),
                  [summary.level],
                  Localizations.localeOf(context),
                ),
                style: const TextStyle(
                  color: _primaryText,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),

              if (embedded)
                Text(
                  '${_formatXp(context, summary.xp)} XP',
                  style: TextStyle(
                    color: progressColor,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              Text(
                AppFormatters.formatNumbersInText(
                  AppLocalizations.of(context).levelNumber(summary.level + 1),
                  [summary.level + 1],
                  Localizations.localeOf(context),
                ),
                style: const TextStyle(
                  color: _secondaryText,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: AppTheme.spacingMd),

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
                minHeight: embedded ? 8 : 10,
                backgroundColor: embedded ? const Color(0xFF15231B) : _border,
                valueColor: AlwaysStoppedAnimation<Color>(progressColor),
                semanticsLabel: AppLocalizations.of(context).levelProgress,
                semanticsValue: AppFormatters.percentValue(
                  percentage,
                  Localizations.localeOf(context),
                ),
              ),
            );
          },
        ),

        const SizedBox(height: AppTheme.spacingSm),

        SizedBox(
          width: double.infinity,
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: AppTheme.spacingMd,
            runSpacing: AppTheme.spacingXs,
            children: [
              Text(
                AppLocalizations.of(context).levelProgress,
                style: TextStyle(
                  color: embedded ? const Color(0xFFB7D7A8) : _mutedText,
                  fontSize: 12,
                ),
              ),

              Text(
                AppFormatters.percentValue(
                  percentage,
                  Localizations.localeOf(context),
                ),
                style: TextStyle(
                  color: progressColor,
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _RankStyle {
  final Color color;
  final IconData icon;

  const _RankStyle({required this.color, required this.icon});
}
