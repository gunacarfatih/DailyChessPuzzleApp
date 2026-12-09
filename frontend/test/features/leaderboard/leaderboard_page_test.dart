import 'dart:ui' show Tristate;

import 'package:daily_chess_puzzle/features/leaderboard/models/leaderboard_entry.dart';
import 'package:daily_chess_puzzle/features/leaderboard/models/leaderboard_period.dart';
import 'package:daily_chess_puzzle/features/leaderboard/models/leaderboard_response.dart';
import 'package:daily_chess_puzzle/core/models/api_response.dart';
import 'package:daily_chess_puzzle/features/leaderboard/screens/leaderboard_page.dart';
import 'package:daily_chess_puzzle/features/leaderboard/services/leaderboard_api_service.dart';
import 'package:daily_chess_puzzle/l10n/generated/app_localizations.dart';
import 'package:daily_chess_puzzle/l10n/generated/app_localizations_tr.dart';
import 'package:daily_chess_puzzle/providers/auth_provider.dart';
import 'package:daily_chess_puzzle/providers/leaderboard_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  // POPULATED_LEADERBOARD_MATRIX
  for (final (size, scale) in <(Size, double)>[
    (const Size(320, 640), 1.0),
    (const Size(360, 800), 1.5),
    (const Size(390, 844), 2.0),
    (const Size(844, 390), 1.0),
    (const Size(800, 1024), 1.0),
  ]) {
    testWidgets(
      'Populated leaderboard ${size.width}x${size.height} scale=$scale',
      (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        tester.platformDispatcher.textScaleFactorTestValue = scale;

        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

        SharedPreferences.setMockInitialValues({});

        final entries = List.generate(
          10,
          (index) => LeaderboardEntry(
            rank: index + 1,
            publicId: 'player-${index + 1}',
            username: 'LongChessPlayer${index + 1}',
            totalScore: 987654.0 - index * 1000,
            solvedCount: 987 - index,
          ),
        );

        final environment = _TestEnvironment(rankings: entries);
        final semantics = tester.ensureSemantics();

        try {
          await environment.open(tester);
          await tester.pumpAndSettle();

          expect(find.byType(LeaderboardPage), findsOneWidget);
          expect(tester.takeException(), isNull);

          final l10n = AppLocalizationsTr();
          final global = find.text(l10n.global);

          await tester.ensureVisible(global);

          final globalNode = tester.getSemantics(global);
          final globalData = globalNode.getSemanticsData();

          expect(
            globalData.flagsCollection.isSelected == Tristate.isTrue,
            isTrue,
          );
          expect(globalData.flagsCollection.isButton, isTrue);
          expect(globalData.hasAction(SemanticsAction.tap), isTrue);

          final globalTarget = find
              .ancestor(of: global, matching: find.byType(InkWell))
              .first;

          expect(tester.getSize(globalTarget).height, greaterThanOrEqualTo(48));

          expect(tester.getSize(globalTarget).width, greaterThanOrEqualTo(48));

          expect(globalNode.getSemanticsData().label, contains(l10n.global));

          final daily = find.text(l10n.periodDaily);
          final weekly = find.text(l10n.periodWeekly);

          await tester.ensureVisible(daily);

          final dailyNode = tester.getSemantics(daily);
          final dailyData = dailyNode.getSemanticsData();

          expect(
            dailyData.flagsCollection.isSelected == Tristate.isTrue,
            isTrue,
          );
          expect(dailyData.flagsCollection.isButton, isTrue);
          expect(dailyData.hasAction(SemanticsAction.tap), isTrue);

          final dailyTarget = find
              .ancestor(of: daily, matching: find.byType(InkWell))
              .first;

          expect(tester.getSize(dailyTarget).height, greaterThanOrEqualTo(48));

          expect(tester.getSize(dailyTarget).width, greaterThanOrEqualTo(48));

          expect(
            dailyNode.getSemanticsData().label,
            contains(l10n.periodDaily),
          );

          await tester.ensureVisible(weekly);
          await tester.tap(weekly);
          await tester.pumpAndSettle();

          final weeklyData = tester.getSemantics(weekly).getSemanticsData();

          expect(
            weeklyData.flagsCollection.isSelected == Tristate.isTrue,
            isTrue,
          );
          expect(weeklyData.hasAction(SemanticsAction.tap), isTrue);

          final updatedDailyData = tester
              .getSemantics(daily)
              .getSemanticsData();

          expect(
            updatedDailyData.flagsCollection.isSelected == Tristate.isTrue,
            isFalse,
          );

          expect(tester.takeException(), isNull);

          final player = find.text('LongChessPlayer4');

          final vertical = find.byWidgetPredicate(
            (widget) =>
                widget is Scrollable &&
                widget.axisDirection == AxisDirection.down,
          );

          await tester.scrollUntilVisible(
            player,
            180,
            scrollable: vertical.first,
            maxScrolls: 40,
          );

          expect(player, findsWidgets);
          expect(tester.takeException(), isNull);

          final lastPlayer = find.text('LongChessPlayer10');

          await tester.scrollUntilVisible(
            lastPlayer,
            180,
            scrollable: vertical.first,
            maxScrolls: 40,
          );

          expect(lastPlayer, findsWidgets);
          expect(tester.takeException(), isNull);
        } finally {
          semantics.dispose();
          await environment.close(tester);
        }

        expect(tester.takeException(), isNull);
      },
    );
  }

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

      SharedPreferences.setMockInitialValues({});

      final environment = _TestEnvironment();

      try {
        await environment.open(tester);
        await tester.pumpAndSettle();

        expect(find.byType(LeaderboardPage), findsOneWidget);

        expect(find.text(AppLocalizationsTr().topPlayers), findsOneWidget);

        expect(tester.takeException(), isNull);

        final country = find.byTooltip(AppLocalizationsTr().selectCountry);

        expect(country, findsOneWidget);

        await tester.ensureVisible(country);
        await tester.tap(country);
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey('country_picker_search')),
          findsOneWidget,
        );

        expect(tester.takeException(), isNull);
      } finally {
        await environment.close(tester);
      }

      expect(tester.takeException(), isNull);
    });
  }

  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('loads global data without requesting device location', (
    tester,
  ) async {
    final environment = _TestEnvironment();
    await environment.open(tester);
    await tester.pump();

    expect(environment.api.requestedCountries, [null]);
    expect(environment.provider.isLoadingFor(null, period: 'daily'), isFalse);
    expect(find.text(AppLocalizationsTr().topPlayers), findsOneWidget);
    expect(find.text(AppLocalizationsTr().noRankingData), findsOneWidget);
    expect(tester.takeException(), isNull);

    await environment.close(tester);
  });

  testWidgets('guest can choose and persist a country manually', (
    tester,
  ) async {
    final environment = _TestEnvironment();
    await environment.open(tester);
    await tester.pump();

    await tester.tap(find.byTooltip(AppLocalizationsTr().selectCountry));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('country_picker_search')),
      'Germany',
    );
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('country_picker_DE')));
    await tester.pumpAndSettle();

    expect(await environment.preferencesCountry(), 'DE');
    expect(environment.api.requestedCountries, contains('DE'));
    expect(find.textContaining('Almanya'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await environment.close(tester);
  });

  testWidgets('API failure exits loading and shows a localized safe message', (
    tester,
  ) async {
    final environment = _TestEnvironment(fail: true);
    await environment.open(tester);
    await tester.pumpAndSettle();

    expect(environment.provider.isLoadingFor(null, period: 'daily'), isFalse);
    expect(environment.provider.errorFor(null, period: 'daily'), isNotNull);
    expect(
      find.text(AppLocalizationsTr().apiInternalServerError),
      findsOneWidget,
    );
    expect(find.text('server private detail'), findsNothing);
    expect(tester.takeException(), isNull);

    await environment.close(tester);
  });
}

