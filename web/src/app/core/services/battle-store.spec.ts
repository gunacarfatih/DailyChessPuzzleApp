import { signal } from '@angular/core';
import { TestBed } from '@angular/core/testing';
import { vi } from 'vitest';

import { BattleStore } from './battle-store';
import { BattleApi } from './battle-api';
import { ClientId } from './client-id';
import { AuthSessionStore } from './auth-session-store';

describe('BattleStore', () => {
  let store: BattleStore;

  const generation = signal(1);
  const authenticated = signal(false);
  const userId = signal<number | null>(null);

  const api = {
    getActiveMatch: vi.fn(),
    getMatch: vi.fn(),
    getQueue: vi.fn(),
  };

  beforeEach(() => {
    vi.resetAllMocks();
    sessionStorage.clear();

    generation.set(1);
    authenticated.set(false);
    userId.set(null);

    TestBed.configureTestingModule({
      providers: [
        BattleStore,
        { provide: BattleApi, useValue: api },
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

    store = TestBed.inject(BattleStore);
  });

  afterEach(() => {
    sessionStorage.clear();
  });

  it('starts without a match', () => {
    expect(store.session()).toBeNull();
    expect(store.matchId()).toBeNull();
  });

  it('starts without a queue ticket', () => {
    expect(store.ticket()).toBeNull();
    expect(store.queued()).toBe(false);
  });

  it('starts without players or puzzle', () => {
    expect(store.player()).toBeNull();
    expect(store.opponent()).toBeNull();
    expect(store.puzzle()).toBeNull();
  });

  it('starts with zero scores', () => {
    expect(store.score()).toBe(0);
    expect(store.opponentScore()).toBe(0);
  });

  it('prevents guest queue participation', () => {
    expect(store.canJoinQueue()).toBe(false);
  });

  it('prevents actions without an active match', () => {
    expect(store.canReady()).toBe(false);
    expect(store.canMove()).toBe(false);
    expect(store.canSkip()).toBe(false);
    expect(store.canForfeit()).toBe(false);
  });

  it('has no pending operation initially', () => {
    expect(store.pending()).toBeNull();
    expect(store.canRetry()).toBe(false);
  });

  it('does not recover a match for a guest', async () => {
    await store.recoverActiveMatch();

    expect(api.getActiveMatch).not.toHaveBeenCalled();
    expect(store.session()).toBeNull();
  });

  it('starts with empty invitation and history lists', () => {
    expect(store.incomingItems()).toEqual([]);
    expect(store.outgoingItems()).toEqual([]);
    expect(store.historyItems()).toEqual([]);
  });

  it('clears match state on reset', () => {
    store.reset();

    expect(store.session()).toBeNull();
    expect(store.pending()).toBeNull();
    expect(store.ticket()).toBeNull();
  });
});
