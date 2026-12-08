import '../../../l10n/generated/app_localizations.dart';
import '../../../core/localization/api_error_localizer.dart';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../providers/auth_provider.dart';

class PasswordResetPage extends StatefulWidget {
  const PasswordResetPage({super.key});

  @override
  State<PasswordResetPage> createState() => _PasswordResetPageState();
}

class _PasswordResetPageState extends State<PasswordResetPage> {
  final _email = TextEditingController();
  final _code = TextEditingController();
  final _password = TextEditingController();
  bool _codeRequested = false;

  @override
  void dispose() {
    _email.dispose();
    _code.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _requestCode() async {
    final result = await context.read<AuthProvider>().requestPasswordReset(
      email: _email.text,
    );
    if (!mounted) return;
    if (!result.success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            ApiErrorLocalizer.responseMessage(
              AppLocalizations.of(context),
              result,
              fallback: AppLocalizations.of(context).requestSendFailed,
            ),
          ),
        ),
      );
      return;
    }
    setState(() => _codeRequested = true);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(AppLocalizations.of(context).passwordResetCodeSent),
      ),
    );
  }

  Future<void> _resetPassword() async {
    final result = await context.read<AuthProvider>().resetPassword(
      email: _email.text,
      code: _code.text,
      newPassword: _password.text,
    );
    if (!mounted) return;
    if (result.success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.of(context).passwordResetSuccess),
        ),
      );
      Navigator.pop(context);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            ApiErrorLocalizer.responseMessage(
              AppLocalizations.of(context),
              result,
              fallback: AppLocalizations.of(context).passwordResetFailed,
            ),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isLoading = context.watch<AuthProvider>().isLoading;
    return Scaffold(
      appBar: AppBar(title: Text(AppLocalizations.of(context).forgotPassword)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            TextField(
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              decoration: InputDecoration(
                labelText: AppLocalizations.of(context).email,
              ),
            ),
            if (_codeRequested) ...[
              const SizedBox(height: 16),
              TextField(
                controller: _code,
                keyboardType: TextInputType.number,
                maxLength: 6,
                decoration: InputDecoration(
                  labelText: AppLocalizations.of(context).emailSixDigitCode,
                ),
              ),
              TextField(
                controller: _password,
                obscureText: true,
                decoration: InputDecoration(
                  labelText: AppLocalizations.of(context).newPassword,
                ),
              ),
            ],
            const SizedBox(height: 20),
            FilledButton(
              style: FilledButton.styleFrom(minimumSize: const Size(48, 48)),
              onPressed: isLoading
                  ? null
                  : (_codeRequested ? _resetPassword : _requestCode),
              child: Text(
                isLoading
                    ? AppLocalizations.of(context).pleaseWait
                    : (_codeRequested
                          ? AppLocalizations.of(context).updatePassword
                          : AppLocalizations.of(context).sendPasswordResetCode),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
