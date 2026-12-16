// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for German (`de`).
class AppLocalizationsDe extends AppLocalizations {
  AppLocalizationsDe([String locale = 'de']) : super(locale);

  @override
  String get playingWhite => 'Du spielst Weiß';

  @override
  String get playingBlack => 'Du spielst Schwarz';

  @override
  String get checkingMove => 'Aktion wird geprüft…';

  @override
  String get appName => 'Checkrix';

  @override
  String get language => 'Sprache';

  @override
  String get selectLanguage => 'Sprache auswählen';

  @override
  String get cancel => 'Abbrechen';

  @override
  String get confirm => 'Bestätigen';

  @override
  String get save => 'Speichern';

  @override
  String get close => 'Schließen';

  @override
  String get loading => 'Wird geladen...';

  @override
  String get retry => 'Erneut versuchen';

  @override
  String get home => 'Startseite';

  @override
  String get puzzle => 'Schachrätsel';

  @override
  String get leaderboard => 'Rangliste';

  @override
  String get profile => 'Profil';

  @override
  String get settings => 'Einstellungen';

  @override
  String get systemLanguage => 'Systemsprache';

  @override
  String get systemLanguageDescription => 'Gerätesprache verwenden';

  @override
  String get languageChangeFailed => 'Sprache konnte nicht geändert werden.';

  @override
  String get appSlogan => 'Checkrix - Denke. Löse. Meistere.';

  @override
  String get refreshStatistics => 'Statistiken aktualisieren';

  @override
  String get yourStatistics => 'Deine Statistiken';

  @override
  String get statisticsSubtitle => 'Dein Fortschritt im Schach';

  @override
  String get homeWelcome => 'Willkommen in der Schachwelt!';

  @override
  String get homeWelcomeDescription =>
      'Verbessere dich heute. Jeder Zug macht dich zu einem besseren Spieler.';

  @override
  String get dailyPuzzle => 'Tagesrätsel';

  @override
  String get findYourMove => 'Finde deinen Zug!';

  @override
  String get dailyPuzzleDescription =>
      'Löse das heutige Schachrätsel und sammle Punkte.';

  @override
  String get startPuzzle => 'Rätsel starten';

  @override
  String get totalScore => 'Gesamtpunkte';

  @override
  String get solvedPuzzles => 'Gelöst';

  @override
  String get profileProgressLoading => 'Dein Fortschritt wird geladen...';

  @override
  String get profileProgressError =>
      'Spielerfortschritt konnte nicht geladen werden';

  @override
  String get profileNotLoaded => 'Profildaten wurden noch nicht geladen.';

  @override
  String levelNumber(int level) {
    return 'Level $level';
  }

  @override
  String get totalExperience => 'Gesamterfahrung';

  @override
  String nextLevelProgress(int level) {
    return 'Fortschritt zu Level $level';
  }

