import 'package:flutter_test/flutter_test.dart';

import 'package:daily_chess_puzzle/core/storage/auth_storage.dart';
import 'package:daily_chess_puzzle/features/battle/services/battle_signalr_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('new connection is disconnected and not joined', () async {
    final service = BattleSignalRService(
      generation: AuthStorage.instance.sessionGeneration,
    );

    try {
      expect(service.isConnected, isFalse);
      expect(service.isJoined, isFalse);
    } finally {
      await service.dispose();
    }
  });

  test('disconnect before connect is safe', () async {
    final service = BattleSignalRService(
      generation: AuthStorage.instance.sessionGeneration,
    );

    try {
      await service.disconnect();
      await service.disconnect();

      expect(service.isConnected, isFalse);
      expect(service.isJoined, isFalse);
    } finally {
      await service.dispose();
    }
  });

  test('dispose closes notification streams', () async {
    final service = BattleSignalRService(
      generation: AuthStorage.instance.sessionGeneration,
    );

    final changes = expectLater(service.changes, emitsDone);
    final restored = expectLater(service.connectionRestored, emitsDone);

    await service.dispose();
    await changes;
    await restored;
  });
}
