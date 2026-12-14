import 'package:flutter_test/flutter_test.dart';

import 'package:daily_chess_puzzle/core/network/api_client.dart';
import 'package:daily_chess_puzzle/core/storage/auth_storage.dart';
import 'package:daily_chess_puzzle/features/friendship/models/social_target_request.dart';
import 'package:daily_chess_puzzle/features/messaging/services/messaging_api_service.dart';
import 'package:daily_chess_puzzle/features/messaging/services/messaging_endpoints.dart';

import '../../helpers/feature_api_test_harness.dart';
import '../../helpers/feature_auth_fixture.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late FeatureApiTestHarness harness;
  late MessagingApiService api;

  setUp(() async {
    harness = FeatureApiTestHarness();
    await harness.resetSession();
    await signInFeatureTest();
    api = MessagingApiService(dio: harness.dio);
  });

  tearDown(() async {
    harness.dispose();
    await AuthStorage.instance.beginSessionChange();
  });

  test('authenticated request sends bearer and generation', () async {
    harness.adapter.success({
      'page': 1,
      'pageSize': 20,
      'hasNextPage': false,
      'items': [],
    });

    final result = await api.getConversations();

    final request = harness.adapter.lastRequest;

    expect(request.method, 'GET');
    expect(request.path, MessagingEndpoints.conversations);
    expect(request.headers['Authorization'], 'Bearer feature-test-token');
    expect(
      request.extra[ApiClient.sessionGenerationKey],
      AuthStorage.instance.sessionGeneration,
    );

    expect(result.success, isTrue);
    expect(result.data!.items, isEmpty);
  });

  test('conversation pagination is preserved', () async {
    harness.adapter.success({
      'page': 3,
      'pageSize': 10,
      'hasNextPage': true,
      'items': [],
    });

    final result = await api.getConversations(page: 3, pageSize: 10);

    expect(harness.adapter.lastRequest.queryParameters, {
      'page': 3,
      'pageSize': 10,
    });

    expect(result.data!.page, 3);
    expect(result.data!.hasNextPage, isTrue);
  });

  test('open conversation sends public target identity', () async {
    harness.adapter.failure(403, 'MESSAGING_FORBIDDEN');

    const target = SocialTargetRequest(
      username: 'opponent',
      publicId: 'public-2',
    );

    final result = await api.openConversation(target: target);

    expect(harness.adapter.lastRequest.method, 'POST');
    expect(
      harness.adapter.lastRequest.path,
      MessagingEndpoints.openConversation,
    );
    expect(harness.adapter.lastRequest.data, target.toJson());
    expect(result.success, isFalse);
    expect(result.status, 403);
    expect(result.data, isNull);
  });

  test('history preserves sequence cursor', () async {
    harness.adapter.failure(404, 'CONVERSATION_NOT_FOUND');

    await api.getHistory(
      conversationId: 'conversation-1',
      beforeSequence: 42,
      pageSize: 25,
    );

    expect(
      harness.adapter.lastRequest.path,
      MessagingEndpoints.messages('conversation-1'),
    );
    expect(harness.adapter.lastRequest.queryParameters, {
      'beforeSequence': 42,
      'pageSize': 25,
    });
  });

  test('successful envelope without data is rejected', () async {
    harness.adapter.success(null);

    await expectLater(api.getConversations(), throwsFormatException);
  });

  test('HTTP failure discards unexpected successful data', () async {
    harness.adapter.statusCode = 403;
    harness.adapter.response = {
      'success': true,
      'data': {'unexpected': true},
    };

    final result = await api.getConversations();

    expect(result.success, isFalse);
    expect(result.data, isNull);
  });

  test('response is rejected after account switch', () async {
    harness.adapter.success({
      'page': 1,
      'pageSize': 20,
      'hasNextPage': false,
      'items': [],
    });

    harness.adapter.beforeResponse = () async {
      await signInFeatureTest(userId: 2, token: 'second-account-token');
    };

    await expectLater(
      api.getConversations(),
      throwsA(
        isA<StateError>().having(
          (error) => error.message,
          'message',
          'AUTH_SESSION_CHANGED',
        ),
      ),
    );

    expect(harness.adapter.requests, hasLength(1));
    expect(api.isCurrentSession, isFalse);
  });
}
