import 'package:daily_chess_puzzle/core/widgets/country_picker.dart';
import 'package:daily_chess_puzzle/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'Country search recovers from an empty result and returns the selected code',
    (tester) async {
      String? result;
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () async {
                  result = await CountryPicker.show(
                    context,
                    languageCode: 'tr',
                  );
                },
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      final search = find.byType(TextField);
      await tester.enterText(search, 'zzzzzz');
      await tester.pump();
      expect(find.byIcon(Icons.search_off), findsOneWidget);
      await tester.enterText(search, 'turkiye');
      await tester.pump();
      final country = find.byKey(const ValueKey('country_picker_TR'));
      expect(country, findsOneWidget);
      await tester.tap(country);
      await tester.pumpAndSettle();
      expect(result, 'TR');
    },
  );
}
