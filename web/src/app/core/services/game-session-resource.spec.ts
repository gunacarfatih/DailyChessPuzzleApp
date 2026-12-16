import { signal } from '@angular/core';
import { TestBed } from '@angular/core/testing';
import { of, Subject } from 'rxjs';
import { vi } from 'vitest';

import { AuthSessionStore } from './auth-session-store';
import { ClientId } from './client-id';
import { FeatureStoreScope } from './feature-store-scope';
import { GameSessionResource } from './game-session-resource';
import { PendingOperationStorage } from './pending-operation-storage';

import type {
  VersionedGameSession,
  VersionedGameOperation,
} from '../models/game-session-state';

describe('GameSessionResource', () => {
  type Session = VersionedGameSession;
  type Operation = VersionedGameOperation;

  const sessionId =
    '12345678-1234-4234-8234-123456789abc';

  const otherSessionId =
    '42345678-1234-4234-8234-123456789abc';

  const operationId =
    '22345678-1234-4234-8234-123456789abc';

  const generation = signal(1);
  const authenticated = signal(true);
  const userId = signal<number | null>(1);

  const session: Session = {
    sessionId,
    version: 1,
  };

  const operation: Operation = {
    operationId,
    version: 1,
    puzzleId: 1,
  };

  const validate = (value: unknown): value is Operation =>
    typeof value === 'object' &&
    value !== null &&
    'operationId' in value &&
    typeof value.operationId === 'string' &&
    'version' in value &&
    typeof value.version === 'number' &&
    'puzzleId' in value &&
    typeof value.puzzleId === 'number';

  let resource: GameSessionResource<Session, Operation>;

  function createResource() {
    return TestBed.runInInjectionContext(() =>
      new GameSessionResource<Session, Operation>(
        new FeatureStoreScope(),
        'test-session',
        'rush',
        validate,
      ),
    );
  }

  beforeEach(() => {
    sessionStorage.clear();

    generation.set(1);
    authenticated.set(true);
    userId.set(1);

    TestBed.configureTestingModule({
      providers: [
        {
          provide: AuthSessionStore,
          useValue: {
            generation,
            isAuthenticated: authenticated,
            userId,
          },
        },
        {
          provide: ClientId,
          useValue: {
            getClientId: () => 'test-client',
          },
        },
      ],
    });

    resource = createResource();
  });

  afterEach(() => {
    vi.restoreAllMocks();
    sessionStorage.clear();
  });

  it('starts without a session or pending operation', () => {
    expect(resource.session()).toBeNull();
    expect(resource.pending()).toBeNull();
    expect(resource.busy()).toBe(false);
    expect(resource.canRetry()).toBe(false);
  });

  it('loads a newly started session', async () => {
    expect(await resource.start(
      () => of(session),
    )).toEqual(session);

    expect(resource.session()).toEqual(session);
    expect(resource.busy()).toBe(false);
  });

  it('prevents concurrent session starts', async () => {
    const response = new Subject<Session>();

    const first = resource.start(() => response);

    const duplicate = vi.fn(() => of(session));

    expect(resource.busy()).toBe(true);

    expect(await resource.start(duplicate)).toBeNull();
    expect(duplicate).not.toHaveBeenCalled();

    response.next(session);
    response.complete();

    await first;

    expect(resource.busy()).toBe(false);
  });

  it('rejects submission without an active session', async () => {
    const request = vi.fn(() => of(session));

    expect(await resource.submit(
      operation, request,
    )).toBeNull();

    expect(request).not.toHaveBeenCalled();
  });

  it('rejects stale operation versions', async () => {
    await resource.start(() => of(session));

    const request = vi.fn(() => of(session));

    expect(await resource.submit(
      { ...operation, version: 0 },
      request,
    )).toBeNull();

    expect(request).not.toHaveBeenCalled();
  });

  it('submits operations with the active session identifier', async () => {
    await resource.start(() => of(session));

    const updated = { ...session, version: 2 };
    const request = vi.fn(() => of(updated));

    expect(await resource.submit(
      operation, request,
    )).toEqual(updated);

    expect(request).toHaveBeenCalledWith(
      sessionId,
      operation,
    );

    expect(resource.session()).toEqual(updated);
  });

  it('persists pending operations before completion', async () => {
    await resource.start(() => of(session));

    const response = new Subject<Session>();

    const pending = resource.submit(
      operation,
      () => response,
    );

    const storage = new PendingOperationStorage(
      'rush',
      validate,
    );

    expect(storage.load('user:1:test-client'))
      .toMatchObject({
        resourceId: sessionId,
        operationId,
        payload: operation,
      });

    response.next({ ...session, version: 2 });
    response.complete();

    await pending;
  });

  it('prevents duplicate submissions while busy', async () => {
    await resource.start(() => of(session));

    const response = new Subject<Session>();

    const pending = resource.submit(
      operation,
      () => response,
    );

    const duplicate = vi.fn(() => of(session));

    expect(await resource.submit(
      operation, duplicate,
    )).toBeNull();

    expect(duplicate).not.toHaveBeenCalled();

    response.next({ ...session, version: 2 });
    response.complete();

    await pending;
  });

  it('prevents reset during an active request', async () => {
    const response = new Subject<Session>();

    const pending = resource.start(() => response);

    expect(resource.reset()).toBe(false);

    response.next(session);
    response.complete();

    await pending;
  });

  it('recovers an existing session', async () => {
    expect(await resource.recover(
      sessionId,
      () => of(session),
    )).toEqual(session);

    expect(resource.session()).toEqual(session);
  });

  it('rejects recovery responses for another session', async () => {
    expect(await resource.recover(
      sessionId,
      () => of({
        ...session,
        sessionId: otherSessionId,
      }),
    )).toBeNull();

    expect(resource.session()).toBeNull();
    expect(resource.error()).not.toBeNull();
  });

  it('does not retry without a pending operation', async () => {
    const request = vi.fn(() => of(session));

    expect(await resource.retry(request)).toBeNull();
    expect(request).not.toHaveBeenCalled();
  });

  it('restores pending operations from browser storage', () => {
    const storage = new PendingOperationStorage(
      'rush',
      validate,
    );

    storage.save(
      'user:1:test-client',
      sessionId,
      operationId,
      operation,
    );

    const replacement = createResource();

    expect(replacement.pendingSessionId()).toBe(sessionId);

    expect(replacement.pending()?.request)
      .toEqual(operation);
  });

  it('does not restore another account pending operation', () => {
    const storage = new PendingOperationStorage(
      'rush',
      validate,
    );

    storage.save(
      'user:2:test-client',
      sessionId,
      operationId,
      operation,
    );

    expect(resource.pendingSessionId()).toBeNull();
  });

  it('prevents recovery of an unrelated pending session', async () => {
    const storage = new PendingOperationStorage(
      'rush',
      validate,
    );

    storage.save(
      'user:1:test-client',
      sessionId,
      operationId,
      operation,
    );

    const request = vi.fn(() => of(session));

    expect(await resource.recover(
      otherSessionId,
      request,
    )).toBeNull();

    expect(request).not.toHaveBeenCalled();
  });

  it('hides session state after account changes', async () => {
    await resource.start(() => of(session));

    generation.set(2);
    userId.set(2);

    expect(resource.session()).toBeNull();
    expect(resource.pending()).toBeNull();
  });

  it('discards delayed responses from previous accounts', async () => {
    const response = new Subject<Session>();

    const pending = resource.start(() => response);

    generation.set(2);
    userId.set(2);

    response.next(session);
    response.complete();

    expect(await pending).toBeNull();
    expect(resource.session()).toBeNull();
  });

  it('clears completed session state on reset', async () => {
    await resource.start(() => of(session));

    expect(resource.reset()).toBe(true);
    expect(resource.session()).toBeNull();
    expect(resource.pending()).toBeNull();
  });
});
