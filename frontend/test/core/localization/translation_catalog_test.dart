import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  Map<String, dynamic> catalog(String code) =>
      jsonDecode(File('lib/l10n/app_$code.arb').readAsStringSync())
          as Map<String, dynamic>;
  final reference = catalog('en');
  final keys = reference.keys.where((key) => !key.startsWith('@')).toSet();
  Set<String> placeholders(String message) =>
      RegExp(r'\{(\w+)[},]')
          .allMatches(message)
          .map((m) => m.group(1)!)
          .toSet();
  for (final code in ['en', 'de', 'es', 'fr', 'tr']) {
    test('Catalog $code supplies all messages and interpolation arguments', () {
      final translated = catalog(code);
      expect(
        translated.keys.where((key) => !key.startsWith('@')).toSet(),
        keys,
      );
      for (final key in keys) {
        final message = translated[key] as String;
        expect(message.trim(), isNotEmpty, reason: key);
        expect(
          placeholders(message),
          placeholders(reference[key] as String),
          reason: key,
        );
      }
    });
  }
}
