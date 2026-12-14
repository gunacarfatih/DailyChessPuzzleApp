import 'social_enums.dart';

class SocialRelationship {
  const SocialRelationship({
    required this.status,
    required this.canSendFriendRequest,
    required this.canSendMessageRequest,
    required this.canSendBattleInvite,
    this.pendingRequestId,
    this.friendsSinceUtc,
  });

  final SocialRelationshipStatus status;
  final String? pendingRequestId;
  final DateTime? friendsSinceUtc;

  final bool canSendFriendRequest;
  final bool canSendMessageRequest;
  final bool canSendBattleInvite;

  bool get isFriend => status == SocialRelationshipStatus.friends;

  bool get isBlocked => status == SocialRelationshipStatus.blocked;

  bool get hasIncomingRequest =>
      status == SocialRelationshipStatus.incomingRequest;

  bool get hasOutgoingRequest =>
      status == SocialRelationshipStatus.outgoingRequest;

  factory SocialRelationship.fromJson(Map<String, dynamic> json) {
    final since = json['friendsSinceUtc'];

    return SocialRelationship(
      status: SocialRelationshipStatus.fromJson(json['status']),
      pendingRequestId: json['pendingRequestId'] as String?,
      friendsSinceUtc: since == null
          ? null
          : DateTime.parse(since as String).toUtc(),
      canSendFriendRequest: json['canSendFriendRequest'] as bool,
      canSendMessageRequest: json['canSendMessageRequest'] as bool,
      canSendBattleInvite: json['canSendBattleInvite'] as bool,
    );
  }
}
