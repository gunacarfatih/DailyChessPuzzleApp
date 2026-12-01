import 'package:daily_chess_puzzle/core/constants/country_catalog.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('CountryCatalog', () {
    test('contains exactly 249 country codes', () {
      expect(CountryCatalog.count, 249);
      expect(CountryCatalog.codes.length, 249);
    });

    test('contains no duplicate country codes', () {
      expect(CountryCatalog.codes.toSet().length, 249);
    });

    test('contains only uppercase ISO alpha-2 codes', () {
      final pattern = RegExp(r'^[A-Z]{2}$');

      for (final code in CountryCatalog.codes) {
        expect(
          pattern.hasMatch(code),
          isTrue,
          reason: 'Invalid country code: $code',
        );
      }
    });

    test('country code list cannot be modified', () {
      expect(() => CountryCatalog.codes.add('XX'), throwsUnsupportedError);
    });

    test('normalizes every supported country code', () {
      for (final code in CountryCatalog.codes) {
        expect(CountryCatalog.normalize(code), code);
        expect(CountryCatalog.normalize(code.toLowerCase()), code);
        expect(CountryCatalog.normalize(' $code '), code);
      }
    });

    test('normalizes lowercase and whitespace', () {
      expect(CountryCatalog.normalize(' tr '), 'TR');
      expect(CountryCatalog.normalize('de'), 'DE');
      expect(CountryCatalog.normalize(' fR '), 'FR');
    });

    test('rejects invalid country codes', () {
      final invalidCodes = <String?>[
        null,
        '',
        ' ',
        'T',
        'TUR',
        'XX',
        'ZZ',
        '00',
        'T1',
        '1R',
        'T R',
        'TRR',
        'ÜS',
        'İT',
        'Türkiye',
      ];

      for (final code in invalidCodes) {
        expect(
          CountryCatalog.normalize(code),
          isNull,
          reason: 'Unexpected valid code: $code',
        );

        expect(CountryCatalog.isValid(code), isFalse);
      }
    });

    test('recognizes every supported country code', () {
      for (final code in CountryCatalog.codes) {
        expect(CountryCatalog.isValid(code), isTrue);
      }
    });

    test('generates correct flag emojis', () {
      expect(CountryCatalog.flagEmoji('TR'), '🇹🇷');
      expect(CountryCatalog.flagEmoji('US'), '🇺🇸');
      expect(CountryCatalog.flagEmoji('DE'), '🇩🇪');
      expect(CountryCatalog.flagEmoji('ES'), '🇪🇸');
      expect(CountryCatalog.flagEmoji('FR'), '🇫🇷');
      expect(CountryCatalog.flagEmoji('GB'), '🇬🇧');
      expect(CountryCatalog.flagEmoji(' tr '), '🇹🇷');
    });

    test('generates flags for every supported country', () {
      for (final code in CountryCatalog.codes) {
        final flag = CountryCatalog.flagEmoji(code);
        final runes = flag.runes.toList();

        expect(runes.length, 2);

        for (final rune in runes) {
          expect(rune, inInclusiveRange(0x1F1E6, 0x1F1FF));
        }
      }
    });

    test('returns globe for invalid country codes', () {
      expect(CountryCatalog.flagEmoji(null), '🌐');
      expect(CountryCatalog.flagEmoji(''), '🌐');
      expect(CountryCatalog.flagEmoji('XX'), '🌐');
      expect(CountryCatalog.flagEmoji('TUR'), '🌐');
    });
  });
}
