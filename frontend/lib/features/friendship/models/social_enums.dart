T _parseEnum<T extends Enum>(
  Object? value,
  List<T> values,
  int Function(T) wireValue,
) {
  final numeric = value is int ? value : int.tryParse(value.toString());

  for (final item in values) {
    if (numeric == wireValue(item) ||
        item.name.toLowerCase() == value.toString().toLowerCase()) {
      return item;
    }
  }

  throw FormatException('Invalid social enum: $value');
}

enum FriendRequestStatus {
  pending(1),
  accepted(2),
  rejected(3),
  cancelled(4),
  expired(5);

  const FriendRequestStatus(this.wireValue);

  final int wireValue;

  bool get isPending => this == pending;

  static FriendRequestStatus fromJson(Object? value) =>
      _parseEnum(value, values, (item) => item.wireValue);
}

enum SocialAudience {
  everyone(1),
  friendsOnly(2),
  nobody(3);

  const SocialAudience(this.wireValue);

  final int wireValue;

  static SocialAudience fromJson(Object? value) =>
      _parseEnum(value, values, (item) => item.wireValue);
}

enum SocialPresenceStatus {
  offline(0),
  online(1),
  inGame(2),
  hidden(3);

  const SocialPresenceStatus(this.wireValue);

  final int wireValue;

  static SocialPresenceStatus fromJson(Object? value) =>
      _parseEnum(value, values, (item) => item.wireValue);
}

enum SocialRelationshipStatus {
  none(0),
  friends(1),
  outgoingRequest(2),
  incomingRequest(3),
  blocked(4),
  unavailable(5);

  const SocialRelationshipStatus(this.wireValue);

  final int wireValue;

  static SocialRelationshipStatus fromJson(Object? value) =>
      _parseEnum(value, values, (item) => item.wireValue);
}

enum SocialNotificationType {
  friendRequestsChanged(1),
  friendsChanged(2),
  privacyChanged(3),
  presenceChanged(4),
  messagesChanged(5),
  battleInvitesChanged(6),
  blockListChanged(7);

  const SocialNotificationType(this.wireValue);

  final int wireValue;

  static SocialNotificationType fromJson(Object? value) =>
      _parseEnum(value, values, (item) => item.wireValue);
}

enum UserReportReason {
  harassment(1),
  spam(2),
  inappropriateContent(3),
  impersonation(4),
  cheating(5),
  other(6);

  const UserReportReason(this.wireValue);

  final int wireValue;

  static UserReportReason fromJson(Object? value) =>
      _parseEnum(value, values, (item) => item.wireValue);
}

enum UserReportStatus {
  pending(1),
  underReview(2),
  resolved(3),
  dismissed(4);

  const UserReportStatus(this.wireValue);

  final int wireValue;

  static UserReportStatus fromJson(Object? value) =>
      _parseEnum(value, values, (item) => item.wireValue);
}
