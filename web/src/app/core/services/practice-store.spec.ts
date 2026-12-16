import { signal } from '@angular/core';
import { TestBed } from '@angular/core/testing';
import { of } from 'rxjs';
import { vi } from 'vitest';

import { PracticeStore } from './practice-store';
import { PracticeApi } from './practice-api';
import { ClientId } from './client-id';
import { AuthSessionStore } from './auth-session-store';

import type { PracticeStartRequest } from '../models/practice';

describe('PracticeStore', () => {
  let store: PracticeStore;

  const generation = signal(1);
  const authenticated = signal(true);
  const userId = signal<number | null>(1);

  const api = {
    start: vi.fn(),
    getSession: vi.fn(),
    applyAction: vi.fn(),
    getThemes: vi.fn(),
  };

  beforeEach(() => {
    vi.resetAllMocks();
    sessionStorage.clear();

    generation.set(1);
    authenticated.set(true);
    userId.set(1);

    api.start.mockReturnValue(of(null));
    api.getThemes.mockReturnValue(of(['fork', 'pin']));

    TestBed.configureTestingModule({
      providers: [
        PracticeStore,
        { provide: PracticeApi, useValue: api },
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

    store = TestBed.inject(PracticeStore);
  });

  afterEach(() => {
    sessionStorage.clear();
  });

  function request(themes: string[]): PracticeStartRequest {
    return {
      difficulty: 1 as PracticeStartRequest['difficulty'],
      themes,
    };
  }

  it('starts without an active session', () => {
    expect(store.session()).toBeNull();
    expect(store.puzzle()).toBeNull();
  });

  it('starts with zero counters', () => {
    expect(store.solvedCount()).toBe(0);
    expect(store.perfectCount()).toBe(0);
    expect(store.skippedCount()).toBe(0);
    expect(store.revealedCount()).toBe(0);
  });

  it('does not expose hints without a session', () => {
    expect(store.hintMove()).toBeNull();
    expect(store.solution()).toBeNull();
  });

  it('does not allow actions without a puzzle', () => {
    expect(store.canAct()).toBe(false);
  });

  it('rejects more than ten distinct themes', async () => {
    const themes = Array.from(
      { length: 11 },
      (_, index) => `theme-${index}`,
    );

    expect(await store.start(request(themes))).toBeNull();
    expect(api.start).not.toHaveBeenCalled();
  });

  it('normalizes whitespace and removes duplicate themes', async () => {
    await store.start(request([
      ' fork ',
      'fork',
      '',
      ' ',
      'pin',
    ]));

    expect(api.start).toHaveBeenCalledWith(
      {
        difficulty: 1,
        themes: ['fork', 'pin'],
      },
      'test-client',
    );
  });

  it('allows ten distinct themes to reach the API', async () => {
    const themes = Array.from(
      { length: 10 },
      (_, index) => `theme-${index}`,
    );

    await store.start(request(themes));

    expect(api.start).toHaveBeenCalledWith(
      { difficulty: 1, themes },
      'test-client',
    );
  });

  it('applies the theme limit after removing duplicates', async () => {
    await store.start(request(
      Array.from({ length: 20 }, () => 'fork'),
    ));

    expect(api.start).toHaveBeenCalledWith(
      { difficulty: 1, themes: ['fork'] },
      'test-client',
    );
  });

  it('does not restore nonexistent pending operations', async () => {
    expect(await store.restorePendingOperation()).toBeNull();
    expect(api.getSession).not.toHaveBeenCalled();
  });

  it('loads available themes', async () => {
    await store.themes.load(() => api.getThemes());

    expect(store.themes.data()).toEqual(['fork', 'pin']);
  });

  it('isolates loaded data across account generations', async () => {
    await store.themes.load(() => api.getThemes());

    generation.set(2);
    userId.set(2);

    expect(store.themes.data()).toBeNull();
  });
});
