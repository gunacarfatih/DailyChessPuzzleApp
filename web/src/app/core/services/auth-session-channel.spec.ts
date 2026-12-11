import { TestBed } from '@angular/core/testing';

import { AuthSessionChannel } from './auth-session-channel';
import { AuthSessionStore } from './auth-session-store';
import { AuthSessionContext } from './auth-session-context';

describe('AuthSessionChannel', () => {
  const key = 'checkrix-auth-revision';

  let store: AuthSessionStore;
  let channel: AuthSessionChannel;
  let listener: BroadcastChannel;

  beforeEach(() => {
    localStorage.removeItem(key);

    TestBed.configureTestingModule({});

    store = TestBed.inject(AuthSessionStore);
    channel = TestBed.inject(AuthSessionChannel);

    listener = new BroadcastChannel('checkrix-auth-session');

    store.startSession({
      userId: 1,
      accessToken: 'access-token',
    });
  });

  afterEach(() => {
    listener.close();
    TestBed.resetTestingModule();
    localStorage.removeItem(key);
  });

  it('should create the channel service', () => {
    expect(channel).toBeTruthy();
  });

  it('should publish invalidation without exposing tokens', async () => {
    const received = new Promise<unknown>(resolve => {
      listener.onmessage = event => resolve(event.data);
    });

    channel.notifySessionInvalidated();

    expect(await received).toEqual({
      type: 'SESSION_INVALIDATED',
    });

    expect(localStorage.getItem(key)).not.toContain('access-token');
  });

  it('should invalidate the session when revision changes', () => {
    localStorage.setItem(key, 'external-revision');

    channel.synchronize();

    expect(store.isAuthenticated()).toBe(false);
  });

  it('should preserve the session when revision is unchanged', () => {
    const generation = store.generation();

    channel.synchronize();
    channel.synchronize();

    expect(store.isAuthenticated()).toBe(true);
    expect(store.generation()).toBe(generation);
  });

  it('should reject a stale operation context', () => {
    const contextService = TestBed.inject(AuthSessionContext);
    const context = contextService.capture();

    localStorage.setItem(key, 'new-revision');

    expect(() =>
      contextService.ensureCurrent(context),
    ).toThrow();

    expect(store.isAuthenticated()).toBe(false);
  });

  it('should reject a stale local generation', () => {
    const contextService = TestBed.inject(AuthSessionContext);
    const context = contextService.capture();

    store.startSession({
      userId: 2,
      accessToken: 'new-access-token',
    });

    expect(() =>
      contextService.ensureCurrent(context),
    ).toThrow();

    expect(store.userId()).toBe(2);
  });

  it('should not invalidate its own published revision', () => {
    channel.notifySessionChanged();

    channel.synchronize();

    expect(store.isAuthenticated()).toBe(true);
  });

  it('should generate a different revision for each mutation', () => {
    channel.notifySessionChanged();

    const first = channel.currentRevision();

    channel.notifySessionInvalidated();

    expect(channel.currentRevision()).not.toBe(first);
  });

  it('should invalidate a session after a storage event', () => {
    localStorage.setItem(key, 'remote-session');

    window.dispatchEvent(new StorageEvent('storage', {
      key,
      newValue: 'remote-session',
    }));

    expect(store.isAuthenticated()).toBe(false);
  });

  it('should ignore delayed notifications for an observed revision', () => {
    channel.notifySessionChanged();

    store.startSession({
      userId: 2,
      accessToken: 'new-access-token',
    });

    window.dispatchEvent(new StorageEvent('storage', {
      key,
      newValue: 'old-revision',
    }));

    expect(store.userId()).toBe(2);
  });
});