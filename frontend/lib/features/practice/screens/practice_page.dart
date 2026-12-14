import '../../../l10n/generated/app_localizations.dart';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../providers/auth_provider.dart';
import '../../../shared/widgets/game_puzzle_board.dart';

import '../models/practice_enums.dart';
import '../models/practice_session.dart';
import '../models/practice_start_request.dart';
import '../providers/practice_provider.dart';
import '../widgets/practice_theme_picker.dart';
import 'practice_dashboard_page.dart';

class PracticePage extends StatelessWidget {
  const PracticePage({super.key, required this.clientId});

  final String clientId;

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final generation = auth.sessionGeneration;

    final ownerKey = auth.isLoggedIn
        ? 'user_${auth.userId}'
        : 'guest_$clientId';

    return ChangeNotifierProvider(
      key: ValueKey('$generation-$ownerKey'),
      create: (_) =>
          PracticeProvider(clientId: clientId, ownerKey: ownerKey)..restore(),
      child: const _PracticeView(),
    );
  }
}

class _PracticeView extends StatefulWidget {
  const _PracticeView();

  @override
  State<_PracticeView> createState() => _PracticeViewState();
}

class _PracticeViewState extends State<_PracticeView>
    with WidgetsBindingObserver {
  AppLocalizations get _l10n => AppLocalizations.of(context);

  PracticeDifficulty? _difficulty;
  Set<String> _selectedThemes = <String>{};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!mounted || state != AppLifecycleState.resumed) {
      return;
    }

    final provider = context.read<PracticeProvider>();

    if (!provider.isBusy &&
        !provider.isRestoring &&
        (provider.isActive || provider.recoveryBlocked)) {
      provider.refresh();
    }
  }

  String _difficultyLabel(PracticeDifficulty difficulty) {
    return switch (difficulty) {
      PracticeDifficulty.beginner => _l10n.practiceBeginner,
      PracticeDifficulty.easy => _l10n.practiceEasy,
      PracticeDifficulty.intermediate => _l10n.practiceIntermediate,
      PracticeDifficulty.hard => _l10n.practiceHard,
      PracticeDifficulty.expert => _l10n.practiceExpert,
      PracticeDifficulty.master => _l10n.practiceMaster,
    };
  }

  Future<void> _start(PracticeProvider provider) async {
    await provider.start(
      PracticeStartRequest(
        difficulty: _difficulty,
        themes: _selectedThemes.toList(),
      ),
    );
  }

  Future<void> _confirmAction({
    required String title,
    required String message,
    required Future<bool> Function() action,
  }) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(_l10n.practiceCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(_l10n.practiceConfirm),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      await action();
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<PracticeProvider>();
    final session = provider.session;

    return Scaffold(
      appBar: AppBar(
        title: Text(_l10n.practiceTitle),
        actions: [
          if (context.watch<AuthProvider>().isLoggedIn &&
              !provider.isActive &&
              !provider.isBusy &&
              !provider.isRestoring)
            IconButton(
              tooltip: _l10n.practiceStatistics,
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const PracticeDashboardPage(),
                ),
              ),
              icon: Icon(Icons.bar_chart),
            ),
          if (provider.isActive)
            IconButton(
              tooltip: _l10n.practiceRefresh,
              onPressed: provider.isBusy || provider.isRestoring
                  ? null
                  : () => provider.refresh(),
              icon: Icon(Icons.refresh),
            ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.all(16),
          child: Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: 560),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(
                    height: 4,
                    child: provider.isBusy || provider.isRestoring
                        ? const LinearProgressIndicator()
                        : const SizedBox.shrink(),
                  ),

                  if (session == null)
                    _buildStart(provider)
                  else if (session.isCompleted)
                    _buildResult(provider, session)
                  else
                    _buildGame(provider, session),

                  if (provider.recoveryBlocked || provider.error != null)
                    _buildRecovery(provider),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStart(PracticeProvider provider) {
    return Column(
      children: [
        SizedBox(height: 24),
        Icon(
          Icons.school_outlined,
          size: 80,
          color: Theme.of(context).colorScheme.primary,
        ),
        SizedBox(height: 16),
        Text(
          _l10n.practiceImprove,
          style: Theme.of(context).textTheme.headlineSmall,
          textAlign: TextAlign.center,
        ),
        SizedBox(height: 12),
        Text(_l10n.practiceDescription, textAlign: TextAlign.center),
        SizedBox(height: 24),
        Text(_l10n.practiceDifficulty),
        SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          alignment: WrapAlignment.center,
          children: [
            ChoiceChip(
              label: Text(_l10n.practiceAny),
              selected: _difficulty == null,
              onSelected: provider.canStart
                  ? (_) => setState(() => _difficulty = null)
                  : null,
            ),
            for (final difficulty in PracticeDifficulty.values)
              ChoiceChip(
                label: Text(_difficultyLabel(difficulty)),
                selected: _difficulty == difficulty,
                onSelected: provider.canStart
                    ? (_) => setState(() => _difficulty = difficulty)
                    : null,
              ),
          ],
        ),
        SizedBox(height: 16),
        PracticeThemePicker(
          selectedThemes: _selectedThemes,
          enabled: provider.canStart,
          onChanged: (themes) => setState(() => _selectedThemes = themes),
        ),
        SizedBox(height: 24),
        FilledButton.icon(
          onPressed: provider.canStart ? () => _start(provider) : null,
          icon: Icon(Icons.play_arrow),
          label: Text(_l10n.practiceStart),
        ),
      ],
    );
  }

  Widget _buildGame(PracticeProvider provider, PracticeSession session) {
    final puzzle = session.puzzle;

    return Column(
      children: [
        _buildMetrics(session),
        SizedBox(height: 8),
        if (session.difficulty != null)
          Chip(label: Text(_difficultyLabel(session.difficulty!))),
        if (session.themes.isNotEmpty)
          Wrap(
            spacing: 6,
            runSpacing: 6,
            alignment: WrapAlignment.center,
            children: [
              for (final theme in session.themes) Chip(label: Text(theme)),
            ],
          ),
        SizedBox(height: 12),

        if (puzzle != null) ...[
          Text('${_l10n.practiceRating}: ${puzzle.rating}'),
          SizedBox(height: 8),
          AspectRatio(
            aspectRatio: 1,
            child: GamePuzzleBoard(
              key: ValueKey('${session.sessionId}-${puzzle.puzzleId}'),
              fen: puzzle.fen,
              playedMoves: puzzle.playedMoves,
              enabled: provider.canMove,
              hintMove: session.hintMove,
              onMove: provider.submitMove,
              enhancedFeedback: true,
              moveCorrect: session.isCorrect,
              feedbackVersion: session.version,
              correctLabel: _l10n.correctMove,
              wrongLabel: _l10n.practiceWrongMove,
            ),
          ),
        ],

        SizedBox(height: 12),

        if (puzzle?.outcome == PracticePuzzleOutcome.solved)
          Text(
            _l10n.practicePuzzleSolved,
            style: TextStyle(fontWeight: FontWeight.bold),
          ),

        if (puzzle?.outcome == PracticePuzzleOutcome.skipped)
          Text(_l10n.practicePuzzleSkipped),

        if (session.solution?.isNotEmpty == true)
          Card(
            child: Padding(
              padding: EdgeInsets.all(12),
              child: Column(
                children: [
                  Text(_l10n.practiceSolution),
                  SizedBox(height: 8),
                  SelectableText(
                    session.solution!.join('  '),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),

        SizedBox(height: 12),

        Wrap(
          spacing: 8,
          runSpacing: 8,
          alignment: WrapAlignment.center,
          children: [
            OutlinedButton.icon(
              onPressed: provider.canHint ? () => provider.useHint() : null,
              icon: Icon(Icons.lightbulb_outline),
              label: Text(_l10n.practiceHint),
            ),
            OutlinedButton.icon(
              onPressed: provider.canSkip
                  ? () => _confirmAction(
                      title: _l10n.practiceSkipQuestion,
                      message: _l10n.practiceSkipMessage,
                      action: provider.skip,
                    )
                  : null,
              icon: Icon(Icons.skip_next),
              label: Text(_l10n.practiceSkip),
            ),
            OutlinedButton.icon(
              onPressed: provider.canRevealSolution
                  ? () => _confirmAction(
                      title: _l10n.practiceRevealQuestion,
                      message: _l10n.practiceRevealMessage,
                      action: provider.revealSolution,
                    )
                  : null,
              icon: Icon(Icons.visibility),
              label: Text(_l10n.practiceShowSolution),
            ),
          ],
        ),

        SizedBox(height: 12),

        if (provider.canNextPuzzle)
          FilledButton.icon(
            onPressed: () => provider.nextPuzzle(),
            icon: Icon(Icons.arrow_forward),
            label: Text(_l10n.practiceNextPuzzle),
          ),

        TextButton.icon(
          onPressed: provider.canFinish
              ? () => _confirmAction(
                  title: _l10n.practiceFinishQuestion,
                  message: _l10n.practiceFinishMessage,
                  action: provider.finish,
                )
              : null,
          icon: Icon(Icons.stop_circle_outlined),
          label: Text(_l10n.practiceFinish),
        ),
      ],
    );
  }

  Widget _buildMetrics(PracticeSession session) {
    return Row(
      children: [
        Expanded(
          child: _metric(
            _l10n.practiceSolved,
            session.solvedCount,
            Icons.check_circle_outline,
          ),
        ),
        Expanded(
          child: _metric(
            _l10n.practiceMistakes,
            session.totalWrongMoves,
            Icons.close,
          ),
        ),
        Expanded(
          child: _metric(
            _l10n.practiceHints,
            session.totalHints,
            Icons.lightbulb_outline,
          ),
        ),
      ],
    );
  }

  Widget _metric(String label, int value, IconData icon) {
    return Card(
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: 12, horizontal: 4),
        child: Column(
          children: [
            Icon(icon),
            SizedBox(height: 4),
            Text('$value', style: Theme.of(context).textTheme.titleLarge),
            Text(label, textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }

  Widget _buildRecovery(PracticeProvider provider) {
    return Card(
      child: Padding(
        padding: EdgeInsets.all(12),
        child: Column(
          children: [
            Text(_l10n.practiceRequestFailed, textAlign: TextAlign.center),
            if (provider.errorCode != null)
              Text(provider.errorCode!, textAlign: TextAlign.center),
            OutlinedButton.icon(
              onPressed: provider.isBusy || provider.isRestoring
                  ? null
                  : () => provider.restore(),
              icon: Icon(Icons.sync),
              label: Text(_l10n.practiceRecover),
            ),
            if (provider.hasPendingStart)
              TextButton(
                onPressed: provider.isBusy || provider.isRestoring
                    ? null
                    : () => provider.discardRejectedStart(),
                child: Text(_l10n.practiceChangePreferences),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildResult(PracticeProvider provider, PracticeSession session) {
    return Column(
      children: [
        SizedBox(height: 24),
        Icon(
          Icons.emoji_events_outlined,
          size: 80,
          color: Theme.of(context).colorScheme.primary,
        ),
        SizedBox(height: 16),
        Text(
          _l10n.practiceCompleted,
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        SizedBox(height: 16),
        _buildMetrics(session),
        SizedBox(height: 12),
        _resultRow(_l10n.practiceTotalAttempts, session.totalAttempts),
        _resultRow(_l10n.practicePerfectPuzzles, session.perfectCount),
        _resultRow(_l10n.practiceSkippedPuzzles, session.skippedCount),
        _resultRow(_l10n.practiceRevealedSolutions, session.revealedCount),
        _resultRow(_l10n.practiceCorrectMoves, session.totalCorrectMoves),
        SizedBox(height: 24),
        FilledButton.icon(
          onPressed: provider.canStart ? () => _start(provider) : null,
          icon: Icon(Icons.replay),
          label: Text(_l10n.practiceAgain),
        ),
      ],
    );
  }

  Widget _resultRow(String label, int value) {
    return ListTile(dense: true, title: Text(label), trailing: Text('$value'));
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }
}
