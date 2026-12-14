import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:provider/provider.dart';

import 'package:daily_chess_puzzle/main.dart';
import 'package:daily_chess_puzzle/core/constants/api_constants.dart';
import 'package:daily_chess_puzzle/core/widgets/checkrix_logo.dart';
import 'package:daily_chess_puzzle/core/network/api_client.dart';
import 'package:daily_chess_puzzle/core/services/leaderboard_signalr_service.dart';
import 'package:daily_chess_puzzle/providers/auth_provider.dart';
import 'package:daily_chess_puzzle/providers/locale_provider.dart';
import 'package:daily_chess_puzzle/features/splash/screens/splash_page.dart';
import 'package:daily_chess_puzzle/features/navigation/main_navigation_page.dart';

class _FakeSignalRService extends LeaderboardSignalRService {
  bool _connected = false;

  int connectCalls = 0;
  int disconnectCalls = 0;

  @override
  bool get isConnected => _connected;

  @override
  Future<void> connect() async {
    connectCalls++;
    _connected = true;
  }

  @override
  Future<void> disconnect() async {
    disconnectCalls++;
    _connected = false;
  }

  @override
  Future<void> setCountryCode(String? countryCode) async {}

  @override
  Future<void> refreshSubscriptions() async {}
}

class _FakeApiAdapter implements HttpClientAdapter {
  final List<String> requests = [];
  final List<String> unexpectedRequests = [];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final path = options.uri.path;

    requests.add('${options.method} $path');

    if (options.method == 'GET' &&
        path == Uri.parse(ApiConstants.todayPuzzleEndpoint).path) {
      return _reply({
        'success': true,
        'data': {
          'id': 1,
          'difficulty': 'easy',
          'isSolved': false,
          'previousScore': null,
          'resettableSessionId': null,
        },
      });
    }

    if (options.method == 'GET' &&
        path == Uri.parse(ApiConstants.leaderboardEndpoint).path) {
      return _reply({
        'success': true,
        'data': {
          'daily': _period('daily'),
          'weekly': _period('weekly'),
          'monthly': _period('monthly'),
          'allTime': _period('alltime'),
          'customRange': null,
        },
      });
    }

    unexpectedRequests.add('${options.method} $path');

