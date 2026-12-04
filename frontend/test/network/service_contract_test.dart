import 'package:daily_chess_puzzle/features/leaderboard/services/leaderboard_api_service.dart';
import 'package:daily_chess_puzzle/features/profile/services/profile_api_service.dart';
import 'package:daily_chess_puzzle/features/puzzle/services/puzzle_api_service.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late Dio dio;
  late List<RequestOptions> requests;
  dynamic data;
  int status = 200;
  setUp(() {
    requests = [];
    status = 200;
    data = {'success': true, 'data': <String, dynamic>{}};
    dio = Dio()
      ..interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            requests.add(options);
            handler.resolve(
              Response(requestOptions: options, data: data, statusCode: status),
            );
          },
        ),
      );
  });
  tearDown(() => dio.close());
  test('Leaderboard date range preserves calendar boundaries and omits unfiltered values', () async {
    final service = LeaderboardApiService(dio: dio);
    await service.getLeaderboard(country: '', period: 'all');
    expect(requests.single.queryParameters, {'limit': 10});
    await service.getLeaderboard(
      country: 'TR',
      period: 'weekly',
      limit: 5,
      startDate: DateTime(2028, 2, 29),
      endDate: DateTime(2028, 3, 1),
    );
    expect(requests.last.queryParameters, {
      'limit': 5,
      'country': 'TR',
      'period': 'weekly',
      'startDate': '2028-02-29',
      'endDate': '2028-03-01',
    });
  });
  test('Profile clamps pagination and discards a misleading success payload on HTTP failure', () async {
    final service = ProfileApiService(dio: dio);
    status = 503;
    final result = await service.getHistory(page: -1, pageSize: 999);
    expect(requests.single.queryParameters, {'page': 1, 'pageSize': 50});
    expect(result.success, isFalse);
    expect(result.data, isNull);
    expect(result.status, 503);
    await expectLater(service.getWatchData(0), throwsArgumentError);
    expect(requests, hasLength(1));
  });
  test('Malformed profile success payload fails explicitly', () async {
    data = {'success': true, 'data': []};
    await expectLater(
      ProfileApiService(dio: dio).getProfile(),
      throwsFormatException,
    );
  });
  test(
    'Practice reset uses the captured session id and requests a clean start',
    () async {
      final service = PuzzleApiService(dio: dio);
      data = null;
      status = 204;
      await service.resetDailySession(sessionId: 17, clientId: 'guest');
      expect(requests.single.method, 'POST');
      expect(requests.single.path, '/api/puzzle/session/17/reset');
      expect(requests.single.queryParameters, {'clientId': 'guest'});
      data = {'success': false};
      status = 409;
      await service.startPuzzleSession(clientId: 'guest');
      expect(requests.last.queryParameters, {
        'clientId': 'guest',
        'requireCleanPractice': true,
      });
    },
  );
}
