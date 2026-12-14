import 'social_user.dart';

class FriendListItem {
  const FriendListItem({required this.user, required this.friendsSinceUtc});

  final SocialUser user;
  final DateTime friendsSinceUtc;

  factory FriendListItem.fromJson(Map<String, dynamic> json) {
    return FriendListItem(
      user: SocialUser.fromJson(Map<String, dynamic>.from(json['user'] as Map)),
      friendsSinceUtc: DateTime.parse(json['friendsSinceUtc'] as String)
          .toUtc(),
    );
  }
}
