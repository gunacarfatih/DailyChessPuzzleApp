import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../providers/auth_provider.dart';
import '../../../providers/locale_provider.dart';
import '../../../core/widgets/language_picker.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../core/localization/api_error_localizer.dart';
import '../../../core/constants/country_catalog.dart';
import '../../../core/localization/country_names.dart';
import '../../../core/widgets/country_picker.dart';
import '../../auth/screens/email_verification_page.dart';
import 'password_management_page.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({
    super.key,
    required this.userId,
    required this.sessionGeneration,
    this.onAuthChanged,
    this.guestIdentity,
  });
  final String? guestIdentity;
  final int? userId;
  final int sessionGeneration;
  final Future<void> Function()? onAuthChanged;
  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  bool _isLoggingOut = false;
  bool _isUpdatingCountry = false;
  bool _isSelectingLanguage = false;

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final l10n = AppLocalizations.of(context);
    final current =
        auth.isLoggedIn &&
        auth.userId == widget.userId &&
        auth.sessionGeneration == widget.sessionGeneration;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.settings)),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (current || !auth.isLoggedIn)
                _section(l10n.playerInformation, Icons.person_outline, [
                  ListTile(
                    title: Text(l10n.playerIdentity),
                    subtitle: Text(
                      current
                          ? l10n.accountIdentity(auth.userId.toString())
                          : (widget.guestIdentity ?? l10n.guestPlayer),
                    ),
                  ),
                  if (current) ...[
                    ListTile(
                      title: Text(l10n.username),
                      subtitle: Text(auth.username ?? '-'),
                    ),
                    ListTile(
                      title: Text(l10n.firstName),
                      subtitle: Text(auth.firstName ?? '-'),
                    ),
                    ListTile(
                      title: Text(l10n.lastName),
                      subtitle: Text(auth.lastName ?? '-'),
                    ),
                    ListTile(
                      leading: const Icon(Icons.public),
                      title: Text(l10n.accountCountry),
                      subtitle: Text(_countryDisplayName(auth.countryCode)),
                      onTap: _isUpdatingCountry || _isLoggingOut
                          ? null
                          : _changeAccountCountry,
                    ),
                  ],
                  ListTile(
                    title: Text(l10n.rankingPeriod),
                    subtitle: Text(l10n.periodAllTime),
                  ),
                ]),
              if (current)
                _section(l10n.accountSecurity, Icons.shield_outlined, [
                  ListTile(
                    title: Text(l10n.email),
                    subtitle: Text(auth.email ?? '-'),
                  ),
                  _buildEmailVerificationCard(),
                  if (!auth.emailVerified)
                    OutlinedButton.icon(
                      onPressed: auth.isLoading ? null : _linkGoogleAccount,
                      icon: const Icon(Icons.link),
                      label: Text(l10n.linkGoogleAccount),
                    ),
                  OutlinedButton.icon(
                    onPressed: _isLoggingOut
                        ? null
                        : _openPasswordManagementPage,
                    icon: const Icon(Icons.lock_outline),
                    label: Text(
                      auth.hasPassword ? l10n.changePassword : l10n.setPassword,
                    ),
                  ),
                ]),
              _section(l10n.language, Icons.language, [_buildSettings()]),
              if (current)
                _section(
                  l10n.accountManagement,
                  Icons.manage_accounts_outlined,
                  [_buildLoggedInActions()],
                  initiallyExpanded: true,
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _section(
    String title,
    IconData icon,
    List<Widget> children, {
    bool initiallyExpanded = false,
  }) {
    return Card(
      color: const Color(0xFF1B2923),
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(17),
        side: const BorderSide(color: Colors.white10),
      ),
      clipBehavior: Clip.antiAlias,
      child: ExpansionTile(
        key: PageStorageKey(title),
        initiallyExpanded: initiallyExpanded,
        leading: Icon(icon, color: const Color(0xFFB7D7A8)),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
        childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
        expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    );
  }

  Future<void> _linkGoogleAccount() async {
    final generation = context.read<AuthProvider>().sessionGeneration;
    final passwordController = TextEditingController();
    final password = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(AppLocalizations.of(context).linkGoogleAccount),
        content: TextField(
          controller: passwordController,
          obscureText: true,
          decoration: InputDecoration(
            labelText: AppLocalizations.of(context).currentPassword,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(AppLocalizations.of(context).cancel),
          ),
          FilledButton(
            onPressed: () =>
                Navigator.pop(dialogContext, passwordController.text),
            child: Text(AppLocalizations.of(context).continueAction),
          ),
        ],
      ),
    );
    passwordController.dispose();
    if (password == null ||
        password.isEmpty ||
        !mounted ||
        context.read<AuthProvider>().sessionGeneration != generation) {
      return;
    }

    try {
      final result = await context.read<AuthProvider>().linkGoogleAccount(
        currentPassword: password,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            result.success
                ? AppLocalizations.of(context).googleAccountLinked
                : ApiErrorLocalizer.responseMessage(
                    AppLocalizations.of(context),
                    result,
                    fallback: AppLocalizations.of(context)
                        .googleAccountLinkFailed,
                  ),
          ),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.of(context).googleAccountLinkFailed),
        ),
      );
    }
  }

  Future<void> _openEmailVerificationPage() async {
    final authProvider = context.read<AuthProvider>();
    final email = authProvider.email?.trim();

    if (!authProvider.isLoggedIn ||
        authProvider.emailVerified ||
        email == null ||
        email.isEmpty) {
      return;
    }

    await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => EmailVerificationPage(email: email)),
    );
  }

  // Şifre belirleme/değiştirme ekranını açar.
  Future<void> _openPasswordManagementPage() async {
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => PasswordManagementPage(
          hasPassword: context.read<AuthProvider>().hasPassword,
        ),
      ),
    );

    if (!mounted) return;

    if (result == true && !context.read<AuthProvider>().isLoggedIn) {
      await widget.onAuthChanged?.call();
      if (mounted) Navigator.of(context).pop();
    }
  }

  // Çıkış işlemini onaylatır.
  Future<void> _confirmLogout() async {
    final shouldLogout = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text(AppLocalizations.of(context).logout),
          content: Text(AppLocalizations.of(dialogContext).logoutConfirmation),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: Text(AppLocalizations.of(context).cancel),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              child: Text(AppLocalizations.of(context).logout),
            ),
          ],
        );
      },
    );

    if (!mounted) return;

    if (mounted &&
        shouldLogout == true &&
        context.read<AuthProvider>().sessionGeneration ==
            widget.sessionGeneration) {
      await _logout();
    }
  }

  Future<void> _confirmDeleteAccount() async {
    if (_isLoggingOut) return;
    final auth = context.read<AuthProvider>();
    final generation = auth.sessionGeneration;
    final hasPassword = auth.hasPassword;
    String password = '';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(AppLocalizations.of(context).deleteAccountConfirmation),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(AppLocalizations.of(context).deleteAccountWarning),
            if (hasPassword)
              TextField(
                obscureText: true,
                decoration: InputDecoration(
                  labelText: AppLocalizations.of(context).currentPassword,
                ),
                onChanged: (value) => password = value,
              )
            else
              Text(AppLocalizations.of(context).googleReauthenticationRequired),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(AppLocalizations.of(context).cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(AppLocalizations.of(context).deleteAccount),
          ),
        ],
      ),
    );
    if (confirmed != true ||
        !mounted ||
        auth.sessionGeneration != generation ||
        _isLoggingOut) {
      return;
    }
    if (hasPassword && password.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.of(context).currentPasswordRequired),
        ),
      );
      return;
    }
    setState(() => _isLoggingOut = true);
    try {
      final result = await auth.deleteAccount(
        currentPassword: hasPassword ? password : null,
      );
      if (!mounted) return;
      if (result.success) {
        await widget.onAuthChanged?.call();
        if (mounted) Navigator.of(context).pop();
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              ApiErrorLocalizer.responseMessage(
                AppLocalizations.of(context),
                result,
                fallback: AppLocalizations.of(context).accountDeletionFailed,
              ),
            ),
          ),
        );
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.of(context).accountDeletionRetry),
        ),
      );
    } finally {
      password = '';
      if (mounted) setState(() => _isLoggingOut = false);
    }
  }

  // JWT oturumunu temizler ve misafir profilini yükler.
  Future<void> _logout() async {
    if (!mounted) return;

    setState(() {
      _isLoggingOut = true;
    });

    try {
      final authProvider = context.read<AuthProvider>();

      await authProvider.logout();

      // MainNavigationPage üzerindeki SignalR bağlantısını yenile.
      await widget.onAuthChanged?.call();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.of(context).signedOut),
          backgroundColor: Colors.green,
        ),
      );

      // Çıkış sonrasında misafir profilini yükle.
      if (mounted) Navigator.of(context).pop();
    } catch (error) {
      if (!mounted) return;

      if (kDebugMode) {
        debugPrint('Çıkış hatası: $error');
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.of(context).logoutFailed),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isLoggingOut = false;
        });
      }
    }
  }

  Widget _buildEmailVerificationCard() {
    final authProvider = context.watch<AuthProvider>();

    if (!authProvider.isLoggedIn || authProvider.userId != widget.userId) {
      return const SizedBox.shrink();
    }

    final emailVerified = authProvider.emailVerified;

    final statusColor = emailVerified
        ? const Color(0xFFB7D7A8)
        : const Color(0xFFD6B46A);

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFF1B2923),
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: statusColor.withValues(alpha: 0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(
                emailVerified
                    ? Icons.verified_user_outlined
                    : Icons.mark_email_unread_outlined,
                color: statusColor,
                size: 25,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  AppLocalizations.of(context).emailVerification,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            emailVerified
                ? AppLocalizations.of(context).emailVerified
                : AppLocalizations.of(context).emailNotVerified,
            style: TextStyle(
              color: statusColor,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            emailVerified
                ? AppLocalizations.of(context).emailVerifiedDescription
                : AppLocalizations.of(context).emailNotVerifiedDescription,
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 12,
              height: 1.5,
            ),
          ),
          if (!emailVerified) ...[
            const SizedBox(height: 16),
            SizedBox(
              height: 46,
              child: ElevatedButton.icon(
                onPressed: _isLoggingOut || authProvider.isLoading
                    ? null
                    : _openEmailVerificationPage,
                icon: const Icon(Icons.email_outlined),
                label: Text(AppLocalizations.of(context).verifyEmail),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFD6B46A),
                  foregroundColor: const Color(0xFF101A17),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildLoggedInActions() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF1B2923),
        borderRadius: BorderRadius.circular(17),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(Icons.check_circle, color: Color(0xFFB7D7A8)),
              const SizedBox(width: 10),
              Text(
                AppLocalizations.of(context).accountActive,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ],
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: 46,
            child: OutlinedButton.icon(
              onPressed: _isLoggingOut ? null : _confirmLogout,
              icon: _isLoggingOut
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.logout),
              label: Text(
                _isLoggingOut
                    ? AppLocalizations.of(context).loggingOut
                    : AppLocalizations.of(context).logout,
              ),
            ),
          ),
          const SizedBox(height: 10),
          TextButton.icon(
            onPressed: _isLoggingOut ? null : _confirmDeleteAccount,
            icon: const Icon(Icons.delete_forever_outlined, color: Colors.red),
            label: Text(
              AppLocalizations.of(context).deleteAccount,
              style: const TextStyle(color: Colors.red),
            ),
          ),
        ],
      ),
    );
  }

  String _countryDisplayName(String? countryCode) {
    final country = CountryCatalog.normalize(countryCode);

    if (country == null) {
      return AppLocalizations.of(context).notSetYet;
    }

    final language = Localizations.localeOf(context).languageCode;
    final name = CountryNames.nameOf(country, language) ?? country;

    return '${CountryCatalog.flagEmoji(country)} $name';
  }

  Future<void> _changeAccountCountry() async {
    if (!mounted || _isUpdatingCountry || _isLoggingOut) return;

    final auth = context.read<AuthProvider>();

    if (!auth.isLoggedIn || auth.userId != widget.userId) return;

    final sessionGeneration = auth.sessionGeneration;
    final userId = auth.userId;
    final previousCountry = CountryCatalog.normalize(auth.countryCode);

    bool isCurrentSession() {
      return mounted &&
          auth.isLoggedIn &&
          auth.userId == userId &&
          auth.sessionGeneration == sessionGeneration;
    }

    setState(() => _isUpdatingCountry = true);

    try {
      final selected = await CountryPicker.show(
        context,
        selectedCountryCode: previousCountry,
        languageCode: Localizations.localeOf(context).languageCode,
      );

      if (!mounted || !isCurrentSession()) return;

      final country = CountryCatalog.normalize(selected);

      if (country == null || country == previousCountry) return;

      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(AppLocalizations.of(dialogContext).changeAccountCountry),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${_countryDisplayName(previousCountry)} → '
                '${_countryDisplayName(country)}',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              Text(AppLocalizations.of(dialogContext).countryChangeDescription),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: Text(AppLocalizations.of(context).cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: Text(AppLocalizations.of(dialogContext).confirm),
            ),
          ],
        ),
      );

      if (!mounted || confirmed != true || !isCurrentSession()) return;

      final result = await auth.updateCountryCode(country);

      if (!mounted || !isCurrentSession()) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            result.success
                ? AppLocalizations.of(context).accountCountryUpdated
                : ApiErrorLocalizer.responseMessage(
                    AppLocalizations.of(context),
                    result,
                    fallback: AppLocalizations.of(context)
                        .accountCountryUpdateFailed,
                  ),
          ),
          backgroundColor: result.success
              ? const Color(0xFF26382D)
              : Colors.red,
        ),
      );
    } catch (error) {
      if (!mounted || !isCurrentSession()) return;

      if (kDebugMode) {
        debugPrint('Hesap ülkesi güncelleme hatası: $error');
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.of(context).accountCountryUpdateRetry),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isUpdatingCountry = false);
      }
    }
  }

  Future<void> _changeLanguage() async {
    if (!mounted || _isSelectingLanguage) return;

    final localeProvider = context.read<LocaleProvider>();

    if (!localeProvider.isInitialized || localeProvider.isChangingLanguage) {
      return;
    }

    setState(() => _isSelectingLanguage = true);

    try {
      final selected = await LanguagePicker.show(
        context,
        selectedLanguageCode: localeProvider.locale?.languageCode,
      );

      if (!mounted || selected == null) return;

      if (selected == LanguagePicker.systemLanguageCode) {
        await localeProvider.useSystemLanguage();
      } else {
        await localeProvider.setLanguage(selected);
      }
    } catch (error) {
      if (!mounted) return;

      if (kDebugMode) {
        debugPrint('Language change failed: $error');
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.of(context).languageChangeFailed),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isSelectingLanguage = false);
      }
    }
  }

  Widget _buildSettings() {
    final l10n = AppLocalizations.of(context);
    final localeProvider = context.watch<LocaleProvider>();

    final activeLanguageCode = Localizations.localeOf(context).languageCode;

    final activeLanguageName = LanguagePicker.displayName(activeLanguageCode);

    final subtitle = localeProvider.usesSystemLanguage
        ? '${l10n.systemLanguage} · $activeLanguageName'
        : activeLanguageName;

    final busy = _isSelectingLanguage || localeProvider.isChangingLanguage;

    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF1B2923),
        borderRadius: BorderRadius.circular(17),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        leading: const Icon(Icons.language, size: 22, color: Color(0xFFB7D7A8)),
        title: Text(
          l10n.language,
          style: const TextStyle(fontSize: 13, color: Colors.white70),
        ),
        subtitle: Text(
          subtitle,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: Colors.white,
          ),
        ),
        trailing: busy
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Color(0xFFB7D7A8),
                ),
              )
            : const Icon(Icons.chevron_right, color: Color(0xFFB7D7A8)),
        onTap: busy || !localeProvider.isInitialized ? null : _changeLanguage,
      ),
    );
  }
}
