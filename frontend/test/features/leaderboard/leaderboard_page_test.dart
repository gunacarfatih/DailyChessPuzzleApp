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
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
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
  _TestEnvironment({bool fail = false})
    : api = _FakeLeaderboardApiService(fail) {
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
  _FakeLeaderboardApiService(this.fail);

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
        daily: const LeaderboardPeriod(period: 'daily'),
        weekly: const LeaderboardPeriod(period: 'weekly'),
        monthly: const LeaderboardPeriod(period: 'monthly'),
        allTime: const LeaderboardPeriod(period: 'alltime'),
      ),
    );
  }
}
