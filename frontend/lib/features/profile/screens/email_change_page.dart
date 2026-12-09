import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../../providers/auth_provider.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../core/localization/api_error_localizer.dart';

class EmailChangePage extends StatefulWidget {
  const EmailChangePage({super.key});

  @override
  State<EmailChangePage> createState() => _EmailChangePageState();
}

class _EmailChangePageState extends State<EmailChangePage> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _codeController = TextEditingController();

  late final int _sessionGeneration;
  late final int? _userId;

  bool _busy = false;
  bool _codeRequested = false;
  bool _obscurePassword = true;

  String? _message;
  bool _isError = false;

  @override
  void initState() {
    super.initState();

    final auth = context.read<AuthProvider>();
    _sessionGeneration = auth.sessionGeneration;
    _userId = auth.userId;
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _codeController.dispose();
    super.dispose();
  }

  bool _isCurrentSession(AuthProvider auth) {
    return auth.isLoggedIn &&
        auth.emailVerified &&
        auth.hasPassword &&
        !auth.hasGoogleAccount &&
        auth.userId == _userId &&
        auth.sessionGeneration == _sessionGeneration;
  }

  void _showMessage(String message, {bool error = false}) {
    if (!mounted) return;

    setState(() {
      _message = message;
      _isError = error;
    });
  }

  Future<void> _submit({required bool confirm}) async {
    if (_busy) return;

    final auth = context.read<AuthProvider>();
    final l10n = AppLocalizations.of(context);

    if (!_isCurrentSession(auth)) {
      _showMessage(l10n.sessionChangedReturnToProfile, error: true);
      return;
    }

    final email = _emailController.text.trim();
    final password = _passwordController.text;
    final code = _codeController.text.trim();

    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email) ||
        email.length > 254 ||
        password.isEmpty) {
      _showMessage(l10n.invalidEmailChangeInput, error: true);
      return;
    }

    if (confirm && !RegExp(r'^[0-9]{6}$').hasMatch(code)) {
      _showMessage(l10n.verificationCodeRequired, error: true);
      return;
    }

    setState(() {
      _busy = true;
      _message = null;
    });

    try {
      final result = confirm
          ? await auth.confirmEmailChange(
              newEmail: email,
              currentPassword: password,
              code: code,
            )
          : await auth.requestEmailChange(
              newEmail: email,
              currentPassword: password,
            );

      if (!mounted) return;

      if (result.success && confirm) {
        _passwordController.clear();
        _codeController.clear();

        Navigator.pop(context, true);
        return;
      }

      if (!_isCurrentSession(auth)) {
        _showMessage(l10n.sessionChangedReturnToProfile, error: true);
        return;
      }

      if (result.success) {
        _codeController.clear();

        setState(() {
          _codeRequested = true;
        });

        _showMessage(l10n.verificationCodeRequestReceived);
      } else {
        _showMessage(
          ApiErrorLocalizer.responseMessage(
            l10n,
            result,
            fallback: l10n.serverConnectionFailed,
          ),
          error: true,
        );
      }
    } catch (_) {
      if (!mounted) return;

      _showMessage(l10n.serverConnectionFailed, error: true);
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  void _resetRequest() {
    if (_busy) return;

    _codeController.clear();

    setState(() {
      _codeRequested = false;
      _message = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final l10n = AppLocalizations.of(context);

    final current = _isCurrentSession(auth);
    final disabled = _busy || !current;

    return PopScope(
      canPop: !_busy,
      child: Scaffold(
        appBar: AppBar(title: Text(l10n.changeEmail)),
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
                      Icons.mark_email_read_outlined,
                      size: 64,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                    const SizedBox(height: 24),
                    Text(auth.email ?? '', textAlign: TextAlign.center),
                    const SizedBox(height: 24),
                    TextField(
                      controller: _emailController,
                      enabled: !disabled && !_codeRequested,
                      keyboardType: TextInputType.emailAddress,
                      autocorrect: false,
                      maxLength: 254,
                      decoration: InputDecoration(
                        labelText: l10n.newEmail,
                        counterText: '',
                        border: const OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: _passwordController,
                      enabled: !disabled,
                      obscureText: _obscurePassword,
                      autocorrect: false,
                      enableSuggestions: false,
                      decoration: InputDecoration(
                        labelText: l10n.currentPassword,
                        border: const OutlineInputBorder(),
                        suffixIcon: IconButton(
                          onPressed: disabled
                              ? null
                              : () => setState(() {
                                  _obscurePassword = !_obscurePassword;
                                }),
                          icon: Icon(
                            _obscurePassword
                                ? Icons.visibility_outlined
                                : Icons.visibility_off_outlined,
                          ),
                        ),
                      ),
                    ),
                    if (_codeRequested) ...[
                      const SizedBox(height: 16),
                      TextField(
                        controller: _codeController,
                        enabled: !disabled,
                        keyboardType: TextInputType.number,
                        maxLength: 6,
                        autofillHints: const [AutofillHints.oneTimeCode],
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                        decoration: InputDecoration(
                          labelText: l10n.verificationCode,
                          hintText: '000000',
                          counterText: '',
                          border: const OutlineInputBorder(),
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),
                    if (!current)
                      Text(
                        l10n.sessionChangedReturnToProfile,
                        textAlign: TextAlign.center,
                      ),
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
                      onPressed: disabled
                          ? null
                          : () => _submit(confirm: _codeRequested),
                      child: Text(
                        _codeRequested ? l10n.verifyEmail : l10n.continueAction,
                      ),
                    ),
                    if (_codeRequested) ...[
                      TextButton(
                        onPressed: disabled
                            ? null
                            : () => _submit(confirm: false),
                        child: Text(l10n.resendCode),
                      ),
                      TextButton(
                        onPressed: disabled ? null : _resetRequest,
                        child: Text(l10n.cancel),
                      ),
                    ],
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
