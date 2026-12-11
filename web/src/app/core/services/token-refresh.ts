import { inject, Injectable } from '@angular/core';

import {
  catchError,
  defer,
  finalize,
  firstValueFrom,
  map,
  Observable,
  of,
  shareReplay,
  throwError,
} from 'rxjs';

import { ApiEndpoints } from '../constants/api-endpoints';
import { ApiError } from '../models/api-error';
import { isAuthResponse } from '../models/auth-response';

import { AuthSessionStore } from './auth-session-store';
import { AuthSessionContext } from './auth-session-context';
import { CookieAuthTransport } from './cookie-auth-transport';

@Injectable({ providedIn: 'root' })
export class TokenRefresh {
  private readonly store = inject(AuthSessionStore);
  private readonly context = inject(AuthSessionContext);
  private readonly transport = inject(CookieAuthTransport);

  private readonly operations =
    new Map<number, Observable<string>>();

  async restoreSession(): Promise<void> {
    if (this.store.isAuthenticated()) {
      return;
    }

    try {
      await firstValueFrom(
        this.refresh(this.store.generation(), ''),
      );
    } catch (error: unknown) {
      const failure = ApiError.fromUnknown(error);

      if (
        failure.errorCode !== 'AUTH_SESSION_EXPIRED' &&
        failure.errorCode !== 'AUTH_SESSION_CHANGED'
      ) {
        console.warn(
          'Authentication restoration failed:',
          failure.errorCode,
        );
      }
    }
  }

  refresh(
    generation: number,
    rejectedToken: string,
  ): Observable<string> {
    return defer(() => {
      const context = this.context.capture();

      this.store.ensureCurrentGeneration(generation);

      const currentToken = this.store.accessToken();

      if (currentToken && currentToken !== rejectedToken) {
        return of(currentToken);
      }

      const existing = this.operations.get(generation);

      if (existing) {
        return existing;
      }

      const operation = this.transport.execute(() =>
        defer(() => {
          this.context.ensureCurrent(context);

          const latestToken = this.store.accessToken();

          if (latestToken && latestToken !== rejectedToken) {
            return of(latestToken);
          }

          return this.transport.authenticate(
            ApiEndpoints.auth.refresh,
            {},
          ).pipe(
            map(response => {
              this.context.ensureCurrent(context);

              if (!isAuthResponse(response.data)) {
                throw new ApiError(
                  'invalidResponse',
                  response.status ?? null,
                  'INVALID_AUTH_RESPONSE',
                );
              }

              const session = response.data;

              if (this.store.isAuthenticated()) {
                this.store.updateSession(session, generation);
              } else {
                this.store.startSession(session, generation);
              }

              return session.accessToken;
            }),

            catchError((error: unknown) => {
              const failure = ApiError.fromUnknown(error);

              if (failure.errorCode === 'AUTH_SESSION_EXPIRED') {
                if (this.store.isCurrentGeneration(generation)) {
                  this.store.clearSession(generation);
                }

                return throwError(() => failure);
              }

              if (!this.store.isCurrentGeneration(generation)) {
                return throwError(() => new ApiError(
                  'authentication',
                  null,
                  'AUTH_SESSION_CHANGED',
                ));
              }

              if (failure.status === 401) {
                this.context.ensureCurrent(context);
                this.store.clearSession(generation);

                return throwError(() => new ApiError(
                  'authentication',
                  401,
                  'AUTH_SESSION_EXPIRED',
                ));
              }

              if (failure.errorCode === 'AUTH_SESSION_CHANGED') {
                return throwError(() => failure);
              }

              return throwError(() => new ApiError(
                'authentication',
                failure.status,
                'AUTH_REFRESH_TEMPORARILY_UNAVAILABLE',
                failure.traceId,
              ));
            }),
          );
        }),
      ).pipe(
        finalize(() => {
          this.operations.delete(generation);
        }),

        shareReplay({
          bufferSize: 1,
          refCount: false,
        }),
      );

      this.operations.set(generation, operation);

      return operation;
    });
  }
}