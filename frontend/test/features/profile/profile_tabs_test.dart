import 'package:daily_chess_puzzle/features/home/screens/home_page.dart';
import 'package:daily_chess_puzzle/features/profile/models/profile_summary.dart';
import 'package:daily_chess_puzzle/features/profile/screens/profile_page.dart';
import 'package:daily_chess_puzzle/features/profile/screens/profile_history_page.dart';
import 'package:daily_chess_puzzle/features/profile/screens/profile_achievements_page.dart';
import 'package:daily_chess_puzzle/features/profile/widgets/profile_progress_card.dart';
import 'package:daily_chess_puzzle/features/profile/widgets/profile_section.dart';
import 'package:daily_chess_puzzle/l10n/generated/app_localizations.dart';
import 'package:daily_chess_puzzle/providers/auth_provider.dart';
import 'package:daily_chess_puzzle/providers/profile_provider.dart';
import 'package:daily_chess_puzzle/providers/leaderboard_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Member extends AuthProvider {
  @override
  Future<void> initialize() async {}
  @override
  bool get isLoggedIn => true;
  @override
  int get userId => 7;
  @override
  String get username => 'player';
}

class _Leaderboard extends LeaderboardProvider {
  @override
  Future<void> loadLeaderboard({
    String? country,
    String period = 'all',
    bool forceRefresh = false,
  }) async {}
}

class _Profile extends ProfileProvider {
  @override
  final ProfileSummary summary = ProfileSummary.fromJson({
    'xp': 250,
    'level': 3,
    'rank': 'gold',
    'currentStreak': 2,
    'bestStreak': 4,
    'solved': 4,
    'dailySolved': 3,
    'bonusSolved': 1,
    'perfect': 1,
    'noHint': 2,
    'noWrong': 2,
    'hardSolved': 1,
    'averageSeconds': 15,
    'averageWrongMoves': 0.5,
    'levelProgress': 0.5,
    'achievements': [],
    'achievementCount': 1,
  });
}

void main() {
  // RESPONSIVE_TEST_MATRIX
  for (final (size, scale) in <(Size, double)>[
    (const Size(320, 640), 1.0),
    (const Size(360, 800), 1.5),
    (const Size(390, 844), 2.0),
    (const Size(844, 390), 1.0),
    (const Size(800, 1024), 1.0),
  ]) {
    testWidgets('Responsive layout ${size.width}x${size.height} scale=$scale', (
      tester,
    ) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = scale;

      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      SharedPreferences.setMockInitialValues({'client_id': 'member'});

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<AuthProvider>(create: (_) => _Member()),
            ChangeNotifierProvider<LeaderboardProvider>(
              create: (_) => _Leaderboard(),
            ),
            ChangeNotifierProvider<ProfileProvider>(create: (_) => _Profile()),
          ],
          child: const MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: ProfilePage(),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.byType(ProfilePage), findsOneWidget);
      expect(find.byType(ProfileProgressCard), findsOneWidget);

      expect(tester.takeException(), isNull);

      final l10n = AppLocalizations.of(
        tester.element(find.byType(ProfilePage)),
      );

      final achievements = find.text(l10n.achievements).first;

      await tester.ensureVisible(achievements);
      await tester.tap(achievements);
      await tester.pumpAndSettle();

      expect(find.byType(ProfileAchievementsPage), findsOneWidget);

      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());

      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('Rank and XP header stays in place when switching profile tabs', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(430, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({'client_id': 'member'});
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<AuthProvider>(create: (_) => _Member()),
          ChangeNotifierProvider<LeaderboardProvider>(
            create: (_) => _Leaderboard(),
          ),
          ChangeNotifierProvider<ProfileProvider>(create: (_) => _Profile()),
        ],
        child: const MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: ProfilePage(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final l10n = AppLocalizations.of(tester.element(find.byType(ProfilePage)));
    final header = find.byType(ProfileProgressCard);
    final before = tester.getRect(header);
    expect(tester.widget<ProfileProgressCard>(header).embedded, isTrue);
    expect(find.text(l10n.rankGold), findsWidgets);
    final tabs = find.byType(SegmentedButton<int>);
    await tester.tap(
      find.descendant(of: tabs, matching: find.text(l10n.achievements)),
    );
    await tester.pumpAndSettle();
    expect(find.byType(ProfileAchievementsPage), findsOneWidget);
    expect(tester.getRect(header), before);
    final categories = tester.widgetList<ProfileSection>(
      find.byType(ProfileSection),
    );
    expect(categories, isNotEmpty);
    expect(categories.every((item) => !item.initiallyExpanded), isTrue);
    await tester.tap(
      find.descendant(of: tabs, matching: find.text(l10n.puzzleHistory)),
    );
    await tester.pumpAndSettle();
    expect(find.byType(ProfileHistoryPage), findsOneWidget);
    expect(tester.getRect(header), before);
  });

  // RESPONSIVE_HOME_MATRIX
  for (final (size, scale) in <(Size, double)>[
    (const Size(320, 640), 1.0),
    (const Size(360, 800), 1.5),
    (const Size(390, 844), 2.0),
    (const Size(844, 390), 1.0),
    (const Size(800, 1024), 1.0),
  ]) {
    testWidgets('Home responsive ${size.width}x${size.height} scale=$scale', (
      tester,
    ) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = scale;

      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      SharedPreferences.setMockInitialValues({'client_id': 'member'});

      var puzzleOpened = false;

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<AuthProvider>(create: (_) => _Member()),
            ChangeNotifierProvider<LeaderboardProvider>(
              create: (_) => _Leaderboard(),
            ),
            ChangeNotifierProvider<ProfileProvider>(create: (_) => _Profile()),
          ],
          child: MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: HomePage(
              onOpenPuzzle: () => puzzleOpened = true,
              onOpenLeaderboard: () {},
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.byType(HomePage), findsOneWidget);
      expect(tester.takeException(), isNull);

      final button = find.byType(ElevatedButton).first;

      await tester.ensureVisible(button);
      await tester.pumpAndSettle();

      expect(tester.getSize(button).height, greaterThanOrEqualTo(48));

      await tester.tap(button);
      await tester.pumpAndSettle();

      expect(puzzleOpened, isTrue);
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
