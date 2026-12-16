class FriendshipEndpoints {
  FriendshipEndpoints._();

  static const base = '/api/social';

  static const friends = '$base/friends';
  static const removeFriend = '$friends/remove';

  static const friendRequests = '$base/friend-requests';
  static const incomingRequests = '$friendRequests/incoming';
  static const outgoingRequests = '$friendRequests/outgoing';

  static const blocks = '$base/blocks';
  static const unblock = '$blocks/remove';

  static const leaderboard = '$base/leaderboard';

  static const users = '$base/users';
  static const searchUsers = '$users/search';
  static const relationship = '$users/relationship';
  static const presence = '$users/presence';
  static const presenceBatch = '$presence/batch';
  static const reportUser = '$users/report';

  static const privacy = '$base/privacy';

  static String acceptRequest(String requestId) =>
      '$friendRequests/$requestId/accept';

  static String rejectRequest(String requestId) =>
      '$friendRequests/$requestId/reject';

  static String cancelRequest(String requestId) =>
      '$friendRequests/$requestId/cancel';
}
