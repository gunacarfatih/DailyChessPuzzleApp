import 'package:flutter_test/flutter_test.dart';

import 'package:daily_chess_puzzle/core/storage/auth_storage.dart';
import 'package:daily_chess_puzzle/features/friendship/models/social_enums.dart';
import 'package:daily_chess_puzzle/features/friendship/models/social_target_request.dart';
import 'package:daily_chess_puzzle/features/friendship/services/friendship_api_service.dart';
import 'package:daily_chess_puzzle/features/friendship/services/friendship_endpoints.dart';

import '../../helpers/feature_api_test_harness.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late FeatureApiTestHarness harness;
  late FriendshipApiService api;

  setUp(() async {
    harness = FeatureApiTestHarness();
    await harness.resetSession();
    api = FriendshipApiService(dio: harness.dio);
  });

  tearDown(() async {
    harness.dispose();
    await AuthStorage.instance.beginSessionChange();
  });

  test('search trims input and preserves pagination', () async {
    harness.adapter.success({
      'page': 2,
      'pageSize': 10,
      'hasNextPage': false,
      'items': [
        {'publicId': 'public-1', 'username': 'player', 'countryCode': 'TR'},
      ],
    });

    final result = await api.searchUsers(
      query: '  player  ',
      page: 2,
      pageSize: 10,
    );

    final request = harness.adapter.lastRequest;

    expect(request.method, 'GET');
    expect(request.path, FriendshipEndpoints.searchUsers);
    expect(request.queryParameters, {
      'query': 'player',
      'page': 2,
      'pageSize': 10,
    });

    expect(result.success, isTrue);
    expect(result.data!.items.single.username, 'player');
    expect(result.data!.hasNextPage, isFalse);
  });

  test('invalid pagination is rejected before HTTP', () {
    expect(
      () => api.searchUsers(query: 'player', page: 0),
      throwsArgumentError,
    );

    expect(harness.adapter.requests, isEmpty);
  });

  test('relationship preserves independent permissions', () async {
    harness.adapter.success({
      'status': SocialRelationshipStatus.friends.wireValue,
      'canSendFriendRequest': false,
      'canSendMessageRequest': true,
      'canSendBattleInvite': false,
    });

    const target = SocialTargetRequest(
      username: 'player',
      publicId: 'public-1',
    );

    final result = await api.getRelationship(target: target);

    expect(harness.adapter.lastRequest.method, 'POST');
    expect(harness.adapter.lastRequest.path, FriendshipEndpoints.relationship);
    expect(harness.adapter.lastRequest.data, target.toJson());

    expect(result.data!.isFriend, isTrue);
    expect(result.data!.canSendMessageRequest, isTrue);
    expect(result.data!.canSendBattleInvite, isFalse);
  });

  test('blocked operation preserves error code', () async {
    harness.adapter.failure(403, 'SOCIAL_OPERATION_BLOCKED');

    final result = await api.getRelationship(
      target: const SocialTargetRequest(
        username: 'player',
        publicId: 'public-1',
      ),
    );

    expect(result.success, isFalse);
    expect(result.status, 403);
    expect(result.errorCode, 'SOCIAL_OPERATION_BLOCKED');
    expect(result.data, isNull);
  });

  test('missing successful response data is rejected', () async {
    harness.adapter.success(null);

    await expectLater(api.searchUsers(query: 'player'), throwsFormatException);
  });

  test('stale service cannot search after session change', () async {
    await AuthStorage.instance.beginSessionChange();

    await expectLater(api.searchUsers(query: 'player'), throwsA(anything));

    expect(harness.adapter.requests, isEmpty);
  });
}
