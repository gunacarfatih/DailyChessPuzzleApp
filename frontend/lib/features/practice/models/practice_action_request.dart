import 'practice_enums.dart';

class PracticeActionRequest {
  const PracticeActionRequest({
    required this.operationId,
    required this.version,
    required this.puzzleId,
    required this.action,
    this.move,
  });

  final String operationId;
  final int version;
  final int puzzleId;
  final PracticeActionType action;
  final String? move;

  Map<String, dynamic> toJson() => {
        'operationId': operationId,
        'version': version,
        'puzzleId': puzzleId,
        'action': action.wireValue,
        'move': move,
      };

  factory PracticeActionRequest.fromJson(
    Map<String, dynamic> json,
  ) {
    return PracticeActionRequest(
      operationId: json['operationId'] as String,
      version: json['version'] as int,
      puzzleId: json['puzzleId'] as int,
      action: PracticeActionType.fromJson(json['action']),
      move: json['move'] as String?,
    );
  }
}