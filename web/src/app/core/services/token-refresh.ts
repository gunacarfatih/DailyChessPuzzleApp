import { inject, Injectable } from '@angular/core';

import {
  HttpBackend,
  HttpClient,
} from '@angular/common/http';

import {
  catchError,
  defer,
  finalize,
  map,
  Observable,
  of,
  shareReplay,
  throwError,
  timeout,
} from 'rxjs';

import { environment } from '../../../environments/environment';

import { ApiEndpoints } from '../constants/api-endpoints';
import { ApiError } from '../models/api-error';
import { isApiResponse } from '../models/api-response';
import { isAuthResponse } from '../models/auth-response';
import { AuthSessionStore } from './auth-session-store';

@Injectable({
  providedIn: 'root',
})
export class TokenRefresh {
  private readonly store = inject(AuthSessionStore);

  // Bypass interceptors to prevent refresh recursion.
  private readonly http = new HttpClient(
    inject(HttpBackend),
  );

  private readonly operations =
    new Map<number, Observable<string>>();

  refresh(
    generation: number,
    rejectedToken: string,
  ): Observable<string> {
    return defer(() => {
      this.store.ensureCurrentGeneration(generation);

      const currentToken = this.store.accessToken();

      // A different request may already have refreshed it.
      if (currentToken && currentToken !== rejectedToken) {
        return of(currentToken);
      }

      const existing = this.operations.get(generation);

      if (existing) {
        return existing;
      }

      const refreshToken = this.store.refreshToken();

      if (!refreshToken) {
        this.store.clearSession(generation);

        return throwError(() => new ApiError(
          'authentication',
          401,
          'AUTH_SESSION_EXPIRED',
        ));
      }

      const operation = this.http.post<unknown>(
        environment.apiBaseUrl +
          ApiEndpoints.auth.refresh,
        { refreshToken },
        {
          headers: {
            Accept: 'application/json',
          },
          observe: 'response',
        },
      ).pipe(
        timeout(environment.apiTimeoutMs),

        map(response => {
          this.store.ensureCurrentGeneration(generation);

          if (
            response.status !== 200 ||
            !isApiResponse(response.body) ||
            !response.body.success ||
            !isAuthResponse(response.body.data)
          ) {
            throw new ApiError(
              'invalidResponse',
              response.status,
              'INVALID_AUTH_RESPONSE',
            );
          }

          const session = response.body.data;

          this.store.updateSession(session, generation);

          return session.accessToken;
        }),

        catchError((error: unknown) => {
          const failure = ApiError.fromUnknown(error);

          if (
            error instanceof ApiError &&
            failure.errorCode === 'AUTH_SESSION_EXPIRED' &&
            !this.store.isCurrentGeneration(generation)
          ) {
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
            this.store.clearSession(generation);

            return throwError(() => new ApiError(
              'authentication',
              401,
              'AUTH_SESSION_EXPIRED',
            ));
          }

          // Preserve the session on transient failures.
          return throwError(() => new ApiError(
            'authentication',
            failure.status,
            'AUTH_REFRESH_TEMPORARILY_UNAVAILABLE',
            failure.traceId,
          ));
        }),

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