import 'social_user.dart';

class SocialTargetRequest {
  const SocialTargetRequest({required this.username, required this.publicId});

  final String username;
  final String publicId;

  factory SocialTargetRequest.fromUser(SocialUser user) {
    return SocialTargetRequest(
      username: user.username,
      publicId: user.publicId,
    );
  }

  Map<String, dynamic> toJson() => {'username': username, 'publicId': publicId};
}
