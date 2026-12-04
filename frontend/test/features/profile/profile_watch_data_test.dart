import 'package:daily_chess_puzzle/features/profile/models/profile_watch_data.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('History replay preserves the played day and normalizes server offsets and move separators', () {
    final data = ProfileWatchData.fromJson({
      'id': 1,
      'puzzleId': 22,
      'fen': 'start',
      'moves': ' e2e4   e7e5\ng1f3 ',
      'rating': 1500,
      'themes': ' opening  pin ',
      'playedOn': '2026-10-25',
      'submittedAtUtc': '2026-10-26T00:05:00+03:00',
    });
    expect(data.moveList, ['e2e4', 'e7e5', 'g1f3']);
    expect(data.themeList, ['opening', 'pin']);
    expect(data.playedOn, DateTime.utc(2026, 10, 25));
    expect(data.submittedAtUtc, DateTime.utc(2026, 10, 25, 21, 5));
  });
}
