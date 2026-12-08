import 'package:daily_chess_puzzle/core/models/api_response.dart';
import 'package:daily_chess_puzzle/features/auth/screens/registration_verification_page.dart';
import 'package:daily_chess_puzzle/features/auth/screens/password_reset_page.dart';
import 'package:daily_chess_puzzle/features/auth/screens/register_page.dart';
import 'package:daily_chess_puzzle/l10n/generated/app_localizations.dart';
import 'package:daily_chess_puzzle/providers/auth_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

class _Account extends AuthProvider {
  int legacyVerificationRequests = 0;
  int legacyResendRequests = 0;

  String? submittedLegacyEmail;
  String? submittedLegacyPassword;

  @override
  Future<ApiResponse<Map<String, dynamic>>> requestLegacyVerification({
    required String email,
    required String password,
  }) async {
    legacyResendRequests++;
    submittedLegacyEmail = email;
    submittedLegacyPassword = password;

    return ApiResponse(success: true, status: 200, data: {'accepted': true});
  }

  @override
  Future<ApiResponse<Map<String, dynamic>>> confirmLegacyVerification({
    required String email,
    required String password,
    required String code,
  }) async {
    legacyVerificationRequests++;
    submittedLegacyEmail = email;
    submittedLegacyPassword = password;
    submittedCode = code;

    return ApiResponse(
      success: allowVerification,
      status: allowVerification ? 200 : 400,
      errorCode: allowVerification ? null : 'EMAIL_VERIFICATION_CODE_EXPIRED',
    );
  }

  bool allowVerification = false;

  int verificationRequests = 0;
  int resendRequests = 0;

  String? submittedTicket;
  String? submittedCode;

  @override
  Future<ApiResponse<Map<String, dynamic>>> verifyRegistration({
    required String verificationTicket,
    required String code,
  }) async {
    verificationRequests++;
    submittedTicket = verificationTicket;
    submittedCode = code;

    return ApiResponse(
      success: allowVerification,
      status: allowVerification ? 200 : 400,
      errorCode: allowVerification ? null : 'EMAIL_VERIFICATION_CODE_EXPIRED',
    );
  }

