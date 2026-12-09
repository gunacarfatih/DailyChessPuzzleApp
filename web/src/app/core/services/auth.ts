import { isAuthResponse } from '../models/auth-response';
import { AccountVerification } from './account-verification';
import { inject, Injectable } from '@angular/core';

import {
  defer,
  map,
  Observable,
} from 'rxjs';

import { Api } from './api';
import { AuthSessionStore } from './auth-session-store';
import { SessionLogout } from './session-logout';

import { ApiEndpoints } from '../constants/api-endpoints';
import { ApiError } from '../models/api-error';

import {
  AuthSession,
} from '../models/auth-session';

import {
  LoginRequest,
  RegisterRequest,
  RegistrationPending,
  RegistrationVerificationRequest,
  isRegistrationPending,
} from '../models/auth-request';

@Injectable({
  providedIn: 'root',
})
export class Auth {
  private readonly accountVerification = inject(AccountVerification);
  private readonly api = inject(Api);
  private readonly store = inject(AuthSessionStore);

  private readonly sessionLogout = inject(SessionLogout);

  readonly isAuthenticated = this.store.isAuthenticated;
  readonly userId = this.store.userId;

  login(request: LoginRequest): Observable<AuthSession> {
    return defer(() => {
      const generation = this.store.generation();

      return this.api.post<unknown>(
        ApiEndpoints.auth.login,
        {
          email: request.email.trim(),
          password: request.password,
        },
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

  register(
    request: RegisterRequest,
  ): Observable<RegistrationPending> {
    return defer(() => {
      const generation = this.store.generation();

      return this.api.post<unknown>(
        ApiEndpoints.auth.register,
        {
          username: request.username.trim(),
          firstName: request.firstName.trim(),
          lastName: request.lastName.trim(),
          email: request.email.trim(),
          password: request.password,
          countryCode: request.countryCode
            ?.trim()
            .toUpperCase() || null,
        },
      ).pipe(
        map(response => {
          this.store.ensureCurrentGeneration(generation);

          if (!isRegistrationPending(response.data)) {
            throw new ApiError(
              'invalidResponse',
              response.status ?? null,
              'INVALID_REGISTRATION_RESPONSE',
            );
          }

          return response.data;
        }),
      );
    });
  }

  verifyRegistration(
    request: RegistrationVerificationRequest,
  ): Observable<void> {
    return this.accountVerification.verifyRegistration(
      request.verificationTicket,
      request.code,
    );
  }

  resendRegistrationVerification(
    verificationTicket: string,
  ): Observable<void> {
    return this.accountVerification.resendRegistration(
      verificationTicket,
    );
  }

  logout(): Observable<void> {
    return this.sessionLogout.logout();
  }
}