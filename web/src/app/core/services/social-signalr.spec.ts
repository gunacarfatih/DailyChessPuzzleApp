import { signal } from '@angular/core';
import { TestBed } from '@angular/core/testing';
import { Subject } from 'rxjs';
import { vi } from 'vitest';

import { AuthSessionStore } from './auth-session-store';
import { SignalRConnectionFactory } from './signalr-connection-factory';
import { SocialSignalr } from './social-signalr';

import {
  SocialRealtimeEventType,
} from '../models/social-realtime-event';

import { MessagingEventType } from '../models/messaging';

import {
  createSignalRConnectionState,
} from '../models/signalr-state';

describe('SocialSignalr', () => {
  let service: SocialSignalr;

  const generation = signal(1);
  const authenticated = signal(true);
  const connected = signal(true);

  const handlers = new Map<
    string,
    (payload: unknown) => void
  >();

  let restored: Subject<void>;

  const connect = vi.fn(async () => true);
  const disconnect = vi.fn(async () => undefined);
  const invoke = vi.fn(async () => undefined);

  const social = {
    type: SocialRealtimeEventType.FriendsChanged,
    timestampUtc: '2026-12-16T09:00:00Z',
  };

  const messaging = {
    type: MessagingEventType.MessageCreated,
    conversationId: '12345678-1234-4234-8234-123456789abc',
    timestampUtc: '2026-12-16T09:00:00Z',
  };

  beforeEach(() => {
    vi.clearAllMocks();

    generation.set(1);
    authenticated.set(true);
    connected.set(true);

    handlers.clear();
    restored = new Subject<void>();

    const connection = {
      state: signal(createSignalRConnectionState()),
      connected,
      restored$: restored.asObservable(),
      connect,
      disconnect,
      invoke,
      on: (
        event: string,
        handler: (payload: unknown) => void,
      ) => {
        handlers.set(event, handler);

        return () => {
          handlers.delete(event);
        };
      },
    };

    TestBed.configureTestingModule({
      providers: [
        SocialSignalr,
        {
          provide: AuthSessionStore,
          useValue: {
            generation,
            isAuthenticated: authenticated,
          },
        },
        {
          provide: SignalRConnectionFactory,
          useValue: {
            get: () => connection,
          },
        },
      ],
    });

    service = TestBed.inject(SocialSignalr);
  });

  afterEach(async () => {
    await service.stop();
  });

  it('registers both realtime event handlers', () => {
    expect(handlers.has('SocialChanged')).toBe(true);
    expect(handlers.has('MessagingChanged')).toBe(true);
  });

  it('starts the connection for authenticated users', async () => {
    expect(await service.start()).toBe(true);
    expect(connect).toHaveBeenCalled();
  });

  it('does not connect unauthenticated users', async () => {
    authenticated.set(false);

    expect(await service.start()).toBe(false);
    expect(connect).not.toHaveBeenCalled();
  });

  it('ignores events before the service starts', () => {
    const received = vi.fn();

    service.events$.subscribe(received);

    handlers.get('SocialChanged')?.(social);

    expect(received).not.toHaveBeenCalled();
  });

  it('publishes valid social events', async () => {
    await service.start();

    const received = vi.fn();

    service.events$.subscribe(received);

    handlers.get('SocialChanged')?.(social);

    expect(received).toHaveBeenCalledWith(social);
  });

  it('rejects malformed social events', async () => {
    await service.start();

    const received = vi.fn();

    service.events$.subscribe(received);

    handlers.get('SocialChanged')?.({
      ...social, type: 999,
    });

    expect(received).not.toHaveBeenCalled();
  });

  it('publishes valid messaging events', async () => {
    await service.start();

    const received = vi.fn();

    service.messagingEvents$.subscribe(received);

    handlers.get('MessagingChanged')?.(messaging);

    expect(received).toHaveBeenCalledWith(messaging);
  });

  it('rejects malformed messaging events', async () => {
    await service.start();

    const received = vi.fn();

    service.messagingEvents$.subscribe(received);

    handlers.get('MessagingChanged')?.({
      ...messaging,
      conversationId: 'invalid',
    });

    expect(received).not.toHaveBeenCalled();
  });

  it('keeps social and messaging event streams separate', async () => {
    await service.start();

    const socialReceived = vi.fn();
    const messagingReceived = vi.fn();

    service.events$.subscribe(socialReceived);
    service.messagingEvents$.subscribe(messagingReceived);

    handlers.get('MessagingChanged')?.(messaging);

    expect(socialReceived).not.toHaveBeenCalled();
    expect(messagingReceived).toHaveBeenCalledTimes(1);
  });

  it('ignores events after logout', async () => {
    await service.start();

    const received = vi.fn();

    service.events$.subscribe(received);

    authenticated.set(false);

    handlers.get('SocialChanged')?.(social);

    expect(received).not.toHaveBeenCalled();
  });

  it('ignores events after stopping', async () => {
    await service.start();
    await service.stop();

    const received = vi.fn();

    service.events$.subscribe(received);

    handlers.get('SocialChanged')?.(social);

    expect(received).not.toHaveBeenCalled();
    expect(disconnect).toHaveBeenCalled();
  });

  it('publishes connection restoration events', async () => {
    await service.start();

    const received = vi.fn();

    service.restored$.subscribe(received);

    restored.next();

    expect(received).toHaveBeenCalledTimes(1);
  });

  it('sends heartbeat after connection restoration', async () => {
    await service.start();

    restored.next();

    expect(invoke).toHaveBeenCalledWith('Heartbeat');
  });

  it('does not send heartbeat while disconnected', async () => {
    await service.start();

    connected.set(false);

    restored.next();

    expect(invoke).not.toHaveBeenCalled();
  });

  it('ignores restoration events after stopping', async () => {
    await service.start();
    await service.stop();

    const received = vi.fn();

    service.restored$.subscribe(received);

    restored.next();

    expect(received).not.toHaveBeenCalled();
  });

  it('removes handlers and completes streams on destruction', () => {
    const socialComplete = vi.fn();
    const messagingComplete = vi.fn();
    const restoredComplete = vi.fn();

    service.events$.subscribe({
      complete: socialComplete,
    });

    service.messagingEvents$.subscribe({
      complete: messagingComplete,
    });

    service.restored$.subscribe({
      complete: restoredComplete,
    });

    TestBed.resetTestingModule();

    expect(handlers.size).toBe(0);
    expect(socialComplete).toHaveBeenCalledTimes(1);
    expect(messagingComplete).toHaveBeenCalledTimes(1);
    expect(restoredComplete).toHaveBeenCalledTimes(1);
  });
});
