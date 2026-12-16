import { signal } from '@angular/core';
import { TestBed } from '@angular/core/testing';
import { vi } from 'vitest';

import { AuthSessionStore } from './auth-session-store';
import { SignalRTokenProvider } from './signalr-token-provider';

import {
  SignalRConnectionFactory,
} from './signalr-connection-factory';

describe('SignalRConnectionFactory', () => {
  let factory: SignalRConnectionFactory;

  beforeEach(() => {
    TestBed.configureTestingModule({
      providers: [
        SignalRConnectionFactory,
        {
          provide: AuthSessionStore,
          useValue: {
            generation: signal(1),
            isAuthenticated: signal(false),
          },
        },
        {
          provide: SignalRTokenProvider,
          useValue: {
            getToken: vi.fn(),
            refreshRejectedToken: vi.fn(),
          },
        },
      ],
    });

    factory = TestBed.inject(SignalRConnectionFactory);
  });

  it('reuses the social connection', () => {
    expect(factory.get('social'))
      .toBe(factory.get('social'));
  });

  it('reuses the battle connection', () => {
    expect(factory.get('battle'))
      .toBe(factory.get('battle'));
  });

  it('isolates social and battle connections', () => {
    expect(factory.get('social'))
      .not.toBe(factory.get('battle'));
  });

  it('disconnects authenticated connections', async () => {
    const social = vi.spyOn(
      factory.get('social'), 'disconnect',
    );

    const battle = vi.spyOn(
      factory.get('battle'), 'disconnect',
    );

    await factory.disconnectAuthenticated();

    expect(social).toHaveBeenCalled();
    expect(battle).toHaveBeenCalled();
  });

  it('disconnects all created connections', async () => {
    const social = vi.spyOn(
      factory.get('social'), 'disconnect',
    );

    const battle = vi.spyOn(
      factory.get('battle'), 'disconnect',
    );

    await factory.disconnectAll();

    expect(social).toHaveBeenCalled();
    expect(battle).toHaveBeenCalled();
  });

  it('handles disconnect without created connections', async () => {
    await expect(factory.disconnectAll())
      .resolves.toBeUndefined();

    await expect(factory.disconnectAuthenticated())
      .resolves.toBeUndefined();
  });
});
