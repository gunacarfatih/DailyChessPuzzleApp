part of 'puzzle_page.dart';

mixin _PuzzleTimers on _PuzzlePageBase {
  @override
  void _startTimer() {
    _timer?.cancel();

    final generation = _puzzleGeneration;

    if (!_isCurrentGeneration(generation)) return;

    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!_isCurrentGeneration(generation) || _isSolved || !_hasStarted) {
        return;
      }

      _elapsedSeconds =
          (_dailyElapsedAtSync + _dailyElapsedClock.elapsed.inSeconds)
              .clamp(0, 86400)
              .toInt();
      _clockTick.value++;

      if (timer.tick % 5 == 0) {
        unawaited(_checkDailySessionStatus(generation));
      }
    });
  }

  Future<void> _checkDailySessionStatus(int generation) async {
    final sessionId = _sessionId;
    final moveIndex = _nextMoveIndex;
    final wrongMoves = _wrongMoves;
    final hintCount = _hintCount;

    if (!_isCurrentGeneration(generation) ||
        sessionId == null ||
        !_hasStarted ||
        _isSolved ||
        _isScoreDepleted ||
        _isBonusMode ||
        _isSubmitting ||
        _playingReply ||
        _isDailyStatusChecking) {
      return;
    }

    _isDailyStatusChecking = true;

    try {
      final clientId = await _clientIdStorage.getClientId();

      if (!_isCurrentGeneration(generation)) return;

      final response = await _puzzleApiService.getSessionStatus(
        sessionId: sessionId,
        clientId: clientId,
      );

      if (!_isCurrentGeneration(generation) ||
          _sessionId != sessionId ||
          !_hasStarted ||
          _isSubmitting ||
          _playingReply ||
          _isBonusMode ||
          _isSolved ||
          _isScoreDepleted ||
          _nextMoveIndex != moveIndex ||
          _wrongMoves != wrongMoves ||
          _hintCount != hintCount) {
        return;
      }

      if (!response.success || response.data == null) return;

      final data = response.data!;

      if (data.sessionId != sessionId ||
          data.currentMoveIndex < moveIndex ||
          data.wrongMoves < wrongMoves ||
          data.hintCount < hintCount) {
        return;
      }

      final fen = data.fen;

      if (data.currentMoveIndex != moveIndex) {
        if (fen == null || fen.isEmpty) return;

        final position = _buildPositionFromPlayedMoves(fen, data.playedMoves);

        _position = position;
        _startingPosition = _positionAfterFirstMove(fen, data.playedMoves);
        _lastMove = _lastPlayedMove(data.playedMoves);

        _controller?.updatePosition(
          _buildGame(position),
          animate: false,
          resetPremove: true,
        );
      }

      setState(() {
        _nextMoveIndex = data.currentMoveIndex;
        _wrongMoves = data.wrongMoves;
        _hintCount = data.hintCount;
        _usedHint = data.usedHint;
        _serverCanUseHint = data.canUseHint;
        _hintSquare = data.hintFromSquare;
        _hintToSquare = data.hintToSquare;
      });

      if (data.isScoreDepleted) {
        _applyDailyScoreDepletion();
        return;
      }

      if (data.isCompleted || data.isSolved) {
        _stopTimer();

        setState(() {
          _isSolved = data.isSolved;
          _hasSubmitted = true;
          _hasStarted = false;
          _sessionScore = data.score;
          _serverCanUseHint = false;
          _hintSquare = null;
          _hintToSquare = null;

          if (_isAuthenticated && !_isReplay) {
            _acceptedScore = data.score;
          }

          _feedbackKind = _PuzzleFeedbackKind.info;
          _feedback = (l10n) => l10n.sessionAlreadyCompleted;
        });

        if (_isAuthenticated && !_isReplay) {
          unawaited(_refreshLeaderboardSafely(generation: generation));
          unawaited(_refreshProfileSafely(generation: generation));
          unawaited(_loadBonusStatus());
        }
      }
    } catch (error) {
      _debugLog('Daily session status error: $error');
    } finally {
      _isDailyStatusChecking = false;
    }
  }

  @override
  void _stopTimer() {
    _timer?.cancel();
    _timer = null;
    _dailyElapsedClock.stop();
  }

  @override
  void _startBonusTimer() {
    _bonusTimer?.cancel();

    final generation = _puzzleGeneration;

    if (!_isCurrentGeneration(generation)) return;

    _bonusTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!_isCurrentGeneration(generation) ||
          !_isBonusMode ||
          !_isBonusStarted ||
          _isBonusCompleted ||
          _isBonusExpired ||
          _isBonusScoreDepleted) {
        timer.cancel();
        return;
      }

      if (_bonusRemainingSeconds > 0) {
        _bonusRemainingSeconds--;
        _clockTick.value++;
      }

      if (_bonusRemainingSeconds == 0) {
        unawaited(_checkBonusSessionStatus(generation));
        return;
      }

      if (timer.tick % 5 == 0) {
        unawaited(_checkBonusSessionStatus(generation));
      }
    });
  }

  @override
  void _stopBonusTimer() {
    _bonusTimer?.cancel();
    _bonusTimer = null;
  }
}
