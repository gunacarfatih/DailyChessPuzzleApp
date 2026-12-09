import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../../../core/localization/api_error_localizer.dart';
import '../../../providers/auth_provider.dart';

class RegistrationVerificationPage extends StatefulWidget {
  const RegistrationVerificationPage({
    super.key,
    required this.email,
    this.verificationTicket,
    this.legacyPassword,
  });

  final String email;
  final String? verificationTicket;
  final String? legacyPassword;

  bool get isLegacyVerification => legacyPassword != null;

  @override
  State<RegistrationVerificationPage> createState() =>
      _RegistrationVerificationPageState();
}

class _RegistrationVerificationPageState
    extends State<RegistrationVerificationPage> {
  final _codeController = TextEditingController();

  bool _busy = false;
  String? _message;
  bool _isError = false;

  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
  }

  Future<void> _submit({required bool resend}) async {
    if (_busy) return;

    final code = _codeController.text.trim();

    if (!resend && !RegExp(r'^[0-9]{6}$').hasMatch(code)) {
      return;
    }

    setState(() {
      _busy = true;
      _message = null;
    });

    try {
      final auth = context.read<AuthProvider>();

      final response = widget.isLegacyVerification
          ? (resend
                ? await auth.requestLegacyVerification(
                    email: widget.email,
                    password: widget.legacyPassword!,
                  )
                : await auth.confirmLegacyVerification(
                    email: widget.email,
                    password: widget.legacyPassword!,
                    code: code,
                  ))
          : (resend
                ? await auth.resendRegistrationVerification(
                    verificationTicket: widget.verificationTicket!,
                  )
                : await auth.verifyRegistration(
                    verificationTicket: widget.verificationTicket!,
                    code: code,
                  ));

      if (!mounted) return;

      if (response.success && !resend) {
        Navigator.pop(context, true);
        return;
      }

      if (response.success) {
        _codeController.clear();
      }

      setState(() {
        _isError = !response.success;
        _message = response.success
            ? AppLocalizations.of(context).verificationCodeRequestReceived
            : ApiErrorLocalizer.responseMessage(
                AppLocalizations.of(context),
                response,
                fallback: AppLocalizations.of(context).serverConnectionFailed,
              );
      });
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _isError = true;
        _message = AppLocalizations.of(context).serverConnectionFailed;
      });
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return PopScope(
      canPop: !_busy,
      child: Scaffold(
        appBar: AppBar(title: Text(l10n.verifyEmail)),
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Icon(
                      Icons.mark_email_unread_outlined,
                      size: 64,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                    const SizedBox(height: 24),
                    if (!widget.isLegacyVerification) ...[
                      Text(
                        l10n.mandatoryEmailVerification,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 16),
                    ],
                    Text(
                      widget.email,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 24),
                    TextField(
                      controller: _codeController,
                      enabled: !_busy,
                      keyboardType: TextInputType.number,
                      autofillHints: const [AutofillHints.oneTimeCode],
                      textAlign: TextAlign.center,
                      maxLength: 6,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      decoration: InputDecoration(
                        labelText: l10n.verificationCode,
                        hintText: '000000',
                        counterText: '',
                        border: const OutlineInputBorder(),
                      ),
                      onChanged: (_) => setState(() {}),
                      onSubmitted: (_) => _submit(resend: false),
                    ),
                    const SizedBox(height: 16),
                    if (_message != null) ...[
                      Text(
                        _message!,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: _isError
                              ? Theme.of(context).colorScheme.error
                              : Theme.of(context).colorScheme.primary,
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],
                    FilledButton(
                      onPressed: _busy || _codeController.text.length != 6
                          ? null
                          : () => _submit(resend: false),
                      child: Text(l10n.verifyEmail),
                    ),
                    const SizedBox(height: 12),
                    TextButton.icon(
                      onPressed: _busy ? null : () => _submit(resend: true),
                      icon: const Icon(Icons.refresh),
                      label: Text(l10n.resendCode),
                    ),
                    if (_busy) ...[
                      const SizedBox(height: 16),
                      const Center(child: CircularProgressIndicator()),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
