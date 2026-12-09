import { HttpErrorResponse } from '@angular/common/http';
import { TimeoutError } from 'rxjs';
import {
  ApiResponse,
  isApiResponse,
} from './api-response';

export type ApiErrorKind =
  | 'api'
  | 'connection'
  | 'timeout'
  | 'cancelled'
  | 'authentication'
  | 'invalidResponse'
  | 'unknown';

export class ApiError extends Error {
  constructor(
    readonly kind: ApiErrorKind,
    readonly status: number | null = null,
    readonly errorCode: string | null = null,
    readonly traceId: string | null = null,
    message = 'API request failed.',
    readonly errors: readonly unknown[] = [],
  ) {
    super(message);
    this.name = 'ApiError';
  }

  static fromResponse(
    response: ApiResponse<unknown>,
  ): ApiError {
    const status = response.status ?? null;

    return new ApiError(
      ApiError.resolveKind(status),
      status,
      response.errorCode ?? null,
      response.traceId ?? null,
      response.message ?? 'API request failed.',
      Array.isArray(response.errors)
        ? response.errors
        : [],
    );
  }

  static fromUnknown(error: unknown): ApiError {
    if (error instanceof ApiError) {
      return error;
    }

    if (error instanceof TimeoutError) {
      return new ApiError(
        'timeout',
        null,
        'REQUEST_TIMEOUT',
      );
    }

    if (error instanceof HttpErrorResponse) {
      const body: unknown = error.error;

      if (error.status === 0) {
        return new ApiError(
          'connection',
          0,
          'CONNECTION_ERROR',
        );
      }

      if (error.status >= 200 && error.status < 300) {
        return new ApiError(
          'invalidResponse',
          error.status,
          'INVALID_RESPONSE',
        );
      }

      if (isApiResponse(body)) {
        return new ApiError(
          ApiError.resolveKind(error.status),
          error.status,
          body.errorCode ?? null,
          body.traceId ?? null,
          body.message ?? 'API request failed.',
          Array.isArray(body.errors) ? body.errors : [],
        );
      }

      return new ApiError(
        ApiError.resolveKind(error.status),
        error.status,
      );
    }

    return new ApiError('unknown');
  }

  private static resolveKind(
    status: number | null,
  ): ApiErrorKind {
    if (status === 401) {
      return 'authentication';
    }

    if (status === 408 || status === 504) {
      return 'timeout';
    }

    if (status === 0) {
      return 'connection';
    }

    return 'api';
  }
}