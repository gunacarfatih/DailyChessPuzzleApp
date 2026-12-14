import 'package:flutter_test/flutter_test.dart';

import 'package:daily_chess_puzzle/core/storage/auth_storage.dart';
import 'package:daily_chess_puzzle/features/friendship/providers/friendship_provider.dart';
import 'package:daily_chess_puzzle/features/friendship/services/friendship_api_service.dart';

import '../../helpers/feature_api_test_harness.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late FeatureApiTestHarness harness;
  late FriendshipProvider provider;

  setUp(() async {
    harness = FeatureApiTestHarness();
    await harness.resetSession();

    provider = FriendshipProvider(api: FriendshipApiService(dio: harness.dio));
  });

  tearDown(() {
    provider.dispose();
    harness.dispose();
  });

  test('initial social collections are empty', () {
    expect(provider.friends, isEmpty);
    expect(provider.incomingRequests, isEmpty);
    expect(provider.outgoingRequests, isEmpty);
    expect(provider.searchResults, isEmpty);
    expect(provider.blockedUsers, isEmpty);
  });

  test('unknown relationship has no cached value', () {
    expect(provider.relationshipFor('unknown-user'), isNull);
  });

  test('unknown presence has no cached value', () {
    expect(provider.presenceFor('unknown-user'), isNull);
  });

  test('successful empty friend list is accepted', () async {
    harness.adapter.success({
      'page': 1,
      'pageSize': 20,
      'hasNextPage': false,
      'items': [],
    });

    await provider.loadFriends();

    expect(provider.friends, isEmpty);
    expect(harness.adapter.requests, hasLength(1));
  });

  test('failed friend list does not populate state', () async {
    harness.adapter.failure(403, 'SOCIAL_FORBIDDEN');

    await provider.loadFriends();

    expect(provider.friends, isEmpty);
    expect(harness.adapter.requests, hasLength(1));
  });

  test('old provider cannot load after account change', () async {
    await AuthStorage.instance.beginSessionChange();

    await provider.loadFriends();

    expect(provider.friends, isEmpty);
    expect(harness.adapter.requests, isEmpty);
  });

  test('stale response cannot populate friend list', () async {
    harness.adapter.success({
      'page': 1,
      'pageSize': 20,
      'hasNextPage': false,
      'items': [],
    });

    harness.adapter.beforeResponse = () async {
      await AuthStorage.instance.beginSessionChange();
    };

    await provider.loadFriends();

    expect(provider.friends, isEmpty);
    expect(harness.adapter.requests, hasLength(1));
  });
}
