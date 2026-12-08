import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/localization/api_error_localizer.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../providers/auth_provider.dart';

class AccountDeletionDialog extends StatefulWidget {
  const AccountDeletionDialog({
    super.key,
    required this.auth,
    required this.sessionGeneration,
    required this.userId,
  });

  final AuthProvider auth;
  final int sessionGeneration;
  final int? userId;

  @override
  State<AccountDeletionDialog> createState() => _AccountDeletionDialogState();
}

class _AccountDeletionDialogState extends State<AccountDeletionDialog> {
  final _passwordController = TextEditingController();
  final _codeController = TextEditingController();

  Timer? _timer;
  DateTime? _resendAvailableAt;

  bool _isSendingCode = false;
  bool _isDeleting = false;
  bool _codeSent = false;

  int _remainingSeconds = 0;

  String? _errorMessage;

  late final bool _hasPassword;

  bool get _isBusy => _isSendingCode || _isDeleting;

  bool get _isCurrentSession =>
      widget.auth.isLoggedIn &&
      widget.auth.userId == widget.userId &&
      widget.auth.sessionGeneration == widget.sessionGeneration;

  bool get _canDelete =>
      !_isBusy &&
      _isCurrentSession &&
      (_hasPassword
          ? _passwordController.text.isNotEmpty
          : _codeSent && RegExp(r'^[0-9]{6}$').hasMatch(_codeController.text));

  @override
  void initState() {
    super.initState();

    _hasPassword = widget.auth.hasPassword;

    widget.auth.addListener(_handleAuthChanged);
  }

  void _handleAuthChanged() {
    if (!mounted || _isDeleting) return;

    setState(() {});
  }

  void _startCountdown(int seconds) {
    _timer?.cancel();

    _resendAvailableAt = DateTime.now().add(Duration(seconds: seconds));

    _remainingSeconds = seconds;

    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }

      final milliseconds = _resendAvailableAt!
          .difference(DateTime.now())
          .inMilliseconds;

      final remaining = milliseconds <= 0 ? 0 : (milliseconds / 1000).ceil();

      setState(() {
        _remainingSeconds = remaining;
      });

