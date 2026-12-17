import 'dart:async';
import 'dart:math';

import 'package:chessground/chessground.dart';
import 'package:dartchess/dartchess.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

class GamePuzzleBoard extends StatefulWidget {
  const GamePuzzleBoard({
    super.key,
    required this.fen,
    required this.playedMoves,
    required this.enabled,
    required this.onMove,
    this.hintMove,
    this.enhancedFeedback = false,
    this.puzzleIdentity,
    this.moveCorrect,
    this.puzzleSolved = false,
    this.keepSolved = false,
    this.feedbackVersion,
    this.correctLabel,
    this.wrongLabel,
  });

  final String? hintMove;
  final bool enhancedFeedback;
  final String? puzzleIdentity;
  final bool? moveCorrect;
  final bool puzzleSolved;
  final bool keepSolved;
  final int? feedbackVersion;
  final String? correctLabel;
  final String? wrongLabel;
  final String fen;
  final List<String> playedMoves;
  final bool enabled;
  final Future<bool> Function(String move) onMove;

  @override
  State<GamePuzzleBoard> createState() => _GamePuzzleBoardState();
}

class _GamePuzzleBoardState extends State<GamePuzzleBoard> {
  ChessboardController? _controller;
  Position? _position;
  Side _playerSide = Side.white;
  Move? _lastMove;
  bool _submitting = false;
  bool _invalidPosition = false;
  Timer? _feedbackTimer;
  bool? _moveFeedback;

  void _updateFeedback() {
    _feedbackTimer?.cancel();
    _moveFeedback = widget.puzzleSolved
        ? true
        : widget.moveCorrect == false
        ? false
        : null;
    if (_moveFeedback == null || (widget.keepSolved && widget.puzzleSolved)) {
      return;
    }
    _feedbackTimer = Timer(const Duration(milliseconds: 350), () {
      if (mounted) setState(() => _moveFeedback = null);
    });
  }

  @override
  void initState() {
    super.initState();
    if (widget.keepSolved && widget.puzzleSolved) _updateFeedback();
    _syncPosition();
  }

  @override
  void didUpdateWidget(covariant GamePuzzleBoard oldWidget) {
    super.didUpdateWidget(oldWidget);

    // Battle feedback belongs to the submitted board, not the next puzzle.
    final controlled = widget.puzzleIdentity != null;
    if (controlled && _submitting) return;
    if (controlled && widget.puzzleIdentity != oldWidget.puzzleIdentity) {
      _feedbackTimer?.cancel();
      _moveFeedback = null;
      _syncPosition();
      return;
    }

    if (!controlled &&
        (widget.feedbackVersion != oldWidget.feedbackVersion ||
            widget.puzzleSolved != oldWidget.puzzleSolved ||
            widget.moveCorrect != oldWidget.moveCorrect)) {
      _updateFeedback();
    }

    if (widget.enhancedFeedback && _submitting) {
      return;
    }

    final positionChanged =
        oldWidget.fen != widget.fen ||
        !listEquals(oldWidget.playedMoves, widget.playedMoves);

    if (positionChanged) {
      _syncPosition();
    } else if (oldWidget.enabled != widget.enabled) {
      _syncInteraction();
    }
  }

  void _syncPosition() {
    try {
      Position position = Chess.fromSetup(Setup.parseFen(widget.fen));

      Side playerSide = position.turn;
      Move? lastMove;

      for (var i = 0; i < widget.playedMoves.length; i++) {
        final move = NormalMove.fromUci(widget.playedMoves[i]);

        if (!position.isLegal(move)) {
          throw const FormatException('Invalid puzzle move history.');
        }

        position = position.play(move);
        lastMove = move;

        if (i == 0) {
          playerSide = position.turn;
        }
      }

      _position = position;
      _playerSide = playerSide;
      _lastMove = lastMove;
      _invalidPosition = false;

      final game = _buildGame();

      if (_controller == null) {
        _controller = ChessboardController(game: game);
      } else {
        _controller!.updatePosition(game, resetPremove: true);
      }
    } catch (_) {
      _invalidPosition = true;
      _position = null;
    }
  }

  // W16_D8_1_5_INTERACTION
  void _syncInteraction() {
    if (_invalidPosition || _position == null || _controller == null) {
      return;
    }

    _controller!.updatePosition(_buildGame(), resetPremove: true);
  }

  GameData _buildGame() {
    final position = _position!;
    final enabled =
        widget.enabled && !_submitting && position.turn == _playerSide;

    return GameData(
      fen: position.fen,
      lastMove: _lastMove,
      playerSide: !enabled
          ? PlayerSide.none
          : _playerSide == Side.white
          ? PlayerSide.white
          : PlayerSide.black,
      sideToMove: position.turn,
      validMoves: enabled ? makeLegalMoves(position) : const {},
      kingSquareInCheck: position.isCheck
          ? position.board.kingOf(position.turn)
          : null,
    );
  }

