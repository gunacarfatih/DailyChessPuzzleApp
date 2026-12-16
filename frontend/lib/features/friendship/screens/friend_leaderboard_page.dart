import 'package:flutter/material.dart';

import '../../../l10n/generated/app_localizations.dart';

import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../models/friend_leaderboard.dart';
import '../providers/friendship_provider.dart';
import '../widgets/social_list_state.dart';

class FriendLeaderboardPage extends StatefulWidget {
  const FriendLeaderboardPage({super.key});

  @override
  State<FriendLeaderboardPage> createState() => _FriendLeaderboardPageState();
}

class _FriendLeaderboardPageState extends State<FriendLeaderboardPage> {
  String _mode = 'daily';
  String _period = 'daily';
  int _duration = 180;

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _refresh();
    });
  }

  Future<void> _refresh() async {
    await context.read<FriendshipProvider>().loadLeaderboard(
      mode: _mode,
      period: _period,
      durationSeconds: _mode == 'rush' ? _duration : null,
    );
  }

  Widget _filters(bool loading) {
    final colors = Theme.of(context).colorScheme;

    return Container(
      margin: const EdgeInsets.fromLTRB(12, 12, 12, 4),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SegmentedButton<String>(
            showSelectedIcon: false,
            segments: [
              ButtonSegment(
                value: 'daily',
                label: Text(AppLocalizations.of(context).socialDailyPuzzle),
              ),
              ButtonSegment(
                value: 'rush',
                label: Text(AppLocalizations.of(context).socialPuzzleRush),
              ),
            ],
            selected: {_mode},
            onSelectionChanged: loading
                ? null
                : (values) {
                    setState(() => _mode = values.first);
                    _refresh();
                  },
          ),
          if (_mode == 'rush') ...[
            const SizedBox(height: 12),
            SegmentedButton<int>(
              showSelectedIcon: false,
              segments: [
                ButtonSegment(
                  value: 180,
                  label: Text(AppLocalizations.of(context).socialThreeMinutes),
                ),
                ButtonSegment(
                  value: 300,
                  label: Text(AppLocalizations.of(context).socialFiveMinutes),
                ),
              ],
              selected: {_duration},
              onSelectionChanged: loading
                  ? null
                  : (values) {
                      setState(() => _duration = values.first);
                      _refresh();
                    },
            ),
          ],
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: _period,
            decoration: InputDecoration(
              labelText: AppLocalizations.of(context).socialPeriod,
              prefixIcon: const Icon(Icons.calendar_today_outlined),
              filled: true,
              fillColor: colors.surface,
              isDense: true,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            items: [
              DropdownMenuItem(
                value: 'daily',
                child: Text(AppLocalizations.of(context).socialDaily),
              ),
              DropdownMenuItem(
                value: 'weekly',
                child: Text(AppLocalizations.of(context).socialWeekly),
              ),
              DropdownMenuItem(
                value: 'monthly',
                child: Text(AppLocalizations.of(context).socialMonthly),
              ),
              DropdownMenuItem(
                value: 'alltime',
                child: Text(AppLocalizations.of(context).socialAllTime),
              ),
            ],
            onChanged: loading
                ? null
                : (value) {
                    if (value == null) return;
                    setState(() => _period = value);
                    _refresh();
                  },
          ),
        ],
      ),
    );
  }

  Color _rankColor(int rank) {
    return switch (rank) {
      1 => const Color(0xFFD4AF37),
      2 => const Color(0xFF94A3B8),
      3 => const Color(0xFFCD7F32),
      _ => Theme.of(context).colorScheme.primary,
    };
  }

  String _score(FriendLeaderboardEntry entry) {
    final locale = Localizations.localeOf(context).toString();

    return NumberFormat.decimalPattern(locale).format(entry.score.round());
  }

  Widget _avatar(FriendLeaderboardEntry entry, {double radius = 22}) {
    final colors = Theme.of(context).colorScheme;
    final name = entry.user.username.trim();

    return CircleAvatar(
      radius: radius,
      backgroundColor: colors.primaryContainer,
      foregroundColor: colors.onPrimaryContainer,
      child: Text(
        name.isEmpty ? '?' : name.characters.first.toUpperCase(),
        style: TextStyle(fontSize: radius * 0.85, fontWeight: FontWeight.bold),
      ),
    );
  }

  Widget _podiumCard(FriendLeaderboardEntry entry) {
    final colors = Theme.of(context).colorScheme;
    final accent = _rankColor(entry.rank);
    final first = entry.rank == 1;

    return Container(
      height: first ? 210 : 184,
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 12),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [accent.withValues(alpha: 0.22), colors.surfaceContainerLow],
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: entry.isCurrentUser
              ? colors.primary
              : accent.withValues(alpha: 0.55),
          width: entry.isCurrentUser ? 2 : 1,
        ),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            first ? Icons.emoji_events : Icons.military_tech,
            color: accent,
            size: first ? 32 : 25,
          ),
          const SizedBox(height: 8),
          _avatar(entry, radius: first ? 25 : 21),
          const SizedBox(height: 8),
          Text(
            entry.user.username,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12),
          ),
          const SizedBox(height: 5),
          Text(
            _score(entry),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: colors.onSurface,
              fontWeight: FontWeight.bold,
              fontSize: first ? 18 : 15,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            '#${entry.rank}',
            style: TextStyle(
              color: colors.onSurfaceVariant,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _podium(List<FriendLeaderboardEntry> entries) {
    final ordered = [...entries]..sort((a, b) => a.rank.compareTo(b.rank));

    final top = ordered.take(3).toList();

    final displayed = top.length == 3 ? [top[1], top[0], top[2]] : top;

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (var index = 0; index < displayed.length; index++) ...[
            if (index > 0) const SizedBox(width: 8),
            Expanded(child: _podiumCard(displayed[index])),
          ],
        ],
      ),
    );
  }

  Widget _entry(FriendLeaderboardEntry entry) {
    final colors = Theme.of(context).colorScheme;
    final accent = _rankColor(entry.rank);

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: entry.isCurrentUser
            ? colors.primaryContainer
            : colors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: entry.isCurrentUser ? colors.primary : colors.outlineVariant,
          width: entry.isCurrentUser ? 1.5 : 1,
        ),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 32,
            child: Text(
              '${entry.rank}',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: entry.rank <= 3 ? accent : colors.onSurfaceVariant,
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
          ),
          const SizedBox(width: 8),
          _avatar(entry),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  entry.user.username,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: entry.isCurrentUser
                        ? colors.onPrimaryContainer
                        : colors.onSurface,
                  ),
                ),
                if (entry.solvedCount != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    AppLocalizations.of(context)
                        .socialSolvedCount(entry.solvedCount!),
                    style: TextStyle(
                      fontSize: 12,
                      color: entry.isCurrentUser
                          ? colors.onPrimaryContainer
                          : colors.onSurfaceVariant,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            _score(entry),
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 16,
              color: entry.isCurrentUser
                  ? colors.onPrimaryContainer
                  : colors.primary,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<FriendshipProvider>();

    final loading = provider.isLoading(FriendshipSection.leaderboard);

    final error = provider.errorFor(FriendshipSection.leaderboard);

    final data = provider.leaderboard;

    final matchesFilter =
        data != null &&
        data.mode == _mode &&
        data.period == _period &&
        data.durationSeconds == (_mode == 'rush' ? _duration : null);

    final entries = matchesFilter ? data.entries : <FriendLeaderboardEntry>[];

    final currentUser = matchesFilter ? data.currentUser : null;

    final showCurrentUser =
        currentUser != null && !entries.any((entry) => entry.isCurrentUser);

    return Column(
      children: [
        _filters(loading),
        if (loading) const LinearProgressIndicator(),
        Expanded(
          child: loading && entries.isEmpty
              ? const Center(child: CircularProgressIndicator())
              : error != null
              ? SocialListState(
                  message: AppLocalizations.of(context)
                      .socialRankingsLoadFailed,
                  icon: Icons.error_outline,
                  onRetry: _refresh,
                )
              : entries.isEmpty
              ? SocialListState(
                  message: AppLocalizations.of(context).socialNoRankings,
                  icon: Icons.leaderboard_outlined,
                  onRetry: _refresh,
                )
              : RefreshIndicator(
                  onRefresh: _refresh,
                  child: ListView(
                    padding: const EdgeInsets.all(12),
                    physics: const AlwaysScrollableScrollPhysics(),
                    children: [
                      _podium(entries),
                      for (final entry in entries.skip(3)) _entry(entry),
                    ],
                  ),
                ),
        ),
        if (showCurrentUser)
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: _entry(currentUser),
            ),
          ),
      ],
    );
  }
}
