import '../widgets/profile_section.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../core/localization/api_error_localizer.dart';
import '../../../core/localization/app_formatters.dart';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_theme.dart';
import '../../../providers/profile_provider.dart';

import '../models/profile_achievement.dart';
import '../models/profile_summary.dart';
import '../widgets/profile_achievement_card.dart';
import '../widgets/profile_state_widgets.dart';

enum _AchievementFilter { all, unlocked, locked }

class ProfileAchievementsPage extends StatefulWidget {
  const ProfileAchievementsPage({super.key, this.embedded = false});
  final bool embedded;

  @override
  State<ProfileAchievementsPage> createState() =>
      _ProfileAchievementsPageState();
}

class _ProfileAchievementsPageState extends State<ProfileAchievementsPage> {
  static const Color _gold = AppTheme.profileGoldColor;
  static const Color _background = AppTheme.profileBackgroundColor;
  static const Color _surface = AppTheme.profileSurfaceColor;
  static const Color _border = AppTheme.profileBorderColor;

  static const Color _primaryText = AppTheme.textPrimaryColor;
  static const Color _secondaryText = AppTheme.textSecondaryColor;
  static const Color _mutedText = AppTheme.textMutedColor;

  static const double _maxContentWidth = 760;

  _AchievementFilter _filter = _AchievementFilter.all;

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;

