import { TestBed } from '@angular/core/testing';
import { of } from 'rxjs';
import { vi } from 'vitest';

import { SignalRTokenProvider } from './signalr-token-provider';
import { AuthSessionStore } from './auth-session-store';
import { TokenRefresh } from './token-refresh';

describe('SignalRTokenProvider', () => {
  let provider: SignalRTokenProvider;
  let generation: number;
  let authenticated: boolean;
  let token: string | null;

  function createToken(validitySeconds: number): string {
    const payload = btoa(JSON.stringify({
      exp: Math.floor(Date.now() / 1000) + validitySeconds,
    }));

    return `header.${payload}.signature`;
  }

  const refresh = vi.fn(
    (_generation: number, _token: string) => of(true),
  );

  beforeEach(() => {
    generation = 1;
    authenticated = true;
    token = createToken(600);

    refresh.mockReset();
    refresh.mockReturnValue(of(true));

    TestBed.configureTestingModule({
      providers: [
        SignalRTokenProvider,
        {
          provide: AuthSessionStore,
          useValue: {
            accessToken: () => token,
            isAuthenticated: () => authenticated,
            ensureCurrentGeneration: (expected: number) => {
              if (expected !== generation) {
                throw new Error('AUTH_SESSION_CHANGED');
              }
            },
          },
        },
        {
          provide: TokenRefresh,
          useValue: { refresh },
        },
      ],
    });

    provider = TestBed.inject(SignalRTokenProvider);
  });

  it('returns a valid token without refreshing', async () => {
    expect(await provider.getToken(1)).toBe(token);
    expect(refresh).not.toHaveBeenCalled();
  });

  it('rejects unauthenticated users', async () => {
    authenticated = false;

    await expect(provider.getToken(1))
      .rejects.toThrow('SIGNALR_AUTH_REQUIRED');
  });

  it('rejects missing token', async () => {
    token = null;

    await expect(provider.getToken(1))
      .rejects.toThrow('SIGNALR_AUTH_REQUIRED');
  });

  it('rejects obsolete account generation', async () => {
    generation = 2;

    await expect(provider.getToken(1))
      .rejects.toThrow('AUTH_SESSION_CHANGED');

    expect(refresh).not.toHaveBeenCalled();
  });

  it('refreshes a token close to expiration', async () => {
    const oldToken = createToken(5);
    const newToken = createToken(600);

    token = oldToken;

    refresh.mockImplementation(() => {
      token = newToken;
      return of(true);
    });

    expect(await provider.getToken(1)).toBe(newToken);

    expect(refresh).toHaveBeenCalledWith(1, oldToken);
  });

  it('rejects failed token refresh', async () => {
    token = createToken(-60);
    refresh.mockReturnValue(of(false));

    await expect(provider.getToken(1))
      .rejects.toThrow('SIGNALR_TOKEN_UNAVAILABLE');
  });

  it('rejects account changes during refresh', async () => {
    token = createToken(-60);

    refresh.mockImplementation(() => {
      generation = 2;
      token = createToken(600);
      return of(true);
    });

    await expect(provider.getToken(1))
      .rejects.toThrow('AUTH_SESSION_CHANGED');
  });

  it('rejects unchanged rejected token', async () => {
    await expect(provider.refreshRejectedToken(1, token!))
      .rejects.toThrow('SIGNALR_TOKEN_UNAVAILABLE');
  });

  it('returns replacement for rejected token', async () => {
    const oldToken = token!;
    const newToken = createToken(900);

    refresh.mockImplementation(() => {
      token = newToken;
      return of(true);
    });

    expect(
      await provider.refreshRejectedToken(1, oldToken),
    ).toBe(newToken);
  });
});
