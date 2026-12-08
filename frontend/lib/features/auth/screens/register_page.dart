import '../../../l10n/generated/app_localizations.dart';
import '../../../core/localization/api_error_localizer.dart';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../providers/auth_provider.dart';
import 'registration_verification_page.dart';

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  final TextEditingController _usernameController = TextEditingController();
  final TextEditingController _firstNameController = TextEditingController();
  final TextEditingController _lastNameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmPasswordController =
      TextEditingController();

  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;

  @override
  void dispose() {
    _usernameController.dispose();
    _firstNameController.dispose();
    _lastNameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _register() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    try {
      final response = await context.read<AuthProvider>().register(
        username: _usernameController.text.trim(),
        firstName: _firstNameController.text.trim(),
        lastName: _lastNameController.text.trim(),
        email: _emailController.text.trim(),
        password: _passwordController.text,
      );

      if (!mounted) return;

      if (response.success) {
        final ticket = response.data?['verificationTicket'];

        if (ticket is! String || ticket.isEmpty) {
          _showError(AppLocalizations.of(context).registrationFailed);
          return;
        }

        _passwordController.clear();
        _confirmPasswordController.clear();

        final verified = await Navigator.push<bool>(
          context,
          MaterialPageRoute(
            builder: (_) => RegistrationVerificationPage(
              email: _emailController.text.trim(),
              verificationTicket: ticket,
            ),
          ),
        );

        if (!mounted) return;

        if (verified == true) {
          _showInfo(AppLocalizations.of(context).registrationSuccess);

          Navigator.pop(context, true);
        }
      } else {
        _showError(
          ApiErrorLocalizer.responseMessage(
            AppLocalizations.of(context),
            response,
            fallback: AppLocalizations.of(context).registrationFailed,
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;

      _showError(AppLocalizations.of(context).serverConnectionFailed);
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.red),
    );
  }

  void _showInfo(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.green),
    );
  }

  String? _validateName(String? value, String fieldName) {
    final name = value?.trim() ?? '';

    if (name.isEmpty) {
      return fieldName == 'firstName'
          ? AppLocalizations.of(context).firstNameRequired
          : AppLocalizations.of(context).lastNameRequired;
    }

    if (name.length > 50) {
      return fieldName == 'firstName'
          ? AppLocalizations.of(context).firstNameLength
          : AppLocalizations.of(context).lastNameLength;
    }

    return null;
  }

  @override
  Widget build(BuildContext context) {
    final isLoading = context.watch<AuthProvider>().isLoading;

    return Scaffold(
      appBar: AppBar(title: Text(AppLocalizations.of(context).createAccount)),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Icon(
                    Icons.person_add_alt_1,
                    size: 72,
                    color: Colors.amber,
                  ),

                  const SizedBox(height: 20),

                  Text(
                    AppLocalizations.of(context).joinUs,
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold),
                  ),

                  const SizedBox(height: 8),

                  Text(
                    AppLocalizations.of(context).registrationDescription,
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.grey.shade400),
                  ),

                  const SizedBox(height: 30),

                  // Kullanıcı adı
                  TextFormField(
                    controller: _usernameController,
                    textCapitalization: TextCapitalization.none,
                    textInputAction: TextInputAction.next,
                    decoration: InputDecoration(
                      labelText: AppLocalizations.of(context).username,
                      prefixIcon: Icon(Icons.person_outline),
                      border: OutlineInputBorder(),
                    ),
                    validator: (value) {
                      final username = value?.trim() ?? '';

                      if (username.isEmpty) {
                        return AppLocalizations.of(context).usernameRequired;
                      }

                      if (username.length < 3 || username.length > 50) {
                        return AppLocalizations.of(context).usernameLength;
                      }

                      return null;
                    },
                  ),

                  const SizedBox(height: 16),

                  // Ad
                  TextFormField(
                    controller: _firstNameController,
                    textCapitalization: TextCapitalization.words,
                    textInputAction: TextInputAction.next,
                    decoration: InputDecoration(
                      labelText: AppLocalizations.of(context).firstName,
                      prefixIcon: Icon(Icons.badge_outlined),
                      border: OutlineInputBorder(),
                    ),
                    validator: (value) => _validateName(value, 'firstName'),
                  ),

                  const SizedBox(height: 16),

                  // Soyad
                  TextFormField(
                    controller: _lastNameController,
                    textCapitalization: TextCapitalization.words,
                    textInputAction: TextInputAction.next,
                    decoration: InputDecoration(
                      labelText: AppLocalizations.of(context).lastName,
                      prefixIcon: Icon(Icons.badge_outlined),
                      border: OutlineInputBorder(),
                    ),
                    validator: (value) => _validateName(value, 'lastName'),
                  ),

                  const SizedBox(height: 16),

                  // E-posta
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
                      final email = value?.trim() ?? '';

                      if (email.isEmpty) {
                        return AppLocalizations.of(context).emailRequired;
                      }

                      if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
                          .hasMatch(email)) {
                        return AppLocalizations.of(context).invalidEmail;
                      }

                      return null;
                    },
                  ),

                  const SizedBox(height: 16),

                  // Şifre
                  TextFormField(
                    controller: _passwordController,
                    obscureText: _obscurePassword,
                    textInputAction: TextInputAction.next,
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

                      if (value.length < 8 || value.length > 128) {
                        return AppLocalizations.of(context).passwordLength;
                      }

                      return null;
                    },
                  ),

                  const SizedBox(height: 16),

                  // Şifre tekrar
                  TextFormField(
                    controller: _confirmPasswordController,
                    obscureText: _obscureConfirmPassword,
                    textInputAction: TextInputAction.done,
                    onFieldSubmitted: (_) {
                      if (!isLoading) _register();
                    },
                    decoration: InputDecoration(
                      labelText: AppLocalizations.of(context).confirmPassword,
                      prefixIcon: const Icon(Icons.lock_outline),
                      border: const OutlineInputBorder(),
                      suffixIcon: IconButton(
                        icon: Icon(
                          _obscureConfirmPassword
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                        ),
                        onPressed: () {
                          setState(() {
                            _obscureConfirmPassword = !_obscureConfirmPassword;
                          });
                        },
                      ),
                    ),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return AppLocalizations.of(context)
                            .confirmPasswordRequired;
                      }

                      if (value != _passwordController.text) {
                        return AppLocalizations.of(context).passwordsDoNotMatch;
                      }

                      return null;
                    },
                  ),

                  const SizedBox(height: 26),

                  ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 52),
                    child: ElevatedButton(
                      onPressed: isLoading ? null : _register,
                      child: isLoading
                          ? const SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Text(
                              AppLocalizations.of(context).createAccount,
                              style: TextStyle(fontSize: 16),
                            ),
                    ),
                  ),

                  const SizedBox(height: 16),

                  Text(
                    AppLocalizations.of(context).guestProgressSeparate,
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.grey.shade400, fontSize: 12),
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
