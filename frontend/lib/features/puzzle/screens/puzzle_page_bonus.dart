part of 'puzzle_page.dart';

mixin _PuzzleBonus on _PuzzlePageBase {
  @override
  Future<void> _loadBonusStatus() async {
    if (!_isAuthenticated || _isBonusLoading || !mounted) {
      return;
    }

    final generation = _puzzleGeneration;

    if (!_isCurrentGeneration(generation)) return;

    setState(() {
      _isBonusLoading = true;
    });

    try {
      final response = await _puzzleApiService.getBonusPuzzle();

      if (!_isCurrentGeneration(generation)) return;

      if (!response.success || response.data == null) {
        setState(() {
          _isBonusLoading = false;
          _isBonusEligible = false;
          _bonusError = ApiFailure.fromResponse(response);
        });
        return;
      }

      final bonus = response.data!;

      setState(() {
        _bonusPuzzle = bonus;
        _bonusHintUsed = bonus.usedHint;
        _isBonusEligible = bonus.isEligible;
        _isBonusCompleted = bonus.isCompleted;
        _isBonusExpired = bonus.isExpired;
        _isBonusStarted = bonus.startedAtUtc != null;
        _bonusRemainingSeconds =
            bonus.remainingSeconds ?? _bonusDurationSeconds;
        _bonusScore = bonus.score;
        _bonusWrongMoves = bonus.wrongMoves;
        _bonusHintSquare = bonus.hintSquare;
        _isBonusLoading = false;
        _bonusError = null;
      });
    } catch (error, stackTrace) {
      _debugLog('Bonus durum kontrol hatası: $error');
      _debugLog('$stackTrace');

      if (!_isCurrentGeneration(generation)) return;

      setState(() {
        _isBonusLoading = false;
        _isBonusEligible = false;
        _bonusError = ApiFailure.fromException(error);
      });
    }
  }

  @override
  Future<void> _startBonusPuzzle() async {
    if (!_isAuthenticated ||
        !_isBonusEligible ||
        _isBonusLoading ||
        _isBonusCompleted ||
        _isBonusExpired) {
      return;
    }

    final generation = _puzzleGeneration;

    if (!_isCurrentGeneration(generation)) return;

    setState(() {
      _isBonusLoading = true;
      _bonusError = null;
      _playingReply = false;
      _clearWrongMoveHighlight();
      _bonusFeedbackKind = _PuzzleFeedbackKind.info;
      _bonusFeedback = (l10n) => l10n.bonusPreparing;
    });

    try {
      final response = await _puzzleApiService.getBonusPuzzle();

      if (!_isCurrentGeneration(generation)) return;

      if (!response.success || response.data == null) {
        throw ApiFailure.fromResponse(response);
      }

      final bonus = response.data!;

      if (bonus.isExpired || bonus.isCompleted) {
        setState(() {
          _bonusPuzzle = bonus;
          _bonusHintUsed = bonus.usedHint;
          _isBonusExpired = bonus.isExpired;
          _isBonusCompleted = bonus.isCompleted;
          _bonusScore = bonus.score;
          _bonusRemainingSeconds = bonus.remainingSeconds ?? 0;
          _isBonusLoading = false;
        });
        return;
      }

      final isStarted = bonus.startedAtUtc != null;

      _stopBonusTimer();
      _controller?.dispose();
      _controller = null;

      // Bonus henüz başlamadıysa hazırlık ekranını aç.
      // Bu aşamada sunucunun FEN döndürmemesi gerekir.
      if (!isStarted) {
        _bonusPuzzle = bonus;
        _bonusHintUsed = bonus.usedHint;
        _bonusPosition = null;
        _bonusStartingPosition = null;
        _bonusLastMove = null;
        _bonusNextMoveIndex = 0;
        _bonusWrongMoves = bonus.wrongMoves;
        _bonusRemainingSeconds =
            bonus.remainingSeconds ?? _bonusDurationSeconds;
        _bonusScore = bonus.score;
        _bonusHintSquare = bonus.hintSquare;

        setState(() {
          _isBonusMode = true;
          _isBonusStarted = false;
          _isBonusCompleted = false;
          _isBonusExpired = false;
          _isBonusLoading = false;
          _bonusFeedbackKind = _PuzzleFeedbackKind.info;
          _bonusFeedback = (l10n) => l10n.bonusReady;
        });

        return;
      }

      // Daha önce başlatılmış bonus oturumuna devam ediliyor.
      // Bu durumda GET /bonus FEN dönebilir.
      final fen = bonus.fen;

      if (fen == null || fen.trim().isEmpty) {
        throw Exception(
          'Başlatılmış bonus bulmaca için FEN bilgisi bulunamadı.',
        );
      }

      final playedMoves = bonus.playedMoves;

      final currentPosition = _buildPositionFromPlayedMoves(fen, playedMoves);

      final startingPosition = _positionAfterFirstMove(fen, playedMoves);

      if (!_isCurrentGeneration(generation)) return;

      _bonusPuzzle = bonus;
      _bonusHintUsed = bonus.usedHint;
      _bonusPosition = currentPosition;
      _bonusStartingPosition = startingPosition;
      _bonusLastMove = _lastPlayedMove(playedMoves);
      _bonusNextMoveIndex = playedMoves.length;
      _bonusWrongMoves = bonus.wrongMoves;
      _bonusRemainingSeconds = bonus.remainingSeconds ?? _bonusDurationSeconds;
      _bonusScore = bonus.score;
      _bonusHintSquare = bonus.hintSquare;

      _controller = ChessboardController(
        game: _buildBonusGame(currentPosition),
      );

      setState(() {
        _isBonusMode = true;
        _isBonusStarted = true;
        _isBonusCompleted = false;
        _isBonusExpired = false;
        _isBonusLoading = false;
        _bonusFeedbackKind = _PuzzleFeedbackKind.info;
        _bonusFeedback = (l10n) => l10n.bonusResumed;
      });

      _startBonusTimer();
    } catch (error, stackTrace) {
      _debugLog('Bonus hazırlama hatası: $error');
      _debugLog('$stackTrace');

      if (!_isCurrentGeneration(generation)) return;

      setState(() {
        _isBonusLoading = false;
        _bonusError = ApiFailure.fromException(error);
      });
    }
  }

  @override
  Future<void> _beginBonusPuzzle() async {
    if (!_isAuthenticated ||
        !_isBonusMode ||
        _isBonusStarted ||
        _isBonusLoading ||
        _isBonusCompleted ||
        _isBonusExpired) {
      return;
    }

    final generation = _puzzleGeneration;

    if (!_isCurrentGeneration(generation)) return;

    setState(() {
      _isBonusLoading = true;
      _bonusError = null;
      _bonusFeedbackKind = _PuzzleFeedbackKind.info;
      _bonusFeedback = (l10n) => l10n.bonusStarting;
    });

    try {
      final response = await _puzzleApiService.startBonusPuzzle();

      if (!_isCurrentGeneration(generation)) return;

      if (!response.success || response.data == null) {
        throw ApiFailure.fromResponse(response);
      }

      final bonus = response.data!;

      if (bonus.isExpired || bonus.isCompleted) {
        setState(() {
          _bonusPuzzle = bonus;
          _bonusHintUsed = bonus.usedHint;
          _isBonusExpired = bonus.isExpired;
          _isBonusCompleted = bonus.isCompleted;
          _bonusScore = bonus.score;
          _bonusRemainingSeconds = 0;
          _isBonusLoading = false;
        });

        _stopBonusTimer();
        return;
      }

      if (bonus.startedAtUtc == null) {
        throw Exception('Sunucu bonus başlangıç zamanını döndürmedi.');
      }

      final fen = bonus.fen;

      if (fen == null || fen.trim().isEmpty) {
        throw Exception(
          'Sunucu başlatılan bonus bulmaca için FEN bilgisi döndürmedi.',
        );
      }

      final playedMoves = bonus.playedMoves;

      final currentPosition = _buildPositionFromPlayedMoves(fen, playedMoves);

      final startingPosition = _positionAfterFirstMove(fen, playedMoves);

      if (!_isCurrentGeneration(generation)) return;

      _bonusPuzzle = bonus;
      _bonusHintUsed = bonus.usedHint;
      _bonusPosition = currentPosition;
      _bonusStartingPosition = startingPosition;
      _bonusLastMove = _lastPlayedMove(playedMoves);
      _bonusNextMoveIndex = playedMoves.length;
      _bonusWrongMoves = bonus.wrongMoves;
      _bonusHintSquare = bonus.hintSquare;
      _bonusScore = bonus.score;

      _controller?.dispose();

      _controller = ChessboardController(
        game: _buildBonusGame(currentPosition),
      );

      setState(() {
        _isBonusStarted = true;
        _isBonusCompleted = false;
        _isBonusExpired = false;
        _bonusRemainingSeconds =
            bonus.remainingSeconds ?? _bonusDurationSeconds;
        _isBonusLoading = false;
        _bonusFeedbackKind = _PuzzleFeedbackKind.success;
        _bonusFeedback = (l10n) => l10n.bonusTimerStarted;
      });

      _startBonusTimer();
    } catch (error, stackTrace) {
      _debugLog('Bonus başlatma hatası: $error');
      _debugLog('$stackTrace');

      if (!_isCurrentGeneration(generation)) return;

      setState(() {
        _isBonusLoading = false;
        _bonusError = ApiFailure.fromException(error);
        _bonusFeedbackKind = _PuzzleFeedbackKind.info;
        _bonusFeedback = (l10n) => l10n.bonusStartFailed;
      });
    }
  }

  @override
  Future<void> _onBonusMove(Move move) async {
    if (_isBonusLoading || _isBonusSubmitting) return;
    if (!_isAuthenticated ||
        !_isBonusMode ||
        !_isBonusStarted ||
        _isBonusCompleted ||
        _isBonusExpired ||
        _bonusRemainingSeconds <= 0) {
      _restoreBonusBoard();
      return;
    }

    final generation = _puzzleGeneration;

    if (!_isCurrentGeneration(generation)) return;
    final expectedMoveIndex = _bonusNextMoveIndex;

    final position = _bonusPosition;
    final bonus = _bonusPuzzle;

    if (position == null || bonus == null) return;

    if (!position.isLegal(move)) {
      _restoreBonusBoard();
      return;
    }

    setState(() {
      _playingReply = false;
      _clearWrongMoveHighlight();
      _isBonusLoading = true;
    });

    try {
      final arrival = _previewMove(position, move);
      final response = await _sendOperation(
        'bonus:$generation:move:$expectedMoveIndex:${move.uci}',
        generation,
            (operationId) => _puzzleApiService.submitBonusMove(
          uci: move.uci,
          expectedMoveIndex: expectedMoveIndex,
          operationId: operationId,
        ),
      );

      if (!_isCurrentGeneration(generation)) return;

      if (!response.success) {
        final errorCode = response.errorCode ?? '';

        setState(() {
          _isBonusLoading = false;

          if (errorCode == 'ANIMATION_IN_PROGRESS') {
            _bonusFeedbackKind = _PuzzleFeedbackKind.info;
            _bonusFeedback = (l10n) => l10n.waitForOpponent;
          } else if (errorCode == 'BONUS_TIME_EXPIRED') {
            _bonusRemainingSeconds = 0;
            _isBonusExpired = true;
            _bonusFeedbackKind = _PuzzleFeedbackKind.info;
            _bonusFeedback = (l10n) => l10n.bonusTimeExpired;
          } else if (errorCode == 'BONUS_ALREADY_COMPLETED') {
            _isBonusCompleted = true;
            _bonusFeedbackKind = _PuzzleFeedbackKind.info;
            _bonusFeedback = (l10n) => l10n.bonusAlreadyCompleted;
          } else {
            _bonusFeedbackKind = _PuzzleFeedbackKind.info;
            _bonusFeedback = (l10n) => ApiErrorLocalizer.responseMessage(
              l10n,
              response,
              fallback: l10n.moveSendFailed,
            );
          }
        });

        if (_isBonusExpired || _isBonusCompleted) {
          _stopBonusTimer();
        }

        _restoreBonusBoard();
        return;
      }

      final data = response.data;

      if (data == null) {
        throw Exception('Sunucudan hamle bilgisi alınamadı.');
      }

      final playedMoves = data.playedMoves;
      final serverWrongMoves = data.wrongMoves ?? _bonusWrongMoves;
      final serverMoveIndex = data.currentMoveIndex ?? playedMoves.length;
      final serverCompleted = data.isCompleted || data.isSolved;
      final serverExpired = data.isExpired;

      if (serverCompleted || serverExpired) _stopBonusTimer();

      final oldMoveCount = _bonusNextMoveIndex;

      if (serverExpired || (serverCompleted && playedMoves.length <= oldMoveCount)) {
        _restoreBonusBoard();
        setState(() {
          _isBonusLoading = false;
          _isBonusExpired = serverExpired;
          _isBonusCompleted = serverCompleted;
          _bonusWrongMoves = serverWrongMoves;
        });
        if (serverCompleted && !serverExpired) await _finishBonusPuzzle(generation: generation);
        return;
      }
      if (playedMoves.length <= oldMoveCount) {
        final wrong = serverWrongMoves > _bonusWrongMoves;
        setState(() {
          _bonusWrongMoves = serverWrongMoves;
          _bonusFeedbackKind = wrong ? _PuzzleFeedbackKind.wrong : _PuzzleFeedbackKind.info;
          _bonusFeedback = (l10n) => wrong ? l10n.wrongMoveRetry : l10n.yourTurnFindMove;
        });

        if (wrong && _bonusRemainingSeconds > 0) {
          await _returnWrongMove(position, move, arrival, generation);
          if (!_isCurrentGeneration(generation)) return;
        } else {
          _restoreBonusBoard();
        }
        setState(() => _isBonusLoading = false);
        return;
      }

      final playerMoves = playedMoves.take(oldMoveCount + 1).toList();

      final playerPosition = _buildPositionFromPlayedMoves(
        bonus.fen!,
        playerMoves,
      );

      _bonusPosition = playerPosition;
      _bonusLastMove = _lastPlayedMove(playerMoves);

      _bonusWrongMoves = serverWrongMoves;

      _controller?.updatePosition(
        _buildBonusGame(playerPosition),
        animate: true,
        resetPremove: true,
      );

      if (playedMoves.length > oldMoveCount + 1) {
        setState(() => _playingReply = true);
        await Future.delayed(_opponentReplyDelay);
        if (!_isCurrentGeneration(generation)) return;
        final replyPosition = _buildPositionFromPlayedMoves(
            playerPosition.fen, playedMoves.skip(oldMoveCount + 1).toList());
        _bonusPosition = replyPosition;
        _bonusLastMove = _lastPlayedMove(playedMoves);
        _controller?.updatePosition(_buildBonusGame(replyPosition), animate: true, resetPremove: true);
        await Future.delayed(_opponentAnimationDelay);
        if (!_isCurrentGeneration(generation)) return;
        _playingReply = false;
      } else {
        await arrival;
        if (!_isCurrentGeneration(generation)) return;
      }
      _bonusNextMoveIndex = serverMoveIndex > 0 ? serverMoveIndex : playedMoves.length;
      _bonusHintSquare = null;


      setState(() {
        _isBonusLoading = false;
        _bonusFeedbackKind = _PuzzleFeedbackKind.success;
        _bonusFeedback = (l10n) => l10n.correctMove;
        _isBonusExpired = serverExpired;
        _isBonusCompleted = serverCompleted;
      });

      if (_isBonusExpired) {
        _stopBonusTimer();
        return;
      }

      if (_isBonusCompleted) {
        await _finishBonusPuzzle(generation: generation);
      }
    } catch (error, stackTrace) {
      _debugLog('Bonus hamle hatası: $error');
      _debugLog('$stackTrace');

      if (!_isCurrentGeneration(generation)) return;

      setState(() {
        _isBonusLoading = false;
        _bonusFeedbackKind = _PuzzleFeedbackKind.info;
        _bonusFeedback = (l10n) => l10n.moveSendRetry;
      });

      _restoreBonusBoard();
    }
  }

  void _restoreBonusBoard() {
    final position = _bonusPosition;

    if (position == null) return;

    _controller?.updatePosition(
      _buildBonusGame(position),
      animate: false,
      resetPremove: true,
    );
  }

  @override
  Future<void> _useBonusHint() async {
    if (!_canUseBonusHint) return;

    final generation = _puzzleGeneration;

    if (!_isCurrentGeneration(generation)) return;

    setState(() {
      _clearWrongMoveHighlight();
      _isBonusLoading = true;
    });

    try {
      final response = await _sendOperation(
        'bonus:$generation:hint:$_bonusNextMoveIndex',
        generation,
            (operationId) => _puzzleApiService.useBonusHint(
          operationId: operationId,
        ),
      );

      if (!_isCurrentGeneration(generation)) return;

      if (!response.success || response.data == null) {
        throw ApiFailure.fromResponse(response);
      }

      final data = response.data!;
      final hintSquare = data.hintSquare;

      if (hintSquare == null || hintSquare.isEmpty) {
        throw Exception('Sunucu ipucu karesini döndürmedi.');
      }

      setState(() {
        _isBonusLoading = false;
        _bonusHintSquare = hintSquare;
        _bonusHintUsed = true;
        _bonusFeedbackKind = _PuzzleFeedbackKind.info;
        _bonusFeedback = (l10n) => l10n.hintMovePiece(hintSquare);
      });
    } catch (error, stackTrace) {
      _debugLog('Bonus ipucu hatası: $error');
      _debugLog('$stackTrace');

      if (!_isCurrentGeneration(generation)) return;

      setState(() {
        _isBonusLoading = false;
        _bonusFeedbackKind = _PuzzleFeedbackKind.info;
        _bonusFeedback = (l10n) =>
            ApiErrorLocalizer.exceptionMessage(l10n, error);
      });
    }
  }

  @override
  Future<void> _finishBonusPuzzle({required int generation}) async {
    if (!_isCurrentGeneration(generation) ||
        !_isAuthenticated ||
        _isBonusSubmitting) {
      return;
    }

    _stopBonusTimer();

    setState(() {
      _bonusSaveFailed = false;
      _isBonusSubmitting = true;
      _bonusFeedbackKind = _PuzzleFeedbackKind.info;
      _bonusFeedback = (l10n) => l10n.bonusResultSaving;
    });

    try {
      final response = await _puzzleApiService.submitBonusPuzzle();

      if (!_isCurrentGeneration(generation)) return;

      if (!response.success) {
        throw ApiFailure.fromResponse(response);
      }

      final score = response.data?.score;

      setState(() {
        _bonusScore = score;
        _isBonusCompleted = true;
        _isBonusExpired = false;
        _isBonusSubmitting = false;
        _isBonusLoading = false;
        _bonusRemainingSeconds = 0;
        _bonusFeedbackKind = _PuzzleFeedbackKind.info;
        _bonusFeedback = (l10n) =>
        score != null ? l10n.bonusScoreSaved : l10n.bonusPuzzleCompleted;

        _showBonusCompletionAnimation = true;
      });

      unawaited(_refreshLeaderboardSafely(generation: generation));

      unawaited(_refreshProfileSafely(generation: generation));

      await Future.delayed(_completionDuration);

      if (!_isCurrentGeneration(generation)) return;

      setState(() {
        _showBonusCompletionAnimation = false;
      });
    } catch (error, stackTrace) {
      _debugLog('Bonus sonuç kaydetme hatası: $error');
      _debugLog('$stackTrace');

      if (!_isCurrentGeneration(generation)) return;

      setState(() {
        _isBonusSubmitting = false;
        _bonusFeedbackKind = _PuzzleFeedbackKind.info;
        _bonusSaveFailed = true;
        _bonusFeedback = (l10n) => l10n.bonusResultSaveFailed;
      });
    }
  }

  @override
  void _returnToDailyPuzzle() {
    if (_isBonusSubmitting || _showBonusCompletionAnimation) return;
    _clearWrongMoveHighlight();
    _stopBonusTimer();

    final position = _position;

    _puzzleGeneration++;
    _playingReply = false;
    _isBonusLoading = false;
    _controller?.dispose();

    _controller = position == null ? null : ChessboardController(game: _buildGame(position));

    setState(() {
      _isBonusMode = false;
      _bonusFeedbackKind = _PuzzleFeedbackKind.info;
      _bonusFeedback = (l10n) => l10n.bonusScreenExited;
    });

    if (_isAuthenticated) {
      _loadBonusStatus();
    }
  }
}
