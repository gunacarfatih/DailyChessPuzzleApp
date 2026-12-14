class PracticeEndpoints {
  const PracticeEndpoints._();

  static const String base = '/api/practice';

  static const String start = '$base/start';
  static const String themes = '$base/themes';
  static const String stats = '$base/stats';
  static const String themeStats = '$base/stats/themes';
  static const String insights = '$base/stats/insights';
  static const String history = '$base/history';

  static String session(String sessionId) =>
      '$base/$sessionId';

  static String action(String sessionId) =>
      '$base/$sessionId/action';
}