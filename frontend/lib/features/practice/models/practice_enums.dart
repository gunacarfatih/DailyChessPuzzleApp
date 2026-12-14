T _parseEnum<T extends Enum>(
  Object? value,
  List<T> values,
  int Function(T) wireValue,
) {
  for (final item in values) {
    if (value == wireValue(item) ||
        (value is String &&
            (value.toLowerCase() == item.name.toLowerCase() ||
                value == wireValue(item).toString()))) {
      return item;
    }
  }

  throw FormatException('Invalid Practice enum: $value');
}

enum PracticeDifficulty {
  beginner(1),
  easy(2),
  intermediate(3),
  hard(4),
  expert(5),
  master(6);

  const PracticeDifficulty(this.wireValue);

  final int wireValue;

  static PracticeDifficulty fromJson(Object? value) =>
      _parseEnum(value, values, (item) => item.wireValue);
}

enum PracticeActionType {
  move(1),
  hint(2),
  skip(3),
  revealSolution(4),
  nextPuzzle(5),
  finish(6);

  const PracticeActionType(this.wireValue);

  final int wireValue;

  static PracticeActionType fromJson(Object? value) =>
      _parseEnum(value, values, (item) => item.wireValue);
}

enum PracticePuzzleOutcome {
  solved(1),
  skipped(2),
  solutionRevealed(3);

  const PracticePuzzleOutcome(this.wireValue);

  final int wireValue;

  static PracticePuzzleOutcome fromJson(Object? value) =>
      _parseEnum(value, values, (item) => item.wireValue);
}

enum PracticeSessionStatus {
  active(1),
  poolExhausted(2),
  completed(3),
  abandoned(4);

  const PracticeSessionStatus(this.wireValue);

  final int wireValue;

  bool get isActive => this == active;
  bool get isCompleted => !isActive;

  static PracticeSessionStatus fromJson(Object? value) =>
      _parseEnum(value, values, (item) => item.wireValue);
}