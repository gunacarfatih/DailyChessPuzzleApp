import 'social_user.dart';

class BlockedUser {
  const BlockedUser({required this.user, required this.blockedAtUtc});

  final SocialUser user;
  final DateTime blockedAtUtc;

  factory BlockedUser.fromJson(Map<String, dynamic> json) {
    return BlockedUser(
      user: SocialUser.fromJson(Map<String, dynamic>.from(json['user'] as Map)),
      blockedAtUtc: DateTime.parse(json['blockedAtUtc'] as String).toUtc(),
    );
  }
}
