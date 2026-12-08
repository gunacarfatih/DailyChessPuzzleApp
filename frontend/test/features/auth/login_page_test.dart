import 'package:daily_chess_puzzle/features/auth/screens/login_page.dart';
import 'package:daily_chess_puzzle/l10n/generated/app_localizations.dart';
import 'package:daily_chess_puzzle/providers/auth_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

void main() {
  // RESPONSIVE_TEST_MATRIX
  for (final (size, scale) in <(Size, double)>[
    (const Size(320, 640), 1.0),
    (const Size(360, 800), 1.5),
    (const Size(390, 844), 2.0),
    (const Size(844, 390), 1.0),
    (const Size(800, 1024), 1.0),
  ]) {
    testWidgets('Responsive layout ${size.width}x${size.height} scale=$scale', (
      tester,
    ) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = scale;

      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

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

      await tester.pumpAndSettle();

      expect(find.byType(LoginPage), findsOneWidget);
      expect(find.byType(TextFormField), findsWidgets);
      expect(tester.takeException(), isNull);

      final l10n = AppLocalizations.of(tester.element(find.byType(LoginPage)));

      final submit = find.widgetWithText(ElevatedButton, l10n.login);

      expect(submit, findsOneWidget);
      await tester.ensureVisible(submit);
      await tester.pumpAndSettle();

      expect(tester.getSize(submit).height, greaterThanOrEqualTo(48));

      await tester.tap(submit);
      await tester.pumpAndSettle();

      expect(find.text(l10n.passwordRequired), findsOneWidget);

      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());

      expect(tester.takeException(), isNull);
    });
  }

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
