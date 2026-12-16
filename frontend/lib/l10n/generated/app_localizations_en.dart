// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get playingWhite => 'You play White';

  @override
  String get playingBlack => 'You play Black';

  @override
  String get checkingMove => 'Checking your action…';

  @override
  String get appName => 'Checkrix';

  @override
  String get language => 'Language';

  @override
  String get selectLanguage => 'Select language';

  @override
  String get cancel => 'Cancel';

  @override
  String get confirm => 'Confirm';

  @override
  String get save => 'Save';

  @override
  String get close => 'Close';

  @override
  String get loading => 'Loading...';

  @override
  String get retry => 'Retry';

  @override
  String get home => 'Home';

  @override
  String get puzzle => 'Puzzle';

  @override
  String get leaderboard => 'Leaderboard';

  @override
  String get profile => 'Profile';

  @override
  String get settings => 'Settings';

  @override
  String get systemLanguage => 'System language';

  @override
  String get systemLanguageDescription => 'Use your device language';

  @override
  String get languageChangeFailed => 'Could not change language.';

  @override
  String get appSlogan => 'Checkrix - Think. Solve. Master.';

  @override
  String get refreshStatistics => 'Refresh statistics';

  @override
  String get yourStatistics => 'Your statistics';

  @override
  String get statisticsSubtitle => 'Your progress in chess';

  @override
  String get homeWelcome => 'Welcome to the world of chess!';

  @override
  String get homeWelcomeDescription =>
      'Improve yourself today. Every move makes you a better player.';

  @override
  String get dailyPuzzle => 'Daily puzzle';

  @override
  String get findYourMove => 'Find your move!';

  @override
  String get dailyPuzzleDescription =>
      'Solve today\'s chess puzzle and earn your points.';

  @override
  String get startPuzzle => 'Start puzzle';

  @override
  String get totalScore => 'Total score';

  @override
  String get solvedPuzzles => 'Solved';

  @override
  String get profileProgressLoading => 'Loading your progress...';

  @override
  String get profileProgressError => 'Could not load player progress';

  @override
  String get profileNotLoaded => 'Profile information has not been loaded yet.';

  @override
  String levelNumber(int level) {
    return 'Level $level';
  }

  @override
  String get totalExperience => 'Total experience';

  @override
  String nextLevelProgress(int level) {
    return 'Progress to level $level';
  }

  @override
  String streakDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days',
      one: '1 day',
    );
    return '$_temp0';
  }

  @override
  String get currentStreak => 'Current streak';

  @override
  String get bestStreak => 'Best streak';

  @override
  String get profileProgressRefreshing => 'Updating player progress...';

  @override
  String get scoreRankRefreshing => 'Updating score and rank...';

  @override
  String get scoreRankRefreshFailed => 'Could not update score and rank';

  @override
  String get scoreRankLoading => 'Loading score and rank...';

  @override
  String get scoreRankLoadFailed => 'Could not load score and rank';

  @override
  String get informationLoadFailed => 'Could not load information.';

  @override
  String get yourRankLoading => 'Loading your rank...';

  @override
  String yourGlobalRank(int rank) {
    return 'Your global rank: #$rank';
  }

  @override
  String get rankLoadFailed => 'Could not load ranking information.';

  @override
  String get rankNotLoaded => 'Ranking information has not been loaded yet.';

  @override
  String get noRankYet => 'You are not ranked yet.';

  @override
  String get competeWithPlayers => 'Compete with other players!';

  @override
  String get dailyTip => 'Tip of the day';

  @override
  String get dailyTipDescription =>
      'Before making a move, check your opponent\'s threats and the safety of your pieces.';

  @override
  String get bonusPuzzle => 'Bonus Puzzle';

  @override
  String get wrongMoveWarning => 'Wrong Move!';

  @override
  String get wrongMove => 'Wrong move';

  @override
  String get wrongMoveRetry => 'Wrong move. Try again!';

  @override
  String get correctMove => 'Correct move!';

  @override
  String get correctMoveYourTurn => 'Correct move! Your turn.';

  @override
  String get yourTurnFindMove => 'Your turn! Find the correct move.';

  @override
  String get greatMove => 'Great move!';

  @override
  String get hint => 'Hint';

  @override
  String get getHint => 'Get Hint';

  @override
  String get hintUsed => 'Hint Used';

  @override
  String get hintUsage => 'Hint usage';

  @override
  String get hintStartSquare => 'Starting square of the correct move:';

  @override
  String get refreshBoard => 'Refresh Board';

  @override
  String get refreshPuzzle => 'Refresh puzzle';

  @override
  String get returnToDailyPuzzle => 'Return to Daily Puzzle';

  @override
  String get goBack => 'Go Back';

  @override
  String get solveAgain => 'Solve Again';

  @override
  String get time => 'Time';

  @override
  String get remainingTime => 'Remaining time';

  @override
  String get solutionTime => 'Solution time';

  @override
  String get completed => 'Completed';

  @override
  String get used => 'Used';

  @override
  String get notUsed => 'Not used';

  @override
  String get puzzleStatus => 'Puzzle status';

  @override
  String get attemptStatistics => 'Attempt Statistics';

  @override
  String get difficultyEasy => 'Easy';

  @override
  String get difficultyMedium => 'Medium';

  @override
  String get difficultyHard => 'Hard';

  @override
  String get puzzleLoading => 'Loading puzzle...';

  @override
  String get puzzleLoadFailed => 'Could not load puzzle';

  @override
  String get puzzleNotFound => 'Puzzle not found.';

  @override
  String get puzzleBoardFailed => 'Could not create the puzzle board.';

  @override
  String get puzzleCompleted => 'Puzzle Completed!';

  @override
  String get bonusPuzzleCompleted => 'Bonus Puzzle Completed!';

  @override
  String get operationFailed => 'Operation failed';

  @override
  String get starting => 'Starting...';

  @override
  String puzzleNumber(int id) {
    return 'Puzzle #$id';
  }

  @override
  String hintMovePiece(String square) {
    return 'Hint: Move the piece on $square.';
  }

  @override
  String secondsShort(int seconds) {
    return '$seconds sec';
  }

  @override
  String serverRemainingTime(int seconds) {
    return 'Remaining server time: $seconds seconds';
  }

  @override
  String bonusScoreValue(int score) {
    return 'Bonus score: $score';
  }

  @override
  String get bonusPreparing => 'Preparing bonus puzzle...';

  @override
  String get puzzlePreviouslyCompleted =>
      'You have already completed this puzzle.';

  @override
  String get puzzleReady => 'You can start the puzzle when you are ready.';

  @override
  String get puzzleSessionStarting => 'Starting puzzle session...';

  @override
  String get sessionAlreadyCompleted =>
      'This session has already been completed.';

  @override
  String get puzzleStartFailed => 'Could not start the puzzle.';

  @override
  String get waitForOpponent => 'Wait for the opponent\'s move to finish.';

  @override
  String get moveSendFailed => 'Could not send the move.';

  @override
  String get moveSendRetry => 'Could not send the move. You can try again.';

  @override
  String get replayCompleted => 'You successfully solved the puzzle again!';

  @override
  String get puzzleSolvedCongratulations =>
      'Congratulations! You solved the puzzle.';

  @override
  String get sessionContinues =>
      'The session is still active on the server. You can continue sending moves.';

  @override
  String get bonusReady => 'You can start the bonus puzzle when you are ready.';

  @override
  String get bonusResumed => 'Your bonus attempt has resumed.';

  @override
  String get bonusStarting => 'Starting bonus puzzle...';

  @override
  String get bonusTimerStarted =>
      'Your 5 minutes have started! Find the correct move.';

  @override
  String get bonusStartFailed => 'Could not start the bonus puzzle.';

  @override
  String get bonusExpirationChecking => 'Time is up! Checking bonus status.';

  @override
  String get bonusExpirationUnconfirmed =>
      'Time is up. The server status could not be confirmed yet.';

  @override
  String get bonusTimeExpired => 'Bonus time has expired.';

  @override
  String get bonusStatusChecked => 'Bonus status checked on the server.';

  @override
  String get bonusAlreadyCompleted =>
      'The bonus puzzle has already been completed.';

  @override
  String get bonusResultSaving => 'Saving bonus result...';

  @override
  String get bonusScoreSaved =>
      'Congratulations! Your bonus score has been saved.';

  @override
  String get bonusResultSaveFailed =>
      'The bonus puzzle was solved, but the result could not be saved.';

  @override
  String get bonusScreenExited => 'You left the bonus screen.';

  @override
  String get puzzleWaiting => 'The puzzle is waiting for you!';

  @override
  String get dailyPuzzleAlreadySolvedDescription =>
      'You have completed the daily puzzle. You can solve it again or use your bonus opportunity.';

  @override
  String get puzzleStartDescription =>
      'Start when you are ready. Your timer starts when you press the button.';

  @override
  String get solutionScore => 'Your solution score';

  @override
  String get serverCalculatesScore =>
      'The server calculates your score when the puzzle is completed.';

  @override
  String get maximumScoreTip =>
      'Solve quickly and without mistakes for the highest score!';

  @override
  String get replayCongratulations => 'Congratulations Again!';

  @override
  String get greatJob => 'Great Job!';

  @override
  String get replayResultDescription =>
      'This session was scored separately. Your first daily score and leaderboard record are preserved.';

  @override
  String get dailyPuzzleSuccessDescription =>
      'You successfully completed the daily puzzle.';

  @override
  String get sessionScore => 'Session score';

  @override
  String get sessionScoreDescription =>
      'The score calculated from the time, mistakes and hint usage of this attempt.';

  @override
  String get acceptedDailyScore =>
      'Your daily score recorded on the leaderboard';

  @override
  String get scoreUnavailable => 'Score unavailable';

  @override
  String get replayScorePreserved =>
      'Your first daily score is preserved; this replay did not change the leaderboard.';

  @override
  String get firstDailyScoreDescription =>
      'This is your first daily score recorded on the leaderboard.';

  @override
  String get bonusLoadFailed => 'Failed to load the bonus puzzle.';

  @override
  String get bonusTimeDescription =>
      'You have 300 seconds to earn extra points.';

  @override
  String get bonusWaiting => 'Your Bonus Puzzle Is Waiting!';

  @override
  String get bonusStartDescription =>
      'Solve the bonus puzzle to earn extra points. Your five-minute timer starts only when you press the start button.';

  @override
  String get startBonusPuzzle => 'Start Bonus Puzzle';

  @override
  String get bonusExpiredTitle => 'Bonus Time Expired';

  @override
  String get bonusCompletedTitle => 'Bonus Completed!';

  @override
  String get bonusExpiredDescription =>
      'You did not finish within the five-minute bonus time limit.';

  @override
  String get bonusSuccessDescription =>
      'You successfully solved the bonus puzzle.';

  @override
  String get yourBonusScore => 'Your bonus score';

  @override
  String get bonusNoScore => 'You did not earn points from this attempt.';

  @override
  String get bonusScoreRecorded => 'Your score has been saved to the server.';

  @override
  String get continueBonusPuzzle => 'Continue Bonus Puzzle';

  @override
  String get solveBonusPuzzle => 'Solve Bonus Puzzle';

  @override
  String get todayBonusExpired => 'Today\'s bonus time has expired.';

  @override
  String get todayBonusCompleted => 'You have completed today\'s bonus puzzle.';

  @override
  String get bonusActiveDescription =>
      'Your bonus attempt has started. The timer is still running. An active attempt cannot be restarted.';

  @override
  String get bonusEarnedDescription =>
      'Your flawless solution earned you a five-minute bonus puzzle. You can start it whenever you are ready.';

  @override
  String get bonusPuzzleResult => 'Bonus Puzzle Result';

  @override
  String get bonusAttemptStarted => 'Bonus Attempt Started';

  @override
  String get bonusPuzzleEarned => 'You Earned a Bonus Puzzle!';

  @override
  String get openBonusPuzzle => 'Open Bonus Puzzle';

  @override
  String get countryPreferenceUpdateFailed =>
      'Failed to update country preference.';

  @override
  String get player => 'Player';

  @override
  String get noRankingData => 'No ranking data yet.';

  @override
  String get topPlayers => 'Top Players';

  @override
  String get topPlayersDescription => 'Players with the highest scores';

  @override
  String get global => 'Global';

  @override
  String get selectCountry => 'Select country';

  @override
  String get periodDaily => 'Daily';

  @override
  String get periodWeekly => 'Weekly';

  @override
  String get periodMonthly => 'Monthly';

  @override
  String get periodAllTime => 'All Time';

  @override
  String get youBadge => 'YOU';

  @override
  String get otherRankings => 'Other Rankings';

  @override
  String get yourRanking => 'YOUR RANKING';

  @override
  String get leaderboardLoadFailed => 'Failed to load the leaderboard.';

  @override
  String get searchCountry => 'Search country';

  @override
  String puzzleCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count puzzles',
      one: '1 puzzle',
    );
    return '$_temp0';
  }

  @override
  String playerSolvedPuzzleCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Solved $count puzzles',
      one: 'Solved 1 puzzle',
    );
    return '$_temp0';
  }

  @override
  String yourSolvedPuzzleCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'You solved $count puzzles',
      one: 'You solved 1 puzzle',
    );
    return '$_temp0';
  }

  @override
  String pointsValue(int points) {
    String _temp0 = intl.Intl.pluralLogic(
      points,
      locale: localeName,
      other: '$points points',
      one: '1 point',
    );
    return '$_temp0';
  }

  @override
  String get noCountriesFound => 'No countries found.';

  @override
  String get clearSearch => 'Clear search';

  @override
  String get login => 'Sign In';

  @override
  String get register => 'Sign Up';

  @override
  String get loginSuccess => 'Signed in successfully. Welcome!';

  @override
  String get loginFailed => 'Sign-in failed.';

  @override
  String get googleLoginSuccess => 'Google sign-in successful. Welcome!';

  @override
  String get googleLoginFailed => 'Google sign-in failed.';

  @override
  String get serverConnectionFailed =>
      'Could not connect to the server. Please try again.';

  @override
  String get googleAccountLinkRequired =>
      'An account already exists with this email address. Sign in with your email and password first.';

  @override
  String get googleLoginRetry =>
      'An error occurred during Google sign-in. Please try again.';

  @override
  String get welcomeBack => 'Welcome Back!';

  @override
  String get loginDescription =>
      'Sign in to your account and continue your chess journey.';

  @override
  String get email => 'Email';

  @override
  String get emailRequired => 'Enter your email address.';

  @override
  String get invalidEmail => 'Enter a valid email address.';

  @override
  String get password => 'Password';

  @override
  String get passwordRequired => 'Enter your password.';

  @override
  String get forgotPassword => 'Forgot password';

  @override
  String get or => 'or';

  @override
  String get signInWithGoogle => 'Sign In with Google';

  @override
  String get noAccountYet => 'Don’t have an account yet?';

  @override
  String get registrationSuccess =>
      'Your account has been created. After signing in, you can verify your email from your profile.';

  @override
  String get registrationFailed => 'Registration failed.';

  @override
  String get createAccount => 'Create Account';

  @override
  String get joinUs => 'Join Us!';

  @override
  String get registrationDescription =>
      'Create your account and continue your chess journey with your own profile.';

  @override
  String get username => 'Username';

  @override
  String get usernameRequired => 'Enter a username.';

  @override
  String get usernameLength => 'Username must be 3–50 characters long.';

  @override
  String get firstName => 'First name';

  @override
  String get lastName => 'Last name';

  @override
  String get firstNameRequired => 'Enter your first name.';

  @override
  String get lastNameRequired => 'Enter your last name.';

  @override
  String get firstNameLength => 'First name must not exceed 50 characters.';

  @override
  String get lastNameLength => 'Last name must not exceed 50 characters.';

  @override
  String get passwordLength => 'Password must be 8–128 characters long.';

  @override
  String get confirmPassword => 'Confirm password';

  @override
  String get confirmPasswordRequired => 'Enter your password again.';

  @override
  String get passwordsDoNotMatch => 'Passwords do not match.';

  @override
  String get guestProgressSeparate =>
      'Your new account will start from scratch. Your guest game history and scores will remain separate.';

  @override
  String get sessionChangedReturnToProfile =>
      'Your session has changed. Please return to your profile.';

  @override
  String get verificationCodeRequired => 'Enter the 6-digit verification code.';

  @override
  String get verificationCodeRequestReceived =>
      'Code request received. Check your inbox and spam folder.';

  @override
  String get operationFailedRetry => 'Operation failed. Please try again.';

  @override
  String get operationNotCompleted =>
      'The operation could not be completed. Please try again.';

  @override
  String get emailVerification => 'Email Verification';

  @override
  String get verifyEmailAddress => 'Verify your email address';

  @override
  String get emailVerificationDescription =>
      'Enter the 6-digit verification code sent to your email address.';

  @override
  String get verificationCodeValidity =>
      'The verification code is valid for 15 minutes.';

  @override
  String get verificationCode => 'Verification code';

  @override
  String get verifyEmail => 'Verify Email';

  @override
  String get resendCode => 'Resend Code';

  @override
  String get later => 'Later';

  @override
  String get requestSendFailed => 'Could not send the request.';

  @override
  String get passwordResetCodeSent =>
      'If the account exists, a reset code has been sent by email.';

  @override
  String get passwordResetSuccess =>
      'Your password has been updated. You can now sign in.';

  @override
  String get passwordResetFailed => 'Could not reset the password.';

  @override
  String get emailSixDigitCode => '6-digit code from your email';

  @override
  String get newPassword => 'New password';

  @override
  String get pleaseWait => 'Please wait...';

  @override
  String get updatePassword => 'Update Password';

  @override
  String get sendPasswordResetCode => 'Send Reset Code';

  @override
  String get changePassword => 'Change Password';

  @override
  String get setPassword => 'Set Password';

  @override
  String get currentPasswordRequired => 'Enter your current password.';

  @override
  String get newPasswordLength =>
      'The new password must be 8–128 characters long.';

  @override
  String get newPasswordsDoNotMatch => 'The new passwords do not match.';

  @override
  String get newPasswordMustDiffer =>
      'Your new password cannot be the same as your current password.';

  @override
  String get passwordOperationFailed =>
      'The password operation could not be completed.';

  @override
  String get passwordChangedSignInAgain =>
      'Your password has been changed. Please sign in again.';

  @override
  String get passwordSetSuccess => 'Your password has been set successfully.';

  @override
  String get passwordOperationError =>
      'An error occurred during the password operation.';

  @override
  String get invalidPasswordOrSession =>
      'Your current password is incorrect or your session is invalid.';

  @override
  String get invalidSubmittedData =>
      'The submitted information is invalid. Please check it.';

  @override
  String get serverUnreachable =>
      'Could not reach the server. Please try again.';

  @override
  String get invalidCurrentPassword => 'Your current password is incorrect.';

  @override
  String get passwordAlreadySet => 'Your account already has a password.';

  @override
  String get passwordNotSet => 'Your account does not have a password yet.';

  @override
  String get userNotFound => 'User account not found.';

  @override
  String get invalidSessionSignInAgain =>
      'Your session is invalid. Please sign in again.';

  @override
  String get changePasswordDescription =>
      'For your account security, verify your current password first.';

  @override
  String get setPasswordDescription =>
      'Create a password so you can also sign in with your email and password.';

  @override
  String get currentPassword => 'Current password';

  @override
  String get confirmNewPassword => 'Confirm new password';

  @override
  String get passwordLengthDescription =>
      'Your password must be at least 8 and at most 128 characters long.';

  @override
  String get profileLoadError =>
      'An error occurred while loading your profile.';

  @override
  String get linkGoogleAccount => 'Link Google account';

  @override
  String get continueAction => 'Continue';

  @override
  String get googleAccountLinked => 'Google account linked.';

  @override
  String get googleAccountLinkFailed => 'Could not link Google account.';

  @override
  String get chessPlayer => 'Chess Player';

  @override
  String get logout => 'Sign Out';

  @override
  String get logoutConfirmation =>
      'Are you sure you want to sign out? Your guest identity will remain on this device.';

  @override
  String get deleteAccountConfirmation => 'Delete account?';

  @override
  String get deleteAccountWarning =>
      'Your account and progress will be permanently deleted.';

  @override
  String get googleReauthenticationRequired =>
      'You need to verify your Google account again.';

  @override
  String get deleteAccount => 'Delete Account';

  @override
  String get accountDeletionFailed => 'Could not delete account.';

  @override
  String get accountDeletionRetry =>
      'Could not delete account. Please try again.';

  @override
  String get signedOut => 'Signed out.';

  @override
  String get logoutFailed => 'An error occurred while signing out.';

  @override
  String get sessionRefreshing => 'Updating session...';

  @override
  String get myProfile => 'My Profile';

  @override
  String get refresh => 'Refresh';

  @override
  String get profileLoading => 'Loading profile...';

  @override
  String get playerInformationPreparing => 'Preparing your player information.';

  @override
  String get statistics => 'Statistics';

  @override
  String get playerInformation => 'Player Information';

  @override
  String get achievements => 'Achievements';

  @override
  String get puzzleHistory => 'Puzzle History';

  @override
  String get refreshProgress => 'Refresh progress';

  @override
  String get registeredPlayer => 'Registered player';

  @override
  String get guestPlayer => 'Guest player';

  @override
  String get usingGuestAccount => 'You are using a guest account.';

  @override
  String get guestAccountDescription =>
      'Create an account to save your scores permanently and access them from different devices.';

  @override
  String get emailVerified => 'Email verified';

  @override
  String get emailNotVerified => 'Email not verified';

  @override
  String get emailVerifiedDescription =>
      'Your email address has been verified.';

  @override
  String get emailNotVerifiedDescription =>
      'Verify your email address to improve account security.';

  @override
  String get accountActive => 'Your account is active';

  @override
  String get loggingOut => 'Signing out...';

  @override
  String get globalRanking => 'Global Ranking';

  @override
  String get notYetAvailable => 'Not available yet';

  @override
  String get profileStatisticsPending =>
      'Statistics will appear when your profile information is loaded.';

  @override
  String get notLoadedYet => 'Not loaded yet';

  @override
  String get noScoreRecordYet => 'No scores recorded yet';

  @override
  String get activePlayer => 'Active player';

  @override
  String get notSetYet => 'Not set yet';

  @override
  String get changeAccountCountry => 'Change account country';

  @override
  String get countryChangeDescription =>
      'Your previous scores will remain in your former country. New puzzle sessions will count toward your selected country.';

  @override
  String get accountCountryUpdated => 'Account country updated.';

  @override
  String get accountCountryUpdateFailed => 'Could not update account country.';

  @override
  String get accountCountryUpdateRetry =>
      'Could not update account country. Please try again.';

  @override
  String get playerIdentity => 'Player identity';

  @override
  String get accountCountry => 'Account country';

  @override
  String get rankingPeriod => 'Ranking period';

  @override
  String get playerStatus => 'Player status';

  @override
  String get profileScoreUpdateDescription =>
      'Your scores and ranking are updated by the server after you solve puzzles.';

  @override
  String get profileLoadFailed => 'Could not load profile';

  @override
  String get profileInformationUnavailable =>
      'Could not retrieve profile information.';

  @override
  String get informationLoading => 'Loading information...';

  @override
  String get informationRefreshing => 'Updating information...';

  @override
  String get informationRefreshFailed => 'Could not update information';

  @override
  String get cachedDataDescription => 'Showing the last retrieved information.';

  @override
  String get retrying => 'Retrying...';

  @override
  String accountIdentity(String id) {
    return 'Account #$id';
  }

  @override
  String get playerRank => 'Player rank';

  @override
  String get totalXp => 'Total XP';

  @override
  String get levelProgress => 'Level progress';

  @override
  String get rankBronze => 'Bronze';

  @override
  String get rankSilver => 'Silver';

  @override
  String get rankGold => 'Gold';

  @override
  String get rankPlatinum => 'Platinum';

  @override
  String get rankDiamond => 'Diamond';

  @override
  String get rankMaster => 'Master';

  @override
  String get rankGrandmaster => 'Grandmaster';

  @override
  String get rankLegend => 'Legend';

  @override
  String get generalPerformance => 'Overall performance';

  @override
  String get puzzleStatistics => 'Puzzle statistics';

  @override
  String get totalSolvedPuzzles => 'Total puzzles solved';

  @override
  String get puzzleDistribution => 'Puzzle distribution';

  @override
  String get solutionQuality => 'Solution quality';

  @override
  String get perfectSolution => 'Perfect solution';

  @override
  String get noWrongSolution => 'Solution without mistakes';

  @override
  String get noHintSolution => 'Solution without hints';

  @override
  String get hardPuzzleSolution => 'Hard puzzle solved';

  @override
  String get solutionQualityDescription =>
      'A puzzle can belong to multiple solution quality categories.';

  @override
  String get solutionPerformance => 'Solving performance';

  @override
  String get averageSolutionTime => 'Average solving time';

  @override
  String get averageWrongMoves => 'Average incorrect moves';

  @override
  String get emptyPerformanceDescription =>
      'Your performance statistics will appear here after you solve your first puzzle.';

  @override
  String percentageValue(int percentage) {
    return '$percentage percent';
  }

  @override
  String dailyPercentage(String percentage) {
    return 'Daily $percentage';
  }

  @override
  String bonusPercentage(String percentage) {
    return 'Bonus $percentage';
  }

  @override
  String get achievementFirstSolveTitle => 'First Step';

  @override
  String get achievementFirstSolveDescription => 'Solve your first puzzle.';

  @override
  String get achievementDaily10Title => 'Habit Builder';

  @override
  String get achievementDaily10Description => 'Solve 10 daily puzzles.';

  @override
  String get achievementDaily50Title => 'Regular Player';

  @override
  String get achievementDaily50Description => 'Solve 50 daily puzzles.';

  @override
  String get achievementDaily100Title => 'Hundredth Victory';

  @override
  String get achievementDaily100Description => 'Solve 100 daily puzzles.';

  @override
  String get achievementDaily365Title => 'A Year at the Board';

  @override
  String get achievementDaily365Description => 'Solve 365 daily puzzles.';

  @override
  String get achievementStreak3Title => 'Three-Day Streak';

  @override
  String get achievementStreak3Description => 'Reach a 3-day streak.';

  @override
  String get achievementStreak7Title => 'Weekly Streak';

  @override
  String get achievementStreak7Description => 'Reach a 7-day streak.';

  @override
  String get achievementStreak30Title => 'Monthly Streak';

  @override
  String get achievementStreak30Description => 'Reach a 30-day streak.';

  @override
  String get achievementStreak100Title => 'Iron Discipline';

  @override
  String get achievementStreak100Description => 'Reach a 100-day streak.';

  @override
  String get achievementBonus1Title => 'Extra Round';

  @override
  String get achievementBonus1Description => 'Solve your first bonus puzzle.';

  @override
  String get achievementBonus10Title => 'Bonus Hunter';

  @override
  String get achievementBonus10Description => 'Solve 10 bonus puzzles.';

  @override
  String get achievementBonus50Title => 'Bonus Master';

  @override
  String get achievementBonus50Description => 'Solve 50 bonus puzzles.';

  @override
  String get achievementPerfect1Title => 'Clean Solve';

  @override
  String get achievementPerfect1Description =>
      'Solve a puzzle without mistakes or hints.';

  @override
  String get achievementPerfect10Title => 'Sharp Vision';

  @override
  String get achievementPerfect10Description => 'Solve 10 puzzles perfectly.';

  @override
  String get achievementPerfect50Title => 'Flawless Master';

  @override
  String get achievementPerfect50Description => 'Solve 50 puzzles perfectly.';

  @override
  String get achievementSolves25Title => 'Tactics Student';

  @override
  String get achievementSolves25Description => 'Solve 25 puzzles.';

  @override
  String get achievementSolves250Title => 'Tactics Expert';

  @override
  String get achievementSolves250Description => 'Solve 250 puzzles.';

  @override
  String get achievementSolves1000Title => 'Chess Machine';

  @override
  String get achievementSolves1000Description => 'Solve 1000 puzzles.';

  @override
  String get achievementXp500Title => 'First Milestone';

  @override
  String get achievementXp500Description => 'Earn 500 XP.';

  @override
  String get achievementXp2500Title => 'Experience';

  @override
  String get achievementXp2500Description => 'Earn 2500 XP.';

  @override
  String get achievementXp10000Title => 'Veteran';

  @override
  String get achievementXp10000Description => 'Earn 10000 XP.';

  @override
  String get achievementXp50000Title => 'Legend';

  @override
  String get achievementXp50000Description => 'Earn 50000 XP.';

  @override
  String get achievementHard1Title => 'Tough Challenge';

  @override
  String get achievementHard1Description =>
      'Solve a puzzle rated 2001 or higher.';

  @override
  String get achievementHard10Title => 'Unstoppable';

  @override
  String get achievementHard10Description => 'Solve 10 hard puzzles.';

  @override
  String get achievementHard50Title => 'Master Tactician';

  @override
  String get achievementHard50Description => 'Solve 50 hard puzzles.';

  @override
  String get achievementNoHint25Title => 'Trust Your Instincts';

  @override
  String get achievementNoHint25Description =>
      'Solve 25 puzzles without hints.';

  @override
  String get achievementNoWrong25Title => 'Cool Head';

  @override
  String get achievementNoWrong25Description =>
      'Solve 25 puzzles without mistakes.';

  @override
  String get achievementMixed10Title => 'All-Rounder';

  @override
  String get achievementMixed10Description =>
      'Solve 10 bonus and 10 daily puzzles.';

  @override
  String get achievementStreak14Title => 'Two-Week Streak';

  @override
  String get achievementStreak14Description => 'Reach a 14-day streak.';

  @override
  String get achievementStreak60Title => 'Board Regular';

  @override
  String get achievementStreak60Description => 'Reach a 60-day streak.';

  @override
  String get achievementsLoading => 'Loading achievements...';

  @override
  String get achievementsNotLoaded => 'Achievements not loaded yet';

  @override
  String get achievementsLoadFailed => 'Could not load achievements';

  @override
  String get achievementsRetryDescription =>
      'Try again to retrieve the information.';

  @override
  String get achievementsRefreshing => 'Refreshing achievements...';

  @override
  String get achievementsRefreshFailed => 'Could not refresh achievements';

  @override
  String get noAchievementsYet => 'No achievements yet.';

  @override
  String get allAchievementsUnlocked =>
      'Congratulations! You unlocked all achievements.';

  @override
  String get achievementCollection => 'Achievement collection';

  @override
  String get unlockedAchievements => 'Unlocked achievements';

  @override
  String get totalAchievementProgress => 'Overall achievement progress';

  @override
  String get filterAll => 'All';

  @override
  String get filterUnlocked => 'Unlocked';

  @override
  String get filterLocked => 'Locked';

  @override
  String get allAchievements => 'All achievements';

  @override
  String get lockedAchievements => 'Locked achievements';

  @override
  String get noAchievementsFound => 'No achievements found';

  @override
  String get noAchievementsToDisplay =>
      'There are no achievements to display yet.';

  @override
  String get noAchievementsUnlockedYet =>
      'You haven\'t unlocked any achievements yet';

  @override
  String get buildAchievementCollection =>
      'Solve puzzles to build your collection!';

  @override
  String get noLockedAchievements => 'No locked achievements';

  @override
  String get noAchievementsMatchFilter => 'No achievements match this filter.';

  @override
  String get achievementProgress => 'Achievement progress';

  @override
  String get achievementUnlocked => 'Achievement unlocked';

  @override
  String remainingAchievements(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count achievements await discovery.',
      one: '1 achievement awaits discovery.',
    );
    return '$_temp0';
  }

  @override
  String achievementUnlockedCount(int unlocked, int total) {
    return '$unlocked of $total achievements unlocked';
  }

  @override
  String achievementCompletionPercentage(int percentage) {
    return '$percentage percent completed';
  }

  @override
  String achievementCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count achievements',
      one: '1 achievement',
    );
    return '$_temp0';
  }

  @override
  String achievementUnlockedOn(String date) {
    return 'Unlocked: $date';
  }

  @override
  String get streakRewards => 'Streak rewards';

  @override
  String get solutionStreak => 'Puzzle streak';

  @override
  String get keepStreakGoing => 'Keep your streak going!';

  @override
  String get startNewStreak => 'Start a new streak!';

  @override
  String get statusActive => 'Active';

  @override
  String get statusInactive => 'Inactive';

  @override
  String get rewardUnlocked => 'Reward earned';

  @override
  String get streakRewardsDescription =>
      'Solve daily puzzles consecutively to extend your streak. Streak rewards can only be earned once per account.';

  @override
  String streakTarget(int days) {
    return '$days-day streak';
  }

  @override
  String streakRemainingDays(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days days remaining',
      one: '1 day remaining',
    );
    return '$_temp0';
  }

  @override
  String streakRewardTarget(int days) {
    return '$days-day streak reward';
  }

  @override
  String streakRewardProgress(int completed, int target) {
    return '$completed / $target days';
  }

  @override
  String get solutionHistory => 'Solution History';

  @override
  String get historyLoading => 'Loading history...';

  @override
  String get totalSolutionHistory => 'Total solution history';

  @override
  String get solutionHistoryRefreshing => 'Refreshing solution history...';

  @override
  String get loadedHistoryRecords => 'Loaded history records';

  @override
  String get nextRecordsLoading => 'Loading more records...';

  @override
  String get nextPageLoadFailed => 'Could not load the next page';

  @override
  String get solutionHistoryRefreshFailed =>
      'Could not refresh solution history';

  @override
  String get loadMore => 'Load More';

  @override
  String get allHistoryDisplayed => 'All solution history is displayed.';

  @override
  String get solutionHistoryLoading => 'Loading solution history...';

  @override
  String get solutionHistoryLoadFailed => 'Could not load solution history';

  @override
  String get noSolutionHistoryYet => 'No solution history yet';

  @override
  String get solutionHistoryEmptyDescription =>
      'Your records will appear here as you solve puzzles.';

  @override
  String get solutionHistoryNotLoaded => 'Solution history not loaded yet';

  @override
  String get loadHistoryDescription =>
      'Load your history to view your records.';

  @override
  String get score => 'Score';

  @override
  String get earnedXp => 'XP earned';

  @override
  String get hintAvailable => 'Hint: Yes';

  @override
  String get hintUnavailable => 'Hint: No';

  @override
  String get puzzleThemes => 'Puzzle themes';

  @override
  String get watchSolutionAgain => 'Watch solution again';

  @override
  String totalSolutionRecords(String count) {
    return 'Total solution records: $count';
  }

  @override
  String displayedHistoryRecords(String loaded, String total) {
    return 'Showing $loaded / $total records';
  }

  @override
  String historyPageLoadFailed(int page) {
    return 'Could not load page $page';
  }

  @override
  String difficultyValue(String difficulty) {
    return 'Difficulty: $difficulty';
  }

  @override
  String puzzleRatingValue(int rating) {
    return 'Puzzle rating: $rating';
  }

  @override
  String solutionDurationValue(String duration) {
    return 'Solution time: $duration';
  }

  @override
  String wrongMoveCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count mistakes',
      one: '1 mistake',
    );
    return '$_temp0';
  }

  @override
  String get watchSolution => 'Watch Solution';

  @override
  String get flipBoard => 'Flip board';

  @override
  String get puzzleSolution => 'Puzzle solution';

  @override
  String get whiteSide => 'White';

  @override
  String get blackSide => 'Black';

  @override
  String get solvedWithWhite => 'Solution as White';

  @override
  String get solvedWithBlack => 'Solution as Black';

  @override
  String get solverSide => 'Solving side';

  @override
  String get initialPosition => 'Initial position';

  @override
  String get finalPosition => 'Final position';

  @override
  String get checkmate => 'Checkmate';

  @override
  String get solutionCompleted => 'Solution completed';

  @override
  String get previousMove => 'Previous move';

  @override
  String get nextMove => 'Next move';

  @override
  String get pausePlayback => 'Pause';

  @override
  String get replayPlayback => 'Replay';

  @override
  String get playPlayback => 'Play';

  @override
  String get playbackSpeed => 'Playback speed';

  @override
  String get moveList => 'Move list';

  @override
  String get moveNumberHeader => 'No.';

  @override
  String get watchLoginRequired => 'Sign in to watch the solution.';

  @override
  String get watchLoadCancelled => 'Solution loading was cancelled.';

  @override
  String get watchLoadFailed => 'Could not load the solution';

  @override
  String get watchInvalidPuzzle =>
      'The puzzle position or move sequence is invalid.';

  @override
  String get watchPositionFailed => 'Could not display the puzzle position.';

  @override
  String get watchDataNotFound => 'Solution data could not be found.';

  @override
  String get watchPreparing => 'Preparing puzzle solution...';

  @override
  String get watchSolutionNotFound => 'Solution not found';

  @override
  String get watchSessionChanged => 'Session changed';

  @override
  String get watchSessionChangedDescription =>
      'Your session has changed. Reopen your solution history.';

  @override
  String get watchInformationNote =>
      'This screen shows the correct solution sequence. Playback does not change your score, XP or solution history.';

  @override
  String lastMoveValue(String move) {
    return 'Last move: $move';
  }

  @override
  String moveCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count moves',
      one: '1 move',
    );
    return '$_temp0';
  }

  @override
  String moveProgress(int current, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$total moves',
      one: '1 move',
    );
    return '$current / $_temp0';
  }

  @override
  String chessTurn(String side) {
    String _temp0 = intl.Intl.selectLogic(side, {
      'white': 'White to move',
      'black': 'Black to move',
      'other': 'Side to move',
    });
    return '$_temp0';
  }

  @override
  String chessSideInCheck(String side) {
    String _temp0 = intl.Intl.selectLogic(side, {
      'white': 'White is in check',
      'black': 'Black is in check',
      'other': 'In check',
    });
    return '$_temp0';
  }

  @override
  String get themeAdvantage => 'Advantage';

  @override
  String get themeAnastasiaMate => 'Anastasia\'s mate';

  @override
  String get themeArabianMate => 'Arabian mate';

  @override
  String get themeAttackingF2F7 => 'Attack on f2/f7';

  @override
  String get themeAttraction => 'Attraction';

  @override
  String get themeBackRankMate => 'Back rank mate';

  @override
  String get themeBishopEndgame => 'Bishop endgame';

  @override
  String get themeBodenMate => 'Boden\'s mate';

  @override
  String get themeCapturingDefender => 'Capture the defender';

  @override
  String get themeCastling => 'Castling';

  @override
  String get themeClearance => 'Clearance';

  @override
  String get themeCrushing => 'Crushing advantage';

  @override
  String get themeDefensiveMove => 'Defensive move';

  @override
  String get themeDeflection => 'Deflection';

  @override
  String get themeDiscoveredAttack => 'Discovered attack';

  @override
  String get themeDoubleBishopMate => 'Double bishop mate';

  @override
  String get themeDoubleCheck => 'Double check';

  @override
  String get themeDovetailMate => 'Dovetail mate';

  @override
  String get themeEnPassant => 'En passant';

  @override
  String get themeEndgame => 'Endgame';

  @override
  String get themeEquality => 'Equality';

  @override
  String get themeExposedKing => 'Exposed king';

  @override
  String get themeFork => 'Fork';

  @override
  String get themeHangingPiece => 'Hanging piece';

  @override
  String get themeHookMate => 'Hook mate';

  @override
  String get themeInterference => 'Interference';

  @override
  String get themeIntermezzo => 'Intermezzo';

  @override
  String get themeKingsideAttack => 'Kingside attack';

  @override
  String get themeKnightEndgame => 'Knight endgame';

  @override
  String get themeLong => 'Long solution';

  @override
  String get themeMaster => 'Master game';

  @override
  String get themeMasterVsMaster => 'Master versus master';

  @override
  String get themeMate => 'Checkmate';

  @override
  String get themeMateIn1 => 'Mate in 1';

  @override
  String get themeMateIn2 => 'Mate in 2';

  @override
  String get themeMateIn3 => 'Mate in 3';

  @override
  String get themeMateIn4 => 'Mate in 4';

  @override
  String get themeMateIn5 => 'Mate in 5 or more';

  @override
  String get themeMiddlegame => 'Middlegame';

  @override
  String get themeOneMove => 'One move';

  @override
  String get themeOpening => 'Opening';

  @override
  String get themePawnEndgame => 'Pawn endgame';

  @override
  String get themePin => 'Pin';

  @override
  String get themePromotion => 'Promotion';

  @override
  String get themeQueenEndgame => 'Queen endgame';

  @override
  String get themeQueenRookEndgame => 'Queen and rook endgame';

  @override
  String get themeQueensideAttack => 'Queenside attack';

  @override
  String get themeQuietMove => 'Quiet move';

  @override
  String get themeRookEndgame => 'Rook endgame';

  @override
  String get themeSacrifice => 'Sacrifice';

  @override
  String get themeShort => 'Short solution';

  @override
  String get themeSkewer => 'Skewer';

  @override
  String get themeSmotheredMate => 'Smothered mate';

  @override
  String get themeSuperGM => 'Super grandmaster game';

  @override
  String get themeTrappedPiece => 'Trapped piece';

  @override
  String get themeUnderPromotion => 'Underpromotion';

  @override
  String get themeVeryLong => 'Very long solution';

  @override
  String get themeXRayAttack => 'X-ray attack';

  @override
  String get themeZugzwang => 'Zugzwang';

  @override
  String get apiInvalidCredentials => 'Incorrect email or password.';

  @override
  String get apiAuthenticationRequired => 'Sign in to perform this action.';

  @override
  String get apiSessionExpired =>
      'Your session has expired. Please sign in again.';

  @override
  String get apiSessionRefreshFailed =>
      'Your session could not be refreshed. Try again.';

  @override
  String get apiForbidden =>
      'You do not have permission to perform this action.';

  @override
  String get apiInvalidUsername => 'Invalid username.';

  @override
  String get apiUsernameAlreadyExists => 'This username is already taken.';

  @override
  String get apiEmailAlreadyExists => 'This email address is already in use.';

  @override
  String get apiInvalidCountryCode => 'The selected country is invalid.';

  @override
  String get apiEmailMismatch =>
      'The email address does not match the account.';

  @override
  String get apiVerificationCodeInvalid =>
      'The verification code is invalid or has expired.';

  @override
  String get apiEmailDeliveryFailed =>
      'The email could not be sent. Try again later.';

  @override
  String get apiPasswordResetCodeInvalid =>
      'The password reset code is invalid or has expired.';

  @override
  String get apiGoogleEmailNotVerified =>
      'The email address of your Google account is not verified.';

  @override
  String get apiGoogleUnavailable =>
      'Google sign-in is temporarily unavailable. Try again later.';

  @override
  String get apiGoogleEmailMismatch =>
      'The Google account email address does not match.';

  @override
  String get apiGoogleAlreadyLinked =>
      'The Google account is already linked to an account.';

  @override
  String get apiInvalidGoogleToken =>
      'Google authentication failed. Try again.';

  @override
  String get apiGoogleAccountMismatch =>
      'The selected Google account does not match.';

  @override
  String get apiPuzzleSessionRequired => 'A valid puzzle session is required.';

  @override
  String get apiPuzzleSessionNotFound => 'The puzzle session was not found.';

  @override
  String get apiPuzzleSessionNotCompleted =>
      'The puzzle session has not been completed yet.';

  @override
  String get apiInvalidMove => 'Invalid move.';

  @override
  String get apiInvalidMoveIndex => 'The move sequence is invalid.';

  @override
  String get apiInvalidClientIdentity =>
      'The device identity could not be validated. Try again.';

  @override
  String get apiInvalidPuzzleMoves => 'The puzzle move sequence is invalid.';

  @override
  String get apiBonusNotFound => 'The bonus puzzle was not found.';

  @override
  String get apiBonusAlreadySolved =>
      'The bonus puzzle has already been solved.';

  @override
  String get apiBonusNotStarted => 'The bonus puzzle has not been started yet.';

  @override
  String get apiBonusNotSolved => 'The bonus puzzle has not been solved yet.';

  @override
  String get apiBonusAttemptNotFound => 'The bonus attempt was not found.';

  @override
  String get apiInvalidLeaderboardPeriod =>
      'The selected ranking period is invalid.';

  @override
  String get apiLeaderboardRangeTooLarge =>
      'The selected date range is too large.';

  @override
  String get apiResourceNotFound => 'The requested information was not found.';

  @override
  String get apiInternalServerError =>
      'A server error occurred. Try again later.';

  @override
  String get apiRateLimitExceeded =>
      'Too many requests. Wait a moment and try again.';

  @override
  String get apiTimeout => 'The request timed out. Try again.';

  @override
  String get apiInvalidResponse =>
      'An invalid response was received from the server. Try again.';

  @override
  String get apiRequestCancelled => 'The request was cancelled.';

  @override
  String get apiAuthenticationFailed =>
      'Your session could not be authenticated. Try again.';

  @override
  String get accountSecurity => 'Account and security';

  @override
  String get accountManagement => 'Account management';

  @override
  String get accountDeletionCodeDescription =>
      'Enter the 6-digit verification code sent to your registered email address to delete your account.';

  @override
  String get accountDeletionSendCode => 'Send Verification Code';

  @override
  String get accountDeletionResendCode => 'Resend Code';

  @override
  String get accountDeletionCodeSent =>
      'A verification code has been sent to your email address.';

  @override
  String get accountDeletionCodeLabel => 'Verification Code';

  @override
  String get accountDeletionCodeValidity =>
      'The verification code is valid for 5 minutes.';

  @override
  String get accountDeletionCodeRequired =>
      'Enter the 6-digit verification code.';

  @override
  String get accountDeletionCodeInvalid =>
      'The verification code is incorrect or has expired.';

  @override
  String get accountDeletionCodeCooldown =>
      'Wait 60 seconds before requesting a new code.';

  @override
  String get accountDeletionCodeAttemptLimit =>
      'Too many incorrect attempts. Try again after the code expires.';

  @override
  String get accountDeletionEmailVerificationRequired =>
      'You must verify your email address before deleting your account.';

  @override
  String get accountDeletionNotAllowed =>
      'Deletion using a verification code is unavailable for this account.';

  @override
  String get accountDeletionSendingCode => 'Sending code...';

  @override
  String get accountDeletionDeleting => 'Deleting account...';

  @override
  String get accountDeletionPasswordLocked =>
      'Too many incorrect password attempts. Account deletion has been locked for 30 minutes. Please try again later.';

  @override
  String get scoreDepleted => 'Score depleted!';

  @override
  String get scoreDepletedDescription =>
      'Your session ended because your score reached zero.';

  @override
  String get changeEmail => 'Change email';

  @override
  String get emailChangeSuccess => 'Email changed. Please sign in again.';

  @override
  String get emailVerificationSuccess => 'Email verified. You can now sign in.';

  @override
  String get invalidEmailChangeInput =>
      'Enter a valid email address and your current password.';

  @override
  String get mandatoryEmailVerification =>
      'Verify your email address to complete registration.';

  @override
  String get newEmail => 'New email address';

  @override
  String get apiEmailAlreadyVerified =>
      'This email address is already verified.';

  @override
  String get apiEmailChangeRequestNotFound =>
      'No pending email change request was found.';

  @override
  String get apiEmailChangeSendLimitExceeded =>
      'The email change code sending limit has been reached.';

  @override
  String get apiEmailUnchanged =>
      'The new email address must differ from the current one.';

  @override
  String get apiEmailVerificationAttemptsExceeded =>
      'Too many incorrect verification attempts. Request a new code.';

  @override
  String get apiEmailVerificationCodeExpired =>
      'The verification code has expired.';

  @override
  String get apiEmailVerificationResendCooldown =>
      'Wait at least 60 seconds before requesting another code.';

  @override
  String get apiEmailVerificationResendLimit =>
      'The verification code resend limit has been reached.';

  @override
  String get apiEmailVerificationSendLimitExceeded =>
      'The verification code sending limit has been reached.';

  @override
  String get apiGoogleEmailChangeNotAllowed =>
      'Email changes are not allowed for accounts linked to Google.';

  @override
  String get apiRegistrationEmailRateLimitExceeded =>
      'Too many registration code requests. Please try again later.';

  @override
  String get apiRegistrationTicketInvalidOrExpired =>
      'Your registration request is invalid or has expired. Register again.';

  @override
  String get apiEmailVerificationRequired =>
      'You must verify your email address before continuing.';

  @override
  String get rushTitle => 'Puzzle Rush';

  @override
  String get rushDashboard => 'Rush Dashboard';

  @override
  String get rushDescription =>
      'Solve as many puzzles as possible before time runs out.';

  @override
  String get rushStart => 'Start';

  @override
  String get rushMistakes => 'Mistakes';

  @override
  String get rushRemainingMistakes => 'Remaining mistakes';

  @override
  String get rushSolved => 'Puzzle solved!';

  @override
  String get rushWaitingResult => 'Waiting for server result...';

  @override
  String get rushRetryMove => 'Retry move';

  @override
  String get rushRecoverSession => 'Recover session';

  @override
  String get rushRecoverPrevious => 'Recover previous session';

  @override
  String get rushTimeExpired => 'Time is up!';

  @override
  String get rushMistakeLimit => 'Mistake limit reached';

  @override
  String get rushPoolExhausted => 'All available puzzles completed';

  @override
  String get rushLeaveTitle => 'Leave the game?';

  @override
  String get rushLeaveBody =>
      'Your current Puzzle Rush session will end and your score will not be added to the leaderboard.';

  @override
  String get rushLeaveContinue => 'Keep playing';

  @override
  String get rushLeaveConfirm => 'Leave game';

  @override
  String get rushLeaveFailed => 'Could not end the session. Please try again.';

  @override
  String get rushAbandoned => 'Session abandoned';

  @override
  String get rushFinalScore => 'Final score';

  @override
  String get rushPlayAgain => 'Play again';

  @override
  String get rushRankings => 'Rankings';

  @override
  String get rushHistory => 'History';

  @override
  String get rushLoadFailed => 'Unable to load Rush data.';

  @override
  String get rushNoStatistics => 'No statistics available.';

  @override
  String get rushGamesPlayed => 'Games played';

  @override
  String get rushBestScore => 'Best score';

  @override
  String get rushSolvedPuzzles => 'Solved puzzles';

  @override
  String get rushWrongMoves => 'Wrong moves';

  @override
  String get rushAverageScore => 'Average score';

  @override
  String get rushNoHistory => 'No completed Rush games.';

  @override
  String get rushOpenFailed => 'Unable to open Puzzle Rush.';

  @override
  String rushMinutes(int count) {
    return '$count min';
  }

  @override
  String rushPageNumber(int page) {
    return 'Page $page';
  }

  @override
  String rushMistakeValue(int count) {
    return 'Mistakes: $count';
  }

  @override
  String rushScoreValue(int score) {
    return 'Score: $score';
  }

  @override
  String get gameModes => 'Game modes';

  @override
  String get practiceDescription =>
      'Practice chess puzzles without a time limit.';

  @override
  String get practiceTitle => 'Puzzle Practice';

  @override
  String get gameModeOpenFailed => 'Unable to open game mode.';

  @override
  String get practiceStatistics => 'Practice statistics';

  @override
  String get practiceImprove => 'Improve your chess skills';

  @override
  String get practiceDifficulty => 'Difficulty';

  @override
  String get practiceAny => 'Any';

  @override
  String get practiceBeginner => 'Beginner';

  @override
  String get practiceEasy => 'Easy';

  @override
  String get practiceIntermediate => 'Intermediate';

  @override
  String get practiceHard => 'Hard';

  @override
  String get practiceExpert => 'Expert';

  @override
  String get practiceMaster => 'Master';

  @override
  String get practiceStart => 'Start practice';

  @override
  String get practiceSolved => 'Solved';

  @override
  String get practiceMistakes => 'Mistakes';

  @override
  String get practiceHints => 'Hints';

  @override
  String get practiceWrongMove => 'Wrong move';

  @override
  String get practicePuzzleSolved => 'Puzzle solved!';

  @override
  String get practicePuzzleSkipped => 'Puzzle skipped';

  @override
  String get practiceHint => 'Hint';

  @override
  String get practiceSolution => 'Solution';

  @override
  String get practiceSkip => 'Skip';

  @override
  String get practiceShowSolution => 'Show solution';

  @override
  String get practiceNextPuzzle => 'Next puzzle';

  @override
  String get practiceFinish => 'Finish practice';

  @override
  String get practiceCancel => 'Cancel';

  @override
  String get practiceConfirm => 'Confirm';

  @override
  String get practiceSkipQuestion => 'Skip puzzle?';

  @override
  String get practiceSkipMessage => 'This puzzle will be marked as skipped.';

  @override
  String get practiceRevealQuestion => 'Reveal solution?';

  @override
  String get practiceRevealMessage => 'This puzzle will be marked as revealed.';

  @override
  String get practiceFinishQuestion => 'Finish practice?';

  @override
  String get practiceFinishMessage => 'Your current practice session will end.';

  @override
  String get practiceRequestFailed => 'Unable to complete the request.';

  @override
  String get practiceRecover => 'Recover session';

  @override
  String get practiceChangePreferences => 'Change preferences';

  @override
  String get practiceCompleted => 'Practice completed';

  @override
  String get practiceTotalAttempts => 'Total attempts';

  @override
  String get practicePerfectPuzzles => 'Perfect puzzles';

  @override
  String get practiceSkippedPuzzles => 'Skipped puzzles';

  @override
  String get practiceRevealedSolutions => 'Revealed solutions';

  @override
  String get practiceCorrectMoves => 'Correct moves';

  @override
  String get practiceAgain => 'Practice again';

  @override
  String get practiceSignIn => 'Sign in to view your statistics.';

  @override
  String get practiceOverview => 'Overview';

  @override
  String get practiceThemes => 'Themes';

  @override
  String get practiceHistory => 'History';

  @override
  String get practiceLoadFailed => 'Unable to load practice data.';

  @override
  String get practiceNoStats => 'No statistics available.';

  @override
  String get practiceSolvedPuzzles => 'Solved puzzles';

  @override
  String get practiceWrongMoves => 'Wrong moves';

  @override
  String get practiceHintsUsed => 'Hints used';

  @override
  String get practiceAverageTime => 'Average solve time';

  @override
  String get practiceTotalTime => 'Total practice time';

  @override
  String get practiceAccuracy => 'Accuracy';

  @override
  String get practiceSolveRate => 'Solve rate';

  @override
  String get practiceNoThemeStats => 'No theme statistics available.';

  @override
  String get practiceStrongest => 'Strongest themes';

  @override
  String get practiceWeakest => 'Themes to improve';

  @override
  String get practiceMorePuzzles => 'Complete more puzzles to unlock insights.';

  @override
  String get practiceMinimumAttempts => 'Minimum attempts per theme';

  @override
  String get practiceAllThemeStats => 'All theme statistics';

  @override
  String get practiceAttempts => 'Attempts';

  @override
  String get practicePerfect => 'Perfect';

  @override
  String get practiceAll => 'All';

  @override
  String get practiceSkipped => 'Skipped';

  @override
  String get practiceRevealed => 'Solution revealed';

  @override
  String get practiceNoHistory => 'No practice history yet.';

  @override
  String get practicePreviousPage => 'Previous page';

  @override
  String get practiceNextPage => 'Next page';

  @override
  String get practicePage => 'Page';

  @override
  String get practiceRating => 'Rating';

  @override
  String get practicePuzzleThemes => 'Puzzle themes';

  @override
  String get practiceAllThemes => 'All themes';

  @override
  String get practiceClearSelection => 'Clear selection';

  @override
  String get practiceThemesFailed => 'Unable to load puzzle themes.';

  @override
  String get practiceSearchThemes => 'Search themes';

  @override
  String get practiceNoThemes => 'No themes found.';

  @override
  String get practiceRefresh => 'Refresh';

  @override
  String get practiceRetry => 'Retry';

  @override
  String get socialFriends => 'Friends';

  @override
  String get socialFindFriends => 'Find friends';

  @override
  String get socialRequests => 'Requests';

  @override
  String get socialRankings => 'Rankings';

  @override
  String get socialSettings => 'Social settings';

  @override
  String get socialBlockedUsers => 'Blocked users';

  @override
  String get socialPrivacy => 'Social privacy';

  @override
  String get socialSignInRequired => 'Sign in to use social features.';

  @override
  String get socialSessionChanged =>
      'Session changed. Please reopen this page.';

  @override
  String get socialUnblockQuestion => 'Unblock user?';

  @override
  String get socialUnblock => 'Unblock';

  @override
  String get socialUnblocked => 'User unblocked.';

  @override
  String get socialUnblockFailed => 'Unable to unblock user.';

  @override
  String get socialRefresh => 'Refresh';

  @override
  String get socialNoBlockedUsers => 'No blocked users.';

  @override
  String get socialBlockedLoadFailed => 'Unable to load blocked users.';

  @override
  String get socialLoadMore => 'Load more';

  @override
  String socialBlockedOn(String date) {
    return 'Blocked on $date';
  }

  @override
  String get socialDailyPuzzle => 'Daily Puzzle';

  @override
  String get socialPuzzleRush => 'Puzzle Rush';

  @override
  String get socialThreeMinutes => '3 min';

  @override
  String get socialFiveMinutes => '5 min';

  @override
  String get socialPeriod => 'Period';

  @override
  String get socialDaily => 'Daily';

  @override
  String get socialWeekly => 'Weekly';

  @override
  String get socialMonthly => 'Monthly';

  @override
  String get socialAllTime => 'All time';

  @override
  String socialSolvedCount(int count) {
    return '$count solved';
  }

  @override
  String get socialRankingsLoadFailed => 'Unable to load rankings.';

  @override
  String get socialNoRankings => 'No ranking data.';

  @override
  String get socialNoFriends => 'You have no friends yet.';

  @override
  String get socialFriendsLoadFailed => 'Unable to load friends.';

  @override
  String socialFriendsSince(String date) {
    return 'Friends since $date';
  }

  @override
  String get socialOperationCompleted => 'Operation completed.';

  @override
  String get socialOperationFailed => 'Unable to complete the operation.';

  @override
  String socialSentAt(String date) {
    return 'Sent: $date';
  }

  @override
  String socialExpiresAt(String date) {
    return 'Expires: $date';
  }

  @override
  String get socialAccept => 'Accept';

  @override
  String get socialReject => 'Reject';

  @override
  String get socialRejectQuestion => 'Reject request?';

  @override
  String get socialCancelRequestQuestion => 'Cancel request?';

  @override
  String get socialCancelRequest => 'Cancel request';

  @override
  String get socialIncoming => 'Incoming';

  @override
  String get socialOutgoing => 'Outgoing';

  @override
  String get socialRequestsLoadFailed => 'Unable to load requests.';

  @override
  String get socialNoIncoming => 'No incoming requests.';

  @override
  String get socialNoOutgoing => 'No outgoing requests.';

  @override
  String get socialSearchUsername => 'Search username';

  @override
  String get socialClearSearch => 'Clear search';

  @override
  String get socialSearchFailed => 'Unable to search users.';

  @override
  String get socialSearchPrompt => 'Search for a username.';

  @override
  String get socialNoUsers => 'No users found.';

  @override
  String get socialEveryone => 'Everyone';

  @override
  String get socialFriendsOnly => 'Friends only';

  @override
  String get socialNobody => 'Nobody';

  @override
  String get socialPrivacySaved => 'Privacy settings saved.';

  @override
  String get socialPrivacySaveFailed => 'Unable to save privacy settings.';

  @override
  String get socialPrivacyLoadFailed => 'Unable to load privacy settings.';

  @override
  String get socialPrivacyDescription => 'Choose who can interact with you.';

  @override
  String get socialFriendRequests => 'Friend requests';

  @override
  String get socialMessages => 'Messages';

  @override
  String get socialBattleInvitations => 'Battle invitations';

  @override
  String get socialOnlineStatus => 'Online status';

  @override
  String get socialLastSeen => 'Last seen';

  @override
  String get socialSaveChanges => 'Save changes';

  @override
  String get socialDiscardChanges => 'Discard changes';

  @override
  String get socialBlockQuestion => 'Block user?';

  @override
  String socialBlockDescription(String username) {
    return 'Block $username? Your social interactions with this user will be restricted.';
  }

  @override
  String get socialBlock => 'Block';

  @override
  String get socialReportSubmitted => 'Report submitted.';

  @override
  String get socialNotFriends => 'Not friends';

  @override
  String get socialRequestSent => 'Request sent';

  @override
  String get socialIncomingRequest => 'Incoming request';

  @override
  String get socialBlocked => 'Blocked';

  @override
  String get socialUnavailable => 'Unavailable';

  @override
  String get socialOffline => 'Offline';

  @override
  String get socialOnline => 'Online';

  @override
  String get socialInGame => 'In game';

  @override
  String get socialStatusUnavailable => 'Status unavailable';

  @override
  String get socialSendFriendRequest => 'Send friend request';

  @override
  String get socialAcceptRequest => 'Accept request';

  @override
  String get socialRejectRequest => 'Reject request';

  @override
  String get socialRemoveFriendQuestion => 'Remove friend?';

  @override
  String get socialRemove => 'Remove';

  @override
  String get socialRemoveFriend => 'Remove friend';

  @override
  String get socialBlockUser => 'Block user';

  @override
  String get socialReportUser => 'Report user';

  @override
  String get socialHarassment => 'Harassment';

  @override
  String get socialSpam => 'Spam';

  @override
  String get socialInappropriateContent => 'Inappropriate content';

  @override
  String get socialImpersonation => 'Impersonation';

  @override
  String get socialCheating => 'Cheating';

  @override
  String get socialOther => 'Other';

  @override
  String get socialReportCooldown => 'You have recently reported this user.';

  @override
  String get socialReportFailed => 'Unable to submit report.';

  @override
  String get socialReportReason => 'Report reason';

  @override
  String get socialDescriptionRequired => 'Description (required)';

  @override
  String get socialDescriptionOptional => 'Description (optional)';

  @override
  String get socialProvideDescription => 'Please provide a description.';

  @override
  String get socialDescriptionTooLong => 'Description is too long.';

  @override
  String get socialSubmitReport => 'Submit report';

  @override
  String get messagingOperationFailedRetry => 'Operation failed. Please retry.';

  @override
  String get messagingOperationFailed => 'Operation failed';

  @override
  String get messagingCancel => 'Cancel';

  @override
  String get messagingConfirm => 'Confirm';

  @override
  String get messagingEditMessage => 'Edit message';

  @override
  String get messagingSave => 'Save';

  @override
  String get messagingReportMessage => 'Report message';

  @override
  String get messagingHarassment => 'Harassment';

  @override
  String get messagingSpam => 'Spam';

  @override
  String get messagingInappropriateContent => 'Inappropriate content';

  @override
  String get messagingThreat => 'Threat';

  @override
  String get messagingOther => 'Other';

  @override
  String get messagingDescription => 'Description';

  @override
  String get messagingReport => 'Report';

  @override
  String get messagingDeleteEveryoneQuestion => 'Delete for everyone?';

  @override
  String get messagingDeleteEveryoneDescription =>
      'This message will be removed for both users.';

  @override
  String get messagingDeleteSelfQuestion => 'Delete for me?';

  @override
  String get messagingDeleteSelfDescription =>
      'This message will be hidden from your conversation.';

  @override
  String get messagingReportSubmitted => 'Report submitted';

  @override
  String get messagingClearQuestion => 'Clear conversation?';

  @override
  String get messagingClearDescription =>
      'Your current message history will be hidden.';

  @override
  String get messagingRefresh => 'Refresh';

  @override
  String get messagingMute => 'Mute';

  @override
  String get messagingUnmute => 'Unmute';

  @override
  String get messagingClearConversation => 'Clear conversation';

  @override
  String get messagingConversationLoadFailed =>
      'Could not load conversation. Retry';

  @override
  String get messagingApprovalRequired =>
      'Your first message may require approval.';

  @override
  String get messagingDiscardQuestion => 'Discard pending message?';

  @override
  String get messagingDiscardDescription =>
      'This stops retrying the message. It may already have reached the server.';

  @override
  String get messagingMessagesLoadFailed => 'Could not load messages. Retry';

  @override
  String get messagingLoadOlder => 'Load older messages';

  @override
  String get messagingNoMessagesYet => 'No messages yet';

  @override
  String get messagingRestorePending => 'Restore pending messages';

  @override
  String get messagingSessionChanged => 'Session changed';

  @override
  String get messagingRequests => 'Message requests';

  @override
  String get messagingNoConversations => 'No conversations yet';

  @override
  String get messagingConversation => 'Conversation';

  @override
  String get messagingLoading => 'Loading...';

  @override
  String get messagingLoadMore => 'Load more';

  @override
  String get messagingIncoming => 'Incoming';

  @override
  String get messagingOutgoing => 'Outgoing';

  @override
  String get messagingRequestsLoadFailed => 'Could not load requests. Retry';

  @override
  String get messagingNoRequests => 'No message requests';

  @override
  String get messagingAccept => 'Accept';

  @override
  String get messagingReject => 'Reject';

  @override
  String get messagingCancelRequest => 'Cancel request';

  @override
  String get messagingUnavailableUser => 'Unavailable user';

  @override
  String get messagingNoMessages => 'No messages';

  @override
  String get messagingMessageDeleted => 'Message deleted';

  @override
  String get messagingSystemMessage => 'System message';

  @override
  String get messagingDeleteEveryone => 'Delete for everyone';

  @override
  String get messagingDeleteSelf => 'Delete for me';

  @override
  String get messagingEdited => 'Edited';

  @override
  String get messagingWriteMessage => 'Write a message';

  @override
  String get messagingSend => 'Send';

  @override
  String get messagingSending => 'Sending...';

  @override
  String get messagingPendingDelivery => 'Pending delivery';

  @override
  String get messagingRetry => 'Retry';

  @override
  String get messagingDiscard => 'Discard';

  @override
  String get messagingTyping => 'Typing...';

  @override
  String get navigationMore => 'More';

  @override
  String get battleTitle => 'Battle';

  @override
  String get battleWhiteToMove => 'White to move';

  @override
  String get battleBlackToMove => 'Black to move';

  @override
  String get battleStatistics => 'Battle statistics';

  @override
  String get battleChallenge => 'Challenge your opponent';

  @override
  String get battleChallengeDescription =>
      'Score more points than your opponent before time runs out.';

  @override
  String get battleThreeMinutes => '3 minutes';

  @override
  String get battleFiveMinutes => '5 minutes';

  @override
  String get battleFindOpponent => 'Find opponent';

  @override
  String get battleInvitations => 'Battle invitations';

  @override
  String get battleRankedGames => 'Ranked matches';

  @override
  String get battleRankedSection => 'Ranked matches';

  @override
  String get battleWins => 'Wins';

  @override
  String get battleLosses => 'Losses';

  @override
  String get battleDraws => 'Draws';

  @override
  String get battleFriendlyGames => 'Friendly matches';

  @override
  String get battleRankedFriendlyGames => 'Ranked friendly matches';

  @override
  String get battleWinStreak => 'Win streak';

  @override
  String get battleBestStreak => 'Best streak';

  @override
  String get battleStreaksSection => 'Streaks and friendly matches';

  @override
  String get battlePuzzlePerformance => 'Puzzle performance';

  @override
  String get battleSolvedPuzzles => 'Solved puzzles';

  @override
  String get battleSkippedPuzzles => 'Skipped puzzles';

  @override
  String get battleWrongMoves => 'Wrong moves';

  @override
  String get battleCorrectMoves => 'Correct moves';

  @override
  String get battleHistory => 'Match history';

  @override
  String get battleAllMatches => 'All matches';

  @override
  String get battleClearFilter => 'Clear filter';

  @override
  String get battleNoMatches => 'No matches found.';

  @override
  String get battleLoadMore => 'Show more';

  @override
  String get battleCompleted => 'Match completed';

  @override
  String get battleYou => 'You';

  @override
  String get battleOpponent => 'Opponent';

  @override
  String get battleSolved => 'Solved';

  @override
  String get battleWrong => 'Wrong';

  @override
  String get battleSkipped => 'Skipped';

  @override
  String get battlePeakRating => 'Peak Elo';

  @override
  String get battleWinRate => 'Win rate';

  @override
  String get battleRatingChange => 'Rating change';

  @override
  String get battleCurrentRating => 'Current rating';

  @override
  String get battleRatingPending => 'Finalizing rating...';
}
