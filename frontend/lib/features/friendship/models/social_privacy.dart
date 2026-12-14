import 'social_enums.dart';

class SocialPrivacy {
  const SocialPrivacy({
    required this.friendRequests,
    required this.messages,
    required this.battleInvites,
    required this.onlineStatus,
    required this.lastSeen,
  });

  final SocialAudience friendRequests;
  final SocialAudience messages;
  final SocialAudience battleInvites;
  final SocialAudience onlineStatus;
  final SocialAudience lastSeen;

  factory SocialPrivacy.fromJson(Map<String, dynamic> json) {
    return SocialPrivacy(
      friendRequests: SocialAudience.fromJson(json['friendRequests']),
      messages: SocialAudience.fromJson(json['messages']),
      battleInvites: SocialAudience.fromJson(json['battleInvites']),
      onlineStatus: SocialAudience.fromJson(json['onlineStatus']),
      lastSeen: SocialAudience.fromJson(json['lastSeen']),
    );
  }

  SocialPrivacy copyWith({
    SocialAudience? friendRequests,
    SocialAudience? messages,
    SocialAudience? battleInvites,
    SocialAudience? onlineStatus,
    SocialAudience? lastSeen,
  }) {
    return SocialPrivacy(
      friendRequests: friendRequests ?? this.friendRequests,
      messages: messages ?? this.messages,
      battleInvites: battleInvites ?? this.battleInvites,
      onlineStatus: onlineStatus ?? this.onlineStatus,
      lastSeen: lastSeen ?? this.lastSeen,
    );
  }

  Map<String, dynamic> toJson() => {
    'friendRequests': friendRequests.wireValue,
    'messages': messages.wireValue,
    'battleInvites': battleInvites.wireValue,
    'onlineStatus': onlineStatus.wireValue,
    'lastSeen': lastSeen.wireValue,
  };
}
