import 'messaging_enums.dart';
import 'messaging_json.dart';

class MessagingEvent {
  const MessagingEvent({
    required this.type,
    required this.conversationId,
    required this.timestampUtc,
  });

  final MessagingEventType type;
  final String conversationId;
  final DateTime timestampUtc;

  factory MessagingEvent.fromJson(Map<String, dynamic> json) => MessagingEvent(
    type: MessagingEventType.fromJson(json['type']),
    conversationId: json['conversationId'] as String,
    timestampUtc: messagingDate(json['timestampUtc']),
  );
}
