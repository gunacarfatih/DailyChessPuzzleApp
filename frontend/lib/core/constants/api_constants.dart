class ApiConstants {
  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://dailychesspuzzle.duckdns.org',
  );

  // Daily Puzzle
  static const String todayPuzzleEndpoint = '/api/puzzle/today';

  static String resetDailySessionEndpoint(int id) =>
      '/api/puzzle/session/$id/reset';

  static String puzzleSessionStatusEndpoint(int id) =>
      '/api/puzzle/session/$id/status';

  static const String startPuzzleSessionEndpoint = '/api/puzzle/session/start';

  static const String submitPuzzleMoveEndpoint = '/api/puzzle/move';

  static const String usePuzzleHintEndpoint = '/api/puzzle/hint';

  // Bonus Puzzle
  static const String bonusPuzzleEndpoint = '/api/puzzle/bonus';

  static const String startBonusPuzzleEndpoint = '/api/puzzle/bonus/start';

  static const String submitBonusMoveEndpoint = '/api/puzzle/bonus/move';

  static const String useBonusHintEndpoint = '/api/puzzle/bonus/hint';

  static const String submitBonusPuzzleEndpoint = '/api/puzzle/bonus/submit';

  // Leaderboard
  static const String leaderboardEndpoint = '/api/leaderboard';

  static const String updateCountryEndpoint = '/api/users/me';

  static const String myStatsEndpoint = '/api/users/me/stats';

  // Profile
  static const String profileEndpoint = '/api/profile';

  static const String profileHistoryEndpoint = '/api/profile/history';

  static String profileWatchEndpoint(int attemptId) =>
      '/api/profile/history/$attemptId/watch';

  // Authentication
  static const String registerEndpoint = '/api/auth/register';
  static const String registrationVerifyEndpoint =
      '/api/auth/registration/verify';
  static const String registrationResendEndpoint =
      '/api/auth/registration/resend';
  static const String legacyVerificationRequestEndpoint =
      '/api/auth/legacy-verification/request';
  static const String legacyVerificationConfirmEndpoint =
      '/api/auth/legacy-verification/confirm';
  static const String emailChangeRequestEndpoint =
      '/api/auth/email/change/request';
  static const String emailChangeConfirmEndpoint =
      '/api/auth/email/change/confirm';

  static const String loginEndpoint = '/api/auth/login';

  static const String refreshTokenEndpoint = '/api/auth/refresh';

  static const String logoutEndpoint = '/api/auth/logout';

  static const String requestPasswordResetEndpoint =
      '/api/auth/password/reset/request';

  static const String resetPasswordEndpoint = '/api/auth/password/reset';

  // Account Deletion
  static const String requestAccountDeletionCodeEndpoint =
      '/api/auth/account/delete-code';

  static const String deleteAccountEndpoint = '/api/auth/account';
}
