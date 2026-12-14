class RushMoveRequest {
  final String operationId;
  final int puzzleId;
  final int version;
  final String move;

  const RushMoveRequest({
    required this.operationId,
    required this.puzzleId,
    required this.version,
    required this.move,
  });

  Map<String, dynamic> toJson() => {
    'operationId': operationId,
    'puzzleId': puzzleId,
    'version': version,
    'move': move,
  };
}