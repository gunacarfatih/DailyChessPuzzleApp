import 'package:flutter_test/flutter_test.dart';

import 'package:daily_chess_puzzle/features/messaging/models/message_mutation.dart';
import 'package:daily_chess_puzzle/features/messaging/models/pending_message.dart';

void main() {
  test('pending message preserves retry identity and content', () {
    final message = PendingMessage(
      conversationId: 'conversation-a',
      request: const SendMessageRequest(
        clientMessageId: 'client-message-a',
        content: 'Test message',
      ),
      createdAtUtc: DateTime.utc(2026, 12, 14),
    );

    final restored = PendingMessage.fromJson(message.toJson());

    expect(restored.conversationId, message.conversationId);
    expect(restored.clientMessageId, message.clientMessageId);
    expect(restored.content, message.content);
    expect(restored.createdAtUtc, message.createdAtUtc);
    expect(restored.toJson(), message.toJson());
  });

  test('pending message preserves Turkish characters', () {
    final message = PendingMessage(
      conversationId: 'conversation-a',
      request: const SendMessageRequest(
        clientMessageId: 'client-message-a',
        content: 'Türkçe: ğüşöçıİ',
      ),
      createdAtUtc: DateTime.utc(2026, 12, 14),
    );

    final restored = PendingMessage.fromJson(message.toJson());

    expect(restored.content, 'Türkçe: ğüşöçıİ');
  });
}
