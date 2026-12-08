import 'package:daily_chess_puzzle/features/profile/models/profile_achievement.dart';
import 'package:daily_chess_puzzle/features/profile/models/profile_history_item.dart';
import 'package:daily_chess_puzzle/features/profile/widgets/profile_achievement_card.dart';
import 'package:daily_chess_puzzle/features/profile/widgets/profile_history_card.dart';
import 'package:daily_chess_puzzle/features/profile/screens/password_management_page.dart';
import 'package:daily_chess_puzzle/features/profile/screens/profile_watch_page.dart';
import 'package:daily_chess_puzzle/l10n/generated/app_localizations.dart';
import 'package:daily_chess_puzzle/providers/auth_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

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

      final achievement = ProfileAchievement.fromJson({
        'id': 'first_solve',
        'title': 'server title',
        'description': 'server description',
        'unlocked': true,
        'progress': 0,
        'goal': 0,
        'unlockedAtUtc': null,
      });

      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: SingleChildScrollView(
              child: ProfileAchievementCard(achievement: achievement),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.byType(ProfileAchievementCard), findsOneWidget);

      expect(tester.takeException(), isNull);

      await tester.pumpWidget(
        ChangeNotifierProvider(
          create: (_) => AuthProvider(),
          child: MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: const PasswordManagementPage(hasPassword: true),
          ),
        ),
      );

      await tester.pumpAndSettle();

      final submit = find.byType(ElevatedButton);

      await tester.scrollUntilVisible(
        submit,
        150,
        scrollable: find.byType(Scrollable).first,
        maxScrolls: 30,
      );

      expect(submit, findsOneWidget);
      await tester.ensureVisible(submit);
      await tester.pumpAndSettle();

      expect(tester.getSize(submit).height, greaterThanOrEqualTo(48));

      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());

      expect(tester.takeException(), isNull);
    });
  }

  Future<AppLocalizations> open(WidgetTester tester, Widget body) async {
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => AuthProvider(),
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(body: body),
        ),
      ),
    );
    await tester.pump();
    return AppLocalizations.of(tester.element(find.byType(body.runtimeType)));
  }

  testWidgets('Guest cannot load another player’s replay board', (
    tester,
  ) async {
    final l10n = await open(tester, const ProfileWatchPage(attemptId: 12));
    expect(find.text(l10n.watchLoginRequired), findsOneWidget);
    expect(
      tester
          .widget<IconButton>(find.widgetWithIcon(IconButton, Icons.swap_vert))
          .onPressed,
      isNull,
    );
  });
  testWidgets('Changing an existing password requires the current password', (
    tester,
  ) async {
    final l10n = await open(
      tester,
      const PasswordManagementPage(hasPassword: true),
    );
    final submit = find.byType(ElevatedButton);
    await tester.ensureVisible(submit);
    await tester.tap(submit);
    await tester.pump();
    expect(find.text(l10n.currentPasswordRequired), findsOneWidget);
  });
  testWidgets(
    'Known achievements use the localized title even if the server sends a different title',
    (tester) async {
      final achievement = ProfileAchievement.fromJson({
        'id': 'first_solve',
        'title': 'server title',
        'description': 'server description',
        'unlocked': true,
        'progress': 0,
        'goal': 0,
        'unlockedAtUtc': null,
      });
      final l10n = await open(
        tester,
        ProfileAchievementCard(achievement: achievement),
      );
      expect(find.text(l10n.achievementFirstSolveTitle), findsOneWidget);
      expect(find.text('server title'), findsNothing);
      expect(achievement.progressRatio, 1);
    },
  );
  testWidgets(
    'History card translates known themes once and opens the selected replay',
    (tester) async {
      var opened = false;
      final item = ProfileHistoryItem.fromJson({
        'id': 17,
        'puzzleId': 1,
        'playedOn': '2028-01-01',
        'submittedAtUtc': '2028-01-01T00:00:42Z',
        'seconds': 42,
        'wrongMoves': 1,
        'usedHint': true,
        'score': 601.25,
        'rating': 2001,
        'themes': 'fork fork',
        'kind': 'daily',
        'xp': 7,
      });
      final l10n = await open(
        tester,
        SingleChildScrollView(
          child: ProfileHistoryCard(item: item, onWatch: () => opened = true),
        ),
      );
      expect(find.text(l10n.themeFork), findsOneWidget);
      final watch = find.text(l10n.watchSolutionAgain);
      await tester.ensureVisible(watch);
      await tester.tap(watch);
      expect(opened, isTrue);
    },
  );

  test('depleted attempt is not a successful or perfect solve', () {
    final item = ProfileHistoryItem.fromJson({
      'id': 17,
      'puzzleId': 1,
      'playedOn': '2028-01-01',
      'submittedAtUtc': '2028-01-01T00:03:00Z',
      'seconds': 180,
      'wrongMoves': 0,
      'usedHint': false,
      'hintCount': 0,
      'score': 0,
      'rating': 2001,
      'themes': 'fork',
      'kind': 'daily',
      'xp': 0,
      'isSolved': false,
      'isScoreDepleted': true,
    });

    expect(item.isScoreDepleted, isTrue);
    expect(item.isSolved, isFalse);
    expect(item.isPerfect, isFalse);
    expect(item.hasEarnedXp, isFalse);
    expect(item.score, 0);
  });

  test('profile history preserves multiple hints', () {
    final item = ProfileHistoryItem.fromJson({
      'id': 18,
      'puzzleId': 1,
      'playedOn': '2028-01-01',
      'submittedAtUtc': '2028-01-01T00:01:00Z',
      'seconds': 60,
      'wrongMoves': 0,
      'usedHint': true,
      'hintCount': 2,
      'score': 350,
      'rating': 2001,
      'themes': 'fork',
      'kind': 'daily',
      'xp': 7,
      'isSolved': true,
      'isScoreDepleted': false,
    });

    expect(item.hintCount, 2);
    expect(item.usedHint, isTrue);
    expect(item.isSolved, isTrue);
    expect(item.isPerfect, isFalse);
    expect(item.isScoreDepleted, isFalse);
  });
}