class _TestEnvironment {
  _TestEnvironment({
    bool fail = false,
    List<LeaderboardEntry> rankings = const [],
  }) : api = _FakeLeaderboardApiService(fail, rankings: rankings) {
    provider = LeaderboardProvider(apiService: api);
  }

  final _FakeLeaderboardApiService api;
  late final LeaderboardProvider provider;
  final AuthProvider auth = AuthProvider();

  Future<void> open(WidgetTester tester) async {
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<AuthProvider>.value(value: auth),
          ChangeNotifierProvider<LeaderboardProvider>.value(value: provider),
        ],
        child: MaterialApp(
          locale: const Locale('tr'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: const LeaderboardPage(),
        ),
      ),
    );
    await tester.pump();
  }

  Future<String?> preferencesCountry() async =>
      (await SharedPreferences.getInstance()).getString(
        'preferred_leaderboard_country_code',
      );

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox.shrink());
    provider.dispose();
    auth.dispose();
  }
}

class _FakeLeaderboardApiService implements LeaderboardApiService {
  _FakeLeaderboardApiService(this.fail, {this.rankings = const []});

  final List<LeaderboardEntry> rankings;

  final bool fail;
  final List<String?> requestedCountries = [];

  @override
  Future<ApiResponse<LeaderboardResponse>> getLeaderboard({
    String? country,
    int limit = 10,
    DateTime? startDate,
    DateTime? endDate,
    String? period,
  }) async {
    requestedCountries.add(country);
    if (fail) {
      return const ApiResponse<LeaderboardResponse>(
        success: false,
        status: 503,
        errorCode: 'INTERNAL_SERVER_ERROR',
        message: 'server private detail',
      );
    }
    return ApiResponse<LeaderboardResponse>(
      success: true,
      data: LeaderboardResponse(
        daily: LeaderboardPeriod(period: 'daily', rankings: rankings),
        weekly: LeaderboardPeriod(period: 'weekly', rankings: rankings),
        monthly: LeaderboardPeriod(period: 'monthly', rankings: rankings),
        allTime: LeaderboardPeriod(period: 'alltime', rankings: rankings),
      ),
    );
  }
}
