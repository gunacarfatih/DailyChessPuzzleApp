import 'social_enums.dart';
import 'social_user.dart';

class FriendRequestItem {
  const FriendRequestItem({
    required this.requestId,
    required this.user,
    required this.status,
    required this.createdAtUtc,
    required this.expiresAtUtc,
  });

  final String requestId;
  final SocialUser user;
  final FriendRequestStatus status;
  final DateTime createdAtUtc;
  final DateTime expiresAtUtc;

  factory FriendRequestItem.fromJson(Map<String, dynamic> json) {
    return FriendRequestItem(
      requestId: json['requestId'] as String,
      user: SocialUser.fromJson(Map<String, dynamic>.from(json['user'] as Map)),
      status: FriendRequestStatus.fromJson(json['status']),
      createdAtUtc: DateTime.parse(json['createdAtUtc'] as String).toUtc(),
      expiresAtUtc: DateTime.parse(json['expiresAtUtc'] as String).toUtc(),
    );
  }
}
