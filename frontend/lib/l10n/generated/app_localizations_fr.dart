// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for French (`fr`).
class AppLocalizationsFr extends AppLocalizations {
  AppLocalizationsFr([String locale = 'fr']) : super(locale);

  @override
  String get playingWhite => 'Vous jouez les blancs';

  @override
  String get playingBlack => 'Vous jouez les noirs';

  @override
  String get checkingMove => 'Vérification en cours…';

  @override
  String get appName => 'Checkrix';

  @override
  String get language => 'Langue';

  @override
  String get selectLanguage => 'Choisir la langue';

  @override
  String get cancel => 'Annuler';

  @override
  String get confirm => 'Confirmer';

  @override
  String get save => 'Enregistrer';

  @override
  String get close => 'Fermer';

  @override
  String get loading => 'Chargement...';

  @override
  String get retry => 'Réessayer';

  @override
  String get home => 'Accueil';

  @override
  String get puzzle => 'Problème';

  @override
  String get leaderboard => 'Classement';

  @override
  String get profile => 'Profil';

  @override
  String get settings => 'Paramètres';

  @override
  String get systemLanguage => 'Langue du système';

  @override
  String get systemLanguageDescription =>
      'Utiliser la langue de votre appareil';

  @override
  String get languageChangeFailed => 'Impossible de changer la langue.';

  @override
  String get appSlogan => 'Checkrix - Réfléchis. Résous. Maîtrise.';

  @override
  String get refreshStatistics => 'Actualiser les statistiques';

  @override
  String get yourStatistics => 'Tes statistiques';

  @override
  String get statisticsSubtitle => 'Ta progression aux échecs';

  @override
  String get homeWelcome => 'Bienvenue dans le monde des échecs !';

  @override
  String get homeWelcomeDescription =>
      'Progresse aujourd’hui. Chaque coup fait de toi un meilleur joueur.';

  @override
  String get dailyPuzzle => 'Puzzle du jour';

  @override
  String get findYourMove => 'Trouve ton coup !';

  @override
  String get dailyPuzzleDescription =>
      'Résous le puzzle du jour et gagne des points.';

  @override
  String get startPuzzle => 'Commencer';

  @override
  String get totalScore => 'Score total';

  @override
  String get solvedPuzzles => 'Résolus';

  @override
  String get profileProgressLoading => 'Chargement de ta progression...';

  @override
  String get profileProgressError => 'Impossible de charger la progression';

  @override
  String get profileNotLoaded =>
      'Les données du profil ne sont pas encore chargées.';

  @override
  String levelNumber(int level) {
    return 'Niveau $level';
  }

  @override
  String get totalExperience => 'Expérience totale';

  @override
  String nextLevelProgress(int level) {
    return 'Progression vers le niveau $level';
  }

