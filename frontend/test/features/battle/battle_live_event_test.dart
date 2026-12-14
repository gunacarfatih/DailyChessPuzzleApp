import 'package:flutter_test/flutter_test.dart';

import 'package:daily_chess_puzzle/features/battle/models/battle.dart';

void main() {
  for (final status in BattleMatchStatus.values) {
    test('live event preserves ${status.name} status', () {
      final event = BattleChanged.fromJson({
        'matchId': 'match-a',
        'version': 12,
        'status': status.wireValue,
      });

      expect(event.matchId, 'match-a');
      expect(event.version, 12);
      expect(event.status, status);
    });
  }

  test('unknown event status is rejected', () {
    expect(
      () => BattleChanged.fromJson({
        'matchId': 'match-a',
        'version': 12,
        'status': 999,
      }),
      throwsFormatException,
    );
  });
}
