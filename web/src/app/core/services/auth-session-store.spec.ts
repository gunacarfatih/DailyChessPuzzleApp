import { TestBed } from '@angular/core/testing';

import { AuthSessionStore } from './auth-session-store';

describe('AuthSessionStore', () => {
  let store: AuthSessionStore;

  const session = {
    userId: 1,
    accessToken: 'access-1',
    refreshToken: 'refresh-1',
  };

  beforeEach(() => {
    TestBed.configureTestingModule({});
    store = TestBed.inject(AuthSessionStore);
  });

  it('should initially be unauthenticated', () => {
    expect(store.isAuthenticated()).toBe(false);
    expect(store.accessToken()).toBeNull();
  });

  it('should start a session', () => {
    store.startSession(session);

    expect(store.isAuthenticated()).toBe(true);
    expect(store.userId()).toBe(1);
    expect(store.accessToken()).toBe('access-1');
  });

  it('should increment generation on login', () => {
    const previous = store.generation();

    store.startSession(session);

    expect(store.generation()).toBe(previous + 1);
  });

  it('should clear the session', () => {
    store.startSession(session);
    store.clearSession();

    expect(store.isAuthenticated()).toBe(false);
    expect(store.refreshToken()).toBeNull();
  });

  it('should reject stale session updates', () => {
    store.startSession(session);

    const generation = store.generation();

    store.clearSession();

    expect(() =>
      store.updateSession(session, generation),
    ).toThrow();

    expect(store.isAuthenticated()).toBe(false);
  });

  it('should not clear a newer session', () => {
    store.startSession(session);

    const previous = store.generation();

    store.startSession({
      ...session,
      userId: 2,
    });

    expect(store.clearSession(previous)).toBe(false);
    expect(store.userId()).toBe(2);
  });

  it('should update tokens without changing generation', () => {
    store.startSession(session);

    const generation = store.generation();

    store.updateSession({
      ...session,
      accessToken: 'access-2',
      refreshToken: 'refresh-2',
    }, generation);

    expect(store.accessToken()).toBe('access-2');
    expect(store.refreshToken()).toBe('refresh-2');
    expect(store.generation()).toBe(generation);
  });

  it('should reject a different refresh user', () => {
    store.startSession(session);

    expect(() =>
      store.updateSession({
        ...session,
        userId: 2,
      }, store.generation()),
    ).toThrow();

    expect(store.isAuthenticated()).toBe(false);
  });

  it('should reject empty tokens', () => {
    expect(() =>
      store.startSession({
        ...session,
        accessToken: '',
      }),
    ).toThrow();
  });
});