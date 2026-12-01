import '../../../l10n/generated/app_localizations.dart';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../providers/auth_provider.dart';

class PasswordManagementPage extends StatefulWidget {
  final bool hasPassword;

  const PasswordManagementPage({super.key, required this.hasPassword});

  @override
  State<PasswordManagementPage> createState() => _PasswordManagementPageState();
}

class _PasswordManagementPageState extends State<PasswordManagementPage> {
  final TextEditingController _currentPasswordController =
      TextEditingController();

  final TextEditingController _newPasswordController = TextEditingController();

  final TextEditingController _confirmPasswordController =
      TextEditingController();

  bool _obscureCurrentPassword = true;
  bool _obscureNewPassword = true;
  bool _obscureConfirmPassword = true;

  @override
  void dispose() {
    _currentPasswordController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  String get _pageTitle => widget.hasPassword
      ? AppLocalizations.of(context).changePassword
      : AppLocalizations.of(context).setPassword;

  Future<void> _submit() async {
    final currentPassword = _currentPasswordController.text;
    final newPassword = _newPasswordController.text;
    final confirmPassword = _confirmPasswordController.text;

    if (widget.hasPassword && currentPassword.isEmpty) {
      _showMessage(AppLocalizations.of(context).currentPasswordRequired);
      return;
    }

    if (newPassword.length < 8 || newPassword.length > 128) {
      _showMessage(AppLocalizations.of(context).newPasswordLength);
      return;
    }

    if (confirmPassword != newPassword) {
      _showMessage(AppLocalizations.of(context).newPasswordsDoNotMatch);
      return;
    }

    if (widget.hasPassword && currentPassword == newPassword) {
      _showMessage(AppLocalizations.of(context).newPasswordMustDiffer);
      return;
    }

    try {
      final authProvider = context.read<AuthProvider>();

      final result = widget.hasPassword
          ? await authProvider.changePassword(
              currentPassword: currentPassword,
              newPassword: newPassword,
            )
          : await authProvider.setPassword(newPassword: newPassword);

      if (!mounted) return;

      if (!result.success) {
        _showMessage(
          result.message ??
              AppLocalizations.of(context).passwordOperationFailed,
        );
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.hasPassword
                ? AppLocalizations.of(context).passwordChangedSignInAgain
                : AppLocalizations.of(context).passwordSetSuccess,
          ),
          backgroundColor: Colors.green,
        ),
      );

      Navigator.pop(context, true);
    } on DioException catch (error) {
      if (!mounted) return;

      _showMessage(_getDioErrorMessage(error));
    } catch (error) {
      if (!mounted) return;

      _showMessage(AppLocalizations.of(context).passwordOperationError);
    }
  }

  String _getDioErrorMessage(DioException error) {
    final responseData = error.response?.data;

    if (responseData is Map) {
      final message = responseData['message']?.toString();

      if (message != null && message.isNotEmpty) {
        return _translateErrorMessage(message);
      }

      final errors = responseData['errors'];

      if (errors is List && errors.isNotEmpty) {
        return errors.first.toString();
      }
    }

    if (error.response?.statusCode == 401) {
      return AppLocalizations.of(context).invalidPasswordOrSession;
    }

    if (error.response?.statusCode == 400) {
      return AppLocalizations.of(context).invalidSubmittedData;
    }

    return AppLocalizations.of(context).serverUnreachable;
  }

  String _translateErrorMessage(String message) {
    switch (message) {
      case 'INVALID_CURRENT_PASSWORD':
        return AppLocalizations.of(context).invalidCurrentPassword;
      case 'PASSWORD_ALREADY_SET':
        return AppLocalizations.of(context).passwordAlreadySet;
      case 'PASSWORD_NOT_SET':
        return AppLocalizations.of(context).passwordNotSet;
      case 'USER_NOT_FOUND':
        return AppLocalizations.of(context).userNotFound;
      case 'INVALID_AUTHENTICATED_USER':
        return AppLocalizations.of(context).invalidSessionSignInAgain;
      default:
        return message;
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.red),
    );
  }

  Widget _buildPasswordField({
    required TextEditingController controller,
    required String label,
    required bool obscureText,
    required VoidCallback onVisibilityChanged,
    required bool isLoading,
  }) {
    return TextField(
      controller: controller,
      obscureText: obscureText,
      enabled: !isLoading,
      textInputAction: TextInputAction.next,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: const Icon(Icons.lock_outline),
        suffixIcon: IconButton(
          onPressed: isLoading ? null : onVisibilityChanged,
          icon: Icon(obscureText ? Icons.visibility : Icons.visibility_off),
        ),
        filled: true,
        fillColor: const Color(0xFF1B2923),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isLoading = context.watch<AuthProvider>().isLoading;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          _pageTitle,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(22),
          children: [
            Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                color: const Color(0xFF26382D),
                borderRadius: BorderRadius.circular(18),
              ),
              child: Column(
                children: [
                  const Icon(
                    Icons.lock_reset,
                    size: 52,
                    color: Color(0xFFB7D7A8),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    _pageTitle,
                    style: const TextStyle(
                      fontSize: 21,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    widget.hasPassword
                        ? AppLocalizations.of(context).changePasswordDescription
                        : AppLocalizations.of(context).setPasswordDescription,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 13,
                      height: 1.5,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 26),

            if (widget.hasPassword) ...[
              _buildPasswordField(
                controller: _currentPasswordController,
                label: AppLocalizations.of(context).currentPassword,
                obscureText: _obscureCurrentPassword,
                isLoading: isLoading,
                onVisibilityChanged: () {
                  setState(() {
                    _obscureCurrentPassword = !_obscureCurrentPassword;
                  });
                },
              ),
              const SizedBox(height: 16),
            ],

            _buildPasswordField(
              controller: _newPasswordController,
              label: AppLocalizations.of(context).newPassword,
              obscureText: _obscureNewPassword,
              isLoading: isLoading,
              onVisibilityChanged: () {
                setState(() {
                  _obscureNewPassword = !_obscureNewPassword;
                });
              },
            ),

            const SizedBox(height: 16),

            _buildPasswordField(
              controller: _confirmPasswordController,
              label: AppLocalizations.of(context).confirmNewPassword,
              obscureText: _obscureConfirmPassword,
              isLoading: isLoading,
              onVisibilityChanged: () {
                setState(() {
                  _obscureConfirmPassword = !_obscureConfirmPassword;
                });
              },
            ),

            const SizedBox(height: 12),

            Text(
              AppLocalizations.of(context).passwordLengthDescription,
              style: TextStyle(color: Colors.white54, fontSize: 12),
            ),

            const SizedBox(height: 26),

            SizedBox(
              height: 52,
              child: ElevatedButton(
                onPressed: isLoading ? null : _submit,
                child: isLoading
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(_pageTitle),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
