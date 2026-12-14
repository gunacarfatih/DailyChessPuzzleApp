import '../../../l10n/generated/app_localizations.dart';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../../core/models/api_response.dart';
import '../../../core/storage/auth_storage.dart';
import '../../../providers/auth_provider.dart';

import '../models/practice_enums.dart';
import '../models/practice_history.dart';
import '../models/practice_insights.dart';
import '../models/practice_stats.dart';
import '../models/practice_theme_stats.dart';
import '../services/practice_api_service.dart';

class PracticeDashboardPage extends StatelessWidget {
  const PracticeDashboardPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final auth = context.watch<AuthProvider>();

    if (!auth.isLoggedIn) {
      return Scaffold(
        appBar: AppBar(title: Text(l10n.practiceStatistics)),
        body: Center(child: Text(l10n.practiceSignIn)),
      );
    }

    return _PracticeDashboardView(key: ValueKey(auth.sessionGeneration));
  }
}

class _PracticeDashboardView extends StatefulWidget {
  const _PracticeDashboardView({super.key});

  @override
  State<_PracticeDashboardView> createState() => _PracticeDashboardViewState();
}

class _PracticeDashboardViewState extends State<_PracticeDashboardView>
    with SingleTickerProviderStateMixin {
  AppLocalizations get _l10n => AppLocalizations.of(context);

  final _api = PracticeApiService();

  final int _generation = AuthStorage.instance.sessionGeneration;

  late final TabController _tabs;

  final Map<int, CancelToken> _tokens = {};
  final Set<int> _loading = {};
  final Set<int> _failed = {};

  PracticeStats? _stats;
  List<PracticeThemeStats>? _themes;
  PracticeInsights? _insights;
  PracticeHistory? _history;

  PracticePuzzleOutcome? _outcome;

  int _historyPage = 1;

  bool get _authIsCurrent =>
      AuthStorage.instance.sessionGeneration == _generation;

  @override
  void initState() {
    super.initState();

    _tabs = TabController(length: 3, vsync: this);

    _tabs.addListener(_onTabChanged);

    _load(0);
  }

  void _onTabChanged() {
    if (_tabs.indexIsChanging) return;

    final index = _tabs.index;

    final loaded = switch (index) {
      0 => _stats != null,
      1 => _themes != null && _insights != null,
      2 => _history != null,
      _ => false,
    };

    if (!loaded && !_loading.contains(index) && !_failed.contains(index)) {
      _load(index);
    }
  }

  T _unwrap<T>(ApiResponse<T> response) {
    final data = response.data;

    if (!response.success || data == null) {
      throw StateError(response.errorCode ?? 'PRACTICE_REQUEST_FAILED');
    }

    return data;
  }

  bool _isCurrent(int index, CancelToken token) =>
      mounted &&
      _authIsCurrent &&
      _tokens[index] == token &&
      !token.isCancelled;

  Future<void> _load(int index) async {
    if (!mounted || !_authIsCurrent) return;

    _tokens[index]?.cancel();

    final token = CancelToken();
    _tokens[index] = token;

    setState(() {
      _loading.add(index);
      _failed.remove(index);
    });

    try {
      switch (index) {
        case 0:
          final data = _unwrap(await _api.getStats(cancelToken: token));

          if (!_isCurrent(index, token)) return;

          setState(() => _stats = data);
          break;

        case 1:
          final themes = _unwrap(await _api.getThemeStats(cancelToken: token));

          if (!_isCurrent(index, token)) return;

          final insights = _unwrap(await _api.getInsights(cancelToken: token));

          if (!_isCurrent(index, token)) return;

          setState(() {
            _themes = themes;
            _insights = insights;
          });

          break;

        case 2:
          final data = _unwrap(
            await _api.getHistory(
              page: _historyPage,
              pageSize: 20,
              outcome: _outcome,
              cancelToken: token,
            ),
          );

          if (!_isCurrent(index, token)) return;

          setState(() {
            _history = data;
            _historyPage = data.page;
          });

          break;
      }
    } catch (_) {
      if (_isCurrent(index, token)) {
        setState(() => _failed.add(index));
      }
    } finally {
      if (_isCurrent(index, token)) {
        setState(() {
          _loading.remove(index);
          _tokens.remove(index);
        });
      }
    }
  }

  String _themeLabel(String theme) {
    final value = theme.replaceAllMapped(
      RegExp(r'([a-z0-9])([A-Z])'),
      (match) => '${match[1]} ${match[2]}',
    );

    if (value.isEmpty) return value;

    return value[0].toUpperCase() + value.substring(1);
  }

  String _outcomeLabel(PracticePuzzleOutcome outcome) {
    return switch (outcome) {
      PracticePuzzleOutcome.solved => _l10n.practiceSolved,
      PracticePuzzleOutcome.skipped => _l10n.practiceSkipped,
      PracticePuzzleOutcome.solutionRevealed => _l10n.practiceRevealed,
    };
  }

  String _duration(double seconds) {
    final total = seconds.round();
    final hours = total ~/ 3600;
    final minutes = (total % 3600) ~/ 60;
    final remainder = total % 60;

    if (hours > 0) {
      return '${hours}h ${minutes}m';
    }

    return '${minutes}m ${remainder}s';
  }

  String _percentage(double value) => '${value.toStringAsFixed(1)}%';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_l10n.practiceStatistics),
        actions: [
          IconButton(
            tooltip: _l10n.practiceRefresh,
            onPressed: () => _load(_tabs.index),
            icon: Icon(Icons.refresh),
          ),
        ],
        bottom: TabBar(
          controller: _tabs,
          tabs: [
            Tab(icon: Icon(Icons.bar_chart), text: _l10n.practiceOverview),
            Tab(
              icon: Icon(Icons.category_outlined),
              text: _l10n.practiceThemes,
            ),
            Tab(icon: Icon(Icons.history), text: _l10n.practiceHistory),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabs,
        children: [
          _buildTab(0, _buildOverview),
          _buildTab(1, _buildThemes),
          _buildTab(2, _buildHistory),
        ],
      ),
    );
  }

  Widget _buildTab(int index, Widget Function() builder) {
    if (_loading.contains(index)) {
      return Center(child: CircularProgressIndicator());
    }

    if (_failed.contains(index)) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(_l10n.practiceLoadFailed),
            SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () => _load(index),
              icon: Icon(Icons.refresh),
              label: Text(_l10n.practiceRetry),
            ),
          ],
        ),
      );
    }

    return builder();
  }

  Widget _buildOverview() {
    final data = _stats;

    if (data == null) {
      return Center(child: Text(_l10n.practiceNoStats));
    }

    final metrics = <String, String>{
      _l10n.practiceTotalAttempts: '${data.totalAttempts}',
      _l10n.practiceSolvedPuzzles: '${data.solvedCount}',
      _l10n.practicePerfectPuzzles: '${data.perfectCount}',
      _l10n.practiceSkippedPuzzles: '${data.skippedCount}',
      _l10n.practiceRevealedSolutions: '${data.revealedCount}',
      _l10n.practiceCorrectMoves: '${data.correctMoves}',
      _l10n.practiceWrongMoves: '${data.wrongMoves}',
      _l10n.practiceHintsUsed: '${data.hintCount}',
      _l10n.practiceAverageTime: _duration(data.averageSolveSeconds),
      _l10n.practiceTotalTime: _duration(data.totalPracticeSeconds),
    };

    return ListView(
      padding: EdgeInsets.all(16),
      children: [
        Row(
          children: [
            Expanded(
              child: _rateCard(
                _l10n.practiceAccuracy,
                data.accuracy,
                Icons.gps_fixed,
              ),
            ),
            Expanded(
              child: _rateCard(
                _l10n.practiceSolveRate,
                data.solveRate,
                Icons.check_circle_outline,
              ),
            ),
          ],
        ),
        SizedBox(height: 12),
        Card(
          child: Column(
            children: [
              for (final item in metrics.entries)
                ListTile(
                  dense: true,
                  title: Text(item.key),
                  trailing: Text(
                    item.value,
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _rateCard(String label, double value, IconData icon) {
    return Card(
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          children: [
            Icon(icon, size: 28),
            SizedBox(height: 8),
            Text(
              _percentage(value),
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            Text(label, textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }

  Widget _buildThemes() {
    final themes = _themes;
    final insights = _insights;

    if (themes == null || insights == null) {
      return Center(child: Text(_l10n.practiceNoThemeStats));
    }

    return ListView(
      padding: EdgeInsets.all(16),
      children: [
        if (insights.hasSufficientData) ...[
          _insightSection(
            _l10n.practiceStrongest,
            insights.strongestThemes,
            Icons.trending_up,
          ),
          _insightSection(
            _l10n.practiceWeakest,
            insights.weakestThemes,
            Icons.trending_down,
          ),
        ] else
          Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                '${_l10n.practiceMorePuzzles} '
                '${_l10n.practiceMinimumAttempts}: '
                '${insights.minimumAttempts}',
              ),
            ),
          ),

        SizedBox(height: 16),

        Text(
          _l10n.practiceAllThemeStats,
          style: Theme.of(context).textTheme.titleLarge,
        ),

        if (themes.isEmpty)
          Padding(
            padding: EdgeInsets.all(16),
            child: Text(_l10n.practiceNoThemeStats),
          ),

        for (final theme in themes) _themeCard(theme),
      ],
    );
  }

  Widget _insightSection(
    String title,
    List<PracticeThemeStats> themes,
    IconData icon,
  ) {
    return Card(
      child: Padding(
        padding: EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(icon),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
              ],
            ),
            for (final theme in themes)
              ListTile(
                dense: true,
                title: Text(_themeLabel(theme.theme)),
                subtitle: Text('${_l10n.practiceAttempts}: ${theme.attempts}'),
                trailing: Text(_percentage(theme.solveRate)),
              ),
          ],
        ),
      ),
    );
  }

  Widget _themeCard(PracticeThemeStats theme) {
    return Card(
      child: Padding(
        padding: EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              _themeLabel(theme.theme),
              style: Theme.of(context).textTheme.titleMedium,
            ),
            SizedBox(height: 8),
            Text('${_l10n.practiceAttempts}: ${theme.attempts}'),
            Text('${_l10n.practiceSolved}: ${theme.solved}'),
            Text('${_l10n.practicePerfect}: ${theme.perfect}'),
            SizedBox(height: 8),
            Text(
              '${_l10n.practiceSolveRate}: '
              '${_percentage(theme.solveRate)}',
            ),
            Text(
              '${_l10n.practiceAccuracy}: '
              '${_percentage(theme.accuracy)}',
            ),
          ],
        ),
      ),
    );
  }

  void _changeOutcome(PracticePuzzleOutcome? outcome) {
    setState(() {
      _outcome = outcome;
      _historyPage = 1;
      _history = null;
    });

    _load(2);
  }

  void _changePage(int page) {
    if (page < 1 || _loading.contains(2)) {
      return;
    }

    setState(() => _historyPage = page);

    _load(2);
  }

  Widget _buildHistory() {
    final data = _history;

    return ListView(
      padding: EdgeInsets.all(16),
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            ChoiceChip(
              label: Text(_l10n.practiceAll),
              selected: _outcome == null,
              onSelected: (_) => _changeOutcome(null),
            ),
            for (final outcome in PracticePuzzleOutcome.values)
              ChoiceChip(
                label: Text(_outcomeLabel(outcome)),
                selected: _outcome == outcome,
                onSelected: (_) => _changeOutcome(outcome),
              ),
          ],
        ),

        SizedBox(height: 12),

        if (data == null || data.items.isEmpty)
          Padding(
            padding: EdgeInsets.all(24),
            child: Text(_l10n.practiceNoHistory, textAlign: TextAlign.center),
          ),

        if (data != null) ...[
          Text('${_l10n.practiceTotalAttempts}: ${data.totalCount}'),
          SizedBox(height: 8),

          for (final item in data.items) _historyCard(item),

          SizedBox(height: 12),

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconButton(
                tooltip: _l10n.practicePreviousPage,
                onPressed: data.page > 1
                    ? () => _changePage(data.page - 1)
                    : null,
                icon: Icon(Icons.chevron_left),
              ),
              Text('${_l10n.practicePage} ${data.page}'),
              IconButton(
                tooltip: _l10n.practiceNextPage,
                onPressed: data.hasNextPage
                    ? () => _changePage(data.page + 1)
                    : null,
                icon: Icon(Icons.chevron_right),
              ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _historyCard(PracticeHistoryItem item) {
    final date = DateFormat.yMMMd(Localizations.localeOf(context).toString())
        .add_jm()
        .format(item.completedAtUtc.toLocal());

    return Card(
      child: ListTile(
        leading: Icon(switch (item.outcome) {
          PracticePuzzleOutcome.solved => Icons.check_circle_outline,
          PracticePuzzleOutcome.skipped => Icons.skip_next,
          PracticePuzzleOutcome.solutionRevealed => Icons.visibility,
        }),
        title: Text(_outcomeLabel(item.outcome)),
        subtitle: Text(
          '${_l10n.practiceRating}: ${item.rating}\n'
          '$date\n'
          '${_l10n.practiceMistakes}: ${item.wrongMoves} | '
          '${_l10n.practiceHints}: ${item.hintCount}\n'
          '${item.themes}',
        ),
        trailing: Text(_duration(item.durationMilliseconds / 1000)),
      ),
    );
  }

  @override
  void dispose() {
    for (final token in _tokens.values) {
      token.cancel();
    }

    _tabs.removeListener(_onTabChanged);
    _tabs.dispose();

    super.dispose();
  }
}
