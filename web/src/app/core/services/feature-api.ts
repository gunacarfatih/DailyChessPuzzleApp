import { HttpParams } from '@angular/common/http';
import { Injectable, inject } from '@angular/core';
import { Observable, defer, map } from 'rxjs';

import { Api, ApiRequestOptions } from './api';
import { AuthSessionStore } from './auth-session-store';
import { ApiError } from '../models/api-error';
import { ApiResponse } from '../models/api-response';

export type FeatureQueryValue =
  | string
  | number
  | boolean
  | null
  | undefined;

export type FeatureQuery = Readonly<
  Record<string, FeatureQueryValue>
>;

export type FeatureResponseValidator<T> =
  (value: unknown) => value is T;

export interface FeatureRequestOptions {
  readonly allowAnonymous?: boolean;
}

@Injectable({ providedIn: 'root' })
export class FeatureApi {
  private readonly api = inject(Api);
  private readonly auth = inject(AuthSessionStore);

  get<T>(
    endpoint: string,
    validate: FeatureResponseValidator<T>,
    query: FeatureQuery = {},
    options: FeatureRequestOptions = {},
  ): Observable<T> {
    return this.execute(
      () => this.api.get<unknown>(
        endpoint,
        this.options(query),
      ),
      validate,
      options,
    );
  }

  post<T>(
    endpoint: string,
    body: unknown,
    validate: FeatureResponseValidator<T>,
    query: FeatureQuery = {},
    options: FeatureRequestOptions = {},
  ): Observable<T> {
    return this.execute(
      () => this.api.post<unknown>(
        endpoint,
        body,
        this.options(query),
      ),
      validate,
      options,
    );
  }

  put<T>(
    endpoint: string,
    body: unknown,
    validate: FeatureResponseValidator<T>,
    query: FeatureQuery = {},
    options: FeatureRequestOptions = {},
  ): Observable<T> {
    return this.execute(
      () => this.api.put<unknown>(
        endpoint,
        body,
        this.options(query),
      ),
      validate,
      options,
    );
  }

  patch<T>(
    endpoint: string,
    body: unknown,
    validate: FeatureResponseValidator<T>,
    query: FeatureQuery = {},
    options: FeatureRequestOptions = {},
  ): Observable<T> {
    return this.execute(
      () => this.api.patch<unknown>(
        endpoint,
        body,
        this.options(query),
      ),
      validate,
      options,
    );
  }

  delete<T>(
    endpoint: string,
    body: unknown,
    validate: FeatureResponseValidator<T>,
    query: FeatureQuery = {},
    options: FeatureRequestOptions = {},
  ): Observable<T> {
    return this.execute(
      () => this.api.delete<unknown>(
        endpoint,
        body,
        this.options(query),
      ),
      validate,
      options,
    );
  }

  private execute<T>(
    request: () => Observable<ApiResponse<unknown>>,
    validate: FeatureResponseValidator<T>,
    options: FeatureRequestOptions,
  ): Observable<T> {
    return defer(() => {
      if (
        !options.allowAnonymous &&
        !this.auth.isAuthenticated()
      ) {
        throw new ApiError(
          'authentication',
          401,
          'AUTHENTICATION_REQUIRED',
        );
      }

      const generation = this.auth.generation();

      return request().pipe(
        map(response => {
          this.auth.ensureCurrentGeneration(generation);

          if (
            !response.success ||
            !validate(response.data)
          ) {
            throw new ApiError(
              'invalidResponse',
              response.status ?? null,
              'INVALID_RESPONSE',
            );
          }

          return response.data;
        }),
      );
    });
  }

  private options(
    query: FeatureQuery,
  ): ApiRequestOptions {
    let params = new HttpParams();

    for (const [key, value] of Object.entries(query)) {
      if (value === null || value === undefined) {
        continue;
      }

      if (
        typeof value === 'number' &&
        !Number.isFinite(value)
      ) {
        throw new ApiError(
          'api',
          400,
          'INVALID_QUERY_PARAMETER',
        );
      }

      params = params.set(key, String(value));
    }

    return { params };
  }
}
