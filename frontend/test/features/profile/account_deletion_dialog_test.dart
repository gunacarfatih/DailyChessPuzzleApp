import 'dart:async';

import 'package:daily_chess_puzzle/core/models/api_response.dart';
import 'package:daily_chess_puzzle/features/profile/widgets/account_deletion_dialog.dart';
import 'package:daily_chess_puzzle/l10n/generated/app_localizations.dart';
import 'package:daily_chess_puzzle/providers/auth_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class _Account extends AuthProvider {
  bool loggedIn = true;
  bool passwordAccount = false;
  bool verified = true;

  bool allowCode = true;
  bool allowDeletion = true;

  int generation = 1;
  int codeRequests = 0;
  int deletionRequests = 0;

  String? submittedPassword;
  String? submittedCode;

  Completer<void>? codeGate;

  @override
  bool get isLoggedIn => loggedIn;

  @override
  int? get userId => loggedIn ? 1 : null;

  @override
  String? get email => 'player@example.test';

  @override
  bool get hasPassword => passwordAccount;

  @override
  bool get emailVerified => verified;

  @override
  int get sessionGeneration => generation;

  @override
  Future<ApiResponse<Map<String, dynamic>>> requestAccountDeletionCode() async {
    codeRequests++;

    if (codeGate != null) {
      await codeGate!.future;
    }

    if (!allowCode) {
      return ApiResponse(
        success: false,
        status: 503,
        errorCode: 'EMAIL_DELIVERY_FAILED',
      );
    }

    return ApiResponse(
      success: true,
      status: 200,
      data: {
        'accepted': true,
        'expiresInSeconds': 300,
        'resendAfterSeconds': 60,
      },
    );
  }

  @override
  Future<ApiResponse<Map<String, dynamic>>> deleteAccount({
    String? currentPassword,
    String? verificationCode,
  }) async {
    deletionRequests++;

    submittedPassword = currentPassword;
    submittedCode = verificationCode;

    if (!allowDeletion) {
      return ApiResponse(
        success: false,
        status: 400,
        errorCode: passwordAccount
            ? 'INVALID_CURRENT_PASSWORD'
            : 'ACCOUNT_DELETION_CODE_INVALID',
      );
    }

    loggedIn = false;
    generation++;

    notifyListeners();

    return ApiResponse(success: true, status: 200, data: {'deleted': true});
  }

  void changeSession() {
    generation++;
    notifyListeners();
  }
}

