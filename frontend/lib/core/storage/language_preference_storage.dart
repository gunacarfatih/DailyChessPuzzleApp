import 'package:shared_preferences/shared_preferences.dart';

class LanguagePreferenceStorage {
  static const String _languageCodeKey = 'preferred_language_code';

  static const List<String> supportedLanguages = ['tr', 'en', 'de', 'es', 'fr'];

  static String? normalize(String? languageCode) {
    final normalized = languageCode?.trim().toLowerCase();

    if (normalized == null || !supportedLanguages.contains(normalized)) {
      return null;
    }

    return normalized;
  }

  Future<String?> getLanguageCode() async {
    final preferences = await SharedPreferences.getInstance();

    return normalize(preferences.getString(_languageCodeKey));
  }

  Future<void> saveLanguageCode(String languageCode) async {
    final normalized = normalize(languageCode);

    if (normalized == null) {
      throw ArgumentError.value(
        languageCode,
        'languageCode',
        'Unsupported language code',
      );
    }

    final preferences = await SharedPreferences.getInstance();

    final saved = await preferences.setString(_languageCodeKey, normalized);

    if (!saved) {
      throw StateError('Could not save language preference.');
    }
  }

  Future<void> clearLanguageCode() async {
    final preferences = await SharedPreferences.getInstance();

    final removed = await preferences.remove(_languageCodeKey);

    if (!removed) {
      throw StateError('Could not clear language preference.');
    }
  }
}
