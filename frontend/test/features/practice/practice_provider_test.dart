import 'package:flutter_test/flutter_test.dart';

import 'package:daily_chess_puzzle/core/storage/auth_storage.dart';
import 'package:daily_chess_puzzle/features/practice/providers/practice_provider.dart';
import 'package:daily_chess_puzzle/features/practice/services/practice_api_service.dart';

import '../../helpers/feature_api_test_harness.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late FeatureApiTestHarness harness;
  late PracticeProvider provider;

  setUp(() async {
    harness = FeatureApiTestHarness();
    await harness.resetSession();

    provider = PracticeProvider(
      clientId: 'client-1',
      ownerKey: 'practice-test',
      api: PracticeApiService(dio: harness.dio),
      operationIdFactory: () => '00000000-0000-4000-8000-000000000001',
    );
  });

  tearDown(() async {
    provider.dispose();
    harness.dispose();
    await AuthStorage.instance.beginSessionChange();
  });

  test('initial state requires recovery before starting', () {
    expect(provider.session, isNull);
    expect(provider.isBusy, isFalse);
    expect(provider.isRestoring, isFalse);
    expect(provider.isActive, isFalse);
    expect(provider.isCompleted, isFalse);
    expect(provider.hasPendingStart, isFalse);
    expect(provider.hasPendingAction, isFalse);
    expect(provider.canStart, isFalse);
    expect(provider.canMove, isFalse);
  });

  test('empty storage enables starting practice', () async {
    await provider.restore();

    expect(provider.session, isNull);
    expect(provider.isRestoring, isFalse);
    expect(provider.recoveryBlocked, isFalse);
    expect(provider.canStart, isTrue);
    expect(harness.adapter.requests, isEmpty);
  });

  test('all gameplay actions remain disabled without puzzle', () async {
    await provider.restore();

    expect(provider.canMove, isFalse);
    expect(provider.canHint, isFalse);
    expect(provider.canSkip, isFalse);
    expect(provider.canRevealSolution, isFalse);
    expect(provider.canNextPuzzle, isFalse);
    expect(provider.canFinish, isFalse);
  });

  test('move without active session cannot reach API', () async {
    await provider.restore();

    await provider.submitMove('e2e4');

    expect(provider.session, isNull);
    expect(provider.hasPendingAction, isFalse);
    expect(harness.adapter.requests, isEmpty);
  });

  test('repeated empty recovery is safe', () async {
    await provider.restore();
    await provider.restore();

    expect(provider.canStart, isTrue);
    expect(provider.recoveryBlocked, isFalse);
    expect(provider.hasPendingAction, isFalse);
    expect(provider.hasPendingStart, isFalse);
    expect(harness.adapter.requests, isEmpty);
  });

  test('old provider cannot become ready after account change', () async {
    await provider.restore();

    expect(provider.canStart, isTrue);

    await AuthStorage.instance.beginSessionChange();

    expect(provider.canStart, isFalse);
    expect(provider.canMove, isFalse);
    expect(provider.canHint, isFalse);
    expect(provider.canSkip, isFalse);
    expect(provider.canFinish, isFalse);
    expect(provider.session, isNull);
  });

  test('recovery after account change does not call API', () async {
    await AuthStorage.instance.beginSessionChange();

    await provider.restore();

    expect(provider.canStart, isFalse);
    expect(provider.session, isNull);
    expect(harness.adapter.requests, isEmpty);
  });

  test('state listeners are notified during recovery', () async {
    var notifications = 0;

    provider.addListener(() {
      notifications++;
    });

    await provider.restore();

    expect(notifications, greaterThan(0));
    expect(provider.canStart, isTrue);
    expect(provider.isRestoring, isFalse);
  });
}