  @override
  String streakDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count jours',
      one: '1 jour',
      zero: '0 jour',
    );
    return '$_temp0';
  }

  @override
  String get currentStreak => 'Série actuelle';

  @override
  String get bestStreak => 'Meilleure série';

  @override
  String get profileProgressRefreshing => 'Actualisation de la progression...';

  @override
  String get scoreRankRefreshing =>
      'Actualisation du score et du classement...';

  @override
  String get scoreRankRefreshFailed =>
      'Impossible d’actualiser le score et le classement';

  @override
  String get scoreRankLoading => 'Chargement du score et du classement...';

  @override
  String get scoreRankLoadFailed =>
      'Impossible de charger le score et le classement';

  @override
  String get informationLoadFailed => 'Impossible de charger les informations.';

  @override
  String get yourRankLoading => 'Chargement de ton classement...';

  @override
  String yourGlobalRank(int rank) {
    return 'Ton classement mondial : #$rank';
  }

  @override
  String get rankLoadFailed => 'Impossible de charger le classement.';

  @override
  String get rankNotLoaded => 'Le classement n’est pas encore chargé.';

  @override
  String get noRankYet => 'Tu n’es pas encore classé.';

  @override
  String get competeWithPlayers => 'Défie les autres joueurs !';

  @override
  String get dailyTip => 'Conseil du jour';

  @override
  String get dailyTipDescription =>
      'Avant de jouer, vérifie les menaces adverses et la sécurité de tes pièces.';

  @override
  String get bonusPuzzle => 'Puzzle bonus';

  @override
  String get wrongMoveWarning => 'Coup incorrect !';

  @override
  String get wrongMove => 'Coup incorrect';

  @override
  String get wrongMoveRetry => 'Coup incorrect. Réessaie !';

  @override
  String get correctMove => 'Bon coup !';

  @override
  String get correctMoveYourTurn => 'Bon coup ! À toi de jouer.';

  @override
  String get yourTurnFindMove => 'À toi de jouer ! Trouve le bon coup.';

  @override
  String get greatMove => 'Excellent coup !';

  @override
  String get hint => 'Indice';

  @override
  String get getHint => 'Obtenir un indice';

  @override
  String get hintUsed => 'Indice utilisé';

  @override
  String get hintUsage => 'Utilisation d’indice';

  @override
  String get hintStartSquare => 'Case de départ du bon coup :';

  @override
  String get refreshBoard => 'Actualiser l’échiquier';

  @override
  String get refreshPuzzle => 'Actualiser le puzzle';

  @override
  String get returnToDailyPuzzle => 'Revenir au puzzle du jour';

  @override
  String get goBack => 'Retour';

  @override
  String get solveAgain => 'Résoudre à nouveau';

  @override
  String get time => 'Temps';

  @override
  String get remainingTime => 'Temps restant';

  @override
  String get solutionTime => 'Temps de résolution';

  @override
  String get completed => 'Terminé';

  @override
  String get used => 'Utilisé';

  @override
  String get notUsed => 'Non utilisé';

  @override
  String get puzzleStatus => 'État du puzzle';

  @override
  String get attemptStatistics => 'Statistiques de la tentative';

  @override
  String get difficultyEasy => 'Facile';

  @override
  String get difficultyMedium => 'Moyen';

  @override
  String get difficultyHard => 'Difficile';

  @override
  String get puzzleLoading => 'Chargement du puzzle...';

  @override
  String get puzzleLoadFailed => 'Impossible de charger le puzzle';

  @override
  String get puzzleNotFound => 'Puzzle introuvable.';

  @override
  String get puzzleBoardFailed => 'Impossible de créer l’échiquier.';

  @override
  String get puzzleCompleted => 'Puzzle terminé !';

  @override
  String get bonusPuzzleCompleted => 'Puzzle bonus terminé !';

  @override
  String get operationFailed => 'Échec de l’opération';

  @override
  String get starting => 'Démarrage...';

  @override
  String puzzleNumber(int id) {
    return 'Puzzle n° $id';
  }

  @override
  String hintMovePiece(String square) {
    return 'Indice : Déplace la pièce située en $square.';
  }

  @override
  String secondsShort(int seconds) {
    return '$seconds s';
  }

  @override
  String serverRemainingTime(int seconds) {
    return 'Temps restant sur le serveur : $seconds secondes';
  }

  @override
  String bonusScoreValue(int score) {
    return 'Score bonus : $score';
  }

  @override
  String get bonusPreparing => 'Préparation du puzzle bonus...';

  @override
  String get puzzlePreviouslyCompleted => 'Tu as déjà terminé ce puzzle.';

  @override
  String get puzzleReady => 'Tu peux commencer le puzzle quand tu es prêt.';

  @override
  String get puzzleSessionStarting => 'Démarrage de la session du puzzle...';

  @override
  String get sessionAlreadyCompleted => 'Cette session est déjà terminée.';

  @override
  String get puzzleStartFailed => 'Impossible de démarrer le puzzle.';

  @override
  String get waitForOpponent => 'Attends la fin du coup adverse.';

  @override
  String get moveSendFailed => 'Impossible d’envoyer le coup.';

  @override
  String get moveSendRetry =>
      'Impossible d’envoyer le coup. Tu peux réessayer.';

  @override
  String get replayCompleted =>
      'Tu as de nouveau résolu le puzzle avec succès !';

  @override
  String get puzzleSolvedCongratulations =>
      'Félicitations ! Tu as résolu le puzzle.';

  @override
  String get sessionContinues =>
      'La session est toujours active sur le serveur. Tu peux continuer à envoyer tes coups.';

  @override
  String get bonusReady =>
      'Tu peux commencer le puzzle bonus quand tu es prêt.';

  @override
  String get bonusResumed => 'Ta tentative bonus a repris.';

  @override
  String get bonusStarting => 'Démarrage du puzzle bonus...';

  @override
  String get bonusTimerStarted =>
      'Tes 5 minutes ont commencé ! Trouve le bon coup.';

  @override
  String get bonusStartFailed => 'Impossible de démarrer le puzzle bonus.';

  @override
  String get bonusExpirationChecking =>
      'Temps écoulé ! Vérification du statut du bonus.';

  @override
  String get bonusExpirationUnconfirmed =>
      'Temps écoulé. Le statut du serveur n’a pas encore pu être confirmé.';

  @override
  String get bonusTimeExpired => 'Le temps du bonus est écoulé.';

  @override
  String get bonusStatusChecked => 'Statut du bonus vérifié sur le serveur.';

  @override
  String get bonusAlreadyCompleted => 'Le puzzle bonus est déjà terminé.';

  @override
  String get bonusResultSaving => 'Enregistrement du résultat bonus...';

  @override
  String get bonusScoreSaved =>
      'Félicitations ! Ton score bonus a été enregistré.';

  @override
  String get bonusResultSaveFailed =>
      'Le puzzle bonus a été résolu, mais le résultat n’a pas pu être enregistré.';

  @override
  String get bonusScreenExited => 'Tu as quitté l’écran bonus.';

  @override
  String get puzzleWaiting => 'Le puzzle t’attend !';

  @override
  String get dailyPuzzleAlreadySolvedDescription =>
      'Tu as terminé le puzzle du jour. Tu peux le résoudre à nouveau ou profiter de ton bonus.';

  @override
  String get puzzleStartDescription =>
      'Commence quand tu es prêt. Le chronomètre démarre lorsque tu appuies sur le bouton.';

  @override
  String get solutionScore => 'Ton score de résolution';

  @override
  String get serverCalculatesScore =>
      'Le serveur calcule ton score à la fin du puzzle.';

  @override
  String get maximumScoreTip =>
      'Résous rapidement et sans erreur pour obtenir le meilleur score !';

  @override
  String get replayCongratulations => 'Encore félicitations !';

  @override
  String get greatJob => 'Bravo !';

  @override
  String get replayResultDescription =>
      'Cette session a été évaluée séparément. Ton premier score quotidien et ton classement sont conservés.';

  @override
  String get dailyPuzzleSuccessDescription =>
      'Tu as terminé le puzzle du jour avec succès.';

  @override
  String get sessionScore => 'Score de cette session';

  @override
  String get sessionScoreDescription =>
      'Le score calculé selon le temps, les erreurs et les indices de cette tentative.';

  @override
  String get acceptedDailyScore =>
      'Ton score quotidien enregistré dans le classement';

  @override
  String get scoreUnavailable => 'Score indisponible';

  @override
  String get replayScorePreserved =>
      'Ton premier score quotidien est conservé ; cette nouvelle tentative n’a pas modifié le classement.';

  @override
  String get firstDailyScoreDescription =>
      'Il s’agit de ton premier score quotidien enregistré dans le classement.';

  @override
  String get bonusLoadFailed => 'Impossible de charger le puzzle bonus.';

  @override
  String get bonusTimeDescription =>
      'Tu as 300 secondes pour gagner des points supplémentaires.';

  @override
  String get bonusWaiting => 'Ton puzzle bonus t’attend !';

  @override
  String get bonusStartDescription =>
      'Résous le puzzle bonus pour gagner des points supplémentaires. Tes cinq minutes commencent uniquement lorsque tu appuies sur le bouton de démarrage.';

  @override
  String get startBonusPuzzle => 'Commencer le puzzle bonus';

  @override
  String get bonusExpiredTitle => 'Temps du bonus écoulé';

  @override
  String get bonusCompletedTitle => 'Bonus terminé !';

  @override
  String get bonusExpiredDescription =>
      'Tu n’as pas terminé dans le délai de cinq minutes.';

  @override
  String get bonusSuccessDescription =>
      'Tu as résolu le puzzle bonus avec succès.';

  @override
  String get yourBonusScore => 'Ton score bonus';

  @override
  String get bonusNoScore =>
      'Tu n’as gagné aucun point lors de cette tentative.';

  @override
  String get bonusScoreRecorded => 'Ton score a été enregistré sur le serveur.';

  @override
  String get continueBonusPuzzle => 'Continuer le puzzle bonus';

  @override
  String get solveBonusPuzzle => 'Résoudre le puzzle bonus';

  @override
  String get todayBonusExpired => 'Le temps du bonus d’aujourd’hui est écoulé.';

  @override
  String get todayBonusCompleted => 'Tu as terminé le puzzle bonus du jour.';

  @override
  String get bonusActiveDescription =>
      'Ta tentative bonus a commencé. Le chronomètre continue. Une tentative en cours ne peut pas être redémarrée.';

  @override
  String get bonusEarnedDescription =>
      'Grâce à ta résolution sans erreur, tu as gagné un puzzle bonus de cinq minutes. Tu peux le commencer quand tu es prêt.';

  @override
  String get bonusPuzzleResult => 'Résultat du puzzle bonus';

  @override
  String get bonusAttemptStarted => 'Tentative bonus démarrée';

  @override
  String get bonusPuzzleEarned => 'Tu as gagné un puzzle bonus !';

  @override
  String get openBonusPuzzle => 'Ouvrir le puzzle bonus';

  @override
  String get countryPreferenceUpdateFailed =>
      'Impossible de mettre à jour le pays préféré.';

  @override
  String get player => 'Joueur';

  @override
  String get noRankingData => 'Aucune donnée de classement pour le moment.';

  @override
  String get topPlayers => 'Meilleurs joueurs';

  @override
  String get topPlayersDescription => 'Joueurs ayant les meilleurs scores';

  @override
  String get global => 'Mondial';

  @override
  String get selectCountry => 'Choisir un pays';

  @override
  String get periodDaily => 'Quotidien';

  @override
  String get periodWeekly => 'Hebdomadaire';

  @override
  String get periodMonthly => 'Mensuel';

  @override
  String get periodAllTime => 'Tous les temps';

  @override
  String get youBadge => 'TOI';

  @override
  String get otherRankings => 'Autres classements';

  @override
  String get yourRanking => 'TON CLASSEMENT';

  @override
  String get leaderboardLoadFailed => 'Impossible de charger le classement.';

  @override
  String get searchCountry => 'Rechercher un pays';

  @override
  String puzzleCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count puzzles',
      one: '1 puzzle',
      zero: '0 puzzle',
    );
    return '$_temp0';
  }

  @override
  String playerSolvedPuzzleCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count puzzles résolus',
      one: '1 puzzle résolu',
      zero: '0 puzzle résolu',
    );
    return '$_temp0';
  }

  @override
  String yourSolvedPuzzleCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Tu as résolu $count puzzles',
      one: 'Tu as résolu 1 puzzle',
      zero: 'Tu n\'as résolu aucun puzzle',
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
      zero: '0 point',
    );
    return '$_temp0';
  }

  @override
  String get noCountriesFound => 'Aucun pays trouvé.';

  @override
  String get clearSearch => 'Effacer la recherche';

  @override
  String get login => 'Se connecter';

  @override
  String get register => 'S’inscrire';

  @override
  String get loginSuccess => 'Connexion réussie. Bienvenue !';

  @override
  String get loginFailed => 'Échec de la connexion.';

  @override
  String get googleLoginSuccess => 'Connexion avec Google réussie. Bienvenue !';

  @override
  String get googleLoginFailed => 'Échec de la connexion avec Google.';

  @override
  String get serverConnectionFailed =>
      'Impossible de se connecter au serveur. Réessaie.';

  @override
  String get googleAccountLinkRequired =>
      'Un compte existe déjà avec cette adresse e-mail. Connecte-toi d’abord avec ton adresse e-mail et ton mot de passe.';

  @override
  String get googleLoginRetry =>
      'Une erreur est survenue lors de la connexion avec Google. Réessaie.';

  @override
  String get welcomeBack => 'Bon retour !';

  @override
  String get loginDescription =>
      'Connecte-toi et poursuis ton aventure échiquéenne.';

  @override
  String get email => 'Adresse e-mail';

  @override
  String get emailRequired => 'Saisis ton adresse e-mail.';

  @override
  String get invalidEmail => 'Saisis une adresse e-mail valide.';

  @override
  String get password => 'Mot de passe';

  @override
  String get passwordRequired => 'Saisis ton mot de passe.';

  @override
  String get forgotPassword => 'Mot de passe oublié';

  @override
  String get or => 'ou';

  @override
  String get signInWithGoogle => 'Se connecter avec Google';

  @override
  String get noAccountYet => 'Tu n’as pas encore de compte ?';

  @override
  String get registrationSuccess =>
      'Ton compte a été créé. Après la connexion, tu peux vérifier ton adresse e-mail depuis ton profil.';

  @override
  String get registrationFailed => 'Échec de l’inscription.';

  @override
  String get createAccount => 'Créer un compte';

  @override
  String get joinUs => 'Rejoins-nous !';

  @override
  String get registrationDescription =>
      'Crée ton compte et poursuis ton aventure échiquéenne avec ton propre profil.';

  @override
  String get username => 'Nom d’utilisateur';

  @override
  String get usernameRequired => 'Saisis un nom d’utilisateur.';

  @override
  String get usernameLength =>
      'Le nom d’utilisateur doit contenir entre 3 et 50 caractères.';

  @override
  String get firstName => 'Prénom';

  @override
  String get lastName => 'Nom';

  @override
  String get firstNameRequired => 'Saisis ton prénom.';

  @override
  String get lastNameRequired => 'Saisis ton nom.';

  @override
  String get firstNameLength => 'Le prénom ne doit pas dépasser 50 caractères.';

  @override
  String get lastNameLength => 'Le nom ne doit pas dépasser 50 caractères.';

  @override
  String get passwordLength =>
      'Le mot de passe doit contenir entre 8 et 128 caractères.';

  @override
  String get confirmPassword => 'Confirmer le mot de passe';

  @override
  String get confirmPasswordRequired => 'Saisis à nouveau ton mot de passe.';

  @override
  String get passwordsDoNotMatch => 'Les mots de passe ne correspondent pas.';

  @override
  String get guestProgressSeparate =>
      'Ton nouveau compte repartira de zéro. Ton historique et tes scores en tant qu’invité resteront séparés.';

  @override
  String get sessionChangedReturnToProfile =>
      'Ta session a changé. Retourne à ton profil.';

  @override
  String get verificationCodeRequired =>
      'Saisis le code de vérification à 6 chiffres.';

  @override
  String get verificationCodeRequestReceived =>
      'Demande de code reçue. Vérifie ta boîte de réception et tes courriers indésirables.';

  @override
  String get operationFailedRetry => 'L’opération a échoué. Réessaie.';

  @override
  String get operationNotCompleted =>
      'L’opération n’a pas pu être terminée. Réessaie.';

  @override
  String get emailVerification => 'Vérification de l’adresse e-mail';

  @override
  String get verifyEmailAddress => 'Vérifie ton adresse e-mail';

  @override
  String get emailVerificationDescription =>
      'Saisis le code de vérification à 6 chiffres envoyé à ton adresse e-mail.';

  @override
  String get verificationCodeValidity =>
      'Le code de vérification est valable pendant 15 minutes.';

  @override
  String get verificationCode => 'Code de vérification';

  @override
  String get verifyEmail => 'Vérifier l’adresse e-mail';

  @override
  String get resendCode => 'Renvoyer le code';

  @override
  String get later => 'Plus tard';

  @override
  String get requestSendFailed => 'Impossible d’envoyer la demande.';

  @override
  String get passwordResetCodeSent =>
      'Si le compte existe, un code de réinitialisation a été envoyé par e-mail.';

  @override
  String get passwordResetSuccess =>
      'Ton mot de passe a été mis à jour. Tu peux maintenant te connecter.';

  @override
  String get passwordResetFailed =>
      'Impossible de réinitialiser le mot de passe.';

  @override
  String get emailSixDigitCode => 'Code à 6 chiffres reçu par e-mail';

  @override
  String get newPassword => 'Nouveau mot de passe';

  @override
  String get pleaseWait => 'Patiente...';

  @override
  String get updatePassword => 'Mettre à jour le mot de passe';

  @override
  String get sendPasswordResetCode => 'Envoyer le code de réinitialisation';

  @override
  String get changePassword => 'Modifier le mot de passe';

  @override
  String get setPassword => 'Définir un mot de passe';

  @override
  String get currentPasswordRequired => 'Saisis ton mot de passe actuel.';

  @override
  String get newPasswordLength =>
      'Le nouveau mot de passe doit contenir entre 8 et 128 caractères.';

  @override
  String get newPasswordsDoNotMatch =>
      'Les nouveaux mots de passe ne correspondent pas.';

  @override
  String get newPasswordMustDiffer =>
      'Ton nouveau mot de passe doit être différent de l’actuel.';

  @override
  String get passwordOperationFailed =>
      'Impossible de terminer l’opération sur le mot de passe.';

  @override
  String get passwordChangedSignInAgain =>
      'Ton mot de passe a été modifié. Reconnecte-toi.';

  @override
  String get passwordSetSuccess => 'Ton mot de passe a été défini avec succès.';

  @override
  String get passwordOperationError =>
      'Une erreur est survenue pendant l’opération sur le mot de passe.';

  @override
  String get invalidPasswordOrSession =>
      'Ton mot de passe actuel est incorrect ou ta session est invalide.';

  @override
  String get invalidSubmittedData =>
      'Les informations envoyées sont invalides. Vérifie-les.';

  @override
  String get serverUnreachable => 'Le serveur est inaccessible. Réessaie.';

  @override
  String get invalidCurrentPassword => 'Ton mot de passe actuel est incorrect.';

  @override
  String get passwordAlreadySet => 'Ton compte possède déjà un mot de passe.';

  @override
  String get passwordNotSet =>
      'Ton compte ne possède pas encore de mot de passe.';

  @override
  String get userNotFound => 'Compte utilisateur introuvable.';

  @override
  String get invalidSessionSignInAgain =>
      'Ta session est invalide. Reconnecte-toi.';

  @override
  String get changePasswordDescription =>
      'Pour protéger ton compte, vérifie d’abord ton mot de passe actuel.';

  @override
  String get setPasswordDescription =>
      'Crée un mot de passe pour pouvoir aussi te connecter avec ton adresse e-mail et ton mot de passe.';

  @override
  String get currentPassword => 'Mot de passe actuel';

  @override
  String get confirmNewPassword => 'Confirmer le nouveau mot de passe';

  @override
  String get passwordLengthDescription =>
      'Ton mot de passe doit contenir entre 8 et 128 caractères.';

  @override
  String get profileLoadError =>
      'Une erreur est survenue lors du chargement de ton profil.';

  @override
  String get linkGoogleAccount => 'Associer le compte Google';

  @override
  String get continueAction => 'Continuer';

  @override
  String get googleAccountLinked => 'Compte Google associé.';

  @override
  String get googleAccountLinkFailed =>
      'Impossible d’associer le compte Google.';

  @override
  String get chessPlayer => 'Joueur d’échecs';

  @override
  String get logout => 'Se déconnecter';

  @override
  String get logoutConfirmation =>
      'Veux-tu vraiment te déconnecter ? Ton identité d’invité sera conservée sur cet appareil.';

  @override
  String get deleteAccountConfirmation => 'Supprimer le compte ?';

  @override
  String get deleteAccountWarning =>
      'Ton compte et ta progression seront définitivement supprimés.';

  @override
  String get googleReauthenticationRequired =>
      'Tu dois vérifier à nouveau ton compte Google.';

  @override
  String get deleteAccount => 'Supprimer le compte';

  @override
  String get accountDeletionFailed => 'Impossible de supprimer le compte.';

  @override
  String get accountDeletionRetry =>
      'Impossible de supprimer le compte. Réessaie.';

  @override
  String get signedOut => 'Déconnexion réussie.';

  @override
  String get logoutFailed => 'Une erreur est survenue lors de la déconnexion.';

  @override
  String get sessionRefreshing => 'Actualisation de la session...';

  @override
  String get myProfile => 'Mon profil';

  @override
  String get refresh => 'Actualiser';

  @override
  String get profileLoading => 'Chargement du profil...';

  @override
  String get playerInformationPreparing =>
      'Préparation de tes informations de joueur.';

  @override
  String get statistics => 'Statistiques';

  @override
  String get playerInformation => 'Informations du joueur';

  @override
  String get achievements => 'Succès';

  @override
  String get puzzleHistory => 'Historique des problèmes';

  @override
  String get refreshProgress => 'Actualiser la progression';

  @override
  String get registeredPlayer => 'Joueur inscrit';

  @override
  String get guestPlayer => 'Joueur invité';

  @override
  String get usingGuestAccount => 'Tu utilises un compte invité.';

  @override
  String get guestAccountDescription =>
      'Crée un compte pour conserver tes points et y accéder depuis différents appareils.';

  @override
  String get emailVerified => 'Adresse e-mail vérifiée';

  @override
  String get emailNotVerified => 'Adresse e-mail non vérifiée';

  @override
  String get emailVerifiedDescription => 'Ton adresse e-mail a été vérifiée.';

  @override
  String get emailNotVerifiedDescription =>
      'Vérifie ton adresse e-mail pour renforcer la sécurité de ton compte.';

  @override
  String get accountActive => 'Ton compte est actif';

  @override
  String get loggingOut => 'Déconnexion...';

  @override
  String get globalRanking => 'Classement mondial';

  @override
  String get notYetAvailable => 'Pas encore disponible';

  @override
  String get profileStatisticsPending =>
      'Les statistiques apparaîtront lorsque ton profil sera chargé.';

  @override
  String get notLoadedYet => 'Pas encore chargé';

  @override
  String get noScoreRecordYet => 'Aucun score enregistré pour le moment';

  @override
  String get activePlayer => 'Joueur actif';

  @override
  String get notSetYet => 'Pas encore défini';

  @override
  String get changeAccountCountry => 'Changer le pays du compte';

  @override
  String get countryChangeDescription =>
      'Tes anciens scores resteront associés à ton ancien pays. Les nouvelles sessions compteront pour le pays sélectionné.';

  @override
  String get accountCountryUpdated => 'Pays du compte mis à jour.';

  @override
  String get accountCountryUpdateFailed =>
      'Impossible de mettre à jour le pays du compte.';

  @override
  String get accountCountryUpdateRetry =>
      'Impossible de mettre à jour le pays du compte. Réessaie.';

  @override
  String get playerIdentity => 'Identité du joueur';

  @override
  String get accountCountry => 'Pays du compte';

  @override
  String get rankingPeriod => 'Période de classement';

  @override
  String get playerStatus => 'Statut du joueur';

  @override
  String get profileScoreUpdateDescription =>
      'Le serveur actualise tes scores et ton classement après la résolution des problèmes.';

  @override
  String get profileLoadFailed => 'Impossible de charger le profil';

  @override
  String get profileInformationUnavailable =>
      'Impossible de récupérer les informations du profil.';

  @override
  String get informationLoading => 'Chargement des informations...';

  @override
  String get informationRefreshing => 'Actualisation des informations...';

  @override
  String get informationRefreshFailed =>
      'Impossible d’actualiser les informations';

  @override
  String get cachedDataDescription =>
      'Affichage des dernières informations récupérées.';

  @override
  String get retrying => 'Nouvelle tentative...';

  @override
  String accountIdentity(String id) {
    return 'Compte n° $id';
  }

  @override
  String get playerRank => 'Rang du joueur';

  @override
  String get totalXp => 'XP total';

  @override
  String get levelProgress => 'Progression du niveau';

  @override
  String get rankBronze => 'Bronze';

  @override
  String get rankSilver => 'Argent';

  @override
  String get rankGold => 'Or';

  @override
  String get rankPlatinum => 'Platine';

  @override
  String get rankDiamond => 'Diamant';

  @override
  String get rankMaster => 'Maître';

  @override
  String get rankGrandmaster => 'Grand maître';

  @override
  String get rankLegend => 'Légende';

  @override
  String get generalPerformance => 'Performance globale';

  @override
  String get puzzleStatistics => 'Statistiques des problèmes';

  @override
  String get totalSolvedPuzzles => 'Total de problèmes résolus';

  @override
  String get puzzleDistribution => 'Répartition des problèmes';

  @override
  String get solutionQuality => 'Qualité de résolution';

  @override
  String get perfectSolution => 'Résolution parfaite';

  @override
  String get noWrongSolution => 'Résolution sans erreur';

  @override
  String get noHintSolution => 'Résolution sans indice';

  @override
  String get hardPuzzleSolution => 'Problème difficile résolu';

  @override
  String get solutionQualityDescription =>
      'Un problème peut appartenir à plusieurs catégories de qualité de résolution.';

  @override
  String get solutionPerformance => 'Performance de résolution';

  @override
  String get averageSolutionTime => 'Temps moyen de résolution';

  @override
  String get averageWrongMoves => 'Nombre moyen de coups incorrects';

  @override
  String get emptyPerformanceDescription =>
      'Tes statistiques de performance apparaîtront ici après la résolution de ton premier problème.';

  @override
  String percentageValue(int percentage) {
    return '$percentage pour cent';
  }

  @override
  String dailyPercentage(String percentage) {
    return 'Quotidien $percentage';
  }

  @override
  String bonusPercentage(String percentage) {
    return 'Bonus $percentage';
  }

  @override
  String get achievementFirstSolveTitle => 'Premier pas';

  @override
  String get achievementFirstSolveDescription => 'Résous ton premier problème.';

  @override
  String get achievementDaily10Title => 'Bonne habitude';

  @override
  String get achievementDaily10Description => 'Résous 10 problèmes quotidiens.';

  @override
  String get achievementDaily50Title => 'Joueur régulier';

  @override
  String get achievementDaily50Description => 'Résous 50 problèmes quotidiens.';

  @override
  String get achievementDaily100Title => 'Centième victoire';

  @override
  String get achievementDaily100Description =>
      'Résous 100 problèmes quotidiens.';

  @override
  String get achievementDaily365Title => 'Un an devant l\'échiquier';

  @override
  String get achievementDaily365Description =>
      'Résous 365 problèmes quotidiens.';

  @override
  String get achievementStreak3Title => 'Série de trois jours';

  @override
  String get achievementStreak3Description => 'Atteins une série de 3 jours.';

  @override
  String get achievementStreak7Title => 'Série hebdomadaire';

  @override
  String get achievementStreak7Description => 'Atteins une série de 7 jours.';

  @override
  String get achievementStreak30Title => 'Série mensuelle';

  @override
  String get achievementStreak30Description => 'Atteins une série de 30 jours.';

  @override
  String get achievementStreak100Title => 'Discipline de fer';

  @override
  String get achievementStreak100Description =>
      'Atteins une série de 100 jours.';

  @override
  String get achievementBonus1Title => 'Tour supplémentaire';

  @override
  String get achievementBonus1Description =>
      'Résous ton premier problème bonus.';

  @override
  String get achievementBonus10Title => 'Chasseur de bonus';

  @override
  String get achievementBonus10Description => 'Résous 10 problèmes bonus.';

  @override
  String get achievementBonus50Title => 'Maître des bonus';

  @override
  String get achievementBonus50Description => 'Résous 50 problèmes bonus.';

  @override
  String get achievementPerfect1Title => 'Résolution impeccable';

  @override
  String get achievementPerfect1Description =>
      'Résous un problème sans erreur ni indice.';

  @override
  String get achievementPerfect10Title => 'Vision aiguisée';

  @override
  String get achievementPerfect10Description =>
      'Résous parfaitement 10 problèmes.';

  @override
  String get achievementPerfect50Title => 'Maître sans faute';

  @override
  String get achievementPerfect50Description =>
      'Résous parfaitement 50 problèmes.';

  @override
  String get achievementSolves25Title => 'Élève en tactique';

  @override
  String get achievementSolves25Description => 'Résous 25 problèmes.';

  @override
  String get achievementSolves250Title => 'Expert en tactique';

  @override
  String get achievementSolves250Description => 'Résous 250 problèmes.';

  @override
  String get achievementSolves1000Title => 'Machine à échecs';

  @override
  String get achievementSolves1000Description => 'Résous 1000 problèmes.';

  @override
  String get achievementXp500Title => 'Premier palier';

  @override
  String get achievementXp500Description => 'Gagne 500 XP.';

  @override
  String get achievementXp2500Title => 'Expérience';

  @override
  String get achievementXp2500Description => 'Gagne 2500 XP.';

  @override
  String get achievementXp10000Title => 'Vétéran';

  @override
  String get achievementXp10000Description => 'Gagne 10000 XP.';

  @override
  String get achievementXp50000Title => 'Légende';

  @override
  String get achievementXp50000Description => 'Gagne 50000 XP.';

  @override
  String get achievementHard1Title => 'Défi difficile';

  @override
  String get achievementHard1Description =>
      'Résous un problème de niveau 2001 ou supérieur.';

  @override
  String get achievementHard10Title => 'Inarrêtable';

  @override
  String get achievementHard10Description => 'Résous 10 problèmes difficiles.';

  @override
  String get achievementHard50Title => 'Maître tacticien';

  @override
  String get achievementHard50Description => 'Résous 50 problèmes difficiles.';

  @override
  String get achievementNoHint25Title => 'Fais confiance à ton instinct';

  @override
  String get achievementNoHint25Description =>
      'Résous 25 problèmes sans indice.';

  @override
  String get achievementNoWrong25Title => 'Sang-froid';

  @override
  String get achievementNoWrong25Description =>
      'Résous 25 problèmes sans erreur.';

  @override
  String get achievementMixed10Title => 'Joueur polyvalent';

  @override
  String get achievementMixed10Description =>
      'Résous 10 problèmes bonus et 10 problèmes quotidiens.';

  @override
  String get achievementStreak14Title => 'Série de deux semaines';

  @override
  String get achievementStreak14Description => 'Atteins une série de 14 jours.';

  @override
  String get achievementStreak60Title => 'Fidèle à l\'échiquier';

  @override
  String get achievementStreak60Description => 'Atteins une série de 60 jours.';

  @override
  String get achievementsLoading => 'Chargement des succès...';

  @override
  String get achievementsNotLoaded => 'Les succès ne sont pas encore chargés';

  @override
  String get achievementsLoadFailed => 'Impossible de charger les succès';

  @override
  String get achievementsRetryDescription =>
      'Réessaie pour récupérer les informations.';

  @override
  String get achievementsRefreshing => 'Actualisation des succès...';

  @override
  String get achievementsRefreshFailed => 'Impossible d\'actualiser les succès';

  @override
  String get noAchievementsYet => 'Aucun succès pour le moment.';

  @override
  String get allAchievementsUnlocked =>
      'Félicitations ! Tu as débloqué tous les succès.';

  @override
  String get achievementCollection => 'Collection de succès';

  @override
  String get unlockedAchievements => 'Succès débloqués';

  @override
  String get totalAchievementProgress => 'Progression globale des succès';

  @override
  String get filterAll => 'Tous';

  @override
  String get filterUnlocked => 'Débloqués';

  @override
  String get filterLocked => 'Verrouillés';

  @override
  String get allAchievements => 'Tous les succès';

  @override
  String get lockedAchievements => 'Succès verrouillés';

  @override
  String get noAchievementsFound => 'Aucun succès trouvé';

  @override
  String get noAchievementsToDisplay =>
      'Il n\'y a pas encore de succès à afficher.';

  @override
  String get noAchievementsUnlockedYet =>
      'Tu n\'as pas encore débloqué de succès';

  @override
  String get buildAchievementCollection =>
      'Résous des problèmes pour constituer ta collection !';

  @override
  String get noLockedAchievements => 'Aucun succès verrouillé';

  @override
  String get noAchievementsMatchFilter =>
      'Aucun succès ne correspond à ce filtre.';

  @override
  String get achievementProgress => 'Progression du succès';

  @override
  String get achievementUnlocked => 'Succès débloqué';

  @override
  String remainingAchievements(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count succès restent à découvrir.',
      one: '1 succès reste à découvrir.',
    );
    return '$_temp0';
  }

  @override
  String achievementUnlockedCount(int unlocked, int total) {
    return '$unlocked succès débloqués sur $total';
  }

  @override
  String achievementCompletionPercentage(int percentage) {
    return 'Terminé à $percentage pour cent';
  }

  @override
  String achievementCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count succès',
      one: '1 succès',
    );
    return '$_temp0';
  }

  @override
  String achievementUnlockedOn(String date) {
    return 'Débloqué : $date';
  }

  @override
  String get streakRewards => 'Récompenses de série';

  @override
  String get solutionStreak => 'Série de résolutions';

  @override
  String get keepStreakGoing => 'Continue ta série !';

  @override
  String get startNewStreak => 'Commence une nouvelle série !';

  @override
  String get statusActive => 'Active';

  @override
  String get statusInactive => 'Inactive';

  @override
  String get rewardUnlocked => 'Récompense obtenue';

  @override
  String get streakRewardsDescription =>
      'Résous les problèmes quotidiens plusieurs jours de suite pour prolonger ta série. Les récompenses de série ne peuvent être obtenues qu\'une seule fois par compte.';

  @override
  String streakTarget(int days) {
    return 'Série de $days jours';
  }

  @override
  String streakRemainingDays(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days jours restants',
      one: '1 jour restant',
    );
    return '$_temp0';
  }

  @override
  String streakRewardTarget(int days) {
    return 'Récompense de série de $days jours';
  }

  @override
  String streakRewardProgress(int completed, int target) {
    return '$completed / $target jours';
  }

  @override
  String get solutionHistory => 'Historique des résolutions';

  @override
  String get historyLoading => 'Chargement de l\'historique...';

  @override
  String get totalSolutionHistory => 'Historique complet des résolutions';

  @override
  String get solutionHistoryRefreshing =>
      'Actualisation de l\'historique des résolutions...';

  @override
  String get loadedHistoryRecords => 'Entrées de l\'historique chargées';

  @override
  String get nextRecordsLoading => 'Chargement des entrées suivantes...';

  @override
  String get nextPageLoadFailed => 'Impossible de charger la page suivante';

  @override
  String get solutionHistoryRefreshFailed =>
      'Impossible d\'actualiser l\'historique des résolutions';

  @override
  String get loadMore => 'Charger plus';

  @override
  String get allHistoryDisplayed =>
      'Tout l\'historique des résolutions est affiché.';

  @override
  String get solutionHistoryLoading =>
      'Chargement de l\'historique des résolutions...';

  @override
  String get solutionHistoryLoadFailed =>
      'Impossible de charger l\'historique des résolutions';

  @override
  String get noSolutionHistoryYet =>
      'Aucun historique de résolution pour le moment';

  @override
  String get solutionHistoryEmptyDescription =>
      'Tes entrées apparaîtront ici à mesure que tu résoudras des problèmes.';

  @override
  String get solutionHistoryNotLoaded =>
      'L\'historique des résolutions n\'est pas encore chargé';

  @override
  String get loadHistoryDescription =>
      'Charge ton historique pour consulter tes entrées.';

  @override
  String get score => 'Score';

  @override
  String get earnedXp => 'XP gagnée';

  @override
  String get hintAvailable => 'Indice : Oui';

  @override
  String get hintUnavailable => 'Indice : Non';

  @override
  String get puzzleThemes => 'Thèmes du problème';

  @override
  String get watchSolutionAgain => 'Revoir la solution';

  @override
  String totalSolutionRecords(String count) {
    return 'Nombre total de résolutions : $count';
  }

  @override
  String displayedHistoryRecords(String loaded, String total) {
    return '$loaded / $total entrées affichées';
  }

  @override
  String historyPageLoadFailed(int page) {
    return 'Impossible de charger la page $page';
  }

  @override
  String difficultyValue(String difficulty) {
    return 'Difficulté : $difficulty';
  }

  @override
  String puzzleRatingValue(int rating) {
    return 'Classement du problème : $rating';
  }

  @override
  String solutionDurationValue(String duration) {
    return 'Temps de résolution : $duration';
  }

  @override
  String wrongMoveCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count erreurs',
      one: '1 erreur',
    );
    return '$_temp0';
  }

  @override
  String get watchSolution => 'Voir la solution';

  @override
  String get flipBoard => 'Retourner l’échiquier';

  @override
  String get puzzleSolution => 'Solution du problème';

  @override
  String get whiteSide => 'Blancs';

  @override
  String get blackSide => 'Noirs';

  @override
  String get solvedWithWhite => 'Solution avec les blancs';

  @override
  String get solvedWithBlack => 'Solution avec les noirs';

  @override
  String get solverSide => 'Camp qui résout';

  @override
  String get initialPosition => 'Position initiale';

  @override
  String get finalPosition => 'Position finale';

  @override
  String get checkmate => 'Échec et mat';

  @override
  String get solutionCompleted => 'Solution terminée';

  @override
  String get previousMove => 'Coup précédent';

  @override
  String get nextMove => 'Coup suivant';

  @override
  String get pausePlayback => 'Mettre en pause';

  @override
  String get replayPlayback => 'Rejouer';

  @override
  String get playPlayback => 'Lire';

  @override
  String get playbackSpeed => 'Vitesse de lecture';

  @override
  String get moveList => 'Liste des coups';

  @override
  String get moveNumberHeader => 'N°';

  @override
  String get watchLoginRequired => 'Connecte-toi pour voir la solution.';

  @override
  String get watchLoadCancelled => 'Le chargement de la solution a été annulé.';

  @override
  String get watchLoadFailed => 'Impossible de charger la solution';

  @override
  String get watchInvalidPuzzle =>
      'La position ou la séquence de coups est invalide.';

  @override
  String get watchPositionFailed =>
      'Impossible d’afficher la position du problème.';

  @override
  String get watchDataNotFound =>
      'Les données de la solution sont introuvables.';

  @override
  String get watchPreparing => 'Préparation de la solution...';

  @override
  String get watchSolutionNotFound => 'Solution introuvable';

  @override
  String get watchSessionChanged => 'Session modifiée';

  @override
  String get watchSessionChangedDescription =>
      'Ta session a changé. Rouvre ton historique de solutions.';

  @override
  String get watchInformationNote =>
      'Cet écran présente la séquence correcte de résolution. La lecture ne modifie ni ton score, ni tes XP, ni ton historique de solutions.';

  @override
  String lastMoveValue(String move) {
    return 'Dernier coup : $move';
  }

  @override
  String moveCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count coups',
      one: '1 coup',
    );
    return '$_temp0';
  }

  @override
  String moveProgress(int current, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$total coups',
      one: '1 coup',
    );
    return '$current / $_temp0';
  }

  @override
  String chessTurn(String side) {
    String _temp0 = intl.Intl.selectLogic(side, {
      'white': 'Trait aux blancs',
      'black': 'Trait aux noirs',
      'other': 'Trait',
    });
    return '$_temp0';
  }

  @override
  String chessSideInCheck(String side) {
    String _temp0 = intl.Intl.selectLogic(side, {
      'white': 'Les blancs sont en échec',
      'black': 'Les noirs sont en échec',
      'other': 'En échec',
    });
    return '$_temp0';
  }

  @override
  String get themeAdvantage => 'Avantage';

  @override
  String get themeAnastasiaMate => 'Mat d\'Anastasie';

  @override
  String get themeArabianMate => 'Mat arabe';

  @override
  String get themeAttackingF2F7 => 'Attaque sur f2/f7';

  @override
  String get themeAttraction => 'Attraction';

  @override
  String get themeBackRankMate => 'Mat du couloir';

  @override
  String get themeBishopEndgame => 'Finale de fous';

  @override
  String get themeBodenMate => 'Mat de Boden';

  @override
  String get themeCapturingDefender => 'Capture du défenseur';

  @override
  String get themeCastling => 'Roque';

  @override
  String get themeClearance => 'Libération';

  @override
  String get themeCrushing => 'Avantage écrasant';

  @override
  String get themeDefensiveMove => 'Coup défensif';

  @override
  String get themeDeflection => 'Déviation';

  @override
  String get themeDiscoveredAttack => 'Attaque à la découverte';

  @override
  String get themeDoubleBishopMate => 'Mat des deux fous';

  @override
  String get themeDoubleCheck => 'Échec double';

  @override
  String get themeDovetailMate => 'Mat en queue d\'hirondelle';

  @override
  String get themeEnPassant => 'Prise en passant';

  @override
  String get themeEndgame => 'Finale';

  @override
  String get themeEquality => 'Égalité';

  @override
  String get themeExposedKing => 'Roi exposé';

  @override
  String get themeFork => 'Fourchette';

  @override
  String get themeHangingPiece => 'Pièce en prise';

  @override
  String get themeHookMate => 'Mat du crochet';

  @override
  String get themeInterference => 'Interception';

  @override
  String get themeIntermezzo => 'Coup intermédiaire';

  @override
  String get themeKingsideAttack => 'Attaque à l\'aile roi';

  @override
  String get themeKnightEndgame => 'Finale de cavaliers';

  @override
  String get themeLong => 'Solution longue';

  @override
  String get themeMaster => 'Partie de maître';

  @override
  String get themeMasterVsMaster => 'Maître contre maître';

  @override
  String get themeMate => 'Échec et mat';

  @override
  String get themeMateIn1 => 'Mat en 1';

  @override
  String get themeMateIn2 => 'Mat en 2';

  @override
  String get themeMateIn3 => 'Mat en 3';

  @override
  String get themeMateIn4 => 'Mat en 4';

  @override
  String get themeMateIn5 => 'Mat en 5 coups ou plus';

  @override
  String get themeMiddlegame => 'Milieu de partie';

  @override
  String get themeOneMove => 'Un coup';

  @override
  String get themeOpening => 'Ouverture';

  @override
  String get themePawnEndgame => 'Finale de pions';

  @override
  String get themePin => 'Clouage';

  @override
  String get themePromotion => 'Promotion';

  @override
  String get themeQueenEndgame => 'Finale de dames';

  @override
  String get themeQueenRookEndgame => 'Finale de dames et de tours';

  @override
  String get themeQueensideAttack => 'Attaque à l\'aile dame';

  @override
  String get themeQuietMove => 'Coup tranquille';

  @override
  String get themeRookEndgame => 'Finale de tours';

  @override
  String get themeSacrifice => 'Sacrifice';

  @override
  String get themeShort => 'Solution courte';

  @override
  String get themeSkewer => 'Enfilade';

  @override
  String get themeSmotheredMate => 'Mat à l\'étouffée';

  @override
  String get themeSuperGM => 'Partie de super grand maître';

  @override
  String get themeTrappedPiece => 'Pièce piégée';

  @override
  String get themeUnderPromotion => 'Sous-promotion';

  @override
  String get themeVeryLong => 'Solution très longue';

  @override
  String get themeXRayAttack => 'Attaque aux rayons X';

  @override
  String get themeZugzwang => 'Zugzwang';

  @override
  String get apiInvalidCredentials =>
      'Adresse e-mail ou mot de passe incorrect.';

  @override
  String get apiAuthenticationRequired =>
      'Connecte-toi pour effectuer cette action.';

  @override
  String get apiSessionExpired => 'Ta session a expiré. Reconnecte-toi.';

  @override
  String get apiSessionRefreshFailed =>
      'Ta session n\'a pas pu être renouvelée. Réessaie.';

  @override
  String get apiForbidden =>
      'Tu n\'as pas l\'autorisation d\'effectuer cette action.';

  @override
  String get apiInvalidUsername => 'Nom d\'utilisateur invalide.';

  @override
  String get apiUsernameAlreadyExists =>
      'Ce nom d\'utilisateur est déjà utilisé.';

  @override
  String get apiEmailAlreadyExists => 'Cette adresse e-mail est déjà utilisée.';

  @override
  String get apiInvalidCountryCode => 'Le pays sélectionné est invalide.';

  @override
  String get apiEmailMismatch =>
      'L\'adresse e-mail ne correspond pas au compte.';

  @override
  String get apiVerificationCodeInvalid =>
      'Le code de vérification est invalide ou a expiré.';

  @override
  String get apiEmailDeliveryFailed =>
      'L\'e-mail n\'a pas pu être envoyé. Réessaie plus tard.';

  @override
  String get apiPasswordResetCodeInvalid =>
      'Le code de réinitialisation est invalide ou a expiré.';

  @override
  String get apiGoogleEmailNotVerified =>
      'L\'adresse e-mail de ton compte Google n\'est pas vérifiée.';

  @override
  String get apiGoogleUnavailable =>
      'La connexion avec Google est temporairement indisponible. Réessaie plus tard.';

  @override
  String get apiGoogleEmailMismatch =>
      'L\'adresse e-mail du compte Google ne correspond pas.';

  @override
  String get apiGoogleAlreadyLinked =>
      'Le compte Google est déjà associé à un compte.';

  @override
  String get apiInvalidGoogleToken =>
      'L\'authentification Google a échoué. Réessaie.';

  @override
  String get apiGoogleAccountMismatch =>
      'Le compte Google sélectionné ne correspond pas.';

  @override
  String get apiPuzzleSessionRequired =>
      'Une session de problème valide est nécessaire.';

  @override
  String get apiPuzzleSessionNotFound =>
      'La session du problème est introuvable.';

  @override
  String get apiPuzzleSessionNotCompleted =>
      'La session du problème n\'est pas encore terminée.';

  @override
  String get apiInvalidMove => 'Coup invalide.';

  @override
  String get apiInvalidMoveIndex => 'La séquence de coups est invalide.';

  @override
  String get apiInvalidClientIdentity =>
      'L\'identité de l\'appareil n\'a pas pu être validée. Réessaie.';

  @override
  String get apiInvalidPuzzleMoves =>
      'La séquence de coups du problème est invalide.';

  @override
  String get apiBonusNotFound => 'Le problème bonus est introuvable.';

  @override
  String get apiBonusAlreadySolved => 'Le problème bonus a déjà été résolu.';

  @override
  String get apiBonusNotStarted =>
      'Le problème bonus n\'a pas encore été lancé.';

  @override
  String get apiBonusNotSolved =>
      'Le problème bonus n\'a pas encore été résolu.';

  @override
  String get apiBonusAttemptNotFound => 'La tentative bonus est introuvable.';

  @override
  String get apiInvalidLeaderboardPeriod =>
      'La période de classement sélectionnée est invalide.';

  @override
  String get apiLeaderboardRangeTooLarge =>
      'La période sélectionnée est trop longue.';

  @override
  String get apiResourceNotFound =>
      'Les informations demandées sont introuvables.';

  @override
  String get apiInternalServerError =>
      'Une erreur du serveur est survenue. Réessaie plus tard.';

  @override
  String get apiRateLimitExceeded =>
      'Trop de requêtes. Patiente un instant et réessaie.';

  @override
  String get apiTimeout => 'Le délai de la requête a expiré. Réessaie.';

  @override
  String get apiInvalidResponse =>
      'Une réponse invalide a été reçue du serveur. Réessaie.';

  @override
  String get apiRequestCancelled => 'La requête a été annulée.';

  @override
  String get apiAuthenticationFailed =>
      'Ta session n\'a pas pu être authentifiée. Réessaie.';

  @override
  String get accountSecurity => 'Compte et sécurité';

  @override
  String get accountManagement => 'Gestion du compte';

  @override
  String get accountDeletionCodeDescription =>
      'Saisis le code de vérification à 6 chiffres envoyé à ton adresse e-mail enregistrée pour supprimer ton compte.';

  @override
  String get accountDeletionSendCode => 'Envoyer le code de vérification';

  @override
  String get accountDeletionResendCode => 'Renvoyer le code';

  @override
  String get accountDeletionCodeSent =>
      'Un code de vérification a été envoyé à ton adresse e-mail.';

  @override
  String get accountDeletionCodeLabel => 'Code de vérification';

  @override
  String get accountDeletionCodeValidity =>
      'Le code de vérification est valable pendant 5 minutes.';

  @override
  String get accountDeletionCodeRequired =>
      'Saisis le code de vérification à 6 chiffres.';

  @override
  String get accountDeletionCodeInvalid =>
      'Le code de vérification est incorrect ou a expiré.';

  @override
  String get accountDeletionCodeCooldown =>
      'Attends 60 secondes avant de demander un nouveau code.';

  @override
  String get accountDeletionCodeAttemptLimit =>
      'Trop de tentatives incorrectes. Réessaie après l\'expiration du code.';

  @override
  String get accountDeletionEmailVerificationRequired =>
      'Tu dois vérifier ton adresse e-mail avant de supprimer ton compte.';

  @override
  String get accountDeletionNotAllowed =>
      'La suppression par code de vérification n\'est pas disponible pour ce compte.';

  @override
  String get accountDeletionSendingCode => 'Envoi du code...';

  @override
  String get accountDeletionDeleting => 'Suppression du compte...';

  @override
  String get accountDeletionPasswordLocked =>
      'Trop de tentatives de mot de passe incorrectes. La suppression du compte est bloquée pendant 30 minutes. Veuillez réessayer plus tard.';

  @override
  String get scoreDepleted => 'Score épuisé !';

  @override
  String get scoreDepletedDescription =>
      'Ta session a pris fin car ton score a atteint zéro.';

  @override
  String get changeEmail => 'Modifier l’adresse e-mail';

  @override
  String get emailChangeSuccess =>
      'Adresse e-mail modifiée. Veuillez vous reconnecter.';

  @override
  String get emailVerificationSuccess =>
      'Adresse e-mail vérifiée. Vous pouvez maintenant vous connecter.';

  @override
  String get invalidEmailChangeInput =>
      'Saisissez une adresse e-mail valide et votre mot de passe actuel.';

  @override
  String get mandatoryEmailVerification =>
      'Vérifiez votre adresse e-mail pour terminer votre inscription.';

  @override
  String get newEmail => 'Nouvelle adresse e-mail';

  @override
  String get apiEmailAlreadyVerified =>
      'Cette adresse e-mail est déjà vérifiée.';

  @override
  String get apiEmailChangeRequestNotFound =>
      'Aucune demande de modification d’adresse e-mail en attente.';

  @override
  String get apiEmailChangeSendLimitExceeded =>
      'La limite d’envoi des codes de modification a été atteinte.';

  @override
  String get apiEmailUnchanged =>
      'La nouvelle adresse e-mail doit être différente de l’adresse actuelle.';

  @override
  String get apiEmailVerificationAttemptsExceeded =>
      'Trop de tentatives incorrectes. Demandez un nouveau code.';

  @override
  String get apiEmailVerificationCodeExpired =>
      'Le code de vérification a expiré.';

  @override
  String get apiEmailVerificationResendCooldown =>
      'Attendez au moins 60 secondes avant de demander un nouveau code.';

  @override
  String get apiEmailVerificationResendLimit =>
      'La limite de renvoi du code a été atteinte.';

  @override
  String get apiEmailVerificationSendLimitExceeded =>
      'La limite d’envoi des codes de vérification a été atteinte.';

  @override
  String get apiGoogleEmailChangeNotAllowed =>
      'Les comptes associés à Google ne peuvent pas modifier leur adresse e-mail.';

  @override
  String get apiRegistrationEmailRateLimitExceeded =>
      'Trop de demandes de codes d’inscription. Réessayez plus tard.';

  @override
  String get apiRegistrationTicketInvalidOrExpired =>
      'Votre demande d’inscription est invalide ou a expiré. Inscrivez-vous à nouveau.';

  @override
  String get apiEmailVerificationRequired =>
      'Vous devez vérifier votre adresse e-mail pour continuer.';

  @override
  String get rushTitle => 'Marathon de problèmes';

  @override
  String get rushDashboard => 'Tableau de bord du marathon';

  @override
  String get rushDescription =>
      'Résous autant de problèmes que possible avant la fin du temps.';

  @override
  String get rushStart => 'Commencer';

  @override
  String get rushMistakes => 'Erreurs';

  @override
  String get rushRemainingMistakes => 'Erreurs restantes';

  @override
  String get rushSolved => 'Problème résolu !';

  @override
  String get rushWaitingResult => 'En attente du résultat du serveur...';

  @override
  String get rushRetryMove => 'Renvoyer le coup';

  @override
  String get rushRecoverSession => 'Récupérer la session';

  @override
  String get rushRecoverPrevious => 'Récupérer la session précédente';

  @override
  String get rushTimeExpired => 'Temps écoulé !';

  @override
  String get rushMistakeLimit => 'Limite d’erreurs atteinte';

  @override
  String get rushPoolExhausted => 'Tous les problèmes disponibles terminés';

  @override
  String get rushLeaveTitle => 'Quitter la partie ?';

  @override
  String get rushLeaveBody =>
      'Votre partie de Puzzle Rush prendra fin et votre score ne sera pas ajouté au classement.';

  @override
  String get rushLeaveContinue => 'Continuer à jouer';

  @override
  String get rushLeaveConfirm => 'Quitter la partie';

  @override
  String get rushLeaveFailed =>
      'Impossible de terminer la session. Veuillez réessayer.';

  @override
  String get rushAbandoned => 'Session abandonnée';

  @override
  String get rushFinalScore => 'Score final';

  @override
  String get rushPlayAgain => 'Rejouer';

  @override
  String get rushRankings => 'Classements';

  @override
  String get rushHistory => 'Historique';

  @override
  String get rushLoadFailed => 'Impossible de charger les données.';

  @override
  String get rushNoStatistics => 'Aucune statistique disponible.';

  @override
  String get rushGamesPlayed => 'Parties jouées';

  @override
  String get rushBestScore => 'Meilleur score';

  @override
  String get rushSolvedPuzzles => 'Problèmes résolus';

  @override
  String get rushWrongMoves => 'Coups incorrects';

  @override
  String get rushAverageScore => 'Score moyen';

  @override
  String get rushNoHistory => 'Aucune partie de marathon terminée.';

  @override
  String get rushOpenFailed => 'Impossible d’ouvrir le marathon.';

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
    return 'Erreurs : $count';
  }

  @override
  String rushScoreValue(int score) {
    return 'Score : $score';
  }

  @override
  String get gameModes => 'Modes de jeu';

  @override
  String get practiceDescription =>
      'Résolvez des problèmes sans limite de temps.';

  @override
  String get practiceTitle => 'Entraînement';

  @override
  String get gameModeOpenFailed => 'Impossible d’ouvrir le mode de jeu.';

  @override
  String get practiceStatistics => 'Statistiques d’entraînement';

  @override
  String get practiceImprove => 'Améliorez votre jeu';

  @override
  String get practiceDifficulty => 'Difficulté';

  @override
  String get practiceAny => 'Tous niveaux';

  @override
  String get practiceBeginner => 'Débutant';

  @override
  String get practiceEasy => 'Facile';

  @override
  String get practiceIntermediate => 'Intermédiaire';

  @override
  String get practiceHard => 'Difficile';

  @override
  String get practiceExpert => 'Expert';

  @override
  String get practiceMaster => 'Maître';

  @override
  String get practiceStart => 'Commencer';

  @override
  String get practiceSolved => 'Résolu';

  @override
  String get practiceMistakes => 'Erreurs';

  @override
  String get practiceHints => 'Indices';

  @override
  String get practiceWrongMove => 'Coup incorrect';

  @override
  String get practicePuzzleSolved => 'Problème résolu !';

  @override
  String get practicePuzzleSkipped => 'Problème ignoré';

  @override
  String get practiceHint => 'Indice';

  @override
  String get practiceSolution => 'Solution';

  @override
  String get practiceSkip => 'Passer';

  @override
  String get practiceShowSolution => 'Afficher la solution';

  @override
  String get practiceNextPuzzle => 'Problème suivant';

  @override
  String get practiceFinish => 'Terminer';

  @override
  String get practiceCancel => 'Annuler';

  @override
  String get practiceConfirm => 'Confirmer';

  @override
  String get practiceSkipQuestion => 'Passer ce problème ?';

  @override
  String get practiceSkipMessage => 'Ce problème sera marqué comme ignoré.';

  @override
  String get practiceRevealQuestion => 'Afficher la solution ?';

  @override
  String get practiceRevealMessage => 'La solution sera marquée comme révélée.';

  @override
  String get practiceFinishQuestion => 'Terminer l’entraînement ?';

  @override
  String get practiceFinishMessage => 'Votre session actuelle prendra fin.';

  @override
  String get practiceRequestFailed => 'Impossible de terminer la demande.';

  @override
  String get practiceRecover => 'Récupérer la session';

  @override
  String get practiceChangePreferences => 'Modifier les préférences';

  @override
  String get practiceCompleted => 'Entraînement terminé';

  @override
  String get practiceTotalAttempts => 'Total des tentatives';

  @override
  String get practicePerfectPuzzles => 'Résolutions parfaites';

  @override
  String get practiceSkippedPuzzles => 'Problèmes ignorés';

  @override
  String get practiceRevealedSolutions => 'Solutions révélées';

  @override
  String get practiceCorrectMoves => 'Coups corrects';

  @override
  String get practiceAgain => 'Recommencer';

  @override
  String get practiceSignIn => 'Connectez-vous pour voir vos statistiques.';

  @override
  String get practiceOverview => 'Vue d’ensemble';

  @override
  String get practiceThemes => 'Thèmes';

  @override
  String get practiceHistory => 'Historique';

  @override
  String get practiceLoadFailed => 'Impossible de charger les données.';

  @override
  String get practiceNoStats => 'Aucune statistique disponible.';

  @override
  String get practiceSolvedPuzzles => 'Problèmes résolus';

  @override
  String get practiceWrongMoves => 'Coups incorrects';

  @override
  String get practiceHintsUsed => 'Indices utilisés';

  @override
  String get practiceAverageTime => 'Temps moyen de résolution';

  @override
  String get practiceTotalTime => 'Durée totale d’entraînement';

  @override
  String get practiceAccuracy => 'Précision';

  @override
  String get practiceSolveRate => 'Taux de résolution';

  @override
  String get practiceNoThemeStats => 'Aucune statistique par thème.';

  @override
  String get practiceStrongest => 'Thèmes les mieux maîtrisés';

  @override
  String get practiceWeakest => 'Thèmes à améliorer';

  @override
  String get practiceMorePuzzles => 'Résolvez davantage de problèmes.';

  @override
  String get practiceMinimumAttempts => 'Tentatives minimales par thème';

  @override
  String get practiceAllThemeStats => 'Toutes les statistiques par thème';

  @override
  String get practiceAttempts => 'Tentatives';

  @override
  String get practicePerfect => 'Parfait';

  @override
  String get practiceAll => 'Tous';

  @override
  String get practiceSkipped => 'Ignoré';

  @override
  String get practiceRevealed => 'Solution révélée';

  @override
  String get practiceNoHistory => 'Aucun historique pour le moment.';

  @override
  String get practicePreviousPage => 'Page précédente';

  @override
  String get practiceNextPage => 'Page suivante';

  @override
  String get practicePage => 'Page';

  @override
  String get practiceRating => 'Classement';

  @override
  String get practicePuzzleThemes => 'Thèmes des problèmes';

  @override
  String get practiceAllThemes => 'Tous les thèmes';

  @override
  String get practiceClearSelection => 'Effacer la sélection';

  @override
  String get practiceThemesFailed => 'Impossible de charger les thèmes.';

  @override
  String get practiceSearchThemes => 'Rechercher des thèmes';

  @override
  String get practiceNoThemes => 'Aucun thème trouvé.';

  @override
  String get practiceRefresh => 'Actualiser';

  @override
  String get practiceRetry => 'Réessayer';

  @override
  String get socialFriends => 'Amis';

  @override
  String get socialFindFriends => 'Trouver des amis';

  @override
  String get socialRequests => 'Demandes';

  @override
  String get socialRankings => 'Classement';

  @override
  String get socialSettings => 'Paramètres sociaux';

  @override
  String get socialBlockedUsers => 'Utilisateurs bloqués';

  @override
  String get socialPrivacy => 'Confidentialité';

  @override
  String get socialSignInRequired =>
      'Connectez-vous pour utiliser les fonctions sociales.';

  @override
  String get socialSessionChanged =>
      'Session modifiée. Veuillez rouvrir cette page.';

  @override
  String get socialUnblockQuestion => 'Débloquer cet utilisateur ?';

  @override
  String get socialUnblock => 'Débloquer';

  @override
  String get socialUnblocked => 'Utilisateur débloqué.';

  @override
  String get socialUnblockFailed => 'Impossible de débloquer cet utilisateur.';

  @override
  String get socialRefresh => 'Actualiser';

  @override
  String get socialNoBlockedUsers => 'Aucun utilisateur bloqué.';

  @override
  String get socialBlockedLoadFailed =>
      'Impossible de charger les utilisateurs bloqués.';

  @override
  String get socialLoadMore => 'Charger plus';

  @override
  String socialBlockedOn(String date) {
    return 'Bloqué le $date';
  }

  @override
  String get socialDailyPuzzle => 'Puzzle quotidien';

  @override
  String get socialPuzzleRush => 'Puzzle Rush';

  @override
  String get socialThreeMinutes => '3 min';

  @override
  String get socialFiveMinutes => '5 min';

  @override
  String get socialPeriod => 'Période';

  @override
  String get socialDaily => 'Quotidien';

  @override
  String get socialWeekly => 'Hebdomadaire';

  @override
  String get socialMonthly => 'Mensuel';

  @override
  String get socialAllTime => 'Depuis toujours';

  @override
  String socialSolvedCount(int count) {
    return '$count résolus';
  }

  @override
  String get socialRankingsLoadFailed => 'Impossible de charger le classement.';

  @override
  String get socialNoRankings => 'Aucune donnée de classement.';

  @override
  String get socialNoFriends => 'Tu n\'as pas encore d\'amis.';

  @override
  String get socialFriendsLoadFailed => 'Impossible de charger les amis.';

  @override
  String socialFriendsSince(String date) {
    return 'Amis depuis le $date';
  }

  @override
  String get socialOperationCompleted => 'Opération terminée.';

  @override
  String get socialOperationFailed => 'Impossible de terminer l\'opération.';

  @override
  String socialSentAt(String date) {
    return 'Envoyé : $date';
  }

  @override
  String socialExpiresAt(String date) {
    return 'Expire : $date';
  }

  @override
  String get socialAccept => 'Accepter';

  @override
  String get socialReject => 'Refuser';

  @override
  String get socialRejectQuestion => 'Refuser la demande ?';

  @override
  String get socialCancelRequestQuestion => 'Annuler la demande ?';

  @override
  String get socialCancelRequest => 'Annuler la demande';

  @override
  String get socialIncoming => 'Reçues';

  @override
  String get socialOutgoing => 'Envoyées';

  @override
  String get socialRequestsLoadFailed => 'Impossible de charger les demandes.';

  @override
  String get socialNoIncoming => 'Aucune demande reçue.';

  @override
  String get socialNoOutgoing => 'Aucune demande envoyée.';

  @override
  String get socialSearchUsername => 'Rechercher un utilisateur';

  @override
  String get socialClearSearch => 'Effacer la recherche';

  @override
  String get socialSearchFailed => 'Impossible de rechercher des utilisateurs.';

  @override
  String get socialSearchPrompt => 'Recherche un nom d\'utilisateur.';

  @override
  String get socialNoUsers => 'Aucun utilisateur trouvé.';

  @override
  String get socialEveryone => 'Tout le monde';

  @override
  String get socialFriendsOnly => 'Amis uniquement';

  @override
  String get socialNobody => 'Personne';

  @override
  String get socialPrivacySaved => 'Paramètres de confidentialité enregistrés.';

  @override
  String get socialPrivacySaveFailed =>
      'Impossible d\'enregistrer les paramètres de confidentialité.';

  @override
  String get socialPrivacyLoadFailed =>
      'Impossible de charger les paramètres de confidentialité.';

  @override
  String get socialPrivacyDescription => 'Choisis qui peut interagir avec toi.';

  @override
  String get socialFriendRequests => 'Demandes d\'amitié';

  @override
  String get socialMessages => 'Messages';

  @override
  String get socialBattleInvitations => 'Invitations au duel';

  @override
  String get socialOnlineStatus => 'Statut en ligne';

  @override
  String get socialLastSeen => 'Dernière connexion';

  @override
  String get socialSaveChanges => 'Enregistrer les modifications';

  @override
  String get socialDiscardChanges => 'Annuler les modifications';

  @override
  String get socialBlockQuestion => 'Bloquer cet utilisateur ?';

  @override
  String socialBlockDescription(String username) {
    return 'Bloquer $username ? Tes interactions avec cet utilisateur seront limitées.';
  }

  @override
  String get socialBlock => 'Bloquer';

  @override
  String get socialReportSubmitted => 'Signalement envoyé.';

  @override
  String get socialNotFriends => 'Pas amis';

  @override
  String get socialRequestSent => 'Demande envoyée';

  @override
  String get socialIncomingRequest => 'Demande reçue';

  @override
  String get socialBlocked => 'Bloqué';

  @override
  String get socialUnavailable => 'Indisponible';

  @override
  String get socialOffline => 'Hors ligne';

  @override
  String get socialOnline => 'En ligne';

  @override
  String get socialInGame => 'En jeu';

  @override
  String get socialStatusUnavailable => 'Statut indisponible';

  @override
  String get socialSendFriendRequest => 'Envoyer une demande d\'amitié';

  @override
  String get socialAcceptRequest => 'Accepter la demande';

  @override
  String get socialRejectRequest => 'Refuser la demande';

  @override
  String get socialRemoveFriendQuestion => 'Supprimer cet ami ?';

  @override
  String get socialRemove => 'Supprimer';

  @override
  String get socialRemoveFriend => 'Supprimer cet ami';

  @override
  String get socialBlockUser => 'Bloquer l\'utilisateur';

  @override
  String get socialReportUser => 'Signaler l\'utilisateur';

  @override
  String get socialHarassment => 'Harcèlement';

  @override
  String get socialSpam => 'Spam';

  @override
  String get socialInappropriateContent => 'Contenu inapproprié';

  @override
  String get socialImpersonation => 'Usurpation d\'identité';

  @override
  String get socialCheating => 'Triche';

  @override
  String get socialOther => 'Autre';

  @override
  String get socialReportCooldown => 'Tu as récemment signalé cet utilisateur.';

  @override
  String get socialReportFailed => 'Impossible d\'envoyer le signalement.';

  @override
  String get socialReportReason => 'Motif du signalement';

  @override
  String get socialDescriptionRequired => 'Description (obligatoire)';

  @override
  String get socialDescriptionOptional => 'Description (facultative)';

  @override
  String get socialProvideDescription => 'Veuillez fournir une description.';

  @override
  String get socialDescriptionTooLong => 'La description est trop longue.';

  @override
  String get socialSubmitReport => 'Envoyer le signalement';

  @override
  String get messagingOperationFailedRetry =>
      'Échec de l’opération. Veuillez réessayer.';

  @override
  String get messagingOperationFailed => 'Échec de l’opération';

  @override
  String get messagingCancel => 'Annuler';

  @override
  String get messagingConfirm => 'Confirmer';

  @override
  String get messagingEditMessage => 'Modifier le message';

  @override
  String get messagingSave => 'Enregistrer';

  @override
  String get messagingReportMessage => 'Signaler le message';

  @override
  String get messagingHarassment => 'Harcèlement';

  @override
  String get messagingSpam => 'Spam';

  @override
  String get messagingInappropriateContent => 'Contenu inapproprié';

  @override
  String get messagingThreat => 'Menace';

  @override
  String get messagingOther => 'Autre';

  @override
  String get messagingDescription => 'Description';

  @override
  String get messagingReport => 'Signaler';

  @override
  String get messagingDeleteEveryoneQuestion => 'Supprimer pour tous ?';

  @override
  String get messagingDeleteEveryoneDescription =>
      'Ce message sera supprimé pour les deux utilisateurs.';

  @override
  String get messagingDeleteSelfQuestion => 'Supprimer pour moi ?';

  @override
  String get messagingDeleteSelfDescription =>
      'Ce message sera masqué dans votre conversation.';

  @override
  String get messagingReportSubmitted => 'Signalement envoyé';

  @override
  String get messagingClearQuestion => 'Effacer la conversation ?';

  @override
  String get messagingClearDescription =>
      'Votre historique actuel sera masqué.';

  @override
  String get messagingRefresh => 'Actualiser';

  @override
  String get messagingMute => 'Mettre en sourdine';

  @override
  String get messagingUnmute => 'Réactiver le son';

  @override
  String get messagingClearConversation => 'Effacer la conversation';

  @override
  String get messagingConversationLoadFailed =>
      'Impossible de charger la conversation. Réessayer';

  @override
  String get messagingApprovalRequired =>
      'Votre premier message peut nécessiter une approbation.';

  @override
  String get messagingDiscardQuestion => 'Abandonner le message en attente ?';

  @override
  String get messagingDiscardDescription =>
      'Les nouvelles tentatives seront arrêtées. Le message a peut-être déjà atteint le serveur.';

  @override
  String get messagingMessagesLoadFailed =>
      'Impossible de charger les messages. Réessayer';

  @override
  String get messagingLoadOlder => 'Charger les anciens messages';

  @override
  String get messagingNoMessagesYet => 'Aucun message pour le moment';

  @override
  String get messagingRestorePending => 'Restaurer les messages en attente';

  @override
  String get messagingSessionChanged => 'Session modifiée';

  @override
  String get messagingRequests => 'Demandes de message';

  @override
  String get messagingNoConversations => 'Aucune conversation';

  @override
  String get messagingConversation => 'Conversation';

  @override
  String get messagingLoading => 'Chargement...';

  @override
  String get messagingLoadMore => 'Charger plus';

  @override
  String get messagingIncoming => 'Reçues';

  @override
  String get messagingOutgoing => 'Envoyées';

  @override
  String get messagingRequestsLoadFailed =>
      'Impossible de charger les demandes. Réessayer';

  @override
  String get messagingNoRequests => 'Aucune demande de message';

  @override
  String get messagingAccept => 'Accepter';

  @override
  String get messagingReject => 'Refuser';

  @override
  String get messagingCancelRequest => 'Annuler la demande';

  @override
  String get messagingUnavailableUser => 'Utilisateur indisponible';

  @override
  String get messagingNoMessages => 'Aucun message';

  @override
  String get messagingMessageDeleted => 'Message supprimé';

  @override
  String get messagingSystemMessage => 'Message système';

  @override
  String get messagingDeleteEveryone => 'Supprimer pour tous';

  @override
  String get messagingDeleteSelf => 'Supprimer pour moi';

  @override
  String get messagingEdited => 'Modifié';

  @override
  String get messagingWriteMessage => 'Écrire un message';

  @override
  String get messagingSend => 'Envoyer';

  @override
  String get messagingSending => 'Envoi...';

  @override
  String get messagingPendingDelivery => 'Envoi en attente';

  @override
  String get messagingRetry => 'Réessayer';

  @override
  String get messagingDiscard => 'Abandonner';

  @override
  String get messagingTyping => 'Écrit...';

  @override
  String get navigationMore => 'Plus';

  @override
  String get battleTitle => 'Duel';

  @override
  String get battleWhiteToMove => 'Aux blancs de jouer';

  @override
  String get battleBlackToMove => 'Aux noirs de jouer';

  @override
  String get battleStatistics => 'Statistiques de duel';

  @override
  String get battleChallenge => 'Défiez votre adversaire';

  @override
  String get battleChallengeDescription =>
      'Marquez plus de points que votre adversaire avant la fin du temps.';

  @override
  String get battleThreeMinutes => '3 minutes';

  @override
  String get battleFiveMinutes => '5 minutes';

  @override
  String get battleFindOpponent => 'Trouver un adversaire';

  @override
  String get battleInvitations => 'Invitations de duel';

  @override
  String get battleRankedGames => 'Parties classées';

  @override
  String get battleRankedSection => 'Parties classées';

  @override
  String get battleWins => 'Victoires';

  @override
  String get battleLosses => 'Défaites';

  @override
  String get battleDraws => 'Nuls';

  @override
  String get battleFriendlyGames => 'Parties amicales';

  @override
  String get battleRankedFriendlyGames => 'Parties amicales classées';

  @override
  String get battleWinStreak => 'Série de victoires';

  @override
  String get battleBestStreak => 'Meilleure série';

  @override
  String get battleStreaksSection => 'Séries et parties amicales';

  @override
  String get battlePuzzlePerformance => 'Performance des problèmes';

  @override
  String get battleSolvedPuzzles => 'Problèmes résolus';

  @override
  String get battleSkippedPuzzles => 'Problèmes passés';

  @override
  String get battleWrongMoves => 'Coups incorrects';

  @override
  String get battleCorrectMoves => 'Coups corrects';

  @override
  String get battleHistory => 'Historique des parties';

  @override
  String get battleAllMatches => 'Toutes les parties';

  @override
  String get battleClearFilter => 'Effacer le filtre';

  @override
  String get battleNoMatches => 'Aucune partie trouvée.';

  @override
  String get battleLoadMore => 'Afficher plus';

  @override
  String get battleCompleted => 'Partie terminée';

  @override
  String get battleYou => 'Vous';

  @override
  String get battleOpponent => 'Adversaire';

  @override
  String get battleSolved => 'Résolus';

  @override
  String get battleWrong => 'Erreurs';

  @override
  String get battleSkipped => 'Passés';

  @override
  String get battlePeakRating => 'Meilleur Elo';

  @override
  String get battleWinRate => 'Taux de victoire';

  @override
  String get battleRatingChange => 'Variation Elo';

  @override
  String get battleCurrentRating => 'Elo actuel';

  @override
  String get battleRatingPending => 'Finalisation du classement Elo...';
}
