import { inject, Injectable } from '@angular/core';

import {
  HttpBackend,
  HttpClient,
  HttpResponse,
} from '@angular/common/http';

import {
  catchError,
  defer,
  map,
  Observable,
  throwError,
  timeout,
} from 'rxjs';

import { environment } from '../../../environments/environment';
import { ApiError } from '../models/api-error';
import {
  ApiResponse,
  isApiResponse,
} from '../models/api-response';

import { CookieAuthCoordinator } from './cookie-auth-coordinator';

@Injectable({ providedIn: 'root' })
export class CookieAuthTransport {
  private readonly coordinator = inject(CookieAuthCoordinator);

  private readonly http = new HttpClient(
    inject(HttpBackend),
  );

  execute<T>(
    operation: () => Observable<T>,
  ): Observable<T> {
    return this.coordinator.run(operation);
  }

  post(
    endpoint: string,
    body: unknown = {},
  ): Observable<HttpResponse<unknown>> {
    return this.http.post<unknown>(
      environment.apiBaseUrl.replace(/\/$/, '') + endpoint,
      body,
      {
        withCredentials: true,
        headers: {
          Accept: 'application/json',
          'X-Checkrix-CSRF': '1',
        },
        observe: 'response',
      },
    ).pipe(
      timeout(environment.apiTimeoutMs),
      catchError(error =>
        throwError(() => ApiError.fromUnknown(error)),
      ),
    );
  }

  authenticate(
    endpoint: string,
    body: unknown,
  ): Observable<ApiResponse<unknown>> {
    return this.post(endpoint, body).pipe(
      map(response => {
        if (
          response.status !== 200 ||
          !isApiResponse(response.body) ||
          !response.body.success
        ) {
          throw new ApiError(
            'invalidResponse',
            response.status,
            'INVALID_AUTH_RESPONSE',
          );
        }

        return response.body;
      }),
    );
  }

  authenticateAndCommit<T>(
    endpoint: string,
    body: unknown,
    validate: () => void,
    commit: (response: ApiResponse<unknown>) => T,
  ): Observable<T> {
    return this.execute(() =>
      defer(() => {
        validate();

        return this.authenticate(endpoint, body).pipe(
          map(commit),
        );
      }),
    );
  }
}