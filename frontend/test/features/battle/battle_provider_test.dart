import 'package:flutter_test/flutter_test.dart';

import 'package:daily_chess_puzzle/core/storage/auth_storage.dart';
import 'package:daily_chess_puzzle/features/battle/providers/battle_provider.dart';
import 'package:daily_chess_puzzle/features/battle/services/battle_api_service.dart';

import '../../helpers/feature_api_test_harness.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late FeatureApiTestHarness harness;
  late BattleProvider provider;

  setUp(() async {
    harness = FeatureApiTestHarness();
    await harness.resetSession();

    provider = BattleProvider(
      ownerKey: 'battle-test',
      api: BattleApiService(dio: harness.dio),
    );
  });

  tearDown(() {
    provider.dispose();
    harness.dispose();
  });

  test('initial state has no active match or queue', () {
    expect(provider.session, isNull);
    expect(provider.ticket, isNull);
    expect(provider.isInitialized, isFalse);
    expect(provider.isBusy, isFalse);
    expect(provider.isConnected, isFalse);
    expect(provider.isQueued, isFalse);
    expect(provider.isWaiting, isFalse);
    expect(provider.isActive, isFalse);
    expect(provider.isCompleted, isFalse);
    expect(provider.hasPendingAction, isFalse);
    expect(provider.recoveryBlocked, isFalse);
  });

  test('gameplay actions are disabled before initialization', () {
    expect(provider.canEnqueue, isFalse);
    expect(provider.canReady, isFalse);
    expect(provider.canMove, isFalse);
    expect(provider.canSkip, isFalse);
    expect(provider.canForfeit, isFalse);
  });

  test('move without match is rejected', () async {
    expect(await provider.submitMove('e2e4'), isFalse);
    expect(harness.adapter.requests, isEmpty);
  });

  test('old account cannot initialize provider', () async {
    await AuthStorage.instance.beginSessionChange();

    await provider.initialize();

    expect(provider.isInitialized, isFalse);
    expect(provider.canEnqueue, isFalse);
    expect(provider.canMove, isFalse);
    expect(harness.adapter.requests, isEmpty);
  });
}
