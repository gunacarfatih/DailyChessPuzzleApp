import 'package:flutter_test/flutter_test.dart';

import 'package:daily_chess_puzzle/features/battle/models/battle.dart';
import 'package:daily_chess_puzzle/features/friendship/models/social_target_request.dart';

void main() {
  group('Battle enums', () {
    for (final action in BattleActionType.values) {
      test('${action.name} accepts numeric and named values', () {
        expect(BattleActionType.fromJson(action.wireValue), action);
        expect(BattleActionType.fromJson(action.name), action);
        expect(BattleActionType.fromJson(action.name.toUpperCase()), action);
      });
    }

    test('invalid action values are rejected', () {
      expect(() => BattleActionType.fromJson(0), throwsFormatException);
      expect(() => BattleActionType.fromJson(999), throwsFormatException);
      expect(() => BattleActionType.fromJson('invalid'), throwsFormatException);
    });

    test('match status preserves all wire values', () {
      for (final status in BattleMatchStatus.values) {
        expect(BattleMatchStatus.fromJson(status.wireValue), status);
      }
    });

    test('invitation status preserves all wire values', () {
      for (final status in BattleInvitationStatus.values) {
        expect(BattleInvitationStatus.fromJson(status.wireValue), status);
      }
    });
  });

  group('BattleActionRequest', () {
    for (final action in BattleActionType.values) {
      test('${action.name} preserves operation identity', () {
        final request = BattleActionRequest(
          operationId: 'operation-1',
          version: 7,
          puzzleId: 42,
          puzzlePosition: 2,
          currentMoveIndex: 3,
          action: action,
          move: action == BattleActionType.move ? 'e2e4' : null,
        );

        final restored = BattleActionRequest.fromJson(request.toJson());

        expect(restored.toJson(), request.toJson());
        expect(restored.operationId, 'operation-1');
        expect(restored.version, 7);
        expect(restored.puzzlePosition, 2);
        expect(restored.currentMoveIndex, 3);
        expect(restored.action, action);
      });
    }
  });

  group('BattleInvitationRequest', () {
    test('preserves conversation and rematch identity', () {
      const request = BattleInvitationRequest(
        target: SocialTargetRequest(username: 'opponent', publicId: 'public-2'),
        username: 'opponent',
        publicId: 'public-2',
        durationSeconds: 300,
        matchType: BattleMatchType.rankedFriendly,
        conversationId: 'conversation-1',
        rematchOfId: 'match-1',
      );

      expect(request.toJson(), {
        'target': {'username': 'opponent', 'publicId': 'public-2'},
        'invitation': {
          'username': 'opponent',
          'publicId': 'public-2',
          'durationSeconds': 300,
          'matchType': BattleMatchType.rankedFriendly.wireValue,
          'conversationId': 'conversation-1',
          'rematchOfId': 'match-1',
        },
      });
    });
  });

  group('BattlePlayer', () {
    test('preserves decimal score and player action version', () {
      final player = BattlePlayer.fromJson({
        'publicId': 'player-1',
        'rating': 1250,
        'score': 123.4567,
        'solvedCount': 2,
        'skippedCount': 1,
        'wrongMoves': 3,
        'puzzlePosition': 4,
        'isConnected': true,
        'isForfeited': false,
        'isPuzzleSequenceExhausted': false,
        'actionVersion': 9,
      });

      expect(player.score, closeTo(123.4567, 0.00001));
      expect(player.actionVersion, 9);
      expect(player.rating, 1250);
      expect(player.isConnected, isTrue);
      expect(player.isForfeited, isFalse);
    });
  });
}
