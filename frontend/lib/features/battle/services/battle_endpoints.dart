abstract final class BattleEndpoints {
  static const base = '/api/battle';

  static const active = '$base/active';
  static const queue = '$base/queue';
  static const invitations = '$base/invitations';
  static const incomingInvitations = '$invitations/incoming';
  static const outgoingInvitations = '$invitations/outgoing';
  static const profile = '$base/profile';
  static const history = '$profile/history';

  static const hub = '/hubs/battle';

  static String match(String matchId) => '$base/matches/$matchId';

  static String ready(String matchId) => '${match(matchId)}/ready';

  static String actions(String matchId) => '${match(matchId)}/actions';

  static String cancelQueue(String ticketId) => '$queue/$ticketId';

  static String invitation(String invitationId) => '$invitations/$invitationId';

  static String acceptInvitation(String invitationId) =>
      '${invitation(invitationId)}/accept';

  static String rejectInvitation(String invitationId) =>
      '${invitation(invitationId)}/reject';

  static String cancelInvitation(String invitationId) =>
      '${invitation(invitationId)}/cancel';
}
