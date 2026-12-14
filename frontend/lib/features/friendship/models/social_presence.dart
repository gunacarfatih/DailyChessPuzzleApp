import 'social_enums.dart';

class SocialPresence {
  const SocialPresence({required this.status, this.lastSeenAtUtc});

  final SocialPresenceStatus status;
  final DateTime? lastSeenAtUtc;

  bool get isOnline =>
      status == SocialPresenceStatus.online ||
      status == SocialPresenceStatus.inGame;

  bool get isInGame => status == SocialPresenceStatus.inGame;

  bool get isHidden => status == SocialPresenceStatus.hidden;

  factory SocialPresence.fromJson(Map<String, dynamic> json) {
    final status = SocialPresenceStatus.fromJson(json['status']);

    final lastSeen = json['lastSeenAtUtc'];

    return SocialPresence(
      status: status,
      lastSeenAtUtc: status == SocialPresenceStatus.hidden || lastSeen == null
          ? null
          : DateTime.parse(lastSeen as String).toUtc(),
    );
  }
}
