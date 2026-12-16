import {
  isMessageResponse,
  isConversationResponse,
} from './messaging-response-validation';

describe('Messaging response validation', () => {
  const id = '12345678-1234-4234-8234-123456789abc';
  const date = '2026-12-16T09:00:00Z';

  const message = {
    messageId: id,
    conversationId: id,
    clientMessageId: id,
    sequence: 1,
    type: 1,
    content: 'Hello',
    systemPayloadJson: null,
    isMine: true,
    isSenderDeleted: false,
    createdAtUtc: date,
    editedAtUtc: null,
    deletedForEveryoneAtUtc: null,
    version: 1,
  };

  const conversation = {
    conversationId: id,
    status: 1,
    lastMessageSequence: 1,
    createdAtUtc: date,
    updatedAtUtc: date,
    lastMessageAtUtc: null,
    canSendDirectly: false,
    requiresMessageRequest: true,
  };

  it('accepts valid message', () => {
    expect(isMessageResponse(message)).toBe(true);
  });

  it('accepts nullable content', () => {
    expect(isMessageResponse({
      ...message, content: null,
    })).toBe(true);
  });

  it('rejects invalid message identifier', () => {
    expect(isMessageResponse({
      ...message, messageId: 'invalid',
    })).toBe(false);
  });

  it('rejects invalid client message identifier', () => {
    expect(isMessageResponse({
      ...message, clientMessageId: 'invalid',
    })).toBe(false);
  });

  it('rejects negative sequence', () => {
    expect(isMessageResponse({
      ...message, sequence: -1,
    })).toBe(false);
  });

  it('rejects unknown message type', () => {
    expect(isMessageResponse({
      ...message, type: 99,
    })).toBe(false);
  });

  it('rejects negative version', () => {
    expect(isMessageResponse({
      ...message, version: -1,
    })).toBe(false);
  });

  it('rejects invalid timestamp', () => {
    expect(isMessageResponse({
      ...message, createdAtUtc: 'invalid',
    })).toBe(false);
  });

  it('accepts valid conversation', () => {
    expect(isConversationResponse(conversation)).toBe(true);
  });

  it('rejects unknown conversation status', () => {
    expect(isConversationResponse({
      ...conversation, status: 99,
    })).toBe(false);
  });

  it('rejects invalid message permission flag', () => {
    expect(isConversationResponse({
      ...conversation, canSendDirectly: 'true',
    })).toBe(false);
  });

  it('rejects incomplete responses', () => {
    expect(isMessageResponse({})).toBe(false);
    expect(isConversationResponse(null)).toBe(false);
  });
});
