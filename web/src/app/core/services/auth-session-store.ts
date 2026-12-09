import {
  computed,
  Injectable,
  signal,
} from '@angular/core';

import {
  AuthSession,
  isAuthSession,
} from '../models/auth-session';

import { ApiError } from '../models/api-error';

@Injectable({
  providedIn: 'root',
})
export class AuthSessionStore {

  updateAccountFlags(
    flags: {
      readonly hasPassword?: boolean;
      readonly hasGoogleAccount?: boolean;
    },
    generation: number,
  ): void {
    this.ensureCurrentGeneration(generation);

    const session = this.state();

    if (!session) {
      throw new ApiError(
        'authentication',
        401,
        'AUTHENTICATION_REQUIRED',
      );
    }

    this.state.set(Object.freeze({
      ...session,
      hasPassword: flags.hasPassword ?? session.hasPassword,
      hasGoogleAccount:
        flags.hasGoogleAccount ?? session.hasGoogleAccount,
    }));
  }

  private readonly state = signal<AuthSession | null>(null);

  private readonly generationState = signal(0);

  readonly generation = this.generationState.asReadonly();

  readonly isAuthenticated = computed(
    () => this.state() !== null,
  );

  readonly userId = computed(
    () => this.state()?.userId ?? null,
  );

  readonly username = computed(
    () => this.state()?.username ?? null,
  );

  readonly firstName = computed(
    () => this.state()?.firstName ?? null,
  );

  readonly lastName = computed(
    () => this.state()?.lastName ?? null,
  );

  readonly email = computed(
    () => this.state()?.email ?? null,
  );

  readonly countryCode = computed(
    () => this.state()?.countryCode ?? null,
  );

  readonly emailVerified = computed(
    () => this.state()?.emailVerified ?? false,
  );

  readonly hasPassword = computed(
    () => this.state()?.hasPassword ?? false,
  );

  readonly hasGoogleAccount = computed(
    () => this.state()?.hasGoogleAccount ?? false,
  );

  readonly accessToken = computed(
    () => this.state()?.accessToken ?? null,
  );

  readonly refreshToken = computed(
    () => this.state()?.refreshToken ?? null,
  );

  isCurrentGeneration(generation: number): boolean {
    return this.generation() === generation;
  }

  ensureCurrentGeneration(generation: number): void {
    if (!this.isCurrentGeneration(generation)) {
      throw new ApiError(
        'authentication',
        null,
        'AUTH_SESSION_CHANGED',
      );
    }
  }

  startSession(
    session: AuthSession,
    expectedGeneration = this.generation(),
  ): void {
    this.ensureCurrentGeneration(expectedGeneration);

    if (!isAuthSession(session)) {
      throw new ApiError(
        'invalidResponse',
        null,
        'INVALID_AUTH_RESPONSE',
      );
    }

    this.generationState.update(value => value + 1);
    this.state.set(Object.freeze({ ...session }));
  }

  updateSession(
    session: AuthSession,
    expectedGeneration: number,
  ): void {
    this.ensureCurrentGeneration(expectedGeneration);

    if (!isAuthSession(session)) {
      throw new ApiError(
        'invalidResponse',
        null,
        'INVALID_AUTH_RESPONSE',
      );
    }

    if (this.userId() !== session.userId) {
      this.clearSession(expectedGeneration);

      throw new ApiError(
        'authentication',
        401,
        'AUTH_SESSION_EXPIRED',
      );
    }

    this.state.set(Object.freeze({ ...session }));
  }

  clearSession(
    expectedGeneration = this.generation(),
  ): boolean {
    if (!this.isCurrentGeneration(expectedGeneration)) {
      return false;
    }

    this.generationState.update(value => value + 1);
    this.state.set(null);

    return true;
  }
}