import 'package:flutter/material.dart';
import 'package:dartchess/dartchess.dart';

import '../../../l10n/generated/app_localizations.dart';

import 'package:provider/provider.dart';

import '../../../core/storage/auth_storage.dart';
import '../../../providers/auth_provider.dart';
import '../models/rush_session_status.dart';
import '../providers/rush_provider.dart';
import '../widgets/rush_board.dart';
import 'rush_dashboard_page.dart';

class RushPage extends StatelessWidget {
  const RushPage({super.key, required this.clientId});

  final String clientId;

  @override
  Widget build(BuildContext context) {
    final generation = context.select<AuthProvider, int>(
      (auth) => auth.sessionGeneration,
    );

    final auth = context.watch<AuthProvider>();

    final ownerKey = auth.isLoggedIn
        ? 'user_${auth.userId}'
        : 'guest_$clientId';

    return ChangeNotifierProvider(
      key: ValueKey('$generation-$ownerKey'),
      create: (_) =>
          RushProvider(clientId: clientId, ownerKey: ownerKey)..restore(),
      child: _RushView(generation: AuthStorage.instance.sessionGeneration),
    );
  }
}

class _RushView extends StatefulWidget {
  const _RushView({required this.generation});

  final int generation;

  @override
  State<_RushView> createState() => _RushViewState();
}

class _RushViewState extends State<_RushView> with WidgetsBindingObserver {
  AppLocalizations get _l10n => AppLocalizations.of(context);

  int _durationSeconds = 180;
  bool _expiryRequested = false;