    return _reply({
      'success': false,
      'message': 'Unexpected test request: $path',
    }, statusCode: 404);
  }

  Map<String, dynamic> _period(String period) {
    return {
      'period': period,
      'entries': <Map<String, dynamic>>[],
      'totalPlayers': 0,
      'currentUser': null,
    };
  }

  ResponseBody _reply(Map<String, dynamic> body, {int statusCode = 200}) {
    return ResponseBody.fromString(
      jsonEncode(body),
      statusCode,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late HttpClientAdapter originalAdapter;
  late _FakeApiAdapter fakeAdapter;
  late _FakeSignalRService fakeSignalR;

  setUp(() {
    FlutterSecureStorage.setMockInitialValues(<String, String>{});

    SharedPreferences.setMockInitialValues(<String, Object>{});

    originalAdapter = ApiClient.dio.httpClientAdapter;

    fakeAdapter = _FakeApiAdapter();
    fakeSignalR = _FakeSignalRService();

    ApiClient.dio.httpClientAdapter = fakeAdapter;
  });

  tearDown(() {
    ApiClient.dio.httpClientAdapter = originalAdapter;
    fakeAdapter.close();
  });

  testWidgets('Checkrix uygulaması açılıyor ve ana navigasyona geçiyor', (
    WidgetTester tester,
  ) async {
    final localeProvider = LocaleProvider();

    await localeProvider.initialize();
    await localeProvider.setLanguage('tr');

    addTearDown(localeProvider.dispose);

    await tester.pumpWidget(
      ChangeNotifierProvider<LocaleProvider>.value(
        value: localeProvider,
        child: DailyChessPuzzleApp(signalRServiceFactory: () => fakeSignalR),
      ),
    );

    await tester.pump();

    // MaterialApp kontrolü.
    expect(find.byType(MaterialApp), findsOneWidget);

    final materialApp = tester.widget<MaterialApp>(find.byType(MaterialApp));

    expect(materialApp.title, 'Checkrix');

    // Splash ekranı görüntülenmeli.
    expect(find.byType(SplashPage), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);

    final splashContext = tester.element(find.byType(SplashPage));

    final authProvider = splashContext.read<AuthProvider>();

    await tester.pump();

    // Minimum splash süresi dolmadan ana ekran açılmamalı.
    await tester.pump(const Duration(milliseconds: 1000));

    expect(find.byType(SplashPage), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);

    // Minimum splash süresini tamamla.
    await tester.pump(const Duration(milliseconds: 800));

    // Başlangıç işlemlerinin tamamlanmasını bekle.
    for (var i = 0; i < 50; i++) {
      if (find.byType(MainNavigationPage).evaluate().isNotEmpty) {
        break;
      }

      await tester.pump(const Duration(milliseconds: 100));
    }

    // Sayfa geçiş animasyonu ve başlangıç işlemleri.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();

    // Ana ekran kontrolü.
    expect(find.byType(MainNavigationPage), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(AppBar),
        matching: find.byType(CheckrixLogo),
      ),
      findsOneWidget,
    );

    expect(find.byType(SplashPage), findsNothing);
    expect(find.byType(NavigationBar), findsOneWidget);

    // Kullanıcı misafir olarak açılmalı.
    expect(authProvider.isLoggedIn, isFalse);
    expect(authProvider.userId, isNull);

    // Navigasyon sekmeleri.
    expect(find.text('Ana Sayfa'), findsOneWidget);
    expect(find.text('Bulmaca'), findsOneWidget);
    expect(find.text('Liderlik Tablosu'), findsOneWidget);
    expect(find.text('Diğer'), findsOneWidget);
    expect(
      tester
          .widget<NavigationBar>(find.byType(NavigationBar))
          .destinations
          .length,
      4,
    );

    // SignalR bağlantısı sahte servis üzerinden kurulmalı.
    expect(fakeSignalR.connectCalls, greaterThan(0));
    expect(fakeSignalR.isConnected, isTrue);

    final navigation = find.byType(NavigationBar);

    // Bulmaca sekmesine geç.
    await tester.tap(
      find.descendant(of: navigation, matching: find.text('Bulmaca')),
    );

    await tester.pumpAndSettle();

    expect(tester.widget<NavigationBar>(navigation).selectedIndex, 1);

    // Ana sayfaya geri dön.
    await tester.tap(
      find.descendant(of: navigation, matching: find.text('Ana Sayfa')),
    );

    await tester.pumpAndSettle();

    expect(tester.widget<NavigationBar>(navigation).selectedIndex, 0);

    // Günlük bulmaca ve leaderboard istekleri yapılmış olmalı.
    expect(
      fakeAdapter.requests,
      contains('GET ${Uri.parse(ApiConstants.todayPuzzleEndpoint).path}'),
    );

    expect(
      fakeAdapter.requests,
      contains('GET ${Uri.parse(ApiConstants.leaderboardEndpoint).path}'),
    );

    // Widget ağacını güvenli şekilde kaldır.
    await tester.pumpWidget(const SizedBox.shrink());

    await tester.pumpAndSettle();

    // SignalR bağlantısı kapatılmış olmalı.
    expect(fakeSignalR.disconnectCalls, greaterThan(0));
    expect(fakeSignalR.isConnected, isFalse);

    // Tanımlanmamış API isteği olmamalı.
    expect(
      fakeAdapter.unexpectedRequests,
      isEmpty,
      reason: 'Beklenmeyen API istekleri tespit edildi.',
    );

    expect(tester.takeException(), isNull);
  });
}
