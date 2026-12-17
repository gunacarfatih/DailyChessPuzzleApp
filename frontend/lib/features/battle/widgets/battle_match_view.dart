import 'package:flutter/material.dart';

import '../../../l10n/generated/app_localizations.dart';

import 'package:dartchess/dartchess.dart';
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
        _playerCard(
          context,
          AppLocalizations.of(context).battleOpponent,
          session.opponent,
        ),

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
          _BattleTurnIndicator(
            fen: puzzle.fen,
            playedMoves: puzzle.playedMoves,
          ),
          const SizedBox(height: 8),
          const _BattleBoard(),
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
        _playerCard(
          context,
          AppLocalizations.of(context).battleYou,
          session.player,
        ),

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

  // W16_D5_4_RESULT
  Widget _result(BuildContext context, BattleSession session) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    final l10n = AppLocalizations.of(context);

    return Card(
      elevation: 0,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: BorderSide(color: colors.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  colors.primaryContainer,
                  colors.surfaceContainerHighest,
                ],
              ),
            ),
            child: Column(
              children: [
                Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: colors.primary.withAlpha(25),
                  ),
                  child: Icon(
                    Icons.emoji_events_outlined,
                    size: 44,
                    color: colors.primary,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  l10n.battleCompleted,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: colors.surface.withAlpha(180),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    session.outcome?.name ?? session.status.name,
                    style: theme.textTheme.titleSmall,
                  ),
                ),
                const SizedBox(height: 24),
                Row(
                  children: [
                    Expanded(
                      child: _resultScore(
                        context,
                        l10n.battleYou,
                        session.player,
                        colors.primary,
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      child: Text(':', style: theme.textTheme.headlineMedium),
                    ),
                    Expanded(
                      child: _resultScore(
                        context,
                        l10n.battleOpponent,
                        session.opponent,
                        colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (session.type != BattleMatchType.friendly &&
              session.outcome != BattleOutcome.cancelled)
            _ratingResult(context, session),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                _resultMetric(
                  context,
                  l10n.battleSolved,
                  session.player.solvedCount,
                  session.opponent.solvedCount,
                  Icons.check_circle_outline,
                ),
                const Divider(height: 24),
                _resultMetric(
                  context,
                  l10n.battleWrong,
                  session.player.wrongMoves,
                  session.opponent.wrongMoves,
                  Icons.close_rounded,
                ),
                const Divider(height: 24),
                _resultMetric(
                  context,
                  l10n.battleSkipped,
                  session.player.skippedCount,
                  session.opponent.skippedCount,
                  Icons.skip_next_outlined,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _ratingResult(BuildContext context, BattleSession session) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final l10n = AppLocalizations.of(context);

    if (!session.hasFinalRating) {
      return Padding(
        padding: const EdgeInsets.all(16),
        child: Text(
          l10n.battleRatingPending,
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyMedium,
        ),
      );
    }

    final change = session.ratingChange!;
    final accent = change > 0
        ? Colors.green.shade500
        : change < 0
        ? colors.error
        : colors.onSurfaceVariant;

    final signed = change > 0 ? '+$change' : '$change';

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: colors.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Column(
        children: [
          Text(l10n.battleRatingChange, style: theme.textTheme.titleSmall),
          const SizedBox(height: 8),
          Text(
            '$signed Elo',
            style: theme.textTheme.headlineMedium?.copyWith(
              color: accent,
              fontWeight: FontWeight.bold,
            ),
          ),
          const Divider(height: 32),
          Text(l10n.battleCurrentRating),
          const SizedBox(height: 4),
          Text(
            '${session.ratingAfter} Elo',
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '${session.ratingBefore} → ${session.ratingAfter}',
            style: theme.textTheme.bodyMedium,
          ),
        ],
      ),
    );
  }

  Widget _resultScore(
    BuildContext context,
    String label,
    BattlePlayer player,
    Color accent,
  ) {
    final theme = Theme.of(context);

    return Column(
      children: [
        Text(
          label,
          textAlign: TextAlign.center,
          style: theme.textTheme.titleMedium,
        ),
        const SizedBox(height: 8),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            player.score.toStringAsFixed(0),
            style: theme.textTheme.displaySmall?.copyWith(
              fontWeight: FontWeight.bold,
              color: accent,
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text('${player.rating} Elo', style: theme.textTheme.bodySmall),
      ],
    );
  }

  Widget _resultMetric(
    BuildContext context,
    String label,
    int playerValue,
    int opponentValue,
    IconData icon,
  ) {
    final theme = Theme.of(context);

    return Row(
      children: [
        SizedBox(
          width: 52,
          child: Text(
            '$playerValue',
            textAlign: TextAlign.center,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
              color: theme.colorScheme.primary,
            ),
          ),
        ),
        Expanded(
          child: Column(
            children: [
              Icon(icon, size: 20, color: theme.colorScheme.onSurfaceVariant),
              const SizedBox(height: 4),
              Text(
                label,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall,
              ),
            ],
          ),
        ),
        SizedBox(
          width: 52,
          child: Text(
            '$opponentValue',
            textAlign: TextAlign.center,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ],
    );
  }
}

// W16_D3_3: Isolate the board from unrelated provider updates.
class _BattleBoard extends StatelessWidget {
  const _BattleBoard();

  @override
  Widget build(BuildContext context) {
    return Selector<
      BattleProvider,
      ({
        String? matchId,
        String? boardKey,
        String? fen,
        List<String> playedMoves,
        bool enabled,
        BattleSession? move,
      })
    >(
      selector: (_, provider) {
        final session = provider.session;
        final puzzle = session?.puzzle;

        return (
          matchId: session?.matchId,
          boardKey: session == null || puzzle == null
              ? null
              : '${session.matchId}_${puzzle.position}_${puzzle.puzzleId}',
          fen: puzzle?.fen,
          playedMoves: List<String>.unmodifiable(
            puzzle?.playedMoves ?? const <String>[],
          ),
          enabled: provider.canMove,
          move: provider.localMove,
        );
      },
      shouldRebuild: (previous, next) {
        if (previous.move != next.move ||
            previous.boardKey != next.boardKey ||
            previous.fen != next.fen ||
            previous.enabled != next.enabled ||
            previous.playedMoves.length != next.playedMoves.length) {
          return true;
        }

        for (var i = 0; i < previous.playedMoves.length; i++) {
          if (previous.playedMoves[i] != next.playedMoves[i]) {
            return true;
          }
        }

        return false;
      },
      builder: (context, state, _) {
        final fen = state.fen;
        final boardKey = state.boardKey;

        if (fen == null || boardKey == null) {
          return const SizedBox.shrink();
        }

        return AspectRatio(
          aspectRatio: 1,
          child: GamePuzzleBoard(
            key: ValueKey(state.matchId),
            enhancedFeedback: true,
            puzzleIdentity: boardKey,
            feedbackVersion: state.move?.player.actionVersion,
            moveCorrect: state.move?.isCorrect,
            puzzleSolved: state.move?.puzzleSolved ?? false,
            fen: fen,
            playedMoves: state.playedMoves,
            enabled: state.enabled,
            onMove: context.read<BattleProvider>().submitMove,
          ),
        );
      },
    );
  }
}

class _BattleTurnIndicator extends StatelessWidget {
  const _BattleTurnIndicator({required this.fen, required this.playedMoves});

  final String fen;
  final List<String> playedMoves;

  @override
  Widget build(BuildContext context) {
    Side? turn;

    try {
      Position position = Chess.fromSetup(Setup.parseFen(fen));

      for (final uci in playedMoves) {
        final move = Move.parse(uci);

        if (move == null || !position.isLegal(move)) {
          throw const FormatException('Invalid move history');
        }

        position = position.play(move);
      }

      turn = position.turn;
    } catch (_) {
      turn = null;
    }

    final l10n = AppLocalizations.of(context);

    final white = turn == Side.white;
    final theme = Theme.of(context);

    return SizedBox(
      height: 44,
      child: turn == null
          ? const SizedBox.shrink()
          : DecoratedBox(
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: theme.colorScheme.outlineVariant),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 18,
                    height: 18,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: white ? Colors.white : Colors.black,
                      border: Border.all(color: Colors.grey),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    white ? l10n.battleWhiteToMove : l10n.battleBlackToMove,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}
