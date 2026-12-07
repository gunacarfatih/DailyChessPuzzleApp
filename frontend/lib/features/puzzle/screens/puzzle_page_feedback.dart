part of 'puzzle_page.dart';

mixin _PuzzleFeedback on _PuzzlePageBase {
  @override
  void _clearWrongMoveHighlight() {
    _wrongMoveMessageTimer?.cancel();
    _wrongMoveMessageTimer = null;

    _wrongMoveTarget = null;
    _wrongMoveMessageVisible = false;
  }

  @override
  void _showWrongMoveHighlight(Square target) {
    if (!mounted) return;

    _clearWrongMoveHighlight();

    final generation = _puzzleGeneration;

    if (!_isCurrentGeneration(generation)) return;

    setState(() {
      _wrongMoveTarget = target;
      _wrongMoveMessageVisible = true;
    });

    _wrongMoveMessageTimer = Timer(_wrongMoveMessageDuration, () {
      if (!_isCurrentGeneration(generation)) return;

      setState(() {
        _wrongMoveMessageVisible = false;
        _wrongMoveMessageTimer = null;
      });
    });
  }

  @override
  Widget _buildWrongMoveHighlight(double boardSize, Side orientation) {
    final target = _wrongMoveTarget;
    if (target == null) return const SizedBox.shrink();
    final size = boardSize / 8;
    final white = orientation == Side.white;
    return Positioned(
      left: size * (white ? target.file : 7 - target.file),
      top: size * (white ? 7 - target.rank : target.rank),
      width: size,
      height: size,
      child: IgnorePointer(
        child: ColoredBox(color: _wrongMoveColor.withValues(alpha: 0.55)),
      ),
    );
  }

  @override
  Widget _buildHintHighlight(double boardSize, Side orientation, String? hint) {
    if (hint == null || !RegExp(r'^[a-h][1-8]$').hasMatch(hint.toLowerCase())) {
      return const SizedBox.shrink();
    }
    final square = hint.toLowerCase();
    final size = boardSize / 8;
    final file = square.codeUnitAt(0) - 97;
    final rank = int.parse(square[1]);
    return Positioned(
      left: size * (orientation == Side.white ? file : 7 - file),
      top: size * (orientation == Side.white ? 8 - rank : rank - 1),
      width: size,
      height: size,
      child: IgnorePointer(
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: const Color(0xFFFFD600).withValues(alpha: 0.30),
            border: Border.all(
              color: const Color(0xFFFFD600),
              width: 5,
            ),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFFFFD600).withValues(alpha: 0.65),
                blurRadius: 12,
                spreadRadius: 2,
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget _buildTurnStatus({required bool bonus}) {
    final l10n = AppLocalizations.of(context);
    final side = bonus ? _bonusPlayerSide : _playerSide;
    final position = bonus ? _bonusPosition : _position;
    final busy = bonus ? _isBonusLoading : _isSubmitting;
    final started = bonus ? _isBonusStarted : _hasStarted;

    String status;

    if (bonus && _isBonusSubmitting) {
      status = l10n.bonusResultSaving;
    } else if (bonus && _isBonusExpired) {
      status = l10n.bonusTimeExpired;
    } else if (bonus
        ? _isBonusCompleted
        : _showCompletionAnimation || _isSolved) {
      status = bonus
          ? l10n.bonusPuzzleCompleted
          : l10n.puzzleCompleted;
    } else if (!started) {
      status = l10n.startPuzzle;
    } else if (busy && !_playingReply && !_wrongMoveMessageVisible) {
      status = l10n.checkingMove;
    } else if (_playingReply || position?.turn != side) {
      status = l10n.waitForOpponent;
    } else {
      status = l10n.yourTurnFindMove;
    }

    return Semantics(
      liveRegion: true,
      child: Container(
        constraints: const BoxConstraints(
          minHeight: 64,
        ),
        padding: const EdgeInsets.symmetric(
          horizontal: 10,
          vertical: 6,
        ),
        decoration: BoxDecoration(
          color: _surface,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Container(
              width: 44,
              height: 44,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: side == Side.white
                    ? Colors.white
                    : Colors.black87,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: Colors.white24,
                ),
              ),
              child: Text(
                '♞',
                style: TextStyle(
                  fontSize: 30,
                  color: side == Side.white
                      ? Colors.black87
                      : Colors.white,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    side == Side.white
                        ? l10n.playingWhite
                        : l10n.playingBlack,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                  ),
                  Text(
                    status,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      color: _primary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget _clockWidget(Widget Function() build) => ListenableBuilder(
    listenable: _clockTick,
    builder: (_, _) => build(),
  );
}
