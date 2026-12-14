enum RushSessionStatus {
  active(1),
  timeExpired(2),
  wrongMoveLimitReached(3),
  puzzlePoolExhausted(4),
  abandoned(5);

  const RushSessionStatus(this.value);

  final int value;

  bool get isActive => this == active;
  bool get isCompleted => !isActive;

  static RushSessionStatus fromJson(Object? raw) {
    for (final status in values) {
      if (raw == status.value ||
          raw?.toString().toLowerCase() ==
              status.name.toLowerCase() ||
          raw?.toString() == status.value.toString()) {
        return status;
      }
    }

    throw FormatException('Unknown Rush session status: $raw');
  }
}