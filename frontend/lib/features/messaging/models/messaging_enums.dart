T _parseEnum<T extends Enum>(List<T> values, Object? value) {
  final number = value is int ? value : int.tryParse(value.toString());

  if (number != null && number >= 1 && number <= values.length) {
    return values[number - 1];
  }

  for (final item in values) {
    if (item.name.toLowerCase() == value.toString().toLowerCase()) {
      return item;
    }
  }

  throw FormatException('Invalid messaging enum: $value');
}

enum ConversationStatus {
  pending,
  active,
  rejected,
  closed;

  int get wireValue => index + 1;
  bool get isActive => this == active;
  bool get isPending => this == pending;

  static ConversationStatus fromJson(Object? value) =>
      _parseEnum(values, value);
}

enum MessageType {
  text,
  battleInvite,
  battleResult;

  int get wireValue => index + 1;

  static MessageType fromJson(Object? value) => _parseEnum(values, value);
}

enum MessageRequestStatus {
  pending,
  accepted,
  rejected,
  cancelled;

  int get wireValue => index + 1;
  bool get isPending => this == pending;

  static MessageRequestStatus fromJson(Object? value) =>
      _parseEnum(values, value);
}

enum MessageDeliveryStatus {
  sent,
  delivered,
  read;

  int get wireValue => index + 1;

  static MessageDeliveryStatus fromJson(Object? value) =>
      _parseEnum(values, value);
}

enum MessageReportReason {
  harassment,
  spam,
  inappropriateContent,
  threat,
  other;

  int get wireValue => index + 1;

  static MessageReportReason fromJson(Object? value) =>
      _parseEnum(values, value);
}

enum MessageReportStatus {
  pending,
  underReview,
  resolved,
  dismissed;

  int get wireValue => index + 1;

  static MessageReportStatus fromJson(Object? value) =>
      _parseEnum(values, value);
}

enum MessagingEventType {
  messageCreated,
  messageEdited,
  messageDeleted,
  receiptChanged,
  messageRequestChanged,
  conversationChanged,
  typingChanged,
  unreadCountChanged;

  int get wireValue => index + 1;

  static MessagingEventType fromJson(Object? value) =>
      _parseEnum(values, value);
}
