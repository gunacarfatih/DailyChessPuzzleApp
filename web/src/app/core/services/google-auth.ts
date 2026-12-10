import { isAuthResponse } from '../models/auth-response';
import { inject, Injectable } from '@angular/core';
import { defer, map, Observable } from 'rxjs';

import { Api } from './api';
import { AuthSessionStore } from './auth-session-store';
import { ApiError } from '../models/api-error';

import {
  AuthSession,
} from '../models/auth-session';

import {
  GoogleAuthConfig,
} from '../constants/google-auth';

@Injectable({ providedIn: 'root' })
export class GoogleAuth {
  private readonly api = inject(Api);
  private readonly store = inject(AuthSessionStore);

  login(idToken: string): Observable<AuthSession> {
    return defer(() => {
      const generation = this.store.generation();

      if (!idToken.trim()) {
        throw new ApiError(
          'authentication',
          400,
          'INVALID_GOOGLE_TOKEN',
        );
      }

      return this.api.post<unknown>(
        GoogleAuthConfig.endpoint,
        { idToken },
      ).pipe(
        map(response => {
          this.store.ensureCurrentGeneration(generation);

          if (!isAuthResponse(response.data)) {
            throw new ApiError(
              'invalidResponse',
              response.status ?? null,
              'INVALID_AUTH_RESPONSE',
            );
          }

          this.store.startSession(
            response.data,
            generation,
          );

          return response.data;
        }),
      );
    });
  }
}