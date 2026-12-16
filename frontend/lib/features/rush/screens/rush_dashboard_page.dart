import 'package:dio/dio.dart';
import 'package:flutter/material.dart';

import '../../../l10n/generated/app_localizations.dart';

import 'package:provider/provider.dart';

import '../../../core/models/api_response.dart';
import '../../../providers/auth_provider.dart';
import '../models/rush_history.dart';
import '../models/rush_session_status.dart';
import '../models/rush_leaderboard.dart';
import '../models/rush_stats.dart';
import '../services/rush_api_service.dart';

class RushDashboardPage extends StatelessWidget {
  const RushDashboardPage({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    return _RushDashboardView(
      key: ValueKey(auth.sessionGeneration),
      authenticated: auth.isLoggedIn,
    );
  }
}

class _RushDashboardView extends StatefulWidget {
  const _RushDashboardView({super.key, required this.authenticated});

  final bool authenticated;

  @override
  State<_RushDashboardView> createState() => _RushDashboardViewState();
}

class _RushDashboardViewState extends State<_RushDashboardView> {
  final RushApiService _api = RushApiService();

  AppLocalizations get _l10n => AppLocalizations.of(context);

  int _durationSeconds = 180;
  String _period = 'alltime';
  int _historyPage = 1;

  CancelToken? _cancelToken;
  int _generation = 0;

  bool _loading = false;
  bool _failed = false;

  RushLeaderboard? _leaderboard;
  RushStats? _stats;
  RushHistory? _history;

  @override
  void initState() {
    super.initState();
    _load();
  }

  T _requireData<T>(ApiResponse<T> response) {
    if (!response.success || response.data == null) {
      throw StateError(response.errorCode ?? 'RUSH_REQUEST_FAILED');
    }

    return response.data!;
  }

  Future<void> _load() async {
    final generation = ++_generation;

    _cancelToken?.cancel();

    final token = CancelToken();
    _cancelToken = token;

    setState(() {
      _loading = true;
      _failed = false;
      _leaderboard = null;
      _stats = null;
      _history = null;
    });

    try {
      final leaderboard = _requireData(
        await _api.getLeaderboard(
          durationSeconds: _durationSeconds,
          period: _period,
          cancelToken: token,
        ),
      );

      RushStats? stats;
      RushHistory? history;

      if (widget.authenticated) {
        stats = _requireData(
          await _api.getStats(
            durationSeconds: _durationSeconds,
            cancelToken: token,
          ),
        );

        history = _requireData(
          await _api.getHistory(
            durationSeconds: _durationSeconds,
            page: _historyPage,
            cancelToken: token,
          ),
        );
      }

      if (!mounted || generation != _generation) {
        return;
      }

      setState(() {
        _leaderboard = leaderboard;
        _stats = stats;
        _history = history;
      });
    } catch (_) {
      if (!mounted || generation != _generation) {
        return;
      }

      setState(() => _failed = true);
    } finally {
      if (mounted && generation == _generation) {
        setState(() => _loading = false);
      }
    }
  }

  void _changeDuration(int value) {
    if (_durationSeconds == value) return;

    setState(() {
      _durationSeconds = value;
      _historyPage = 1;
    });

    _load();
  }

  void _changePeriod(String value) {
    if (_period == value) return;

    setState(() => _period = value);
    _load();
  }

