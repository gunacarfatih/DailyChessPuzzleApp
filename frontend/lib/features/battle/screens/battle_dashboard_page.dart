import 'package:flutter/material.dart';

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
      appBar: AppBar(title: const Text('Battle istatistikleri')),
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

            if (profile != null) ...[
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      const Icon(Icons.emoji_events_outlined, size: 48),
                      Text(
                        '${profile.rating} Elo',
                        style: Theme.of(context).textTheme.headlineLarge,
                      ),
                      Text('En yüksek Elo: ${profile.peakRating}'),
                    ],
                  ),
                ),
              ),
              _stat('Dereceli maçlar', profile.rankedMatches),
              _stat('Galibiyet', profile.rankedWins),
              _stat('Mağlubiyet', profile.rankedLosses),
              _stat('Beraberlik', profile.rankedDraws),
              _stat('Arkadaş maçları', profile.friendlyMatches),
              _stat('Dereceli arkadaş maçları', profile.rankedFriendlyMatches),
              _stat('Galibiyet serisi', profile.currentWinStreak),
              _stat('En iyi seri', profile.bestWinStreak),
              _stat('Çözülen bulmaca', profile.totalSolvedPuzzles),
              _stat('Atlanan bulmaca', profile.totalSkippedPuzzles),
              _stat('Yanlış hamle', profile.totalWrongMoves),
              _stat('Doğru hamle', profile.totalCorrectMoves),
            ],

            const Divider(),

            Text(
              'Karşılaşma geçmişi',
              style: Theme.of(context).textTheme.titleLarge,
            ),

            DropdownButton<BattleMatchType>(
              isExpanded: true,
              value: _type,
              hint: const Text('Tüm karşılaşmalar'),
              items: BattleMatchType.values
                  .map(
                    (type) =>
                        DropdownMenuItem(value: type, child: Text(type.name)),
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
              child: const Text('Filtreyi temizle'),
            ),

            if (!_loading && _history.isEmpty)
              const Center(child: Text('Karşılaşma bulunamadı.')),

            for (final item in _history)
              Card(
                child: ListTile(
                  title: Text(item.opponentUsername ?? 'Rakip'),
                  subtitle: Text(
                    '${item.opponentPublicId != null && item.opponentUsername != null ? "${BattleLabels.of(context).rematch} · " : ""}'
                    '${item.outcome.name} | '
                    '${item.score.toStringAsFixed(0)} - '
                    '${item.opponentScore.toStringAsFixed(0)}',
                  ),
                  trailing: Text(
                    '${item.ratingChange > 0 ? '+' : ''}'
                    '${item.ratingChange} Elo',
                  ),
                  onTap:
                      item.opponentPublicId == null ||
                          item.opponentUsername == null
                      ? null
                      : () => showBattleInviteDialog(
                          context,
                          SocialUser(
                            publicId: item.opponentPublicId!,
                            username: item.opponentUsername!,
                          ),
                          rematchOfId: item.matchId,
                        ),
                ),
              ),

            if (_hasMore && _history.isNotEmpty)
              OutlinedButton(
                onPressed: _loading ? null : () => _load(append: true),
                child: const Text('Daha fazla göster'),
              ),
          ],
        ),
      ),
    );
  }

  Widget _stat(String title, int value) {
    return ListTile(dense: true, title: Text(title), trailing: Text('$value'));
  }
}
