import '../widgets/profile_section.dart';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../providers/auth_provider.dart';
import '../../../providers/profile_provider.dart';
import '../../../providers/leaderboard_provider.dart';
import '../widgets/profile_progress_card.dart';
import '../widgets/profile_streak_card.dart';
import '../widgets/profile_statistics_card.dart';
import '../widgets/profile_state_widgets.dart';

import '../../../l10n/generated/app_localizations.dart';

import '../../../core/localization/api_error_localizer.dart';

import '../../../core/storage/client_id_storage.dart';
import '../../auth/screens/login_page.dart';
import '../../auth/screens/register_page.dart';
import '../../leaderboard/models/leaderboard_entry.dart';
import 'settings_page.dart';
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

  int _selectedTab = 0;
  bool _isLoading = true;
  bool _isLoggedIn = false;

  bool _hasLoadError = false;

  String _clientId = '';
  String? _username;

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
    if (!mounted) return;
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
        if (_loadedSessionGeneration != sessionGeneration) _selectedTab = 0;
        _loadedSessionGeneration = sessionGeneration;
        _clientId = clientId;
        _isLoggedIn = auth.isLoggedIn;
        _username = auth.username;

        _firstName = auth.firstName;
        _lastName = auth.lastName;
        _userId = auth.userId;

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

  @override
  Widget build(BuildContext context) {
    final leaderboardLoading = context.select<LeaderboardProvider, bool>(
      (leaderboard) => leaderboard.isLoadingFor(null, period: 'alltime'),
    );
    final summaryLoading = context.select<ProfileProvider, bool>(
      (profile) => profile.summaryLoading,
    );
    context.select<AuthProvider, (bool, int?, int)>(
      (auth) => (auth.isLoggedIn, auth.userId, auth.sessionGeneration),
    );
    final auth = context.read<AuthProvider>();
    final isRefreshing = _isLoading || summaryLoading || leaderboardLoading;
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
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            tooltip: AppLocalizations.of(context).settings,
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => SettingsPage(
                  userId: auth.userId,
                  sessionGeneration: auth.sessionGeneration,
                  onAuthChanged: widget.onAuthChanged,
                  guestIdentity: _displayClientId,
                ),
              ),
            ),
          ),
        ],
      ),
      body: _buildBody(),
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

    final l10n = AppLocalizations.of(context);
    final tab = _isLoggedIn ? _selectedTab : 0;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 760),
        child: Column(
          children: [
            if (_isLoggedIn)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: Builder(builder: _buildProfileHeader),
              ),
            if (_isLoggedIn)
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final scale =
                        MediaQuery.textScalerOf(context).scale(14) / 14;

                    final scrollable =
                        constraints.maxWidth < 340 || scale >= 1.5;

                    final tabs = SegmentedButton<int>(
                      showSelectedIcon: false,
                      expandedInsets: EdgeInsets.zero,
                      segments: [
                        ButtonSegment(
                          value: 0,
                          label: Text(
                            l10n.statistics,
                            textAlign: TextAlign.center,
                          ),
                        ),
                        ButtonSegment(
                          value: 1,
                          label: Text(
                            l10n.achievements,
                            textAlign: TextAlign.center,
                          ),
                        ),
                        ButtonSegment(
                          value: 2,
                          label: Text(
                            l10n.puzzleHistory,
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ],
                      selected: {tab},
                      onSelectionChanged: (value) =>
                          setState(() => _selectedTab = value.first),
                    );

                    if (scrollable) {
                      return SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: SizedBox(
                          width: constraints.maxWidth * scale.clamp(1.4, 2.5),
                          child: tabs,
                        ),
                      );
                    }

                    return SizedBox(width: double.infinity, child: tabs);
                  },
                ),
              ),
            Expanded(
              child: switch (tab) {
                1 => const ProfileAchievementsPage(embedded: true),
                2 => const ProfileHistoryPage(embedded: true),
                _ => RefreshIndicator(
                  onRefresh: () => refreshProfile(forceRefresh: true),
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                    children: [
                      if (!_isLoggedIn) ...[
                        Builder(builder: _buildProfileHeader),
                        const SizedBox(height: 12),
                        _buildGuestActions(),
                      ],
                      if (!_isLoggedIn) const SizedBox(height: 12),
                      Builder(builder: _buildStatistics),
                      const SizedBox(height: 12),
                      if (_isLoggedIn) Builder(builder: _buildStreakSection),
                      const SizedBox(height: 12),
                      _buildInformationCard(),
                    ],
                  ),
                ),
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProgressCard(BuildContext context) {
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
          ProfileProgressCard(summary: data, compact: true, embedded: true),
        ],
      ],
    );
  }

  Widget _buildStreakSection(BuildContext context) {
    final summary = context.watch<ProfileProvider>().summary;
    if (summary == null) return const SizedBox.shrink();
    return ProfileSection(
      key: const PageStorageKey('profile-streak'),
      icon: Icons.local_fire_department_rounded,
      title: Text(AppLocalizations.of(context).solutionStreak),
      children: [ProfileStreakCard(summary: summary)],
    );
  }

  @override
  void dispose() {
    _profileGeneration++;
    super.dispose();
  }

  Widget _buildProfileHeader(BuildContext context) {
    final displayName = _isLoggedIn
        ? (_username?.trim().isNotEmpty == true ? _username! : _displayFullName)
        : AppLocalizations.of(context).chessPlayer;

    final subtitle = _isLoggedIn ? _displayFullName : _displayClientId;

    final emailVerified = context.select<AuthProvider, bool>(
      (provider) =>
          provider.isLoggedIn &&
          provider.userId == _userId &&
          provider.emailVerified,
    );

    final summary = _isLoggedIn
        ? context.watch<ProfileProvider>().summary
        : null;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFF26382D),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white10),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: const Color(0xFFD4AF37).withValues(alpha: 0.15),
              shape: BoxShape.circle,
              border: Border.all(color: const Color(0xFFD4AF37), width: 2),
            ),
            child: Icon(
              emailVerified ? Icons.verified_user : Icons.person,
              size: 28,
              color: const Color(0xFFD4AF37),
            ),
          ),
          const SizedBox(height: 7),
          Text(
            displayName,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 3),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white60, fontSize: 12),
          ),
          const SizedBox(height: 6),
          Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 4,
            children: [
              if (summary != null) ...[
                ProfileProgressCard(summary: summary).buildRankBadge(context),
                const SizedBox(
                  height: 14,
                  child: VerticalDivider(width: 1, color: Colors.white24),
                ),
              ],
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFB7D7A8).withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      _isLoggedIn
                          ? (emailVerified
                                ? Icons.verified
                                : Icons.person_outline)
                          : Icons.workspace_premium,
                      size: 16,
                      color: const Color(0xFFD6B46A),
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        _isLoggedIn
                            ? AppLocalizations.of(context).registeredPlayer
                            : AppLocalizations.of(context).guestPlayer,
                        style: const TextStyle(
                          fontSize: 11,
                          color: Color(0xFFB7D7A8),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (_isLoggedIn) ...[
            const SizedBox(height: 8),
            Builder(builder: _buildProgressCard),
          ],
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
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: ElevatedButton.icon(
              onPressed: _openLoginPage,
              icon: const Icon(Icons.login),
              label: Text(AppLocalizations.of(context).login),
            ),
          ),
          const SizedBox(height: 10),
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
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

  Widget _buildStatistics(BuildContext context) {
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