      context.read<ProfileProvider>().loadSummary();
    });
  }

  Future<void> _refresh() async {
    if (!mounted) return;

    final provider = context.read<ProfileProvider>();

    if (provider.summaryLoading) return;

    await provider.refresh(forceRefresh: true);
  }

  List<ProfileAchievement> _filterAchievements(
    List<ProfileAchievement> achievements,
  ) {
    switch (_filter) {
      case _AchievementFilter.all:
        return achievements;

      case _AchievementFilter.unlocked:
        return achievements
            .where((achievement) => achievement.unlocked)
            .toList();

      case _AchievementFilter.locked:
        return achievements
            .where((achievement) => !achievement.unlocked)
            .toList();
    }
  }

  // ---------------------------------------------------------
  // RESPONSIVE LAYOUT
  // ---------------------------------------------------------

  EdgeInsets _contentPadding(BoxConstraints constraints) {
    final minimumPadding = constraints.maxWidth >= 600
        ? AppTheme.spacingXl
        : AppTheme.spacingLg;

    final extraSpace = constraints.maxWidth - _maxContentWidth;

    final horizontal = extraSpace > minimumPadding * 2
        ? extraSpace / 2
        : minimumPadding.toDouble();

    return EdgeInsets.fromLTRB(
      horizontal,
      AppTheme.spacingMd,
      horizontal,
      AppTheme.spacingXxl,
    );
  }

  // ---------------------------------------------------------
  // BUILD
  // ---------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ProfileProvider>();

    final summary = provider.summary;
    final loading = provider.summaryLoading;
    final errorFailure = provider.summaryError;
    final error = errorFailure == null
        ? null
        : ApiErrorLocalizer.message(AppLocalizations.of(context), errorFailure);

    final achievements = summary?.achievements ?? const <ProfileAchievement>[];

    final filteredAchievements = _filterAchievements(achievements);

    return Scaffold(
      backgroundColor: _background,
      appBar: widget.embedded
          ? null
          : AppBar(
              backgroundColor: _background,
              title: Text(
                AppLocalizations.of(context).achievements,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              actions: [
                IconButton(
                  constraints: const BoxConstraints(
                    minWidth: AppTheme.minimumTouchSize,
                    minHeight: AppTheme.minimumTouchSize,
                  ),
                  onPressed: loading ? null : _refresh,
                  icon: loading
                      ? SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            color: _gold,
                            strokeWidth: 2,
                            semanticsLabel: AppLocalizations.of(context)
                                .achievementsLoading,
                          ),
                        )
                      : const Icon(Icons.refresh),
                  tooltip: loading
                      ? AppLocalizations.of(context).loading
                      : AppLocalizations.of(context).refresh,
                ),

                const SizedBox(width: AppTheme.spacingSm),
              ],
            ),
      body: SafeArea(
        top: false,
        child: LayoutBuilder(
          builder: (context, constraints) {
            return RefreshIndicator(
              color: _gold,
              backgroundColor: _surface,
              onRefresh: _refresh,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: _contentPadding(constraints),
                children: [
                  if (summary == null) ...[
                    if (loading)
                      ProfileLoadingState(
                        title: AppLocalizations.of(context).achievementsLoading,
                      )
                    else
                      ProfileErrorState(
                        title: error == null
                            ? AppLocalizations.of(context).achievementsNotLoaded
                            : AppLocalizations.of(context)
                                  .achievementsLoadFailed,
                        message:
                            error ??
                            AppLocalizations.of(context)
                                .achievementsRetryDescription,
                        onRetry: _refresh,
                      ),
                  ] else ...[
                    if (loading || error != null) ...[
                      ProfileRefreshNotice(
                        isRefreshing: loading,
                        error: error,
                        refreshingMessage: AppLocalizations.of(context)
                            .achievementsRefreshing,
                        errorTitle: AppLocalizations.of(context)
                            .achievementsRefreshFailed,
                        onRetry: _refresh,
                      ),

                      const SizedBox(height: AppTheme.spacingMd),
                    ],

                    ProfileSection(
                      key: const PageStorageKey('achievement-summary'),
                      title: Text(
                        AppLocalizations.of(context).achievementCollection,
                      ),
                      icon: Icons.emoji_events_outlined,
                      children: [_buildSummaryCard(summary)],
                    ),

                    const SizedBox(height: 12),

                    _buildFilters(achievements),

                    const SizedBox(height: 12),

                    ProfileSection(
                      key: const PageStorageKey('achievement-results'),
                      initiallyExpanded: false,
                      icon: Icons.military_tech_outlined,
                      title: _buildListHeader(filteredAchievements.length),
                      children: [
                        if (filteredAchievements.isEmpty)
                          _buildFilteredEmptyState()
                        else
                          ...filteredAchievements.map(
                            (achievement) => ProfileAchievementCard(
                              key: ValueKey(achievement.id),
                              achievement: achievement,
                            ),
                          ),
                      ],
                    ),
                  ],
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  // ---------------------------------------------------------
  // ACHIEVEMENT SUMMARY
  // ---------------------------------------------------------

  Widget _buildSummaryCard(ProfileSummary summary) {
    final unlocked = summary.unlockedAchievementCount;
    final total = summary.achievementCount;

    final remaining = (total - unlocked)
        .clamp(0, total < 0 ? 0 : total)
        .toInt();

    final progress = summary.achievementProgress;
    final percentage = summary.achievementPercentage;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppTheme.spacingLg),
      decoration: BoxDecoration(
        color: Color.alphaBlend(_gold.withValues(alpha: 0.035), _surface),
        borderRadius: BorderRadius.circular(AppTheme.largeRadius),
        border: Border.all(color: _gold.withValues(alpha: 0.45)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSummaryHeader(
            unlocked: unlocked,
            total: total,
            percentage: percentage,
          ),

          const SizedBox(height: AppTheme.spacingXl),

          _buildSummaryProgress(progress: progress, percentage: percentage),

          const SizedBox(height: AppTheme.spacingMd),

          Text(
            total <= 0
                ? AppLocalizations.of(context).noAchievementsYet
                : remaining == 0
                ? AppLocalizations.of(context).allAchievementsUnlocked
                : AppFormatters.formatNumbersInText(
                    AppLocalizations.of(context)
                        .remainingAchievements(remaining),
                    [remaining],
                    Localizations.localeOf(context),
                  ),
            style: const TextStyle(
              color: _secondaryText,
              fontSize: 12,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryHeader({
    required int unlocked,
    required int total,
    required int percentage,
  }) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final textScale = MediaQuery.textScalerOf(context).scale(14) / 14;

        final compact = constraints.maxWidth < 280 || textScale > 1.3;

        return Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            _buildSummaryIcon(compact: compact),

            const SizedBox(width: AppTheme.spacingMd),

            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    AppLocalizations.of(context).achievementCollection,
                    style: const TextStyle(
                      color: _mutedText,
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.8,
                    ),
                  ),

                  const SizedBox(height: AppTheme.spacingXs),

                  Text(
                    '$unlocked / $total',
                    semanticsLabel: AppFormatters.formatNumbersInText(
                      AppLocalizations.of(context)
                          .achievementUnlockedCount(unlocked, total),
                      [unlocked, total],
                      Localizations.localeOf(context),
                    ),
                    style: const TextStyle(
                      color: _gold,
                      fontSize: 27,
                      fontWeight: FontWeight.w800,
                    ),
                  ),

                  const SizedBox(height: AppTheme.spacingXs),

                  Text(
                    AppLocalizations.of(context).unlockedAchievements,
                    style: const TextStyle(color: _secondaryText, fontSize: 12),
                  ),

                  if (compact) ...[
                    const SizedBox(height: AppTheme.spacingSm),

                    _buildSummaryPercentage(percentage),
                  ],
                ],
              ),
            ),

            if (!compact) ...[
              const SizedBox(width: AppTheme.spacingSm),

              _buildSummaryPercentage(percentage),
            ],
          ],
        );
      },
    );
  }

  Widget _buildSummaryIcon({bool compact = false}) {
    return Container(
      width: compact ? 48 : 58,
      height: compact ? 48 : 58,
      decoration: BoxDecoration(
        color: _gold.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(AppTheme.largeRadius),
      ),
      child: ExcludeSemantics(
        child: Icon(
          Icons.emoji_events_rounded,
          color: _gold,
          size: compact ? 28 : 34,
        ),
      ),
    );
  }

  Widget _buildSummaryPercentage(int percentage) {
    return Text(
      AppFormatters.percentValue(percentage, Localizations.localeOf(context)),
      semanticsLabel: AppFormatters.percentValue(
        percentage,
        Localizations.localeOf(context),
      ),
      style: const TextStyle(
        color: _gold,
        fontSize: 20,
        fontWeight: FontWeight.w800,
      ),
    );
  }

  Widget _buildSummaryProgress({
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
            minHeight: 10,
            backgroundColor: _border,
            color: _gold,
            semanticsLabel: AppLocalizations.of(context)
                .totalAchievementProgress,
            semanticsValue: AppFormatters.percentValue(
              percentage,
              Localizations.localeOf(context),
            ),
          ),
        );
      },
    );
  }

  // ---------------------------------------------------------
  // FILTERS
  // ---------------------------------------------------------

  Widget _buildFilters(List<ProfileAchievement> achievements) {
    final unlocked = achievements
        .where((achievement) => achievement.unlocked)
        .length;

    final locked = achievements.length - unlocked;

    return Wrap(
      spacing: AppTheme.spacingSm,
      runSpacing: AppTheme.spacingSm,
      children: [
        _buildFilterChip(
          filter: _AchievementFilter.all,
          label: AppLocalizations.of(context).filterAll,
          count: achievements.length,
        ),

        _buildFilterChip(
          filter: _AchievementFilter.unlocked,
          label: AppLocalizations.of(context).filterUnlocked,
          count: unlocked,
        ),

        _buildFilterChip(
          filter: _AchievementFilter.locked,
          label: AppLocalizations.of(context).filterLocked,
          count: locked,
        ),
      ],
    );
  }

  Widget _buildFilterChip({
    required _AchievementFilter filter,
    required String label,
    required int count,
  }) {
    final selected = _filter == filter;

    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: AppTheme.minimumTouchSize),
      child: ChoiceChip(
        label: Text('$label ($count)'),
        selected: selected,
        showCheckmark: false,
        backgroundColor: _surface,
        selectedColor: _gold.withValues(alpha: 0.16),
        side: BorderSide(color: selected ? _gold : _border),
        labelStyle: TextStyle(
          color: selected ? _gold : _secondaryText,
          fontSize: 12,
          fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
        ),
        padding: const EdgeInsets.symmetric(
          horizontal: AppTheme.spacingSm,
          vertical: AppTheme.spacingXs,
        ),
        materialTapTargetSize: MaterialTapTargetSize.padded,
        visualDensity: VisualDensity.standard,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTheme.mediumRadius),
        ),
        onSelected: (value) {
          if (!value || _filter == filter) return;

          setState(() {
            _filter = filter;
          });
        },
      ),
    );
  }

  // ---------------------------------------------------------
  // LIST HEADER
  // ---------------------------------------------------------

  Widget _buildListHeader(int count) {
    final String title;

    switch (_filter) {
      case _AchievementFilter.all:
        title = AppLocalizations.of(context).allAchievements;
        break;

      case _AchievementFilter.unlocked:
        title = AppLocalizations.of(context).unlockedAchievements;
        break;

      case _AchievementFilter.locked:
        title = AppLocalizations.of(context).lockedAchievements;
        break;
    }

    return SizedBox(
      width: double.infinity,
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: AppTheme.spacingMd,
        runSpacing: AppTheme.spacingXs,
        children: [
          Semantics(
            header: true,
            child: Text(
              title,
              style: const TextStyle(
                color: _primaryText,
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),

          Text(
            AppFormatters.formatNumbersInText(
              AppLocalizations.of(context).achievementCount(count),
              [count],
              Localizations.localeOf(context),
            ),
            style: const TextStyle(color: _mutedText, fontSize: 12),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------
  // FILTERED EMPTY STATE
  // ---------------------------------------------------------

  Widget _buildFilteredEmptyState() {
    switch (_filter) {
      case _AchievementFilter.all:
        return ProfileEmptyState(
          title: AppLocalizations.of(context).noAchievementsFound,
          message: AppLocalizations.of(context).noAchievementsToDisplay,
          icon: Icons.military_tech_outlined,
          actionLabel: AppLocalizations.of(context).refresh,
          onAction: _refresh,
        );

      case _AchievementFilter.unlocked:
        return ProfileEmptyState(
          title: AppLocalizations.of(context).noAchievementsUnlockedYet,
          message: AppLocalizations.of(context).buildAchievementCollection,
          icon: Icons.emoji_events_outlined,
        );

      case _AchievementFilter.locked:
        return ProfileEmptyState(
          title: AppLocalizations.of(context).noLockedAchievements,
          message: AppLocalizations.of(context).noAchievementsMatchFilter,
          icon: Icons.verified_outlined,
        );
    }
  }
}
