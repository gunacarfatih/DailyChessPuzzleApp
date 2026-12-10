import { inject, Injectable } from '@angular/core';
import {
  HttpClient,
  HttpHeaders,
  HttpParams,
} from '@angular/common/http';

import {
  catchError,
  map,
  Observable,
  throwError,
  timeout,
} from 'rxjs';

import { environment } from '../../../environments/environment';

import {
  ApiResponse,
  isApiResponse,
} from '../models/api-response';

import { ApiError } from '../models/api-error';

export interface ApiRequestOptions {
  readonly params?: HttpParams;
  readonly headers?: HttpHeaders;
}

@Injectable({
  providedIn: 'root',
})
export class Api {
  private readonly http = inject(HttpClient);

  get<T>(
    endpoint: string,
    options: ApiRequestOptions = {},
  ): Observable<ApiResponse<T>> {
    return this.request<T>('GET', endpoint, undefined, options);
  }

  post<T>(
    endpoint: string,
    body: unknown = null,
    options: ApiRequestOptions = {},
  ): Observable<ApiResponse<T>> {
    return this.request<T>('POST', endpoint, body, options);
  }

  put<T>(
    endpoint: string,
    body: unknown,
    options: ApiRequestOptions = {},
  ): Observable<ApiResponse<T>> {
    return this.request<T>('PUT', endpoint, body, options);
  }

  patch<T>(
    endpoint: string,
    body: unknown,
    options: ApiRequestOptions = {},
  ): Observable<ApiResponse<T>> {
    return this.request<T>('PATCH', endpoint, body, options);
  }

  delete<T>(
    endpoint: string,
    body: unknown = null,
    options: ApiRequestOptions = {},
  ): Observable<ApiResponse<T>> {
    return this.request<T>('DELETE', endpoint, body, options);
  }

  getRaw<T>(
    endpoint: string,
    options: ApiRequestOptions = {},
  ): Observable<T> {
    return this.http.get<T>(
      this.buildUrl(endpoint),
      {
        headers: this.buildHeaders(options.headers),
        params: options.params,
      },
    ).pipe(
      timeout(environment.apiTimeoutMs),
      catchError((error: unknown) =>
        throwError(() => ApiError.fromUnknown(error)),
      ),
    );
  }

  private request<T>(
    method: string,
    endpoint: string,
    body: unknown,
    options: ApiRequestOptions,
  ): Observable<ApiResponse<T>> {
    return this.http.request<unknown>(
      method,
      this.buildUrl(endpoint),
      {
        body,
        headers: this.buildHeaders(options.headers),
        params: options.params,
        observe: 'response',
      },
    ).pipe(
      timeout(environment.apiTimeoutMs),

      map((response): ApiResponse<T> => {
        if (response.status === 204) {
          return {
            success: true,
            status: 204,
            data: null,
          };
        }

        if (!isApiResponse(response.body)) {
          throw new ApiError(
            'invalidResponse',
            response.status,
            'INVALID_RESPONSE',
          );
        }

        if (!response.body.success) {
          throw ApiError.fromResponse(response.body);
        }

        return response.body as ApiResponse<T>;
      }),

      catchError((error: unknown) =>
        throwError(() => ApiError.fromUnknown(error)),
      ),
    );
  }

  private buildUrl(endpoint: string): string {
    if (
      !endpoint.startsWith('/') ||
      endpoint.startsWith('//') ||
      endpoint.includes('\\')
    ) {
      throw new Error('Invalid API endpoint.');
    }

    return (
      environment.apiBaseUrl.replace(/\/+$/, '') +
      endpoint
    );
  }

  private buildHeaders(
    headers?: HttpHeaders,
  ): HttpHeaders {
    return (headers ?? new HttpHeaders())
      .set('Accept', 'application/json');
  }
}