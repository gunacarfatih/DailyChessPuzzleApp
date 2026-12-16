import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../l10n/generated/app_localizations.dart';

import '../../providers/auth_provider.dart';
import '../../providers/leaderboard_provider.dart';
import '../../providers/profile_provider.dart';

import '../../core/constants/country_catalog.dart';
import '../../core/services/leaderboard_signalr_service.dart';
import '../../core/services/social_signalr_service.dart';
import '../../core/storage/country_preference_storage.dart';

import '../home/screens/home_page.dart';
import '../puzzle/screens/puzzle_page.dart';
import '../puzzle/services/puzzle_api_service.dart';
import '../leaderboard/screens/leaderboard_page.dart';
import '../profile/screens/profile_page.dart';
import '../profile/screens/settings_page.dart';
import '../friendship/screens/friendship_page.dart';
import '../messaging/screens/messaging_page.dart';
import '../messaging/providers/messaging_provider.dart';

class MainNavigationPage extends StatefulWidget {
  const MainNavigationPage({
    super.key,
    this.signalRServiceFactory,
    this.puzzleApiService,
  });

  final PuzzleApiService? puzzleApiService;

  final LeaderboardSignalRService Function()? signalRServiceFactory;

  @override
  State<MainNavigationPage> createState() => _MainNavigationPageState();
}