  Future<void> _onMove(Move move, {bool? viaDragAndDrop}) async {
    final position = _position;

    if (!widget.enabled ||
        _submitting ||
        position == null ||
        position.turn != _playerSide ||
        !position.isLegal(move)) {
      return;
    }

    final submittedVersion = widget.feedbackVersion;
    final submittedIdentity = widget.puzzleIdentity;
    var showWrong = false;
    final submittedFen = widget.fen;
    final submittedHistoryLength = widget.playedMoves.length;
    final arrival = widget.enhancedFeedback
        ? Future<void>.delayed(const Duration(milliseconds: 120))
        : Future<void>.value();

    setState(() {
      _submitting = true;
      _feedbackTimer?.cancel();
      _moveFeedback = null;
    });

    try {
      final optimisticPosition = position.play(move);

      _controller?.updatePosition(
        GameData(
          fen: optimisticPosition.fen,
          lastMove: widget.enhancedFeedback ? move : null,
          playerSide: PlayerSide.none,
          sideToMove: optimisticPosition.turn,
          validMoves: const {},
        ),
        resetPremove: true,
      );

      final accepted = await widget.onMove(move.uci);
      await arrival;

      if (!mounted) return;

      if (widget.enhancedFeedback) {
        await WidgetsBinding.instance.endOfFrame;

        if (!mounted) return;

        final responseReceived = widget.feedbackVersion != submittedVersion;

        if (submittedIdentity != null && accepted && responseReceived) {
          if (widget.puzzleSolved && widget.moveCorrect == true) {
            setState(() => _moveFeedback = true);
            await Future<void>.delayed(const Duration(milliseconds: 350));
            if (!mounted) return;
          } else if (widget.moveCorrect == false &&
              widget.puzzleIdentity == submittedIdentity) {
            showWrong = true;
          }
        }

        final hasOpponentReply =
            responseReceived &&
            widget.moveCorrect == true &&
            widget.puzzleIdentity == submittedIdentity &&
            widget.fen == submittedFen &&
            widget.playedMoves.length >= submittedHistoryLength + 2;

        if (hasOpponentReply) {
          await Future<void>.delayed(const Duration(milliseconds: 230));

          if (!mounted) return;
        }
      }
    } finally {
      if (mounted) {
        setState(() {
          _submitting = false;
          _syncPosition();
          if (submittedIdentity != null) {
            _feedbackTimer?.cancel();
            _moveFeedback = null;
            if (showWrong && widget.puzzleIdentity == submittedIdentity) {
              _updateFeedback();
            }
          }
        });
      }
    }
  }

  String? _visibleHint() {
    final hint = widget.hintMove;
    final position = _position;

    if (hint == null ||
        position == null ||
        _submitting ||
        !widget.enabled ||
        position.turn != _playerSide ||
        !RegExp(r'^[a-h][1-8][a-h][1-8][qrbn]?$').hasMatch(hint)) {
      return null;
    }

    try {
      final move = NormalMove.fromUci(hint);
      return position.isLegal(move) ? hint : null;
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_invalidPosition || _controller == null) {
      return const Center(child: Icon(Icons.error_outline, size: 40));
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final size = min(constraints.maxWidth, constraints.maxHeight);

        if (!size.isFinite || size <= 0) {
          return const SizedBox.shrink();
        }

        final hint = _visibleHint();

        return Center(
          child: SizedBox.square(
            dimension: size,
            child: Stack(
              fit: StackFit.expand,
              children: [
                AbsorbPointer(
                  absorbing: !widget.enabled || _submitting,
                  child: RepaintBoundary(
                    child: Chessboard(
                      controller: _controller!,
                      size: size,
                      orientation: _playerSide,
                      settings: const ChessboardSettings(
                        animationDuration: Duration(milliseconds: 120),
                      ),
                      onMove: _onMove,
                    ),
                  ),
                ),
                if (_moveFeedback != null)
                  IgnorePointer(
                    child: Center(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: _moveFeedback!
                              ? const Color(0xE626713B)
                              : const Color(0xE6B71C1C),
                        ),
                        child: Padding(
                          padding: EdgeInsets.all(size * .03),
                          child: Icon(
                            _moveFeedback! ? Icons.check : Icons.close,
                            color: Colors.white,
                            size: size * .16,
                            semanticLabel: _moveFeedback!
                                ? widget.correctLabel
                                : widget.wrongLabel,
                          ),
                        ),
                      ),
                    ),
                  ),
                if (hint != null)
                  IgnorePointer(
                    child: CustomPaint(
                      painter: _PuzzleHintPainter(
                        move: hint,
                        orientation: _playerSide,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  void dispose() {
    _feedbackTimer?.cancel();
    _controller?.dispose();
    super.dispose();
  }
}

class _PuzzleHintPainter extends CustomPainter {
  const _PuzzleHintPainter({required this.move, required this.orientation});

  final String move;
  final Side orientation;

  Offset _squareCenter(String square, Size size) {
    final file = square.codeUnitAt(0) - 97;
    final rank = int.parse(square[1]) - 1;

    final column = orientation == Side.white ? file : 7 - file;

    final row = orientation == Side.white ? 7 - rank : rank;

    return Offset(
      (column + 0.5) * size.width / 8,
      (row + 0.5) * size.height / 8,
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    final from = _squareCenter(move.substring(0, 2), size);

    final to = _squareCenter(move.substring(2, 4), size);

    final delta = to - from;
    final distance = delta.distance;

    if (distance <= 0) return;

    final cell = min(size.width, size.height) / 8;
    final direction = delta / distance;

    final perpendicular = Offset(-direction.dy, direction.dx);

    final tip = to - direction * (cell * 0.08);
    final base = tip - direction * (cell * 0.35);

    final paint = Paint()
      ..color = const Color(0xCC16A34A)
      ..strokeWidth = cell * 0.17
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    canvas.drawLine(from, base, paint);

    final arrowHead = Path()
      ..moveTo(tip.dx, tip.dy)
      ..lineTo(
        base.dx + perpendicular.dx * cell * 0.23,
        base.dy + perpendicular.dy * cell * 0.23,
      )
      ..lineTo(
        base.dx - perpendicular.dx * cell * 0.23,
        base.dy - perpendicular.dy * cell * 0.23,
      )
      ..close();

    paint.style = PaintingStyle.fill;

    canvas.drawPath(arrowHead, paint);
  }

  @override
  bool shouldRepaint(covariant _PuzzleHintPainter oldDelegate) {
    return oldDelegate.move != move || oldDelegate.orientation != orientation;
  }
}
