import 'message.dart';
import 'messaging_enums.dart';
import 'messaging_json.dart';

class SendMessageRequest {
  const SendMessageRequest({
    required this.clientMessageId,
    required this.content,
  });

  final String clientMessageId;
  final String content;

  Map<String, dynamic> toJson() => {
    'clientMessageId': clientMessageId,
    'content': content,
  };

  factory SendMessageRequest.fromJson(Map<String, dynamic> json) =>
      SendMessageRequest(
        clientMessageId: json['clientMessageId'] as String,
        content: json['content'] as String,
      );
}

class SendMessageResponse {
  const SendMessageResponse({
    required this.message,
    required this.conversationStatus,
    required this.messageRequestId,
  });

  final Message message;
  final ConversationStatus conversationStatus;
  final String? messageRequestId;

  factory SendMessageResponse.fromJson(Map<String, dynamic> json) =>
      SendMessageResponse(
        message: Message.fromJson(messagingMap(json['message'])),
        conversationStatus: ConversationStatus.fromJson(
          json['conversationStatus'],
        ),
        messageRequestId: json['messageRequestId'] as String?,
      );
}

class EditMessageRequest {
  const EditMessageRequest({required this.content, required this.version});

  final String content;
  final int version;

  Map<String, dynamic> toJson() => {'content': content, 'version': version};
}

class DeleteMessageRequest {
  const DeleteMessageRequest({required this.version});

  final int version;

  Map<String, dynamic> toJson() => {'version': version};
}

class MessageDeletionResponse {
  const MessageDeletionResponse({
    required this.messageId,
    required this.deleted,
    required this.deletedForEveryone,
    required this.deletedAtUtc,
  });

  final String messageId;
  final bool deleted;
  final bool deletedForEveryone;
  final DateTime deletedAtUtc;

  factory MessageDeletionResponse.fromJson(Map<String, dynamic> json) =>
      MessageDeletionResponse(
        messageId: json['messageId'] as String,
        deleted: json['deleted'] as bool,
        deletedForEveryone: json['deletedForEveryone'] as bool,
        deletedAtUtc: messagingDate(json['deletedAtUtc']),
      );
}

class ClearConversationResponse {
  const ClearConversationResponse({
    required this.conversationId,
    required this.hiddenThroughSequence,
    required this.clearedAtUtc,
  });

  final String conversationId;
  final int hiddenThroughSequence;
  final DateTime clearedAtUtc;

  factory ClearConversationResponse.fromJson(Map<String, dynamic> json) =>
      ClearConversationResponse(
        conversationId: json['conversationId'] as String,
        hiddenThroughSequence: json['hiddenThroughSequence'] as int,
        clearedAtUtc: messagingDate(json['clearedAtUtc']),
      );
}
