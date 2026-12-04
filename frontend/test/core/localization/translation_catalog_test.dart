import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

Set<String> placeholders(String message) {
  final result = <String>{};

  final argumentPattern = RegExp(r'\{\s*([a-zA-Z_]\w*)\s*(?=[},])');

  final selectorPattern = RegExp(
    r'\{\s*([a-zA-Z_]\w*)\s*,\s*'
    r'(select|plural|selectordinal)\s*,',
  );

  void scan(int start, int end) {
    var index = start;

    while (index < end) {
      if (message[index] != '{') {
        index++;
        continue;
      }

      final selector = selectorPattern.matchAsPrefix(message, index);

      if (selector != null) {
        result.add(selector.group(1)!);
        index = selector.end;

        while (index < end && message[index] != '}') {
          if (message[index] != '{') {
            index++;
            continue;
          }

          final bodyStart = ++index;
          var depth = 1;

          while (index < end && depth > 0) {
            if (message[index] == '{') {
              depth++;
            } else if (message[index] == '}') {
              depth--;
            }

            index++;
          }

          scan(bodyStart, index - 1);
        }

        index++;
        continue;
      }

      final argument = argumentPattern.matchAsPrefix(message, index);

      if (argument != null) {
        result.add(argument.group(1)!);
        index = argument.end;
      } else {
        index++;
      }
    }
  }

  scan(0, message.length);

  return result;
}

void main() {
  Map<String, dynamic> catalog(String code) =>
      jsonDecode(File('lib/l10n/app_$code.arb').readAsStringSync())
          as Map<String, dynamic>;

  final reference = catalog('en');

  final keys = reference.keys.where((key) => !key.startsWith('@')).toSet();

  test('ICU select branches are not interpolation arguments', () {
    expect(
      placeholders('{side, select, white{White} black{Black} other{Schach}}'),
      {'side'},
    );

    expect(
      placeholders('{side, select, white{White} black{Black} other{Trait}}'),
      {'side'},
    );
  });

  test('Simple and nested interpolation arguments are preserved', () {
    expect(placeholders('Hello {name}'), {'name'});

    expect(
      placeholders(
        '{count, plural, one{{name} has one puzzle} '
        'other{{name} has {count} puzzles}}',
      ),
      {'count', 'name'},
    );
  });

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
