import '../../friendship/models/social_target_request.dart';
import 'battle_enums.dart';

class BattleInvitationRequest {
  const BattleInvitationRequest({
    required this.target,
    required this.username,
    required this.publicId,
    required this.durationSeconds,
    this.matchType = BattleMatchType.friendly,
    this.conversationId,
    this.rematchOfId,
  });

  final SocialTargetRequest target;
  final String username;
  final String publicId;
  final int durationSeconds;
  final BattleMatchType matchType;
  final String? conversationId;
  final String? rematchOfId;

  Map<String, dynamic> toJson() => {
    'target': target.toJson(),
    'invitation': {
      'username': username,
      'publicId': publicId,
      'durationSeconds': durationSeconds,
      'matchType': matchType.wireValue,
      'conversationId': conversationId,
      'rematchOfId': rematchOfId,
    },
  };
}
