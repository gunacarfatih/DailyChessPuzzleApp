import 'package:daily_chess_puzzle/core/localization/api_error_localizer.dart';
import 'package:daily_chess_puzzle/core/models/api_failure.dart';
import 'package:daily_chess_puzzle/l10n/generated/app_localizations.dart';
import 'package:daily_chess_puzzle/l10n/generated/app_localizations_de.dart';
import 'package:daily_chess_puzzle/l10n/generated/app_localizations_en.dart';
import 'package:daily_chess_puzzle/l10n/generated/app_localizations_es.dart';
import 'package:daily_chess_puzzle/l10n/generated/app_localizations_fr.dart';
import 'package:daily_chess_puzzle/l10n/generated/app_localizations_tr.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final localizations = <AppLocalizations>[
    AppLocalizationsTr(),
    AppLocalizationsEn(),
    AppLocalizationsDe(),
    AppLocalizationsEs(),
    AppLocalizationsFr(),
  ];

  test('never exposes backend detail for a known code', () {
    for (final l10n in localizations) {
      final message = ApiErrorLocalizer.message(
        l10n,
        const ApiFailure(
          kind: ApiFailureKind.api,
          errorCode: 'INVALID_CREDENTIALS',
          message: 'backend-internal detail',
        ),
      );

      expect(message, isNot(contains('backend-internal detail')));
      expect(message, isNotEmpty);
    }
  });

  test('unknown codes and statuses use a localized safe default', () {
    for (final l10n in localizations) {
      final message = ApiErrorLocalizer.message(
        l10n,
        const ApiFailure(
          kind: ApiFailureKind.api,
          errorCode: 'FUTURE_SERVER_CODE',
          status: 409,
          message: 'raw secret detail',
        ),
      );

      expect(message, isNot(contains('raw secret detail')));
      expect(message, isNotEmpty);
    }
  });

  test('Mandatory verification errors are localized in all languages', () {
    for (final l10n in localizations) {
      final expected = <String, String>{
        'EMAIL_ALREADY_VERIFIED': l10n.apiEmailAlreadyVerified,
        'EMAIL_CHANGE_REQUEST_NOT_FOUND': l10n.apiEmailChangeRequestNotFound,
        'EMAIL_CHANGE_SEND_LIMIT_EXCEEDED':
            l10n.apiEmailChangeSendLimitExceeded,
        'EMAIL_UNCHANGED': l10n.apiEmailUnchanged,
        'EMAIL_VERIFICATION_ATTEMPTS_EXCEEDED':
            l10n.apiEmailVerificationAttemptsExceeded,
        'EMAIL_VERIFICATION_CODE_EXPIRED': l10n.apiEmailVerificationCodeExpired,
        'EMAIL_VERIFICATION_RESEND_COOLDOWN':
            l10n.apiEmailVerificationResendCooldown,
        'EMAIL_VERIFICATION_RESEND_LIMIT': l10n.apiEmailVerificationResendLimit,
        'EMAIL_VERIFICATION_SEND_LIMIT_EXCEEDED':
            l10n.apiEmailVerificationSendLimitExceeded,
        'GOOGLE_EMAIL_CHANGE_NOT_ALLOWED': l10n.apiGoogleEmailChangeNotAllowed,
        'REGISTRATION_EMAIL_RATE_LIMIT_EXCEEDED':
            l10n.apiRegistrationEmailRateLimitExceeded,
        'REGISTRATION_TICKET_INVALID_OR_EXPIRED':
            l10n.apiRegistrationTicketInvalidOrExpired,
        'EMAIL_VERIFICATION_REQUIRED': l10n.apiEmailVerificationRequired,
      };

      for (final entry in expected.entries) {
        final message = ApiErrorLocalizer.message(
          l10n,
          ApiFailure(
            kind: ApiFailureKind.api,
            errorCode: entry.key,
            message: 'backend-internal detail',
          ),
        );

        expect(message, entry.value);
        expect(message, isNotEmpty);
        expect(message, isNot(contains(entry.key)));
        expect(message, isNot(contains('backend-internal detail')));
      }
    }
  });

  test('French zero counts are not treated as one', () {
    final fr = AppLocalizationsFr();

    expect(fr.streakDays(0), contains('0'));
    expect(fr.puzzleCount(0), contains('0'));
    expect(fr.playerSolvedPuzzleCount(0), contains('0'));
    expect(fr.pointsValue(0), contains('0'));
  });

  test('keeps special puzzle and account workflow codes mapped', () {
    final tr = AppLocalizationsTr();
    for (final code in [
      'EMAIL_DELIVERY_FAILED',
      'GOOGLE_ACCOUNT_LINK_REQUIRED',
      'ANIMATION_IN_PROGRESS',
      'BONUS_TIME_EXPIRED',
    ]) {
      final message = ApiErrorLocalizer.message(
        tr,
        ApiFailure(kind: ApiFailureKind.api, errorCode: code),
      );
      expect(message, isNotEmpty, reason: code);
      expect(message, isNot(contains(code)), reason: code);
    }
  });

  test('Account deletion errors are correctly localized in all languages', () {
    for (final l10n in localizations) {
      final expectedMessages = <String, String>{
        'ACCOUNT_DELETION_PASSWORD_LOCKED': l10n.accountDeletionPasswordLocked,
        'ACCOUNT_DELETION_CODE_REQUIRED': l10n.accountDeletionCodeRequired,
        'ACCOUNT_DELETION_CODE_INVALID': l10n.accountDeletionCodeInvalid,
        'ACCOUNT_DELETION_CODE_COOLDOWN': l10n.accountDeletionCodeCooldown,
        'ACCOUNT_DELETION_CODE_ATTEMPT_LIMIT':
            l10n.accountDeletionCodeAttemptLimit,
        'EMAIL_VERIFICATION_REQUIRED': l10n.apiEmailVerificationRequired,
        'ACCOUNT_DELETION_NOT_ALLOWED': l10n.accountDeletionNotAllowed,
      };

      for (final entry in expectedMessages.entries) {
        final message = ApiErrorLocalizer.message(
          l10n,
          ApiFailure(
            kind: ApiFailureKind.api,
            errorCode: entry.key,
            message: 'backend-internal detail',
          ),
        );

        expect(
          message,
          entry.value,
          reason: '${l10n.localeName}: ${entry.key}',
        );

        expect(message, isNotEmpty);

        expect(message, isNot(contains('backend-internal detail')));
      }
    }
  });
}
