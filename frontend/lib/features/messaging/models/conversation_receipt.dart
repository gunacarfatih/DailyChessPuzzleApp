import 'message.dart';
import 'messaging_enums.dart';

class ConversationReceipt {
  const ConversationReceipt({
    required this.conversationId,
    required this.lastDeliveredSequence,
    required this.lastReadSequence,
    required this.otherLastDeliveredSequence,
    required this.otherLastReadSequence,
    required this.lastMessageSequence,
  });

  final String conversationId;
  final int lastDeliveredSequence;
  final int lastReadSequence;
  final int otherLastDeliveredSequence;
  final int otherLastReadSequence;
  final int lastMessageSequence;

  MessageDeliveryStatus? statusFor(Message message) {
    if (!message.isMine ||
        message.isSystemMessage ||
        message.conversationId != conversationId) {
      return null;
    }

    if (message.sequence <= otherLastReadSequence) {
      return MessageDeliveryStatus.read;
    }

    if (message.sequence <= otherLastDeliveredSequence) {
      return MessageDeliveryStatus.delivered;
    }

    return MessageDeliveryStatus.sent;
  }

  factory ConversationReceipt.fromJson(Map<String, dynamic> json) =>
      ConversationReceipt(
        conversationId: json['conversationId'] as String,
        lastDeliveredSequence: json['lastDeliveredSequence'] as int,
        lastReadSequence: json['lastReadSequence'] as int,
        otherLastDeliveredSequence: json['otherLastDeliveredSequence'] as int,
        otherLastReadSequence: json['otherLastReadSequence'] as int,
        lastMessageSequence: json['lastMessageSequence'] as int,
      );
}
