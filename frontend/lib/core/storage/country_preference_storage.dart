import 'package:shared_preferences/shared_preferences.dart';

import '../constants/country_catalog.dart';

class CountryPreferenceStorage {
  static const String _countryCodeKey = 'preferred_leaderboard_country_code';

  /// Yerel liderlik tablosu ülke tercihini getirir.
  Future<String?> getCountryCode() async {
    final preferences = await SharedPreferences.getInstance();

    return CountryCatalog.normalize(preferences.getString(_countryCodeKey));
  }

  /// Geçerli bir ülke kodunu yerel olarak kaydeder.
  Future<void> saveCountryCode(String countryCode) async {
    final normalized = CountryCatalog.normalize(countryCode);

    if (normalized == null) {
      throw ArgumentError.value(
        countryCode,
        'countryCode',
        'Invalid country code',
      );
    }

    final preferences = await SharedPreferences.getInstance();

    final saved = await preferences.setString(_countryCodeKey, normalized);

    if (!saved) {
      throw StateError('Could not save country preference.');
    }
  }

  /// Yerel ülke tercihini temizler.
  Future<void> clearCountryCode() async {
    final preferences = await SharedPreferences.getInstance();

    final removed = await preferences.remove(_countryCodeKey);

    if (!removed) {
      throw StateError('Could not clear country preference.');
    }
  }
}
