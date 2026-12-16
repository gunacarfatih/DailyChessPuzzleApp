import { signal } from '@angular/core';
import { TestBed } from '@angular/core/testing';
import { Subject } from 'rxjs';
import { vi } from 'vitest';

import { BattleSignalr } from './battle-signalr';
import { AuthSessionStore } from './auth-session-store';
import { SignalRConnectionFactory } from './signalr-connection-factory';

describe('BattleSignalr', () => {
  let service: BattleSignalr;

  const generation = signal(1);
  const authenticated = signal(false);
  const connected = signal(false);

  const matchId = '12345678-1234-4234-8234-123456789abc';

  let restored: Subject<void>;

  const connect = vi.fn(async () => false);
  const disconnect = vi.fn(async () => undefined);
  const invoke = vi.fn(async () => undefined);
  const unsubscribe = vi.fn();

  beforeEach(() => {
    vi.clearAllMocks();

    generation.set(1);
    authenticated.set(false);
    connected.set(false);

    restored = new Subject<void>();

    TestBed.configureTestingModule({
      providers: [
        BattleSignalr,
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
            get: () => ({
              state: signal({
                phase: 'disconnected',
                error: null,
              }),
              connected,
              restored$: restored.asObservable(),
              connect,
              disconnect,
              invoke,
              on: () => unsubscribe,
            }),
          },
        },
      ],
    });

    service = TestBed.inject(BattleSignalr);
  });

  afterEach(async () => {
    await service.stop();
  });

  it('starts disabled without a match', () => {
    expect(service.enabled()).toBe(false);
    expect(service.matchId()).toBeNull();
    expect(service.joined()).toBe(false);
  });

  it('does not connect guests', async () => {
    await service.start();

    expect(connect).not.toHaveBeenCalled();
    expect(service.joined()).toBe(false);
  });

  it('rejects malformed match identifiers', async () => {
    await expect(
      service.setMatch('invalid'),
    ).rejects.toThrow('INVALID_BATTLE_MATCH_ID');
  });

  it('ignores match selection while disabled', async () => {
    await service.setMatch(matchId);

    expect(service.matchId()).toBeNull();
    expect(invoke).not.toHaveBeenCalled();
  });

  it('ignores match selection for guests', async () => {
    await service.start();
    await service.setMatch(matchId);

    expect(service.matchId()).toBeNull();
    expect(service.joined()).toBe(false);
  });

  it('clears match state when stopped', async () => {
    await service.start();
    await service.stop();

    expect(service.enabled()).toBe(false);
    expect(service.matchId()).toBeNull();
    expect(service.joined()).toBe(false);
    expect(disconnect).toHaveBeenCalled();
  });

  it('ignores restoration events while disabled', () => {
    const received = vi.fn();

    service.restored$.subscribe(received);
    restored.next();

    expect(received).not.toHaveBeenCalled();
  });

  it('ignores restoration events for guests', async () => {
    await service.start();

    const received = vi.fn();

    service.restored$.subscribe(received);
    restored.next();

    expect(received).not.toHaveBeenCalled();
  });
});
