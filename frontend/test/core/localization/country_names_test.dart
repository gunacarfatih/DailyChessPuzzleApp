import 'package:daily_chess_puzzle/core/constants/country_catalog.dart';
import 'package:daily_chess_puzzle/core/localization/country_names.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('CountryNames', () {
    test('supports exactly five application languages', () {
      expect(
        CountryNames.supportedLanguages,
        orderedEquals(['tr', 'en', 'de', 'es', 'fr']),
      );
    });

    test('contains a translation for every country and language', () {
      var translationCount = 0;

      for (final language in CountryNames.supportedLanguages) {
        for (final code in CountryCatalog.codes) {
          final name = CountryNames.nameOf(code, language);

          expect(
            name,
            isNotNull,
            reason: 'Missing translation: $language / $code',
          );

          expect(
            name!.trim(),
            isNotEmpty,
            reason: 'Empty translation: $language / $code',
          );

          expect(
            name,
            isNot(code),
            reason: 'Untranslated country: $language / $code',
          );

          expect(
            name.contains('\uFFFD'),
            isFalse,
            reason: 'Invalid character: $language / $code',
          );

          translationCount++;
        }
      }

      expect(translationCount, 1245);
    });

    test('returns correct Turkish country names', () {
      expect(CountryNames.nameOf('TR', 'tr'), 'Türkiye');
      expect(CountryNames.nameOf('DE', 'tr'), 'Almanya');
      expect(CountryNames.nameOf('FR', 'tr'), 'Fransa');
      expect(CountryNames.nameOf('ES', 'tr'), 'İspanya');
    });

    test('returns correct English country names', () {
      expect(CountryNames.nameOf('TR', 'en'), 'Türkiye');
      expect(CountryNames.nameOf('DE', 'en'), 'Germany');
      expect(CountryNames.nameOf('FR', 'en'), 'France');
      expect(CountryNames.nameOf('ES', 'en'), 'Spain');
    });

    test('returns correct German country names', () {
      expect(CountryNames.nameOf('TR', 'de'), 'Türkei');
      expect(CountryNames.nameOf('DE', 'de'), 'Deutschland');
      expect(CountryNames.nameOf('FR', 'de'), 'Frankreich');
      expect(CountryNames.nameOf('ES', 'de'), 'Spanien');
    });

    test('returns correct Spanish country names', () {
      expect(CountryNames.nameOf('TR', 'es'), 'Turquía');
      expect(CountryNames.nameOf('DE', 'es'), 'Alemania');
      expect(CountryNames.nameOf('FR', 'es'), 'Francia');
      expect(CountryNames.nameOf('ES', 'es'), 'España');
    });

    test('returns correct French country names', () {
      expect(CountryNames.nameOf('TR', 'fr'), 'Turquie');
      expect(CountryNames.nameOf('DE', 'fr'), 'Allemagne');
      expect(CountryNames.nameOf('FR', 'fr'), 'France');
      expect(CountryNames.nameOf('ES', 'fr'), 'Espagne');
    });

    test('normalizes country codes before lookup', () {
      expect(CountryNames.nameOf('tr', 'tr'), 'Türkiye');
      expect(CountryNames.nameOf(' TR ', 'tr'), 'Türkiye');
      expect(CountryNames.nameOf('dE', 'en'), 'Germany');
    });

    test('normalizes language codes before lookup', () {
      expect(CountryNames.nameOf('TR', 'TR'), 'Türkiye');
      expect(CountryNames.nameOf('DE', ' EN '), 'Germany');
      expect(CountryNames.nameOf('TR', 'DE'), 'Türkei');
    });

    test('falls back to English for unsupported languages', () {
      for (final code in CountryCatalog.codes) {
        expect(
          CountryNames.nameOf(code, 'xx'),
          CountryNames.nameOf(code, 'en'),
        );
      }

      expect(CountryNames.nameOf('DE', ''), 'Germany');
      expect(CountryNames.nameOf('DE', 'ja'), 'Germany');
    });

    test('returns null for invalid country codes', () {
      for (final language in CountryNames.supportedLanguages) {
        expect(CountryNames.nameOf(null, language), isNull);
        expect(CountryNames.nameOf('', language), isNull);
        expect(CountryNames.nameOf('XX', language), isNull);
        expect(CountryNames.nameOf('TUR', language), isNull);
      }
    });
  });
}
