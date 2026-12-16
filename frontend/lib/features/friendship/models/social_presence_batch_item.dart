import 'social_enums.dart';

class SocialPresenceBatchItem {
  const SocialPresenceBatchItem({required this.publicId, required this.status});

  final String publicId;
  final SocialPresenceStatus status;

  bool get isOnline =>
      status == SocialPresenceStatus.online ||
      status == SocialPresenceStatus.inGame;

  factory SocialPresenceBatchItem.fromJson(Map<String, dynamic> json) {
    final publicId = json['publicId'];

    if (publicId is! String || publicId.length != 43) {
      throw const FormatException('Invalid presence public ID.');
    }

    return SocialPresenceBatchItem(
      publicId: publicId,
      status: SocialPresenceStatus.fromJson(json['status']),
    );
  }
}
