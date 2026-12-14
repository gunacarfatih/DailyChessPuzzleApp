import 'message.dart';
import 'messaging_json.dart';

class MessageHistory {
  const MessageHistory({
    required this.conversationId,
    required this.messages,
    required this.hasMore,
    required this.nextBeforeSequence,
  });

  final String conversationId;
  final List<Message> messages;
  final bool hasMore;
  final int? nextBeforeSequence;

  factory MessageHistory.fromJson(Map<String, dynamic> json) => MessageHistory(
    conversationId: json['conversationId'] as String,
    messages: messagingList(json['messages'], Message.fromJson),
    hasMore: json['hasMore'] as bool,
    nextBeforeSequence: json['nextBeforeSequence'] as int?,
  );
}

class MessageSync {
  const MessageSync({
    required this.conversationId,
    required this.messages,
    required this.nextAfterSequence,
    required this.lastMessageSequence,
    required this.hasMore,
  });

  final String conversationId;
  final List<Message> messages;
  final int nextAfterSequence;
  final int lastMessageSequence;
  final bool hasMore;

  factory MessageSync.fromJson(Map<String, dynamic> json) => MessageSync(
    conversationId: json['conversationId'] as String,
    messages: messagingList(json['messages'], Message.fromJson),
    nextAfterSequence: json['nextAfterSequence'] as int,
    lastMessageSequence: json['lastMessageSequence'] as int,
    hasMore: json['hasMore'] as bool,
  );
}
