import 'package:uuid/uuid.dart';

import '../models/battle.dart';

class BattleActionFactory {
  BattleActionFactory({String Function()? operationIdFactory})
    : _operationIdFactory = operationIdFactory ?? (() => const Uuid().v4());

  final String Function() _operationIdFactory;

  BattleActionRequest move(BattleSession session, String uci) {
    final normalized = uci.trim().toLowerCase();

    if (!RegExp(r'^[a-h][1-8][a-h][1-8][qrbn]?$').hasMatch(normalized)) {
      throw ArgumentError.value(uci, 'uci', 'Invalid UCI move');
    }

    return _create(session, BattleActionType.move, move: normalized);
  }

  BattleActionRequest skip(BattleSession session) =>
      _create(session, BattleActionType.skip);

  BattleActionRequest forfeit(BattleSession session) =>
      _create(session, BattleActionType.forfeit);

  BattleActionRequest _create(
    BattleSession session,
    BattleActionType action, {
    String? move,
  }) {
    if (!session.isActive ||
        !session.player.isConnected ||
        session.player.isForfeited) {
      throw StateError('BATTLE_INVALID_PLAYER_STATE');
    }

    final puzzle = session.puzzle;

    if (action != BattleActionType.forfeit &&
        (puzzle == null || !session.canPlay)) {
      throw StateError('BATTLE_PUZZLE_UNAVAILABLE');
    }

    return BattleActionRequest(
      operationId: _operationIdFactory(),
      version: session.player.actionVersion,
      puzzleId: puzzle?.puzzleId ?? 0,
      puzzlePosition: puzzle?.position ?? session.player.puzzlePosition,
      currentMoveIndex: puzzle?.currentMoveIndex ?? 0,
      action: action,
      move: move,
    );
  }
}
