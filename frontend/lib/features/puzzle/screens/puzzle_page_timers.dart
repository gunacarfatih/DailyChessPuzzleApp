part of 'puzzle_page.dart';

mixin _PuzzleTimers on _PuzzlePageBase {
  @override
  void _startTimer() {
    _timer?.cancel();

    final generation = _puzzleGeneration;

    if (!_isCurrentGeneration(generation)) return;

    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!_isCurrentGeneration(generation) || _isSolved || !_hasStarted) {
        return;
      }

      _elapsedSeconds =
          (_dailyElapsedAtSync + _dailyElapsedClock.elapsed.inSeconds)
              .clamp(0, 86400)
              .toInt();
      _clockTick.value++;
    });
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

    _bonusTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!_isCurrentGeneration(generation) ||
          !_isBonusStarted ||
          _isBonusCompleted ||
          _isBonusExpired) {
        return;
      }

      if (_bonusRemainingSeconds <= 1) {
        // Let the in-flight response settle before reconciling expiry.
        if (_isBonusLoading) {
          _bonusRemainingSeconds = 0;
          _clockTick.value++;
          return;
        }
        _bonusTimer?.cancel();

        setState(() {
          _bonusRemainingSeconds = 0;
          _bonusFeedbackKind = _PuzzleFeedbackKind.info;
          _bonusFeedback = (l10n) => l10n.bonusExpirationChecking;
        });

        _checkBonusExpiration();
        return;
      }

      _bonusRemainingSeconds--;
      _clockTick.value++;
    });
  }

  @override
  void _stopBonusTimer() {
    _bonusTimer?.cancel();
    _bonusTimer = null;
  }

  Future<void> _checkBonusExpiration() async {
    if (!mounted || !_isAuthenticated || !_isBonusMode) {
      return;
    }

    final generation = _puzzleGeneration;

    if (!_isCurrentGeneration(generation)) return;

    try {
      final response = await _puzzleApiService.getBonusPuzzle();

      if (!_isCurrentGeneration(generation)) return;

      if (!response.success || response.data == null) {
        setState(() {
          _bonusFeedbackKind = _PuzzleFeedbackKind.info;
          _bonusFeedback = (l10n) => l10n.bonusExpirationUnconfirmed;
        });
        return;
      }

      if (_isBonusSubmitting ||
          _showBonusCompletionAnimation ||
          _isBonusCompleted) {
        return;
      }

      final bonus = response.data!;

      setState(() {
        _bonusPuzzle = bonus;
        _bonusHintUsed = bonus.usedHint;
        _isBonusExpired = bonus.isExpired;
        _isBonusCompleted = bonus.isCompleted;
        _bonusRemainingSeconds = bonus.remainingSeconds ?? 0;
        _bonusScore = bonus.score;

        _bonusFeedbackKind = _PuzzleFeedbackKind.info;
        _bonusFeedback = (l10n) => bonus.isExpired
            ? l10n.bonusTimeExpired
            : bonus.isCompleted
            ? l10n.bonusPuzzleCompleted
            : l10n.bonusStatusChecked;
      });

      if (bonus.isExpired || bonus.isCompleted) {
        _stopBonusTimer();
      }
    } catch (error) {
      _debugLog('Bonus süre kontrol hatası: $error');
    }
  }
}
