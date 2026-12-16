import { signal } from '@angular/core';
import { TestBed } from '@angular/core/testing';
import { of, Subject } from 'rxjs';
import { vi } from 'vitest';

import { RushStore } from './rush-store';
import { RushApi } from './rush-api';
import { ClientId } from './client-id';
import { AuthSessionStore } from './auth-session-store';

describe('RushStore', () => {
  let store: RushStore;

  const generation = signal(1);
  const authenticated = signal(true);
  const userId = signal<number | null>(1);

  const stats = {
    durationSeconds: 180,
    totalGames: 5,
    bestScore: 12,
    totalSolved: 40,
    totalWrongMoves: 3,
    averageScore: 8,
  };

  const api = {
    start: vi.fn(),
    getSession: vi.fn(),
    submitMove: vi.fn(),
    getStats: vi.fn(),
    getLeaderboard: vi.fn(),
    getHistory: vi.fn(),
  };

  beforeEach(() => {
    vi.resetAllMocks();
    sessionStorage.clear();

    generation.set(1);
    authenticated.set(true);
    userId.set(1);

    api.getStats.mockReturnValue(of(stats));

    TestBed.configureTestingModule({
      providers: [
        RushStore,
        { provide: RushApi, useValue: api },
        {
          provide: ClientId,
          useValue: { getClientId: () => 'test-client' },
        },
        {
          provide: AuthSessionStore,
          useValue: {
            generation,
            isAuthenticated: authenticated,
            userId,
          },
        },
      ],
    });

    store = TestBed.inject(RushStore);
  });

  afterEach(() => {
    sessionStorage.clear();
  });

  it('starts without a session', () => {
    expect(store.session()).toBeNull();
    expect(store.puzzle()).toBeNull();
  });

  it('starts with zero score and wrong moves', () => {
    expect(store.score()).toBe(0);
    expect(store.wrongMoves()).toBe(0);
  });

  it('does not expose a deadline without a session', () => {
    expect(store.deadlineUtc()).toBeNull();
  });

  it('does not allow moves without a session', () => {
    expect(store.canMove()).toBe(false);
  });

  it('rejects moves without an active session', async () => {
    expect(await store.submitMove('e2e4')).toBeNull();
    expect(api.submitMove).not.toHaveBeenCalled();
  });

  it('rejects malformed moves', async () => {
    expect(await store.submitMove('invalid')).toBeNull();
    expect(api.submitMove).not.toHaveBeenCalled();
  });

  it('has no pending operation initially', () => {
    expect(store.pending()).toBeNull();
    expect(store.canRetry()).toBe(false);
  });

  it('does not restore a nonexistent operation', async () => {
    expect(await store.restorePendingOperation()).toBeNull();
    expect(api.getSession).not.toHaveBeenCalled();
    expect(api.submitMove).not.toHaveBeenCalled();
  });

  it('does not retry a nonexistent operation', async () => {
    expect(await store.retryPending()).toBeNull();
    expect(api.submitMove).not.toHaveBeenCalled();
  });

  it('loads statistics into its resource', async () => {
    await store.stats.load(() => api.getStats(180));

    expect(api.getStats).toHaveBeenCalledWith(180);
    expect(store.stats.data()).toEqual(stats);
  });

  it('hides previous account statistics after account change', async () => {
    await store.stats.load(() => api.getStats(180));

    expect(store.stats.data()).toEqual(stats);

    generation.set(2);
    userId.set(2);

    expect(store.stats.data()).toBeNull();
  });

  it('does not publish an obsolete account response', async () => {
    const response = new Subject<typeof stats>();

    const pending = store.stats.load(() => response);

    generation.set(2);
    userId.set(2);

    response.next(stats);
    response.complete();

    await pending;

    expect(store.stats.data()).toBeNull();
  });
});
