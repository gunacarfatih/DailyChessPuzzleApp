import 'social_enums.dart';

class SocialNotification {
  const SocialNotification({required this.type, required this.timestampUtc});

  final SocialNotificationType type;
  final DateTime timestampUtc;

  factory SocialNotification.fromJson(Map<String, dynamic> json) {
    return SocialNotification(
      type: SocialNotificationType.fromJson(json['type']),
      timestampUtc: DateTime.parse(json['timestampUtc'] as String).toUtc(),
    );
  }
}
