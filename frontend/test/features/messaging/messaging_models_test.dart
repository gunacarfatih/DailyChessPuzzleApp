import 'package:flutter_test/flutter_test.dart';

import 'package:daily_chess_puzzle/features/messaging/models/messaging_models.dart';

void main() {
  group('Message', () {
    Message createMessage({
      MessageType type = MessageType.text,
      String? payload,
      String? deletedAt,
    }) => Message.fromJson({
      'messageId': 'message-1',
      'conversationId': 'conversation-1',
      'clientMessageId': 'client-1',
      'sequence': 12,
      'type': type.wireValue,
      'content': 'Hello',
      'systemPayloadJson': payload,
      'isMine': true,
      'isSenderDeleted': false,
      'createdAtUtc': '2026-12-14T12:00:00Z',
      'editedAtUtc': null,
      'deletedForEveryoneAtUtc': deletedAt,
      'version': 1,
    });

    test('parses text message identity and sequence', () {
      final message = createMessage();

      expect(message.messageId, 'message-1');
      expect(message.conversationId, 'conversation-1');
      expect(message.sequence, 12);
      expect(message.content, 'Hello');
      expect(message.isMine, isTrue);
      expect(message.isSystemMessage, isFalse);
      expect(message.isDeleted, isFalse);
      expect(message.isEdited, isFalse);
    });

    test('Battle invitation is a system message', () {
      final message = createMessage(
        type: MessageType.battleInvite,
        payload: '{"invitationId":"invite-1"}',
      );

      expect(message.isSystemMessage, isTrue);
      expect(message.systemPayload?['invitationId'], 'invite-1');
    });

    test('Battle result is a system message', () {
      final message = createMessage(
        type: MessageType.battleResult,
        payload: '{"matchId":"match-1"}',
      );

      expect(message.isSystemMessage, isTrue);
      expect(message.systemPayload?['matchId'], 'match-1');
    });

    test('invalid system payload is handled safely', () {
      final message = createMessage(
        type: MessageType.battleInvite,
        payload: '{invalid-json',
      );

      expect(message.systemPayload, isNull);
    });

    test('deleted message exposes deletion state', () {
      final message = createMessage(deletedAt: '2026-12-14T12:01:00Z');

      expect(message.isDeleted, isTrue);
    });
  });
}
