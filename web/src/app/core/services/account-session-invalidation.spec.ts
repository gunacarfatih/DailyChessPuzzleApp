import { vi } from 'vitest';
import { of, throwError, Subject } from 'rxjs';
import { CookieAuthTransport } from './cookie-auth-transport';
import { ApiEndpoints } from '../constants/api-endpoints';

import { TestBed } from '@angular/core/testing';

import { AccountSessionInvalidation } from './account-session-invalidation';
import { AuthSessionContext } from './auth-session-context';
import { AuthSessionStore } from './auth-session-store';
import { AuthSessionChannel } from './auth-session-channel';

import {
  cookieAuthCoordinatorTestProvider,
} from '../testing/cookie-auth-coordinator-fixture';

describe('AccountSessionInvalidation', () => {
  const key = 'checkrix-auth-revision';

  let store: AuthSessionStore;
  let context: AuthSessionContext;
  let channel: AuthSessionChannel;
  let service: AccountSessionInvalidation;
  const cookiePost = vi.fn();

  beforeEach(() => {
    cookiePost.mockReset();
    cookiePost.mockReturnValue(of(null));
    localStorage.removeItem(key);

    TestBed.configureTestingModule({
      providers: [
        cookieAuthCoordinatorTestProvider,
        {
          provide: CookieAuthTransport,
          useValue: { post: cookiePost },
        },
      ],
    });

    store = TestBed.inject(AuthSessionStore);
    context = TestBed.inject(AuthSessionContext);
    channel = TestBed.inject(AuthSessionChannel);
    service = TestBed.inject(AccountSessionInvalidation);

    store.startSession({
      userId: 1,
      accessToken: 'access-token',
    });
  });

  afterEach(() => {
    TestBed.resetTestingModule();
    localStorage.removeItem(key);
  });

  it('should publish a revision after account mutation', async () => {
    const operation = context.capture();
    const previous = channel.currentRevision();

    await service.invalidate(operation, () => {
      store.clearSession(operation.generation);
    });

    expect(channel.currentRevision()).not.toBe(previous);
    expect(store.isAuthenticated()).toBe(false);
  });

  it('should preserve a newer local session', async () => {
    const operation = context.capture();

    store.startSession({
      userId: 2,
      accessToken: 'new-access-token',
    });

    const previous = channel.currentRevision();

    await expect(
      service.invalidate(operation, () => {
        store.clearSession();
      }),
    ).rejects.toMatchObject({
      errorCode: 'AUTH_SESSION_CHANGED',
    });

    expect(store.userId()).toBe(2);
    expect(channel.currentRevision()).toBe(previous);
  });

  it('should reject an operation from an older revision', async () => {
    const operation = context.capture();

    localStorage.setItem(key, 'new-revision');

    let committed = false;

    await expect(
      service.invalidate(operation, () => {
        committed = true;
      }),
    ).rejects.toMatchObject({
      errorCode: 'AUTH_SESSION_CHANGED',
    });

    expect(committed).toBe(false);
    expect(channel.currentRevision()).toBe('new-revision');
  });

  it('should not store access tokens in the revision', async () => {
    const operation = context.capture();

    await service.invalidate(operation, () => {
      store.clearSession(operation.generation);
    });

    expect(localStorage.getItem(key)).toBeTruthy();

    expect(localStorage.getItem(key))
      .not.toContain('access-token');
  });


  it('should request cookie cleanup after account mutation', async () => {
    const operation = context.capture();

    await service.invalidate(operation, () => {
      store.clearSession(operation.generation);
    });

    expect(cookiePost).toHaveBeenCalledTimes(1);
    expect(cookiePost).toHaveBeenCalledWith(
      ApiEndpoints.auth.logout,
      {},
    );
    expect(store.isAuthenticated()).toBe(false);
  });

  it('should invalidate local session when cookie cleanup fails', async () => {
    cookiePost.mockReturnValue(
      throwError(() => new Error('Network unavailable')),
    );

    const operation = context.capture();
    const previous = channel.currentRevision();

    await service.invalidate(operation, () => {
      store.clearSession(operation.generation);
    });

    expect(store.isAuthenticated()).toBe(false);
    expect(channel.currentRevision()).not.toBe(previous);
  });

  it('should not request cookie cleanup for an obsolete operation', async () => {
    const operation = context.capture();

    store.startSession({
      userId: 2,
      accessToken: 'new-access-token',
    });

    await expect(
      service.invalidate(operation, () => {
        store.clearSession();
      }),
    ).rejects.toMatchObject({
      errorCode: 'AUTH_SESSION_CHANGED',
    });

    expect(cookiePost).not.toHaveBeenCalled();
    expect(store.userId()).toBe(2);
  });

  it('should preserve newer local state during cookie cleanup', async () => {
    const pending = new Subject<unknown>();
    cookiePost.mockReturnValue(pending);

    const operation = context.capture();

    const result = service.invalidate(operation, () => {
      store.clearSession();
    });

    await Promise.resolve();

    expect(cookiePost).toHaveBeenCalledTimes(1);

    store.startSession({
      userId: 2,
      accessToken: 'new-access-token',
    });

    pending.next(null);
    pending.complete();

    await expect(result).rejects.toMatchObject({
      errorCode: 'AUTH_SESSION_CHANGED',
    });

    expect(store.userId()).toBe(2);
    expect(store.isAuthenticated()).toBe(true);
  });
});
