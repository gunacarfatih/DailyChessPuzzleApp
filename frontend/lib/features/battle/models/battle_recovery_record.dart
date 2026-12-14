import 'battle_action_request.dart';

class BattleRecoveryRecord {
  const BattleRecoveryRecord({required this.matchId, this.pendingAction});

  final String matchId;
  final BattleActionRequest? pendingAction;

  bool get hasPendingAction => pendingAction != null;

  Map<String, dynamic> toJson() => {
    'matchId': matchId,
    'pendingAction': pendingAction?.toJson(),
  };

  factory BattleRecoveryRecord.fromJson(Map<String, dynamic> json) {
    final matchId = json['matchId'] as String;

    if (matchId.trim().isEmpty) {
      throw const FormatException('Invalid Battle recovery match ID');
    }

    final rawAction = json['pendingAction'];

    return BattleRecoveryRecord(
      matchId: matchId,
      pendingAction: rawAction == null
          ? null
          : BattleActionRequest.fromJson(
              Map<String, dynamic>.from(rawAction as Map),
            ),
    );
  }
}
