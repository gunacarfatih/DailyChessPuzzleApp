import { inject, Injectable } from '@angular/core';

import {
  HttpBackend,
  HttpClient,
  HttpErrorResponse,
} from '@angular/common/http';

import {
  catchError,
  defer,
  map,
  Observable,
  of,
  throwError,
  timeout,
} from 'rxjs';

import { environment } from '../../../environments/environment';

import { ApiEndpoints } from '../constants/api-endpoints';
import { ApiError } from '../models/api-error';
import { AuthSessionStore } from './auth-session-store';

@Injectable({
  providedIn: 'root',
})
export class SessionLogout {
  private readonly store = inject(AuthSessionStore);

  private readonly http = new HttpClient(
    inject(HttpBackend),
  );

  logout(): Observable<void> {
    return defer(() => {
      const generation = this.store.generation();
      const refreshToken = this.store.refreshToken();

      // Invalidate the local session before network I/O.
      this.store.clearSession(generation);

      if (!refreshToken) {
        return of(undefined);
      }

      return this.http.post(
        environment.apiBaseUrl +
          ApiEndpoints.auth.logout,
        { refreshToken },
      ).pipe(
        timeout(environment.apiTimeoutMs),

        map(() => undefined),

        catchError((error: unknown) => {
          if (
            error instanceof HttpErrorResponse &&
            error.status === 401
          ) {
            return of(undefined);
          }

          return throwError(
            () => ApiError.fromUnknown(error),
          );
        }),
      );
    });
  }
}