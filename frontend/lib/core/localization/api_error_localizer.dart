import '../../l10n/generated/app_localizations.dart';
import '../models/api_failure.dart';
import '../models/api_response.dart';

class ApiErrorLocalizer {
  const ApiErrorLocalizer._();

  static String responseMessage(
    AppLocalizations l10n,
    ApiResponse<dynamic> response, {
    String? fallback,
  }) => message(l10n, ApiFailure.fromResponse(response), fallback: fallback);

  static String exceptionMessage(
    AppLocalizations l10n,
    Object error, {
    String? fallback,
  }) => message(l10n, ApiFailure.fromException(error), fallback: fallback);

  static String message(
    AppLocalizations l10n,
    ApiFailure failure, {
    String? fallback,
  }) {
    final code = failure.errorCode?.trim().toUpperCase();

    final localized = switch (code) {
      // Authentication and session

      'AUTHENTICATION_REQUIRED' ||
      'AUTH_REQUIRED' => l10n.apiAuthenticationRequired,

      'INVALID_CREDENTIALS' => l10n.apiInvalidCredentials,

      'INVALID_ACCESS_TOKEN' ||
      'INVALID_AUTHENTICATED_USER' ||
      'INVALID_TOKEN_CLAIMS' ||
      'USER_ID_NOT_FOUND' => l10n.invalidSessionSignInAgain,

      'INVALID_REFRESH_TOKEN' ||
      'REFRESH_TOKEN_REUSE_DETECTED' ||
      'TOKEN_REVOKED' ||
      'AUTH_SESSION_EXPIRED' => l10n.apiSessionExpired,

      'AUTH_SESSION_CHANGED' ||
      'AUTH_PROVIDER_DISPOSED' => l10n.sessionChangedReturnToProfile,

      'AUTH_REFRESH_TEMPORARILY_UNAVAILABLE' => l10n.apiSessionRefreshFailed,

      'AUTH_REQUEST_FAILED' ||
      'AUTH_RESPONSE_FAILED' => l10n.apiAuthenticationFailed,

      'UNAUTHORIZED' => l10n.apiAuthenticationRequired,

      'FORBIDDEN' => l10n.apiForbidden,

      // Account
      'USER_NOT_FOUND' => l10n.userNotFound,

      'INVALID_USERNAME' => l10n.apiInvalidUsername,

      'USERNAME_ALREADY_EXISTS' => l10n.apiUsernameAlreadyExists,

      'EMAIL_ALREADY_EXISTS' => l10n.apiEmailAlreadyExists,

      'INVALID_COUNTRY_CODE' => l10n.apiInvalidCountryCode,

      // Email verification
      'EMAIL_MISMATCH' => l10n.apiEmailMismatch,

      'EMAIL_ALREADY_VERIFIED' => l10n.apiEmailAlreadyVerified,

      'EMAIL_CHANGE_REQUEST_NOT_FOUND' => l10n.apiEmailChangeRequestNotFound,

      'EMAIL_CHANGE_SEND_LIMIT_EXCEEDED' =>
        l10n.apiEmailChangeSendLimitExceeded,

      'EMAIL_UNCHANGED' => l10n.apiEmailUnchanged,

      'EMAIL_VERIFICATION_ATTEMPTS_EXCEEDED' =>
        l10n.apiEmailVerificationAttemptsExceeded,

      'EMAIL_VERIFICATION_CODE_EXPIRED' => l10n.apiEmailVerificationCodeExpired,

      'EMAIL_VERIFICATION_RESEND_COOLDOWN' =>
        l10n.apiEmailVerificationResendCooldown,

      'EMAIL_VERIFICATION_RESEND_LIMIT' => l10n.apiEmailVerificationResendLimit,

      'EMAIL_VERIFICATION_SEND_LIMIT_EXCEEDED' =>
        l10n.apiEmailVerificationSendLimitExceeded,

      'GOOGLE_EMAIL_CHANGE_NOT_ALLOWED' => l10n.apiGoogleEmailChangeNotAllowed,

      'REGISTRATION_EMAIL_RATE_LIMIT_EXCEEDED' =>
        l10n.apiRegistrationEmailRateLimitExceeded,

      'REGISTRATION_TICKET_INVALID_OR_EXPIRED' =>
        l10n.apiRegistrationTicketInvalidOrExpired,

      'EMAIL_VERIFICATION_REQUIRED' => l10n.apiEmailVerificationRequired,

      'EMAIL_VERIFICATION_CODE_INVALID' => l10n.apiVerificationCodeInvalid,

      'EMAIL_DELIVERY_FAILED' ||
      'EMAIL_DELIVERY_NOT_CONFIGURED' => l10n.apiEmailDeliveryFailed,

      'EMAIL_NOT_VERIFIED' => l10n.emailNotVerified,

      // Password
      'PASSWORD_NOT_SET' => l10n.passwordNotSet,

      'PASSWORD_ALREADY_SET' => l10n.passwordAlreadySet,

      'PASSWORD_RESET_CODE_INVALID' => l10n.apiPasswordResetCodeInvalid,

      'INVALID_CURRENT_PASSWORD' => l10n.invalidCurrentPassword,

      'CURRENT_PASSWORD_REQUIRED' => l10n.currentPasswordRequired,

      // Account deletion
      'ACCOUNT_DELETION_PASSWORD_LOCKED' => l10n.accountDeletionPasswordLocked,
      'ACCOUNT_DELETION_CODE_REQUIRED' => l10n.accountDeletionCodeRequired,

      'ACCOUNT_DELETION_CODE_INVALID' => l10n.accountDeletionCodeInvalid,

      'ACCOUNT_DELETION_CODE_COOLDOWN' => l10n.accountDeletionCodeCooldown,

      'ACCOUNT_DELETION_CODE_ATTEMPT_LIMIT' =>
        l10n.accountDeletionCodeAttemptLimit,

      'ACCOUNT_DELETION_NOT_ALLOWED' => l10n.accountDeletionNotAllowed,

      // Google authentication
      'GOOGLE_EMAIL_NOT_VERIFIED' => l10n.apiGoogleEmailNotVerified,

      'GOOGLE_LOGIN_TEMPORARILY_UNAVAILABLE' ||
      'GOOGLE_CLIENT_ID_NOT_CONFIGURED' => l10n.apiGoogleUnavailable,

      'GOOGLE_ACCOUNT_LINK_REQUIRED' => l10n.googleAccountLinkRequired,

      'GOOGLE_EMAIL_MISMATCH' => l10n.apiGoogleEmailMismatch,

      'GOOGLE_ACCOUNT_ALREADY_LINKED' => l10n.apiGoogleAlreadyLinked,

      'GOOGLE_REAUTH_REQUIRED' => l10n.googleReauthenticationRequired,

      'INVALID_GOOGLE_TOKEN' => l10n.apiInvalidGoogleToken,

      'GOOGLE_ACCOUNT_MISMATCH' => l10n.apiGoogleAccountMismatch,

      // Daily puzzle
      'PUZZLE_NOT_FOUND' => l10n.puzzleNotFound,

      'PUZZLE_ALREADY_COMPLETED' => l10n.puzzlePreviouslyCompleted,

      'SESSION_ID_REQUIRED' => l10n.apiPuzzleSessionRequired,

      'SESSION_NOT_FOUND' => l10n.apiPuzzleSessionNotFound,

      'SESSION_NOT_COMPLETED' => l10n.apiPuzzleSessionNotCompleted,

      'INVALID_UCI' || 'INVALID_MOVE' => l10n.apiInvalidMove,

      'INVALID_MOVE_INDEX' => l10n.apiInvalidMoveIndex,

      'CLIENT_ID_REQUIRED' ||
      'CLIENT_ID_TOO_LONG' => l10n.apiInvalidClientIdentity,

      'PUZZLE_MOVES_INVALID' => l10n.apiInvalidPuzzleMoves,

      'ANIMATION_IN_PROGRESS' => l10n.waitForOpponent,

      // Bonus puzzle
      'BONUS_NOT_FOUND' => l10n.apiBonusNotFound,

      'BONUS_ALREADY_COMPLETED' => l10n.bonusAlreadyCompleted,

      'BONUS_ALREADY_SOLVED' => l10n.apiBonusAlreadySolved,

      'BONUS_NOT_STARTED' => l10n.apiBonusNotStarted,

      'BONUS_NOT_SOLVED' => l10n.apiBonusNotSolved,

      'BONUS_TIME_EXPIRED' => l10n.bonusTimeExpired,

      'BONUS_ATTEMPT_NOT_FOUND' => l10n.apiBonusAttemptNotFound,

      // Leaderboard
      'INVALID_LEADERBOARD_PERIOD' => l10n.apiInvalidLeaderboardPeriod,

      'LEADERBOARD_RANGE_TOO_LARGE' => l10n.apiLeaderboardRangeTooLarge,

      // Profile
      'PROFILE_ATTEMPT_NOT_FOUND' => l10n.watchDataNotFound,

      // General API errors
      'BAD_REQUEST' || 'VALIDATION_ERROR' => l10n.invalidSubmittedData,

      'RESOURCE_NOT_FOUND' => l10n.apiResourceNotFound,

      'INTERNAL_SERVER_ERROR' => l10n.apiInternalServerError,

      'RATE_LIMIT_EXCEEDED' => l10n.apiRateLimitExceeded,

      'UNKNOWN_ERROR' => fallback ?? l10n.operationFailedRetry,

      _ => null,
    };

    if (localized != null) {
      return localized;
    }

    final categoryMessage = switch (failure.kind) {
      ApiFailureKind.connection => l10n.serverUnreachable,

      ApiFailureKind.timeout => l10n.apiTimeout,

      ApiFailureKind.cancelled => l10n.apiRequestCancelled,

      ApiFailureKind.authentication => l10n.apiAuthenticationFailed,

      ApiFailureKind.invalidResponse => l10n.apiInvalidResponse,

      ApiFailureKind.api || ApiFailureKind.unknown => null,
    };

    if (categoryMessage != null) {
      return categoryMessage;
    }

    final status = failure.status;

    if (status == 408 || status == 504) {
      return l10n.apiTimeout;
    }

    if (status != null && status >= 500 && status < 600) {
      return l10n.apiInternalServerError;
    }

    return switch (status) {
      400 || 422 => l10n.invalidSubmittedData,
      401 => l10n.apiAuthenticationRequired,
      403 => l10n.apiForbidden,
      404 => l10n.apiResourceNotFound,
      429 => l10n.apiRateLimitExceeded,
      _ => fallback ?? l10n.operationFailedRetry,
    };
  }
}
