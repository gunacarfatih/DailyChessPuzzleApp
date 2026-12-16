import { signal } from '@angular/core';
import { TestBed } from '@angular/core/testing';
import { vi } from 'vitest';

import { AuthSessionStore } from './auth-session-store';
import { SignalRTokenProvider } from './signalr-token-provider';

import {
  ManagedSignalRConnection,
} from './managed-signalr-connection';

describe('ManagedSignalRConnection', () => {
  let connection: ManagedSignalRConnection;

  const generation = signal(1);
  const authenticated = signal(false);

  const tokens = {
    getToken: vi.fn(),
    refreshRejectedToken: vi.fn(),
  };

  beforeEach(() => {
    vi.resetAllMocks();

    generation.set(1);
    authenticated.set(false);

    TestBed.configureTestingModule({
      providers: [
        {
          provide: AuthSessionStore,
          useValue: {
            generation,
            isAuthenticated: authenticated,
          },
        },
        {
          provide: SignalRTokenProvider,
          useValue: tokens,
        },
      ],
    });

    connection = TestBed.runInInjectionContext(() =>
      new ManagedSignalRConnection({
        endpoint: '/hubs/social',
        authenticated: true,
      }),
    );
  });

  it('starts disconnected', () => {
    expect(connection.state()).toEqual({
      phase: 'disconnected',
      error: null,
    });

    expect(connection.connected()).toBe(false);
  });

  it('rejects unauthenticated connection attempts', async () => {
    expect(await connection.connect()).toBe(false);

    expect(tokens.getToken).not.toHaveBeenCalled();
    expect(connection.connected()).toBe(false);
  });

  it('rejects repeated guest connection attempts', async () => {
    expect(await Promise.all([
      connection.connect(),
      connection.connect(),
      connection.connect(),
    ])).toEqual([false, false, false]);

    expect(tokens.getToken).not.toHaveBeenCalled();
  });

  it('rejects invocation without a connection', async () => {
    await expect(
      connection.invoke('Heartbeat'),
    ).rejects.toThrow('SIGNALR_NOT_CONNECTED');
  });

  it('rejects empty event names', () => {
    expect(() =>
      connection.on('', vi.fn()),
    ).toThrow('SIGNALR_EVENT_REQUIRED');
  });

  it('rejects whitespace event names', () => {
    expect(() =>
      connection.on('   ', vi.fn()),
    ).toThrow('SIGNALR_EVENT_REQUIRED');
  });

  it('supports registering and removing handlers', () => {
    const unsubscribe = connection.on(
      'SocialChanged',
      vi.fn(),
    );

    expect(typeof unsubscribe).toBe('function');
    expect(() => unsubscribe()).not.toThrow();
    expect(() => unsubscribe()).not.toThrow();
  });

  it('supports multiple handlers for one event', () => {
    const first = connection.on('SocialChanged', vi.fn());
    const second = connection.on('socialchanged', vi.fn());

    expect(() => first()).not.toThrow();
    expect(() => second()).not.toThrow();
  });

  it('allows disconnect before connecting', async () => {
    await connection.disconnect();

    expect(connection.state()).toEqual({
      phase: 'disconnected',
      error: null,
    });
  });

  it('supports repeated disconnect requests', async () => {
    await Promise.all([
      connection.disconnect(),
      connection.disconnect(),
    ]);

    expect(connection.connected()).toBe(false);
  });

  it('exposes disconnected state after account change', () => {
    generation.set(2);

    expect(connection.state().phase).toBe('disconnected');
    expect(connection.connected()).toBe(false);
  });

  it('completes restored events on destruction', () => {
    const complete = vi.fn();

    connection.restored$.subscribe({ complete });

    TestBed.resetTestingModule();

    expect(complete).toHaveBeenCalledTimes(1);
  });

  it('rejects connection attempts after destruction', async () => {
    TestBed.resetTestingModule();

    authenticated.set(true);

    expect(await connection.connect()).toBe(false);
    expect(tokens.getToken).not.toHaveBeenCalled();
  });
});
