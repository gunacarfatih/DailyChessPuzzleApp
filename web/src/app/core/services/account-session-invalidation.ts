import { inject, Injectable } from '@angular/core';
import {
  catchError,
  defer,
  firstValueFrom,
  map,
  of,
} from 'rxjs';

import {
  AuthOperationContext,
  AuthSessionContext,
} from './auth-session-context';

import { CookieAuthCoordinator } from './cookie-auth-coordinator';
import { CookieAuthTransport } from './cookie-auth-transport';
import { ApiEndpoints } from '../constants/api-endpoints';

@Injectable({ providedIn: 'root' })
export class AccountSessionInvalidation {
  private readonly coordinator = inject(CookieAuthCoordinator);
  private readonly context = inject(AuthSessionContext);
  private readonly transport = inject(CookieAuthTransport);

  invalidate(
    operation: AuthOperationContext,
    commit: () => void,
  ): Promise<void> {
    return firstValueFrom(
      this.coordinator.run(() =>
        defer(() => {
          this.context.ensureCurrent(operation);

          return this.transport.post(
            ApiEndpoints.auth.logout,
            {},
          ).pipe(
            catchError(() => of(null)),
            map(() => {
              this.context.ensureCurrent(operation);
              this.context.notifyInvalidated();
              commit();
            }),
          );
        }),
      ),
    );
  }
}
