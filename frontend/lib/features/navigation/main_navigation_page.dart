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
import '../../core/storage/country_preference_storage.dart';

import '../home/screens/home_page.dart';
import '../puzzle/screens/puzzle_page.dart';
import '../puzzle/services/puzzle_api_service.dart';
import '../leaderboard/screens/leaderboard_page.dart';
import '../profile/screens/profile_page.dart';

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
    ProfilePage(key: _profilePageKey, onAuthChanged: _handleAuthChanged),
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

      case 3:
        _profilePageKey.currentState?.refreshProfile();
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
            icon: const Icon(Icons.person_outline),
            selectedIcon: const Icon(Icons.person),
            label: l10n.profile,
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
