import { TestBed } from '@angular/core/testing';
import { of, Subject, throwError } from 'rxjs';

import { LeaderboardStore } from './leaderboard-store';
import { LeaderboardApi } from './leaderboard-api';

import {
  LeaderboardPreferences,
} from './leaderboard-preferences';

import {
  AuthSessionStore,
} from './auth-session-store';

import {
  LeaderboardResponse,
} from '../models/leaderboard-response';

import { ApiError } from '../models/api-error';

import {
  createLeaderboardEntry,
  createLeaderboardPeriod,
  createLeaderboardResponse,
} from '../testing/leaderboard-fixture';

describe('LeaderboardStore', () => {
  let store: LeaderboardStore;
  let auth: AuthSessionStore;

  const getLeaderboard = vi.fn();
  const save = vi.fn();
  const load = vi.fn();

  beforeEach(() => {
    vi.resetAllMocks();

    getLeaderboard.mockReturnValue(
      of(createLeaderboardResponse()),
    );

    load.mockReturnValue({
      period: 'daily',
      country: null,
    });

    TestBed.configureTestingModule({
      providers: [
        LeaderboardStore,
        {
          provide: LeaderboardApi,
          useValue: { getLeaderboard },
        },
        {
          provide: LeaderboardPreferences,
          useValue: { load, save },
        },
      ],
    });

    auth = TestBed.inject(AuthSessionStore);
    store = TestBed.inject(LeaderboardStore);
  });

  it('starts with daily global rankings', () => {
    expect(store.period()).toBe('daily');
    expect(store.country()).toBeNull();
  });

  it('loads leaderboard data', async () => {
    await store.load();

    expect(store.rankings()).toHaveLength(1);
    expect(store.loading()).toBe(false);
    expect(store.error()).toBeNull();
    expect(store.updatedAt()).not.toBeNull();
  });

  it('switches periods without another HTTP request', async () => {
    await store.load();

    const calls = getLeaderboard.mock.calls.length;

    store.setPeriod('weekly');

    expect(store.activePeriod()?.period).toBe('weekly');
    expect(getLeaderboard.mock.calls.length).toBe(calls);
  });

  it('saves period preferences', () => {
    store.setPeriod('monthly');

    expect(save).toHaveBeenCalledWith({
      period: 'monthly',
      country: null,
    });
  });

  it('does not save an unchanged period', () => {
    store.setPeriod('daily');

    expect(save).not.toHaveBeenCalled();
  });

  it('maps all-time rankings', async () => {
    await store.load();

    store.setPeriod('alltime');

    expect(store.activePeriod()?.startDate).toBeNull();
  });

  it('loads the selected country', () => {
    store.setCountry(' tr ');

    expect(store.country()).toBe('TR');

    expect(getLeaderboard).toHaveBeenCalledWith({
      country: 'TR',
    });
  });

  it('saves country preferences', () => {
    store.setCountry('DE');

    expect(save).toHaveBeenCalledWith({
      period: 'daily',
      country: 'DE',
    });
  });

  it('does not reload an unchanged country', () => {
    store.setCountry(null);

    expect(getLeaderboard).not.toHaveBeenCalled();
  });

  it('does not duplicate a completed initial load', async () => {
    await store.load();

    const calls = getLeaderboard.mock.calls.length;

    await store.load();

    expect(getLeaderboard.mock.calls.length).toBe(calls);
  });

  it('allows manual refresh', async () => {
    await store.load();

    const calls = getLeaderboard.mock.calls.length;

    await store.refresh();

    expect(getLeaderboard.mock.calls.length).toBe(calls + 1);
  });

  it('exposes an empty ranking', async () => {
    getLeaderboard.mockReturnValue(
      of(createLeaderboardResponse({
        daily: createLeaderboardPeriod({ rankings: [] }),
      })),
    );

    await store.load();

    expect(store.rankings()).toEqual([]);
  });

  it('identifies current user outside top rankings', async () => {
    getLeaderboard.mockReturnValue(
      of(createLeaderboardResponse({
        daily: createLeaderboardPeriod({
          currentUser: createLeaderboardEntry({
            rank: 25,
            publicId: 'outside-player',
          }),
        }),
      })),
    );

    await store.load();

    expect(store.currentUserOutsideRankings()).toBe(true);
  });

  it('handles connection errors', async () => {
    getLeaderboard.mockReturnValue(
      throwError(() => new ApiError('connection')),
    );

    await store.load();

    expect(store.error()?.kind).toBe('connection');
    expect(store.loading()).toBe(false);
  });

  it('handles rate limiting', async () => {
    getLeaderboard.mockReturnValue(
      throwError(() => new ApiError('api', 429)),
    );

    await store.load();

    expect(store.errorMessage()).toContain('Çok fazla');
  });

  it('preserves existing rankings on refresh failure', async () => {
    await store.load();

    getLeaderboard.mockReturnValue(
      throwError(() => new ApiError('connection')),
    );

    await store.refresh();

    expect(store.rankings()).toHaveLength(1);
    expect(store.error()).not.toBeNull();
  });

  it('ignores stale responses after country changes', async () => {
    const oldResponse = new Subject<LeaderboardResponse>();

    getLeaderboard
      .mockReturnValueOnce(oldResponse)
      .mockReturnValue(
        of(createLeaderboardResponse({
          daily: createLeaderboardPeriod({
            rankings: [],
          }),
        })),
      );

    const pending = store.load();

    store.setCountry('TR');

    await Promise.resolve();

    oldResponse.next(createLeaderboardResponse());
    oldResponse.complete();

    await pending;

    expect(store.country()).toBe('TR');
    expect(store.rankings()).toEqual([]);
  });

  it('hides data after auth generation changes', async () => {
    await store.load();

    auth.clearSession();

    expect(store.response()).toBeNull();
    expect(store.currentUser()).toBeNull();
  });

  it('clears state', async () => {
    await store.load();

    store.clear();

    expect(store.response()).toBeNull();
    expect(store.updatedAt()).toBeNull();
  });

  it('cancels the previous request when country changes', async () => {
    const previous = new Subject<LeaderboardResponse>();

    getLeaderboard
      .mockReturnValueOnce(previous)
      .mockReturnValue(of(createLeaderboardResponse()));

    const pending = store.load();

    expect(previous.observed).toBe(true);

    store.setCountry('TR');

    await pending;

    expect(previous.observed).toBe(false);
    expect(store.country()).toBe('TR');
  });

  it('cancels an active request when cleared', async () => {
    const response = new Subject<LeaderboardResponse>();

    getLeaderboard.mockReturnValue(response);

    const pending = store.load();

    expect(response.observed).toBe(true);

    store.clear();

    await pending;

    expect(response.observed).toBe(false);
    expect(store.response()).toBeNull();
    expect(store.loading()).toBe(false);
    expect(store.error()).toBeNull();
  });

  it('coalesces multiple scheduled refreshes', async () => {
    await store.load();

    vi.useFakeTimers();

    try {
      getLeaderboard.mockClear();

      store.scheduleRefresh();
      store.scheduleRefresh();
      store.scheduleRefresh();

      await vi.advanceTimersByTimeAsync(2000);

      expect(getLeaderboard).toHaveBeenCalledTimes(1);
    } finally {
      vi.useRealTimers();
    }
  });

  it('delays automatic refresh after rate limiting', async () => {
    vi.useFakeTimers();

    try {
      getLeaderboard.mockReturnValue(
        throwError(() => new ApiError('api', 429)),
      );

      await store.load();

      getLeaderboard.mockClear();

      getLeaderboard.mockReturnValue(
        of(createLeaderboardResponse()),
      );

      store.scheduleRefresh();

      await vi.advanceTimersByTimeAsync(14999);

      expect(getLeaderboard).not.toHaveBeenCalled();

      await vi.advanceTimersByTimeAsync(1);

      expect(getLeaderboard).toHaveBeenCalledTimes(1);
    } finally {
      vi.useRealTimers();
    }
  });
});