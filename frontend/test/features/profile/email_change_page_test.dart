import 'package:daily_chess_puzzle/core/models/api_response.dart';
import 'package:daily_chess_puzzle/features/profile/screens/email_change_page.dart';
import 'package:daily_chess_puzzle/l10n/generated/app_localizations.dart';
import 'package:daily_chess_puzzle/providers/auth_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

class _Account extends AuthProvider {
  bool loggedIn = true;
  bool verified = true;
  bool passwordAccount = true;
  bool allowRequest = true;
  bool allowConfirmation = true;

  int generation = 1;
  int requests = 0;
  int confirmations = 0;

  String? submittedEmail;
  String? submittedPassword;
  String? submittedCode;

  @override
  bool get isLoggedIn => loggedIn;

  @override
  bool get emailVerified => verified;

  @override
  bool get hasPassword => passwordAccount;

  @override
  int? get userId => loggedIn ? 1 : null;

  @override
  String? get email => 'old@example.test';

  @override
  int get sessionGeneration => generation;

  @override
  Future<ApiResponse<Map<String, dynamic>>> requestEmailChange({
    required String newEmail,
    required String currentPassword,
  }) async {
    requests++;

    submittedEmail = newEmail;
    submittedPassword = currentPassword;

    return ApiResponse(
      success: allowRequest,
      status: allowRequest ? 200 : 403,
      errorCode: allowRequest ? null : 'INVALID_CURRENT_PASSWORD',
    );
  }

  @override
  Future<ApiResponse<Map<String, dynamic>>> confirmEmailChange({
    required String newEmail,
    required String currentPassword,
    required String code,
  }) async {
    confirmations++;

    submittedEmail = newEmail;
    submittedPassword = currentPassword;
    submittedCode = code;

    if (allowConfirmation) {
      loggedIn = false;
      generation++;
      notifyListeners();
    }

    return ApiResponse(
      success: allowConfirmation,
      status: allowConfirmation ? 200 : 400,
      errorCode: allowConfirmation ? null : 'EMAIL_VERIFICATION_CODE_EXPIRED',
    );
  }
}

void main() {
  late _Account account;
  bool? result;

  setUp(() {
    account = _Account();
    result = null;
  });

  tearDown(() {
    account.dispose();
  });

  Future<AppLocalizations> open(WidgetTester tester) async {
    await tester.pumpWidget(
      ChangeNotifierProvider<AuthProvider>.value(
        value: account,
        child: MaterialApp(
          locale: const Locale('en'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () async {
                  result = await Navigator.of(context).push<bool>(
                    MaterialPageRoute(builder: (_) => const EmailChangePage()),
                  );
                },
                child: const Text('Open email change'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open email change'));
    await tester.pumpAndSettle();

    return AppLocalizations.of(tester.element(find.byType(EmailChangePage)));
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Future<void> enterCredentials(WidgetTester tester) async {
    final fields = find.byType(TextField);

    await tester.enterText(fields.at(0), 'new@example.test');

    await tester.enterText(fields.at(1), 'test-password');

    await tester.pump();
  }

  testWidgets('Email change initially requires email and password', (
    tester,
  ) async {
    await open(tester);

    expect(find.byType(TextField), findsNWidgets(2));
    expect(account.requests, 0);
    expect(account.confirmations, 0);
  });

  testWidgets('Successful request reveals verification code input', (
    tester,
  ) async {
    final l10n = await open(tester);

    await enterCredentials(tester);

    await tap(tester, find.text(l10n.continueAction));

    expect(account.requests, 1);
    expect(account.submittedEmail, 'new@example.test');
    expect(account.submittedPassword, 'test-password');
    expect(account.confirmations, 0);

    expect(find.byType(TextField), findsNWidgets(3));
    expect(account.isLoggedIn, isTrue);
  });

  testWidgets('Failed request does not reveal verification code input', (
    tester,
  ) async {
    account.allowRequest = false;

    final l10n = await open(tester);

    await enterCredentials(tester);

    await tap(tester, find.text(l10n.continueAction));

    expect(account.requests, 1);
    expect(account.confirmations, 0);
    expect(find.byType(TextField), findsNWidgets(2));
    expect(account.isLoggedIn, isTrue);
  });

  testWidgets('Failed OTP confirmation keeps account session active', (
    tester,
  ) async {
    account.allowConfirmation = false;

    final l10n = await open(tester);

    await enterCredentials(tester);

    await tap(tester, find.text(l10n.continueAction));

    await tester.enterText(find.byType(TextField).last, '123456');

    await tester.pump();

    await tap(tester, find.widgetWithText(FilledButton, l10n.verifyEmail));

    expect(account.confirmations, 1);
    expect(account.submittedCode, '123456');
    expect(account.isLoggedIn, isTrue);
    expect(result, isNull);
    expect(find.byType(EmailChangePage), findsOneWidget);
  });

  testWidgets('Successful email confirmation returns true and ends session', (
    tester,
  ) async {
    final l10n = await open(tester);

    await enterCredentials(tester);

    await tap(tester, find.text(l10n.continueAction));

    await tester.enterText(find.byType(TextField).last, '123456');

    await tester.pump();

    await tap(tester, find.widgetWithText(FilledButton, l10n.verifyEmail));

    expect(account.confirmations, 1);
    expect(account.submittedEmail, 'new@example.test');
    expect(account.submittedPassword, 'test-password');
    expect(account.submittedCode, '123456');
    expect(account.isLoggedIn, isFalse);
    expect(account.sessionGeneration, 2);
    expect(result, isTrue);
    expect(find.byType(EmailChangePage), findsNothing);
  });
}