  void _changePage(int value) {
    if (value < 1) return;

    setState(() => _historyPage = value);
    _load();
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: widget.authenticated ? 3 : 1,
      child: Scaffold(
        appBar: AppBar(
          title: Text(_l10n.rushDashboard),
          actions: [
            IconButton(
              onPressed: _loading ? null : _load,
              icon: const Icon(Icons.refresh),
            ),
          ],
          bottom: TabBar(
            tabs: [
              Tab(
                icon: const Icon(Icons.leaderboard),
                text: _l10n.rushRankings,
              ),
              if (widget.authenticated) ...[
                Tab(icon: const Icon(Icons.bar_chart), text: _l10n.statistics),
                Tab(icon: const Icon(Icons.history), text: _l10n.rushHistory),
              ],
            ],
          ),
        ),
        body: SafeArea(
          child: Column(
            children: [
              const SizedBox(height: 8),
              Wrap(
                spacing: 12,
                children: [
                  for (final duration in [180, 300])
                    ChoiceChip(
                      label: Text(_l10n.rushMinutes(duration ~/ 60)),
                      selected: _durationSeconds == duration,
                      onSelected: (_) => _changeDuration(duration),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Expanded(
                child: _loading
                    ? const Center(child: CircularProgressIndicator())
                    : _failed
                    ? _buildError()
                    : TabBarView(
                        children: [
                          _buildLeaderboard(),
                          if (widget.authenticated) ...[
                            _buildStats(),
                            _buildHistory(),
                          ],
                        ],
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildError() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.error_outline, size: 40),
          const SizedBox(height: 12),
          Text(_l10n.rushLoadFailed),
          TextButton(onPressed: _load, child: Text(_l10n.retry)),
        ],
      ),
    );
  }

  Widget _buildLeaderboard() {
    final data = _leaderboard;

    return Column(
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(
            children: [
              for (final entry in {
                'daily': _l10n.periodDaily,
                'weekly': _l10n.periodWeekly,
                'monthly': _l10n.periodMonthly,
                'alltime': _l10n.periodAllTime,
              }.entries)
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: ChoiceChip(
                    label: Text(entry.value),
                    selected: _period == entry.key,
                    onSelected: (_) => _changePeriod(entry.key),
                  ),
                ),
            ],
          ),
        ),
        if (data?.currentUser != null)
          Card(
            margin: const EdgeInsets.all(12),
            child: ListTile(
              leading: const Icon(Icons.person),
              title: Text(data!.currentUser!.username),
              subtitle: Text(_l10n.yourGlobalRank(data.currentUser!.rank)),
              trailing: Text('${data.currentUser!.score}'),
            ),
          ),
        Expanded(
          child: data == null || data.entries.isEmpty
              ? Center(child: Text(_l10n.noRankingData))
              : ListView.separated(
                  padding: const EdgeInsets.all(12),
                  itemCount: data.entries.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 2),
                  itemBuilder: (context, index) {
                    final entry = data.entries[index];

                    final theme = Theme.of(context);
                    final colors = theme.colorScheme;

                    final medalColor = switch (entry.rank) {
                      1 => const Color(0xFFD4A84F),
                      2 => const Color(0xFF9099A8),
                      3 => const Color(0xFFB8794D),
                      _ => colors.primary,
                    };

                    return Card(
                      elevation: 0,
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                        side: BorderSide(color: colors.outlineVariant),
                      ),
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 6,
                        ),
                        leading: CircleAvatar(
                          backgroundColor: medalColor.withAlpha(35),
                          foregroundColor: medalColor,
                          child: Text(
                            '${entry.rank}',
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                        ),
                        title: Text(
                          entry.username,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        subtitle: entry.countryCode == null
                            ? null
                            : Text(entry.countryCode!),
                        trailing: Text(
                          '${entry.score}',
                          style: theme.textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w800,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  // W16_D8_3_RUSH_STATS
  Widget _buildStats() {
    final stats = _stats;

    if (stats == null) {
      return Center(child: Text(_l10n.rushNoStatistics));
    }

    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            gradient: LinearGradient(
              colors: [colors.primaryContainer, colors.surfaceContainerHighest],
            ),
            border: Border.all(color: colors.outlineVariant),
          ),
          child: Column(
            children: [
              Icon(
                Icons.emoji_events_outlined,
                size: 42,
                color: colors.primary,
              ),
              const SizedBox(height: 12),
              Text(
                _l10n.rushBestScore,
                style: theme.textTheme.titleMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                '${stats.bestScore}',
                style: theme.textTheme.displayMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: colors.primary,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(height: 8),
              Text(_l10n.rushMinutes(_durationSeconds ~/ 60)),
            ],
          ),
        ),
        const SizedBox(height: 16),
        LayoutBuilder(
          builder: (context, constraints) {
            final columns = constraints.maxWidth >= 360 ? 2 : 1;
            final width = (constraints.maxWidth - (columns - 1) * 12) / columns;

            return Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                SizedBox(
                  width: width,
                  child: _rushMetricCard(
                    Icons.sports_esports_outlined,
                    _l10n.rushGamesPlayed,
                    '${stats.totalGames}',
                  ),
                ),
                SizedBox(
                  width: width,
                  child: _rushMetricCard(
                    Icons.check_circle_outline,
                    _l10n.rushSolvedPuzzles,
                    '${stats.totalSolved}',
                  ),
                ),
                SizedBox(
                  width: width,
                  child: _rushMetricCard(
                    Icons.error_outline,
                    _l10n.rushWrongMoves,
                    '${stats.totalWrongMoves}',
                  ),
                ),
                SizedBox(
                  width: width,
                  child: _rushMetricCard(
                    Icons.insights_outlined,
                    _l10n.rushAverageScore,
                    stats.averageScore.toStringAsFixed(2),
                  ),
                ),
              ],
            );
          },
        ),
      ],
    );
  }

  Widget _rushMetricCard(IconData icon, String label, String value) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Container(
      constraints: const BoxConstraints(minHeight: 142),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: colors.primary, size: 24),
          const SizedBox(height: 12),
          Text(
            value,
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w800,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 6),
          Text(
            label,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  String _statusLabel(RushSessionStatus status) {
    return switch (status) {
      RushSessionStatus.active => _l10n.rushTitle,
      RushSessionStatus.timeExpired => _l10n.rushTimeExpired,
      RushSessionStatus.wrongMoveLimitReached => _l10n.rushMistakeLimit,
      RushSessionStatus.puzzlePoolExhausted => _l10n.rushPoolExhausted,
      RushSessionStatus.abandoned => _l10n.rushAbandoned,
    };
  }

  Widget _buildHistory() {
    final history = _history;

    if (history == null || history.entries.isEmpty) {
      return Center(child: Text(_l10n.rushNoHistory));
    }

    final hasNext = history.page * history.pageSize < history.totalCount;

    return Column(
      children: [
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: history.entries.length,
            itemBuilder: (context, index) {
              final entry = history.entries[index];
              final date = entry.completedAtUtc.toLocal();

              final formattedDate = MaterialLocalizations.of(context)
                  .formatMediumDate(date);

              final theme = Theme.of(context);
              final colors = theme.colorScheme;

              return Card(
                elevation: 0,
                margin: const EdgeInsets.only(bottom: 10),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: BorderSide(color: colors.outlineVariant),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          CircleAvatar(
                            backgroundColor: colors.primaryContainer,
                            child: Icon(
                              Icons.bolt_rounded,
                              color: colors.onPrimaryContainer,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _l10n.rushScoreValue(entry.score),
                                  style: theme.textTheme.titleLarge?.copyWith(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                Text(
                                  formattedDate,
                                  style: theme.textTheme.bodySmall,
                                ),
                              ],
                            ),
                          ),
                          Text(
                            _l10n.rushMinutes(entry.durationSeconds ~/ 60),
                            style: theme.textTheme.labelLarge,
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      const Divider(height: 1),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          Chip(
                            avatar: const Icon(Icons.close, size: 16),
                            label: Text(
                              _l10n.rushMistakeValue(entry.wrongMoves),
                            ),
                          ),
                          Chip(
                            avatar: const Icon(Icons.flag_outlined, size: 16),
                            label: Text(_statusLabel(entry.completionReason)),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            IconButton(
              onPressed: _historyPage > 1
                  ? () => _changePage(_historyPage - 1)
                  : null,
              icon: const Icon(Icons.chevron_left),
            ),
            Text(_l10n.rushPageNumber(_historyPage)),
            IconButton(
              onPressed: hasNext ? () => _changePage(_historyPage + 1) : null,
              icon: const Icon(Icons.chevron_right),
            ),
          ],
        ),
      ],
    );
  }

  @override
  void dispose() {
    _generation++;
    _cancelToken?.cancel();
    super.dispose();
  }
}
