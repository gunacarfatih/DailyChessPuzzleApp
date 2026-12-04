import 'package:daily_chess_puzzle/features/auth/screens/login_page.dart';
import 'package:daily_chess_puzzle/l10n/generated/app_localizations.dart';
import 'package:daily_chess_puzzle/providers/auth_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

void main() {
  testWidgets(
    'Login validates malformed email and missing password in the selected language',
    (tester) async {
      await tester.pumpWidget(
        ChangeNotifierProvider(
          create: (_) => AuthProvider(),
          child: MaterialApp(
            locale: const Locale('de'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: const LoginPage(),
          ),
        ),
      );
      final l10n = AppLocalizations.of(tester.element(find.byType(LoginPage)));
      await tester.enterText(find.byType(TextFormField).first, 'invalid');
      final submit = find.widgetWithText(ElevatedButton, l10n.login);
      await tester.ensureVisible(submit);
      await tester.tap(submit);
      await tester.pump();
      expect(find.text(l10n.invalidEmail), findsOneWidget);
      expect(find.text(l10n.passwordRequired), findsOneWidget);
    },
  );
}
