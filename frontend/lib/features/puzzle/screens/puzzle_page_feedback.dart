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
  Widget _buildHintHighlight(
    double boardSize,
    Side orientation,
    String? hint,
    String? target,
  ) {
    final validSquare = RegExp(r'^[a-h][1-8]$');

    if (hint == null ||
        target == null ||
        !validSquare.hasMatch(hint.toLowerCase()) ||
        !validSquare.hasMatch(target.toLowerCase()) ||
        hint.toLowerCase() == target.toLowerCase()) {
      return const SizedBox.shrink();
    }

    return Positioned.fill(
      child: IgnorePointer(
        child: CustomPaint(
          key: const ValueKey('puzzle-hint-arrow'),
          painter: _PuzzleHintArrowPainter(
            from: hint.toLowerCase(),
            to: target.toLowerCase(),
            orientation: orientation,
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
      status = bonus ? l10n.bonusPuzzleCompleted : l10n.puzzleCompleted;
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
        constraints: const BoxConstraints(minHeight: 64),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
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
                color: side == Side.white ? Colors.white : Colors.black87,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.white24),
              ),
              child: Text(
                '♞',
                style: TextStyle(
                  fontSize: 30,
                  color: side == Side.white ? Colors.black87 : Colors.white,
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
                    side == Side.white ? l10n.playingWhite : l10n.playingBlack,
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
                    style: TextStyle(fontSize: 12, color: _primary),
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
  Widget _clockWidget(Widget Function() build) =>
      ListenableBuilder(listenable: _clockTick, builder: (_, _) => build());
}

class _PuzzleHintArrowPainter extends CustomPainter {
  const _PuzzleHintArrowPainter({
    required this.from,
    required this.to,
    required this.orientation,
  });

  final String from;
  final String to;
  final Side orientation;

  Offset _squareCenter(String square, double cell) {
    final file = square.codeUnitAt(0) - 97;
    final rank = int.parse(square[1]) - 1;
    final white = orientation == Side.white;

    return Offset(
      ((white ? file : 7 - file) + 0.5) * cell,
      ((white ? 7 - rank : rank) + 0.5) * cell,
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    final cell = size.shortestSide / 8;
    final start = _squareCenter(from, cell);
    final end = _squareCenter(to, cell);

    final delta = end - start;
    final distance = delta.distance;

    if (distance == 0) return;

    final direction = delta / distance;
    final perpendicular = Offset(-direction.dy, direction.dx);

    final tail = start + direction * (cell * 0.12);
    final tip = end;
    final headBase = tip - direction * (cell * 0.34);
    final headWidth = cell * 0.23;
    final shaftWidth = cell * 0.095;

    final arrow = Path()
      ..moveTo(
        (tail + perpendicular * shaftWidth).dx,
        (tail + perpendicular * shaftWidth).dy,
      )
      ..lineTo(
        (headBase + perpendicular * shaftWidth).dx,
        (headBase + perpendicular * shaftWidth).dy,
      )
      ..lineTo(
        (headBase + perpendicular * headWidth).dx,
        (headBase + perpendicular * headWidth).dy,
      )
      ..lineTo(tip.dx, tip.dy)
      ..lineTo(
        (headBase - perpendicular * headWidth).dx,
        (headBase - perpendicular * headWidth).dy,
      )
      ..lineTo(
        (headBase - perpendicular * shaftWidth).dx,
        (headBase - perpendicular * shaftWidth).dy,
      )
      ..lineTo(
        (tail - perpendicular * shaftWidth).dx,
        (tail - perpendicular * shaftWidth).dy,
      )
      ..close();

    final paint = Paint()
      ..color = const Color(0xFFFFD600).withValues(alpha: 0.85)
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;

    canvas.drawPath(arrow, paint);
  }

  @override
  bool shouldRepaint(covariant _PuzzleHintArrowPainter oldDelegate) =>
      from != oldDelegate.from ||
      to != oldDelegate.to ||
      orientation != oldDelegate.orientation;
}
