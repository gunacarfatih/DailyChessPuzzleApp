import { signal } from '@angular/core';
import { TestBed } from '@angular/core/testing';

import { of, Subject, throwError } from 'rxjs';

import { ProfileStore } from './profile-store';
import { ProfileApi } from './profile-api';
import { AuthSessionStore } from './auth-session-store';
import { ApiError } from '../models/api-error';

import {
  ProfileSummary,
  ProfileHistoryResponse,
  ProfileWatchData,
} from '../models/profile-response';

import {
  createProfileSummary,
  createProfileHistory,
  createProfileHistoryItem,
  createProfileWatch,
} from '../testing/profile-fixture';

describe('ProfileStore', () => {
  let store: ProfileStore;

  const authenticated = signal(true);
  const generation = signal(1);

  const api = {
    getProfile: vi.fn(),
    getHistory: vi.fn(),
    getWatchData: vi.fn(),
  };

  beforeEach(() => {
    authenticated.set(true);
    generation.set(1);

    vi.resetAllMocks();

    api.getProfile.mockReturnValue(
      of(createProfileSummary()),
    );

    api.getHistory.mockReturnValue(
      of(createProfileHistory()),
    );

    api.getWatchData.mockReturnValue(
      of(createProfileWatch()),
    );

    TestBed.configureTestingModule({
      providers: [
        ProfileStore,
        { provide: ProfileApi, useValue: api },
        {
          provide: AuthSessionStore,
          useValue: {
            isAuthenticated: authenticated,
            generation,
          },
        },
      ],
    });

    store = TestBed.inject(ProfileStore);
  });

  it('starts without profile data', () => {
    expect(store.summary()).toBeNull();
    expect(store.history()).toEqual([]);
    expect(store.watch()).toBeNull();
  });

  it('loads profile summary', async () => {
    await store.loadSummary();

    expect(store.summary()?.xp).toBe(150);
    expect(store.summaryLoading()).toBe(false);
  });

  it('does not duplicate an existing summary request', async () => {
    await store.loadSummary();
    await store.loadSummary();

    expect(api.getProfile).toHaveBeenCalledTimes(1);
  });

  it('refreshes existing profile data', async () => {
    await store.loadSummary();

    api.getProfile.mockReturnValue(
      of(createProfileSummary({ xp: 300 })),
    );

    await store.refreshSummary();

    expect(store.summary()?.xp).toBe(300);
  });

  it('calculates achievement progress', async () => {
    await store.loadSummary();

    expect(store.unlockedAchievementCount()).toBe(1);
    expect(store.lockedAchievements()).toHaveLength(1);
    expect(store.achievementProgress()).toBe(0.5);
  });

  it('does not load history with the summary', async () => {
    await store.loadSummary();

    expect(api.getHistory).not.toHaveBeenCalled();
  });

  it('loads the first history page', async () => {
    await store.loadHistory();

    expect(store.history()).toHaveLength(1);
    expect(store.historyPage()).toBe(1);
    expect(store.historyLoaded()).toBe(true);
    expect(store.hasMoreHistory()).toBe(false);
  });

  it('does not reload already loaded history', async () => {
    await store.loadHistory();
    await store.loadHistory();

    expect(api.getHistory).toHaveBeenCalledTimes(1);
  });

  it('appends the next history page', async () => {
    api.getHistory.mockReturnValueOnce(
      of(createProfileHistory({
        total: 21,
        items: Array.from({ length: 20 }, (_, i) =>
          createProfileHistoryItem({ id: i + 1 }),
        ),
      })),
    );

    await store.loadHistory();

    expect(store.hasMoreHistory()).toBe(true);

    api.getHistory.mockReturnValueOnce(
      of(createProfileHistory({
        page: 2,
        total: 21,
        items: [createProfileHistoryItem({ id: 21 })],
      })),
    );

    await store.loadMoreHistory();

    expect(store.history()).toHaveLength(21);
    expect(store.historyPage()).toBe(2);
    expect(store.hasMoreHistory()).toBe(false);
  });

  it('deduplicates overlapping history records', async () => {
    api.getHistory.mockReturnValueOnce(
      of(createProfileHistory({ total: 21 })),
    );

    await store.loadHistory();

    api.getHistory.mockReturnValueOnce(
      of(createProfileHistory({
        page: 2,
        total: 21,
        items: [
          createProfileHistoryItem(),
          createProfileHistoryItem({ id: 2 }),
        ],
      })),
    );

    await store.loadMoreHistory();

    expect(store.history().map(item => item.id)).toEqual([
      1, 2,
    ]);
  });

  it('refreshes history from page one', async () => {
    await store.loadHistory();

    api.getHistory.mockReturnValue(
      of(createProfileHistory({
        total: 0,
        items: [],
      })),
    );

    await store.refreshHistory();

    expect(store.history()).toEqual([]);
    expect(store.historyTotal()).toBe(0);
  });

  it('reports summary errors', async () => {
    api.getProfile.mockReturnValue(
      throwError(() => new ApiError('connection')),
    );

    await store.loadSummary();

    expect(store.summaryError()?.kind).toBe('connection');
    expect(store.summaryLoading()).toBe(false);
  });

  it('preserves summary after refresh failure', async () => {
    await store.loadSummary();

    api.getProfile.mockReturnValue(
      throwError(() => new ApiError('connection')),
    );

    await store.refreshSummary();

    expect(store.summary()?.xp).toBe(150);
    expect(store.summaryError()).not.toBeNull();
  });

  it('retries a failed history request', async () => {
    api.getHistory.mockReturnValueOnce(
      throwError(() => new ApiError('connection')),
    );

    await store.loadHistory();

    expect(store.historyError()).not.toBeNull();

    await store.retryHistory();

    expect(store.historyError()).toBeNull();
    expect(store.historyLoaded()).toBe(true);
  });

  it('loads watch data', async () => {
    await store.loadWatch(1);

    expect(store.watch()?.id).toBe(1);
    expect(store.watchLoading()).toBe(false);
  });

  it('rejects invalid watch IDs without HTTP', async () => {
    await store.loadWatch(0);

    expect(api.getWatchData).not.toHaveBeenCalled();
    expect(store.watchError()?.errorCode).toBe(
      'INVALID_PROFILE_ATTEMPT_ID',
    );
  });

  it('clears watch data', async () => {
    await store.loadWatch(1);

    store.clearWatch();

    expect(store.watch()).toBeNull();
  });

  it('cancels an older watch request', async () => {
    const old = new Subject<ProfileWatchData>();

    api.getWatchData.mockReturnValueOnce(old);

    const pending = store.loadWatch(1);

    expect(old.observed).toBe(true);

    api.getWatchData.mockReturnValueOnce(
      of(createProfileWatch({ id: 2 })),
    );

    await store.loadWatch(2);

    expect(old.observed).toBe(false);

    old.next(createProfileWatch());
    old.complete();

    await pending;

    expect(store.watch()?.id).toBe(2);
  });

  it('hides all data immediately on logout', async () => {
    await store.loadSummary();
    await store.loadHistory();
    await store.loadWatch(1);

    authenticated.set(false);
    generation.update(value => value + 1);

    expect(store.summary()).toBeNull();
    expect(store.history()).toEqual([]);
    expect(store.watch()).toBeNull();
  });

  it('rejects guest requests', async () => {
    authenticated.set(false);

    await store.loadSummary();
    await store.loadHistory();
    await store.loadWatch(1);

    expect(api.getProfile).not.toHaveBeenCalled();
    expect(api.getHistory).not.toHaveBeenCalled();
    expect(api.getWatchData).not.toHaveBeenCalled();
  });

  it('cancels old summary on account change', async () => {
    const old = new Subject<ProfileSummary>();

    api.getProfile.mockReturnValueOnce(old);

    const pending = store.loadSummary();

    generation.update(value => value + 1);

    expect(store.summary()).toBeNull();

    api.getProfile.mockReturnValueOnce(
      of(createProfileSummary({ xp: 999 })),
    );

    await store.loadSummary();

    expect(old.observed).toBe(false);

    old.next(createProfileSummary());
    old.complete();

    await pending;

    expect(store.summary()?.xp).toBe(999);
  });

  it('cancels old history on account change', async () => {
    const old = new Subject<ProfileHistoryResponse>();

    api.getHistory.mockReturnValueOnce(old);

    const pending = store.loadHistory();

    generation.update(value => value + 1);

    api.getHistory.mockReturnValueOnce(
      of(createProfileHistory({
        items: [],
        total: 0,
      })),
    );

    await store.loadHistory();

    expect(old.observed).toBe(false);

    old.next(createProfileHistory());
    old.complete();

    await pending;

    expect(store.history()).toEqual([]);
    expect(store.historyTotal()).toBe(0);
  });

  it('clears all stored data', async () => {
    await store.loadSummary();
    await store.loadHistory();
    await store.loadWatch(1);

    store.clear();

    expect(store.summary()).toBeNull();
    expect(store.history()).toEqual([]);
    expect(store.watch()).toBeNull();
  });
});