class _MainNavigationPageState extends State<MainNavigationPage>
    with WidgetsBindingObserver {
  int _selectedIndex = 0;

  final GlobalKey<HomePageState> _homePageKey = GlobalKey<HomePageState>();

  final GlobalKey<PuzzlePageState> _puzzlePageKey =
      GlobalKey<PuzzlePageState>();

  final GlobalKey<LeaderboardPageState> _leaderboardPageKey =
      GlobalKey<LeaderboardPageState>();

  final GlobalKey<ProfilePageState> _profilePageKey =
      GlobalKey<ProfilePageState>();

  late final LeaderboardSignalRService _signalRService;

  final _socialSignalR = SocialSignalRService.instance;

  bool _socialForeground = true;

  Future<void> _syncSocialConnection() async {
    if (!mounted) return;

    final auth = _observedAuthProvider;

    try {
      if (auth == null || !auth.isLoggedIn || !_socialForeground) {
        await _socialSignalR.disconnect();
        return;
      }

      await _socialSignalR.connect(auth.sessionGeneration);
    } catch (_) {
      // Social connection failures must not block navigation.
    }
  }

  final CountryPreferenceStorage _countryPreferenceStorage =
      CountryPreferenceStorage();

  String? _guestCountryCode;

  String? _effectiveCountry(AuthProvider auth) {
    return auth.isLoggedIn
        ? CountryCatalog.normalize(auth.countryCode)
        : _guestCountryCode;
  }

  Future<void> _handleGuestCountryChanged(String countryCode) async {
    if (!mounted || context.read<AuthProvider>().isLoggedIn) return;

    final normalized = CountryCatalog.normalize(countryCode);

    if (normalized == null) return;

    _guestCountryCode = normalized;

    final generation = _navigationGeneration;

    await _updateSignalRConnection();

    if (!_isCurrentNavigation(generation)) return;

    await _refreshAllLeaderboards();
  }

  Future<void>? _signalRUpdateFuture;
  Future<void>? _resumeFuture;

  AuthProvider? _observedAuthProvider;

  bool _lastAuthState = false;
  int? _lastUserId;
  int? _lastSessionGeneration;
  String? _lastCountryCode;

  int _navigationGeneration = 0;

  bool _authRefreshScheduled = false;

  late final List<Widget> _pages = [
    HomePage(
      key: _homePageKey,
      onOpenPuzzle: () => _navigateTo(1),
      onOpenLeaderboard: () => _navigateTo(2),
    ),
    PuzzlePage(key: _puzzlePageKey, puzzleApiService: widget.puzzleApiService),
    LeaderboardPage(
      key: _leaderboardPageKey,
      onGuestCountryChanged: _handleGuestCountryChanged,
    ),
    _buildMorePage(),
  ];

  // ---------------------------------------------------------
  // INITIALIZATION
  // ---------------------------------------------------------

  @override
  void initState() {
    super.initState();

    _signalRService =
        widget.signalRServiceFactory?.call() ?? LeaderboardSignalRService();

    WidgetsBinding.instance.addObserver(this);

    _signalRService.onLeaderboardEvent = (event) {
      if (!mounted) return;

      context.read<LeaderboardProvider>().handleLeaderboardEvent(event);
    };

    _signalRService.onConnectionRestored = () {
      if (!mounted) return;

      unawaited(_refreshAllLeaderboards());
    };

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;

      unawaited(_initializeSignalR());
      unawaited(_refreshProfileSummary());
    });
  }

  Future<void> _initializeSignalR() async {
    await _updateSignalRConnection();

    if (!mounted) return;

    await _refreshAllLeaderboards();
  }

  bool _isCurrentNavigation(int generation) {
    return mounted && generation == _navigationGeneration;
  }

  // ---------------------------------------------------------
  // APP LIFECYCLE
  // ---------------------------------------------------------

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _socialForeground = true;
      unawaited(_syncSocialConnection());
    } else if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached ||
        state == AppLifecycleState.hidden) {
      _socialForeground = false;
      unawaited(_socialSignalR.disconnect());
    }
    if (state == AppLifecycleState.resumed) {
      unawaited(_handleAppResumed());
    }
  }

  Future<void> _handleAppResumed() {
    if (!mounted) {
      return Future<void>.value();
    }

    final existing = _resumeFuture;

    if (existing != null) {
      return existing;
    }

    final operation = _performAppResume();

    _resumeFuture = operation;

    return operation.whenComplete(() {
      if (identical(_resumeFuture, operation)) {
        _resumeFuture = null;
      }
    });
  }

  Future<void> _performAppResume() async {
    if (!mounted) return;

    final generation = _navigationGeneration;

    try {
      // Profil yenilemesi SignalR veya konum işlemlerini
      // beklemek zorunda değildir.
      await Future.wait<void>([
        _refreshProfileSummary(forceRefresh: true, refreshLoadedHistory: true),
        _resumeLeaderboardConnection(generation),
      ]);
    } catch (error, stackTrace) {
      _logError('Uygulama yeniden açılma hatası', error, stackTrace);
    }
  }

  Future<void> _resumeLeaderboardConnection(int generation) async {
    if (!_isCurrentNavigation(generation)) return;

    await _updateSignalRConnection();

    if (!_isCurrentNavigation(generation)) return;

    await _refreshAllLeaderboards();
  }

  // ---------------------------------------------------------
  // AUTH OBSERVATION
  // ---------------------------------------------------------

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    final provider = context.read<AuthProvider>();

    if (identical(provider, _observedAuthProvider)) {
      return;
    }

    _observedAuthProvider?.removeListener(_handleAuthProviderChanged);

    _observedAuthProvider = provider;

    _lastAuthState = provider.isLoggedIn;

    _lastUserId = provider.isLoggedIn ? provider.userId : null;

    _lastSessionGeneration = provider.sessionGeneration;

    _lastCountryCode = _normalizeCountry(provider.countryCode);

    provider.addListener(_handleAuthProviderChanged);

    unawaited(_syncSocialConnection());
  }

  String? _normalizeCountry(String? country) {
    return CountryCatalog.normalize(country);
  }

  void _handleAuthProviderChanged() {
    final provider = _observedAuthProvider;

    if (provider == null || !mounted) return;

    final isLoggedIn = provider.isLoggedIn;

    final userId = isLoggedIn ? provider.userId : null;

    final sessionGeneration = provider.sessionGeneration;

    final countryCode = _normalizeCountry(provider.countryCode);

    final signedOut = _lastAuthState && !isLoggedIn;

    final authChanged =
        _lastAuthState != isLoggedIn ||
        _lastUserId != userId ||
        _lastSessionGeneration != sessionGeneration;

    final countryChanged = _lastCountryCode != countryCode;

    _lastAuthState = isLoggedIn;
    _lastUserId = userId;
    _lastSessionGeneration = sessionGeneration;
    _lastCountryCode = countryCode;

    if (authChanged) {
      unawaited(_syncSocialConnection());
      _navigationGeneration++;

      // Eski hesaba ait leaderboard isteklerini
      // hemen geçersiz kıl.
      context.read<LeaderboardProvider>().clearForAccountChange();

      _scheduleAuthRefresh(signedOut: signedOut);

      return;
    }

    if (countryChanged && isLoggedIn) {
      unawaited(_handleCountryChanged());
    }
  }

  // ---------------------------------------------------------
  // ACCOUNT CHANGE
  // ---------------------------------------------------------

  void _scheduleAuthRefresh({bool signedOut = false}) {
    if (!mounted) return;

    if (signedOut && _selectedIndex != 3) {
      setState(() {
        _selectedIndex = 3;
      });
    }

    if (_authRefreshScheduled) return;

    _authRefreshScheduled = true;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _authRefreshScheduled = false;

      if (!mounted) return;

      final generation = _navigationGeneration;

      unawaited(_refreshAfterAccountChange(generation));
    });

    WidgetsBinding.instance.ensureVisualUpdate();
  }

  Future<void> _handleAuthChanged() async {
    if (!mounted) return;

    // ProfilePage tarafından gönderilen callback.
    // AuthProvider değişikliği zaten dinlenmektedir.
    _handleAuthProviderChanged();
  }

  Future<void> _refreshAfterAccountChange(int generation) async {
    if (!_isCurrentNavigation(generation)) return;

    try {
      _puzzlePageKey.currentState?.resetPuzzleForAccountChange();

      _homePageKey.currentState?.refreshStatistics();

      await Future.wait<void>([
        _profilePageKey.currentState?.refreshProfile() ?? Future<void>.value(),

        _refreshAccountLeaderboards(generation),
      ]);
    } catch (error, stackTrace) {
      _logError('Hesap değişikliği yenileme hatası', error, stackTrace);
    }
  }

  Future<void> _refreshAccountLeaderboards(int generation) async {
    if (!_isCurrentNavigation(generation)) return;

    await _updateSignalRConnection();

    if (!_isCurrentNavigation(generation)) return;

    await _refreshAllLeaderboards();
  }

  Future<void> _handleCountryChanged() async {
    if (!mounted) return;

    final generation = _navigationGeneration;

    await _updateSignalRConnection();

    if (!_isCurrentNavigation(generation)) return;

    await _refreshAllLeaderboards();
  }

  // ---------------------------------------------------------
  // PROFILE REFRESH
  // ---------------------------------------------------------

  Future<void> _refreshProfileSummary({
    bool forceRefresh = false,
    bool refreshLoadedHistory = false,
  }) async {
    if (!mounted) return;

    final authProvider = context.read<AuthProvider>();

    if (!authProvider.isLoggedIn || authProvider.userId == null) {
      return;
    }

    final profileProvider = context.read<ProfileProvider>();

    final shouldRefreshHistory =
        refreshLoadedHistory &&
        (profileProvider.historyLoaded ||
            profileProvider.historyLoading ||
            profileProvider.historyLoadingMore);

    await Future.wait<void>([
      if (forceRefresh)
        profileProvider.refresh(forceRefresh: true)
      else
        profileProvider.loadSummary(),

      if (shouldRefreshHistory) profileProvider.refreshHistory(),
    ]);
  }

  // ---------------------------------------------------------
  // SIGNALR
  // ---------------------------------------------------------

  Future<void> _updateSignalRConnection() {
    final previousUpdate = _signalRUpdateFuture ?? Future<void>.value();

    final update = previousUpdate.then(
      (_) => _updateSignalRConnectionInternal(),
    );

    _signalRUpdateFuture = update;

    return update.whenComplete(() {
      if (identical(_signalRUpdateFuture, update)) {
        _signalRUpdateFuture = null;
      }
    });
  }

  Future<void> _updateSignalRConnectionInternal() async {
    if (!mounted) return;

    try {
      final authProvider = context.read<AuthProvider>();

      await authProvider.initialize();

      if (!mounted) return;

      if (!authProvider.isLoggedIn) {
        _guestCountryCode = await _countryPreferenceStorage.getCountryCode();

        if (!mounted) return;
      }

      final country = _effectiveCountry(authProvider);

      context.read<LeaderboardProvider>().setActiveCountry(country);

      await _signalRService.setCountryCode(country);

      if (!mounted) return;

      await _signalRService.connect();

      if (!mounted) return;

      await _signalRService.refreshSubscriptions();
    } catch (error, stackTrace) {
      _logError('SignalR bağlantı güncelleme hatası', error, stackTrace);
    }
  }

  Future<void> _refreshAllLeaderboards() async {
    if (!mounted) return;

    final authProvider = context.read<AuthProvider>();

    final leaderboardProvider = context.read<LeaderboardProvider>();

    await leaderboardProvider.refreshAllKnownLeaderboards(
      country: _effectiveCountry(authProvider),
    );
  }

  // ---------------------------------------------------------
  // NAVIGATION
  // ---------------------------------------------------------

  Widget _buildMorePage() {
    return Builder(
      builder: (context) {
        final l10n = AppLocalizations.of(context);
        final auth = context.watch<AuthProvider>();

        void open(Widget page, {bool sessionBound = true}) {
          final generation = auth.sessionGeneration;

          Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (routeContext) {
                final currentAuth = routeContext.watch<AuthProvider>();

                if (sessionBound &&
                    currentAuth.sessionGeneration != generation) {
                  final route = ModalRoute.of(routeContext);
                  final navigator = Navigator.of(routeContext);

                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (!routeContext.mounted ||
                        !navigator.mounted ||
                        route == null ||
                        !route.isActive) {
                      return;
                    }

                    navigator.removeRoute(route);
                  });

                  return const Scaffold(body: SizedBox.shrink());
                }

                return page;
              },
            ),
          );
        }

        return Scaffold(
          appBar: AppBar(title: Text(l10n.navigationMore)),
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Card(
                  child: Column(
                    children: [
                      ListTile(
                        leading: const Icon(Icons.person_outline),
                        title: Text(l10n.profile),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => open(
                          ProfilePage(
                            key: _profilePageKey,
                            onAuthChanged: _handleAuthChanged,
                          ),
                          sessionBound: false,
                        ),
                      ),
                      const Divider(height: 1),
                      ListTile(
                        leading: const Icon(Icons.people_outline),
                        title: Text(l10n.socialFriends),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => open(const FriendshipPage()),
                      ),
                      const Divider(height: 1),
                      ListTile(
                        leading: const _MessagingNavigationIcon(
                          selected: false,
                        ),
                        title: Text(l10n.socialMessages),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => open(const MessagingPage()),
                      ),
                      const Divider(height: 1),
                      ListTile(
                        leading: const Icon(Icons.settings_outlined),
                        title: Text(l10n.settings),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => open(
                          SettingsPage(
                            userId: auth.userId,
                            sessionGeneration: auth.sessionGeneration,
                            onAuthChanged: _handleAuthChanged,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _navigateTo(int index) {
    if (!mounted ||
        index < 0 ||
        index >= _pages.length ||
        index == _selectedIndex) {
      return;
    }

    if (_selectedIndex == 1) _puzzlePageKey.currentState?.leavePuzzleTab();

    setState(() {
      _selectedIndex = index;
    });

    switch (index) {
      case 0:
        _homePageKey.currentState?.refreshStatistics();
        break;

      case 1:
        _puzzlePageKey.currentState?.refreshPuzzle();
        break;

      case 2:
        _leaderboardPageKey.currentState?.refreshLeaderboard();
        break;
    }
  }

  // ---------------------------------------------------------
  // ERROR LOGGING
  // ---------------------------------------------------------

  void _logError(String message, Object error, StackTrace stackTrace) {
    if (kDebugMode) {
      debugPrint('$message: $error');

      debugPrintStack(stackTrace: stackTrace);
    }
  }

  // ---------------------------------------------------------
  // DISPOSE
  // ---------------------------------------------------------

  @override
  void dispose() {
    _navigationGeneration++;

    WidgetsBinding.instance.removeObserver(this);

    _observedAuthProvider?.removeListener(_handleAuthProviderChanged);

    _observedAuthProvider = null;

    _signalRService.onLeaderboardUpdated = null;
    _signalRService.onLeaderboardEvent = null;
    _signalRService.onConnectionRestored = null;

    unawaited(_signalRService.disconnect());
    unawaited(_socialSignalR.disconnect());

    super.dispose();
  }

  // ---------------------------------------------------------
  // UI
  // ---------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      body: IndexedStack(index: _selectedIndex, children: _pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: _navigateTo,
        destinations: [
          _CenteredNavigationDestination(
            icon: const Icon(Icons.home_outlined),
            selectedIcon: const Icon(Icons.home),
            label: l10n.home,
          ),
          _CenteredNavigationDestination(
            icon: const Icon(Icons.extension_outlined),
            selectedIcon: const Icon(Icons.extension),
            label: l10n.puzzle,
          ),
          _CenteredNavigationDestination(
            icon: const Icon(Icons.leaderboard_outlined),
            selectedIcon: const Icon(Icons.leaderboard),
            label: l10n.leaderboard,
          ),
          _CenteredNavigationDestination(
            icon: const _MoreNavigationIcon(selected: false),
            selectedIcon: const _MoreNavigationIcon(selected: true),
            label: l10n.navigationMore,
          ),
        ],
      ),
    );
  }
}

class _CenteredNavigationDestination extends NavigationDestination {
  const _CenteredNavigationDestination({
    required super.icon,
    required super.label,
    super.selectedIcon,
  });

  @override
  Widget build(BuildContext context) {
    return DefaultTextStyle.merge(
      textAlign: TextAlign.center,
      child: super.build(context),
    );
  }
}

class _MessagingNavigationIcon extends StatelessWidget {
  const _MessagingNavigationIcon({required this.selected});

  final bool selected;

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<MessagingProvider?>();
    final count = provider?.unreadCount ?? 0;

    return Badge(
      isLabelVisible: count > 0,
      label: Text(count > 99 ? '99+' : '$count'),
      child: Icon(selected ? Icons.chat_bubble : Icons.chat_bubble_outline),
    );
  }
}

class _MoreNavigationIcon extends StatelessWidget {
  const _MoreNavigationIcon({required this.selected});

  final bool selected;

  @override
  Widget build(BuildContext context) {
    final count = context.watch<MessagingProvider?>()?.unreadCount ?? 0;

    return Badge(
      isLabelVisible: count > 0,
      label: Text(count > 99 ? '99+' : '$count'),
      child: Icon(selected ? Icons.more_horiz : Icons.more_horiz_outlined),
    );
  }
}
