import 'package:daily_chess_puzzle/core/storage/client_id_storage.dart';
import 'package:daily_chess_puzzle/core/storage/country_preference_storage.dart';
import 'package:daily_chess_puzzle/core/storage/language_preference_storage.dart';
import 'package:daily_chess_puzzle/providers/locale_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => SharedPreferences.setMockInitialValues({}));

  test(
    'Guest identity repairs an empty value and survives a new storage instance',
    () async {
      SharedPreferences.setMockInitialValues({'client_id': ''});
      final id = await ClientIdStorage().getClientId();
      expect(id, matches(RegExp(r'^[0-9a-f-]{36}$')));
      expect(await ClientIdStorage().getClientId(), id);
    },
  );

  test('country preference normalizes saved codes and clears', () async {
    final storage = CountryPreferenceStorage();
    await storage.saveCountryCode(' tr ');

    expect(await storage.getCountryCode(), 'TR');

    await storage.clearCountryCode();
    expect(await storage.getCountryCode(), isNull);
  });

  test('country preference rejects unsupported codes', () async {
    final storage = CountryPreferenceStorage();

    await expectLater(storage.saveCountryCode('TUR'), throwsArgumentError);
    expect(await storage.getCountryCode(), isNull);
  });

  test(
    'language preference accepts only the five supported languages',
    () async {
      final storage = LanguagePreferenceStorage();
      await storage.saveLanguageCode(' FR ');

      expect(await storage.getLanguageCode(), 'fr');
      expect(LanguagePreferenceStorage.normalize('it'), isNull);
    },
  );

  test('LocaleProvider loads, changes, and clears the saved locale', () async {
    final storage = LanguagePreferenceStorage();
    await storage.saveLanguageCode('de');
    final provider = LocaleProvider(storage: storage);
    addTearDown(provider.dispose);

    await provider.initialize();
    expect(provider.locale?.languageCode, 'de');

    await provider.setLanguage('es');
    expect(provider.locale?.languageCode, 'es');
    expect(await storage.getLanguageCode(), 'es');

    await provider.useSystemLanguage();
    expect(provider.usesSystemLanguage, isTrue);
    expect(await storage.getLanguageCode(), isNull);
  });
}
