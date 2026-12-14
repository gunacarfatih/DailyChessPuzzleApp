import 'dart:ui' show Tristate;

import 'package:daily_chess_puzzle/core/services/leaderboard_signalr_service.dart';
import 'package:daily_chess_puzzle/features/navigation/main_navigation_page.dart';
import 'package:daily_chess_puzzle/l10n/generated/app_localizations.dart';
import 'package:daily_chess_puzzle/providers/auth_provider.dart';
import 'package:daily_chess_puzzle/providers/leaderboard_provider.dart';
import 'package:daily_chess_puzzle/providers/profile_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:daily_chess_puzzle/core/models/api_response.dart';
import 'package:daily_chess_puzzle/features/puzzle/models/puzzle.dart';
import 'package:daily_chess_puzzle/features/puzzle/services/puzzle_api_service.dart';
import 'package:daily_chess_puzzle/features/puzzle/screens/puzzle_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:signalr_netcore/signalr_client.dart';

class _PuzzleApi extends PuzzleApiService {
  @override
  Future<ApiResponse<Puzzle>> getTodayPuzzle({
    required String clientId,
  }) async => const ApiResponse(
    success: true,
    data: Puzzle(id: 1, difficulty: 'easy', isSolved: false),
  );
}

class _Guest extends AuthProvider {
  @override
  Future<void> initialize() async {}
}

class _Leaderboard extends LeaderboardProvider {
  @override
  Future<void> loadLeaderboard({
    String? country,
    String period = 'all',
    bool forceRefresh = false,
  }) async {}

  @override
  Future<void> refreshAllKnownLeaderboards({String? country}) async {}

  @override
  Future<void> refreshLeaderboard({
    String? country,
    String period = 'all',
  }) async {}
}

class _Hub extends Fake implements HubConnection {
  @override
  HubConnectionState state = HubConnectionState.Disconnected;

  @override
  Future<void> start() async {
    state = HubConnectionState.Connected;
  }

  @override
  Future<void> stop() async {
    state = HubConnectionState.Disconnected;
  }

  @override
  void on(String name, MethodInvocationFunc callback) {}

  @override
  void onclose(ClosedCallback callback) {}

  @override
  void onreconnected(ReconnectedCallback callback) {}

  @override
  Future<Object?> invoke(String methodName, {List<Object>? args}) async => null;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  for (final (size, scale) in <(Size, double)>[
    (const Size(320, 640), 1.0),
    (const Size(360, 800), 1.5),
    (const Size(390, 844), 2.0),
    (const Size(844, 390), 1.0),
    (const Size(800, 1024), 1.0),
  ]) {
    testWidgets('Navigation ${size.width}x${size.height} scale=$scale', (
      tester,
    ) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = scale;

      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      SharedPreferences.setMockInitialValues({
        'client_id': 'navigation-test-guest',
      });

      final auth = _Guest();
      final leaderboard = _Leaderboard();
      final profile = ProfileProvider();
      final hub = _Hub();

      final semantics = tester.ensureSemantics();

      try {
        await tester.pumpWidget(
          MultiProvider(
            providers: [
              ChangeNotifierProvider<AuthProvider>.value(value: auth),
              ChangeNotifierProvider<LeaderboardProvider>.value(
                value: leaderboard,
              ),
              ChangeNotifierProvider<ProfileProvider>.value(value: profile),
            ],
            child: MaterialApp(
              supportedLocales: AppLocalizations.supportedLocales,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              home: MainNavigationPage(
                puzzleApiService: _PuzzleApi(),
                signalRServiceFactory: () =>
                    LeaderboardSignalRService(connectionFactory: () => hub),
              ),
            ),
          ),
        );

        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));

        final navigation = find.byType(NavigationBar);

        expect(navigation, findsOneWidget);

        final l10n = AppLocalizations.of(tester.element(navigation));

        final labels = [l10n.home, l10n.puzzle, l10n.leaderboard, l10n.navigationMore];

        for (var index = 0; index < labels.length; index++) {
          final destination = find.descendant(
            of: navigation,
            matching: find.text(labels[index]),
          );

          expect(destination, findsOneWidget);

          final node = tester.getSemantics(destination);
          final data = node.getSemanticsData();

          expect(data.label, contains(labels[index]));
          expect(data.hasAction(SemanticsAction.tap), isTrue);

          expect(
            data.flagsCollection.isSelected == Tristate.isTrue,
            index == 0,
          );

          final target = find.ancestor(
            of: destination,
            matching: find.byWidgetPredicate(
              (widget) => widget is NavigationDestination,
            ),
          );

          expect(target, findsOneWidget);

          final targetSize = tester.getSize(target);

          expect(targetSize.width, greaterThanOrEqualTo(48));
          expect(targetSize.height, greaterThanOrEqualTo(48));
        }

        expect(tester.widget<NavigationBar>(navigation).selectedIndex, 0);

        for (final index in [1, 2, 3, 0]) {
          final destination = find.descendant(
            of: navigation,
            matching: find.text(labels[index]),
          );

          await tester.tap(destination);
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 500));

          expect(tester.widget<NavigationBar>(navigation).selectedIndex, index);

          final selectedNode = tester.getSemantics(destination);

          expect(
            selectedNode.getSemanticsData().flagsCollection.isSelected ==
                Tristate.isTrue,
            isTrue,
          );

          if (index == 1) {
            expect(find.byType(PuzzlePage), findsOneWidget);
            expect(find.text(l10n.startPuzzle), findsOneWidget);
          }

          expect(tester.takeException(), isNull);
        }
      } finally {
        semantics.dispose();

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();

        auth.dispose();
        leaderboard.dispose();
        profile.dispose();
      }

      expect(tester.takeException(), isNull);
    });
  }
}
