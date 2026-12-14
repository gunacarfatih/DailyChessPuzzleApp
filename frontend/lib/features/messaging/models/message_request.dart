import '../../friendship/models/social_user.dart';
import 'messaging_enums.dart';
import 'messaging_json.dart';

class MessageRequestItem {
  const MessageRequestItem({
    required this.requestId,
    required this.conversationId,
    required this.status,
    required this.createdAtUtc,
    required this.user,
  });

  final String requestId;
  final String conversationId;
  final MessageRequestStatus status;
  final DateTime createdAtUtc;
  final SocialUser user;

  factory MessageRequestItem.fromJson(Map<String, dynamic> json) =>
      MessageRequestItem(
        requestId: json['requestId'] as String,
        conversationId: json['conversationId'] as String,
        status: MessageRequestStatus.fromJson(json['status']),
        createdAtUtc: messagingDate(json['createdAtUtc']),
        user: SocialUser.fromJson(messagingMap(json['user'])),
      );
}

class MessageRequestResponse {
  const MessageRequestResponse({
    required this.requestId,
    required this.conversationId,
    required this.status,
    required this.createdAtUtc,
    required this.respondedAtUtc,
  });

  final String requestId;
  final String conversationId;
  final MessageRequestStatus status;
  final DateTime createdAtUtc;
  final DateTime? respondedAtUtc;

  factory MessageRequestResponse.fromJson(Map<String, dynamic> json) =>
      MessageRequestResponse(
        requestId: json['requestId'] as String,
        conversationId: json['conversationId'] as String,
        status: MessageRequestStatus.fromJson(json['status']),
        createdAtUtc: messagingDate(json['createdAtUtc']),
        respondedAtUtc: messagingNullableDate(json['respondedAtUtc']),
      );
}
