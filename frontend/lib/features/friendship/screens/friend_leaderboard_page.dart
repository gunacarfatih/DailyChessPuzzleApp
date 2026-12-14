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
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        children: [
          SegmentedButton<String>(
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
              border: OutlineInputBorder(),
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

  Widget _entry(FriendLeaderboardEntry entry) {
    final colors = Theme.of(context).colorScheme;
    final locale = Localizations.localeOf(context).toString();

    final score = NumberFormat.decimalPattern(locale)
        .format(entry.score.round());

    return Card(
      color: entry.isCurrentUser ? colors.primaryContainer : null,
      child: ListTile(
        leading: CircleAvatar(child: Text('${entry.rank}')),
        title: Text(
          entry.user.username,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontWeight: entry.isCurrentUser
                ? FontWeight.bold
                : FontWeight.normal,
          ),
        ),
        subtitle: entry.solvedCount == null
            ? null
            : Text(
                AppLocalizations.of(context)
                    .socialSolvedCount(entry.solvedCount!),
              ),
        trailing: Text(
          score,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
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
                  child: ListView.builder(
                    padding: const EdgeInsets.all(12),
                    physics: const AlwaysScrollableScrollPhysics(),
                    itemCount: entries.length,
                    itemBuilder: (_, index) => _entry(entries[index]),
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
