import 'practice_theme_stats.dart';

class PracticeInsights {
  const PracticeInsights({
    required this.minimumAttempts,
    required this.eligibleThemeCount,
    required this.hasSufficientData,
    required this.strongestThemes,
    required this.weakestThemes,
  });

  final int minimumAttempts;
  final int eligibleThemeCount;
  final bool hasSufficientData;

  final List<PracticeThemeStats> strongestThemes;
  final List<PracticeThemeStats> weakestThemes;

  factory PracticeInsights.fromJson(
    Map<String, dynamic> json,
  ) {
    List<PracticeThemeStats> parseThemes(Object? value) {
      return List<PracticeThemeStats>.unmodifiable(
        (value as List).map(
          (item) => PracticeThemeStats.fromJson(
            Map<String, dynamic>.from(item as Map),
          ),
        ),
      );
    }

    return PracticeInsights(
      minimumAttempts: json['minimumAttempts'] as int,
      eligibleThemeCount: json['eligibleThemeCount'] as int,
      hasSufficientData: json['hasSufficientData'] as bool,
      strongestThemes: parseThemes(json['strongestThemes']),
      weakestThemes: parseThemes(json['weakestThemes']),
    );
  }
}