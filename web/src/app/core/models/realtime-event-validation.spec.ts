import { isBattleRealtimeEvent } from './battle-realtime-event';
import { isMessagingRealtimeEvent } from './messaging-realtime-event';

import {
  isSocialRealtimeEvent,
  SocialRealtimeEventType,
} from './social-realtime-event';

import { BattleMatchStatus } from './battle';
import { MessagingEventType } from './messaging';

describe('Realtime event validation', () => {
  const id = '12345678-1234-4234-8234-123456789abc';
  const timestampUtc = '2026-12-16T09:00:00Z';

  const battle = {
    matchId: id,
    version: 1,
    status: BattleMatchStatus.Active,
  };

  const social = {
    type: SocialRealtimeEventType.FriendsChanged,
    timestampUtc,
  };

  const messaging = {
    type: MessagingEventType.MessageCreated,
    conversationId: id,
    timestampUtc,
  };

  describe('Battle events', () => {
    it('accepts valid battle events', () => {
      expect(isBattleRealtimeEvent(battle)).toBe(true);
    });

    it('accepts every supported match status', () => {
      for (const status of [
        BattleMatchStatus.Waiting,
        BattleMatchStatus.Active,
        BattleMatchStatus.Completed,
        BattleMatchStatus.Cancelled,
      ]) {
        expect(isBattleRealtimeEvent({
          ...battle, status,
        })).toBe(true);
      }
    });

    it('rejects invalid match identifiers', () => {
      expect(isBattleRealtimeEvent({
        ...battle, matchId: 'invalid',
      })).toBe(false);
    });

    it('rejects negative versions', () => {
      expect(isBattleRealtimeEvent({
        ...battle, version: -1,
      })).toBe(false);
    });

    it('rejects fractional versions', () => {
      expect(isBattleRealtimeEvent({
        ...battle, version: 1.5,
      })).toBe(false);
    });

    it('rejects unknown statuses', () => {
      expect(isBattleRealtimeEvent({
        ...battle, status: 999,
      })).toBe(false);
    });

    it('rejects incomplete and null events', () => {
      expect(isBattleRealtimeEvent(null)).toBe(false);
      expect(isBattleRealtimeEvent({})).toBe(false);
    });
  });

  describe('Social events', () => {
    it('accepts valid social events', () => {
      expect(isSocialRealtimeEvent(social)).toBe(true);
    });

    it('accepts all supported event types', () => {
      for (
        let type = SocialRealtimeEventType.FriendRequestsChanged;
        type <= SocialRealtimeEventType.BlockListChanged;
        type++
      ) {
        expect(isSocialRealtimeEvent({
          ...social, type,
        })).toBe(true);
      }
    });

    it('rejects unknown event types', () => {
      expect(isSocialRealtimeEvent({
        ...social, type: 999,
      })).toBe(false);
    });

    it('rejects fractional event types', () => {
      expect(isSocialRealtimeEvent({
        ...social, type: 1.5,
      })).toBe(false);
    });

    it('rejects string event types', () => {
      expect(isSocialRealtimeEvent({
        ...social, type: '2',
      })).toBe(false);
    });

    it('rejects invalid timestamps', () => {
      expect(isSocialRealtimeEvent({
        ...social, timestampUtc: 'invalid',
      })).toBe(false);
    });

    it('rejects missing event properties', () => {
      expect(isSocialRealtimeEvent({})).toBe(false);
      expect(isSocialRealtimeEvent(undefined)).toBe(false);
    });
  });

  describe('Messaging events', () => {
    it('accepts valid messaging events', () => {
      expect(isMessagingRealtimeEvent(messaging)).toBe(true);
    });

    it('accepts all supported messaging event types', () => {
      for (
        let type = MessagingEventType.MessageCreated;
        type <= MessagingEventType.UnreadCountChanged;
        type++
      ) {
        expect(isMessagingRealtimeEvent({
          ...messaging, type,
        })).toBe(true);
      }
    });

    it('rejects invalid conversation identifiers', () => {
      expect(isMessagingRealtimeEvent({
        ...messaging, conversationId: 'invalid',
      })).toBe(false);
    });

    it('rejects unsupported event types', () => {
      expect(isMessagingRealtimeEvent({
        ...messaging, type: 999,
      })).toBe(false);
    });

    it('rejects fractional event types', () => {
      expect(isMessagingRealtimeEvent({
        ...messaging, type: 1.5,
      })).toBe(false);
    });

    it('rejects invalid timestamps', () => {
      expect(isMessagingRealtimeEvent({
        ...messaging, timestampUtc: 'invalid',
      })).toBe(false);
    });

    it('rejects missing and null events', () => {
      expect(isMessagingRealtimeEvent({})).toBe(false);
      expect(isMessagingRealtimeEvent(null)).toBe(false);
    });
  });
});
