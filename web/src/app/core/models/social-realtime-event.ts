import {
  isRecord,
  isDateTime,
  isInteger,
} from './feature-validation';

export enum SocialRealtimeEventType {
  FriendRequestsChanged = 1,
  FriendsChanged = 2,
  PrivacyChanged = 3,
  PresenceChanged = 4,
  MessagesChanged = 5,
  BattleInvitesChanged = 6,
  BlockListChanged = 7,
}

export interface SocialRealtimeEvent {
  readonly type: SocialRealtimeEventType;
  readonly timestampUtc: string;
}

export function isSocialRealtimeEvent(
  value: unknown,
): value is SocialRealtimeEvent {
  if (!isRecord(value)) {
    return false;
  }

  const type = value['type'];

  return (
    isInteger(type) &&
    type >= SocialRealtimeEventType.FriendRequestsChanged &&
    type <= SocialRealtimeEventType.BlockListChanged &&
    isDateTime(value['timestampUtc'])
  );
}
