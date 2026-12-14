import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../shared/widgets/game_puzzle_board.dart';
import '../models/battle.dart';
import '../providers/battle_provider.dart';

class BattleMatchView extends StatelessWidget {
  const BattleMatchView({super.key});

  String _clock(int seconds) {
    final minutes = (seconds ~/ 60).toString().padLeft(2, '0');
    final remainder = (seconds % 60).toString().padLeft(2, '0');
    return '$minutes:$remainder';
  }

  Future<void> _confirm(
    BuildContext context,
    String title,
    String description,
    Future<bool> Function() action,
  ) async {
    final accepted = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(title),
        content: Text(description),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Vazgeç'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Onayla'),
          ),
        ],
      ),
    );

    if (accepted == true && context.mounted) {
      await action();
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<BattleProvider>();
    final session = provider.session;

    if (session == null) {
      return const SizedBox.shrink();
    }

    if (session.isCompleted) {
      return _result(context, session);
    }

    final puzzle = session.puzzle;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _playerCard(context, 'Rakip', session.opponent),

        const SizedBox(height: 12),

        Text(
          _clock(provider.remainingSeconds),
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.headlineLarge,
        ),

        Text(
          provider.isConnected ? 'Bağlantı aktif' : 'Yeniden bağlanılıyor...',
          textAlign: TextAlign.center,
        ),

        if (provider.reconnectRemainingSeconds > 0)
          Text(
            'Yeniden bağlanma: '
            '${provider.reconnectRemainingSeconds} sn',
            textAlign: TextAlign.center,
          ),

        const SizedBox(height: 16),

        if (session.isWaiting) ...[
          const Text(
            'Rakip bulundu. Karşılaşmaya hazır mısın?',
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: provider.canReady ? () => provider.ready() : null,
            child: const Text('Hazırım'),
          ),
        ] else if (puzzle != null) ...[
          AspectRatio(
            aspectRatio: 1,
            child: GamePuzzleBoard(
              key: ValueKey(
                '${session.matchId}_${puzzle.position}_${puzzle.puzzleId}',
              ),
              fen: puzzle.fen,
              playedMoves: puzzle.playedMoves,
              enabled: provider.canMove,
              onMove: provider.submitMove,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Bulmaca ${puzzle.position} | '
            'Kalan puan: ${puzzle.remainingScore.toStringAsFixed(0)}',
            textAlign: TextAlign.center,
          ),
        ] else
          const Padding(
            padding: EdgeInsets.all(24),
            child: Text(
              'Karşılaşmanın tamamlanması bekleniyor.',
              textAlign: TextAlign.center,
            ),
          ),

        const SizedBox(height: 12),
        _playerCard(context, 'Sen', session.player),

        if (session.isActive) ...[
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: provider.canSkip ? () => provider.skip() : null,
                  child: const Text('Bulmacayı atla'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton(
                  onPressed: provider.canForfeit
                      ? () => _confirm(
                          context,
                          'Teslim ol?',
                          'Karşılaşmayı kaybetmiş sayılacaksın.',
                          provider.forfeit,
                        )
                      : null,
                  child: const Text('Teslim ol'),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _playerCard(BuildContext context, String title, BattlePlayer player) {
    return Card(
      child: ListTile(
        leading: Icon(
          player.isConnected ? Icons.person : Icons.person_off_outlined,
          color: player.isConnected
              ? Colors.green
              : Theme.of(context).colorScheme.outline,
        ),
        title: Text('$title - ${player.rating} Elo'),
        subtitle: Text(
          'Çözülen: ${player.solvedCount} | '
          'Yanlış: ${player.wrongMoves} | '
          'Atlanan: ${player.skippedCount}',
        ),
        trailing: Text(
          player.score.toStringAsFixed(0),
          style: Theme.of(context).textTheme.headlineSmall,
        ),
      ),
    );
  }

  Widget _result(BuildContext context, BattleSession session) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            const Icon(Icons.emoji_events_outlined, size: 48),
            const SizedBox(height: 12),
            Text(
              'Karşılaşma tamamlandı',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 12),
            Text(session.outcome?.name ?? session.status.name),
            const SizedBox(height: 12),
            _playerCard(context, 'Sen', session.player),
            _playerCard(context, 'Rakip', session.opponent),
          ],
        ),
      ),
    );
  }
}
