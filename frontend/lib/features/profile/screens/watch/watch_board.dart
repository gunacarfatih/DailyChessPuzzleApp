part of '../profile_watch_page.dart';

mixin _WatchBoard on _ProfileWatchBase {
  // ---------------------------------------------------------
  // CHESSBOARD
  // ---------------------------------------------------------

  GameData _buildGameData(int index) {
    final position = _positions[index];

    return GameData(
      fen: position.fen,
      lastMove: index == 0 ? null : NormalMove.fromUci(_moves[index - 1]),
      playerSide: PlayerSide.none,
      sideToMove: position.turn,
      validMoves: makeLegalMoves(position),
      kingSquareInCheck: position.isCheck
          ? position.board.kingOf(position.turn)
          : null,
    );
  }

  @override
  void _syncBoard({bool animate = false}) {
    if (_positions.isEmpty) return;

    final gameData = _buildGameData(_index);

    final controller = _board;

    if (controller == null) {
      _board = ChessboardController(game: gameData);

      return;
    }

    controller.updatePosition(gameData, animate: animate, resetPremove: true);
  }

  void _flipBoard() {
    if (!_canNavigate) return;

    setState(() {
      _orientation = _orientation == Side.white ? Side.black : Side.white;
    });
  }
}
