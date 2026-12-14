import 'messaging_json.dart';

class UpdateConversationMuteRequest {
  const UpdateConversationMuteRequest({
    required this.isMuted,
    this.mutedUntilUtc,
  });

  final bool isMuted;
  final DateTime? mutedUntilUtc;

  Map<String, dynamic> toJson() => {
    'isMuted': isMuted,
    'mutedUntilUtc': isMuted ? mutedUntilUtc?.toUtc().toIso8601String() : null,
  };
}

class ConversationMuteResponse {
  const ConversationMuteResponse({
    required this.conversationId,
    required this.isMuted,
    required this.mutedUntilUtc,
  });

  final String conversationId;
  final bool isMuted;
  final DateTime? mutedUntilUtc;

  factory ConversationMuteResponse.fromJson(Map<String, dynamic> json) =>
      ConversationMuteResponse(
        conversationId: json['conversationId'] as String,
        isMuted: json['isMuted'] as bool,
        mutedUntilUtc: messagingNullableDate(json['mutedUntilUtc']),
      );
}