      if (remaining == 0) {
        timer.cancel();
      }
    });
  }

  Future<void> _sendCode() async {
    if (_isBusy ||
        !_isCurrentSession ||
        _hasPassword ||
        _remainingSeconds > 0) {
      return;
    }

    final l10n = AppLocalizations.of(context);

    if (!widget.auth.emailVerified) {
      setState(() {
        _errorMessage = l10n.accountDeletionEmailVerificationRequired;
      });

      return;
    }

    setState(() {
      _isSendingCode = true;
      _errorMessage = null;
    });

    try {
      final result = await widget.auth.requestAccountDeletionCode();

      if (!mounted || !_isCurrentSession) return;

      if (result.success) {
        final resendAfter = result.data?['resendAfterSeconds'];

        final seconds = resendAfter is int && resendAfter > 0
            ? resendAfter
            : 60;

        setState(() {
          _codeSent = true;
          _codeController.clear();
          _startCountdown(seconds);
        });
      } else {
        setState(() {
          _errorMessage = ApiErrorLocalizer.responseMessage(
            l10n,
            result,
            fallback: l10n.accountDeletionFailed,
          );
        });
      }
    } catch (error) {
      if (!mounted || !_isCurrentSession) return;

      setState(() {
        _errorMessage = ApiErrorLocalizer.exceptionMessage(
          l10n,
          error,
          fallback: l10n.accountDeletionRetry,
        );
      });
    } finally {
      if (mounted) {
        setState(() {
          _isSendingCode = false;
        });
      }
    }
  }

  Future<void> _deleteAccount() async {
    if (!_canDelete) return;

    final l10n = AppLocalizations.of(context);

    setState(() {
      _isDeleting = true;
      _errorMessage = null;
    });

    try {
      final result = await widget.auth.deleteAccount(
        currentPassword: _hasPassword ? _passwordController.text : null,
        verificationCode: _hasPassword ? null : _codeController.text.trim(),
      );

      if (!mounted) return;

      if (result.success) {
        Navigator.of(context).pop(true);
        return;
      }

      if (!_isCurrentSession) return;

      setState(() {
        _errorMessage = ApiErrorLocalizer.responseMessage(
          l10n,
          result,
          fallback: l10n.accountDeletionFailed,
        );
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _errorMessage = ApiErrorLocalizer.exceptionMessage(
          l10n,
          error,
          fallback: l10n.accountDeletionRetry,
        );
      });
    } finally {
      if (mounted) {
        setState(() {
          _isDeleting = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    final resendLabel = _codeSent
        ? l10n.accountDeletionResendCode
        : l10n.accountDeletionSendCode;

    return PopScope(
      canPop: !_isBusy,
      child: AlertDialog(
        scrollable: true,
        insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
        title: Text(l10n.deleteAccountConfirmation),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Icon(
              Icons.warning_amber_rounded,
              color: Colors.redAccent,
              size: 44,
            ),

            const SizedBox(height: 16),

            Text(l10n.deleteAccountWarning),

            const SizedBox(height: 20),

            if (_hasPassword)
              TextField(
                controller: _passwordController,
                obscureText: true,
                enabled: !_isBusy && _isCurrentSession,
                autocorrect: false,
                enableSuggestions: false,
                decoration: InputDecoration(
                  labelText: l10n.currentPassword,
                  prefixIcon: const Icon(Icons.lock_outline),
                  border: const OutlineInputBorder(),
                ),
                onChanged: (_) => setState(() {}),
              )
            else ...[
              Text(l10n.accountDeletionCodeDescription),

              const SizedBox(height: 12),

              Row(
                children: [
                  const Icon(Icons.email_outlined, size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      widget.auth.email ?? '-',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 16),

              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(48, 48),
                ),
                onPressed:
                    _isBusy ||
                        !_isCurrentSession ||
                        _remainingSeconds > 0 ||
                        !widget.auth.emailVerified
                    ? null
                    : _sendCode,
                icon: _isSendingCode
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.send_outlined),
                label: Text(
                  _isSendingCode
                      ? l10n.accountDeletionSendingCode
                      : _remainingSeconds > 0
                      ? '$resendLabel '
                            '($_remainingSeconds s)'
                      : resendLabel,
                ),
              ),

              if (!widget.auth.emailVerified) ...[
                const SizedBox(height: 12),
                Text(
                  l10n.accountDeletionEmailVerificationRequired,
                  style: const TextStyle(color: Colors.redAccent),
                ),
              ],

              if (_codeSent) ...[
                const SizedBox(height: 12),

                Text(
                  l10n.accountDeletionCodeSent,
                  style: const TextStyle(color: Color(0xFFB7D7A8)),
                ),

                const SizedBox(height: 16),

                TextField(
                  controller: _codeController,
                  enabled: !_isBusy && _isCurrentSession,
                  keyboardType: TextInputType.number,
                  autofillHints: const [AutofillHints.oneTimeCode],
                  maxLength: 6,
                  textAlign: TextAlign.center,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  style: const TextStyle(
                    fontSize: 24,
                    letterSpacing: 8,
                    fontWeight: FontWeight.bold,
                  ),
                  decoration: InputDecoration(
                    labelText: l10n.accountDeletionCodeLabel,
                    counterText: '',
                    border: const OutlineInputBorder(),
                  ),
                  onChanged: (_) => setState(() {}),
                ),

                const SizedBox(height: 8),

                Text(
                  l10n.accountDeletionCodeValidity,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ],

            if (!_isCurrentSession && !_isDeleting) ...[
              const SizedBox(height: 12),
              Text(
                l10n.sessionChangedReturnToProfile,
                style: const TextStyle(color: Colors.redAccent),
              ),
            ],

            if (_errorMessage != null) ...[
              const SizedBox(height: 16),

              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.red.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: Colors.red.withValues(alpha: 0.35)),
                ),
                child: Text(
                  _errorMessage!,
                  style: const TextStyle(color: Colors.redAccent),
                ),
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
            style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
            onPressed: _isBusy ? null : () => Navigator.of(context).pop(false),
            child: Text(l10n.cancel),
          ),

          FilledButton(
            onPressed: _canDelete ? _deleteAccount : null,
            style: FilledButton.styleFrom(
              minimumSize: const Size(48, 48),
              backgroundColor: Colors.red.shade700,
              foregroundColor: Colors.white,
            ),
            child: _isDeleting
                ? Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                      const SizedBox(width: 8),
                      Flexible(child: Text(l10n.accountDeletionDeleting)),
                    ],
                  )
                : Text(l10n.deleteAccount),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    widget.auth.removeListener(_handleAuthChanged);

    _timer?.cancel();

    _passwordController.dispose();
    _codeController.dispose();

    super.dispose();
  }
}