  @override
  String streakDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Tage',
      one: '1 Tag',
    );
    return '$_temp0';
  }

  @override
  String get currentStreak => 'Aktuelle Serie';

  @override
  String get bestStreak => 'Beste Serie';

  @override
  String get profileProgressRefreshing =>
      'Spielerfortschritt wird aktualisiert...';

  @override
  String get scoreRankRefreshing => 'Punkte und Rang werden aktualisiert...';

  @override
  String get scoreRankRefreshFailed =>
      'Punkte und Rang konnten nicht aktualisiert werden';

  @override
  String get scoreRankLoading => 'Punkte und Rang werden geladen...';

  @override
  String get scoreRankLoadFailed =>
      'Punkte und Rang konnten nicht geladen werden';

  @override
  String get informationLoadFailed =>
      'Informationen konnten nicht geladen werden.';

  @override
  String get yourRankLoading => 'Dein Rang wird geladen...';

  @override
  String yourGlobalRank(int rank) {
    return 'Dein globaler Rang: #$rank';
  }

  @override
  String get rankLoadFailed =>
      'Ranginformationen konnten nicht geladen werden.';

  @override
  String get rankNotLoaded => 'Ranginformationen wurden noch nicht geladen.';

  @override
  String get noRankYet => 'Du hast noch keinen Rang.';

  @override
  String get competeWithPlayers => 'Miss dich mit anderen Spielern!';

  @override
  String get dailyTip => 'Tipp des Tages';

  @override
  String get dailyTipDescription =>
      'Prüfe vor jedem Zug die Drohungen deines Gegners und die Sicherheit deiner Figuren.';

  @override
  String get bonusPuzzle => 'Bonusrätsel';

  @override
  String get wrongMoveWarning => 'Falscher Zug!';

  @override
  String get wrongMove => 'Falscher Zug';

  @override
  String get wrongMoveRetry => 'Falscher Zug. Versuch es erneut!';

  @override
  String get correctMove => 'Richtiger Zug!';

  @override
  String get correctMoveYourTurn => 'Richtiger Zug! Du bist dran.';

  @override
  String get yourTurnFindMove => 'Du bist dran! Finde den richtigen Zug.';

  @override
  String get greatMove => 'Großartiger Zug!';

  @override
  String get hint => 'Hinweis';

  @override
  String get getHint => 'Hinweis erhalten';

  @override
  String get hintUsed => 'Hinweis verwendet';

  @override
  String get hintUsage => 'Hinweisnutzung';

  @override
  String get hintStartSquare => 'Startfeld des richtigen Zuges:';

  @override
  String get refreshBoard => 'Brett aktualisieren';

  @override
  String get refreshPuzzle => 'Rätsel aktualisieren';

  @override
  String get returnToDailyPuzzle => 'Zum Tagesrätsel';

  @override
  String get goBack => 'Zurück';

  @override
  String get solveAgain => 'Erneut lösen';

  @override
  String get time => 'Zeit';

  @override
  String get remainingTime => 'Verbleibende Zeit';

  @override
  String get solutionTime => 'Lösungszeit';

  @override
  String get completed => 'Abgeschlossen';

  @override
  String get used => 'Verwendet';

  @override
  String get notUsed => 'Nicht verwendet';

  @override
  String get puzzleStatus => 'Rätselstatus';

  @override
  String get attemptStatistics => 'Versuchsstatistik';

  @override
  String get difficultyEasy => 'Einfach';

  @override
  String get difficultyMedium => 'Mittel';

  @override
  String get difficultyHard => 'Schwer';

  @override
  String get puzzleLoading => 'Rätsel wird geladen...';

  @override
  String get puzzleLoadFailed => 'Rätsel konnte nicht geladen werden';

  @override
  String get puzzleNotFound => 'Rätsel nicht gefunden.';

  @override
  String get puzzleBoardFailed =>
      'Das Rätselbrett konnte nicht erstellt werden.';

  @override
  String get puzzleCompleted => 'Rätsel abgeschlossen!';

  @override
  String get bonusPuzzleCompleted => 'Bonusrätsel abgeschlossen!';

  @override
  String get operationFailed => 'Vorgang fehlgeschlagen';

  @override
  String get starting => 'Wird gestartet...';

  @override
  String puzzleNumber(int id) {
    return 'Rätsel #$id';
  }

  @override
  String hintMovePiece(String square) {
    return 'Hinweis: Ziehe die Figur auf $square.';
  }

  @override
  String secondsShort(int seconds) {
    return '$seconds Sek.';
  }

  @override
  String serverRemainingTime(int seconds) {
    return 'Verbleibende Serverzeit: $seconds Sekunden';
  }

  @override
  String bonusScoreValue(int score) {
    return 'Bonuspunkte: $score';
  }

  @override
  String get bonusPreparing => 'Bonusrätsel wird vorbereitet...';

  @override
  String get puzzlePreviouslyCompleted =>
      'Du hast dieses Rätsel bereits abgeschlossen.';

  @override
  String get puzzleReady =>
      'Du kannst das Rätsel starten, wenn du bereit bist.';

  @override
  String get puzzleSessionStarting => 'Rätselsitzung wird gestartet...';

  @override
  String get sessionAlreadyCompleted =>
      'Diese Sitzung wurde bereits abgeschlossen.';

  @override
  String get puzzleStartFailed => 'Das Rätsel konnte nicht gestartet werden.';

  @override
  String get waitForOpponent =>
      'Warte, bis der gegnerische Zug abgeschlossen ist.';

  @override
  String get moveSendFailed => 'Der Zug konnte nicht gesendet werden.';

  @override
  String get moveSendRetry =>
      'Der Zug konnte nicht gesendet werden. Du kannst es erneut versuchen.';

  @override
  String get replayCompleted => 'Du hast das Rätsel erneut erfolgreich gelöst!';

  @override
  String get puzzleSolvedCongratulations =>
      'Glückwunsch! Du hast das Rätsel gelöst.';

  @override
  String get sessionContinues =>
      'Die Sitzung ist auf dem Server weiterhin aktiv. Du kannst weitere Züge senden.';

  @override
  String get bonusReady =>
      'Du kannst das Bonusrätsel starten, wenn du bereit bist.';

  @override
  String get bonusResumed => 'Dein Bonusversuch wird fortgesetzt.';

  @override
  String get bonusStarting => 'Bonusrätsel wird gestartet...';

  @override
  String get bonusTimerStarted =>
      'Deine 5 Minuten haben begonnen! Finde den richtigen Zug.';

  @override
  String get bonusStartFailed =>
      'Das Bonusrätsel konnte nicht gestartet werden.';

  @override
  String get bonusExpirationChecking =>
      'Die Zeit ist abgelaufen! Bonusstatus wird geprüft.';

  @override
  String get bonusExpirationUnconfirmed =>
      'Die Zeit ist abgelaufen. Der Serverstatus konnte noch nicht bestätigt werden.';

  @override
  String get bonusTimeExpired => 'Die Bonuszeit ist abgelaufen.';

  @override
  String get bonusStatusChecked => 'Bonusstatus wurde auf dem Server geprüft.';

  @override
  String get bonusAlreadyCompleted =>
      'Das Bonusrätsel wurde bereits abgeschlossen.';

  @override
  String get bonusResultSaving => 'Bonusergebnis wird gespeichert...';

  @override
  String get bonusScoreSaved =>
      'Glückwunsch! Deine Bonuspunkte wurden gespeichert.';

  @override
  String get bonusResultSaveFailed =>
      'Das Bonusrätsel wurde gelöst, aber das Ergebnis konnte nicht gespeichert werden.';

  @override
  String get bonusScreenExited => 'Du hast den Bonusbildschirm verlassen.';

  @override
  String get puzzleWaiting => 'Das Rätsel wartet auf dich!';

  @override
  String get dailyPuzzleAlreadySolvedDescription =>
      'Du hast das Tagesrätsel abgeschlossen. Du kannst es erneut lösen oder deine Bonuschance nutzen.';

  @override
  String get puzzleStartDescription =>
      'Starte, wenn du bereit bist. Die Zeit beginnt, sobald du die Taste drückst.';

  @override
  String get solutionScore => 'Deine Lösungspunktzahl';

  @override
  String get serverCalculatesScore =>
      'Der Server berechnet deine Punkte nach Abschluss des Rätsels.';

  @override
  String get maximumScoreTip =>
      'Löse schnell und fehlerfrei für die höchste Punktzahl!';

  @override
  String get replayCongratulations => 'Erneut Glückwunsch!';

  @override
  String get greatJob => 'Gut gemacht!';

  @override
  String get replayResultDescription =>
      'Diese Sitzung wurde separat bewertet. Deine erste Tagespunktzahl und dein Ranglisteneintrag bleiben erhalten.';

  @override
  String get dailyPuzzleSuccessDescription =>
      'Du hast das Tagesrätsel erfolgreich abgeschlossen.';

  @override
  String get sessionScore => 'Punktzahl dieser Sitzung';

  @override
  String get sessionScoreDescription =>
      'Die anhand von Zeit, Fehlern und Hinweisen berechnete Punktzahl dieses Versuchs.';

  @override
  String get acceptedDailyScore =>
      'Deine in der Rangliste gespeicherte Tagespunktzahl';

  @override
  String get scoreUnavailable => 'Punktzahl nicht verfügbar';

  @override
  String get replayScorePreserved =>
      'Deine erste Tagespunktzahl bleibt erhalten; dieser erneute Versuch hat die Rangliste nicht verändert.';

  @override
  String get firstDailyScoreDescription =>
      'Dies ist deine erste in der Rangliste gespeicherte Tagespunktzahl.';

  @override
  String get bonusLoadFailed => 'Das Bonusrätsel konnte nicht geladen werden.';

  @override
  String get bonusTimeDescription =>
      'Du hast 300 Sekunden, um Extrapunkte zu sammeln.';

  @override
  String get bonusWaiting => 'Dein Bonusrätsel wartet auf dich!';

  @override
  String get bonusStartDescription =>
      'Löse das Bonusrätsel, um Extrapunkte zu sammeln. Deine fünf Minuten beginnen erst, wenn du auf Start drückst.';

  @override
  String get startBonusPuzzle => 'Bonusrätsel starten';

  @override
  String get bonusExpiredTitle => 'Bonuszeit abgelaufen';

  @override
  String get bonusCompletedTitle => 'Bonus abgeschlossen!';

  @override
  String get bonusExpiredDescription =>
      'Du hast das Bonusrätsel nicht innerhalb von fünf Minuten abgeschlossen.';

  @override
  String get bonusSuccessDescription =>
      'Du hast das Bonusrätsel erfolgreich gelöst.';

  @override
  String get yourBonusScore => 'Deine Bonuspunkte';

  @override
  String get bonusNoScore => 'Bei diesem Versuch hast du keine Punkte erzielt.';

  @override
  String get bonusScoreRecorded =>
      'Deine Punktzahl wurde auf dem Server gespeichert.';

  @override
  String get continueBonusPuzzle => 'Bonusrätsel fortsetzen';

  @override
  String get solveBonusPuzzle => 'Bonusrätsel lösen';

  @override
  String get todayBonusExpired => 'Deine heutige Bonuszeit ist abgelaufen.';

  @override
  String get todayBonusCompleted =>
      'Du hast das heutige Bonusrätsel abgeschlossen.';

  @override
  String get bonusActiveDescription =>
      'Dein Bonusversuch wurde gestartet. Die Zeit läuft weiter. Ein gestarteter Versuch kann nicht neu gestartet werden.';

  @override
  String get bonusEarnedDescription =>
      'Durch deine fehlerfreie Lösung hast du ein fünfminütiges Bonusrätsel verdient. Du kannst es starten, sobald du bereit bist.';

  @override
  String get bonusPuzzleResult => 'Ergebnis des Bonusrätsels';

  @override
  String get bonusAttemptStarted => 'Bonusversuch gestartet';

  @override
  String get bonusPuzzleEarned => 'Du hast ein Bonusrätsel verdient!';

  @override
  String get openBonusPuzzle => 'Bonusrätsel öffnen';

  @override
  String get countryPreferenceUpdateFailed =>
      'Länderauswahl konnte nicht aktualisiert werden.';

  @override
  String get player => 'Spieler';

  @override
  String get noRankingData => 'Noch keine Ranglistendaten vorhanden.';

  @override
  String get topPlayers => 'Beste Spieler';

  @override
  String get topPlayersDescription => 'Spieler mit den höchsten Punktzahlen';

  @override
  String get global => 'Global';

  @override
  String get selectCountry => 'Land auswählen';

  @override
  String get periodDaily => 'Täglich';

  @override
  String get periodWeekly => 'Wöchentlich';

  @override
  String get periodMonthly => 'Monatlich';

  @override
  String get periodAllTime => 'Gesamt';

  @override
  String get youBadge => 'DU';

  @override
  String get otherRankings => 'Weitere Platzierungen';

  @override
  String get yourRanking => 'DEIN RANG';

  @override
  String get leaderboardLoadFailed => 'Rangliste konnte nicht geladen werden.';

  @override
  String get searchCountry => 'Land suchen';

  @override
  String puzzleCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Rätsel',
      one: '1 Rätsel',
    );
    return '$_temp0';
  }

  @override
  String playerSolvedPuzzleCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Rätsel gelöst',
      one: '1 Rätsel gelöst',
    );
    return '$_temp0';
  }

  @override
  String yourSolvedPuzzleCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Du hast $count Rätsel gelöst',
      one: 'Du hast 1 Rätsel gelöst',
    );
    return '$_temp0';
  }

  @override
  String pointsValue(int points) {
    String _temp0 = intl.Intl.pluralLogic(
      points,
      locale: localeName,
      other: '$points Punkte',
      one: '1 Punkt',
    );
    return '$_temp0';
  }

  @override
  String get noCountriesFound => 'Keine Länder gefunden.';

  @override
  String get clearSearch => 'Suche löschen';

  @override
  String get login => 'Anmelden';

  @override
  String get register => 'Registrieren';

  @override
  String get loginSuccess => 'Anmeldung erfolgreich. Willkommen!';

  @override
  String get loginFailed => 'Anmeldung fehlgeschlagen.';

  @override
  String get googleLoginSuccess => 'Google-Anmeldung erfolgreich. Willkommen!';

  @override
  String get googleLoginFailed => 'Google-Anmeldung fehlgeschlagen.';

  @override
  String get serverConnectionFailed =>
      'Verbindung zum Server fehlgeschlagen. Bitte versuche es erneut.';

  @override
  String get googleAccountLinkRequired =>
      'Für diese E-Mail-Adresse existiert bereits ein Konto. Melde dich zuerst mit deiner E-Mail-Adresse und deinem Passwort an.';

  @override
  String get googleLoginRetry =>
      'Bei der Google-Anmeldung ist ein Fehler aufgetreten. Bitte versuche es erneut.';

  @override
  String get welcomeBack => 'Willkommen zurück!';

  @override
  String get loginDescription =>
      'Melde dich an und setze deine Schachreise fort.';

  @override
  String get email => 'E-Mail';

  @override
  String get emailRequired => 'Gib deine E-Mail-Adresse ein.';

  @override
  String get invalidEmail => 'Gib eine gültige E-Mail-Adresse ein.';

  @override
  String get password => 'Passwort';

  @override
  String get passwordRequired => 'Gib dein Passwort ein.';

  @override
  String get forgotPassword => 'Passwort vergessen';

  @override
  String get or => 'oder';

  @override
  String get signInWithGoogle => 'Mit Google anmelden';

  @override
  String get noAccountYet => 'Noch kein Konto?';

  @override
  String get registrationSuccess =>
      'Dein Konto wurde erstellt. Nach der Anmeldung kannst du deine E-Mail-Adresse im Profil bestätigen.';

  @override
  String get registrationFailed => 'Registrierung fehlgeschlagen.';

  @override
  String get createAccount => 'Konto erstellen';

  @override
  String get joinUs => 'Mach mit!';

  @override
  String get registrationDescription =>
      'Erstelle dein Konto und setze deine Schachreise mit deinem eigenen Profil fort.';

  @override
  String get username => 'Benutzername';

  @override
  String get usernameRequired => 'Gib einen Benutzernamen ein.';

  @override
  String get usernameLength => 'Der Benutzername muss 3–50 Zeichen lang sein.';

  @override
  String get firstName => 'Vorname';

  @override
  String get lastName => 'Nachname';

  @override
  String get firstNameRequired => 'Gib deinen Vornamen ein.';

  @override
  String get lastNameRequired => 'Gib deinen Nachnamen ein.';

  @override
  String get firstNameLength =>
      'Der Vorname darf höchstens 50 Zeichen lang sein.';

  @override
  String get lastNameLength =>
      'Der Nachname darf höchstens 50 Zeichen lang sein.';

  @override
  String get passwordLength => 'Das Passwort muss 8–128 Zeichen lang sein.';

  @override
  String get confirmPassword => 'Passwort bestätigen';

  @override
  String get confirmPasswordRequired => 'Gib dein Passwort erneut ein.';

  @override
  String get passwordsDoNotMatch => 'Die Passwörter stimmen nicht überein.';

  @override
  String get guestProgressSeparate =>
      'Dein neues Konto beginnt bei null. Dein Spielverlauf und deine Punkte als Gast bleiben getrennt.';

  @override
  String get sessionChangedReturnToProfile =>
      'Deine Sitzung hat sich geändert. Kehre bitte zu deinem Profil zurück.';

  @override
  String get verificationCodeRequired =>
      'Gib den 6-stelligen Bestätigungscode ein.';

  @override
  String get verificationCodeRequestReceived =>
      'Codeanfrage erhalten. Prüfe deinen Posteingang und Spamordner.';

  @override
  String get operationFailedRetry =>
      'Vorgang fehlgeschlagen. Bitte versuche es erneut.';

  @override
  String get operationNotCompleted =>
      'Der Vorgang konnte nicht abgeschlossen werden. Bitte versuche es erneut.';

  @override
  String get emailVerification => 'E-Mail-Bestätigung';

  @override
  String get verifyEmailAddress => 'Bestätige deine E-Mail-Adresse';

  @override
  String get emailVerificationDescription =>
      'Gib den 6-stelligen Bestätigungscode ein, der an deine E-Mail-Adresse gesendet wurde.';

  @override
  String get verificationCodeValidity =>
      'Der Bestätigungscode ist 15 Minuten gültig.';

  @override
  String get verificationCode => 'Bestätigungscode';

  @override
  String get verifyEmail => 'E-Mail bestätigen';

  @override
  String get resendCode => 'Code erneut senden';

  @override
  String get later => 'Später';

  @override
  String get requestSendFailed => 'Die Anfrage konnte nicht gesendet werden.';

  @override
  String get passwordResetCodeSent =>
      'Falls das Konto existiert, wurde ein Rücksetzcode per E-Mail gesendet.';

  @override
  String get passwordResetSuccess =>
      'Dein Passwort wurde aktualisiert. Du kannst dich jetzt anmelden.';

  @override
  String get passwordResetFailed =>
      'Das Passwort konnte nicht zurückgesetzt werden.';

  @override
  String get emailSixDigitCode => '6-stelliger Code aus deiner E-Mail';

  @override
  String get newPassword => 'Neues Passwort';

  @override
  String get pleaseWait => 'Bitte warten...';

  @override
  String get updatePassword => 'Passwort aktualisieren';

  @override
  String get sendPasswordResetCode => 'Rücksetzcode senden';

  @override
  String get changePassword => 'Passwort ändern';

  @override
  String get setPassword => 'Passwort festlegen';

  @override
  String get currentPasswordRequired => 'Gib dein aktuelles Passwort ein.';

  @override
  String get newPasswordLength =>
      'Das neue Passwort muss 8–128 Zeichen lang sein.';

  @override
  String get newPasswordsDoNotMatch =>
      'Die neuen Passwörter stimmen nicht überein.';

  @override
  String get newPasswordMustDiffer =>
      'Dein neues Passwort darf nicht mit deinem aktuellen Passwort übereinstimmen.';

  @override
  String get passwordOperationFailed =>
      'Der Passwortvorgang konnte nicht abgeschlossen werden.';

  @override
  String get passwordChangedSignInAgain =>
      'Dein Passwort wurde geändert. Melde dich bitte erneut an.';

  @override
  String get passwordSetSuccess =>
      'Dein Passwort wurde erfolgreich festgelegt.';

  @override
  String get passwordOperationError =>
      'Beim Passwortvorgang ist ein Fehler aufgetreten.';

  @override
  String get invalidPasswordOrSession =>
      'Dein aktuelles Passwort ist falsch oder deine Sitzung ist ungültig.';

  @override
  String get invalidSubmittedData =>
      'Die übermittelten Angaben sind ungültig. Bitte überprüfe sie.';

  @override
  String get serverUnreachable =>
      'Der Server ist nicht erreichbar. Bitte versuche es erneut.';

  @override
  String get invalidCurrentPassword => 'Dein aktuelles Passwort ist falsch.';

  @override
  String get passwordAlreadySet =>
      'Für dein Konto wurde bereits ein Passwort festgelegt.';

  @override
  String get passwordNotSet =>
      'Für dein Konto wurde noch kein Passwort festgelegt.';

  @override
  String get userNotFound => 'Benutzerkonto nicht gefunden.';

  @override
  String get invalidSessionSignInAgain =>
      'Deine Sitzung ist ungültig. Melde dich erneut an.';

  @override
  String get changePasswordDescription =>
      'Bestätige zur Sicherheit deines Kontos zuerst dein aktuelles Passwort.';

  @override
  String get setPasswordDescription =>
      'Erstelle ein Passwort, damit du dich auch mit deiner E-Mail-Adresse und deinem Passwort anmelden kannst.';

  @override
  String get currentPassword => 'Aktuelles Passwort';

  @override
  String get confirmNewPassword => 'Neues Passwort bestätigen';

  @override
  String get passwordLengthDescription =>
      'Dein Passwort muss mindestens 8 und darf höchstens 128 Zeichen lang sein.';

  @override
  String get profileLoadError =>
      'Beim Laden deines Profils ist ein Fehler aufgetreten.';

  @override
  String get linkGoogleAccount => 'Google-Konto verknüpfen';

  @override
  String get continueAction => 'Weiter';

  @override
  String get googleAccountLinked => 'Google-Konto wurde verknüpft.';

  @override
  String get googleAccountLinkFailed =>
      'Google-Konto konnte nicht verknüpft werden.';

  @override
  String get chessPlayer => 'Schachspieler';

  @override
  String get logout => 'Abmelden';

  @override
  String get logoutConfirmation =>
      'Möchtest du dich wirklich abmelden? Deine Gastidentität bleibt auf diesem Gerät erhalten.';

  @override
  String get deleteAccountConfirmation => 'Konto löschen?';

  @override
  String get deleteAccountWarning =>
      'Dein Konto und dein Fortschritt werden dauerhaft gelöscht.';

  @override
  String get googleReauthenticationRequired =>
      'Du musst dein Google-Konto erneut bestätigen.';

  @override
  String get deleteAccount => 'Konto löschen';

  @override
  String get accountDeletionFailed => 'Konto konnte nicht gelöscht werden.';

  @override
  String get accountDeletionRetry =>
      'Konto konnte nicht gelöscht werden. Bitte versuche es erneut.';

  @override
  String get signedOut => 'Du wurdest abgemeldet.';

  @override
  String get logoutFailed => 'Beim Abmelden ist ein Fehler aufgetreten.';

  @override
  String get sessionRefreshing => 'Sitzung wird aktualisiert...';

  @override
  String get myProfile => 'Mein Profil';

  @override
  String get refresh => 'Aktualisieren';

  @override
  String get profileLoading => 'Profil wird geladen...';

  @override
  String get playerInformationPreparing =>
      'Deine Spielerinformationen werden vorbereitet.';

  @override
  String get statistics => 'Statistiken';

  @override
  String get playerInformation => 'Spielerinformationen';

  @override
  String get achievements => 'Erfolge';

  @override
  String get puzzleHistory => 'Aufgabenverlauf';

  @override
  String get refreshProgress => 'Fortschritt aktualisieren';

  @override
  String get registeredPlayer => 'Registrierter Spieler';

  @override
  String get guestPlayer => 'Gastspieler';

  @override
  String get usingGuestAccount => 'Du verwendest ein Gastkonto.';

  @override
  String get guestAccountDescription =>
      'Erstelle ein Konto, um deine Punkte dauerhaft zu speichern und von verschiedenen Geräten darauf zuzugreifen.';

  @override
  String get emailVerified => 'E-Mail bestätigt';

  @override
  String get emailNotVerified => 'E-Mail nicht bestätigt';

  @override
  String get emailVerifiedDescription =>
      'Deine E-Mail-Adresse wurde bestätigt.';

  @override
  String get emailNotVerifiedDescription =>
      'Bestätige deine E-Mail-Adresse, um die Kontosicherheit zu erhöhen.';

  @override
  String get accountActive => 'Dein Konto ist aktiv';

  @override
  String get loggingOut => 'Abmeldung läuft...';

  @override
  String get globalRanking => 'Globale Rangliste';

  @override
  String get notYetAvailable => 'Noch nicht verfügbar';

  @override
  String get profileStatisticsPending =>
      'Statistiken werden angezeigt, sobald deine Profilinformationen geladen sind.';

  @override
  String get notLoadedYet => 'Noch nicht geladen';

  @override
  String get noScoreRecordYet => 'Noch keine Punkte erfasst';

  @override
  String get activePlayer => 'Aktiver Spieler';

  @override
  String get notSetYet => 'Noch nicht festgelegt';

  @override
  String get changeAccountCountry => 'Kontoland ändern';

  @override
  String get countryChangeDescription =>
      'Deine bisherigen Punkte bleiben deinem früheren Land zugeordnet. Neue Aufgaben werden dem ausgewählten Land zugeordnet.';

  @override
  String get accountCountryUpdated => 'Kontoland aktualisiert.';

  @override
  String get accountCountryUpdateFailed =>
      'Kontoland konnte nicht aktualisiert werden.';

  @override
  String get accountCountryUpdateRetry =>
      'Kontoland konnte nicht aktualisiert werden. Bitte versuche es erneut.';

  @override
  String get playerIdentity => 'Spieleridentität';

  @override
  String get accountCountry => 'Kontoland';

  @override
  String get rankingPeriod => 'Ranglistenzeitraum';

  @override
  String get playerStatus => 'Spielerstatus';

  @override
  String get profileScoreUpdateDescription =>
      'Deine Punkte und dein Rang werden nach dem Lösen von Aufgaben vom Server aktualisiert.';

  @override
  String get profileLoadFailed => 'Profil konnte nicht geladen werden';

  @override
  String get profileInformationUnavailable =>
      'Profilinformationen konnten nicht abgerufen werden.';

  @override
  String get informationLoading => 'Informationen werden geladen...';

  @override
  String get informationRefreshing => 'Informationen werden aktualisiert...';

  @override
  String get informationRefreshFailed =>
      'Informationen konnten nicht aktualisiert werden';

  @override
  String get cachedDataDescription =>
      'Die zuletzt abgerufenen Informationen werden angezeigt.';

  @override
  String get retrying => 'Erneuter Versuch...';

  @override
  String accountIdentity(String id) {
    return 'Konto #$id';
  }

  @override
  String get playerRank => 'Spielerrang';

  @override
  String get totalXp => 'Gesamt-XP';

  @override
  String get levelProgress => 'Levelfortschritt';

  @override
  String get rankBronze => 'Bronze';

  @override
  String get rankSilver => 'Silber';

  @override
  String get rankGold => 'Gold';

  @override
  String get rankPlatinum => 'Platin';

  @override
  String get rankDiamond => 'Diamant';

  @override
  String get rankMaster => 'Meister';

  @override
  String get rankGrandmaster => 'Großmeister';

  @override
  String get rankLegend => 'Legende';

  @override
  String get generalPerformance => 'Gesamtleistung';

  @override
  String get puzzleStatistics => 'Aufgabenstatistik';

  @override
  String get totalSolvedPuzzles => 'Insgesamt gelöste Aufgaben';

  @override
  String get puzzleDistribution => 'Aufgabenverteilung';

  @override
  String get solutionQuality => 'Lösungsqualität';

  @override
  String get perfectSolution => 'Perfekte Lösung';

  @override
  String get noWrongSolution => 'Fehlerfreie Lösung';

  @override
  String get noHintSolution => 'Lösung ohne Hinweise';

  @override
  String get hardPuzzleSolution => 'Gelöste schwierige Aufgabe';

  @override
  String get solutionQualityDescription =>
      'Eine Aufgabe kann mehreren Kategorien der Lösungsqualität angehören.';

  @override
  String get solutionPerformance => 'Lösungsleistung';

  @override
  String get averageSolutionTime => 'Durchschnittliche Lösungszeit';

  @override
  String get averageWrongMoves => 'Durchschnittliche Fehlzüge';

  @override
  String get emptyPerformanceDescription =>
      'Deine Leistungsstatistiken erscheinen hier, sobald du deine erste Aufgabe gelöst hast.';

  @override
  String percentageValue(int percentage) {
    return '$percentage Prozent';
  }

  @override
  String dailyPercentage(String percentage) {
    return 'Täglich $percentage';
  }

  @override
  String bonusPercentage(String percentage) {
    return 'Bonus $percentage';
  }

  @override
  String get achievementFirstSolveTitle => 'Erster Schritt';

  @override
  String get achievementFirstSolveDescription => 'Löse dein erstes Rätsel.';

  @override
  String get achievementDaily10Title => 'Gute Gewohnheit';

  @override
  String get achievementDaily10Description => 'Löse 10 Tagesrätsel.';

  @override
  String get achievementDaily50Title => 'Regelmäßiger Spieler';

  @override
  String get achievementDaily50Description => 'Löse 50 Tagesrätsel.';

  @override
  String get achievementDaily100Title => 'Hundertster Sieg';

  @override
  String get achievementDaily100Description => 'Löse 100 Tagesrätsel.';

  @override
  String get achievementDaily365Title => 'Ein Jahr am Brett';

  @override
  String get achievementDaily365Description => 'Löse 365 Tagesrätsel.';

  @override
  String get achievementStreak3Title => 'Drei-Tage-Serie';

  @override
  String get achievementStreak3Description =>
      'Erreiche eine Serie von 3 Tagen.';

  @override
  String get achievementStreak7Title => 'Wochenserie';

  @override
  String get achievementStreak7Description =>
      'Erreiche eine Serie von 7 Tagen.';

  @override
  String get achievementStreak30Title => 'Monatsserie';

  @override
  String get achievementStreak30Description =>
      'Erreiche eine Serie von 30 Tagen.';

  @override
  String get achievementStreak100Title => 'Eiserne Disziplin';

  @override
  String get achievementStreak100Description =>
      'Erreiche eine Serie von 100 Tagen.';

  @override
  String get achievementBonus1Title => 'Extrarunde';

  @override
  String get achievementBonus1Description => 'Löse dein erstes Bonusrätsel.';

  @override
  String get achievementBonus10Title => 'Bonusjäger';

  @override
  String get achievementBonus10Description => 'Löse 10 Bonusrätsel.';

  @override
  String get achievementBonus50Title => 'Bonusmeister';

  @override
  String get achievementBonus50Description => 'Löse 50 Bonusrätsel.';

  @override
  String get achievementPerfect1Title => 'Saubere Lösung';

  @override
  String get achievementPerfect1Description =>
      'Löse ein Rätsel ohne Fehler oder Hinweise.';

  @override
  String get achievementPerfect10Title => 'Scharfer Blick';

  @override
  String get achievementPerfect10Description => 'Löse 10 Rätsel perfekt.';

  @override
  String get achievementPerfect50Title => 'Fehlerloser Meister';

  @override
  String get achievementPerfect50Description => 'Löse 50 Rätsel perfekt.';

  @override
  String get achievementSolves25Title => 'Taktikschüler';

  @override
  String get achievementSolves25Description => 'Löse 25 Rätsel.';

  @override
  String get achievementSolves250Title => 'Taktikexperte';

  @override
  String get achievementSolves250Description => 'Löse 250 Rätsel.';

  @override
  String get achievementSolves1000Title => 'Schachmaschine';

  @override
  String get achievementSolves1000Description => 'Löse 1000 Rätsel.';

  @override
  String get achievementXp500Title => 'Erster Meilenstein';

  @override
  String get achievementXp500Description => 'Sammle 500 XP.';

  @override
  String get achievementXp2500Title => 'Erfahrung';

  @override
  String get achievementXp2500Description => 'Sammle 2500 XP.';

  @override
  String get achievementXp10000Title => 'Veteran';

  @override
  String get achievementXp10000Description => 'Sammle 10000 XP.';

  @override
  String get achievementXp50000Title => 'Legende';

  @override
  String get achievementXp50000Description => 'Sammle 50000 XP.';

  @override
  String get achievementHard1Title => 'Schwere Herausforderung';

  @override
  String get achievementHard1Description =>
      'Löse ein Rätsel mit einer Wertungszahl von mindestens 2001.';

  @override
  String get achievementHard10Title => 'Unaufhaltsam';

  @override
  String get achievementHard10Description => 'Löse 10 schwere Rätsel.';

  @override
  String get achievementHard50Title => 'Meistertaktiker';

  @override
  String get achievementHard50Description => 'Löse 50 schwere Rätsel.';

  @override
  String get achievementNoHint25Title => 'Vertraue deinem Instinkt';

  @override
  String get achievementNoHint25Description => 'Löse 25 Rätsel ohne Hinweise.';

  @override
  String get achievementNoWrong25Title => 'Kühler Kopf';

  @override
  String get achievementNoWrong25Description => 'Löse 25 Rätsel ohne Fehler.';

  @override
  String get achievementMixed10Title => 'Allrounder';

  @override
  String get achievementMixed10Description =>
      'Löse 10 Bonus- und 10 Tagesrätsel.';

  @override
  String get achievementStreak14Title => 'Zwei-Wochen-Serie';

  @override
  String get achievementStreak14Description =>
      'Erreiche eine Serie von 14 Tagen.';

  @override
  String get achievementStreak60Title => 'Stammspieler am Brett';

  @override
  String get achievementStreak60Description =>
      'Erreiche eine Serie von 60 Tagen.';

  @override
  String get achievementsLoading => 'Erfolge werden geladen...';

  @override
  String get achievementsNotLoaded => 'Erfolge noch nicht geladen';

  @override
  String get achievementsLoadFailed => 'Erfolge konnten nicht geladen werden';

  @override
  String get achievementsRetryDescription =>
      'Versuche erneut, die Informationen abzurufen.';

  @override
  String get achievementsRefreshing => 'Erfolge werden aktualisiert...';

  @override
  String get achievementsRefreshFailed =>
      'Erfolge konnten nicht aktualisiert werden';

  @override
  String get noAchievementsYet => 'Noch keine Erfolge vorhanden.';

  @override
  String get allAchievementsUnlocked =>
      'Glückwunsch! Du hast alle Erfolge freigeschaltet.';

  @override
  String get achievementCollection => 'Erfolgssammlung';

  @override
  String get unlockedAchievements => 'Freigeschaltete Erfolge';

  @override
  String get totalAchievementProgress => 'Gesamter Erfolgsfortschritt';

  @override
  String get filterAll => 'Alle';

  @override
  String get filterUnlocked => 'Freigeschaltet';

  @override
  String get filterLocked => 'Gesperrt';

  @override
  String get allAchievements => 'Alle Erfolge';

  @override
  String get lockedAchievements => 'Gesperrte Erfolge';

  @override
  String get noAchievementsFound => 'Keine Erfolge gefunden';

  @override
  String get noAchievementsToDisplay =>
      'Es gibt noch keine Erfolge anzuzeigen.';

  @override
  String get noAchievementsUnlockedYet =>
      'Du hast noch keine Erfolge freigeschaltet';

  @override
  String get buildAchievementCollection =>
      'Löse Rätsel und erweitere deine Sammlung!';

  @override
  String get noLockedAchievements => 'Keine gesperrten Erfolge';

  @override
  String get noAchievementsMatchFilter =>
      'Keine Erfolge entsprechen diesem Filter.';

  @override
  String get achievementProgress => 'Erfolgsfortschritt';

  @override
  String get achievementUnlocked => 'Erfolg freigeschaltet';

  @override
  String remainingAchievements(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Erfolge warten darauf, entdeckt zu werden.',
      one: '1 Erfolg wartet darauf, entdeckt zu werden.',
    );
    return '$_temp0';
  }

  @override
  String achievementUnlockedCount(int unlocked, int total) {
    return '$unlocked von $total Erfolgen freigeschaltet';
  }

  @override
  String achievementCompletionPercentage(int percentage) {
    return 'Zu $percentage Prozent abgeschlossen';
  }

  @override
  String achievementCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Erfolge',
      one: '1 Erfolg',
    );
    return '$_temp0';
  }

  @override
  String achievementUnlockedOn(String date) {
    return 'Freigeschaltet: $date';
  }

  @override
  String get streakRewards => 'Serienbelohnungen';

  @override
  String get solutionStreak => 'Lösungsserie';

  @override
  String get keepStreakGoing => 'Setze deine Serie fort!';

  @override
  String get startNewStreak => 'Starte eine neue Serie!';

  @override
  String get statusActive => 'Aktiv';

  @override
  String get statusInactive => 'Inaktiv';

  @override
  String get rewardUnlocked => 'Belohnung erhalten';

  @override
  String get streakRewardsDescription =>
      'Löse tägliche Rätsel an aufeinanderfolgenden Tagen, um deine Serie zu verlängern. Serienbelohnungen können pro Konto nur einmal verdient werden.';

  @override
  String streakTarget(int days) {
    return '$days-Tage-Serie';
  }

  @override
  String streakRemainingDays(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'Noch $days Tage',
      one: 'Noch 1 Tag',
    );
    return '$_temp0';
  }

  @override
  String streakRewardTarget(int days) {
    return 'Belohnung für eine $days-Tage-Serie';
  }

  @override
  String streakRewardProgress(int completed, int target) {
    return '$completed / $target Tage';
  }

  @override
  String get solutionHistory => 'Lösungsverlauf';

  @override
  String get historyLoading => 'Verlauf wird geladen...';

  @override
  String get totalSolutionHistory => 'Gesamter Lösungsverlauf';

  @override
  String get solutionHistoryRefreshing => 'Lösungsverlauf wird aktualisiert...';

  @override
  String get loadedHistoryRecords => 'Geladene Verlaufseinträge';

  @override
  String get nextRecordsLoading => 'Weitere Einträge werden geladen...';

  @override
  String get nextPageLoadFailed => 'Nächste Seite konnte nicht geladen werden';

  @override
  String get solutionHistoryRefreshFailed =>
      'Lösungsverlauf konnte nicht aktualisiert werden';

  @override
  String get loadMore => 'Mehr laden';

  @override
  String get allHistoryDisplayed =>
      'Der gesamte Lösungsverlauf wird angezeigt.';

  @override
  String get solutionHistoryLoading => 'Lösungsverlauf wird geladen...';

  @override
  String get solutionHistoryLoadFailed =>
      'Lösungsverlauf konnte nicht geladen werden';

  @override
  String get noSolutionHistoryYet => 'Noch kein Lösungsverlauf';

  @override
  String get solutionHistoryEmptyDescription =>
      'Deine Einträge erscheinen hier, sobald du Rätsel löst.';

  @override
  String get solutionHistoryNotLoaded => 'Lösungsverlauf noch nicht geladen';

  @override
  String get loadHistoryDescription =>
      'Lade deinen Verlauf, um deine Einträge zu sehen.';

  @override
  String get score => 'Punkte';

  @override
  String get earnedXp => 'Verdiente XP';

  @override
  String get hintAvailable => 'Hinweis: Ja';

  @override
  String get hintUnavailable => 'Hinweis: Nein';

  @override
  String get puzzleThemes => 'Rätselthemen';

  @override
  String get watchSolutionAgain => 'Lösung erneut ansehen';

  @override
  String totalSolutionRecords(String count) {
    return 'Lösungseinträge insgesamt: $count';
  }

  @override
  String displayedHistoryRecords(String loaded, String total) {
    return '$loaded / $total Einträge werden angezeigt';
  }

  @override
  String historyPageLoadFailed(int page) {
    return 'Seite $page konnte nicht geladen werden';
  }

  @override
  String difficultyValue(String difficulty) {
    return 'Schwierigkeit: $difficulty';
  }

  @override
  String puzzleRatingValue(int rating) {
    return 'Rätselwertung: $rating';
  }

  @override
  String solutionDurationValue(String duration) {
    return 'Lösungszeit: $duration';
  }

  @override
  String wrongMoveCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Fehler',
      one: '1 Fehler',
    );
    return '$_temp0';
  }

  @override
  String get watchSolution => 'Lösung ansehen';

  @override
  String get flipBoard => 'Brett drehen';

  @override
  String get puzzleSolution => 'Rätsellösung';

  @override
  String get whiteSide => 'Weiß';

  @override
  String get blackSide => 'Schwarz';

  @override
  String get solvedWithWhite => 'Lösung mit Weiß';

  @override
  String get solvedWithBlack => 'Lösung mit Schwarz';

  @override
  String get solverSide => 'Lösende Seite';

  @override
  String get initialPosition => 'Ausgangsstellung';

  @override
  String get finalPosition => 'Endstellung';

  @override
  String get checkmate => 'Schachmatt';

  @override
  String get solutionCompleted => 'Lösung abgeschlossen';

  @override
  String get previousMove => 'Vorheriger Zug';

  @override
  String get nextMove => 'Nächster Zug';

  @override
  String get pausePlayback => 'Pausieren';

  @override
  String get replayPlayback => 'Erneut abspielen';

  @override
  String get playPlayback => 'Abspielen';

  @override
  String get playbackSpeed => 'Wiedergabegeschwindigkeit';

  @override
  String get moveList => 'Zugliste';

  @override
  String get moveNumberHeader => 'Nr.';

  @override
  String get watchLoginRequired => 'Melde dich an, um die Lösung anzusehen.';

  @override
  String get watchLoadCancelled => 'Das Laden der Lösung wurde abgebrochen.';

  @override
  String get watchLoadFailed => 'Lösung konnte nicht geladen werden';

  @override
  String get watchInvalidPuzzle =>
      'Die Rätselstellung oder Zugfolge ist ungültig.';

  @override
  String get watchPositionFailed =>
      'Die Rätselstellung konnte nicht angezeigt werden.';

  @override
  String get watchDataNotFound => 'Lösungsdaten wurden nicht gefunden.';

  @override
  String get watchPreparing => 'Rätsellösung wird vorbereitet...';

  @override
  String get watchSolutionNotFound => 'Lösung nicht gefunden';

  @override
  String get watchSessionChanged => 'Sitzung geändert';

  @override
  String get watchSessionChangedDescription =>
      'Deine Sitzung hat sich geändert. Öffne deinen Lösungsverlauf erneut.';

  @override
  String get watchInformationNote =>
      'Dieser Bildschirm zeigt die richtige Zugfolge. Die Wiedergabe verändert weder deine Punktzahl noch deine XP oder deinen Lösungsverlauf.';

  @override
  String lastMoveValue(String move) {
    return 'Letzter Zug: $move';
  }

  @override
  String moveCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Züge',
      one: '1 Zug',
    );
    return '$_temp0';
  }

  @override
  String moveProgress(int current, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$total Züge',
      one: '1 Zug',
    );
    return '$current / $_temp0';
  }

  @override
  String chessTurn(String side) {
    String _temp0 = intl.Intl.selectLogic(side, {
      'white': 'Weiß am Zug',
      'black': 'Schwarz am Zug',
      'other': 'Am Zug',
    });
    return '$_temp0';
  }

  @override
  String chessSideInCheck(String side) {
    String _temp0 = intl.Intl.selectLogic(side, {
      'white': 'Weiß steht im Schach',
      'black': 'Schwarz steht im Schach',
      'other': 'Schach',
    });
    return '$_temp0';
  }

  @override
  String get themeAdvantage => 'Vorteil';

  @override
  String get themeAnastasiaMate => 'Anastasia-Matt';

  @override
  String get themeArabianMate => 'Arabisches Matt';

  @override
  String get themeAttackingF2F7 => 'Angriff auf f2/f7';

  @override
  String get themeAttraction => 'Hinlenkung';

  @override
  String get themeBackRankMate => 'Grundreihenmatt';

  @override
  String get themeBishopEndgame => 'Läuferendspiel';

  @override
  String get themeBodenMate => 'Boden-Matt';

  @override
  String get themeCapturingDefender => 'Beseitigung des Verteidigers';

  @override
  String get themeCastling => 'Rochade';

  @override
  String get themeClearance => 'Räumung';

  @override
  String get themeCrushing => 'Überwältigender Vorteil';

  @override
  String get themeDefensiveMove => 'Verteidigungszug';

  @override
  String get themeDeflection => 'Ablenkung';

  @override
  String get themeDiscoveredAttack => 'Abzugsangriff';

  @override
  String get themeDoubleBishopMate => 'Doppelläufermatt';

  @override
  String get themeDoubleCheck => 'Doppelschach';

  @override
  String get themeDovetailMate => 'Schwalbenschwanzmatt';

  @override
  String get themeEnPassant => 'En passant';

  @override
  String get themeEndgame => 'Endspiel';

  @override
  String get themeEquality => 'Ausgleich';

  @override
  String get themeExposedKing => 'Ungeschützter König';

  @override
  String get themeFork => 'Gabel';

  @override
  String get themeHangingPiece => 'Ungedeckte Figur';

  @override
  String get themeHookMate => 'Hakenmatt';

  @override
  String get themeInterference => 'Verstellung';

  @override
  String get themeIntermezzo => 'Zwischenzug';

  @override
  String get themeKingsideAttack => 'Königsflügelangriff';

  @override
  String get themeKnightEndgame => 'Springerendspiel';

  @override
  String get themeLong => 'Lange Lösung';

  @override
  String get themeMaster => 'Meisterpartie';

  @override
  String get themeMasterVsMaster => 'Meister gegen Meister';

  @override
  String get themeMate => 'Schachmatt';

  @override
  String get themeMateIn1 => 'Matt in 1';

  @override
  String get themeMateIn2 => 'Matt in 2';

  @override
  String get themeMateIn3 => 'Matt in 3';

  @override
  String get themeMateIn4 => 'Matt in 4';

  @override
  String get themeMateIn5 => 'Matt in 5 oder mehr Zügen';

  @override
  String get themeMiddlegame => 'Mittelspiel';

  @override
  String get themeOneMove => 'Ein Zug';

  @override
  String get themeOpening => 'Eröffnung';

  @override
  String get themePawnEndgame => 'Bauernendspiel';

  @override
  String get themePin => 'Fesselung';

  @override
  String get themePromotion => 'Umwandlung';

  @override
  String get themeQueenEndgame => 'Damenendspiel';

  @override
  String get themeQueenRookEndgame => 'Damen- und Turmendspiel';

  @override
  String get themeQueensideAttack => 'Damenflügelangriff';

  @override
  String get themeQuietMove => 'Stiller Zug';

  @override
  String get themeRookEndgame => 'Turmendspiel';

  @override
  String get themeSacrifice => 'Opfer';

  @override
  String get themeShort => 'Kurze Lösung';

  @override
  String get themeSkewer => 'Spieß';

  @override
  String get themeSmotheredMate => 'Ersticktes Matt';

  @override
  String get themeSuperGM => 'Supergroßmeisterpartie';

  @override
  String get themeTrappedPiece => 'Gefangene Figur';

  @override
  String get themeUnderPromotion => 'Unterverwandlung';

  @override
  String get themeVeryLong => 'Sehr lange Lösung';

  @override
  String get themeXRayAttack => 'Röntgenangriff';

  @override
  String get themeZugzwang => 'Zugzwang';

  @override
  String get apiInvalidCredentials =>
      'E-Mail-Adresse oder Passwort ist falsch.';

  @override
  String get apiAuthenticationRequired =>
      'Melde dich an, um diese Aktion auszuführen.';

  @override
  String get apiSessionExpired =>
      'Deine Sitzung ist abgelaufen. Melde dich erneut an.';

  @override
  String get apiSessionRefreshFailed =>
      'Deine Sitzung konnte vorübergehend nicht erneuert werden. Versuche es erneut.';

  @override
  String get apiForbidden => 'Du hast keine Berechtigung für diese Aktion.';

  @override
  String get apiInvalidUsername => 'Ungültiger Benutzername.';

  @override
  String get apiUsernameAlreadyExists =>
      'Dieser Benutzername ist bereits vergeben.';

  @override
  String get apiEmailAlreadyExists =>
      'Diese E-Mail-Adresse wird bereits verwendet.';

  @override
  String get apiInvalidCountryCode => 'Das ausgewählte Land ist ungültig.';

  @override
  String get apiEmailMismatch =>
      'Die E-Mail-Adresse stimmt nicht mit dem Konto überein.';

  @override
  String get apiVerificationCodeInvalid =>
      'Der Bestätigungscode ist ungültig oder abgelaufen.';

  @override
  String get apiEmailDeliveryFailed =>
      'Die E-Mail konnte nicht gesendet werden. Versuche es später erneut.';

  @override
  String get apiPasswordResetCodeInvalid =>
      'Der Code zum Zurücksetzen des Passworts ist ungültig oder abgelaufen.';

  @override
  String get apiGoogleEmailNotVerified =>
      'Die E-Mail-Adresse deines Google-Kontos ist nicht bestätigt.';

  @override
  String get apiGoogleUnavailable =>
      'Die Google-Anmeldung ist vorübergehend nicht verfügbar. Versuche es später erneut.';

  @override
  String get apiGoogleEmailMismatch =>
      'Die E-Mail-Adresse des Google-Kontos stimmt nicht überein.';

  @override
  String get apiGoogleAlreadyLinked =>
      'Das Google-Konto ist bereits mit einem Konto verknüpft.';

  @override
  String get apiInvalidGoogleToken =>
      'Die Google-Authentifizierung ist fehlgeschlagen. Versuche es erneut.';

  @override
  String get apiGoogleAccountMismatch =>
      'Das ausgewählte Google-Konto stimmt nicht überein.';

  @override
  String get apiPuzzleSessionRequired =>
      'Eine gültige Rätselsitzung ist erforderlich.';

  @override
  String get apiPuzzleSessionNotFound =>
      'Die Rätselsitzung wurde nicht gefunden.';

  @override
  String get apiPuzzleSessionNotCompleted =>
      'Die Rätselsitzung wurde noch nicht abgeschlossen.';

  @override
  String get apiInvalidMove => 'Ungültiger Zug.';

  @override
  String get apiInvalidMoveIndex => 'Die Zugreihenfolge ist ungültig.';

  @override
  String get apiInvalidClientIdentity =>
      'Die Geräteidentität konnte nicht überprüft werden. Versuche es erneut.';

  @override
  String get apiInvalidPuzzleMoves => 'Die Zugfolge des Rätsels ist ungültig.';

  @override
  String get apiBonusNotFound => 'Das Bonusrätsel wurde nicht gefunden.';

  @override
  String get apiBonusAlreadySolved => 'Das Bonusrätsel wurde bereits gelöst.';

  @override
  String get apiBonusNotStarted =>
      'Das Bonusrätsel wurde noch nicht gestartet.';

  @override
  String get apiBonusNotSolved => 'Das Bonusrätsel wurde noch nicht gelöst.';

  @override
  String get apiBonusAttemptNotFound =>
      'Der Bonusversuch wurde nicht gefunden.';

  @override
  String get apiInvalidLeaderboardPeriod =>
      'Der ausgewählte Ranglistenzeitraum ist ungültig.';

  @override
  String get apiLeaderboardRangeTooLarge =>
      'Der ausgewählte Datumsbereich ist zu groß.';

  @override
  String get apiResourceNotFound =>
      'Die angeforderten Informationen wurden nicht gefunden.';

  @override
  String get apiInternalServerError =>
      'Ein Serverfehler ist aufgetreten. Versuche es später erneut.';

  @override
  String get apiRateLimitExceeded =>
      'Zu viele Anfragen. Warte einen Moment und versuche es erneut.';

  @override
  String get apiTimeout =>
      'Die Anfrage hat zu lange gedauert. Versuche es erneut.';

  @override
  String get apiInvalidResponse =>
      'Der Server hat eine ungültige Antwort gesendet. Versuche es erneut.';

  @override
  String get apiRequestCancelled => 'Die Anfrage wurde abgebrochen.';

  @override
  String get apiAuthenticationFailed =>
      'Deine Sitzung konnte nicht authentifiziert werden. Versuche es erneut.';

  @override
  String get accountSecurity => 'Konto und Sicherheit';

  @override
  String get accountManagement => 'Kontoverwaltung';

  @override
  String get accountDeletionCodeDescription =>
      'Gib den 6-stelligen Bestätigungscode ein, der an deine registrierte E-Mail-Adresse gesendet wurde, um dein Konto zu löschen.';

  @override
  String get accountDeletionSendCode => 'Bestätigungscode senden';

  @override
  String get accountDeletionResendCode => 'Code erneut senden';

  @override
  String get accountDeletionCodeSent =>
      'Ein Bestätigungscode wurde an deine E-Mail-Adresse gesendet.';

  @override
  String get accountDeletionCodeLabel => 'Bestätigungscode';

  @override
  String get accountDeletionCodeValidity =>
      'Der Bestätigungscode ist 5 Minuten gültig.';

  @override
  String get accountDeletionCodeRequired =>
      'Gib den 6-stelligen Bestätigungscode ein.';

  @override
  String get accountDeletionCodeInvalid =>
      'Der Bestätigungscode ist falsch oder abgelaufen.';

  @override
  String get accountDeletionCodeCooldown =>
      'Warte 60 Sekunden, bevor du einen neuen Code anforderst.';

  @override
  String get accountDeletionCodeAttemptLimit =>
      'Zu viele Fehlversuche. Versuche es erneut, nachdem der Code abgelaufen ist.';

  @override
  String get accountDeletionEmailVerificationRequired =>
      'Du musst deine E-Mail-Adresse bestätigen, bevor du dein Konto löschst.';

  @override
  String get accountDeletionNotAllowed =>
      'Das Löschen per Bestätigungscode ist für dieses Konto nicht verfügbar.';

  @override
  String get accountDeletionSendingCode => 'Code wird gesendet...';

  @override
  String get accountDeletionDeleting => 'Konto wird gelöscht...';

  @override
  String get accountDeletionPasswordLocked =>
      'Zu viele falsche Passworteingaben. Die Kontolöschung wurde für 30 Minuten gesperrt. Bitte versuchen Sie es später erneut.';

  @override
  String get scoreDepleted => 'Keine Punkte mehr!';

  @override
  String get scoreDepletedDescription =>
      'Deine Sitzung wurde beendet, weil dein Punktestand null erreicht hat.';

  @override
  String get changeEmail => 'E-Mail-Adresse ändern';

  @override
  String get emailChangeSuccess =>
      'E-Mail-Adresse geändert. Bitte melden Sie sich erneut an.';

  @override
  String get emailVerificationSuccess =>
      'E-Mail-Adresse bestätigt. Sie können sich jetzt anmelden.';

  @override
  String get invalidEmailChangeInput =>
      'Geben Sie eine gültige E-Mail-Adresse und Ihr aktuelles Passwort ein.';

  @override
  String get mandatoryEmailVerification =>
      'Bestätigen Sie Ihre E-Mail-Adresse, um die Registrierung abzuschließen.';

  @override
  String get newEmail => 'Neue E-Mail-Adresse';

  @override
  String get apiEmailAlreadyVerified =>
      'Diese E-Mail-Adresse wurde bereits bestätigt.';

  @override
  String get apiEmailChangeRequestNotFound =>
      'Es wurde keine ausstehende E-Mail-Änderung gefunden.';

  @override
  String get apiEmailChangeSendLimitExceeded =>
      'Das Sendelimit für E-Mail-Änderungscodes wurde erreicht.';

  @override
  String get apiEmailUnchanged =>
      'Die neue E-Mail-Adresse muss sich von der aktuellen unterscheiden.';

  @override
  String get apiEmailVerificationAttemptsExceeded =>
      'Zu viele falsche Bestätigungsversuche. Fordern Sie einen neuen Code an.';

  @override
  String get apiEmailVerificationCodeExpired =>
      'Der Bestätigungscode ist abgelaufen.';

  @override
  String get apiEmailVerificationResendCooldown =>
      'Warten Sie mindestens 60 Sekunden, bevor Sie einen neuen Code anfordern.';

  @override
  String get apiEmailVerificationResendLimit =>
      'Das Limit für erneute Codeanforderungen wurde erreicht.';

  @override
  String get apiEmailVerificationSendLimitExceeded =>
      'Das Sendelimit für Bestätigungscodes wurde erreicht.';

  @override
  String get apiGoogleEmailChangeNotAllowed =>
      'Bei mit Google verknüpften Konten kann die E-Mail-Adresse nicht geändert werden.';

  @override
  String get apiRegistrationEmailRateLimitExceeded =>
      'Zu viele Anfragen für Registrierungscodes. Versuchen Sie es später erneut.';

  @override
  String get apiRegistrationTicketInvalidOrExpired =>
      'Ihre Registrierungsanfrage ist ungültig oder abgelaufen. Registrieren Sie sich erneut.';

  @override
  String get apiEmailVerificationRequired =>
      'Bestätigen Sie Ihre E-Mail-Adresse, um fortzufahren.';

  @override
  String get rushTitle => 'Puzzle Rush';

  @override
  String get rushDashboard => 'Rush-Übersicht';

  @override
  String get rushDescription =>
      'Löse vor Ablauf der Zeit möglichst viele Aufgaben.';

  @override
  String get rushStart => 'Starten';

  @override
  String get rushMistakes => 'Fehler';

  @override
  String get rushRemainingMistakes => 'Verbleibende Fehler';

  @override
  String get rushSolved => 'Aufgabe gelöst!';

  @override
  String get rushWaitingResult => 'Serverergebnis wird erwartet...';

  @override
  String get rushRetryMove => 'Zug erneut senden';

  @override
  String get rushRecoverSession => 'Sitzung wiederherstellen';

  @override
  String get rushRecoverPrevious => 'Vorherige Sitzung wiederherstellen';

  @override
  String get rushTimeExpired => 'Zeit abgelaufen!';

  @override
  String get rushMistakeLimit => 'Fehlerlimit erreicht';

  @override
  String get rushPoolExhausted => 'Alle verfügbaren Aufgaben abgeschlossen';

  @override
  String get rushLeaveTitle => 'Spiel verlassen?';

  @override
  String get rushLeaveBody =>
      'Deine aktuelle Puzzle Rush-Partie wird beendet und deine Punktzahl wird nicht in die Rangliste aufgenommen.';

  @override
  String get rushLeaveContinue => 'Weiterspielen';

  @override
  String get rushLeaveConfirm => 'Spiel verlassen';

  @override
  String get rushLeaveFailed =>
      'Die Sitzung konnte nicht beendet werden. Bitte versuche es erneut.';

  @override
  String get rushAbandoned => 'Sitzung abgebrochen';

  @override
  String get rushFinalScore => 'Endpunktzahl';

  @override
  String get rushPlayAgain => 'Erneut spielen';

  @override
  String get rushRankings => 'Ranglisten';

  @override
  String get rushHistory => 'Verlauf';

  @override
  String get rushLoadFailed => 'Rush-Daten konnten nicht geladen werden.';

  @override
  String get rushNoStatistics => 'Keine Statistiken verfügbar.';

  @override
  String get rushGamesPlayed => 'Gespielte Partien';

  @override
  String get rushBestScore => 'Bestpunktzahl';

  @override
  String get rushSolvedPuzzles => 'Gelöste Aufgaben';

  @override
  String get rushWrongMoves => 'Falsche Züge';

  @override
  String get rushAverageScore => 'Durchschnittspunktzahl';

  @override
  String get rushNoHistory => 'Keine abgeschlossenen Rush-Partien.';

  @override
  String get rushOpenFailed => 'Puzzle Rush konnte nicht geöffnet werden.';

  @override
  String rushMinutes(int count) {
    return '$count Min.';
  }

  @override
  String rushPageNumber(int page) {
    return 'Seite $page';
  }

  @override
  String rushMistakeValue(int count) {
    return 'Fehler: $count';
  }

  @override
  String rushScoreValue(int score) {
    return 'Punkte: $score';
  }

  @override
  String get gameModes => 'Spielmodi';

  @override
  String get practiceDescription => 'Löse Schachaufgaben ohne Zeitlimit.';

  @override
  String get practiceTitle => 'Schachtraining';

  @override
  String get gameModeOpenFailed => 'Spielmodus konnte nicht geöffnet werden.';

  @override
  String get practiceStatistics => 'Trainingsstatistik';

  @override
  String get practiceImprove => 'Verbessere deine Schachfähigkeiten';

  @override
  String get practiceDifficulty => 'Schwierigkeit';

  @override
  String get practiceAny => 'Beliebig';

  @override
  String get practiceBeginner => 'Anfänger';

  @override
  String get practiceEasy => 'Leicht';

  @override
  String get practiceIntermediate => 'Mittel';

  @override
  String get practiceHard => 'Schwer';

  @override
  String get practiceExpert => 'Experte';

  @override
  String get practiceMaster => 'Meister';

  @override
  String get practiceStart => 'Training starten';

  @override
  String get practiceSolved => 'Gelöst';

  @override
  String get practiceMistakes => 'Fehler';

  @override
  String get practiceHints => 'Hinweise';

  @override
  String get practiceWrongMove => 'Falscher Zug';

  @override
  String get practicePuzzleSolved => 'Aufgabe gelöst!';

  @override
  String get practicePuzzleSkipped => 'Aufgabe übersprungen';

  @override
  String get practiceHint => 'Hinweis';

  @override
  String get practiceSolution => 'Lösung';

  @override
  String get practiceSkip => 'Überspringen';

  @override
  String get practiceShowSolution => 'Lösung anzeigen';

  @override
  String get practiceNextPuzzle => 'Nächste Aufgabe';

  @override
  String get practiceFinish => 'Training beenden';

  @override
  String get practiceCancel => 'Abbrechen';

  @override
  String get practiceConfirm => 'Bestätigen';

  @override
  String get practiceSkipQuestion => 'Aufgabe überspringen?';

  @override
  String get practiceSkipMessage =>
      'Diese Aufgabe wird als übersprungen markiert.';

  @override
  String get practiceRevealQuestion => 'Lösung anzeigen?';

  @override
  String get practiceRevealMessage =>
      'Die Aufgabe wird als aufgedeckt markiert.';

  @override
  String get practiceFinishQuestion => 'Training beenden?';

  @override
  String get practiceFinishMessage => 'Deine aktuelle Trainingseinheit endet.';

  @override
  String get practiceRequestFailed => 'Anfrage fehlgeschlagen.';

  @override
  String get practiceRecover => 'Sitzung wiederherstellen';

  @override
  String get practiceChangePreferences => 'Einstellungen ändern';

  @override
  String get practiceCompleted => 'Training abgeschlossen';

  @override
  String get practiceTotalAttempts => 'Versuche insgesamt';

  @override
  String get practicePerfectPuzzles => 'Perfekte Lösungen';

  @override
  String get practiceSkippedPuzzles => 'Übersprungene Aufgaben';

  @override
  String get practiceRevealedSolutions => 'Angezeigte Lösungen';

  @override
  String get practiceCorrectMoves => 'Richtige Züge';

  @override
  String get practiceAgain => 'Erneut trainieren';

  @override
  String get practiceSignIn => 'Melde dich an, um deine Statistik zu sehen.';

  @override
  String get practiceOverview => 'Übersicht';

  @override
  String get practiceThemes => 'Themen';

  @override
  String get practiceHistory => 'Verlauf';

  @override
  String get practiceLoadFailed =>
      'Trainingsdaten konnten nicht geladen werden.';

  @override
  String get practiceNoStats => 'Keine Statistik verfügbar.';

  @override
  String get practiceSolvedPuzzles => 'Gelöste Aufgaben';

  @override
  String get practiceWrongMoves => 'Falsche Züge';

  @override
  String get practiceHintsUsed => 'Verwendete Hinweise';

  @override
  String get practiceAverageTime => 'Durchschnittliche Lösungszeit';

  @override
  String get practiceTotalTime => 'Gesamte Trainingszeit';

  @override
  String get practiceAccuracy => 'Genauigkeit';

  @override
  String get practiceSolveRate => 'Lösungsquote';

  @override
  String get practiceNoThemeStats => 'Keine Themenstatistik verfügbar.';

  @override
  String get practiceStrongest => 'Stärkste Themen';

  @override
  String get practiceWeakest => 'Verbesserungswürdige Themen';

  @override
  String get practiceMorePuzzles => 'Löse mehr Aufgaben für weitere Analysen.';

  @override
  String get practiceMinimumAttempts => 'Mindestversuche pro Thema';

  @override
  String get practiceAllThemeStats => 'Alle Themenstatistiken';

  @override
  String get practiceAttempts => 'Versuche';

  @override
  String get practicePerfect => 'Perfekt';

  @override
  String get practiceAll => 'Alle';

  @override
  String get practiceSkipped => 'Übersprungen';

  @override
  String get practiceRevealed => 'Lösung angezeigt';

  @override
  String get practiceNoHistory => 'Noch kein Trainingsverlauf.';

  @override
  String get practicePreviousPage => 'Vorherige Seite';

  @override
  String get practiceNextPage => 'Nächste Seite';

  @override
  String get practicePage => 'Seite';

  @override
  String get practiceRating => 'Wertung';

  @override
  String get practicePuzzleThemes => 'Aufgabenthemen';

  @override
  String get practiceAllThemes => 'Alle Themen';

  @override
  String get practiceClearSelection => 'Auswahl löschen';

  @override
  String get practiceThemesFailed =>
      'Aufgabenthemen konnten nicht geladen werden.';

  @override
  String get practiceSearchThemes => 'Themen suchen';

  @override
  String get practiceNoThemes => 'Keine Themen gefunden.';

  @override
  String get practiceRefresh => 'Aktualisieren';

  @override
  String get practiceRetry => 'Erneut versuchen';

  @override
  String get socialFriends => 'Freunde';

  @override
  String get socialFindFriends => 'Freunde finden';

  @override
  String get socialRequests => 'Anfragen';

  @override
  String get socialRankings => 'Rangliste';

  @override
  String get socialSettings => 'Soziale Einstellungen';

  @override
  String get socialBlockedUsers => 'Blockierte Nutzer';

  @override
  String get socialPrivacy => 'Privatsphäre';

  @override
  String get socialSignInRequired =>
      'Melde dich an, um soziale Funktionen zu nutzen.';

  @override
  String get socialSessionChanged =>
      'Sitzung geändert. Bitte öffne die Seite erneut.';

  @override
  String get socialUnblockQuestion => 'Benutzer entsperren?';

  @override
  String get socialUnblock => 'Entsperren';

  @override
  String get socialUnblocked => 'Benutzer entsperrt.';

  @override
  String get socialUnblockFailed => 'Benutzer konnte nicht entsperrt werden.';

  @override
  String get socialRefresh => 'Aktualisieren';

  @override
  String get socialNoBlockedUsers => 'Keine blockierten Benutzer.';

  @override
  String get socialBlockedLoadFailed =>
      'Blockierte Benutzer konnten nicht geladen werden.';

  @override
  String get socialLoadMore => 'Mehr laden';

  @override
  String socialBlockedOn(String date) {
    return 'Blockiert am $date';
  }

  @override
  String get socialDailyPuzzle => 'Tagesrätsel';

  @override
  String get socialPuzzleRush => 'Puzzle Rush';

  @override
  String get socialThreeMinutes => '3 Min.';

  @override
  String get socialFiveMinutes => '5 Min.';

  @override
  String get socialPeriod => 'Zeitraum';

  @override
  String get socialDaily => 'Täglich';

  @override
  String get socialWeekly => 'Wöchentlich';

  @override
  String get socialMonthly => 'Monatlich';

  @override
  String get socialAllTime => 'Gesamt';

  @override
  String socialSolvedCount(int count) {
    return '$count gelöst';
  }

  @override
  String get socialRankingsLoadFailed =>
      'Rangliste konnte nicht geladen werden.';

  @override
  String get socialNoRankings => 'Keine Ranglistendaten.';

  @override
  String get socialNoFriends => 'Du hast noch keine Freunde.';

  @override
  String get socialFriendsLoadFailed => 'Freunde konnten nicht geladen werden.';

  @override
  String socialFriendsSince(String date) {
    return 'Befreundet seit $date';
  }

  @override
  String get socialOperationCompleted => 'Vorgang abgeschlossen.';

  @override
  String get socialOperationFailed =>
      'Vorgang konnte nicht abgeschlossen werden.';

  @override
  String socialSentAt(String date) {
    return 'Gesendet: $date';
  }

  @override
  String socialExpiresAt(String date) {
    return 'Läuft ab: $date';
  }

  @override
  String get socialAccept => 'Annehmen';

  @override
  String get socialReject => 'Ablehnen';

  @override
  String get socialRejectQuestion => 'Anfrage ablehnen?';

  @override
  String get socialCancelRequestQuestion => 'Anfrage abbrechen?';

  @override
  String get socialCancelRequest => 'Anfrage abbrechen';

  @override
  String get socialIncoming => 'Eingehend';

  @override
  String get socialOutgoing => 'Ausgehend';

  @override
  String get socialRequestsLoadFailed =>
      'Anfragen konnten nicht geladen werden.';

  @override
  String get socialNoIncoming => 'Keine eingehenden Anfragen.';

  @override
  String get socialNoOutgoing => 'Keine ausgehenden Anfragen.';

  @override
  String get socialSearchUsername => 'Benutzernamen suchen';

  @override
  String get socialClearSearch => 'Suche löschen';

  @override
  String get socialSearchFailed => 'Benutzersuche fehlgeschlagen.';

  @override
  String get socialSearchPrompt => 'Suche nach einem Benutzernamen.';

  @override
  String get socialNoUsers => 'Keine Benutzer gefunden.';

  @override
  String get socialEveryone => 'Alle';

  @override
  String get socialFriendsOnly => 'Nur Freunde';

  @override
  String get socialNobody => 'Niemand';

  @override
  String get socialPrivacySaved => 'Datenschutzeinstellungen gespeichert.';

  @override
  String get socialPrivacySaveFailed =>
      'Datenschutzeinstellungen konnten nicht gespeichert werden.';

  @override
  String get socialPrivacyLoadFailed =>
      'Datenschutzeinstellungen konnten nicht geladen werden.';

  @override
  String get socialPrivacyDescription =>
      'Wähle, wer mit dir interagieren darf.';

  @override
  String get socialFriendRequests => 'Freundschaftsanfragen';

  @override
  String get socialMessages => 'Nachrichten';

  @override
  String get socialBattleInvitations => 'Duell-Einladungen';

  @override
  String get socialOnlineStatus => 'Online-Status';

  @override
  String get socialLastSeen => 'Zuletzt gesehen';

  @override
  String get socialSaveChanges => 'Änderungen speichern';

  @override
  String get socialDiscardChanges => 'Änderungen verwerfen';

  @override
  String get socialBlockQuestion => 'Benutzer blockieren?';

  @override
  String socialBlockDescription(String username) {
    return '$username blockieren? Deine sozialen Interaktionen mit diesem Benutzer werden eingeschränkt.';
  }

  @override
  String get socialBlock => 'Blockieren';

  @override
  String get socialReportSubmitted => 'Meldung gesendet.';

  @override
  String get socialNotFriends => 'Nicht befreundet';

  @override
  String get socialRequestSent => 'Anfrage gesendet';

  @override
  String get socialIncomingRequest => 'Eingehende Anfrage';

  @override
  String get socialBlocked => 'Blockiert';

  @override
  String get socialUnavailable => 'Nicht verfügbar';

  @override
  String get socialOffline => 'Offline';

  @override
  String get socialOnline => 'Online';

  @override
  String get socialInGame => 'Im Spiel';

  @override
  String get socialStatusUnavailable => 'Status nicht verfügbar';

  @override
  String get socialSendFriendRequest => 'Freundschaftsanfrage senden';

  @override
  String get socialAcceptRequest => 'Anfrage annehmen';

  @override
  String get socialRejectRequest => 'Anfrage ablehnen';

  @override
  String get socialRemoveFriendQuestion => 'Freund entfernen?';

  @override
  String get socialRemove => 'Entfernen';

  @override
  String get socialRemoveFriend => 'Freund entfernen';

  @override
  String get socialBlockUser => 'Benutzer blockieren';

  @override
  String get socialReportUser => 'Benutzer melden';

  @override
  String get socialHarassment => 'Belästigung';

  @override
  String get socialSpam => 'Spam';

  @override
  String get socialInappropriateContent => 'Unangemessene Inhalte';

  @override
  String get socialImpersonation => 'Identitätsmissbrauch';

  @override
  String get socialCheating => 'Betrug';

  @override
  String get socialOther => 'Sonstiges';

  @override
  String get socialReportCooldown =>
      'Du hast diesen Benutzer kürzlich gemeldet.';

  @override
  String get socialReportFailed => 'Meldung konnte nicht gesendet werden.';

  @override
  String get socialReportReason => 'Meldegrund';

  @override
  String get socialDescriptionRequired => 'Beschreibung (erforderlich)';

  @override
  String get socialDescriptionOptional => 'Beschreibung (optional)';

  @override
  String get socialProvideDescription => 'Bitte gib eine Beschreibung ein.';

  @override
  String get socialDescriptionTooLong => 'Beschreibung ist zu lang.';

  @override
  String get socialSubmitReport => 'Meldung senden';

  @override
  String get messagingOperationFailedRetry =>
      'Vorgang fehlgeschlagen. Bitte erneut versuchen.';

  @override
  String get messagingOperationFailed => 'Vorgang fehlgeschlagen';

  @override
  String get messagingCancel => 'Abbrechen';

  @override
  String get messagingConfirm => 'Bestätigen';

  @override
  String get messagingEditMessage => 'Nachricht bearbeiten';

  @override
  String get messagingSave => 'Speichern';

  @override
  String get messagingReportMessage => 'Nachricht melden';

  @override
  String get messagingHarassment => 'Belästigung';

  @override
  String get messagingSpam => 'Spam';

  @override
  String get messagingInappropriateContent => 'Unangemessener Inhalt';

  @override
  String get messagingThreat => 'Bedrohung';

  @override
  String get messagingOther => 'Sonstiges';

  @override
  String get messagingDescription => 'Beschreibung';

  @override
  String get messagingReport => 'Melden';

  @override
  String get messagingDeleteEveryoneQuestion => 'Für alle löschen?';

  @override
  String get messagingDeleteEveryoneDescription =>
      'Diese Nachricht wird für beide Nutzer gelöscht.';

  @override
  String get messagingDeleteSelfQuestion => 'Für mich löschen?';

  @override
  String get messagingDeleteSelfDescription =>
      'Diese Nachricht wird in deinem Chat ausgeblendet.';

  @override
  String get messagingReportSubmitted => 'Meldung gesendet';

  @override
  String get messagingClearQuestion => 'Chat leeren?';

  @override
  String get messagingClearDescription =>
      'Dein bisheriger Nachrichtenverlauf wird ausgeblendet.';

  @override
  String get messagingRefresh => 'Aktualisieren';

  @override
  String get messagingMute => 'Stummschalten';

  @override
  String get messagingUnmute => 'Stummschaltung aufheben';

  @override
  String get messagingClearConversation => 'Chat leeren';

  @override
  String get messagingConversationLoadFailed =>
      'Chat konnte nicht geladen werden. Erneut versuchen';

  @override
  String get messagingApprovalRequired =>
      'Deine erste Nachricht muss möglicherweise bestätigt werden.';

  @override
  String get messagingDiscardQuestion => 'Ausstehende Nachricht verwerfen?';

  @override
  String get messagingDiscardDescription =>
      'Weitere Sendeversuche werden beendet. Die Nachricht könnte den Server bereits erreicht haben.';

  @override
  String get messagingMessagesLoadFailed =>
      'Nachrichten konnten nicht geladen werden. Erneut versuchen';

  @override
  String get messagingLoadOlder => 'Ältere Nachrichten laden';

  @override
  String get messagingNoMessagesYet => 'Noch keine Nachrichten';

  @override
  String get messagingRestorePending =>
      'Ausstehende Nachrichten wiederherstellen';

  @override
  String get messagingSessionChanged => 'Sitzung geändert';

  @override
  String get messagingRequests => 'Nachrichtenanfragen';

  @override
  String get messagingNoConversations => 'Noch keine Chats';

  @override
  String get messagingConversation => 'Chat';

  @override
  String get messagingLoading => 'Wird geladen...';

  @override
  String get messagingLoadMore => 'Mehr laden';

  @override
  String get messagingIncoming => 'Eingehend';

  @override
  String get messagingOutgoing => 'Ausgehend';

  @override
  String get messagingRequestsLoadFailed =>
      'Anfragen konnten nicht geladen werden. Erneut versuchen';

  @override
  String get messagingNoRequests => 'Keine Nachrichtenanfragen';

  @override
  String get messagingAccept => 'Annehmen';

  @override
  String get messagingReject => 'Ablehnen';

  @override
  String get messagingCancelRequest => 'Anfrage abbrechen';

  @override
  String get messagingUnavailableUser => 'Nutzer nicht verfügbar';

  @override
  String get messagingNoMessages => 'Keine Nachrichten';

  @override
  String get messagingMessageDeleted => 'Nachricht gelöscht';

  @override
  String get messagingSystemMessage => 'Systemnachricht';

  @override
  String get messagingDeleteEveryone => 'Für alle löschen';

  @override
  String get messagingDeleteSelf => 'Für mich löschen';

  @override
  String get messagingEdited => 'Bearbeitet';

  @override
  String get messagingWriteMessage => 'Nachricht schreiben';

  @override
  String get messagingSend => 'Senden';

  @override
  String get messagingSending => 'Wird gesendet...';

  @override
  String get messagingPendingDelivery => 'Zustellung ausstehend';

  @override
  String get messagingRetry => 'Erneut versuchen';

  @override
  String get messagingDiscard => 'Verwerfen';

  @override
  String get messagingTyping => 'Schreibt...';

  @override
  String get navigationMore => 'Mehr';

  @override
  String get battleTitle => 'Duell';

  @override
  String get battleWhiteToMove => 'Weiß am Zug';

  @override
  String get battleBlackToMove => 'Schwarz am Zug';

  @override
  String get battleStatistics => 'Duellstatistiken';

  @override
  String get battleChallenge => 'Fordere deinen Gegner heraus';

  @override
  String get battleChallengeDescription =>
      'Erziele vor Ablauf der Zeit mehr Punkte als dein Gegner.';

  @override
  String get battleThreeMinutes => '3 Minuten';

  @override
  String get battleFiveMinutes => '5 Minuten';

  @override
  String get battleFindOpponent => 'Gegner finden';

  @override
  String get battleInvitations => 'Duelleinladungen';

  @override
  String get battleRankedGames => 'Ranglistenspiele';

  @override
  String get battleRankedSection => 'Ranglistenspiele';

  @override
  String get battleWins => 'Siege';

  @override
  String get battleLosses => 'Niederlagen';

  @override
  String get battleDraws => 'Remis';

  @override
  String get battleFriendlyGames => 'Freundschaftsspiele';

  @override
  String get battleRankedFriendlyGames => 'Gewertete Freundschaftsspiele';

  @override
  String get battleWinStreak => 'Siegesserie';

  @override
  String get battleBestStreak => 'Beste Serie';

  @override
  String get battleStreaksSection => 'Serien und Freundschaftsspiele';

  @override
  String get battlePuzzlePerformance => 'Aufgabenleistung';

  @override
  String get battleSolvedPuzzles => 'Gelöste Aufgaben';

  @override
  String get battleSkippedPuzzles => 'Übersprungene Aufgaben';

  @override
  String get battleWrongMoves => 'Falsche Züge';

  @override
  String get battleCorrectMoves => 'Richtige Züge';

  @override
  String get battleHistory => 'Spielverlauf';

  @override
  String get battleAllMatches => 'Alle Spiele';

  @override
  String get battleClearFilter => 'Filter zurücksetzen';

  @override
  String get battleNoMatches => 'Keine Spiele gefunden.';

  @override
  String get battleLoadMore => 'Mehr anzeigen';

  @override
  String get battleCompleted => 'Partie beendet';

  @override
  String get battleYou => 'Du';

  @override
  String get battleOpponent => 'Gegner';

  @override
  String get battleSolved => 'Gelöst';

  @override
  String get battleWrong => 'Fehler';

  @override
  String get battleSkipped => 'Übersprungen';

  @override
  String get battlePeakRating => 'Höchste Elo';

  @override
  String get battleWinRate => 'Siegquote';

  @override
  String get battleRatingChange => 'Elo-Änderung';

  @override
  String get battleCurrentRating => 'Aktuelle Elo-Zahl';

  @override
  String get battleRatingPending => 'Elo-Ergebnis wird abgeschlossen...';
}
