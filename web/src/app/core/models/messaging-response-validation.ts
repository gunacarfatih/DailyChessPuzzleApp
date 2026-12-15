import {
  isRecord,
  isString,
  isBoolean,
  isInteger,
  isNonNegativeInteger,
  isGuid,
  isDateTime,
  isArrayOf,
  isNullable,
} from './feature-validation';

import {
  isSocialUser,
  isSocialPage,
} from './friendship-response-validation';

import type {
  ConversationResponse,
  ConversationListItem,
  ConversationListResponse,
  ClearConversationResponse,
  MessageResponse,
  SendMessageResponse,
  MessageDeletionResponse,
  MessageHistoryResponse,
  MessageSyncResponse,
  MessageRequestResponse,
  ConversationMuteResponse,
  ConversationReceiptResponse,
  TypingStatusResponse,
  UnreadMessagesResponse,
  MessageReportResponse,
  MessagingEvent,
} from './messaging';

function isEnum(
  value: unknown,
  min: number,
  max: number,
): value is number {
  return isInteger(value) &&
    value >= min &&
    value <= max;
}

export function isConversationResponse(
  value: unknown,
): value is ConversationResponse {
  return isRecord(value) &&
    isGuid(value['conversationId']) &&
    isEnum(value['status'], 1, 4) &&
    isNonNegativeInteger(value['lastMessageSequence']) &&
    isDateTime(value['createdAtUtc']) &&
    isDateTime(value['updatedAtUtc']) &&
    isNullable(value['lastMessageAtUtc'], isDateTime) &&
    isBoolean(value['canSendDirectly']) &&
    isBoolean(value['requiresMessageRequest']);
}

export function isMessageResponse(
  value: unknown,
): value is MessageResponse {
  return isRecord(value) &&
    isGuid(value['messageId']) &&
    isGuid(value['conversationId']) &&
    isGuid(value['clientMessageId']) &&
    isNonNegativeInteger(value['sequence']) &&
    isEnum(value['type'], 1, 3) &&
    isNullable(value['content'], isString) &&
    isNullable(value['systemPayloadJson'], isString) &&
    isBoolean(value['isMine']) &&
    isBoolean(value['isSenderDeleted']) &&
    isDateTime(value['createdAtUtc']) &&
    isNullable(value['editedAtUtc'], isDateTime) &&
    isNullable(value['deletedForEveryoneAtUtc'], isDateTime) &&
    isNonNegativeInteger(value['version']);
}

export function isConversationListItem(
  value: unknown,
): value is ConversationListItem {
  return isRecord(value) &&
    isGuid(value['conversationId']) &&
    isNullable(value['otherUser'], isSocialUser) &&
    isEnum(value['status'], 1, 4) &&
    isNullable(value['lastMessage'], isMessageResponse) &&
    isNonNegativeInteger(value['unreadCount']) &&
    isBoolean(value['isMuted']) &&
    isNullable(value['mutedUntilUtc'], isDateTime) &&
    isDateTime(value['updatedAtUtc']);
}

export function isConversationListResponse(
  value: unknown,
): value is ConversationListResponse {
  return isSocialPage(value, isConversationListItem);
}

export function isClearConversationResponse(
  value: unknown,
): value is ClearConversationResponse {
  return isRecord(value) &&
    isGuid(value['conversationId']) &&
    isNonNegativeInteger(value['hiddenThroughSequence']) &&
    isDateTime(value['clearedAtUtc']);
}

export function isSendMessageResponse(
  value: unknown,
): value is SendMessageResponse {
  return isRecord(value) &&
    isMessageResponse(value['message']) &&
    isEnum(value['conversationStatus'], 1, 4) &&
    isNullable(value['messageRequestId'], isGuid);
}

export function isMessageDeletionResponse(
  value: unknown,
): value is MessageDeletionResponse {
  return isRecord(value) &&
    isGuid(value['messageId']) &&
    isBoolean(value['deleted']) &&
    isBoolean(value['deletedForEveryone']) &&
    isDateTime(value['deletedAtUtc']);
}

export function isMessageHistoryResponse(
  value: unknown,
): value is MessageHistoryResponse {
  return isRecord(value) &&
    isGuid(value['conversationId']) &&
    isArrayOf(value['messages'], isMessageResponse) &&
    isBoolean(value['hasMore']) &&
    isNullable(
      value['nextBeforeSequence'],
      isNonNegativeInteger,
    );
}

export function isMessageSyncResponse(
  value: unknown,
): value is MessageSyncResponse {
  return isRecord(value) &&
    isGuid(value['conversationId']) &&
    isArrayOf(value['messages'], isMessageResponse) &&
    isNonNegativeInteger(value['nextAfterSequence']) &&
    isNonNegativeInteger(value['lastMessageSequence']) &&
    isBoolean(value['hasMore']);
}

export function isMessageRequestResponse(
  value: unknown,
): value is MessageRequestResponse {
  return isRecord(value) &&
    isGuid(value['requestId']) &&
    isGuid(value['conversationId']) &&
    isEnum(value['status'], 1, 4) &&
    isDateTime(value['createdAtUtc']) &&
    isNullable(value['respondedAtUtc'], isDateTime);
}

export function isConversationMuteResponse(
  value: unknown,
): value is ConversationMuteResponse {
  return isRecord(value) &&
    isGuid(value['conversationId']) &&
    isBoolean(value['isMuted']) &&
    isNullable(value['mutedUntilUtc'], isDateTime);
}

export function isConversationReceiptResponse(
  value: unknown,
): value is ConversationReceiptResponse {
  return isRecord(value) &&
    isGuid(value['conversationId']) &&
    isNonNegativeInteger(value['lastDeliveredSequence']) &&
    isNonNegativeInteger(value['lastReadSequence']) &&
    isNonNegativeInteger(value['otherLastDeliveredSequence']) &&
    isNonNegativeInteger(value['otherLastReadSequence']) &&
    isNonNegativeInteger(value['lastMessageSequence']);
}

export function isTypingStatusResponse(
  value: unknown,
): value is TypingStatusResponse {
  return isRecord(value) &&
    isGuid(value['conversationId']) &&
    isBoolean(value['isTyping']) &&
    isNonNegativeInteger(value['expiresInSeconds']);
}

export function isUnreadMessagesResponse(
  value: unknown,
): value is UnreadMessagesResponse {
  return isRecord(value) &&
    isNonNegativeInteger(value['unreadMessages']) &&
    isNonNegativeInteger(value['unreadConversations']) &&
    isNonNegativeInteger(value['pendingMessageRequests']);
}

export function isMessageReportResponse(
  value: unknown,
): value is MessageReportResponse {
  return isRecord(value) &&
    isGuid(value['reportId']) &&
    isEnum(value['status'], 1, 4) &&
    isDateTime(value['createdAtUtc']);
}

export function isMessagingEvent(
  value: unknown,
): value is MessagingEvent {
  return isRecord(value) &&
    isEnum(value['type'], 1, 8) &&
    isGuid(value['conversationId']) &&
    isDateTime(value['timestampUtc']);
}


export function isMessageRequestListItem(
  value: unknown,
): value is import('./messaging').MessageRequestListItem {
  return isRecord(value) &&
    isGuid(value['requestId']) &&
    isGuid(value['conversationId']) &&
    isEnum(value['status'], 1, 4) &&
    isDateTime(value['createdAtUtc']) &&
    isSocialUser(value['user']);
}

export function isMessageRequestListResponse(
  value: unknown,
): value is import('./messaging').MessageRequestListResponse {
  return isSocialPage(value, isMessageRequestListItem);
}
