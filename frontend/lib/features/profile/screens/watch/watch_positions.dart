part of '../profile_watch_page.dart';

mixin _WatchPositions on _ProfileWatchBase {
  // ---------------------------------------------------------
  // PREPARE CHESS POSITIONS AND SAN MOVES
  // ---------------------------------------------------------

  @override
  ({List<Position> positions, List<String> sanMoves}) _buildPositions(
    String fen,
    List<String> moves,
  ) {
    if (fen.trim().isEmpty) {
      throw const FormatException('Puzzle FEN is empty.');
    }

    if (moves.isEmpty) {
      throw const FormatException('Puzzle move sequence is empty.');
    }

    Position position;

    try {
      position = Chess.fromSetup(Setup.parseFen(fen.trim()));
    } catch (_) {
      throw const FormatException('Invalid puzzle FEN.');
    }

    final positions = <Position>[position];

    final sanMoves = <String>[];

    for (var i = 0; i < moves.length; i++) {
      final uci = moves[i].trim();

      try {
        final move = NormalMove.fromUci(uci);

        if (!position.isLegal(move)) {
          throw FormatException('Illegal puzzle move: $uci');
        }

        final (nextPosition, san) = position.makeSan(move);

        sanMoves.add(san);

        position = nextPosition;

        positions.add(position);
      } catch (_) {
        throw FormatException('Invalid puzzle move at index $i: $uci');
      }
    }

    return (
      positions: List<Position>.unmodifiable(positions),
      sanMoves: List<String>.unmodifiable(sanMoves),
    );
  }
}
