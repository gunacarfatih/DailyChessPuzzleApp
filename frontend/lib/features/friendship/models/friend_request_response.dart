import 'social_enums.dart';

class FriendRequestResponse {
  const FriendRequestResponse({
    required this.requestId,
    required this.status,
    required this.createdAtUtc,
    required this.expiresAtUtc,
    this.respondedAtUtc,
  });

  final String requestId;
  final FriendRequestStatus status;
  final DateTime createdAtUtc;
  final DateTime expiresAtUtc;
  final DateTime? respondedAtUtc;

  factory FriendRequestResponse.fromJson(Map<String, dynamic> json) {
    final responded = json['respondedAtUtc'];

    return FriendRequestResponse(
      requestId: json['requestId'] as String,
      status: FriendRequestStatus.fromJson(json['status']),
      createdAtUtc: DateTime.parse(json['createdAtUtc'] as String).toUtc(),
      expiresAtUtc: DateTime.parse(json['expiresAtUtc'] as String).toUtc(),
      respondedAtUtc: responded == null
          ? null
          : DateTime.parse(responded as String).toUtc(),
    );
  }
}
