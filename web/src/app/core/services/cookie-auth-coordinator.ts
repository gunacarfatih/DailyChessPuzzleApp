import { Injectable } from '@angular/core';

import {
  defer,
  firstValueFrom,
  from,
  Observable,
  throwError,
} from 'rxjs';

import { ApiError } from '../models/api-error';

@Injectable({ providedIn: 'root' })
export class CookieAuthCoordinator {
  run<T>(operation: () => Observable<T>): Observable<T> {
    return defer(() => {
      if (
        typeof navigator === 'undefined' ||
        !navigator.locks
      ) {
        return throwError(() => new ApiError(
          'authentication',
          null,
          'AUTH_COOKIE_COORDINATION_UNAVAILABLE',
        ));
      }

      return from(navigator.locks.request(
        'checkrix-cookie-auth',
        () => firstValueFrom(operation()),
      ));
    });
  }
}
