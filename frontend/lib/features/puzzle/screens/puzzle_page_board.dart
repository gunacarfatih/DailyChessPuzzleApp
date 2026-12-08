part of 'puzzle_page.dart';

mixin _PuzzleBoard on _PuzzlePageBase {
  @override
  GameData _buildGame(Position position) {
    return GameData(
      fen: position.fen,
      lastMove: _lastMove,
      playerSide: _playerSide == Side.white
          ? PlayerSide.white
          : PlayerSide.black,
      sideToMove: position.turn,
      validMoves: makeLegalMoves(position),
      kingSquareInCheck: position.isCheck
          ? position.board.kingOf(position.turn)
          : null,
    );
  }

  // Only the controller displays this speculative FEN. Session positions and
  // move indices advance exclusively from the server's playedMoves.
  @override
  Future<void> _previewMove(Position position, Move move) {
    if (move case NormalMove(:final from, promotion: final role?)) {
      // Chessground translates matching piece roles between two FENs.
      _stagePromotion(position, from, Piece(color: position.turn, role: role));
    }
    _displayPreview(position.play(move));
    return Future<void>.delayed(_playerMoveDuration);
  }

  void _displayPreview(Position position, {bool animate = true}) {
    _controller!.updatePosition(
      GameData(
        fen: position.fen,
        playerSide: PlayerSide.none,
        sideToMove: position.turn,
        validMoves: const {},
      ),
      animate: animate,
      resetPremove: true,
    );
  }

  void _stagePromotion(Position position, Square square, Piece piece) {
    final board = position.board.setPieceAt(square, piece);
    _displayPreview(position.copyWith(board: board), animate: false);
  }

  @override
  Future<void> _returnWrongMove(
    Position position,
    Move move,
    Future<void> arrival,
    int generation,
  ) async {
    await arrival;
    if (!_isCurrentGeneration(generation)) return;
    final normal = move as NormalMove;
    // Castling can be encoded as a king move to its own rook's square.
    final target = position.board.roleAt(normal.from) == Role.king
        ? position.play(move).board.kingOf(position.turn)!
        : normal.to;
    _showWrongMoveHighlight(target);
    await Future<void>.delayed(_wrongMoveDuration);
    if (!_isCurrentGeneration(generation)) return;
    setState(() => _wrongMoveTarget = null);
    if (normal.promotion != null) {
      _stagePromotion(
        position.play(move),
        normal.to,
        position.board.pieceAt(normal.from)!,
      );
    }
    final game = _isBonusMode
        ? _buildBonusGame(position)
        : _buildGame(position);
    _controller!.updatePosition(game, resetPremove: true);
    await Future<void>.delayed(_playerMoveDuration);
  }

  @override
  GameData _buildBonusGame(Position position) {
    return GameData(
      fen: position.fen,
      lastMove: _bonusLastMove,
      playerSide: _bonusPlayerSide == Side.white
          ? PlayerSide.white
          : PlayerSide.black,
      sideToMove: position.turn,
      validMoves: makeLegalMoves(position),
      kingSquareInCheck: position.isCheck
          ? position.board.kingOf(position.turn)
          : null,
    );
  }
}
