import { inject, Injectable } from '@angular/core';

import {
  catchError,
  defer,
  map,
  Observable,
  of,
  shareReplay,
  throwError,
} from 'rxjs';

import { ApiEndpoints } from '../constants/api-endpoints';
import { ApiError } from '../models/api-error';

import { AuthSessionStore } from './auth-session-store';
import { AuthSessionContext } from './auth-session-context';
import { CookieAuthTransport } from './cookie-auth-transport';

@Injectable({ providedIn: 'root' })
export class SessionLogout {
  private readonly store = inject(AuthSessionStore);
  private readonly context = inject(AuthSessionContext);
  private readonly transport = inject(CookieAuthTransport);

  logout(): Observable<void> {
    return defer(() => {
      const context = this.context.capture();

      const completeLogout = (): void => {
        if (!this.store.isCurrentGeneration(context.generation)) {
          return;
        }

        this.context.ensureCurrent(context);
        this.store.clearSession(context.generation);
        this.context.notifyInvalidated();
      };

      return this.transport.execute(() =>
        defer(() => {
          this.context.ensureCurrent(context);

          return this.transport.post(
            ApiEndpoints.auth.logout,
            {},
          ).pipe(
            map(() => completeLogout()),

            catchError((error: unknown) => {
              const failure = ApiError.fromUnknown(error);

              if (failure.status === 401) {
                completeLogout();
                return of(undefined);
              }

              return throwError(() => failure);
            }),
          );
        }),
      );
    }).pipe(
      shareReplay({
        bufferSize: 1,
        refCount: false,
      }),
    );
  }
}