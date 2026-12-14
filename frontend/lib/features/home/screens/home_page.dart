import '../../battle/screens/battle_page.dart';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/storage/client_id_storage.dart';
import '../../rush/screens/rush_page.dart';
import '../../practice/screens/practice_page.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../../../core/localization/api_error_localizer.dart';
import '../../../core/localization/app_formatters.dart';
import '../../../core/widgets/checkrix_logo.dart';

import '../../../providers/auth_provider.dart';
import '../../../providers/leaderboard_provider.dart';
import '../../../providers/profile_provider.dart';
import '../../profile/widgets/profile_state_widgets.dart';

class HomePage extends StatefulWidget {
  final VoidCallback onOpenPuzzle;
  final VoidCallback onOpenLeaderboard;

  const HomePage({
    super.key,
    required this.onOpenPuzzle,
    required this.onOpenLeaderboard,
  });

  @override
  State<HomePage> createState() => HomePageState();
}

class HomePageState extends State<HomePage> {
  static const _green = Color(0xFFB7D7A8);
  static const _gold = Color(0xFFD6B46A);
  static const _cardBackground = Color(0xFF1B2923);

  bool _isRefreshing = false;
  bool _openingGameMode = false;

  Future<void> _showGameModes() async {
    if (!mounted || _openingGameMode) return;

    final auth = context.read<AuthProvider>();
    final generation = auth.sessionGeneration;

    final selected = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) {
        final l10n = AppLocalizations.of(sheetContext);

        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  l10n.gameModes,
                  style: Theme.of(sheetContext).textTheme.titleLarge,
                ),
                const SizedBox(height: 16),
                ListTile(
                  leading: const Icon(Icons.calendar_today),
                  title: Text(l10n.dailyPuzzle),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.pop(sheetContext, 'daily'),
                ),
                ListTile(
                  leading: const Icon(Icons.bolt_rounded),
                  title: Text(l10n.rushTitle),
                  subtitle: Text(l10n.rushDescription),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.pop(sheetContext, 'rush'),
                ),
                ListTile(
                  leading: const Icon(Icons.school_outlined),
                  title: Text(l10n.practiceTitle),
                  subtitle: Text(l10n.practiceDescription),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.pop(sheetContext, 'practice'),
                ),
                ListTile(
                  leading: const Icon(Icons.emoji_events_outlined),
                  title: const Text('Battle'),
                  subtitle: const Text('Canlı rekabet'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.pop(sheetContext, 'battle'),
                ),
              ],
            ),
          ),
        );
      },
    );

    if (!mounted || generation != auth.sessionGeneration) return;

    switch (selected) {
      case 'daily':
        widget.onOpenPuzzle();
        break;
      case 'rush':
        await _openGameMode(false);
        break;
      case 'practice':
        await _openGameMode(true);
        break;
      case 'battle':
        await Navigator.of(context)
            .push(MaterialPageRoute<void>(builder: (_) => const BattlePage()));
        break;
    }
  }

  Future<void> _openGameMode(bool practice) async {
    if (!mounted || _openingGameMode) return;

    final auth = context.read<AuthProvider>();
    final generation = auth.sessionGeneration;

    setState(() => _openingGameMode = true);

    try {
      final clientId = await ClientIdStorage().getClientId();

      if (!mounted || generation != auth.sessionGeneration) {
        return;
      }

      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => practice
              ? PracticePage(clientId: clientId)
              : RushPage(clientId: clientId),
        ),
      );
    } catch (error) {
      if (!mounted || generation != auth.sessionGeneration) {
        return;
      }

      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(_l10n.gameModeOpenFailed)));
    } finally {
      if (mounted) {
        setState(() => _openingGameMode = false);
      }
    }
  }

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      refreshStatistics();
    });
  }

  void refreshStatistics() {
    _loadStatistics();
  }

  Future<void> _loadStatistics({bool forceRefresh = false}) async {
    if (!mounted) return;

    final auth = context.read<AuthProvider>();
    final sessionGeneration = auth.sessionGeneration;

    try {
      await auth.initialize();

      if (!mounted ||
          sessionGeneration != auth.sessionGeneration ||
          !auth.isLoggedIn ||
          auth.userId == null) {
        return;
      }

      final leaderboard = context.read<LeaderboardProvider>();
      final profile = context.read<ProfileProvider>();

      await Future.wait<void>([
        leaderboard.loadLeaderboard(
          period: 'alltime',
          forceRefresh: forceRefresh,
        ),
        if (forceRefresh)
          profile.refresh(forceRefresh: true)
        else
          profile.loadSummary(),
      ]);
    } catch (error, stackTrace) {
      if (kDebugMode) {
        debugPrint('Ana sayfa istatistik yükleme hatası: $error');
        debugPrint('$stackTrace');
      }
    }
  }

  Future<void> _refresh() async {
    if (!mounted || _isRefreshing) return;
    final profile = context.read<ProfileProvider>();
    final leaderboard = context.read<LeaderboardProvider>();
    if (profile.summaryLoading ||
        leaderboard.isLoadingFor(null, period: 'alltime')) {
      return;
    }

    setState(() {
      _isRefreshing = true;
    });

    try {
      await _loadStatistics(forceRefresh: true);
    } finally {
      if (mounted) {
        setState(() {
          _isRefreshing = false;
        });
      }
    }
  }

  AppLocalizations get _l10n => AppLocalizations.of(context);

  String get _formattedDate {
    return AppFormatters.date(DateTime.now(), Localizations.localeOf(context));
  }

  String _formatNumber(int value) {
    return AppFormatters.integer(value, Localizations.localeOf(context));
  }

  String _formatPercent(double value) {
    return AppFormatters.percent(value, Localizations.localeOf(context));
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final profile = context.watch<ProfileProvider>();
    final leaderboard = context.watch<LeaderboardProvider>();

    final isLoggedIn = auth.isLoggedIn && auth.userId != null;

    final isLoading =
        _isRefreshing ||
        (isLoggedIn &&
            (profile.summaryLoading ||
                leaderboard.isLoadingFor(null, period: 'alltime')));

    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'home-game-modes',
        onPressed: _openingGameMode ? null : _showGameModes,
        icon: const Icon(Icons.sports_esports_outlined),
        label: Text(_l10n.gameModes),
      ),
      appBar: AppBar(
        centerTitle: false,
        toolbarHeight: 72,
        title: const Align(
          alignment: Alignment.centerLeft,
          child: CheckrixLogo(),
        ),
        actions: [
          IconButton(
            onPressed: isLoading ? null : _refresh,
            icon: isLoading
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: _gold,
                    ),
                  )
                : const Icon(Icons.refresh),
            tooltip: _l10n.refreshStatistics,
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
          children: [
            _buildWelcomeSection(),
            const SizedBox(height: 26),
            _buildDailyPuzzleCard(),
            const SizedBox(height: 28),

            _buildSectionTitle(_l10n.yourStatistics, _l10n.statisticsSubtitle),

            const SizedBox(height: 14),
            _buildStatistics(),
            if (isLoggedIn) _buildLeaderboardNotice(),

            if (isLoggedIn) ...[
              const SizedBox(height: 16),
              _buildProfileProgress(),
            ],

            const SizedBox(height: 28),
            _buildLeaderboardCard(),
            const SizedBox(height: 20),
            _buildDailyTip(),
          ],
        ),
      ),
    );
  }

  Widget _buildWelcomeSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          _formattedDate,
          style: const TextStyle(
            color: _green,
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 10),
        Text(
          _l10n.homeWelcome,
          style: const TextStyle(
            fontSize: 29,
            height: 1.2,
            fontWeight: FontWeight.bold,
            letterSpacing: -0.5,
          ),
        ),
        const SizedBox(height: 9),
        Text(
          _l10n.homeWelcomeDescription,
          style: const TextStyle(
            color: Colors.white60,
            fontSize: 13,
            height: 1.6,
          ),
        ),
      ],
    );
  }

  Widget _buildDailyPuzzleCard() {
    return InkWell(
      onTap: widget.onOpenPuzzle,
      borderRadius: BorderRadius.circular(22),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          gradient: const LinearGradient(
            colors: [Color(0xFF354B3B), Color(0xFF1B2923)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          border: Border.all(color: _green.withValues(alpha: 0.2)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Flexible(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 11,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: _green.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      _l10n.dailyPuzzle,
                      style: const TextStyle(
                        fontSize: 10,
                        color: _green,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1,
                      ),
                    ),
                  ),
                ),
                const Spacer(),
                const Icon(Icons.arrow_outward_rounded, color: _green),
              ],
            ),
            const SizedBox(height: 22),
            LayoutBuilder(
              builder: (context, constraints) {
                final textScale =
                    MediaQuery.textScalerOf(context).scale(14) / 14;

                final useVerticalLayout =
                    constraints.maxWidth < 240 ||
                    constraints.maxWidth / textScale < 240;

                final textContent = Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _l10n.findYourMove,
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 9),
                    Text(
                      _l10n.dailyPuzzleDescription,
                      style: const TextStyle(
                        fontSize: 12,
                        color: Colors.white70,
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: 20),
                    ElevatedButton(
                      onPressed: widget.onOpenPuzzle,
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 12,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Flexible(
                            child: Text(
                              _l10n.startPuzzle,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          const SizedBox(width: 7),
                          const Icon(Icons.arrow_forward_rounded, size: 17),
                        ],
                      ),
                    ),
                  ],
                );

                if (useVerticalLayout) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      textContent,
                      const SizedBox(height: 20),
                      const Center(
                        child: SizedBox(width: 144, child: _ChessDecoration()),
                      ),
                    ],
                  );
                }

                return Row(
                  children: [
                    Expanded(flex: 3, child: textContent),
                    const SizedBox(width: 8),
                    const Expanded(flex: 2, child: _ChessDecoration()),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title, String subtitle) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 5),
        Text(
          subtitle,
          style: const TextStyle(fontSize: 12, color: Colors.white54),
        ),
      ],
    );
  }

  Widget _buildStatistics() {
    final auth = context.watch<AuthProvider>();
    final profile = context.watch<ProfileProvider>();
    final leaderboard = context.watch<LeaderboardProvider>();

    final isLoggedIn = auth.isLoggedIn && auth.userId != null;

    final leaderboardData = isLoggedIn
        ? leaderboard.leaderboardFor(null, period: 'alltime')
        : null;

    final currentUser = leaderboardData?.allTime.currentUser;

    final summary = isLoggedIn ? profile.summary : null;

    final scoreLoading =
        isLoggedIn &&
        leaderboardData == null &&
        leaderboard.isLoadingFor(null, period: 'alltime');

    final solvedLoading =
        isLoggedIn && summary == null && profile.summaryLoading;

    final String scoreValue;

    if (!isLoggedIn) {
      scoreValue = '0';
    } else if (scoreLoading) {
      scoreValue = '...';
    } else if (leaderboardData == null) {
      scoreValue = '—';
    } else {
      scoreValue = _formatNumber(currentUser?.totalScore.round() ?? 0);
    }

    final String solvedValue;

    if (!isLoggedIn) {
      solvedValue = '0';
    } else if (solvedLoading) {
      solvedValue = '...';
    } else if (summary == null) {
      solvedValue = '—';
    } else {
      solvedValue = _formatNumber(summary.solved);
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final textScale = MediaQuery.textScalerOf(context).scale(14) / 14;

        final scoreCard = _buildStatisticCard(
          icon: Icons.stars_rounded,
          title: _l10n.totalScore,
          value: scoreValue,
          color: _gold,
        );
        final solvedCard = _buildStatisticCard(
          icon: Icons.extension_rounded,
          title: _l10n.solvedPuzzles,
          value: solvedValue,
          color: _green,
        );

        if (constraints.maxWidth / textScale < 280) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [scoreCard, const SizedBox(height: 12), solvedCard],
          );
        }

        return IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: scoreCard),
              const SizedBox(width: 12),
              Expanded(child: solvedCard),
            ],
          ),
        );
      },
    );
  }

  Widget _buildStatisticCard({
    required IconData icon,
    required String title,
    required String value,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: _cardBackground,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: Colors.white10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 25),
          const SizedBox(height: 13),
          Text(
            value,
            style: const TextStyle(fontSize: 23, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 5),
          Text(
            title,
            style: const TextStyle(color: Colors.white54, fontSize: 11),
          ),
        ],
      ),
    );
  }

  Widget _buildProfileProgress() {
    final profile = context.watch<ProfileProvider>();
    final summary = profile.summary;

    if (summary == null) {
      if (profile.summaryLoading) {
        return ProfileLoadingState(
          title: _l10n.profileProgressLoading,
          compact: true,
        );
      }
      return ProfileErrorState(
        title: _l10n.profileProgressError,
        message: profile.summaryError == null
            ? _l10n.profileNotLoaded
            : ApiErrorLocalizer.message(_l10n, profile.summaryError!),
        compact: true,
        onRetry: () => profile.refresh(forceRefresh: true),
      );
    }

    final progress = summary.levelProgress.clamp(0.0, 1.0).toDouble();

    final rankColor = _rankColor(summary.rank);

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF293C30), Color(0xFF1B2923)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: rankColor.withValues(alpha: 0.30)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: rankColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  Icons.workspace_premium_rounded,
                  color: rankColor,
                  size: 27,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      AppFormatters.formatNumbersInText(
                        _l10n.levelNumber(summary.level),
                        [summary.level],
                        Localizations.localeOf(context),
                      ),
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      summary.rank,
                      style: TextStyle(
                        color: rankColor,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              Flexible(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '${_formatNumber(summary.xp)} XP',
                      style: const TextStyle(
                        color: _gold,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _l10n.totalExperience,
                      style: const TextStyle(
                        color: Colors.white54,
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 20),

          Row(
            children: [
              Expanded(
                child: Text(
                  AppFormatters.formatNumbersInText(
                    _l10n.nextLevelProgress(summary.level + 1),
                    [summary.level + 1],
                    Localizations.localeOf(context),
                  ),
                  style: const TextStyle(color: Colors.white60, fontSize: 11),
                ),
              ),
              Flexible(
                child: Text(
                  _formatPercent(progress),
                  style: const TextStyle(
                    color: _gold,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 9),

          TweenAnimationBuilder<double>(
            tween: Tween<double>(begin: 0, end: progress),
            duration: const Duration(milliseconds: 450),
            curve: Curves.easeOutCubic,
            builder: (context, value, child) {
              return ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: value,
                  minHeight: 8,
                  backgroundColor: Colors.white10,
                  valueColor: const AlwaysStoppedAnimation<Color>(_gold),
                ),
              );
            },
          ),

          const SizedBox(height: 17),
          const Divider(color: Colors.white10),
          const SizedBox(height: 9),

          LayoutBuilder(
            builder: (context, constraints) {
              final textScale = MediaQuery.textScalerOf(context).scale(14) / 14;

              final currentStreak = _buildProgressMetric(
                icon: Icons.local_fire_department_rounded,
                color: const Color(0xFFFFA45B),
                value: AppFormatters.formatNumbersInText(
                  _l10n.streakDays(summary.currentStreak),
                  [summary.currentStreak],
                  Localizations.localeOf(context),
                ),
                title: _l10n.currentStreak,
              );
              final bestStreak = _buildProgressMetric(
                icon: Icons.emoji_events_rounded,
                color: _gold,
                value: AppFormatters.formatNumbersInText(
                  _l10n.streakDays(summary.bestStreak),
                  [summary.bestStreak],
                  Localizations.localeOf(context),
                ),
                title: _l10n.bestStreak,
              );

              if (constraints.maxWidth / textScale < 260) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    currentStreak,
                    const SizedBox(height: 16),
                    bestStreak,
                  ],
                );
              }

              return Row(
                children: [
                  Expanded(child: currentStreak),
                  const SizedBox(width: 12),
                  Expanded(child: bestStreak),
                ],
              );
            },
          ),

          if (profile.summaryLoading || profile.summaryError != null) ...[
            const SizedBox(height: 14),
            ProfileRefreshNotice(
              isRefreshing: profile.summaryLoading,
              error: profile.summaryError == null
                  ? null
                  : ApiErrorLocalizer.message(_l10n, profile.summaryError!),
              refreshingMessage: _l10n.profileProgressRefreshing,
              onRetry: () => profile.refresh(forceRefresh: true),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildProgressMetric({
    required IconData icon,
    required Color color,
    required String value,
    required String title,
  }) {
    return Row(
      children: [
        Icon(icon, color: color, size: 25),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                value,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                title,
                style: const TextStyle(color: Colors.white54, fontSize: 10),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Color _rankColor(String rank) {
    switch (rank.trim().toLowerCase()) {
      case 'bronze':
        return const Color(0xFFCD8C52);

      case 'silver':
        return const Color(0xFFC0C0C0);

      case 'gold':
        return const Color(0xFFD4AF37);

      case 'platinum':
        return const Color(0xFF8DD8D3);

      case 'diamond':
        return const Color(0xFF79C8FF);

      case 'master':
        return const Color(0xFFB794F6);

      case 'grandmaster':
        return const Color(0xFFFF827D);

      case 'legend':
        return const Color(0xFFFFD166);

      default:
        return _gold;
    }
  }

  Widget _buildLeaderboardNotice() {
    final leaderboard = context.watch<LeaderboardProvider>();
    final data = leaderboard.leaderboardFor(null, period: 'alltime');
    final loading = leaderboard.isLoadingFor(null, period: 'alltime');
    final errorFailure = leaderboard.errorFor(null, period: 'alltime');
    final error = errorFailure == null
        ? null
        : ApiErrorLocalizer.message(_l10n, errorFailure);
    void retry() {
      leaderboard.loadLeaderboard(period: 'alltime', forceRefresh: true);
    }

    if (!loading && error == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: data != null
          ? ProfileRefreshNotice(
              isRefreshing: loading,
              error: error,
              refreshingMessage: _l10n.scoreRankRefreshing,
              errorTitle: _l10n.scoreRankRefreshFailed,
              onRetry: retry,
            )
          : loading
          ? ProfileLoadingState(title: _l10n.scoreRankLoading, compact: true)
          : ProfileErrorState(
              title: _l10n.scoreRankLoadFailed,
              message: error ?? _l10n.informationLoadFailed,
              compact: true,
              onRetry: retry,
            ),
    );
  }

  Widget _buildLeaderboardCard() {
    final auth = context.watch<AuthProvider>();
    final leaderboard = context.watch<LeaderboardProvider>();

    final isLoggedIn = auth.isLoggedIn && auth.userId != null;

    final data = isLoggedIn
        ? leaderboard.leaderboardFor(null, period: 'alltime')
        : null;

    final rank = data?.allTime.currentUser?.rank;

    final isLoading =
        isLoggedIn &&
        data == null &&
        leaderboard.isLoadingFor(null, period: 'alltime');

    final String subtitle;

    if (isLoading) {
      subtitle = _l10n.yourRankLoading;
    } else if (rank != null) {
      subtitle = AppFormatters.formatNumbersInText(_l10n.yourGlobalRank(rank), [
        rank,
      ], Localizations.localeOf(context));
    } else if (isLoggedIn && data == null) {
      subtitle = leaderboard.errorFor(null, period: 'alltime') != null
          ? _l10n.rankLoadFailed
          : _l10n.rankNotLoaded;
    } else if (isLoggedIn && data != null) {
      subtitle = _l10n.noRankYet;
    } else {
      subtitle = _l10n.competeWithPlayers;
    }

    return InkWell(
      onTap: widget.onOpenLeaderboard,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: _cardBackground,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: Colors.white10),
        ),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: _gold.withValues(alpha: 0.13),
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Icon(
                Icons.emoji_events_rounded,
                color: _gold,
                size: 26,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _l10n.leaderboard,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    subtitle,
                    style: const TextStyle(color: Colors.white54, fontSize: 11),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: _green, size: 26),
          ],
        ),
      ),
    );
  }

  Widget _buildDailyTip() {
    return Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: const Color(0xFF26382D),
        borderRadius: BorderRadius.circular(17),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.lightbulb_outline_rounded, color: _gold, size: 23),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _l10n.dailyTip,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  _l10n.dailyTipDescription,
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 12,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ChessDecoration extends StatelessWidget {
  const _ChessDecoration();

  @override
  Widget build(BuildContext context) {
    const lightSquare = Color(0xFFB7D7A8);
    const darkSquare = Color(0xFF536F59);

    return AspectRatio(
      aspectRatio: 1,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Column(
          children: List.generate(4, (row) {
            return Expanded(
              child: Row(
                children: List.generate(4, (column) {
                  final isLight = (row + column).isEven;

                  return Expanded(
                    child: Container(
                      color: isLight ? lightSquare : darkSquare,
                      alignment: Alignment.center,
                      child: _pieceForSquare(row, column),
                    ),
                  );
                }),
              ),
            );
          }),
        ),
      ),
    );
  }

  Widget _pieceForSquare(int row, int column) {
    const pieces = {'0-1': '♞', '1-2': '♟', '2-1': '♙', '3-2': '♘'};

    final piece = pieces['$row-$column'];

    if (piece == null) {
      return const SizedBox.shrink();
    }

    final isWhite = piece == '♙' || piece == '♘';

    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Text(
        piece,
        textScaler: TextScaler.noScaling,
        style: TextStyle(
          fontSize: 30,
          color: isWhite ? Colors.white : const Color(0xFF17231C),
          shadows: const [
            Shadow(color: Colors.black26, blurRadius: 3, offset: Offset(1, 2)),
          ],
        ),
      ),
    );
  }
}
