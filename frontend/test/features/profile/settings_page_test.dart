import 'package:daily_chess_puzzle/features/profile/screens/settings_page.dart';
import 'package:daily_chess_puzzle/l10n/generated/app_localizations.dart';
import 'package:daily_chess_puzzle/providers/auth_provider.dart';
import 'package:daily_chess_puzzle/providers/locale_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

class _Account extends AuthProvider {
  bool loggedIn = true;
  bool verified = false;

  @override
  bool get isLoggedIn => loggedIn;

  @override
  int? get userId => loggedIn ? 1 : null;

  @override
  bool get emailVerified => verified;

  void update({required bool logged, required bool confirmed}) {
    loggedIn = logged;
    verified = confirmed;
    notifyListeners();
  }
}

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

      final account = _Account();
      addTearDown(account.dispose);

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<AuthProvider>.value(value: account),
            ChangeNotifierProvider(create: (_) => LocaleProvider()),
          ],
          child: MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: SettingsPage(
              userId: 1,
              sessionGeneration: account.sessionGeneration,
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.byType(SettingsPage), findsOneWidget);
      expect(tester.takeException(), isNull);

      final l10n = AppLocalizations.of(
        tester.element(find.byType(SettingsPage)),
      );

      final security = find.text(l10n.accountSecurity);

      await tester.ensureVisible(security);
      await tester.tap(security);
      await tester.pumpAndSettle();

      expect(find.text(l10n.linkGoogleAccount), findsOneWidget);

      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());

      expect(tester.takeException(), isNull);
    });
  }

  testWidgets(
    'Link action follows verification and guest state on the open route',
    (tester) async {
      final account = _Account();

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<AuthProvider>.value(value: account),
            ChangeNotifierProvider(create: (_) => LocaleProvider()),
          ],
          child: MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: SettingsPage(
              userId: 1,
              sessionGeneration: account.sessionGeneration,
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      final l10n = AppLocalizations.of(
        tester.element(find.byType(SettingsPage)),
      );

      // Hesap güvenliği bölümünü aç.
      await tester.tap(find.text(l10n.accountSecurity));
      await tester.pumpAndSettle();

      // Doğrulanmamış hesap.
      expect(find.text(l10n.linkGoogleAccount), findsOneWidget);

      // Doğrulanmış hesap.
      account.update(logged: true, confirmed: true);
      await tester.pumpAndSettle();

      expect(find.text(l10n.accountSecurity), findsOneWidget);

      expect(find.text(l10n.linkGoogleAccount), findsNothing);

      // Misafir kullanıcı.
      account.update(logged: false, confirmed: false);
      await tester.pumpAndSettle();

      expect(find.text(l10n.accountSecurity), findsNothing);

      expect(find.text(l10n.linkGoogleAccount), findsNothing);

      expect(find.text(l10n.language), findsOneWidget);
    },
  );
}
