import { ApiError } from './api-error';

export type OperationFailureDisposition =
  | 'retry'
  | 'recover'
  | 'rejected'
  | 'sessionChanged';

export function classifyOperationFailure(
  error: ApiError,
): OperationFailureDisposition {
  const status = error.status;
  const code = error.errorCode;

  if (
    error.kind === 'authentication'
    || status === 401
    || code === 'AUTH_SESSION_CHANGED'
    || code === 'AUTH_SESSION_EXPIRED'
  ) {
    return 'sessionChanged';
  }

  if (
    error.kind === 'connection'
    || error.kind === 'timeout'
    || error.kind === 'cancelled'
    || status === 408
    || status === 425
    || status === 429
    || (status !== null && status >= 500)
  ) {
    return 'retry';
  }

  if (
    error.kind === 'invalidResponse'
    || error.kind === 'unknown'
    || status === 404
    || status === 409
    || status === 410
    || status === 412
  ) {
    return 'recover';
  }

  if (
    status === 400
    || status === 403
    || status === 405
    || status === 413
    || status === 415
    || status === 422
  ) {
    return 'rejected';
  }

  return 'recover';
}

export function shouldPreservePendingOperation(
  _error: ApiError,
): boolean {
  // An HTTP failure does not prove that an earlier attempt
  // using the same operation ID was never committed.
  return true;
}

export function shouldRetryOperation(
  error: ApiError,
): boolean {
  return classifyOperationFailure(error) === 'retry';
}

export function shouldRecoverOperation(
  error: ApiError,
): boolean {
  return classifyOperationFailure(error) === 'recover';
}
