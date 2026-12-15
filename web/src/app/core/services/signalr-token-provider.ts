import { inject, Injectable } from '@angular/core';
import { firstValueFrom } from 'rxjs';

import { AuthSessionStore } from './auth-session-store';
import { TokenRefresh } from './token-refresh';

@Injectable({ providedIn: 'root' })
export class SignalRTokenProvider {
  private readonly auth = inject(AuthSessionStore);
  private readonly refresh = inject(TokenRefresh);

  async getToken(generation: number): Promise<string> {
    this.ensureOwner(generation);

    const token = this.auth.accessToken();

    if (!token) {
      throw new Error('SIGNALR_AUTH_REQUIRED');
    }

    if (!this.requiresRefresh(token)) {
      return token;
    }

    const refreshed = await firstValueFrom(
      this.refresh.refresh(generation, token),
    );

    this.ensureOwner(generation);

    const current = this.auth.accessToken();

    if (
      !refreshed ||
      !current ||
      this.requiresRefresh(current, 0)
    ) {
      throw new Error('SIGNALR_TOKEN_UNAVAILABLE');
    }

    return current;
  }

  async refreshRejectedToken(
    generation: number,
    rejectedToken: string,
  ): Promise<string> {
    this.ensureOwner(generation);

    if (!rejectedToken) {
      throw new Error('SIGNALR_TOKEN_UNAVAILABLE');
    }

    await firstValueFrom(
      this.refresh.refresh(generation, rejectedToken),
    );

    this.ensureOwner(generation);

    const current = this.auth.accessToken();

    if (
      !current ||
      current === rejectedToken ||
      this.requiresRefresh(current, 0)
    ) {
      throw new Error('SIGNALR_TOKEN_UNAVAILABLE');
    }

    return current;
  }

  private ensureOwner(generation: number): void {
    this.auth.ensureCurrentGeneration(generation);

    if (!this.auth.isAuthenticated()) {
      throw new Error('SIGNALR_AUTH_REQUIRED');
    }
  }

  private requiresRefresh(
    token: string,
    minimumValidityMs = 30000,
  ): boolean {
    try {
      const parts = token.split('.');

      if (parts.length !== 3) {
        return true;
      }

      const normalized = parts[1]
        .replace(/-/g, '+')
        .replace(/_/g, '/');

      const padded = normalized.padEnd(
        Math.ceil(normalized.length / 4) * 4,
        '=',
      );

      const payload = JSON.parse(atob(padded)) as {
        exp?: unknown;
      };

      return (
        typeof payload.exp !== 'number' ||
        !Number.isFinite(payload.exp) ||
        payload.exp * 1000 <= Date.now() + minimumValidityMs
      );
    } catch {
      return true;
    }
  }
}
