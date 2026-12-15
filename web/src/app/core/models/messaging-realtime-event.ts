import {
  isRecord,
  isInteger,
  isGuid,
  isDateTime,
} from './feature-validation';

import {
  MessagingEventType,
  MessagingEvent,
} from './messaging';

export function isMessagingRealtimeEvent(
  value: unknown,
): value is MessagingEvent {
  if (!isRecord(value)) {
    return false;
  }

  const type = value['type'];

  return (
    isInteger(type) &&
    type >= MessagingEventType.MessageCreated &&
    type <= MessagingEventType.UnreadCountChanged &&
    isGuid(value['conversationId']) &&
    isDateTime(value['timestampUtc'])
  );
}
