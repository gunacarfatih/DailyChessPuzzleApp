import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

import 'package:daily_chess_puzzle/core/storage/auth_storage.dart';
import 'package:daily_chess_puzzle/features/rush/providers/rush_provider.dart';
import 'package:daily_chess_puzzle/features/rush/services/rush_api_service.dart';

import '../../helpers/feature_api_test_harness.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late FeatureApiTestHarness harness;
  late RushProvider provider;

  setUp(() async {
    harness = FeatureApiTestHarness();
    await harness.resetSession();

    provider = RushProvider(
      clientId: 'client-1',
      ownerKey: 'rush-test',
      api: RushApiService(dio: harness.dio),
      clock: () => DateTime.utc(2026, 12, 14, 12),
    );
  });

  tearDown(() async {
    provider.dispose();
    harness.dispose();
    await AuthStorage.instance.beginSessionChange();
  });

  test('initial state is idle and cannot submit moves', () {
    expect(provider.session, isNull);
    expect(provider.isActive, isFalse);
    expect(provider.isCompleted, isFalse);
    expect(provider.isBusy, isFalse);
    expect(provider.isRestoring, isFalse);
    expect(provider.hasPendingMove, isFalse);
    expect(provider.canMove, isFalse);
    expect(provider.score, 0);
    expect(provider.wrongMoves, 0);
    expect(provider.remainingSeconds, 0);
  });

  test('invalid duration is rejected locally', () async {
    expect(await provider.start(60), isFalse);
    expect(provider.errorCode, 'INVALID_RUSH_DURATION');
    expect(provider.session, isNull);
    expect(harness.adapter.requests, isEmpty);
  });

  test('move without active session is rejected', () async {
    expect(await provider.submitMove('e2e4'), isFalse);
    expect(harness.adapter.requests, isEmpty);
  });

  test('refresh without session does not call API', () async {
    expect(await provider.refresh(), isFalse);
    expect(harness.adapter.requests, isEmpty);
  });

  test('empty storage restores to idle state', () async {
    await provider.restore();

    expect(provider.session, isNull);
    expect(provider.isRestoring, isFalse);
    expect(provider.recoveryBlocked, isFalse);
    expect(provider.hasPendingMove, isFalse);
    expect(harness.adapter.requests, isEmpty);
  });

  test('failed start preserves error and releases busy state', () async {
    harness.adapter.failure(409, 'RUSH_ALREADY_ACTIVE');

    expect(await provider.start(180), isFalse);

    expect(provider.errorCode, 'RUSH_ALREADY_ACTIVE');
    expect(provider.session, isNull);
    expect(provider.isBusy, isFalse);
    expect(provider.canMove, isFalse);
    expect(harness.adapter.requests, hasLength(1));
  });

  test('concurrent starts produce only one HTTP request', () async {
    final entered = Completer<void>();
    final release = Completer<void>();

    harness.adapter.failure(409, 'RUSH_ALREADY_ACTIVE');

    harness.adapter.beforeResponse = () async {
      entered.complete();
      await release.future;
    };

    final first = provider.start(180);

    await entered.future.timeout(const Duration(seconds: 5));

    try {
      expect(provider.isBusy, isTrue);
      expect(await provider.start(300), isFalse);
      expect(harness.adapter.requests, hasLength(1));
    } finally {
      release.complete();
      await first;
    }

    expect(provider.isBusy, isFalse);
  });

  test('account change prevents old provider from starting', () async {
    await AuthStorage.instance.beginSessionChange();

    expect(await provider.start(180), isFalse);
    expect(provider.canMove, isFalse);
    expect(provider.session, isNull);
    expect(harness.adapter.requests, isEmpty);
  });

  test('account change while request is pending rejects response', () async {
    harness.adapter.failure(409, 'RUSH_ALREADY_ACTIVE');

    harness.adapter.beforeResponse = () async {
      await AuthStorage.instance.beginSessionChange();
    };

    expect(await provider.start(180), isFalse);
    expect(provider.session, isNull);
    expect(provider.canMove, isFalse);
    expect(harness.adapter.requests, hasLength(1));
  });
}
