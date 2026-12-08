import 'dart:async';
import 'dart:math';

import 'package:dio/dio.dart';

import 'dart:ui' show ImageFilter;

import 'package:chessground/chessground.dart';
import 'package:dartchess/dartchess.dart';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';

import 'package:provider/provider.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../../../core/localization/api_error_localizer.dart';
import '../../../core/localization/app_formatters.dart';
import '../../../core/models/api_failure.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/leaderboard_provider.dart';
import '../../../providers/profile_provider.dart';

import '../../../core/storage/client_id_storage.dart';
import '../models/puzzle.dart';
import '../models/bonus_puzzle.dart';
import '../models/puzzle_action_result.dart';
import '../services/puzzle_api_service.dart';

part 'puzzle_page_state.dart';
part 'puzzle_page_feedback.dart';
part 'puzzle_page_helpers.dart';
part 'puzzle_page_daily.dart';
part 'puzzle_page_timers.dart';
part 'puzzle_page_board.dart';
part 'puzzle_page_bonus.dart';
part 'puzzle_page_gameplay_view.dart';
part 'puzzle_page_start_view.dart';
part 'puzzle_page_result_view.dart';

enum _PuzzleFeedbackKind { info, success, wrong }

typedef _PuzzleFeedbackMessage = String Function(AppLocalizations l10n);

class PuzzlePage extends StatefulWidget {
  const PuzzlePage({super.key, this.puzzleApiService, this.clientIdStorage});

  final PuzzleApiService? puzzleApiService;
  final ClientIdStorage? clientIdStorage;

  @override
  State<PuzzlePage> createState() => PuzzlePageState();
}

class PuzzlePageState extends _PuzzlePageBase
    with
        _PuzzleFeedback,
        _PuzzleHelpers,
        _PuzzleDaily,
        _PuzzleTimers,
        _PuzzleBoard,
        _PuzzleBonus,
        _PuzzleGameplayView,
        _PuzzleStartView,
        _PuzzleResultView {
  @override
  void initState() {
    super.initState();
    _loadTodayPuzzle();
  }

  void leavePuzzleTab() {
    if (!_canResetDaily) return;
    _reloadOnEntry = true;
    _puzzleGeneration++;
    _stopTimer();
  }

  Future<void> _resetDaily() async {
    if (!_canResetDaily || _isSubmitting || _isLoading) return;
    final generation = _puzzleGeneration;
    final sessionId = _sessionId ?? _resettableSessionId;
    setState(() => _isSubmitting = true);
    try {
      if (sessionId != null) {
        final clientId = await _clientIdStorage.getClientId();
        if (!_isCurrentGeneration(generation)) return;
        await _puzzleApiService.resetDailySession(
          sessionId: sessionId,
          clientId: clientId,
        );
        if (!_isCurrentGeneration(generation)) return;
      }
      await _loadTodayPuzzle();
    } catch (error) {
      if (!_isCurrentGeneration(generation)) return;
      setState(() {
        _isSubmitting = false;
        _submissionError = ApiFailure.fromException(error);
        _feedbackKind = _PuzzleFeedbackKind.info;
        final failure = _submissionError!;
        _feedback = (_) => _failureMessage(failure);
      });
    }
  }

  Future<void> refreshPuzzle() async {
    if (_reloadOnEntry) {
      _reloadOnEntry = false;
      await _loadTodayPuzzle(resetExisting: true);
      return;
    }
    if (!mounted ||
        _isLoading ||
        _isSubmitting ||
        _hasStarted ||
        _isSolved ||
        _isScoreDepleted ||
        _isBonusMode) {
      return;
    }

    await _loadTodayPuzzle();
  }

  // MainNavigationPage tarafından hesap değişiminde çağrılır.
  // Eski hesap isteklerini geçersiz kılar ve yeni bulmacayı yükler.
  void resetPuzzleForAccountChange() {
    if (!mounted) return;

    // Önceki hesap için devam eden istekleri geçersiz kıl.
    _pendingOperationIds.clear();
    _puzzleGeneration++;
    _clearWrongMoveHighlight();

    _stopTimer();
    _stopBonusTimer();

    _controller?.dispose();
    _controller = null;

    // Yeni hesabın günlük bulmacasını yükle.
    _loadTodayPuzzle();
  }

  @override
  void dispose() {
    // Widget kapandığında devam eden bütün asenkron işlemleri geçersiz kıl.
    _pendingOperationIds.clear();
    _puzzleGeneration++;
    _clearWrongMoveHighlight();

    _timer?.cancel();
    _bonusTimer?.cancel();
    _controller?.dispose();

    _clockTick.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    context.select<AuthProvider, (int, int?, bool)>(
      (auth) => (auth.sessionGeneration, auth.userId, auth.isLoggedIn),
    );

    if (!_isCurrentGeneration(_puzzleGeneration)) {
      return Scaffold(
        appBar: AppBar(title: Text(AppLocalizations.of(context).dailyPuzzle)),
        body: const Center(child: CircularProgressIndicator(color: _primary)),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(
          _isBonusMode
              ? AppLocalizations.of(context).bonusPuzzle
              : AppLocalizations.of(context).dailyPuzzle,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        leading: _isBonusMode
            ? IconButton(
                onPressed: _isBonusSubmitting || _showBonusCompletionAnimation
                    ? null
                    : _returnToDailyPuzzle,
                icon: const Icon(Icons.arrow_back),
                tooltip: AppLocalizations.of(context).returnToDailyPuzzle,
              )
            : null,
        actions: [
          if (_canResetDaily)
            IconButton(
              onPressed: _isLoading || _isSubmitting ? null : _resetDaily,
              icon: const Icon(Icons.refresh),
              tooltip: AppLocalizations.of(context).refreshPuzzle,
            ),
          const SizedBox(width: 8),
        ],
      ),
      body: _buildBody(),
    );
  }
}

void _debugLog(Object? message) {
  if (kDebugMode) debugPrint(message.toString());
}
