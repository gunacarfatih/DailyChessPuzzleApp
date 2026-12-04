import 'dart:async';

import 'package:daily_chess_puzzle/core/storage/language_preference_storage.dart';
import 'package:daily_chess_puzzle/providers/locale_provider.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

class _Storage extends LanguagePreferenceStorage {
  final saved = <String>[];
  final pending = Completer<void>();
  @override
  Future<String?> getLanguageCode() async => 'de';
  @override
  Future<void> saveLanguageCode(String code) {
    saved.add(code);
    return pending.future;
  }
}

void main() {
  test(
    'Overlapping writes cannot replace an unconfirmed language preference',
    () async {
      final storage = _Storage();
      final provider = LocaleProvider(storage: storage);
      addTearDown(provider.dispose);
      await provider.initialize();
      final saving = provider.setLanguage(' FR ');
      await provider.setLanguage('tr');
      expect(storage.saved, ['fr']);
      expect(provider.locale, const Locale('de'));
      storage.pending.completeError(StateError('write failed'));
      await expectLater(saving, throwsStateError);
      expect(provider.isChangingLanguage, isFalse);
      expect(provider.locale, const Locale('de'));
    },
  );
  test('System locale selection uses the first supported language and falls back to English', () {
    expect(
      LocaleProvider.resolveLocale([
        const Locale('ja'),
        const Locale('tr', 'TR'),
      ], LocaleProvider.supportedLocales),
      const Locale('tr'),
    );
    expect(
      LocaleProvider.resolveLocale([], LocaleProvider.supportedLocales),
      const Locale('en'),
    );
  });
}
