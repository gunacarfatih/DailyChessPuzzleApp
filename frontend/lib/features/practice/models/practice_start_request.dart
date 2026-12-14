import 'practice_enums.dart';

class PracticeStartRequest {
  PracticeStartRequest({
    this.difficulty,
    List<String> themes = const [],
  }) : themes = List<String>.unmodifiable(themes);

  final PracticeDifficulty? difficulty;
  final List<String> themes;

  Map<String, dynamic> toJson() => {
        'difficulty': difficulty?.wireValue,
        'themes': themes,
      };
}