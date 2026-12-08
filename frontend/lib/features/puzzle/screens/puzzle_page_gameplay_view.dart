part of 'puzzle_page.dart';

mixin _PuzzleGameplayView on _PuzzlePageBase {
  Widget _buildBody() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator(color: _primary));
    }

    if (_errorMessage != null) {
      return _buildErrorState();
    }

    if (_isBonusMode) {
      if (_isBonusSubmitting || _showBonusCompletionAnimation) {
        return _buildBonusPuzzleBody();
      }

      if (_isBonusCompleted || _isBonusExpired) {
        return _buildBonusResultBody();
      }

      return _buildBonusPuzzleBody();
    }

    if (_puzzle == null) {
      return Center(child: Text(AppLocalizations.of(context).puzzleNotFound));
    }

    if (_isScoreDepleted) {
      return _buildResultBody();
    }

    if (!_hasStarted && (_position == null || _controller == null)) {
      return _buildStartOverlay();
    }

    if (_position == null || _controller == null) {
      return Center(
        child: Text(AppLocalizations.of(context).puzzleBoardFailed),
      );
    }

    if (_isSolved) {
      return _buildResultBody();
    }

    return _buildPuzzleBody();
  }

  // ------------------------------------------------------------
  // GÜNLÜK BULMACA ARAYÜZÜ
  // ------------------------------------------------------------

  Widget _buildCompletionOverlay({
    required double boardSize,
    required bool visible,
    required String title,
  }) {
    return IgnorePointer(
      child: AnimatedOpacity(
        opacity: visible ? 1 : 0,
        duration: const Duration(milliseconds: 300),
        child: AnimatedScale(
          scale: visible ? 1 : 0.8,
          duration: const Duration(milliseconds: 400),
          curve: Curves.easeOutBack,
          child: Container(
            width: boardSize,
            height: boardSize,
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.5),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(
                  Icons.check_circle_rounded,
                  color: Color(0xFF69E09B),
                  size: 76,
                ),
                const SizedBox(height: 16),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 23,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  AppLocalizations.of(context).greatMove,
                  style: TextStyle(color: Colors.green.shade200, fontSize: 16),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPuzzleBody() => _buildActivePuzzle(bonus: false);

  Widget _buildBonusPuzzleBody() {
    if (!_isBonusStarted && _bonusPosition == null && _controller == null) {
      return _buildBonusStartOverlay();
    }
    if (_bonusPosition == null || _controller == null) {
      return Center(
        child: _isBonusLoading
            ? const CircularProgressIndicator(color: _primary)
            : Text(AppLocalizations.of(context).bonusLoadFailed),
      );
    }
    return _buildActivePuzzle(bonus: true);
  }

  Widget _buildActivePuzzle({required bool bonus}) {
    final l10n = AppLocalizations.of(context);
    final started = bonus ? _isBonusStarted : _hasStarted;
    final side = bonus ? _bonusPlayerSide : _playerSide;
    final busy = bonus
        ? _isBonusLoading ||
              _isBonusSubmitting ||
              _isBonusCompleted ||
              _isBonusExpired ||
              _showBonusCompletionAnimation
        : _isSubmitting;
    final panel = _buildGameplayPanel(bonus: bonus);
    final board = LayoutBuilder(
      builder: (context, constraints) {
        final size = min(constraints.maxWidth, constraints.maxHeight);
        if (size <= 0) return const SizedBox.shrink();
        return Center(
          child: SizedBox.square(
            dimension: size,
            child: Stack(
              alignment: Alignment.center,
              children: [
                AbsorbPointer(
                  absorbing: busy,
                  child: Listener(
                    behavior: HitTestBehavior.translucent,

                    child: Chessboard(
                      key: ValueKey(
                        bonus
                            ? 'bonus-puzzle-$_isBonusStarted'
                            : 'daily-puzzle-$_hasStarted',
                      ),
                      controller: _controller!,
                      size: size,
                      orientation: side,
                      settings: _playingReply
                          ? const ChessboardSettings()
                          : const ChessboardSettings(
                              animationDuration: _playerMoveDuration,
                            ),
                      onMove: _onMove,
                    ),
                  ),
                ),
                _buildHintHighlight(
                  size,
                  side,
                  bonus ? _bonusHintSquare : _hintSquare,
                  bonus ? _bonusHintToSquare : _hintToSquare,
                ),
                _buildWrongMoveHighlight(size, side),
                _buildCompletionOverlay(
                  boardSize: size,
                  visible: bonus
                      ? _showBonusCompletionAnimation
                      : _showCompletionAnimation,
                  title: bonus
                      ? l10n.bonusPuzzleCompleted
                      : l10n.puzzleCompleted,
                ),
              ],
            ),
          ),
        );
      },
    );
    return Stack(
      children: [
        Positioned.fill(
          child: IgnorePointer(
            ignoring: !started,
            child: ImageFiltered(
              enabled: !started,
              imageFilter: ImageFilter.blur(sigmaX: 7, sigmaY: 7),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 6, 12, 8),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    if (constraints.maxWidth > constraints.maxHeight * 1.35) {
                      return Row(
                        children: [
                          Expanded(child: board),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Center(
                              child: SingleChildScrollView(
                                child: SizedBox(
                                  width: constraints.maxWidth / 2 - 5,
                                  child: panel,
                                ),
                              ),
                            ),
                          ),
                        ],
                      );
                    }
                    if (MediaQuery.textScalerOf(context).scale(13) >= 19.5 ||
                        constraints.maxHeight < 420) {
                      return SingleChildScrollView(
                        child: Column(
                          children: [
                            if (!bonus) _buildPuzzleInfo(),
                            const SizedBox(height: 6),
                            SizedBox(
                              width: constraints.maxWidth,
                              height: constraints.maxWidth,
                              child: board,
                            ),
                            const SizedBox(height: 6),
                            panel,
                          ],
                        ),
                      );
                    }

                    return Column(
                      children: [
                        if (!bonus) _buildPuzzleInfo(),
                        const SizedBox(height: 6),
                        Expanded(child: board),
                        const SizedBox(height: 6),
                        panel,
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
        ),
        if (!started)
          Positioned.fill(
            child: bonus ? _buildBonusStartOverlay() : _buildStartOverlay(),
          ),
      ],
    );
  }

  Widget _buildGameplayPanel({required bool bonus}) {
    final l10n = AppLocalizations.of(context);
    final hint = bonus ? _bonusHintSquare : _hintSquare;
    final feedbackKind = bonus ? _bonusFeedbackKind : _feedbackKind;
    final feedback = bonus ? _bonusFeedback : _feedback;
    final feedbackText = feedback(l10n);
    final hintUsed = bonus
        ? _bonusHintUsed && !_serverCanUseBonusHint
        : _usedHint && !_serverCanUseHint;
    final wrongVisible = _wrongMoveMessageVisible;
    final duplicateStatus =
        feedbackText == l10n.yourTurnFindMove ||
        feedbackText == l10n.correctMoveYourTurn ||
        feedbackText == l10n.waitForOpponent ||
        feedbackText == l10n.checkingMove;
    final message = wrongVisible
        ? (Localizations.localeOf(context).languageCode == 'tr'
              ? l10n.wrongMove.replaceAll('i', 'İ').toUpperCase()
              : l10n.wrongMove.toUpperCase())
        : hint != null
        ? l10n.hintUsed
        : feedbackKind == _PuzzleFeedbackKind.wrong || duplicateStatus
        ? ''
        : feedbackText;
    final messageColor = wrongVisible
        ? const Color(0xFFFF5252)
        : hint != null
        ? const Color(0xFFFFD369)
        : Colors.white70;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _buildTurnStatus(bonus: bonus),
        const SizedBox(height: 6),
        Row(
          children: [
            Expanded(
              child: _clockWidget(
                () => _buildMiniStatistic(
                  icon: Icons.timer_outlined,
                  label: bonus ? l10n.remainingTime : l10n.time,
                  value: _formatTime(
                    bonus ? _bonusRemainingSeconds : _elapsedSeconds,
                  ),
                  color: bonus && _bonusRemainingSeconds <= 10
                      ? const Color(0xFFE69A91)
                      : _primary,
                ),
              ),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: _buildMiniStatistic(
                icon: Icons.close_rounded,
                label: l10n.wrongMove,
                value: '${bonus ? _bonusWrongMoves : _wrongMoves}',
                color: const Color(0xFFE69A91),
              ),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 64),
                child: ElevatedButton(
                  onPressed: bonus
                      ? (_canUseBonusHint ? _useBonusHint : null)
                      : (_canUseHint ? _useHint : null),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _secondary,
                    foregroundColor: _background,
                    disabledBackgroundColor: hintUsed
                        ? const Color(0xFF443B24)
                        : null,
                    disabledForegroundColor: hintUsed
                        ? const Color(0xFFFFD369)
                        : null,
                    side: hintUsed ? const BorderSide(color: _secondary) : null,
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.lightbulb_outline, size: 21),
                      Text(
                        hintUsed ? l10n.hintUsed : l10n.getHint,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: hintUsed
                              ? FontWeight.bold
                              : FontWeight.normal,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        ConstrainedBox(
          constraints: BoxConstraints(
            minHeight: MediaQuery.textScalerOf(context).scale(42),
          ),
          child: Semantics(
            liveRegion: true,
            child: Center(
              child: Text(
                message,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: wrongVisible
                      ? 20
                      : hint != null
                      ? 15
                      : 12,
                  fontWeight: wrongVisible || hint != null
                      ? FontWeight.bold
                      : FontWeight.normal,
                  color: messageColor,
                ),
              ),
            ),
          ),
        ),
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 26),
          child: Center(
            child: Text(
              l10n.maximumScoreTip,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 11, color: _secondary),
            ),
          ),
        ),
      ],
    );
  }
}
