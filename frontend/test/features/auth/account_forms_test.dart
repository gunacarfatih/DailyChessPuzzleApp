import 'package:daily_chess_puzzle/core/models/api_response.dart';
import 'package:daily_chess_puzzle/features/auth/screens/email_verification_page.dart';
import 'package:daily_chess_puzzle/features/auth/screens/password_reset_page.dart';
import 'package:daily_chess_puzzle/features/auth/screens/register_page.dart';
import 'package:daily_chess_puzzle/l10n/generated/app_localizations.dart';
import 'package:daily_chess_puzzle/providers/auth_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

class _Account extends AuthProvider {
  bool allowReset = false;
  final sent = <String>[];
  @override
  Future<ApiResponse<Map<String, dynamic>>> requestPasswordReset({
    required String email,
  }) async {
    sent.add(email);
    return ApiResponse(success: allowReset, status: allowReset ? 200 : 503);
  }
}

void main() {
  Future<AppLocalizations> open(
    WidgetTester tester,
    Widget page,
    _Account account,
  ) async {
    await tester.pumpWidget(
      ChangeNotifierProvider<AuthProvider>.value(
        value: account,
        child: MaterialApp(
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: page,
        ),
      ),
    );
    await tester.pump();
    return AppLocalizations.of(tester.element(find.byType(page.runtimeType)));
  }

  testWidgets(
    'Reset form reveals code and password only after a successful request',
    (tester) async {
      final account = _Account();
      final l10n = await open(tester, const PasswordResetPage(), account);
      await tester.enterText(find.byType(TextField), 'player@example.test');
      await tester.tap(find.text(l10n.sendPasswordResetCode));
      await tester.pump();
      expect(find.byType(TextField), findsOneWidget);
      account.allowReset = true;
      await tester.tap(find.text(l10n.sendPasswordResetCode));
      await tester.pump();
      expect(account.sent, ['player@example.test', 'player@example.test']);
      expect(find.byType(TextField), findsNWidgets(3));
      expect(
        tester.widget<TextField>(find.byType(TextField).last).obscureText,
        isTrue,
      );
      expect(find.text(l10n.updatePassword), findsOneWidget);
    },
  );
  testWidgets(
    'Verification route detects a missing account before resending mail',
    (tester) async {
      final l10n = await open(
        tester,
        const EmailVerificationPage(email: 'player@example.test'),
        _Account(),
      );
      expect(find.text(l10n.sessionChangedReturnToProfile), findsOneWidget);
    },
  );
  testWidgets(
    'Registration reports required fields without an account request',
    (tester) async {
      final l10n = await open(tester, const RegisterPage(), _Account());
      final submit = find.widgetWithText(ElevatedButton, l10n.createAccount);
      await tester.ensureVisible(submit);
      await tester.tap(submit);
      await tester.pump();
      for (final error in [
        l10n.usernameRequired,
        l10n.firstNameRequired,
        l10n.lastNameRequired,
        l10n.emailRequired,
        l10n.passwordRequired,
        l10n.confirmPasswordRequired,
      ]) {
        expect(find.text(error), findsOneWidget);
      }
    },
  );
}
