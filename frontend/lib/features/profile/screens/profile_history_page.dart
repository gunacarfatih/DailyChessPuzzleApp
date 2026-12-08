import '../widgets/profile_section.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../core/localization/app_formatters.dart';
import '../../../core/localization/api_error_localizer.dart';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_theme.dart';
import '../../../providers/profile_provider.dart';

import '../models/profile_history_item.dart';
import '../widgets/profile_history_card.dart';
import '../widgets/profile_state_widgets.dart';
import 'profile_watch_page.dart';

class ProfileHistoryPage extends StatefulWidget {
  const ProfileHistoryPage({super.key, this.embedded = false});
  final bool embedded;

  @override
  State<ProfileHistoryPage> createState() => _ProfileHistoryPageState();
}

class _ProfileHistoryPageState extends State<ProfileHistoryPage> {
  static const Color _gold = AppTheme.profileGoldColor;
  static const Color _background = AppTheme.profileBackgroundColor;
  static const Color _surface = AppTheme.profileSurfaceColor;
  static const Color _border = AppTheme.profileBorderColor;
  static const Color _secondaryText = AppTheme.textSecondaryColor;
  static const Color _mutedText = AppTheme.textMutedColor;

  static const double _paginationThreshold = 300;
  static const double _maxContentWidth = 760;

  final ScrollController _scrollController = ScrollController();
  bool _historyExpanded = false;
  bool _summaryExpanded = false;

