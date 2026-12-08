part of 'puzzle_page.dart';

mixin _PuzzleDaily on _PuzzlePageBase {
  @override
  Future<void> _loadTodayPuzzle({bool resetExisting = false}) async {
    if (!mounted) return;

    final authProvider = context.read<AuthProvider>();

    _pendingOperationIds.clear();
    final generation = ++_puzzleGeneration;

    _bindPuzzleSession(authProvider);

    final initialAuthGeneration = authProvider.sessionGeneration;

    _clearWrongMoveHighlight();

    _stopTimer();
    _stopBonusTimer();

    _controller?.dispose();
    _controller = null;

    setState(() {
      _isLoading = true;
      _isSolved = false;
      _isSubmitting = false;
      _hasSubmitted = false;
      _isReplay = false;
      _usedHint = false;
      _hintCount = 0;
      _serverCanUseHint = false;
      _isScoreDepleted = false;
      _hintToSquare = null;
      _hasStarted = false;
      _isAuthenticated = false;
      _showCompletionAnimation = false;

      _bonusSaveFailed = false;
      _playingReply = false;
      _isBonusMode = false;
      _isBonusLoading = false;
      _isBonusSubmitting = false;
      _isBonusCompleted = false;
      _isBonusExpired = false;
      _isBonusStarted = false;
      _isBonusEligible = false;
      _showBonusCompletionAnimation = false;

      _bonusPuzzle = null;
      _bonusHintUsed = false;
      _bonusHintCount = 0;
      _serverCanUseBonusHint = false;
      _isBonusScoreDepleted = false;
      _bonusHintToSquare = null;
      _bonusError = null;
      _bonusHintSquare = null;
      _bonusScore = null;
      _bonusRemainingSeconds = _bonusDurationSeconds;
      _bonusPosition = null;
      _bonusStartingPosition = null;
      _bonusLastMove = null;
      _bonusNextMoveIndex = 0;
      _bonusWrongMoves = 0;
      _bonusFeedbackKind = _PuzzleFeedbackKind.info;
      _bonusFeedback = (l10n) => l10n.bonusPreparing;

      _errorMessage = null;
      _submissionError = null;
      _hintSquare = null;
      _hintToSquare = null;

      _feedbackKind = _PuzzleFeedbackKind.info;
      _feedback = (l10n) => l10n.puzzleLoading;

      _puzzle = null;
      _resettableSessionId = null;
      _position = null;
      _startingPosition = null;
      _lastMove = null;

      _nextMoveIndex = 0;
      _elapsedSeconds = 0;
      _dailyElapsedAtSync = 0;
      _dailyElapsedClock
        ..stop()
        ..reset();
      _wrongMoves = 0;

      _sessionId = null;
      _sessionScore = null;
      _acceptedScore = null;
    });

    try {
      await authProvider.initialize();

      if (!mounted ||
          generation != _puzzleGeneration ||
          initialAuthGeneration != authProvider.sessionGeneration) {
        return;
      }

      _bindPuzzleSession(authProvider);

      if (!_isCurrentGeneration(generation)) return;

      final isAuthenticated = authProvider.isLoggedIn;

      final clientId = await _clientIdStorage.getClientId();

      if (!_isCurrentGeneration(generation)) return;

      final response = await _puzzleApiService.getTodayPuzzle(
        clientId: clientId,
      );

      if (!_isCurrentGeneration(generation)) return;

      if (!response.success || response.data == null) {
        throw ApiFailure.fromResponse(response);
      }

      final puzzle = response.data!;

      if (!_isCurrentGeneration(generation)) return;

      final previous = puzzle.resettableSessionId;
      if (resetExisting &&
          previous != null &&
          (!isAuthenticated || puzzle.hasRecordedAttempt)) {
        await _puzzleApiService.resetDailySession(
          sessionId: previous,
          clientId: clientId,
        );
        if (!_isCurrentGeneration(generation)) return;
      }

      _resettableSessionId = resetExisting ? null : previous;
      _puzzle = puzzle;
      _position = null;
      _startingPosition = null;

      setState(() {
        _isLoading = false;
        _isAuthenticated = isAuthenticated;

        _hasSubmitted = puzzle.hasRecordedAttempt;
        _isReplay = puzzle.hasRecordedAttempt;
        _isSolved = false;

        _acceptedScore = isAuthenticated ? puzzle.previousScore : null;

        _feedbackKind = _PuzzleFeedbackKind.info;
        _feedback = (l10n) => puzzle.hasRecordedAttempt
            ? l10n.puzzlePreviouslyCompleted
            : l10n.puzzleReady;
      });

      if (isAuthenticated && puzzle.hasRecordedAttempt) {
        await _loadBonusStatus();
      }
    } catch (error, stackTrace) {
      _debugLog('Puzzle yükleme hatası: $error');
      _debugLog('$stackTrace');

      if (!_isCurrentGeneration(generation)) return;

      setState(() {
        _isLoading = false;
        _errorMessage = ApiFailure.fromException(error);
      });
    }
  }

  @override
  Future<void> _startPuzzle() async {
    if (_hasStarted || _isLoading || _isSubmitting || _puzzle == null) {
      return;
    }

    final generation = _puzzleGeneration;

    if (!_isCurrentGeneration(generation)) return;

    _clearWrongMoveHighlight();
    final isReplay = _hasSubmitted;

    _stopTimer();

    setState(() {
      _isSubmitting = true;
      _isSolved = false;
      _isReplay = isReplay;
      _hasStarted = false;

      _sessionId = null;
      _sessionScore = null;

      _elapsedSeconds = 0;
      _dailyElapsedAtSync = 0;
      _dailyElapsedClock
        ..stop()
        ..reset();
      _wrongMoves = 0;
      _usedHint = false;
      _hintCount = 0;
      _serverCanUseHint = false;
      _isScoreDepleted = false;
      _hintToSquare = null;
      _hintSquare = null;
      _hintToSquare = null;
      _lastMove = null;
      _nextMoveIndex = 0;

      _submissionError = null;
      _feedbackKind = _PuzzleFeedbackKind.info;
      _feedback = (l10n) => l10n.puzzleSessionStarting;
    });

    try {
      final clientId = await _clientIdStorage.getClientId();

      if (!_isCurrentGeneration(generation)) return;

      final previous = _resettableSessionId;
      if (_canResetDaily && previous != null) {
        await _puzzleApiService.resetDailySession(
          sessionId: previous,
          clientId: clientId,
        );
        if (!_isCurrentGeneration(generation)) return;
      }

      _resettableSessionId = null;
      final response = await _puzzleApiService.startPuzzleSession(
        clientId: clientId,
      );

      if (!_isCurrentGeneration(generation)) return;

      _debugLog("START PUZZLE DATA: ${response.data}");

      if (!response.success || response.data == null) {
        throw ApiFailure.fromResponse(response);
      }

      final data = response.data!;

      final sessionId = data.sessionId;
      final fen = data.fen;

      if (sessionId == null) {
        throw Exception('Sunucudan oturum numarası alınamadı.');
      }

      if (fen == null || fen.trim().isEmpty) {
        throw Exception('Sunucu bulmaca oturumu için FEN bilgisi döndürmedi.');
      }

      final playedMoves = data.playedMoves;

      final currentPosition = _buildPositionFromPlayedMoves(fen, playedMoves);

      _debugLog('POSITION AFTER OPPONENT MOVE: ${currentPosition.fen}');

      final startingPosition = _positionAfterFirstMove(fen, playedMoves);

      final startedAtUtc = data.startedAtUtc;

      final serverCompleted = data.isCompleted || data.isSolved;

      _sessionId = sessionId;
      _position = currentPosition;
      _startingPosition = startingPosition;
      _lastMove = _lastPlayedMove(playedMoves);

      _nextMoveIndex = data.currentMoveIndex == 0
          ? playedMoves.length
          : data.currentMoveIndex;

      final responseTimeUtc =
          response.timestamp?.toUtc() ?? DateTime.now().toUtc();
      _dailyElapsedAtSync = startedAtUtc == null
          ? 0
          : responseTimeUtc
                .difference(startedAtUtc)
                .inSeconds
                .clamp(0, 86400)
                .toInt();
      _elapsedSeconds = _dailyElapsedAtSync;

      _wrongMoves = data.wrongMoves;
      _usedHint = data.usedHint;
      _hintCount = data.hintCount;
      _serverCanUseHint = data.canUseHint;
      _isScoreDepleted = data.isScoreDepleted;
      _hintSquare = data.hintFromSquare;
      _hintToSquare = data.hintToSquare;

      _controller?.dispose();

      _controller = ChessboardController(game: _buildGame(currentPosition));

      if (!_isCurrentGeneration(generation)) return;

      if (data.isScoreDepleted) {
        _applyDailyScoreDepletion();
        return;
      }

      if (serverCompleted) {
        final sessionScore = data.score;

        setState(() {
          _isSubmitting = false;
          _isSolved = true;
          _hasSubmitted = true;
          _hasStarted = false;
          _sessionScore = sessionScore;

          if (!isReplay && _isAuthenticated && sessionScore != null) {
            _acceptedScore = sessionScore;
          }

          _feedbackKind = _PuzzleFeedbackKind.info;
          _feedback = (l10n) => l10n.sessionAlreadyCompleted;
        });

        return;
      }

      setState(() {
        _isSubmitting = false;
        _hasStarted = true;
        _feedbackKind = _PuzzleFeedbackKind.success;
        _feedback = (l10n) => l10n.yourTurnFindMove;
      });

      _dailyElapsedClock
        ..reset()
        ..start();
      _startTimer();
    } catch (error, stackTrace) {
      _debugLog('Günlük oturum başlatma hatası: $error');
      _debugLog('$stackTrace');

      if (!_isCurrentGeneration(generation)) return;

      setState(() {
        _isSubmitting = false;
        _hasStarted = false;
        _submissionError = ApiFailure.fromException(error);
        _feedbackKind = _PuzzleFeedbackKind.info;
        _feedback = (l10n) => l10n.puzzleStartFailed;
      });
    }
  }

  @override
  Future<void> _onMove(Move move, {bool? viaDragAndDrop}) async {
    if (_isBonusMode) {
      await _onBonusMove(move);
      return;
    }

    if (_isDailyStatusChecking) {
      _restoreBoard();
      return;
    }

    if (_isSubmitting) return;
    if (!_hasStarted || _isSolved || _isScoreDepleted || _isLoading) {
      _restoreBoard();
      return;
    }

    final position = _position;

    if (position == null) return;

    if (!position.isLegal(move)) {
      _restoreBoard();
      return;
    }

    await _submitDailyMove(position, move);
  }

  Future<void> _submitDailyMove(Position position, Move move) async {
    final sessionId = _sessionId;

    if (_isSubmitting ||
        !_hasStarted ||
        _isSolved ||
        _isScoreDepleted ||
        sessionId == null) {
      return;
    }

    final generation = _puzzleGeneration;

    if (!_isCurrentGeneration(generation)) return;
    final expectedMoveIndex = _nextMoveIndex;

    setState(() {
      _playingReply = false;
      _clearWrongMoveHighlight();
      _isSubmitting = true;
    });

    try {
      final arrival = _previewMove(position, move);
      final clientId = await _clientIdStorage.getClientId();

      if (!_isCurrentGeneration(generation)) return;

      final response = await _sendOperation(
        'daily:$generation:$sessionId:move:$expectedMoveIndex:${move.uci}',
        generation,
        (operationId) => _puzzleApiService.submitPuzzleMove(
          sessionId: sessionId,
          uci: move.uci,
          clientId: clientId,
          expectedMoveIndex: expectedMoveIndex,
          operationId: operationId,
        ),
      );

      if (!_isCurrentGeneration(generation)) return;

      if (!response.success) {
        final errorCode = response.errorCode ?? '';

        setState(() {
          _isSubmitting = false;

          if (errorCode == 'ANIMATION_IN_PROGRESS') {
            _feedbackKind = _PuzzleFeedbackKind.info;
            _feedback = (l10n) => l10n.waitForOpponent;
          } else if (errorCode == 'PUZZLE_ALREADY_COMPLETED') {
            _isSolved = true;
            _hasSubmitted = true;
            _feedbackKind = _PuzzleFeedbackKind.info;
            _feedback = (l10n) => l10n.sessionAlreadyCompleted;
          } else {
            _feedbackKind = _PuzzleFeedbackKind.info;
            _feedback = (l10n) => ApiErrorLocalizer.responseMessage(
              l10n,
              response,
              fallback: l10n.moveSendFailed,
            );
          }
        });

        _restoreBoard();
        return;
      }

      final data = response.data;

      if (data == null) {
        throw Exception('Sunucudan hamle bilgisi alınamadı.');
      }

      final playedMoves = data.playedMoves;
      final serverMoveIndex = data.currentMoveIndex ?? playedMoves.length;
      final serverWrongMoves = data.wrongMoves ?? _wrongMoves;
      final serverUsedHint = data.usedHint;

      _hintCount = data.hintCount;
      _serverCanUseHint = data.canUseHint;
      _isScoreDepleted = data.isScoreDepleted;
      final serverCompleted = data.isCompleted || data.isSolved;

      if (data.isScoreDepleted) {
        _wrongMoves = serverWrongMoves;
        _usedHint = serverUsedHint;

        _restoreBoard();
        _applyDailyScoreDepletion();
        return;
      }

      final oldMoveCount = _nextMoveIndex;

      if (playedMoves.length <= oldMoveCount && serverCompleted) {
        _restoreBoard();
        _wrongMoves = serverWrongMoves;
        _usedHint = serverUsedHint;
        await _finishPuzzle(data, generation: generation);
        return;
      }
      if (playedMoves.length <= oldMoveCount) {
        final wrong = serverWrongMoves > _wrongMoves;
        setState(() {
          _wrongMoves = serverWrongMoves;
          _usedHint = serverUsedHint;
          _feedbackKind = wrong
              ? _PuzzleFeedbackKind.wrong
              : _PuzzleFeedbackKind.info;
          _feedback = (l10n) =>
              wrong ? l10n.wrongMoveRetry : l10n.yourTurnFindMove;
        });

        if (wrong) {
          await _returnWrongMove(position, move, arrival, generation);
          if (!_isCurrentGeneration(generation)) return;
        } else {
          _restoreBoard();
        }
        setState(() => _isSubmitting = false);
        return;
      }

      final playerMoves = playedMoves.take(oldMoveCount + 1).toList();

      final playerPosition = _buildPositionFromPlayedMoves(
        _startingPosition!.fen,
        playerMoves.skip(1).toList(),
      );

      _position = playerPosition;
      _lastMove = _lastPlayedMove(playerMoves);

      _wrongMoves = serverWrongMoves;
      _usedHint = serverUsedHint;

      _controller?.updatePosition(
        _buildGame(playerPosition),
        animate: true,
        resetPremove: true,
      );

      if (playedMoves.length > oldMoveCount + 1) {
        setState(() => _playingReply = true);
        await Future.delayed(_opponentReplyDelay);
        if (!_isCurrentGeneration(generation)) return;
        final replyPosition = _buildPositionFromPlayedMoves(
          playerPosition.fen,
          playedMoves.skip(oldMoveCount + 1).toList(),
        );
        _position = replyPosition;
        _lastMove = _lastPlayedMove(playedMoves);
        _controller?.updatePosition(
          _buildGame(replyPosition),
          animate: true,
          resetPremove: true,
        );
        await Future.delayed(_opponentAnimationDelay);
        if (!_isCurrentGeneration(generation)) return;
        _playingReply = false;
      } else {
        await arrival;
        if (!_isCurrentGeneration(generation)) return;
      }
      _nextMoveIndex = serverMoveIndex > 0
          ? serverMoveIndex
          : playedMoves.length;
      _hintSquare = data.hintFromSquare;
      _hintToSquare = data.hintToSquare;

      if (serverCompleted) {
        await _finishPuzzle(data, generation: generation);
        return;
      }

      if (!_isCurrentGeneration(generation)) return;

      setState(() {
        _isSubmitting = false;
        _feedbackKind = _PuzzleFeedbackKind.success;
        _feedback = (l10n) => l10n.correctMoveYourTurn;
        _hintSquare = null;
        _hintToSquare = null;
      });
    } catch (error, stackTrace) {
      _debugLog('Günlük hamle gönderme hatası: $error');
      _debugLog('$stackTrace');

      if (!_isCurrentGeneration(generation)) return;

      setState(() {
        _isSubmitting = false;
        _feedbackKind = _PuzzleFeedbackKind.info;
        _feedback = (l10n) => l10n.moveSendRetry;
      });

      _restoreBoard();
    }
  }

  @override
  void _applyDailyScoreDepletion() {
    _stopTimer();
    _clearWrongMoveHighlight();

    setState(() {
      _isScoreDepleted = true;
      _isSolved = false;
      _hasSubmitted = true;
      _hasStarted = false;
      _isSubmitting = false;
      _playingReply = false;

      _sessionScore = 0.0;

      if (_isAuthenticated && !_isReplay) {
        _acceptedScore = 0.0;
      }

      _serverCanUseHint = false;
      _hintSquare = null;
      _hintToSquare = null;

      _showCompletionAnimation = false;
      _submissionError = null;

      _feedbackKind = _PuzzleFeedbackKind.info;
      _feedback = (l10n) => l10n.scoreDepleted;
    });

    if (_isAuthenticated && !_isReplay) {
      final generation = _puzzleGeneration;

      unawaited(_refreshLeaderboardSafely(generation: generation));

      unawaited(_refreshProfileSafely(generation: generation));
    }
  }

  void _restoreBoard() {
    final position = _position;

    if (position == null) return;

    _controller?.updatePosition(
      _buildGame(position),
      animate: false,
      resetPremove: true,
    );
  }

  @override
  Future<void> _useHint() async {
    final sessionId = _sessionId;

    if (!_canUseHint || sessionId == null) return;

    final generation = _puzzleGeneration;

    if (!_isCurrentGeneration(generation)) return;

    setState(() {
      _playingReply = false;
      _clearWrongMoveHighlight();
      _isSubmitting = true;
    });

    try {
      final clientId = await _clientIdStorage.getClientId();

      if (!_isCurrentGeneration(generation)) return;

      final response = await _sendOperation(
        'daily:$generation:$sessionId:hint:$_nextMoveIndex',
        generation,
        (operationId) => _puzzleApiService.usePuzzleHint(
          sessionId: sessionId,
          clientId: clientId,
          expectedMoveIndex: _nextMoveIndex,
          operationId: operationId,
        ),
      );

      if (!_isCurrentGeneration(generation)) return;

      if (!response.success || response.data == null) {
        throw ApiFailure.fromResponse(response);
      }

      final data = response.data!;
      if (data.isScoreDepleted) {
        _hintCount = data.hintCount;
        _usedHint = data.hintCount > 0;

        _applyDailyScoreDepletion();
        return;
      }

      final hintSquare = data.hintFromSquare;
      final hintTarget = data.hintToSquare;

      if (!data.isScoreDepleted && (hintSquare == null || hintTarget == null)) {
        throw Exception('Sunucudan ipucu hamlesi alınamadı.');
      }

      setState(() {
        _isSubmitting = false;
        _usedHint = data.hintCount > 0;
        _hintSquare = hintSquare;
        _hintToSquare = hintTarget;
        _hintCount = data.hintCount;
        _serverCanUseHint = data.canUseHint;
        _isScoreDepleted = data.isScoreDepleted;
        _feedbackKind = _PuzzleFeedbackKind.info;
        _feedback = (l10n) => l10n.hintUsed;
      });
    } catch (error, stackTrace) {
      _debugLog('Günlük ipucu hatası: $error');
      _debugLog('$stackTrace');

      if (!_isCurrentGeneration(generation)) return;

      setState(() {
        _isSubmitting = false;
        _feedbackKind = _PuzzleFeedbackKind.info;
        _feedback = (l10n) => ApiErrorLocalizer.exceptionMessage(l10n, error);
      });
    }
  }

  Future<void> _finishPuzzle(
    PuzzleActionResult data, {
    required int generation,
  }) async {
    if (!_isCurrentGeneration(generation) || _isSolved) return;

    if (data.isScoreDepleted) {
      _applyDailyScoreDepletion();
      return;
    }

    _stopTimer();

    if (_isAuthenticated && !_isReplay) {
      unawaited(_refreshProfileSafely(generation: generation));
    }

    setState(() {
      _showCompletionAnimation = true;
      _feedbackKind = _PuzzleFeedbackKind.info;
      _feedback = (l10n) => l10n.puzzleCompleted;
    });

    await Future.delayed(_completionDuration);

    if (!_isCurrentGeneration(generation)) return;

    final score = data.score;

    setState(() {
      _showCompletionAnimation = false;
      _isSolved = true;
      _hasSubmitted = true;
      _isSubmitting = false;

      _sessionScore = score;

      if (!_isReplay && _isAuthenticated && score != null) {
        _acceptedScore = score;
      }

      _feedbackKind = _PuzzleFeedbackKind.info;
      _feedback = _isReplay
          ? (l10n) => l10n.replayCompleted
          : (l10n) => l10n.puzzleSolvedCongratulations;

      _submissionError = null;
    });

    // Misafirler liderlik tablosunu yenilemez ve bonus yüklemez.
    // Tekrar çözüm de ilk günlük puanı değiştirmez.
    if (_isAuthenticated && !_isReplay) {
      await _refreshLeaderboardSafely(generation: generation);

      if (!_isCurrentGeneration(generation)) return;

      await _loadBonusStatus();
    }
  }
}
