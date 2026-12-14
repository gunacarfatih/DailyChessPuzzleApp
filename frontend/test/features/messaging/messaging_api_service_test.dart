import 'package:flutter_test/flutter_test.dart';

import 'package:daily_chess_puzzle/core/storage/auth_storage.dart';
import 'package:daily_chess_puzzle/features/friendship/models/social_target_request.dart';
import 'package:daily_chess_puzzle/features/messaging/services/messaging_api_service.dart';

import '../../helpers/feature_api_test_harness.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late FeatureApiTestHarness harness;
  late MessagingApiService api;

  setUp(() async {
    harness = FeatureApiTestHarness();
    await harness.resetSession();
    api = MessagingApiService(dio: harness.dio);
  });

  tearDown(() async {
    harness.dispose();
    await AuthStorage.instance.beginSessionChange();
  });

  test('service captures current authentication generation', () {
    expect(api.sessionGeneration, AuthStorage.instance.sessionGeneration);
    expect(api.isCurrentSession, isTrue);
  });

  test('guest cannot list conversations', () async {
    await expectLater(
      api.getConversations(),
      throwsA(
        isA<StateError>().having(
          (error) => error.message,
          'message',
          'AUTH_SESSION_EXPIRED',
        ),
      ),
    );

    expect(harness.adapter.requests, isEmpty);
  });

  test('guest cannot open conversation', () async {
    await expectLater(
      api.openConversation(
        target: const SocialTargetRequest(
          username: 'player',
          publicId: 'public-1',
        ),
      ),
      throwsA(isA<StateError>()),
    );

    expect(harness.adapter.requests, isEmpty);
  });

  test('old service rejects new authentication generation', () async {
    await AuthStorage.instance.beginSessionChange();

    expect(api.isCurrentSession, isFalse);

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

    expect(harness.adapter.requests, isEmpty);
  });
}
