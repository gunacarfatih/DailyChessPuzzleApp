class SocialUser {
  const SocialUser({
    required this.publicId,
    required this.username,
    this.countryCode,
  });

  final String publicId;
  final String username;
  final String? countryCode;

  factory SocialUser.fromJson(Map<String, dynamic> json) {
    return SocialUser(
      publicId: json['publicId'] as String,
      username: json['username'] as String,
      countryCode: json['countryCode'] as String?,
    );
  }
}