  @override
  void initState() {
    super.initState();

    _scrollController.addListener(_onScroll);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;

      context.read<ProfileProvider>().loadHistory();
    });
  }

  // ---------------------------------------------------------
  // PAGINATION
  // ---------------------------------------------------------

  void _onScroll() {
    if (!mounted || !_historyExpanded || !_scrollController.hasClients) {
      return;
    }

    final position = _scrollController.position;

    if (position.extentAfter > _paginationThreshold) {
      return;
    }

    final provider = context.read<ProfileProvider>();

    if (!provider.historyLoaded ||
        provider.historyLoading ||
        provider.historyLoadingMore ||
        !provider.hasMoreHistory ||
        provider.historyError != null) {
      return;
    }

    provider.loadMoreHistory();
  }

  Future<void> _refresh() async {
    if (!mounted) return;

    await context.read<ProfileProvider>().refreshHistory();
  }

  Future<void> _retryHistory() async {
    if (!mounted) return;

    await context.read<ProfileProvider>().retryHistory();
  }

  Future<void> _loadMore() async {
    if (!mounted) return;

    await context.read<ProfileProvider>().loadMoreHistory();
  }

  // ---------------------------------------------------------
  // DATE FORMATTING
  // ---------------------------------------------------------

  String _formatNumber(int value) {
    return AppFormatters.integer(value, Localizations.localeOf(context));
  }

  // ---------------------------------------------------------
  // RESPONSIVE LAYOUT
  // ---------------------------------------------------------

  EdgeInsets _contentPadding(
    BoxConstraints constraints, {
    double vertical = AppTheme.spacingMd,
  }) {
    final horizontalPadding = constraints.maxWidth >= 600
        ? AppTheme.spacingXl
        : AppTheme.spacingMd;

    final extraSpace = constraints.maxWidth - _maxContentWidth;

    final horizontal = extraSpace > horizontalPadding * 2
        ? extraSpace / 2
        : horizontalPadding.toDouble();

    return EdgeInsets.symmetric(horizontal: horizontal, vertical: vertical);
  }

  // ---------------------------------------------------------
  // UI
  // ---------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ProfileProvider>();

    final history = provider.history;

    final isBusy = provider.historyLoading || provider.historyLoadingMore;

    return Scaffold(
      backgroundColor: _background,
      appBar: widget.embedded
          ? null
          : AppBar(
              backgroundColor: _background,
              title: Text(AppLocalizations.of(context).solutionHistory),
              actions: [
                IconButton(
                  constraints: const BoxConstraints(
                    minWidth: AppTheme.minimumTouchSize,
                    minHeight: AppTheme.minimumTouchSize,
                  ),
                  onPressed: isBusy ? null : _refresh,
                  icon: isBusy
                      ? SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            color: _gold,
                            strokeWidth: 2,
                            semanticsLabel: AppLocalizations.of(context)
                                .historyLoading,
                          ),
                        )
                      : const Icon(Icons.refresh),
                  tooltip: isBusy
                      ? AppLocalizations.of(context).loading
                      : AppLocalizations.of(context).refresh,
                ),

                const SizedBox(width: AppTheme.spacingXs),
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
              child: history.isEmpty
                  ? _buildEmptyHistory(provider, constraints)
                  : _buildHistoryList(provider, constraints),
            );
          },
        ),
      ),
    );
  }

  // ---------------------------------------------------------
  // HISTORY LIST
  // ---------------------------------------------------------

  Widget _buildHistoryList(
    ProfileProvider provider,
    BoxConstraints constraints,
  ) {
    final history = provider.history;

    return ListView.builder(
      controller: _scrollController,
      physics: const AlwaysScrollableScrollPhysics(),
      padding: _contentPadding(constraints),

      // Header + history items + footer.
      itemCount: _historyExpanded ? history.length + 2 : 1,

      itemBuilder: (context, index) {
        if (index == 0) {
          return Column(
            children: [
              ProfileSection(
                key: const PageStorageKey('history-summary'),
                icon: Icons.history_rounded,
                initiallyExpanded: _summaryExpanded,
                onExpansionChanged: (value) => _summaryExpanded = value,
                title: Text(AppLocalizations.of(context).totalSolutionHistory),
                children: [_buildHistoryHeader(provider)],
              ),
              const SizedBox(height: 12),
              Container(
                decoration: ProfileSection.decoration,
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                  minTileHeight: 52,
                  leading: const Icon(Icons.history, color: _gold, size: 22),
                  title: Text(
                    AppLocalizations.of(context).solutionHistory,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  trailing: Icon(
                    _historyExpanded ? Icons.expand_less : Icons.expand_more,
                    color: _gold,
                  ),
                  onTap: () =>
                      setState(() => _historyExpanded = !_historyExpanded),
                ),
              ),
            ],
          );
        }

        if (index == history.length + 1) {
          return _buildHistoryFooter(provider);
        }

        final item = history[index - 1];

        return _buildHistoryCard(item);
      },
    );
  }

  // ---------------------------------------------------------
  // HISTORY HEADER
  // ---------------------------------------------------------

  Widget _buildHistoryHeader(ProfileProvider provider) {
    final total = provider.historyTotal;
    final loaded = provider.history.length;

    final progress = total > 0
        ? (loaded / total).clamp(0.0, 1.0).toDouble()
        : 0.0;

    return Container(
      margin: const EdgeInsets.only(bottom: AppTheme.spacingLg),
      padding: const EdgeInsets.all(AppTheme.spacingLg),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(AppTheme.largeRadius),
        border: Border.all(color: _gold.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const ExcludeSemantics(
                child: Icon(Icons.history_rounded, color: _gold, size: 23),
              ),

              const SizedBox(width: AppTheme.spacingSm),

              Expanded(
                child: Text(
                  AppLocalizations.of(context).totalSolutionHistory,
                  style: const TextStyle(
                    color: _secondaryText,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: AppTheme.spacingLg),

          _buildHistoryCount(total: total, loaded: loaded),

          const SizedBox(height: AppTheme.spacingMd),

          _buildHistoryProgress(
            progress: progress,
            loaded: loaded,
            total: total,
          ),

          if (provider.historyLoading) ...[
            const SizedBox(height: AppTheme.spacingMd),

            ProfileRefreshNotice(
              isRefreshing: true,
              refreshingMessage: AppLocalizations.of(context)
                  .solutionHistoryRefreshing,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildHistoryCount({required int total, required int loaded}) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final textScale = MediaQuery.textScalerOf(context).scale(14) / 14;

        final compact = constraints.maxWidth < 280 || textScale > 1.3;

        final totalText = Text(
          _formatNumber(total),
          semanticsLabel: AppLocalizations.of(context)
              .totalSolutionRecords(_formatNumber(total)),
          style: const TextStyle(
            color: _gold,
            fontSize: 32,
            fontWeight: FontWeight.w800,
          ),
        );

        final loadedText = Text(
          AppLocalizations.of(context).displayedHistoryRecords(
            _formatNumber(loaded),
            _formatNumber(total),
          ),
          textAlign: compact ? TextAlign.start : TextAlign.end,
          style: const TextStyle(color: _mutedText, fontSize: 12),
        );

        if (compact) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              totalText,

              const SizedBox(height: AppTheme.spacingXs),

              loadedText,
            ],
          );
        }

        return Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Flexible(child: totalText),

            const SizedBox(width: AppTheme.spacingMd),

            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(bottom: AppTheme.spacingXs),
                child: loadedText,
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildHistoryProgress({
    required double progress,
    required int loaded,
    required int total,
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
            minHeight: 7,
            color: _gold,
            backgroundColor: _border,
            semanticsLabel: AppLocalizations.of(context).loadedHistoryRecords,
            semanticsValue: '$loaded / $total',
          ),
        );
      },
    );
  }

  // ---------------------------------------------------------
  // HISTORY CARD
  // ---------------------------------------------------------

  Widget _buildHistoryCard(ProfileHistoryItem item) {
    return ProfileHistoryCard(
      key: ValueKey(item.id),
      item: item,
      onWatch: () {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => ProfileWatchPage(attemptId: item.id),
          ),
        );
      },
    );
  }

  // ---------------------------------------------------------
  // PAGINATION FOOTER
  // ---------------------------------------------------------

  Widget _buildHistoryFooter(ProfileProvider provider) {
    if (provider.historyLoadingMore) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: AppTheme.spacingLg),
        child: ProfileLoadingState(
          title: AppLocalizations.of(context).nextRecordsLoading,
          compact: true,
        ),
      );
    }

    final errorFailure = provider.historyError;
    final error = errorFailure == null
        ? null
        : ApiErrorLocalizer.message(AppLocalizations.of(context), errorFailure);

    if (error != null) {
      final paginationFailed =
          provider.historyFailureKind == ProfileHistoryFailureKind.pagination;

      final page = provider.failedHistoryPage;

      return Padding(
        padding: const EdgeInsets.symmetric(vertical: AppTheme.spacingLg),
        child: ProfileRefreshNotice(
          isRefreshing: false,
          error: error,
          errorTitle: paginationFailed
              ? (page == null
                    ? AppLocalizations.of(context).nextPageLoadFailed
                    : AppFormatters.formatNumbersInText(
                        AppLocalizations.of(context)
                            .historyPageLoadFailed(page),
                        [page],
                        Localizations.localeOf(context),
                      ))
              : AppLocalizations.of(context).solutionHistoryRefreshFailed,
          onRetry: _retryHistory,
        ),
      );
    }

    if (provider.historyLoading) {
      return const SizedBox(height: AppTheme.spacingLg);
    }

    if (provider.hasMoreHistory) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: AppTheme.spacingLg),
        child: Center(
          child: OutlinedButton.icon(
            onPressed: _loadMore,
            style: OutlinedButton.styleFrom(
              foregroundColor: _gold,
              minimumSize: const Size(0, AppTheme.minimumTouchSize),
              padding: const EdgeInsets.symmetric(
                horizontal: AppTheme.spacingLg,
                vertical: AppTheme.spacingMd,
              ),
              side: BorderSide(color: _gold.withValues(alpha: 0.45)),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppTheme.mediumRadius),
              ),
            ),
            icon: const Icon(Icons.keyboard_arrow_down),
            label: Text(
              AppLocalizations.of(context).loadMore,
              textAlign: TextAlign.center,
            ),
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppTheme.spacingXl),
      child: Center(
        child: Column(
          children: [
            const ExcludeSemantics(
              child: Icon(
                Icons.check_circle_outline_rounded,
                color: _mutedText,
                size: 22,
              ),
            ),

            const SizedBox(height: AppTheme.spacingSm),

            Text(
              AppLocalizations.of(context).allHistoryDisplayed,
              textAlign: TextAlign.center,
              style: const TextStyle(color: _mutedText, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------
  // EMPTY / ERROR STATE
  // ---------------------------------------------------------

  Widget _buildEmptyHistory(
    ProfileProvider provider,
    BoxConstraints constraints,
  ) {
    final errorFailure = provider.historyError;
    final error = errorFailure == null
        ? null
        : ApiErrorLocalizer.message(AppLocalizations.of(context), errorFailure);
    final Widget state;

    if (provider.historyLoading) {
      state = ProfileLoadingState(
        title: AppLocalizations.of(context).solutionHistoryLoading,
      );
    } else if (error != null) {
      state = ProfileErrorState(
        title: AppLocalizations.of(context).solutionHistoryLoadFailed,
        message: error,
        onRetry: _retryHistory,
      );
    } else if (provider.historyLoaded) {
      state = ProfileEmptyState(
        title: AppLocalizations.of(context).noSolutionHistoryYet,
        message: AppLocalizations.of(context).solutionHistoryEmptyDescription,
        icon: Icons.history,
      );
    } else {
      state = ProfileErrorState(
        title: AppLocalizations.of(context).solutionHistoryNotLoaded,
        message: AppLocalizations.of(context).loadHistoryDescription,
        onRetry: _refresh,
      );
    }

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: _contentPadding(constraints, vertical: AppTheme.spacingXl),
      children: [
        const SizedBox(height: AppTheme.spacingXxl),

        state,
      ],
    );
  }

  // ---------------------------------------------------------
  // DISPOSE
  // ---------------------------------------------------------

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();

    super.dispose();
  }
}
