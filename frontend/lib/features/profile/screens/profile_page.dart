import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../providers/auth_provider.dart';
import '../../../providers/profile_provider.dart';
import '../../../providers/leaderboard_provider.dart';
import '../widgets/profile_progress_card.dart';
import '../widgets/profile_achievement_summary_card.dart';
import '../widgets/profile_streak_card.dart';
import '../widgets/profile_statistics_card.dart';
import '../widgets/profile_state_widgets.dart';
import '../../../providers/locale_provider.dart';
import '../../../core/widgets/language_picker.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../core/localization/api_error_localizer.dart';
import '../../../core/constants/country_catalog.dart';
import '../../../core/localization/country_names.dart';
import '../../../core/widgets/country_picker.dart';
import '../../../core/storage/client_id_storage.dart';
import '../../auth/screens/login_page.dart';
import '../../auth/screens/register_page.dart';
import '../../leaderboard/models/leaderboard_entry.dart';
import '../../auth/screens/email_verification_page.dart';
import 'password_management_page.dart';
import 'profile_achievements_page.dart';
import 'profile_history_page.dart';

class ProfilePage extends StatefulWidget {
  final Future<void> Function()? onAuthChanged;

  const ProfilePage({super.key, this.onAuthChanged});

  @override
  State<ProfilePage> createState() => ProfilePageState();
}

class ProfilePageState extends State<ProfilePage> {
  final ClientIdStorage _clientIdStorage = ClientIdStorage();

  bool _isLoading = true;
  bool _isLoggedIn = false;
  bool _isLoggingOut = false;
  bool _isUpdatingCountry = false;
  bool _isSelectingLanguage = false;
  bool _hasPassword = false;

  bool _hasLoadError = false;

  String _clientId = '';
  String? _username;
  String? _email;
  String? _firstName;
  String? _lastName;
  int? _userId;

  int _profileGeneration = 0;
  int? _loadedSessionGeneration;
  bool _sessionReloadScheduled = false;

  LeaderboardEntry? get _profileData {
    final auth = context.read<AuthProvider>();
    if (!auth.isLoggedIn || auth.userId != _userId) return null;
    return context
        .read<LeaderboardProvider>()
        .leaderboardFor(null, period: 'alltime')
        ?.allTime
        .currentUser;
  }

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> refreshProfile({bool forceRefresh = false}) async {
    if (!mounted || _isLoggingOut) return;
    await _loadProfile(forceRefresh: forceRefresh);
  }

  Future<void> _loadProfile({bool forceRefresh = false}) async {
    if (!mounted) return;

    final generation = ++_profileGeneration;

    final auth = context.read<AuthProvider>();
    final leaderboard = context.read<LeaderboardProvider>();

    try {
      await auth.initialize();

      if (!mounted || generation != _profileGeneration) {
        return;
      }

      final sessionGeneration = auth.sessionGeneration;

      final clientId = await _clientIdStorage.getClientId();

      if (!mounted ||
          generation != _profileGeneration ||
          sessionGeneration != auth.sessionGeneration) {
        return;
      }

      setState(() {
        _loadedSessionGeneration = sessionGeneration;
        _clientId = clientId;
        _isLoggedIn = auth.isLoggedIn;
        _username = auth.username;
        _email = auth.email;
        _firstName = auth.firstName;
        _lastName = auth.lastName;
        _userId = auth.userId;
        _hasPassword = auth.hasPassword;
        _hasLoadError = false;
        _isLoading = false;
      });

      if (!auth.isLoggedIn || auth.userId == null) {
        return;
      }

      final profile = context.read<ProfileProvider>();

      await Future.wait<void>([
        leaderboard.loadLeaderboard(
          period: 'alltime',
          forceRefresh: forceRefresh,
        ),
        if (forceRefresh)
          profile.refresh(forceRefresh: true)
        else
          profile.loadSummary(),
      ]);
    } catch (error) {
      if (!mounted || generation != _profileGeneration) {
        return;
      }

      if (kDebugMode) {
        debugPrint('Profil yükleme hatası: $error');
      }

      setState(() {
        _hasLoadError = true;
        _isLoading = false;
      });
    }
  }

