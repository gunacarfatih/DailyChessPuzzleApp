import 'package:daily_chess_puzzle/core/widgets/language_picker.dart';
import 'package:daily_chess_puzzle/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('selects a supported language from the picker', (tester) async {
    String? selected;
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async {
                selected = await LanguagePicker.show(
                  context,
                  selectedLanguageCode: 'en',
                );
              },
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('language_picker_fr')));
    await tester.pumpAndSettle();

    expect(selected, 'fr');
  });
}
