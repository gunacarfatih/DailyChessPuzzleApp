abstract final class MessagingEndpoints {
  static const base = '/api/messaging';

  static const conversations = '$base/conversations';
  static const openConversation = '$conversations/open';

  static const requests = '$base/requests';
  static const incomingRequests = '$requests/incoming';
  static const outgoingRequests = '$requests/outgoing';

  static const unread = '$base/unread';

  static String conversation(String id) => '$conversations/$id';

  static String mute(String id) => '${conversation(id)}/mute';

  static String clear(String id) => '${conversation(id)}/clear';

  static String messages(String id) => '${conversation(id)}/messages';

  static String sync(String id) => '${messages(id)}/sync';

  static String message(String id, String messageId) =>
      '${messages(id)}/$messageId';

  static String deleteForEveryone(String id, String messageId) =>
      '${message(id, messageId)}/delete-for-everyone';

  static String deleteForSelf(String id, String messageId) =>
      '${message(id, messageId)}/self';

  static String report(String id, String messageId) =>
      '${message(id, messageId)}/report';

  static String receipts(String id) => '${conversation(id)}/receipts';

  static String delivered(String id) => '${receipts(id)}/delivered';

  static String read(String id) => '${receipts(id)}/read';

  static String typing(String id) => '${conversation(id)}/typing';

  static String acceptRequest(String id) => '$requests/$id/accept';

  static String rejectRequest(String id) => '$requests/$id/reject';

  static String cancelRequest(String id) => '$requests/$id/cancel';
}
