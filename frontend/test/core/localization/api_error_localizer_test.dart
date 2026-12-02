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
}