  bool get _authIsCurrent =>
      AuthStorage.instance.sessionGeneration == widget.generation;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed || !mounted || !_authIsCurrent) {
      return;
    }

    final provider = context.read<RushProvider>();

    if (provider.isActive && !provider.isBusy) {
      provider.refresh();
    }
  }

  String _formatTime(int seconds) {
    final minutes = (seconds ~/ 60).toString().padLeft(2, '0');
    final remainder = (seconds % 60).toString().padLeft(2, '0');

    return '$minutes:$remainder';
  }

  Future<void> _start(RushProvider provider) async {
    _expiryRequested = false;
    await provider.start(_durationSeconds);
  }

  bool _leaving = false;

  Future<void> _confirmLeave(RushProvider provider) async {
    if (_leaving || !provider.isActive) return;
    _leaving = true;
    final id = provider.session!.sessionId;
    final navigator = Navigator.of(context);
    try {
      final leave = await showDialog<bool>(
        context: context,
        builder: (dialog) => AlertDialog(
          title: Text(_l10n.rushLeaveTitle),
          content: Text(_l10n.rushLeaveBody),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialog, false),
              child: Text(_l10n.rushLeaveContinue),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialog, true),
              child: Text(_l10n.rushLeaveConfirm),
            ),
          ],
        ),
      );
      if (!mounted ||
          !_authIsCurrent ||
          leave != true ||
          provider.session?.sessionId != id) {
        return;
      }
      if (provider.isActive && !await provider.abandon()) {
        if (mounted && _authIsCurrent) {
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(_l10n.rushLeaveFailed)));
        }
        return;
      }
      if (mounted &&
          _authIsCurrent &&
          ModalRoute.of(context)?.isCurrent == true) {
        navigator.pop();
      }
    } finally {
      _leaving = false;
    }
  }

  void _checkExpiry(RushProvider provider) {
    if (!provider.isActive ||
        provider.remainingSeconds > 0 ||
        provider.isBusy ||
        _expiryRequested) {
      return;
    }

    _expiryRequested = true;

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted || !_authIsCurrent) return;

      await provider.refresh();
    });
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<RushProvider>();

    if (!_authIsCurrent) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    _checkExpiry(provider);

    return PopScope(
      canPop: !provider.isActive && !provider.isBusy && !provider.isRestoring,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _confirmLeave(provider);
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(_l10n.rushTitle),
          actions: [
            if (!provider.isActive && !provider.isBusy)
              IconButton(
                tooltip: _l10n.rushDashboard,
                icon: const Icon(Icons.leaderboard_outlined),
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const RushDashboardPage(),
                  ),
                ),
              ),
            if (provider.isActive)
              IconButton(
                tooltip: _l10n.refresh,
                onPressed: provider.isBusy ? null : () => provider.refresh(),
                icon: const Icon(Icons.refresh),
              ),
          ],
        ),
        body: SafeArea(
          child: provider.isCompleted
              ? _buildResult(provider)
              : provider.session == null
              ? _buildStart(provider)
              : _buildGame(provider),
        ),
      ),
    );
  }

  Widget _buildStart(RushProvider provider) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 112,
              height: 112,
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.primaryContainer,
                borderRadius: BorderRadius.circular(30),
              ),
              child: Icon(
                Icons.bolt_rounded,
                size: 64,
                color: Theme.of(context).colorScheme.onPrimaryContainer,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              _l10n.rushTitle,
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: 12),
            Text(_l10n.rushDescription, textAlign: TextAlign.center),
            const SizedBox(height: 24),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Row(
                children: [
                  for (final duration in [180, 300])
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: Card(
                          elevation: 0,
                          color: _durationSeconds == duration
                              ? Theme.of(context).colorScheme.primaryContainer
                              : Theme.of(context).colorScheme.surface,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                            side: BorderSide(
                              color: _durationSeconds == duration
                                  ? Theme.of(context).colorScheme.primary
                                  : Theme.of(context)
                                        .colorScheme
                                        .outlineVariant,
                            ),
                          ),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(16),
                            onTap: provider.isBusy
                                ? null
                                : () => setState(
                                    () => _durationSeconds = duration,
                                  ),
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                children: [
                                  Icon(
                                    duration == 180
                                        ? Icons.bolt_rounded
                                        : Icons.timer_outlined,
                                    size: 28,
                                  ),
                                  const SizedBox(height: 10),
                                  Text(
                                    _l10n.rushMinutes(duration ~/ 60),
                                    textAlign: TextAlign.center,
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleMedium,
                                  ),
                                  const SizedBox(height: 8),
                                  Icon(
                                    _durationSeconds == duration
                                        ? Icons.check_circle
                                        : Icons.radio_button_unchecked,
                                    size: 20,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed:
                  provider.isBusy ||
                      provider.isRestoring ||
                      provider.recoveryBlocked
                  ? null
                  : () => _start(provider),
              icon: const Icon(Icons.play_arrow),
              label: Text(_l10n.rushStart),
            ),
            if (provider.recoveryBlocked)
              OutlinedButton.icon(
                onPressed: provider.isRestoring
                    ? null
                    : () => provider.restore(),
                icon: const Icon(Icons.sync),
                label: Text(_l10n.rushRecoverPrevious),
              ),
            if (provider.isBusy || provider.isRestoring)
              const Padding(
                padding: EdgeInsets.all(16),
                child: CircularProgressIndicator(),
              ),
            if (provider.error != null) _buildError(provider),
          ],
        ),
      ),
    );
  }

  String _rushSideToMove(RushProvider provider) {
    final puzzle = provider.session?.puzzle;

    if (puzzle == null) return 'other';

    try {
      Position position = Chess.fromSetup(Setup.parseFen(puzzle.fen));

      for (final uci in puzzle.playedMoves) {
        final move = NormalMove.fromUci(uci);

        if (!position.isLegal(move)) return 'other';

        position = position.play(move);
      }

      return position.turn == Side.white ? 'white' : 'black';
    } catch (_) {
      return 'other';
    }
  }

  Widget _buildRushFeedback(RushProvider provider) {
    final session = provider.session!;
    final colors = Theme.of(context).colorScheme;

    Color background = colors.surfaceContainerHighest;
    Color foreground = colors.onSurfaceVariant;
    IconData icon = Icons.info_outline;
    String label = _l10n.chessTurn(_rushSideToMove(provider));

    {
      if (session.puzzleSolved) {
        background = Colors.green.withValues(alpha: 0.15);
        foreground = Colors.green;
        icon = Icons.check_circle_outline;
        label = _l10n.rushSolved;
      } else if (session.isCorrect == false) {
        background = colors.errorContainer;
        foreground = colors.onErrorContainer;
        icon = Icons.cancel_outlined;
        label = _l10n.wrongMove;
      } else if (session.isCorrect == true) {
        background = Colors.green.withValues(alpha: 0.15);
        foreground = Colors.green;
        icon = Icons.check_circle_outline;
        label = _l10n.correctMove;
      }
    }

    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      height: 48,
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: foreground.withValues(alpha: 0.25)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: foreground, size: 20),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: foreground, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGame(RushProvider provider) {
    final session = provider.session!;
    final puzzle = session.puzzle;

    return LayoutBuilder(
      builder: (context, constraints) {
        final availableWidth = constraints.maxWidth - 24;
        final availableHeight = constraints.maxHeight - 260;
        final boardSize = availableWidth
            .clamp(0.0, 560.0)
            .clamp(0.0, availableHeight.clamp(160.0, 560.0))
            .toDouble();

        return SingleChildScrollView(
          physics: const ClampingScrollPhysics(),
          padding: const EdgeInsets.all(12),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: _metric(
                          _l10n.time,
                          _formatTime(provider.remainingSeconds),
                          Icons.timer_outlined,
                        ),
                      ),
                      Expanded(
                        child: _metric(
                          _l10n.score,
                          '${provider.score}',
                          Icons.emoji_events_outlined,
                        ),
                      ),
                      Expanded(
                        child: _metric(
                          _l10n.rushRemainingMistakes,
                          '${session.remainingWrongMoves}',
                          Icons.favorite_border_rounded,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 32,
                    child: Center(
                      child: Text(
                        _l10n.chessTurn(_rushSideToMove(provider)),
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                    ),
                  ),
                  if (puzzle != null)
                    SizedBox.square(
                      dimension: boardSize,
                      child: RushBoard(
                        key: ValueKey(session.sessionId),
                        puzzle: puzzle,
                        enabled: provider.canMove,
                        onMove: provider.submitMove,
                        moveCorrect: session.isCorrect,
                        puzzleSolved: session.puzzleSolved,
                        feedbackVersion: session.version,
                        correctLabel: _l10n.correctMove,
                        wrongLabel: _l10n.wrongMove,
                      ),
                    ),
                  const SizedBox(height: 12),
                  if (puzzle != null)
                    SizedBox(
                      height: 28,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.bar_chart_rounded, size: 18),
                          const SizedBox(width: 6),
                          Text(
                            'Elo ${puzzle.rating}',
                            style: Theme.of(context).textTheme.labelLarge,
                          ),
                        ],
                      ),
                    ),
                  _buildRushFeedback(provider),
                  if (provider.remainingSeconds == 0)
                    Text(_l10n.rushWaitingResult),
                  if (provider.error != null) _buildError(provider),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _metric(String label, String value, IconData icon) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
        child: Column(
          children: [
            Icon(icon),
            const SizedBox(height: 4),
            Text(
              value,
              maxLines: 1,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            SizedBox(
              height: 32,
              child: Center(
                child: Text(
                  label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildError(RushProvider provider) {
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        children: [
          Text(_l10n.operationFailedRetry),
          if (provider.hasPendingMove)
            TextButton(
              onPressed: provider.isBusy
                  ? null
                  : () => provider.retryPendingMove(),
              child: Text(_l10n.rushRetryMove),
            ),
          if (provider.session != null)
            TextButton(
              onPressed: provider.isBusy ? null : () => provider.refresh(),
              child: Text(_l10n.rushRecoverSession),
            ),
        ],
      ),
    );
  }

  Widget _buildResult(RushProvider provider) {
    final status = provider.session!.status;

    final message = switch (status) {
      RushSessionStatus.timeExpired => _l10n.rushTimeExpired,
      RushSessionStatus.wrongMoveLimitReached => _l10n.rushMistakeLimit,
      RushSessionStatus.puzzlePoolExhausted => _l10n.rushPoolExhausted,
      RushSessionStatus.abandoned => _l10n.rushAbandoned,
      RushSessionStatus.active => _l10n.rushTitle,
    };

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(24),
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Theme.of(context).colorScheme.primaryContainer,
                      Theme.of(context).colorScheme.surface,
                    ],
                  ),
                  border: Border.all(
                    color: Theme.of(context).colorScheme.outlineVariant,
                  ),
                ),
                child: Column(
                  children: [
                    CircleAvatar(
                      radius: 36,
                      backgroundColor: Theme.of(context).colorScheme.surface,
                      child: Icon(
                        Icons.emoji_events_rounded,
                        size: 40,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      message,
                      style: Theme.of(context).textTheme.titleLarge,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 24),
                    Text(
                      _l10n.rushFinalScore,
                      style: Theme.of(context).textTheme.labelLarge,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${provider.score}',
                      style: Theme.of(context).textTheme.displayLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    const SizedBox(height: 20),
                    const Divider(),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.close_rounded,
                          color: Theme.of(context).colorScheme.error,
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            _l10n.rushMistakeValue(provider.wrongMoves),
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed:
                  provider.isBusy ||
                      provider.isRestoring ||
                      provider.recoveryBlocked
                  ? null
                  : () => _start(provider),
              icon: const Icon(Icons.replay),
              label: Text(_l10n.rushPlayAgain),
            ),
            if (provider.error != null) _buildError(provider),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }
}
