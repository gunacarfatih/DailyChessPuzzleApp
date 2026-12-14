import 'message_mutation.dart';
import 'messaging_json.dart';

class PendingMessage {
  const PendingMessage({
    required this.conversationId,
    required this.request,
    required this.createdAtUtc,
  });

  final String conversationId;
  final SendMessageRequest request;
  final DateTime createdAtUtc;

  String get clientMessageId => request.clientMessageId;
  String get content => request.content;

  Map<String, dynamic> toJson() => {
    'conversationId': conversationId,
    'request': request.toJson(),
    'createdAtUtc': createdAtUtc.toIso8601String(),
  };

  factory PendingMessage.fromJson(Map<String, dynamic> json) => PendingMessage(
    conversationId: json['conversationId'] as String,
    request: SendMessageRequest.fromJson(messagingMap(json['request'])),
    createdAtUtc: messagingDate(json['createdAtUtc']),
  );
}
