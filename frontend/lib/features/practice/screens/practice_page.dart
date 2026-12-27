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
import 'offline_practice_page.dart';

import 'package:flutter/foundation.dart';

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
          if (!kIsWeb &&
              !provider.isActive &&
              !provider.isBusy &&
              !provider.isRestoring)
            IconButton(
              tooltip: offlineLabel(context),
              icon: const Icon(Icons.cloud_off),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const OfflinePracticePage(),
                ),
              ),
            ),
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
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 12),

        // Tanitim karti
        Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [colors.primaryContainer, colors.secondaryContainer],
            ),
            borderRadius: BorderRadius.circular(24),
          ),
          child: Column(
            children: [
              Container(
                width: 76,
                height: 76,
                decoration: BoxDecoration(
                  color: colors.surface.withValues(alpha: 0.65),
                  borderRadius: BorderRadius.circular(22),
                ),
                child: Icon(
                  Icons.school_outlined,
                  size: 42,
                  color: colors.primary,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                _l10n.practiceImprove,
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: colors.onPrimaryContainer,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 10),
              Text(
                _l10n.practiceDescription,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colors.onPrimaryContainer,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),

        const SizedBox(height: 24),

        // Zorluk secimi
        Row(
          children: [
            Icon(Icons.signal_cellular_alt, color: colors.primary),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                _l10n.practiceDifficulty,
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),

        const SizedBox(height: 12),

        _buildDifficultyCard(
          provider: provider,
          difficulty: null,
          label: _l10n.practiceAny,
          icon: Icons.shuffle,
          level: 0,
        ),

        const SizedBox(height: 10),

        LayoutBuilder(
          builder: (context, constraints) {
            final columns = constraints.maxWidth < 300 ? 1 : 2;
            final width = (constraints.maxWidth - (columns - 1) * 10) / columns;

            return Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                for (final difficulty in PracticeDifficulty.values)
                  SizedBox(
                    width: width,
                    child: _buildDifficultyCard(
                      provider: provider,
                      difficulty: difficulty,
                      label: _difficultyLabel(difficulty),
                      icon: Icons.signal_cellular_alt,
                      level: difficulty.index + 1,
                    ),
                  ),
              ],
            );
          },
        ),

        const SizedBox(height: 24),

        // Tema secimi
        Card(
          margin: EdgeInsets.zero,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: BorderSide(color: colors.outlineVariant),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: PracticeThemePicker(
              selectedThemes: _selectedThemes,
              enabled: provider.canStart,
              onChanged: (themes) => setState(() => _selectedThemes = themes),
            ),
          ),
        ),

        const SizedBox(height: 24),

        // Antrenmani baslat
        SizedBox(
          width: double.infinity,
          height: 58,
          child: FilledButton.icon(
            onPressed: provider.canStart ? () => _start(provider) : null,
            icon: const Icon(Icons.play_arrow_rounded, size: 28),
            label: Text(
              _l10n.practiceStart,
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
            ),
            style: FilledButton.styleFrom(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          ),
        ),

        const SizedBox(height: 16),
      ],
    );
  }

  Widget _buildDifficultyCard({
    required PracticeProvider provider,
    required PracticeDifficulty? difficulty,
    required String label,
    required IconData icon,
    required int level,
  }) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final selected = _difficulty == difficulty;

    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        color: selected ? colors.primaryContainer : colors.surfaceContainerLow,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(
            color: selected ? colors.primary : colors.outlineVariant,
            width: selected ? 2 : 1,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: provider.canStart
              ? () => setState(() => _difficulty = difficulty)
              : null,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      icon,
                      color: selected
                          ? colors.primary
                          : colors.onSurfaceVariant,
                    ),
                    const Spacer(),
                    Icon(
                      selected
                          ? Icons.check_circle
                          : Icons.radio_button_unchecked,
                      size: 20,
                      color: selected ? colors.primary : colors.outline,
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  label,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (level > 0) ...[
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      for (var i = 0; i < 6; i++)
                        Expanded(
                          child: Container(
                            height: 4,
                            margin: const EdgeInsets.only(right: 3),
                            decoration: BoxDecoration(
                              color: i < level
                                  ? colors.primary
                                  : colors.outlineVariant,
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildGame(PracticeProvider provider, PracticeSession session) {
    final puzzle = session.puzzle;
    final media = MediaQuery.of(context);

    final boardSize =
        (media.size.height - media.padding.vertical - kToolbarHeight - 310)
            .clamp(180.0, 560.0)
            .toDouble();

    return Column(
      children: [
        _buildMetrics(session),
        SizedBox(height: 8),
        SizedBox(
          height: 32,
          child: Center(
            child: Text(
              [
                if (session.difficulty != null)
                  _difficultyLabel(session.difficulty!),
                ...session.themes,
              ].join(' · '),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
        ),
        SizedBox(height: 12),

        if (puzzle != null) ...[
          Text('${_l10n.practiceRating}: ${puzzle.rating}'),
          SizedBox(height: 8),
          ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: boardSize,
              maxHeight: boardSize,
            ),
            child: AspectRatio(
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
                puzzleSolved: puzzle.outcome == PracticePuzzleOutcome.solved,
                keepSolved: true,
                feedbackVersion: session.version,
                correctLabel: _l10n.correctMove,
                wrongLabel: _l10n.practiceWrongMove,
              ),
            ),
          ),
        ],

        SizedBox(height: 12),

        SizedBox(
          height: 28,
          child: Center(
            child: Text(
              puzzle?.outcome == PracticePuzzleOutcome.solved
                  ? _l10n.practicePuzzleSolved
                  : puzzle?.outcome == PracticePuzzleOutcome.skipped
                  ? _l10n.practicePuzzleSkipped
                  : '',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: puzzle?.outcome == PracticePuzzleOutcome.solved
                    ? Colors.green
                    : Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ),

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

        SizedBox(
          height: 48,
          child: Center(
            child: FilledButton.icon(
              onPressed: provider.canNextPuzzle
                  ? () => provider.nextPuzzle()
                  : null,
              icon: Icon(Icons.arrow_forward),
              label: Text(_l10n.practiceNextPuzzle),
            ),
          ),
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
            Text(
              '$value',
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
