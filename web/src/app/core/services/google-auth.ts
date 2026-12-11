import { inject, Injectable } from '@angular/core';
import { defer, Observable } from 'rxjs';

import { AuthSessionStore } from './auth-session-store';
import { AuthSessionContext } from './auth-session-context';
import { CookieAuthTransport } from './cookie-auth-transport';

import { ApiError } from '../models/api-error';
import { AuthSession } from '../models/auth-session';
import { isAuthResponse } from '../models/auth-response';
import { GoogleAuthConfig } from '../constants/google-auth';

@Injectable({ providedIn: 'root' })
export class GoogleAuth {
  private readonly store = inject(AuthSessionStore);
  private readonly sessionContext = inject(AuthSessionContext);
  private readonly transport = inject(CookieAuthTransport);

  login(idToken: string): Observable<AuthSession> {
    return defer(() => {
      if (!idToken.trim()) {
        throw new ApiError(
          'authentication',
          400,
          'INVALID_GOOGLE_TOKEN',
        );
      }

      const context = this.sessionContext.capture();

      return this.transport.authenticateAndCommit(
        GoogleAuthConfig.endpoint,
        { idToken },
        () => this.sessionContext.ensureCurrent(context),
        response => {
          this.sessionContext.ensureCurrent(context);

          if (!isAuthResponse(response.data)) {
            throw new ApiError(
              'invalidResponse',
              response.status ?? null,
              'INVALID_AUTH_RESPONSE',
            );
          }

          this.sessionContext.notifyChanged();

          this.store.startSession(
            response.data,
            context.generation,
          );

          return response.data;
        },
      );
    });
  }
}