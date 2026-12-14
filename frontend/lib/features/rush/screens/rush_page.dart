import 'package:flutter/material.dart';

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

    return Scaffold(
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
    );
  }

  Widget _buildStart(RushProvider provider) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.bolt_rounded,
              size: 84,
              color: Theme.of(context).colorScheme.primary,
            ),
            const SizedBox(height: 16),
            Text(
              _l10n.rushTitle,
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: 12),
            Text(_l10n.rushDescription, textAlign: TextAlign.center),
            const SizedBox(height: 24),
            Wrap(
              spacing: 12,
              children: [
                for (final duration in [180, 300])
                  ChoiceChip(
                    label: Text(_l10n.rushMinutes(duration ~/ 60)),
                    selected: _durationSeconds == duration,
                    onSelected: provider.isBusy
                        ? null
                        : (_) => setState(() => _durationSeconds = duration),
                  ),
              ],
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

  Widget _buildGame(RushProvider provider) {
    final session = provider.session!;
    final puzzle = session.puzzle;

    return LayoutBuilder(
      builder: (context, constraints) {
        final availableWidth = constraints.maxWidth - 24;
        final boardSize = availableWidth.clamp(0.0, 560.0).toDouble();

        return SingleChildScrollView(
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
                          _l10n.rushMistakes,
                          '${provider.wrongMoves}',
                          Icons.close,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (puzzle != null)
                    SizedBox.square(
                      dimension: boardSize,
                      child: RushBoard(
                        key: ValueKey(session.sessionId),
                        puzzle: puzzle,
                        enabled: provider.canMove,
                        onMove: provider.submitMove,
                        moveCorrect: session.isCorrect,
                        feedbackVersion: session.version,
                        correctLabel: _l10n.correctMove,
                        wrongLabel: _l10n.wrongMove,
                      ),
                    ),
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 24,
                    child: provider.isBusy
                        ? const Center(child: LinearProgressIndicator())
                        : session.puzzleSolved
                        ? Center(child: Text(_l10n.rushSolved))
                        : const SizedBox.shrink(),
                  ),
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
            Text(value, style: Theme.of(context).textTheme.titleLarge),
            Text(label),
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
            Icon(
              Icons.emoji_events_rounded,
              size: 80,
              color: Theme.of(context).colorScheme.primary,
            ),
            const SizedBox(height: 16),
            Text(
              message,
              style: Theme.of(context).textTheme.headlineSmall,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            Text(
              '${provider.score}',
              style: Theme.of(context).textTheme.displayLarge,
            ),
            Text(_l10n.rushFinalScore),
            const SizedBox(height: 12),
            Text(_l10n.rushMistakeValue(provider.wrongMoves)),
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
