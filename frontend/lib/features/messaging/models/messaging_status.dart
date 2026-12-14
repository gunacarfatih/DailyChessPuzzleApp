class TypingStatus {
  const TypingStatus({
    required this.conversationId,
    required this.isTyping,
    required this.expiresInSeconds,
  });

  final String conversationId;
  final bool isTyping;
  final int expiresInSeconds;

  factory TypingStatus.fromJson(Map<String, dynamic> json) => TypingStatus(
    conversationId: json['conversationId'] as String,
    isTyping: json['isTyping'] as bool,
    expiresInSeconds: json['expiresInSeconds'] as int,
  );
}

class UnreadMessages {
  const UnreadMessages({
    required this.unreadMessages,
    required this.unreadConversations,
    required this.pendingMessageRequests,
  });

  final int unreadMessages;
  final int unreadConversations;
  final int pendingMessageRequests;

  bool get hasUnread => unreadMessages > 0 || pendingMessageRequests > 0;

  factory UnreadMessages.fromJson(Map<String, dynamic> json) => UnreadMessages(
    unreadMessages: json['unreadMessages'] as int,
    unreadConversations: json['unreadConversations'] as int,
    pendingMessageRequests: json['pendingMessageRequests'] as int,
  );
}