  Future<void> _linkGoogleAccount() async {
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
    if (password == null || password.isEmpty || !mounted) return;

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

  // Ad ve soyadı birleştirir.
  String get _displayFullName {
    final firstName = _firstName?.trim() ?? '';
    final lastName = _lastName?.trim() ?? '';

    final fullName = '$firstName $lastName'.trim();

    if (fullName.isNotEmpty) {
      return fullName;
    }

    // Eski kayıtlarda ad-soyad yoksa kullanıcı adını göster.
    final username = _username?.trim() ?? '';

    if (username.isNotEmpty) {
      return username;
    }

    return AppLocalizations.of(context).chessPlayer;
  }

  String get _displayClientId {
    if (_clientId.isEmpty) return AppLocalizations.of(context).player;

    if (_clientId.length <= 12) return _clientId;

    return '${_clientId.substring(0, 8)}...';
  }

  // Giriş ekranını açar.
  Future<void> _openLoginPage() async {
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const LoginPage()),
    );

    if (!mounted) return;

    if (result == true) {
      // Önce hesap değişikliğini bildir.
      await widget.onAuthChanged?.call();

      if (!mounted) return;

      // Ardından yeni hesabın profil bilgilerini yükle.
      await _loadProfile();
    }
  }

  // Kayıt ekranını açar.
  Future<void> _openRegisterPage() async {
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const RegisterPage()),
    );

    if (!mounted) return;

    if (result == true) {
      // Önce hesap değişikliğini bildir.
      await widget.onAuthChanged?.call();

      if (!mounted) return;

      // Ardından yeni hesabın profil bilgilerini yükle.
      await _loadProfile();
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

    if (result == true) {
      final authProvider = context.read<AuthProvider>();

      if (!authProvider.isLoggedIn) {
        await widget.onAuthChanged?.call();

        if (!mounted) return;

        await _loadProfile();
        return;
      }

      setState(() {
        _hasPassword = authProvider.hasPassword;
      });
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

    if (shouldLogout == true) {
      await _logout();
    }
  }

  Future<void> _confirmDeleteAccount() async {
    if (_isLoggingOut) return;
    final auth = context.read<AuthProvider>();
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
    if (confirmed != true || !mounted || _isLoggingOut) return;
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
        await _loadProfile();
        await widget.onAuthChanged?.call();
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
      await _loadProfile();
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

  @override
  Widget build(BuildContext context) {
    final leaderboard = context.watch<LeaderboardProvider>();
    final profile = context.watch<ProfileProvider>();
    final auth = context.watch<AuthProvider>();
    final isRefreshing =
        _isLoading ||
        _isLoggingOut ||
        profile.summaryLoading ||
        leaderboard.isLoadingFor(null, period: 'alltime');
    if (!_isLoading &&
        (auth.isLoggedIn != _isLoggedIn ||
            auth.userId != _userId ||
            auth.sessionGeneration != _loadedSessionGeneration)) {
      if (!_sessionReloadScheduled) {
        _sessionReloadScheduled = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _sessionReloadScheduled = false;
          if (mounted) _loadProfile();
        });
      }
      return Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: ProfileLoadingState(
              title: AppLocalizations.of(context).sessionRefreshing,
            ),
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(
          AppLocalizations.of(context).myProfile,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            onPressed: isRefreshing
                ? null
                : () => refreshProfile(forceRefresh: true),
            icon: isRefreshing
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Color(0xFFD4AF37),
                    ),
                  )
                : const Icon(Icons.refresh),
            tooltip: AppLocalizations.of(context).refresh,
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => refreshProfile(forceRefresh: true),
        child: _buildBody(),
      ),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: ProfileLoadingState(
            title: AppLocalizations.of(context).profileLoading,
            message: AppLocalizations.of(context).playerInformationPreparing,
          ),
        ),
      );
    }

    if (_hasLoadError) {
      return _buildErrorState();
    }

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 30),
      children: [
        _buildProfileHeader(),

        if (_isLoggedIn) ...[const SizedBox(height: 16), _buildProgressCard()],

        if (_isLoggedIn) ...[
          const SizedBox(height: 16),
          _buildEmailVerificationCard(),
        ],

        const SizedBox(height: 20),

        if (_isLoggedIn) _buildLoggedInActions() else _buildGuestActions(),

        const SizedBox(height: 24),
        _buildSectionTitle(AppLocalizations.of(context).statistics),
        const SizedBox(height: 14),
        _buildStatistics(),

        const SizedBox(height: 24),
        _buildSectionTitle(AppLocalizations.of(context).playerInformation),
        const SizedBox(height: 14),
        _buildPlayerInformation(),

        if (_isLoggedIn) ...[
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: _linkGoogleAccount,
            icon: const Icon(Icons.link),
            label: Text(AppLocalizations.of(context).linkGoogleAccount),
          ),
        ],

        const SizedBox(height: 24),
        _buildSectionTitle(AppLocalizations.of(context).settings),
        const SizedBox(height: 14),
        _buildSettings(),

        const SizedBox(height: 24),
        _buildInformationCard(),
      ],
    );
  }

  Widget _buildProgressCard() {
    final profile = context.watch<ProfileProvider>();
    final data = profile.summary;
    final errorFailure = profile.summaryError;
    final error = errorFailure == null
        ? null
        : ApiErrorLocalizer.message(AppLocalizations.of(context), errorFailure);
    final loading = profile.summaryLoading;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (data == null) ...[
          if (loading)
            ProfileLoadingState(
              title: AppLocalizations.of(context).profileProgressLoading,
              compact: true,
            )
          else
            ProfileErrorState(
              title: AppLocalizations.of(context).profileProgressError,
              message: error ?? AppLocalizations.of(context).profileNotLoaded,
              compact: true,
              onRetry: () => profile.refresh(forceRefresh: true),
            ),
          const SizedBox(height: 12),
        ] else ...[
          if (loading || error != null) ...[
            ProfileRefreshNotice(
              isRefreshing: loading,
              error: error,
              refreshingMessage: AppLocalizations.of(context)
                  .profileProgressRefreshing,
              onRetry: () => profile.refresh(forceRefresh: true),
            ),
            const SizedBox(height: 12),
          ],
          ProfileProgressCard(summary: data),
          const SizedBox(height: 12),
          ProfileStreakCard(summary: data),
          const SizedBox(height: 12),
          ProfileAchievementSummaryCard(
            summary: data,
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => const ProfileAchievementsPage(),
                ),
              );
            },
          ),
          const SizedBox(height: 12),
        ],
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: const Color(0xFF171717),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xFF353535)),
          ),
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (data == null)
                TextButton.icon(
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const ProfileAchievementsPage(),
                      ),
                    );
                  },
                  icon: const Icon(Icons.military_tech),
                  label: Text(AppLocalizations.of(context).achievements),
                ),
              TextButton.icon(
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const ProfileHistoryPage(),
                    ),
                  );
                },
                icon: const Icon(Icons.history),
                label: Text(AppLocalizations.of(context).puzzleHistory),
              ),
              IconButton(
                onPressed: loading
                    ? null
                    : () => profile.refresh(forceRefresh: true),
                icon: const Icon(Icons.refresh),
                tooltip: AppLocalizations.of(context).refreshProgress,
              ),
            ],
          ),
        ),
      ],
    );
  }

  @override
  void dispose() {
    _profileGeneration++;
    super.dispose();
  }

  Widget _buildProfileHeader() {
    final displayName = _isLoggedIn
        ? _displayFullName
        : AppLocalizations.of(context).chessPlayer;

    final subtitle = _isLoggedIn ? (_email ?? '') : _displayClientId;

    final emailVerified = context.select<AuthProvider, bool>(
      (provider) =>
          provider.isLoggedIn &&
          provider.userId == _userId &&
          provider.emailVerified,
    );

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: const LinearGradient(
          colors: [Color(0xFF161616), Color(0xFF050505)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Column(
        children: [
          Container(
            width: 92,
            height: 92,
            decoration: BoxDecoration(
              color: const Color(0xFFD4AF37).withValues(alpha: 0.15),
              shape: BoxShape.circle,
              border: Border.all(color: const Color(0xFFD4AF37), width: 2),
            ),
            child: Icon(
              emailVerified ? Icons.verified_user : Icons.person,
              size: 52,
              color: const Color(0xFFD4AF37),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            displayName,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 21, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 7),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white60, fontSize: 12),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
            decoration: BoxDecoration(
              color: const Color(0xFFB7D7A8).withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  _isLoggedIn
                      ? (emailVerified ? Icons.verified : Icons.person_outline)
                      : Icons.workspace_premium,
                  size: 16,
                  color: const Color(0xFFD6B46A),
                ),
                const SizedBox(width: 6),
                Text(
                  _isLoggedIn
                      ? AppLocalizations.of(context).registeredPlayer
                      : AppLocalizations.of(context).guestPlayer,
                  style: const TextStyle(
                    fontSize: 11,
                    color: Color(0xFFB7D7A8),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGuestActions() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFF26382D),
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: Colors.white10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(Icons.info_outline, color: Color(0xFFD6B46A)),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  AppLocalizations.of(context).usingGuestAccount,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            AppLocalizations.of(context).guestAccountDescription,
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 12,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 18),
          SizedBox(
            height: 48,
            child: ElevatedButton.icon(
              onPressed: _openLoginPage,
              icon: const Icon(Icons.login),
              label: Text(AppLocalizations.of(context).login),
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 48,
            child: OutlinedButton.icon(
              onPressed: _openRegisterPage,
              icon: const Icon(Icons.person_add_alt_1),
              label: Text(AppLocalizations.of(context).register),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmailVerificationCard() {
    final authProvider = context.watch<AuthProvider>();

    if (!authProvider.isLoggedIn || authProvider.userId != _userId) {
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
              onPressed: _openPasswordManagementPage,
              icon: const Icon(Icons.lock_outline),
              label: Text(
                _hasPassword
                    ? AppLocalizations.of(context).changePassword
                    : AppLocalizations.of(context).setPassword,
              ),
            ),
          ),
          const SizedBox(height: 10),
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

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
    );
  }

  Widget _buildStatistics() {
    final leaderboard = context.watch<LeaderboardProvider>();
    final profile = context.watch<ProfileProvider>();

    // Misafir kullanıcıların mevcut istatistik görünümü.
    if (!_isLoggedIn) {
      return Column(
        children: [
          Row(
            children: [
              Expanded(
                child: _buildStatisticCard(
                  icon: Icons.stars_rounded,
                  title: AppLocalizations.of(context).totalScore,
                  value: '0',
                  color: const Color(0xFFD6B46A),
                ),
              ),

              const SizedBox(width: 12),

              Expanded(
                child: _buildStatisticCard(
                  icon: Icons.extension_rounded,
                  title: AppLocalizations.of(context).solvedPuzzles,
                  value: '0',
                  color: const Color(0xFFB7D7A8),
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          _buildStatisticCard(
            icon: Icons.leaderboard_rounded,
            title: AppLocalizations.of(context).globalRanking,
            value: AppLocalizations.of(context).notYetAvailable,
            color: const Color(0xFF8DB9D9),
            fullWidth: true,
          ),
        ],
      );
    }

    // Kayıtlı kullanıcıların profil istatistikleri.
    final summary = profile.summary;

    final leaderboardData = leaderboard.leaderboardFor(null, period: 'alltime');

    final leaderboardLoading = leaderboard.isLoadingFor(
      null,
      period: 'alltime',
    );

    final leaderboardFailure = leaderboard.errorFor(null, period: 'alltime');
    final leaderboardError = leaderboardFailure == null
        ? null
        : ApiErrorLocalizer.message(
            AppLocalizations.of(context),
            leaderboardFailure,
          );

    final entry = _profileData;

    final double? totalScore = leaderboardData == null
        ? null
        : (entry?.totalScore.toDouble() ?? 0.0);

    final int? globalRank = entry?.rank;

    if (summary == null) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Text(
          AppLocalizations.of(context).profileStatisticsPending,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: Colors.white54,
            fontSize: 13,
            height: 1.5,
          ),
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (leaderboardData == null) ...[
          if (leaderboardLoading)
            ProfileLoadingState(
              title: AppLocalizations.of(context).scoreRankLoading,
              compact: true,
            )
          else if (leaderboardError != null)
            ProfileErrorState(
              title: AppLocalizations.of(context).scoreRankLoadFailed,
              message: leaderboardError,
              compact: true,
              onRetry: () => leaderboard.loadLeaderboard(
                period: 'alltime',
                forceRefresh: true,
              ),
            ),
          const SizedBox(height: 12),
        ] else if (leaderboardLoading || leaderboardError != null) ...[
          ProfileRefreshNotice(
            isRefreshing: leaderboardLoading,
            error: leaderboardError,
            refreshingMessage: AppLocalizations.of(context).scoreRankRefreshing,
            errorTitle: AppLocalizations.of(context).scoreRankRefreshFailed,
            onRetry: () => leaderboard.loadLeaderboard(
              period: 'alltime',
              forceRefresh: true,
            ),
          ),
          const SizedBox(height: 12),
        ],
        ProfileStatisticsCard(
          summary: summary,
          totalScore: totalScore,
          globalRank: globalRank,
        ),
      ],
    );
  }

  Widget _buildStatisticCard({
    required IconData icon,
    required String title,
    required String value,
    required Color color,
    bool fullWidth = false,
  }) {
    return Container(
      width: fullWidth ? double.infinity : null,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFF1B2923),
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: Colors.white10),
      ),
      child: Row(
        children: [
          Container(
            width: 43,
            height: 43,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(icon, color: color, size: 23),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(fontSize: 11, color: Colors.white54),
                ),
                const SizedBox(height: 5),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _resolvePlayerStatus() {
    if (!_isLoggedIn) return AppLocalizations.of(context).guestPlayer;
    final leaderboard = context.watch<LeaderboardProvider>();
    final data = leaderboard.leaderboardFor(null, period: 'alltime');
    if (data == null) {
      if (leaderboard.isLoadingFor(null, period: 'alltime')) {
        return AppLocalizations.of(context).loading;
      }
      if (leaderboard.errorFor(null, period: 'alltime') != null) {
        return AppLocalizations.of(context).informationLoadFailed;
      }
      return AppLocalizations.of(context).notLoadedYet;
    }
    return data.allTime.currentUser == null
        ? AppLocalizations.of(context).noScoreRecordYet
        : AppLocalizations.of(context).activePlayer;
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

    if (!auth.isLoggedIn || auth.userId != _userId) return;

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

  Widget _buildPlayerInformation() {
    final countryCode = context.select<AuthProvider, String?>(
      (provider) => provider.countryCode,
    );

    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF1B2923),
        borderRadius: BorderRadius.circular(17),
      ),
      child: Column(
        children: [
          _buildInformationRow(
            icon: Icons.fingerprint,
            title: AppLocalizations.of(context).playerIdentity,
            value: _isLoggedIn
                ? AppLocalizations.of(context)
                      .accountIdentity(_userId?.toString() ?? '-')
                : _displayClientId,
          ),
          const Divider(height: 1, color: Colors.white10),
          if (_isLoggedIn) ...[
            _buildInformationRow(
              icon: Icons.badge_outlined,
              title: AppLocalizations.of(context).firstName,
              value: _firstName?.trim().isNotEmpty == true
                  ? _firstName!.trim()
                  : '-',
            ),
            const Divider(height: 1, color: Colors.white10),
            _buildInformationRow(
              icon: Icons.badge_outlined,
              title: AppLocalizations.of(context).lastName,
              value: _lastName?.trim().isNotEmpty == true
                  ? _lastName!.trim()
                  : '-',
            ),
            const Divider(height: 1, color: Colors.white10),
            _buildInformationRow(
              icon: Icons.person_outline,
              title: AppLocalizations.of(context).username,
              value: _username ?? '-',
            ),
            const Divider(height: 1, color: Colors.white10),
            _buildInformationRow(
              icon: Icons.email_outlined,
              title: AppLocalizations.of(context).email,
              value: _email ?? '-',
            ),
            const Divider(height: 1, color: Colors.white10),
            ListTile(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 4,
              ),
              leading: const Icon(
                Icons.public,
                size: 20,
                color: Color(0xFFB7D7A8),
              ),
              title: Text(
                AppLocalizations.of(context).accountCountry,
                style: const TextStyle(fontSize: 13, color: Colors.white70),
              ),
              subtitle: Text(
                _countryDisplayName(countryCode),
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
              trailing: _isUpdatingCountry
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Color(0xFFB7D7A8),
                      ),
                    )
                  : const Icon(
                      Icons.edit_outlined,
                      size: 20,
                      color: Color(0xFFB7D7A8),
                    ),
              onTap: _isUpdatingCountry || _isLoggingOut
                  ? null
                  : _changeAccountCountry,
            ),
            const Divider(height: 1, color: Colors.white10),
          ],
          _buildInformationRow(
            icon: Icons.emoji_events_outlined,
            title: AppLocalizations.of(context).rankingPeriod,
            value: AppLocalizations.of(context).periodAllTime,
          ),
          const Divider(height: 1, color: Colors.white10),
          _buildInformationRow(
            icon: Icons.check_circle_outline,
            title: AppLocalizations.of(context).playerStatus,
            value: _resolvePlayerStatus(),
          ),
        ],
      ),
    );
  }

  Widget _buildInformationRow({
    required IconData icon,
    required String title,
    required String value,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 17),
      child: Row(
        children: [
          Icon(icon, size: 20, color: const Color(0xFFB7D7A8)),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              title,
              style: const TextStyle(fontSize: 13, color: Colors.white70),
            ),
          ),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInformationCard() {
    return Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: const Color(0xFF26382D),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.info_outline, color: Color(0xFFB7D7A8)),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              AppLocalizations.of(context).profileScoreUpdateDescription,
              style: const TextStyle(
                color: Colors.white70,
                fontSize: 12,
                height: 1.6,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState() {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 48, 20, 24),
      children: [
        ProfileErrorState(
          title: AppLocalizations.of(context).profileLoadFailed,
          message: _hasLoadError
              ? AppLocalizations.of(context).profileLoadError
              : AppLocalizations.of(context).profileInformationUnavailable,
          onRetry: () => refreshProfile(forceRefresh: true),
          isRetrying: _isLoading,
        ),
      ],
    );
  }
}