void main() {
  late _Account account;

  bool? dialogResult;

  setUp(() {
    account = _Account();
    dialogResult = null;
  });

  tearDown(() {
    account.dispose();
  });

  Future<AppLocalizations> openDialog(WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: Builder(
          builder: (context) {
            return Scaffold(
              body: Center(
                child: TextButton(
                  onPressed: () async {
                    dialogResult = await showDialog<bool>(
                      context: context,
                      barrierDismissible: false,
                      builder: (_) => AccountDeletionDialog(
                        auth: account,
                        sessionGeneration: account.sessionGeneration,
                        userId: account.userId,
                      ),
                    );
                  },
                  child: const Text('Open dialog'),
                ),
              ),
            );
          },
        ),
      ),
    );

    await tester.pumpAndSettle();

    await tester.tap(find.text('Open dialog'));

    await tester.pumpAndSettle();

    return AppLocalizations.of(
      tester.element(find.byType(AccountDeletionDialog)),
    );
  }

  Finder deleteButton(AppLocalizations l10n) {
    return find.widgetWithText(FilledButton, l10n.deleteAccount);
  }

  bool deleteEnabled(WidgetTester tester, AppLocalizations l10n) {
    return tester.widget<FilledButton>(deleteButton(l10n)).onPressed != null;
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.tap(finder);
    await tester.pump();
  }

  Future<void> sendCode(WidgetTester tester, AppLocalizations l10n) async {
    await tap(tester, find.text(l10n.accountDeletionSendCode));

    await tester.pumpAndSettle();
  }

  Future<void> closeDialog(WidgetTester tester, AppLocalizations l10n) async {
    await tap(tester, find.text(l10n.cancel));

    await tester.pumpAndSettle();
  }

  testWidgets('Password account displays password field instead of OTP', (
    tester,
  ) async {
    account.passwordAccount = true;

    final l10n = await openDialog(tester);

    expect(find.byType(TextField), findsOneWidget);

    expect(
      tester.widget<TextField>(find.byType(TextField)).obscureText,
      isTrue,
    );

    expect(find.text(l10n.accountDeletionSendCode), findsNothing);

    expect(deleteEnabled(tester, l10n), isFalse);

    await tester.enterText(find.byType(TextField), 'test-password');

    await tester.pump();

    expect(deleteEnabled(tester, l10n), isTrue);

    await closeDialog(tester, l10n);
  });

  testWidgets('Password deletion submits password and closes dialog', (
    tester,
  ) async {
    account.passwordAccount = true;

    final l10n = await openDialog(tester);

    await tester.enterText(find.byType(TextField), 'test-password');

    await tester.pump();

    await tap(tester, deleteButton(l10n));

    await tester.pumpAndSettle();

    expect(account.deletionRequests, 1);
    expect(account.submittedPassword, 'test-password');
    expect(account.submittedCode, isNull);

    expect(dialogResult, isTrue);

    expect(find.byType(AccountDeletionDialog), findsNothing);
  });

  testWidgets('Google account does not automatically request OTP', (
    tester,
  ) async {
    final l10n = await openDialog(tester);

    expect(find.text(l10n.accountDeletionSendCode), findsOneWidget);

    expect(find.text('player@example.test'), findsOneWidget);

    expect(find.byType(TextField), findsNothing);

    expect(account.codeRequests, 0);
    expect(deleteEnabled(tester, l10n), isFalse);

    await closeDialog(tester, l10n);
  });

  testWidgets('Successful code request reveals OTP input', (tester) async {
    final l10n = await openDialog(tester);

    await sendCode(tester, l10n);

    expect(account.codeRequests, 1);

    expect(find.byType(TextField), findsOneWidget);

    expect(find.text(l10n.accountDeletionCodeSent), findsOneWidget);

    expect(find.text(l10n.accountDeletionCodeValidity), findsOneWidget);

    expect(deleteEnabled(tester, l10n), isFalse);

    await closeDialog(tester, l10n);
  });

  testWidgets('OTP input accepts only six numeric digits', (tester) async {
    final l10n = await openDialog(tester);

    await sendCode(tester, l10n);

    final field = find.byType(TextField);

    await tester.enterText(field, '12345');

    await tester.pump();

    expect(deleteEnabled(tester, l10n), isFalse);

    await tester.enterText(field, 'abc1234567');

    await tester.pump();

    expect(tester.widget<TextField>(field).controller!.text, '123456');

    expect(deleteEnabled(tester, l10n), isTrue);

    await closeDialog(tester, l10n);
  });

  testWidgets('Resend remains disabled during 60 second cooldown', (
    tester,
  ) async {
    final l10n = await openDialog(tester);

    await sendCode(tester, l10n);

    final resend = find.byType(OutlinedButton);

    expect(tester.widget<OutlinedButton>(resend).onPressed, isNull);

    expect(find.textContaining(l10n.accountDeletionResendCode), findsOneWidget);

    expect(account.codeRequests, 1);

    await closeDialog(tester, l10n);
  });

  testWidgets('Unverified email cannot request account deletion code', (
    tester,
  ) async {
    account.verified = false;

    final l10n = await openDialog(tester);

    expect(
      find.text(l10n.accountDeletionEmailVerificationRequired),
      findsOneWidget,
    );

    expect(
      tester.widget<OutlinedButton>(find.byType(OutlinedButton)).onPressed,
      isNull,
    );

    expect(account.codeRequests, 0);
    expect(deleteEnabled(tester, l10n), isFalse);

    await closeDialog(tester, l10n);
  });

  testWidgets('Failed code request does not reveal OTP input', (tester) async {
    account.allowCode = false;

    final l10n = await openDialog(tester);

    await sendCode(tester, l10n);

    expect(account.codeRequests, 1);

    expect(find.byType(TextField), findsNothing);

    expect(find.text(l10n.apiEmailDeliveryFailed), findsOneWidget);

    expect(deleteEnabled(tester, l10n), isFalse);

    await closeDialog(tester, l10n);
  });

  testWidgets('Invalid OTP keeps dialog open and session active', (
    tester,
  ) async {
    account.allowDeletion = false;

    final l10n = await openDialog(tester);

    await sendCode(tester, l10n);

    await tester.enterText(find.byType(TextField), '111111');

    await tester.pump();

    await tap(tester, deleteButton(l10n));

    await tester.pumpAndSettle();

    expect(account.deletionRequests, 1);
    expect(account.submittedCode, '111111');

    expect(account.isLoggedIn, isTrue);

    expect(find.text(l10n.accountDeletionCodeInvalid), findsOneWidget);

    expect(find.byType(AccountDeletionDialog), findsOneWidget);

    expect(dialogResult, isNull);

    await closeDialog(tester, l10n);
  });

  testWidgets('Successful OTP deletion closes dialog', (tester) async {
    final l10n = await openDialog(tester);

    await sendCode(tester, l10n);

    await tester.enterText(find.byType(TextField), '123456');

    await tester.pump();

    await tap(tester, deleteButton(l10n));

    await tester.pumpAndSettle();

    expect(account.deletionRequests, 1);
    expect(account.submittedCode, '123456');
    expect(account.submittedPassword, isNull);

    expect(account.isLoggedIn, isFalse);
    expect(dialogResult, isTrue);

    expect(find.byType(AccountDeletionDialog), findsNothing);
  });

  testWidgets('Pending code request disables duplicate requests', (
    tester,
  ) async {
    account.codeGate = Completer<void>();

    final l10n = await openDialog(tester);

    await tap(tester, find.text(l10n.accountDeletionSendCode));

    expect(account.codeRequests, 1);

    final sendButton = find.byType(OutlinedButton);

    expect(tester.widget<OutlinedButton>(sendButton).onPressed, isNull);

    expect(deleteEnabled(tester, l10n), isFalse);

    expect(
      tester
          .widget<TextButton>(find.widgetWithText(TextButton, l10n.cancel))
          .onPressed,
      isNull,
    );

    account.codeGate!.complete();

    await tester.pumpAndSettle();

    expect(account.codeRequests, 1);

    await closeDialog(tester, l10n);
  });

  testWidgets('Session change disables account deletion', (tester) async {
    final l10n = await openDialog(tester);

    await sendCode(tester, l10n);

    await tester.enterText(find.byType(TextField), '123456');

    await tester.pump();

    expect(deleteEnabled(tester, l10n), isTrue);

    account.changeSession();

    await tester.pump();

    expect(deleteEnabled(tester, l10n), isFalse);

    expect(find.text(l10n.sessionChangedReturnToProfile), findsOneWidget);

    expect(account.deletionRequests, 0);

    await closeDialog(tester, l10n);
  });

  // RESPONSIVE_DELETION_MATRIX
  for (final (size, scale) in <(Size, double)>[
    (const Size(320, 640), 1.0),
    (const Size(360, 800), 1.5),
    (const Size(390, 844), 2.0),
    (const Size(844, 390), 1.0),
    (const Size(800, 1024), 1.0),
  ]) {
    for (final passwordAccount in [true, false]) {
      testWidgets('Deletion responsive ${size.width}x${size.height} '
          'scale=$scale password=$passwordAccount', (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        tester.platformDispatcher.textScaleFactorTestValue = scale;

        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

        final semantics = tester.ensureSemantics();

        try {
          account.passwordAccount = passwordAccount;

          final l10n = await openDialog(tester);

          expect(find.byType(AccountDeletionDialog), findsOneWidget);

          expect(
            tester.widget<AlertDialog>(find.byType(AlertDialog)).scrollable,
            isTrue,
          );

          expect(tester.takeException(), isNull);
          expect(deleteEnabled(tester, l10n), isFalse);

          if (passwordAccount) {
            final field = find.byType(TextField);

            await tester.ensureVisible(field);
            await tester.enterText(field, 'test-password');
            await tester.pump();

            expect(deleteEnabled(tester, l10n), isTrue);
          } else {
            final send = find.byType(OutlinedButton);

            await tester.ensureVisible(send);
            await tester.pump();

            expect(tester.getSize(send).height, greaterThanOrEqualTo(48));

            await sendCode(tester, l10n);

            final field = find.byType(TextField);

            await tester.ensureVisible(field);
            await tester.enterText(field, '123456');
            await tester.pump();

            expect(account.codeRequests, 1);
            expect(deleteEnabled(tester, l10n), isTrue);
          }

          final cancel = find.widgetWithText(TextButton, l10n.cancel);

          await tester.ensureVisible(cancel);
          await tester.pump();

          expect(tester.getSize(cancel).height, greaterThanOrEqualTo(48));

          expect(tester.takeException(), isNull);

          await closeDialog(tester, l10n);

          expect(account.deletionRequests, 0);
          expect(account.isLoggedIn, isTrue);

          expect(find.byType(AccountDeletionDialog), findsNothing);

          expect(tester.takeException(), isNull);
        } finally {
          semantics.dispose();
        }
      });
    }
  }
}
