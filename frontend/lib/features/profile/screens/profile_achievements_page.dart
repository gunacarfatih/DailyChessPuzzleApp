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
  const ProfileAchievementsPage({super.key});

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
      AppTheme.spacingLg,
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
    final error = provider.summaryError;

    final achievements = summary?.achievements ?? const <ProfileAchievement>[];

    final filteredAchievements = _filterAchievements(achievements);

    return Scaffold(
      backgroundColor: _background,
      appBar: AppBar(
        backgroundColor: _background,
        title: const Text(
          'Başarımlar',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            constraints: const BoxConstraints(
              minWidth: AppTheme.minimumTouchSize,
              minHeight: AppTheme.minimumTouchSize,
            ),
            onPressed: loading ? null : _refresh,
            icon: loading
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      color: _gold,
                      strokeWidth: 2,
                      semanticsLabel: 'Başarımlar yükleniyor',
                    ),
                  )
                : const Icon(Icons.refresh),
            tooltip: loading ? 'Yükleniyor' : 'Yenile',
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
                      const ProfileLoadingState(
                        title: 'Başarımlar yükleniyor...',
                      )
                    else
                      ProfileErrorState(
                        title: error == null
                            ? 'Başarımlar henüz yüklenmedi'
                            : 'Başarımlar alınamadı',
                        message: error ?? 'Bilgileri almak için tekrar dene.',
                        onRetry: _refresh,
                      ),
                  ] else ...[
                    if (loading || error != null) ...[
                      ProfileRefreshNotice(
                        isRefreshing: loading,
                        error: error,
                        refreshingMessage: 'Başarımlar güncelleniyor...',
                        errorTitle: 'Başarımlar güncellenemedi',
                        onRetry: _refresh,
                      ),

                      const SizedBox(height: AppTheme.spacingMd),
                    ],

                    _buildSummaryCard(summary),

                    const SizedBox(height: AppTheme.spacingXl),

                    _buildFilters(achievements),

                    const SizedBox(height: AppTheme.spacingLg),

                    _buildListHeader(filteredAchievements.length),

                    const SizedBox(height: AppTheme.spacingMd),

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
                ? 'Henüz başarım bulunmuyor.'
                : remaining == 0
                ? 'Tebrikler! Tüm başarımları kazandın.'
                : '$remaining başarım keşfedilmeyi bekliyor.',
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
                  const Text(
                    'BAŞARIM KOLEKSİYONU',
                    style: TextStyle(
                      color: _mutedText,
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.8,
                    ),
                  ),

                  const SizedBox(height: AppTheme.spacingXs),

                  Text(
                    '$unlocked / $total',
                    semanticsLabel:
                        '$total başarımdan $unlocked tanesi kazanıldı',
                    style: const TextStyle(
                      color: _gold,
                      fontSize: 27,
                      fontWeight: FontWeight.w800,
                    ),
                  ),

                  const SizedBox(height: AppTheme.spacingXs),

                  const Text(
                    'Kazanılan başarımlar',
                    style: TextStyle(color: _secondaryText, fontSize: 12),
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
      '%$percentage',
      semanticsLabel: 'Yüzde $percentage tamamlandı',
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
            semanticsLabel: 'Toplam başarım ilerlemesi',
            semanticsValue: 'Yüzde $percentage',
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
          label: 'Tümü',
          count: achievements.length,
        ),

        _buildFilterChip(
          filter: _AchievementFilter.unlocked,
          label: 'Kazanılan',
          count: unlocked,
        ),

        _buildFilterChip(
          filter: _AchievementFilter.locked,
          label: 'Kilitli',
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
        title = 'Tüm başarımlar';
        break;

      case _AchievementFilter.unlocked:
        title = 'Kazanılan başarımlar';
        break;

      case _AchievementFilter.locked:
        title = 'Kilitli başarımlar';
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
            '$count başarım',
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
          title: 'Başarım bulunmuyor',
          message: 'Henüz gösterilecek başarım bulunmuyor.',
          icon: Icons.military_tech_outlined,
          actionLabel: 'Yenile',
          onAction: _refresh,
        );

      case _AchievementFilter.unlocked:
        return const ProfileEmptyState(
          title: 'Henüz başarım kazanmadın',
          message: 'Bulmacaları çözerek koleksiyonunu oluştur!',
          icon: Icons.emoji_events_outlined,
        );

      case _AchievementFilter.locked:
        return const ProfileEmptyState(
          title: 'Kilitli başarım bulunmuyor',
          message: 'Bu filtreye uygun başarım bulunmuyor.',
          icon: Icons.verified_outlined,
        );
    }
  }
}
