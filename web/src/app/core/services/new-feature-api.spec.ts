import { TestBed } from '@angular/core/testing';
import { of } from 'rxjs';
import { vi } from 'vitest';

import { FeatureApi } from './feature-api';
import { RushApi } from './rush-api';
import { PracticeApi } from './practice-api';
import { BattleApi } from './battle-api';
import { FriendshipApi } from './friendship-api';
import { MessagingApi } from './messaging-api';
import { ApiEndpoints } from '../constants/api-endpoints';

import {
  isRushSessionResponse,
  isPracticeSessionResponse,
} from '../models/game-response-validation';

import {
  isRushLeaderboardResponse,
  isRushStatsResponse,
} from '../models/rush-response-validation';

import {
  isThemes,
  isPracticeStatsResponse,
} from '../models/practice-response-validation';

import {
  isBattleSessionResponse,
  isNullableBattleSession,
} from '../models/battle-response-validation';

import {
  isFriendListResponse,
  isFriendRequestResponse,
} from '../models/friendship-response-validation';

import {
  isMessageHistoryResponse,
  isMessageSyncResponse,
} from '../models/messaging-response-validation';

describe('New feature API contracts', () => {
  const id = '12345678-1234-4234-8234-123456789abc';

  const transport = {
    get: vi.fn(() => of(null)),
    post: vi.fn(() => of(null)),
    put: vi.fn(() => of(null)),
    delete: vi.fn(() => of(null)),
  };

  beforeEach(() => {
    vi.clearAllMocks();

    TestBed.configureTestingModule({
      providers: [
        RushApi,
        PracticeApi,
        BattleApi,
        FriendshipApi,
        MessagingApi,
        { provide: FeatureApi, useValue: transport },
      ],
    });
  });

  it('loads Rush session with guest context', () => {
    TestBed.inject(RushApi).getSession(id, 'guest-1');

    expect(transport.get).toHaveBeenCalledWith(
      ApiEndpoints.rush.session(id),
      isRushSessionResponse,
      { clientId: 'guest-1' },
      { allowAnonymous: true },
    );
  });

  it('rejects invalid Rush session before transport', () => {
    expect(() =>
      TestBed.inject(RushApi).getSession('invalid'),
    ).toThrow('INVALID_RUSH_SESSION_ID');

    expect(transport.get).not.toHaveBeenCalled();
  });

  it('uses default Rush leaderboard parameters', () => {
    TestBed.inject(RushApi).getLeaderboard();

    expect(transport.get).toHaveBeenCalledWith(
      ApiEndpoints.rush.leaderboard,
      isRushLeaderboardResponse,
      {
        durationSeconds: 180,
        period: 'alltime',
        country: undefined,
        limit: 50,
      },
      { allowAnonymous: true },
    );
  });

  it('loads five minute Rush statistics', () => {
    TestBed.inject(RushApi).getStats(300);

    expect(transport.get).toHaveBeenCalledWith(
      ApiEndpoints.rush.stats,
      isRushStatsResponse,
      { durationSeconds: 300 },
    );
  });

  it('loads Practice session with guest context', () => {
    TestBed.inject(PracticeApi).getSession(id, 'guest-1');

    expect(transport.get).toHaveBeenCalledWith(
      ApiEndpoints.practice.session(id),
      isPracticeSessionResponse,
      { clientId: 'guest-1' },
      { allowAnonymous: true },
    );
  });

  it('rejects invalid Practice session before transport', () => {
    expect(() =>
      TestBed.inject(PracticeApi).getSession('invalid'),
    ).toThrow('INVALID_PRACTICE_SESSION_ID');

    expect(transport.get).not.toHaveBeenCalled();
  });

  it('allows anonymous Practice theme retrieval', () => {
    TestBed.inject(PracticeApi).getThemes();

    expect(transport.get).toHaveBeenCalledWith(
      ApiEndpoints.practice.themes,
      isThemes,
      {},
      { allowAnonymous: true },
    );
  });

  it('loads authenticated Practice statistics', () => {
    TestBed.inject(PracticeApi).getStats();

    expect(transport.get).toHaveBeenCalledWith(
      ApiEndpoints.practice.stats,
      isPracticeStatsResponse,
    );
  });

  it('loads nullable active Battle session', () => {
    TestBed.inject(BattleApi).getActiveMatch();

    expect(transport.get).toHaveBeenCalledWith(
      ApiEndpoints.battle.active,
      isNullableBattleSession,
    );
  });

  it('sends Battle ready request', () => {
    TestBed.inject(BattleApi).ready(id);

    expect(transport.post).toHaveBeenCalledWith(
      ApiEndpoints.battle.ready(id),
      null,
      isBattleSessionResponse,
    );
  });

  it('loads paginated friends', () => {
    TestBed.inject(FriendshipApi).getFriends(2, 30);

    expect(transport.get).toHaveBeenCalledWith(
      ApiEndpoints.friendship.friends,
      isFriendListResponse,
      { page: 2, pageSize: 30 },
    );
  });

  it('accepts friend request using its identifier', () => {
    TestBed.inject(FriendshipApi).acceptRequest(id);

    expect(transport.post).toHaveBeenCalledWith(
      ApiEndpoints.friendship.acceptRequest(id),
      null,
      isFriendRequestResponse,
    );
  });

  it('loads conversation messages', () => {
    TestBed.inject(MessagingApi).getMessages(id);

    expect(transport.get).toHaveBeenCalledWith(
      ApiEndpoints.messaging.messages(id),
      isMessageHistoryResponse,
      {},
    );
  });

  it('synchronizes conversation messages', () => {
    TestBed.inject(MessagingApi).syncMessages(id);

    expect(transport.get).toHaveBeenCalledWith(
      ApiEndpoints.messaging.sync(id),
      isMessageSyncResponse,
      {},
    );
  });
});