  @override
  Future<ApiResponse<Map<String, dynamic>>> resendRegistrationVerification({
    required String verificationTicket,
  }) async {
    resendRequests++;
    submittedTicket = verificationTicket;

    return ApiResponse(success: true, status: 200, data: {'accepted': true});
  }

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
    'Registration verification works without an authenticated account',
    (tester) async {
      final account = _Account();

      final l10n = await open(
        tester,
        const RegistrationVerificationPage(
          email: 'player@example.test',
          verificationTicket: 'test-ticket',
        ),
        account,
      );

      expect(find.text('player@example.test'), findsOneWidget);
      expect(find.byType(TextField), findsOneWidget);
      expect(account.verificationRequests, 0);
      expect(account.resendRequests, 0);

      expect(find.text(l10n.sessionChangedReturnToProfile), findsNothing);
    },
  );

  testWidgets('Registration verification accepts six numeric digits', (
    tester,
  ) async {
    final account = _Account();

    await open(
      tester,
      const RegistrationVerificationPage(
        email: 'player@example.test',
        verificationTicket: 'test-ticket',
      ),
      account,
    );

    final field = find.byType(TextField);

    await tester.enterText(field, 'abc1234567');
    await tester.pump();

    expect(tester.widget<TextField>(field).controller!.text, '123456');

    expect(account.verificationRequests, 0);
  });

  testWidgets('Registration resend uses the verification ticket', (
    tester,
  ) async {
    final account = _Account();

    final l10n = await open(
      tester,
      const RegistrationVerificationPage(
        email: 'player@example.test',
        verificationTicket: 'test-ticket',
      ),
      account,
    );

    final resend = find.text(l10n.resendCode);

    await tester.ensureVisible(resend);
    await tester.tap(resend);
    await tester.pumpAndSettle();

    expect(account.resendRequests, 1);
    expect(account.submittedTicket, 'test-ticket');
    expect(account.verificationRequests, 0);
  });

  testWidgets('Failed registration verification keeps OTP page open', (
    tester,
  ) async {
    final account = _Account();

    final l10n = await open(
      tester,
      const RegistrationVerificationPage(
        email: 'player@example.test',
        verificationTicket: 'test-ticket',
      ),
      account,
    );

    await tester.enterText(find.byType(TextField), '123456');

    await tester.pump();

    final submit = find.widgetWithText(FilledButton, l10n.verifyEmail);

    await tester.ensureVisible(submit);
    await tester.tap(submit);
    await tester.pumpAndSettle();

    expect(account.verificationRequests, 1);
    expect(account.submittedTicket, 'test-ticket');
    expect(account.submittedCode, '123456');

    expect(find.byType(RegistrationVerificationPage), findsOneWidget);

    expect(find.text(l10n.apiEmailVerificationCodeExpired), findsOneWidget);
  });
  testWidgets('Successful registration verification returns true', (
    tester,
  ) async {
    final account = _Account()..allowVerification = true;

    bool? result;

    await tester.pumpWidget(
      ChangeNotifierProvider<AuthProvider>.value(
        value: account,
        child: MaterialApp(
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () async {
                  result = await Navigator.of(context).push<bool>(
                    MaterialPageRoute(
                      builder: (_) => const RegistrationVerificationPage(
                        email: 'player@example.test',
                        verificationTicket: 'test-ticket',
                      ),
                    ),
                  );
                },
                child: const Text('Open verification'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open verification'));
    await tester.pumpAndSettle();

    final l10n = AppLocalizations.of(
      tester.element(find.byType(RegistrationVerificationPage)),
    );

    await tester.enterText(find.byType(TextField), '123456');

    await tester.pump();

    final submit = find.widgetWithText(FilledButton, l10n.verifyEmail);

    await tester.ensureVisible(submit);
    await tester.tap(submit);
    await tester.pumpAndSettle();

    expect(account.verificationRequests, 1);
    expect(account.submittedTicket, 'test-ticket');
    expect(account.submittedCode, '123456');
    expect(result, isTrue);

    expect(find.byType(RegistrationVerificationPage), findsNothing);
  });

  testWidgets('Legacy verification resends OTP using existing credentials', (
    tester,
  ) async {
    final account = _Account();

    final l10n = await open(
      tester,
      const RegistrationVerificationPage(
        email: 'legacy@example.test',
        legacyPassword: 'test-password',
      ),
      account,
    );

    final resend = find.text(l10n.resendCode);

    await tester.ensureVisible(resend);
    await tester.tap(resend);
    await tester.pumpAndSettle();

    expect(account.legacyResendRequests, 1);
    expect(account.submittedLegacyEmail, 'legacy@example.test');
    expect(account.submittedLegacyPassword, 'test-password');
    expect(account.resendRequests, 0);
    expect(account.verificationRequests, 0);
  });

  testWidgets('Legacy verification submits OTP without a registration ticket', (
    tester,
  ) async {
    final account = _Account();

    final l10n = await open(
      tester,
      const RegistrationVerificationPage(
        email: 'legacy@example.test',
        legacyPassword: 'test-password',
      ),
      account,
    );

    await tester.enterText(find.byType(TextField), '123456');

    await tester.pump();

    final submit = find.widgetWithText(FilledButton, l10n.verifyEmail);

    await tester.ensureVisible(submit);
    await tester.tap(submit);
    await tester.pumpAndSettle();

    expect(account.legacyVerificationRequests, 1);
    expect(account.submittedLegacyEmail, 'legacy@example.test');
    expect(account.submittedLegacyPassword, 'test-password');
    expect(account.submittedCode, '123456');
    expect(account.verificationRequests, 0);
    expect(account.submittedTicket, isNull);

    expect(find.byType(RegistrationVerificationPage), findsOneWidget);
  });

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
