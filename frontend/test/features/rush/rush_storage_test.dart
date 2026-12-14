import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'package:daily_chess_puzzle/features/rush/services/rush_session_storage.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const storage = RushSessionStorage();

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
  });

  test('missing session returns null', () async {
    expect(await storage.read('owner-a'), isNull);
  });

  test('missing pending move returns null', () async {
    expect(await storage.readPending('owner-a', 'session-a'), isNull);
  });

  test('clearing missing session is safe', () async {
    await storage.clear('owner-a');

    expect(await storage.read('owner-a'), isNull);
  });

  test('clearing missing pending move is safe', () async {
    await storage.clearPending('owner-a');

    expect(await storage.readPending('owner-a', 'session-a'), isNull);
  });
}
