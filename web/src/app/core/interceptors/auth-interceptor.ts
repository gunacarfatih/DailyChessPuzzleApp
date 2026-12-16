import { inject } from '@angular/core';

import {
  HttpErrorResponse,
  HttpInterceptorFn,
  HttpResponse,
} from '@angular/common/http';

import {
  catchError,
  switchMap,
  tap,
  throwError,
} from 'rxjs';

import { environment } from '../../../environments/environment';

import { ApiEndpoints } from '../constants/api-endpoints';
import { SKIP_AUTH } from '../constants/auth-context';
import { ApiError } from '../models/api-error';
import { AuthSessionStore } from '../services/auth-session-store';
import { TokenRefresh } from '../services/token-refresh';

const publicEndpoints = new Set<string>([
  ApiEndpoints.auth.login,
  ApiEndpoints.auth.register,
  ApiEndpoints.auth.refresh,
  ApiEndpoints.auth.logout,
  ApiEndpoints.auth.registrationVerify,
  ApiEndpoints.auth.registrationResend,
  ApiEndpoints.auth.legacyVerificationRequest,
  ApiEndpoints.auth.legacyVerificationConfirm,
  ApiEndpoints.auth.passwordResetRequest,
  ApiEndpoints.auth.passwordReset,
  '/api/auth/google',
  '/api/auth/web/google',
]);

const nonReplayableEndpoints = new Set<string>([
  ApiEndpoints.auth.emailChangeRequest,
  ApiEndpoints.auth.emailChangeConfirm,
  ApiEndpoints.auth.setPassword,
  ApiEndpoints.auth.changePassword,
  ApiEndpoints.auth.linkGoogle,
  ApiEndpoints.auth.accountDeleteCode,
  ApiEndpoints.auth.accountDelete,
]);

function resolveEndpoint(url: string): string | null {
  try {
    const base = new URL(
      environment.apiBaseUrl || location.origin,
    );

    const target = new URL(url, location.origin);

    if (
      target.origin !== base.origin ||
      target.username ||
      target.password ||
      !target.pathname.startsWith('/api/')
    ) {
      return null;
    }

    return target.pathname;
  } catch {
    return null;
  }
}

export const authInterceptor: HttpInterceptorFn = (
  request,
  next,
) => {
  const store = inject(AuthSessionStore);
  const refresh = inject(TokenRefresh);

  const endpoint = resolveEndpoint(request.url);

  if (
    endpoint === null ||
    request.context.get(SKIP_AUTH) ||
    publicEndpoints.has(endpoint)
  ) {
    return next(request);
  }

  const generation = store.generation();
  const token = store.accessToken();

  const authenticatedRequest = token
    ? request.clone({
        setHeaders: {
          Authorization: `Bearer ${token}`,
        },
      })
    : request;

  return next(authenticatedRequest).pipe(
    catchError((error: unknown) => {
      store.ensureCurrentGeneration(generation);

      if (
        nonReplayableEndpoints.has(endpoint) ||
        !token ||
        !(error instanceof HttpErrorResponse) ||
        error.status !== 401
      ) {
        return throwError(() => error);
      }

      return refresh.refresh(generation, token).pipe(
        switchMap(newToken => {
          store.ensureCurrentGeneration(generation);

          return next(request.clone({
            setHeaders: {
              Authorization: `Bearer ${newToken}`,
            },
          }));
        }),
      );
    }),

    tap(event => {
      if (event instanceof HttpResponse) {
        store.ensureCurrentGeneration(generation);
      }
    }),

    catchError((error: unknown) => {
      if (
        error instanceof ApiError &&
        error.errorCode === 'AUTH_SESSION_EXPIRED'
      ) {
        return throwError(() => error);
      }

      store.ensureCurrentGeneration(generation);

      return throwError(() => error);
    }),
  );
};