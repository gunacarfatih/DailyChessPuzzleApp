import 'package:flutter/material.dart';

import '../core/storage/language_preference_storage.dart';

class LocaleProvider extends ChangeNotifier {
  LocaleProvider({LanguagePreferenceStorage? storage})
    : _storage = storage ?? LanguagePreferenceStorage();

  final LanguagePreferenceStorage _storage;

  Locale? _locale;
  bool _isInitialized = false;
  bool _isChangingLanguage = false;
  bool _isDisposed = false;

  Locale? get locale => _locale;

  bool get isInitialized => _isInitialized;

  bool get isChangingLanguage => _isChangingLanguage;

  bool get usesSystemLanguage => _locale == null;

  static const List<Locale> supportedLocales = [
    Locale('en'),
    Locale('tr'),
    Locale('de'),
    Locale('es'),
    Locale('fr'),
  ];

  Future<void> initialize() async {
    if (_isInitialized || _isDisposed) return;

    try {
      final savedLanguage = await _storage.getLanguageCode();

      if (_isDisposed) return;

      _locale = savedLanguage == null ? null : Locale(savedLanguage);
    } catch (error) {
      debugPrint('Language initialization failed: $error');

      if (_isDisposed) return;

      _locale = null;
    } finally {
      if (!_isDisposed) {
        _isInitialized = true;
        notifyListeners();
      }
    }
  }

  Future<void> setLanguage(String languageCode) async {
    if (!_isInitialized || _isChangingLanguage || _isDisposed) {
      return;
    }

    final normalized = LanguagePreferenceStorage.normalize(languageCode);

    if (normalized == null) {
      throw ArgumentError.value(
        languageCode,
        'languageCode',
        'Unsupported language code',
      );
    }

    if (_locale?.languageCode == normalized) return;

    _isChangingLanguage = true;
    notifyListeners();

    try {
      await _storage.saveLanguageCode(normalized);

      if (_isDisposed) return;

      _locale = Locale(normalized);
    } finally {
      if (!_isDisposed) {
        _isChangingLanguage = false;
        notifyListeners();
      }
    }
  }

  Future<void> useSystemLanguage() async {
    if (!_isInitialized ||
        _isChangingLanguage ||
        _isDisposed ||
        _locale == null) {
      return;
    }

    _isChangingLanguage = true;
    notifyListeners();

    try {
      await _storage.clearLanguageCode();

      if (_isDisposed) return;

      _locale = null;
    } finally {
      if (!_isDisposed) {
        _isChangingLanguage = false;
        notifyListeners();
      }
    }
  }

  static Locale resolveLocale(
    List<Locale>? preferredLocales,
    Iterable<Locale> supportedLocales,
  ) {
    for (final preferred in preferredLocales ?? const <Locale>[]) {
      for (final supported in supportedLocales) {
        if (preferred.languageCode == supported.languageCode) {
          return supported;
        }
      }
    }

    return const Locale('en');
  }

  @override
  void dispose() {
    _isDisposed = true;
    super.dispose();
  }
}
