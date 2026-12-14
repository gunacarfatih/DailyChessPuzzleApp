T _parseBattleEnum<T extends Enum>(Object? value, List<T> values) {
  final number = value is int ? value : int.tryParse(value.toString());

  if (number != null && number >= 1 && number <= values.length) {
    return values[number - 1];
  }

  final normalized = value.toString().toLowerCase();

  for (final item in values) {
    if (item.name.toLowerCase() == normalized) {
      return item;
    }
  }

  throw FormatException('Invalid Battle enum: $value');
}

enum BattleActionType {
  move,
  skip,
  forfeit;

  int get wireValue => index + 1;

  static BattleActionType fromJson(Object? value) =>
      _parseBattleEnum(value, values);
}

enum BattleCompletionReason {
  timeExpired,
  playerForfeit,
  reconnectTimeout,
  bothDisconnected,
  serverFailure,
  puzzlePoolExhausted;

  int get wireValue => index + 1;

  static BattleCompletionReason fromJson(Object? value) =>
      _parseBattleEnum(value, values);
}

enum BattleInvitationStatus {
  pending,
  accepted,
  rejected,
  cancelled,
  expired;

  int get wireValue => index + 1;

  static BattleInvitationStatus fromJson(Object? value) =>
      _parseBattleEnum(value, values);
}

enum BattleMatchStatus {
  waiting,
  active,
  completed,
  cancelled;

  int get wireValue => index + 1;

  static BattleMatchStatus fromJson(Object? value) =>
      _parseBattleEnum(value, values);
}

enum BattleMatchType {
  ranked,
  friendly,
  rankedFriendly;

  int get wireValue => index + 1;

  static BattleMatchType fromJson(Object? value) =>
      _parseBattleEnum(value, values);
}

enum BattleOutcome {
  win,
  loss,
  draw,
  cancelled;

  int get wireValue => index + 1;

  static BattleOutcome fromJson(Object? value) =>
      _parseBattleEnum(value, values);
}

enum BattleQueueStatus {
  queued,
  alreadyQueued,
  alreadyInMatch,
  cancelled,
  notFound,
  matched,
  conflict;

  int get wireValue => index + 1;

  static BattleQueueStatus fromJson(Object? value) =>
      _parseBattleEnum(value, values);
}
