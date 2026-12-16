import { TestBed } from '@angular/core/testing';
import { of } from 'rxjs';
import { vi } from 'vitest';

import { FeatureApi } from './feature-api';
import { RushApi } from './rush-api';
import { BattleApi } from './battle-api';
import { FriendshipApi } from './friendship-api';
import { MessagingApi } from './messaging-api';

import { ApiEndpoints } from '../constants/api-endpoints';

import {
  isRushLeaderboardResponse,
} from '../models/rush-response-validation';

import {
  isBattleSessionResponse,
  isBattleQueueStatus,
  isNullableBattleQueueTicket,
  isBattleInvitation,
  isBattleInvitationList,
} from '../models/battle-response-validation';

import {
  isFriendRequestListResponse,
  isFriendRequestResponse,
  isBlockedUserListResponse,
} from '../models/friendship-response-validation';

import {
  isConversationListResponse,
  isConversationResponse,
  isClearConversationResponse,
  isMessageHistoryResponse,
  isMessageSyncResponse,
} from '../models/messaging-response-validation';

describe('Extended feature API contracts', () => {
  const id = '12345678-1234-4234-8234-123456789abc';

  const transport = {
    get: vi.fn(() => of(null)),
    post: vi.fn(() => of(null)),
    put: vi.fn(() => of(null)),
    patch: vi.fn(() => of(null)),
    delete: vi.fn(() => of(null)),
  };

  beforeEach(() => {
    vi.clearAllMocks();

    TestBed.configureTestingModule({
      providers: [
        RushApi,
        BattleApi,
        FriendshipApi,
        MessagingApi,
        {
          provide: FeatureApi,
          useValue: transport,
        },
      ],
    });
  });

  afterEach(() => {
    TestBed.resetTestingModule();
  });

  describe('Rush', () => {
    it('preserves explicit leaderboard filters', () => {
      TestBed.inject(RushApi).getLeaderboard({
        durationSeconds: 300,
        period: 'weekly',
        country: 'TR',
        limit: 25,
      });

      expect(transport.get).toHaveBeenCalledWith(
        ApiEndpoints.rush.leaderboard,
        isRushLeaderboardResponse,
        {
          durationSeconds: 300,
          period: 'weekly',
          country: 'TR',
          limit: 25,
        },
        { allowAnonymous: true },
      );
    });

    for (const invalid of ['', 'invalid', '../session']) {
      it(`rejects malformed session ID: ${invalid}`, () => {
        expect(() =>
          TestBed.inject(RushApi).getSession(invalid),
        ).toThrow('INVALID_RUSH_SESSION_ID');

        expect(transport.get).not.toHaveBeenCalled();
      });
    }
  });

  describe('Battle', () => {
    it('loads the requested match', () => {
      TestBed.inject(BattleApi).getMatch(id);

      expect(transport.get).toHaveBeenCalledWith(
        ApiEndpoints.battle.match(id),
        isBattleSessionResponse,
      );
    });

    it('loads the current queue ticket', () => {
      TestBed.inject(BattleApi).getQueue();

      expect(transport.get).toHaveBeenCalledWith(
        ApiEndpoints.battle.queue,
        isNullableBattleQueueTicket,
      );
    });

    it('cancels the specified queue ticket', () => {
      TestBed.inject(BattleApi).cancelQueue(id);

      expect(transport.delete).toHaveBeenCalledWith(
        ApiEndpoints.battle.cancelQueue(id),
        null,
        isBattleQueueStatus,
      );
    });

    it('loads a specific invitation', () => {
      TestBed.inject(BattleApi).getInvitation(id);

      expect(transport.get).toHaveBeenCalledWith(
        ApiEndpoints.battle.invitation(id),
        isBattleInvitation,
      );
    });

    it('loads incoming invitations', () => {
      TestBed.inject(BattleApi).getIncomingInvitations();

      expect(transport.get).toHaveBeenCalledWith(
        ApiEndpoints.battle.incomingInvitations,
        isBattleInvitationList,
      );
    });

    it('loads outgoing invitations', () => {
      TestBed.inject(BattleApi).getOutgoingInvitations();

      expect(transport.get).toHaveBeenCalledWith(
        ApiEndpoints.battle.outgoingInvitations,
        isBattleInvitationList,
      );
    });

    it('accepts only the selected invitation', () => {
      TestBed.inject(BattleApi).acceptInvitation(id);

      expect(transport.post).toHaveBeenCalledWith(
        ApiEndpoints.battle.acceptInvitation(id),
        null,
        isBattleInvitation,
      );
    });
  });

  describe('Friendship', () => {
    it('uses default incoming request pagination', () => {
      TestBed.inject(FriendshipApi).getIncomingRequests();

      expect(transport.get).toHaveBeenCalledWith(
        ApiEndpoints.friendship.incomingRequests,
        isFriendRequestListResponse,
        { page: 1, pageSize: 20 },
      );
    });

    it('preserves incoming request pagination', () => {
      TestBed.inject(FriendshipApi)
        .getIncomingRequests(3, 25);

      expect(transport.get).toHaveBeenCalledWith(
        ApiEndpoints.friendship.incomingRequests,
        isFriendRequestListResponse,
        { page: 3, pageSize: 25 },
      );
    });

    it('preserves outgoing request pagination', () => {
      TestBed.inject(FriendshipApi)
        .getOutgoingRequests(2, 30);

      expect(transport.get).toHaveBeenCalledWith(
        ApiEndpoints.friendship.outgoingRequests,
        isFriendRequestListResponse,
        { page: 2, pageSize: 30 },
      );
    });

    it('rejects the specified friend request', () => {
      TestBed.inject(FriendshipApi).rejectRequest(id);

      expect(transport.post).toHaveBeenCalledWith(
        ApiEndpoints.friendship.rejectRequest(id),
        null,
        isFriendRequestResponse,
      );
    });

    it('cancels the specified friend request', () => {
      TestBed.inject(FriendshipApi).cancelRequest(id);

      expect(transport.post).toHaveBeenCalledWith(
        ApiEndpoints.friendship.cancelRequest(id),
        null,
        isFriendRequestResponse,
      );
    });

    it('loads blocked users with default pagination', () => {
      TestBed.inject(FriendshipApi).getBlockedUsers();

      expect(transport.get).toHaveBeenCalledWith(
        ApiEndpoints.friendship.blocks,
        isBlockedUserListResponse,
        { page: 1, pageSize: 20 },
      );
    });

    it('preserves blocked user pagination', () => {
      TestBed.inject(FriendshipApi).getBlockedUsers(2, 10);

      expect(transport.get).toHaveBeenCalledWith(
        ApiEndpoints.friendship.blocks,
        isBlockedUserListResponse,
        { page: 2, pageSize: 10 },
      );
    });
  });

  describe('Messaging', () => {
    it('loads conversations with default query', () => {
      TestBed.inject(MessagingApi).getConversations();

      expect(transport.get).toHaveBeenCalledWith(
        ApiEndpoints.messaging.conversations,
        isConversationListResponse,
        {},
      );
    });

    it('preserves conversation query parameters', () => {
      const query = { page: 2, pageSize: 30 };

      TestBed.inject(MessagingApi).getConversations(query);

      expect(transport.get).toHaveBeenCalledWith(
        ApiEndpoints.messaging.conversations,
        isConversationListResponse,
        query,
      );
    });

    it('loads the specified conversation', () => {
      TestBed.inject(MessagingApi).getConversation(id);

      expect(transport.get).toHaveBeenCalledWith(
        ApiEndpoints.messaging.conversation(id),
        isConversationResponse,
      );
    });

    it('clears the specified conversation', () => {
      TestBed.inject(MessagingApi).clearConversation(id);

      expect(transport.post).toHaveBeenCalledWith(
        ApiEndpoints.messaging.clear(id),
        null,
        isClearConversationResponse,
      );
    });

    it('preserves message history cursor', () => {
      const query = { beforeSequence: 100, limit: 25 };

      TestBed.inject(MessagingApi).getMessages(id, query);

      expect(transport.get).toHaveBeenCalledWith(
        ApiEndpoints.messaging.messages(id),
        isMessageHistoryResponse,
        query,
      );
    });

    it('preserves synchronization cursor', () => {
      const query = { afterSequence: 50, limit: 100 };

      TestBed.inject(MessagingApi).syncMessages(id, query);

      expect(transport.get).toHaveBeenCalledWith(
        ApiEndpoints.messaging.sync(id),
        isMessageSyncResponse,
        query,
      );
    });
  });
});
