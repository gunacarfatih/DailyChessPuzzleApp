import '../../friendship/models/social_user.dart';
import 'message.dart';
import 'messaging_enums.dart';
import 'messaging_json.dart';

class Conversation {
  const Conversation({
    required this.conversationId,
    required this.status,
    required this.lastMessageSequence,
    required this.createdAtUtc,
    required this.updatedAtUtc,
    required this.lastMessageAtUtc,
    required this.canSendDirectly,
    required this.requiresMessageRequest,
  });

  final String conversationId;
  final ConversationStatus status;
  final int lastMessageSequence;
  final DateTime createdAtUtc;
  final DateTime updatedAtUtc;
  final DateTime? lastMessageAtUtc;
  final bool canSendDirectly;
  final bool requiresMessageRequest;

  factory Conversation.fromJson(Map<String, dynamic> json) => Conversation(
    conversationId: json['conversationId'] as String,
    status: ConversationStatus.fromJson(json['status']),
    lastMessageSequence: json['lastMessageSequence'] as int,
    createdAtUtc: messagingDate(json['createdAtUtc']),
    updatedAtUtc: messagingDate(json['updatedAtUtc']),
    lastMessageAtUtc: messagingNullableDate(json['lastMessageAtUtc']),
    canSendDirectly: json['canSendDirectly'] as bool,
    requiresMessageRequest: json['requiresMessageRequest'] as bool,
  );
}

class ConversationListItem {
  const ConversationListItem({
    required this.conversationId,
    required this.otherUser,
    required this.status,
    required this.lastMessage,
    required this.unreadCount,
    required this.isMuted,
    required this.mutedUntilUtc,
    required this.updatedAtUtc,
  });

  final String conversationId;
  final SocialUser? otherUser;
  final ConversationStatus status;
  final Message? lastMessage;
  final int unreadCount;
  final bool isMuted;
  final DateTime? mutedUntilUtc;
  final DateTime updatedAtUtc;

  factory ConversationListItem.fromJson(Map<String, dynamic> json) =>
      ConversationListItem(
        conversationId: json['conversationId'] as String,
        otherUser: json['otherUser'] == null
            ? null
            : SocialUser.fromJson(messagingMap(json['otherUser'])),
        status: ConversationStatus.fromJson(json['status']),
        lastMessage: json['lastMessage'] == null
            ? null
            : Message.fromJson(messagingMap(json['lastMessage'])),
        unreadCount: json['unreadCount'] as int,
        isMuted: json['isMuted'] as bool,
        mutedUntilUtc: messagingNullableDate(json['mutedUntilUtc']),
        updatedAtUtc: messagingDate(json['updatedAtUtc']),
      );
}
