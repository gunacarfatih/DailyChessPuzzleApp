import 'package:flutter_test/flutter_test.dart';

import 'package:daily_chess_puzzle/core/storage/auth_storage.dart';
import 'package:daily_chess_puzzle/features/messaging/providers/messaging_provider.dart';
import 'package:daily_chess_puzzle/features/messaging/services/messaging_api_service.dart';

import '../../helpers/feature_api_test_harness.dart';
import '../../helpers/feature_auth_fixture.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late FeatureApiTestHarness harness;
  late MessagingProvider provider;

  setUp(() async {
    harness = FeatureApiTestHarness();
    await harness.resetSession();
    await signInFeatureTest();

    provider = MessagingProvider(
      ownerKey: 'messaging-test',
      api: MessagingApiService(dio: harness.dio),
    );
  });

  tearDown(() {
    provider.dispose();
    harness.dispose();
  });

  test('initial messaging state is empty', () {
    expect(provider.isInitialized, isFalse);
    expect(provider.isMutating, isFalse);
    expect(provider.outboxReady, isFalse);
    expect(provider.activeConversationId, isNull);
    expect(provider.conversation, isNull);
    expect(provider.messages, isEmpty);
    expect(provider.conversations, isEmpty);
    expect(provider.incomingRequests, isEmpty);
    expect(provider.outgoingRequests, isEmpty);
    expect(provider.pendingMessages, isEmpty);
    expect(provider.unreadCount, 0);
    expect(provider.canSend, isFalse);
  });

  test('no remote typing without active conversation', () {
    expect(provider.isRemoteTyping, isFalse);
  });

  test('successful conversation list clears loading state', () async {
    harness.adapter.success({
      'page': 1,
      'pageSize': 20,
      'hasNextPage': false,
      'items': [],
    });

    await provider.loadConversations();

    expect(provider.conversations, isEmpty);
    expect(provider.isLoading(MessagingSection.conversations), isFalse);
    expect(provider.errorFor(MessagingSection.conversations), isNull);
  });

  test('failed conversation request exposes error', () async {
    harness.adapter.failure(403, 'MESSAGING_FORBIDDEN');

    await provider.loadConversations();

    expect(provider.errorFor(MessagingSection.conversations), isNotNull);
    expect(provider.isLoading(MessagingSection.conversations), isFalse);
    expect(provider.conversations, isEmpty);
  });

  test('old account provider cannot fetch conversations', () async {
    await AuthStorage.instance.beginSessionChange();

    await provider.loadConversations();

    expect(provider.canSend, isFalse);
    expect(harness.adapter.requests, isEmpty);
  });

  test('old response is rejected after account change', () async {
    harness.adapter.success({
      'page': 1,
      'pageSize': 20,
      'hasNextPage': false,
      'items': [],
    });

    harness.adapter.beforeResponse = () async {
      await AuthStorage.instance.beginSessionChange();
    };

    await provider.loadConversations();

    expect(provider.conversations, isEmpty);
    expect(provider.canSend, isFalse);
  });
}
