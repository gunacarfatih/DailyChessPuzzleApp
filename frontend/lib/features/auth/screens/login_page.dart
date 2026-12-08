import '../../../l10n/generated/app_localizations.dart';
import '../../../core/localization/api_error_localizer.dart';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../providers/auth_provider.dart';
import 'register_page.dart';
import 'password_reset_page.dart';
import 'registration_verification_page.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final TextEditingController _emailController = TextEditingController();

  final TextEditingController _passwordController = TextEditingController();

  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  bool _obscurePassword = true;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    try {
      final response = await context.read<AuthProvider>().login(
        email: _emailController.text.trim(),
        password: _passwordController.text,
      );

      if (!mounted) return;

      if (response.success && response.data != null) {
        _showSuccess(AppLocalizations.of(context).loginSuccess);
        Navigator.pop(context, true);
      } else if (response.errorCode == 'EMAIL_VERIFICATION_REQUIRED') {
        final email = _emailController.text.trim();
        final password = _passwordController.text;

        final request = await context
            .read<AuthProvider>()
            .requestLegacyVerification(email: email, password: password);

        if (!mounted) return;

        if (!request.success &&
            request.errorCode != 'EMAIL_VERIFICATION_RESEND_COOLDOWN') {
          _showError(
            ApiErrorLocalizer.responseMessage(
              AppLocalizations.of(context),
              request,
              fallback: AppLocalizations.of(context).serverConnectionFailed,
            ),
          );
          return;
        }

        _passwordController.clear();

        final verified = await Navigator.push<bool>(
          context,
          MaterialPageRoute(
            builder: (_) => RegistrationVerificationPage(
              email: email,
              legacyPassword: password,
            ),
          ),
        );

        if (!mounted) return;

        if (verified == true) {
          _showSuccess(AppLocalizations.of(context).emailVerificationSuccess);
        }
      } else {
        _showError(
          ApiErrorLocalizer.responseMessage(
            AppLocalizations.of(context),
            response,
            fallback: AppLocalizations.of(context).loginFailed,
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      _showError(_getExceptionMessage(e));
    }
  }

  Future<void> _loginWithGoogle() async {
    try {
      final response = await context.read<AuthProvider>().loginWithGoogle();

      if (!mounted) return;

      if (response.success && response.data != null) {
        _showSuccess(AppLocalizations.of(context).googleLoginSuccess);
        Navigator.pop(context, true);
      } else {
        _showError(
          ApiErrorLocalizer.responseMessage(
            AppLocalizations.of(context),
            response,
            fallback: AppLocalizations.of(context).googleLoginFailed,
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      _showError(_getGoogleExceptionMessage(e));
    }
  }

  String _getExceptionMessage(Object error) {
    return ApiErrorLocalizer.exceptionMessage(
      AppLocalizations.of(context),
      error,
      fallback: AppLocalizations.of(context).serverConnectionFailed,
    );
  }

  String _getGoogleExceptionMessage(Object error) {
    return ApiErrorLocalizer.exceptionMessage(
      AppLocalizations.of(context),
      error,
      fallback: AppLocalizations.of(context).googleLoginRetry,
    );
  }

  void _showSuccess(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.green),
    );
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.red),
    );
  }

  Future<void> _openRegisterPage() async {
    await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const RegisterPage()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isLoading = context.watch<AuthProvider>().isLoading;
    return Scaffold(
      appBar: AppBar(title: Text(AppLocalizations.of(context).login)),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Icon(Icons.person, size: 76, color: Colors.amber),

                  const SizedBox(height: 20),

                  Text(
                    AppLocalizations.of(context).welcomeBack,
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold),
                  ),

                  const SizedBox(height: 8),

                  Text(
                    AppLocalizations.of(context).loginDescription,
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.grey.shade400),
                  ),

                  const SizedBox(height: 32),

                  TextFormField(
                    controller: _emailController,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.next,
                    decoration: InputDecoration(
                      labelText: AppLocalizations.of(context).email,
                      prefixIcon: Icon(Icons.email_outlined),
                      border: OutlineInputBorder(),
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return AppLocalizations.of(context).emailRequired;
                      }

                      if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
                          .hasMatch(value.trim())) {
                        return AppLocalizations.of(context).invalidEmail;
                      }

                      return null;
                    },
                  ),

                  const SizedBox(height: 18),

                  TextFormField(
                    controller: _passwordController,
                    obscureText: _obscurePassword,
                    textInputAction: TextInputAction.done,
                    onFieldSubmitted: (_) {
                      if (!isLoading) _login();
                    },
                    decoration: InputDecoration(
                      labelText: AppLocalizations.of(context).password,
                      prefixIcon: const Icon(Icons.lock_outline),
                      border: const OutlineInputBorder(),
                      suffixIcon: IconButton(
                        icon: Icon(
                          _obscurePassword
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                        ),
                        onPressed: () {
                          setState(() {
                            _obscurePassword = !_obscurePassword;
                          });
                        },
                      ),
                    ),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return AppLocalizations.of(context).passwordRequired;
                      }

                      return null;
                    },
                  ),

                  const SizedBox(height: 26),

                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: isLoading
                          ? null
                          : () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const PasswordResetPage(),
                              ),
                            ),
                      child: Text(AppLocalizations.of(context).forgotPassword),
                    ),
                  ),

                  ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 52),
                    child: ElevatedButton(
                      onPressed: isLoading ? null : _login,
                      child: isLoading
                          ? const SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Text(
                              AppLocalizations.of(context).login,
                              style: TextStyle(fontSize: 16),
                            ),
                    ),
                  ),

                  const SizedBox(height: 20),

                  Row(
                    children: [
                      Expanded(child: Divider(color: Colors.grey.shade500)),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        child: Text(
                          AppLocalizations.of(context).or,
                          style: TextStyle(color: Colors.grey.shade500),
                        ),
                      ),
                      Expanded(child: Divider(color: Colors.grey.shade500)),
                    ],
                  ),

                  const SizedBox(height: 20),

                  ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 52),
                    child: OutlinedButton.icon(
                      onPressed: isLoading ? null : _loginWithGoogle,
                      icon: const Icon(Icons.g_mobiledata, size: 30),
                      label: Text(
                        AppLocalizations.of(context).signInWithGoogle,
                        style: TextStyle(fontSize: 16),
                      ),
                    ),
                  ),

                  const SizedBox(height: 20),

                  Wrap(
                    alignment: WrapAlignment.center,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 4,
                    runSpacing: 4,
                    children: [
                      Text(AppLocalizations.of(context).noAccountYet),
                      TextButton(
                        onPressed: isLoading ? null : _openRegisterPage,
                        child: Text(AppLocalizations.of(context).register),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
