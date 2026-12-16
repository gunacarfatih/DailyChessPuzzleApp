import 'package:flutter/material.dart';

import '../../../l10n/generated/app_localizations.dart';

import '../models/battle.dart';
import '../services/battle_api_service.dart';
import '../../friendship/models/social_user.dart';
import '../widgets/battle_invite_dialog.dart';
import '../widgets/battle_labels.dart';

class BattleDashboardPage extends StatefulWidget {
  const BattleDashboardPage({super.key});

  @override
  State<BattleDashboardPage> createState() => _BattleDashboardPageState();
}

class _BattleDashboardPageState extends State<BattleDashboardPage> {
  final _api = BattleApiService();

  BattleProfile? _profile;
  final List<BattleHistoryItem> _history = [];

  bool _loading = false;
  bool _hasMore = true;
  String? _error;
  int _page = 1;

  BattleMatchType? _type;
  bool _showHistory = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load({bool append = false}) async {
    if (_loading || !_api.isCurrentSession) return;

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      if (!append) {
        final profile = await _api.getProfile();

        if (!mounted || !_api.isCurrentSession) return;

        if (!profile.success || profile.data == null) {
          throw StateError(profile.errorCode ?? 'BATTLE_PROFILE_FAILED');
        }

        _profile = profile.data;
      }

      final page = append ? _page + 1 : 1;

      final response = await _api.getHistory(
        page: page,
        pageSize: 20,
        type: _type,
      );

      if (!mounted || !_api.isCurrentSession) return;

      if (!response.success || response.data == null) {
        throw StateError(response.errorCode ?? 'BATTLE_HISTORY_FAILED');
      }

      final items = response.data!;

      setState(() {
        if (!append) _history.clear();

        for (final item in items) {
          if (!_history.any((old) => old.matchId == item.matchId)) {
            _history.add(item);
          }
        }

        _page = page;
        _hasMore = items.length == 20;
      });
    } catch (error) {
      if (mounted && _api.isCurrentSession) {
        setState(() => _error = error.toString());
      }
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final profile = _profile;

    return Scaffold(
      appBar: AppBar(
        title: Text(AppLocalizations.of(context).battleStatistics),
      ),
      body: RefreshIndicator(
        onRefresh: () => _load(),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          children: [
            if (_loading) const LinearProgressIndicator(),

            if (_error != null)
              ListTile(
                title: Text(_error!),
                trailing: IconButton(
                  onPressed: _loading ? null : () => _load(),
                  icon: const Icon(Icons.refresh),
                ),
              ),

            SegmentedButton<bool>(
              segments: [
                ButtonSegment(
                  value: false,
                  icon: const Icon(Icons.bar_chart_rounded),
                  label: Text(AppLocalizations.of(context).battleStatistics),
                ),
                ButtonSegment(
                  value: true,
                  icon: const Icon(Icons.history_rounded),
                  label: Text(AppLocalizations.of(context).battleHistory),
                ),
              ],
              selected: {_showHistory},
              showSelectedIcon: false,
              onSelectionChanged: (selection) {
                setState(() => _showHistory = selection.first);
              },
            ),
            const SizedBox(height: 16),

            if (!_showHistory && profile != null) ...[
              // W16_D5_STATS
              _ratingCard(profile),
              const SizedBox(height: 16),
              _sectionTitle(AppLocalizations.of(context).battleRankedSection),
              _statsGrid([
                _stat(
                  AppLocalizations.of(context).battleRankedGames,
                  profile.rankedMatches,
                  icon: Icons.sports_esports_outlined,
                ),
                _stat(
                  AppLocalizations.of(context).battleWins,
                  profile.rankedWins,
                  icon: Icons.emoji_events_outlined,
                  color: Colors.green,
                ),
                _stat(
                  AppLocalizations.of(context).battleLosses,
                  profile.rankedLosses,
                  icon: Icons.close_rounded,
                  color: Colors.redAccent,
                ),
                _stat(
                  AppLocalizations.of(context).battleDraws,
                  profile.rankedDraws,
                  icon: Icons.balance_outlined,
                ),
              ]),
              _performanceCard(profile),
              const SizedBox(height: 16),
              _sectionTitle(AppLocalizations.of(context).battleStreaksSection),
              _statsGrid([
                _stat(
                  AppLocalizations.of(context).battleWinStreak,
                  profile.currentWinStreak,
                  icon: Icons.local_fire_department_outlined,
                ),
                _stat(
                  AppLocalizations.of(context).battleBestStreak,
                  profile.bestWinStreak,
                  icon: Icons.star_outline,
                ),
                _stat(
                  AppLocalizations.of(context).battleFriendlyGames,
                  profile.friendlyMatches,
                  icon: Icons.people_outline,
                ),
                _stat(
                  AppLocalizations.of(context).battleRankedFriendlyGames,
                  profile.rankedFriendlyMatches,
                  icon: Icons.groups_outlined,
                ),
              ]),
              const SizedBox(height: 16),
              _sectionTitle(
                AppLocalizations.of(context).battlePuzzlePerformance,
              ),
              _statsGrid([
                _stat(
                  AppLocalizations.of(context).battleSolvedPuzzles,
                  profile.totalSolvedPuzzles,
                  icon: Icons.check_circle_outline,
                  color: Colors.green,
                ),
                _stat(
                  AppLocalizations.of(context).battleSkippedPuzzles,
                  profile.totalSkippedPuzzles,
                  icon: Icons.skip_next_outlined,
                ),
                _stat(
                  AppLocalizations.of(context).battleCorrectMoves,
                  profile.totalCorrectMoves,
                  icon: Icons.check_rounded,
                  color: Colors.green,
                ),
                _stat(
                  AppLocalizations.of(context).battleWrongMoves,
                  profile.totalWrongMoves,
                  icon: Icons.close_rounded,
                  color: Colors.redAccent,
                ),
              ]),
            ],

            if (_showHistory) ...[
              DropdownButton<BattleMatchType>(
                isExpanded: true,
                value: _type,
                hint: Text(AppLocalizations.of(context).battleAllMatches),
                items: BattleMatchType.values
                    .map(
                      (type) => DropdownMenuItem(
                        value: type,
                        child: Text(
                          BattleLabels.of(context).matchType(type.name),
                        ),
                      ),
                    )
                    .toList(),
                onChanged: _loading
                    ? null
                    : (value) {
                        setState(() => _type = value);
                        _load();
                      },
              ),

              TextButton(
                onPressed: _loading
                    ? null
                    : () {
                        setState(() => _type = null);
                        _load();
                      },
                child: Text(AppLocalizations.of(context).battleClearFilter),
              ),

              if (!_loading && _history.isEmpty)
                Center(
                  child: Text(AppLocalizations.of(context).battleNoMatches),
                ),

              for (final item in _history) _historyCard(item),

              if (_hasMore && _history.isNotEmpty)
                OutlinedButton(
                  onPressed: _loading ? null : () => _load(append: true),
                  child: Text(AppLocalizations.of(context).battleLoadMore),
                ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _sectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 12),
      child: Text(
        title,
        style: Theme.of(context).textTheme.titleMedium
            ?.copyWith(fontWeight: FontWeight.bold),
      ),
    );
  }

  Widget _ratingCard(BattleProfile profile) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Card(
      color: colors.primaryContainer,
      elevation: 0,
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Icon(
              Icons.emoji_events_outlined,
              size: 42,
              color: colors.onPrimaryContainer,
            ),
            const SizedBox(height: 8),
            Text(
              '${profile.rating}',
              style: theme.textTheme.displayMedium?.copyWith(
                fontWeight: FontWeight.bold,
                color: colors.onPrimaryContainer,
              ),
            ),
            Text(
              'ELO',
              style: theme.textTheme.labelLarge?.copyWith(
                letterSpacing: 3,
                color: colors.onPrimaryContainer,
              ),
            ),
            const SizedBox(height: 16),
            Divider(color: colors.onPrimaryContainer.withAlpha(45)),
            Text(
              '${AppLocalizations.of(context).battlePeakRating}: ${profile.peakRating}',
              style: TextStyle(color: colors.onPrimaryContainer),
            ),
          ],
        ),
      ),
    );
  }

  Widget _statsGrid(List<Widget> children) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 650 ? 4 : 2;
        const gap = 10.0;
        final width = (constraints.maxWidth - gap * (columns - 1)) / columns;

        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final child in children) SizedBox(width: width, child: child),
          ],
        );
      },
    );
  }

  Widget _stat(
    String title,
    int value, {
    IconData icon = Icons.bar_chart_rounded,
    Color? color,
  }) {
    final theme = Theme.of(context);
    final accent = color ?? theme.colorScheme.primary;

    return Card(
      margin: EdgeInsets.zero,
      elevation: 0,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: accent, size: 24),
            const SizedBox(height: 10),
            Text(
              '$value',
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            Text(title, style: theme.textTheme.bodySmall),
          ],
        ),
      ),
    );
  }

  Widget _performanceCard(BattleProfile profile) {
    final total =
        profile.rankedWins + profile.rankedLosses + profile.rankedDraws;

    final winRate = total == 0 ? 0.0 : profile.rankedWins / total;
    final lossRate = total == 0 ? 0.0 : profile.rankedLosses / total;
    final drawRate = total == 0 ? 0.0 : profile.rankedDraws / total;

    return Card(
      elevation: 0,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${AppLocalizations.of(context).battleWinRate}: ${(winRate * 100).toStringAsFixed(1)}%',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 12),
            _performanceBar(
              AppLocalizations.of(context).battleWins,
              winRate,
              Colors.green,
            ),
            _performanceBar(
              AppLocalizations.of(context).battleLosses,
              lossRate,
              Colors.redAccent,
            ),
            _performanceBar(
              AppLocalizations.of(context).battleDraws,
              drawRate,
              Colors.blueGrey,
            ),
          ],
        ),
      ),
    );
  }

  Widget _performanceBar(String label, double value, Color color) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(label),
              Text('%${(value * 100).toStringAsFixed(1)}'),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: value,
              minHeight: 8,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  // W16_D8_2_HISTORY_CARD
  Widget _historyCard(BattleHistoryItem item) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final l10n = AppLocalizations.of(context);

    final username = item.opponentUsername ?? l10n.battleOpponent;

    final outcomeName = item.outcome.name.toLowerCase();

    final isWin =
        outcomeName == 'win' ||
        outcomeName == 'won' ||
        outcomeName == 'victory';

    final isLoss =
        outcomeName == 'loss' ||
        outcomeName == 'lost' ||
        outcomeName == 'defeat';

    final accent = isWin
        ? Colors.green
        : isLoss
        ? colors.error
        : colors.onSurfaceVariant;

    final outcomeLabel = isWin
        ? l10n.battleWins
        : isLoss
        ? l10n.battleLosses
        : outcomeName == 'draw'
        ? l10n.battleDraws
        : item.outcome.name;

    final outcomeIcon = isWin
        ? Icons.emoji_events_outlined
        : isLoss
        ? Icons.close_rounded
        : Icons.horizontal_rule_rounded;

    final date = item.completedAtUtc.toLocal();

    final dateText = MaterialLocalizations.of(context).formatShortDate(date);

    final timeText = MaterialLocalizations.of(context)
        .formatTimeOfDay(TimeOfDay.fromDateTime(date));

    final duration = Duration(seconds: item.durationSeconds);

    final durationText =
        '${duration.inMinutes}:'
        '${(duration.inSeconds % 60).toString().padLeft(2, '0')}';

    final canRematch =
        item.opponentPublicId != null && item.opponentUsername != null;

    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 8),
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: colors.outlineVariant),
      ),
      child: Container(
        decoration: BoxDecoration(
          border: Border(left: BorderSide(color: accent, width: 4)),
        ),
        padding: const EdgeInsets.all(10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 17,
                  backgroundColor: accent.withAlpha(28),
                  foregroundColor: accent,
                  child: Icon(outcomeIcon, size: 18),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        username,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        outcomeLabel,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: accent,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                _ratingDelta(item.ratingChange),
              ],
            ),
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 10),
              decoration: BoxDecoration(
                color: colors.surfaceContainerHighest.withAlpha(110),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                '${item.score.toStringAsFixed(0)}'
                '  -  '
                '${item.opponentScore.toStringAsFixed(0)}',
                textAlign: TextAlign.center,
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 10,
              runSpacing: 4,
              children: [
                _historyMeta(Icons.calendar_today_outlined, dateText),
                _historyMeta(Icons.schedule_outlined, timeText),
                _historyMeta(Icons.timer_outlined, durationText),
                _historyMeta(
                  Icons.sports_esports_outlined,
                  BattleLabels.of(context).matchType(item.type.name),
                ),
                _historyMeta(
                  Icons.trending_up,
                  '${item.ratingBefore} → ${item.ratingAfter}',
                ),
              ],
            ),
            if (canRematch) ...[
              const SizedBox(height: 6),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  icon: const Icon(Icons.replay_rounded),
                  label: Text(BattleLabels.of(context).rematch),
                  onPressed: () => showBattleInviteDialog(
                    context,
                    SocialUser(
                      publicId: item.opponentPublicId!,
                      username: item.opponentUsername!,
                    ),
                    rematchOfId: item.matchId,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _historyMeta(IconData icon, String value) {
    final theme = Theme.of(context);

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 15, color: theme.colorScheme.onSurfaceVariant),
        const SizedBox(width: 5),
        Text(
          value,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }

  Widget _ratingDelta(int value) {
    final color = value > 0
        ? Colors.green
        : value < 0
        ? Colors.redAccent
        : Theme.of(context).colorScheme.onSurfaceVariant;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: color.withAlpha(25),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        '${value > 0 ? '+' : ''}$value Elo',
        style: TextStyle(color: color, fontWeight: FontWeight.bold),
      ),
    );
  }
}
