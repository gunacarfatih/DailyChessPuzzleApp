import 'package:flutter_test/flutter_test.dart';

import 'package:daily_chess_puzzle/features/friendship/models/social_enums.dart';
import 'package:daily_chess_puzzle/features/friendship/models/social_relationship.dart';
import 'package:daily_chess_puzzle/features/friendship/models/social_target_request.dart';
import 'package:daily_chess_puzzle/features/friendship/models/social_user.dart';

void main() {
  group('SocialUser', () {
    test('parses public identity and country', () {
      final user = SocialUser.fromJson({
        'publicId': 'public-1',
        'username': 'player',
        'countryCode': 'TR',
      });

      expect(user.publicId, 'public-1');
      expect(user.username, 'player');
      expect(user.countryCode, 'TR');
    });

    test('country is optional', () {
      final user = SocialUser.fromJson({
        'publicId': 'public-1',
        'username': 'player',
      });

      expect(user.countryCode, isNull);
    });

    test('target request contains public identity only', () {
      const user = SocialUser(
        publicId: 'public-1',
        username: 'player',
        countryCode: 'TR',
      );

      expect(SocialTargetRequest.fromUser(user).toJson(), {
        'publicId': 'public-1',
        'username': 'player',
      });
    });
  });

  group('SocialRelationship', () {
    SocialRelationship relationship(
      SocialRelationshipStatus status, {
      bool battle = false,
    }) => SocialRelationship.fromJson({
      'status': status.wireValue,
      'canSendFriendRequest': false,
      'canSendMessageRequest': false,
      'canSendBattleInvite': battle,
    });

    test('friendship does not imply Battle permission', () {
      final result = relationship(SocialRelationshipStatus.friends);

      expect(result.isFriend, isTrue);
      expect(result.canSendBattleInvite, isFalse);
    });

    test('Battle permission is preserved independently', () {
      final result = relationship(
        SocialRelationshipStatus.friends,
        battle: true,
      );

      expect(result.canSendBattleInvite, isTrue);
    });

    test('blocked relationship is not a friendship', () {
      final result = relationship(SocialRelationshipStatus.blocked);

      expect(result.isBlocked, isTrue);
      expect(result.isFriend, isFalse);
    });

    test('incoming and outgoing requests are distinct', () {
      final incoming = relationship(SocialRelationshipStatus.incomingRequest);
      final outgoing = relationship(SocialRelationshipStatus.outgoingRequest);

      expect(incoming.hasIncomingRequest, isTrue);
      expect(incoming.hasOutgoingRequest, isFalse);
      expect(outgoing.hasOutgoingRequest, isTrue);
      expect(outgoing.hasIncomingRequest, isFalse);
    });

    test('friendship timestamp is normalized to UTC', () {
      final result = SocialRelationship.fromJson({
        'status': SocialRelationshipStatus.friends.wireValue,
        'canSendFriendRequest': false,
        'canSendMessageRequest': true,
        'canSendBattleInvite': true,
        'friendsSinceUtc': '2026-12-14T12:00:00+03:00',
      });

      expect(result.friendsSinceUtc, DateTime.utc(2026, 12, 14, 9));
      expect(result.friendsSinceUtc!.isUtc, isTrue);
    });
  });
}
