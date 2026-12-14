class RushEndpoints {
  const RushEndpoints._();

  static const start = '/api/rush/start';
  static const leaderboard = '/api/rush/leaderboard';
  static const stats = '/api/rush/stats';
  static const history = '/api/rush/history';

  static String session(String sessionId) =>
      '/api/rush/$sessionId';

  static String move(String sessionId) =>
      '/api/rush/$sessionId/move';
}