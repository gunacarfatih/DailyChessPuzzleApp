import 'dart:convert';

import 'messaging_enums.dart';
import 'messaging_json.dart';

class Message {
  const Message({
    required this.messageId,
    required this.conversationId,
    required this.clientMessageId,
    required this.sequence,
    required this.type,
    required this.content,
    required this.systemPayloadJson,
    required this.isMine,
    required this.isSenderDeleted,
    required this.createdAtUtc,
    required this.editedAtUtc,
    required this.deletedForEveryoneAtUtc,
    required this.version,
  });

  final String messageId;
  final String conversationId;
  final String clientMessageId;
  final int sequence;
  final MessageType type;
  final String? content;
  final String? systemPayloadJson;
  final bool isMine;
  final bool isSenderDeleted;
  final DateTime createdAtUtc;
  final DateTime? editedAtUtc;
  final DateTime? deletedForEveryoneAtUtc;
  final int version;

  bool get isDeleted => deletedForEveryoneAtUtc != null;
  bool get isEdited => editedAtUtc != null;
  bool get isSystemMessage => type != MessageType.text;

  Map<String, dynamic>? get systemPayload {
    final raw = systemPayloadJson;

    if (raw == null || isDeleted) return null;

    try {
      return messagingMap(jsonDecode(raw));
    } on FormatException {
      return null;
    } on TypeError {
      return null;
    }
  }

  factory Message.fromJson(Map<String, dynamic> json) => Message(
    messageId: json['messageId'] as String,
    conversationId: json['conversationId'] as String,
    clientMessageId: json['clientMessageId'] as String,
    sequence: json['sequence'] as int,
    type: MessageType.fromJson(json['type']),
    content: json['content'] as String?,
    systemPayloadJson: json['systemPayloadJson'] as String?,
    isMine: json['isMine'] as bool,
    isSenderDeleted: json['isSenderDeleted'] as bool,
    createdAtUtc: messagingDate(json['createdAtUtc']),
    editedAtUtc: messagingNullableDate(json['editedAtUtc']),
    deletedForEveryoneAtUtc: messagingNullableDate(
      json['deletedForEveryoneAtUtc'],
    ),
    version: json['version'] as int,
  );
}
