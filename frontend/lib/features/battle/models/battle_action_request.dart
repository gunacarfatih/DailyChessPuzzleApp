import 'battle_enums.dart';

class BattleActionRequest {
  const BattleActionRequest({
    required this.operationId,
    required this.version,
    required this.puzzleId,
    required this.puzzlePosition,
    required this.currentMoveIndex,
    required this.action,
    this.move,
  });

  final String operationId;
  final int version;
  final int puzzleId;
  final int puzzlePosition;
  final int currentMoveIndex;
  final BattleActionType action;
  final String? move;

  Map<String, dynamic> toJson() => {
    'operationId': operationId,
    'version': version,
    'puzzleId': puzzleId,
    'puzzlePosition': puzzlePosition,
    'currentMoveIndex': currentMoveIndex,
    'action': action.wireValue,
    'move': move,
  };

  factory BattleActionRequest.fromJson(Map<String, dynamic> json) {
    return BattleActionRequest(
      operationId: json['operationId'] as String,
      version: json['version'] as int,
      puzzleId: json['puzzleId'] as int,
      puzzlePosition: json['puzzlePosition'] as int,
      currentMoveIndex: json['currentMoveIndex'] as int,
      action: BattleActionType.fromJson(json['action']),
      move: json['move'] as String?,
    );
  }
}
