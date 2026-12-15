export interface LocalizableFeatureError {
  readonly kind?: string | null;
  readonly status?: number | null;
  readonly errorCode?: string | null;
}

export function featureErrorTranslationKey(
  error: LocalizableFeatureError | null | undefined,
): string {
  if (!error) {
    return 'webFeatureErrorGeneric';
  }

  const code = error.errorCode ?? '';
  const status = error.status ?? 0;

  if (
    error.kind === 'authentication' ||
    status === 401 ||
    code === 'AUTH_SESSION_EXPIRED' ||
    code === 'AUTH_SESSION_CHANGED'
  ) {
    return 'webFeatureErrorAuthentication';
  }

  switch (code) {
    case 'SESSION_VERSION_CONFLICT':
      return 'webFeatureErrorSessionConflict';

    case 'SESSION_EXPIRED':
    case 'BONUS_TIME_EXPIRED':
      return 'webFeatureErrorSessionExpired';

    case 'OPERATION_CONFLICT':
      return 'webFeatureErrorOperationConflict';

    case 'PENDING_OPERATION_CLEAR_FAILED':
      return 'webFeatureErrorPendingOperation';

    case 'RATE_LIMIT_EXCEEDED':
      return 'webFeatureErrorRateLimit';
  }

  switch (error.kind) {
    case 'connection':
      return 'webFeatureErrorConnection';

    case 'timeout':
      return 'webFeatureErrorTimeout';

    case 'invalidResponse':
      return 'webFeatureErrorInvalidResponse';

    case 'cancelled':
      return 'webFeatureErrorCancelled';
  }

  switch (status) {
    case 400:
    case 422:
      return 'webFeatureErrorValidation';

    case 403:
      return 'webFeatureErrorForbidden';

    case 404:
      return 'webFeatureErrorNotFound';

    case 409:
    case 412:
      return 'webFeatureErrorConflict';

    case 410:
      return 'webFeatureErrorSessionExpired';

    case 429:
      return 'webFeatureErrorRateLimit';
  }

  return status >= 500
    ? 'webFeatureErrorServer'
    : 'webFeatureErrorGeneric';
}
