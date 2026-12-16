// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Spanish Castilian (`es`).
class AppLocalizationsEs extends AppLocalizations {
  AppLocalizationsEs([String locale = 'es']) : super(locale);

  @override
  String get playingWhite => 'Juegas con blancas';

  @override
  String get playingBlack => 'Juegas con negras';

  @override
  String get checkingMove => 'Comprobando la acción…';

  @override
  String get appName => 'Checkrix';

  @override
  String get language => 'Idioma';

  @override
  String get selectLanguage => 'Seleccionar idioma';

  @override
  String get cancel => 'Cancelar';

  @override
  String get confirm => 'Confirmar';

  @override
  String get save => 'Guardar';

  @override
  String get close => 'Cerrar';

  @override
  String get loading => 'Cargando...';

  @override
  String get retry => 'Reintentar';

  @override
  String get home => 'Inicio';

  @override
  String get puzzle => 'Problema';

  @override
  String get leaderboard => 'Clasificación';

  @override
  String get profile => 'Perfil';

  @override
  String get settings => 'Ajustes';

  @override
  String get systemLanguage => 'Idioma del sistema';

  @override
  String get systemLanguageDescription => 'Usar el idioma del dispositivo';

  @override
  String get languageChangeFailed => 'No se pudo cambiar el idioma.';

  @override
  String get appSlogan => 'Checkrix - Piensa. Resuelve. Domina.';

  @override
  String get refreshStatistics => 'Actualizar estadísticas';

  @override
  String get yourStatistics => 'Tus estadísticas';

  @override
  String get statisticsSubtitle => 'Tu progreso en el ajedrez';

  @override
  String get homeWelcome => '¡Bienvenido al mundo del ajedrez!';

  @override
  String get homeWelcomeDescription =>
      'Mejora hoy. Cada jugada te convierte en un mejor jugador.';

  @override
  String get dailyPuzzle => 'Rompecabezas del día';

  @override
  String get findYourMove => '¡Encuentra tu jugada!';

  @override
  String get dailyPuzzleDescription =>
      'Resuelve el problema de ajedrez de hoy y gana puntos.';

  @override
  String get startPuzzle => 'Empezar';

  @override
  String get totalScore => 'Puntuación total';

  @override
  String get solvedPuzzles => 'Resueltos';

  @override
  String get profileProgressLoading => 'Cargando tu progreso...';

  @override
  String get profileProgressError => 'No se pudo cargar el progreso';

  @override
  String get profileNotLoaded => 'Los datos del perfil aún no se han cargado.';

  @override
  String levelNumber(int level) {
    return 'Nivel $level';
  }

  @override
  String get totalExperience => 'Experiencia total';

  @override
  String nextLevelProgress(int level) {
    return 'Progreso al nivel $level';
  }

  @override
  String streakDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count días',
      one: '1 día',
    );
    return '$_temp0';
  }

  @override
  String get currentStreak => 'Racha actual';

  @override
  String get bestStreak => 'Mejor racha';

  @override
  String get profileProgressRefreshing => 'Actualizando el progreso...';

  @override
  String get scoreRankRefreshing => 'Actualizando puntuación y posición...';

  @override
  String get scoreRankRefreshFailed =>
      'No se pudo actualizar la puntuación y la posición';

  @override
  String get scoreRankLoading => 'Cargando puntuación y posición...';

  @override
  String get scoreRankLoadFailed =>
      'No se pudo cargar la puntuación y la posición';

  @override
  String get informationLoadFailed => 'No se pudo cargar la información.';

  @override
  String get yourRankLoading => 'Cargando tu posición...';

  @override
  String yourGlobalRank(int rank) {
    return 'Tu posición global: #$rank';
  }

  @override
  String get rankLoadFailed => 'No se pudo cargar la clasificación.';

  @override
  String get rankNotLoaded => 'La clasificación aún no se ha cargado.';

  @override
  String get noRankYet => 'Aún no tienes clasificación.';

  @override
  String get competeWithPlayers => '¡Compite con otros jugadores!';

  @override
  String get dailyTip => 'Consejo del día';

  @override
  String get dailyTipDescription =>
      'Antes de mover, comprueba las amenazas de tu rival y la seguridad de tus piezas.';

  @override
  String get bonusPuzzle => 'Problema extra';

  @override
  String get wrongMoveWarning => '¡Movimiento incorrecto!';

  @override
  String get wrongMove => 'Movimiento incorrecto';

  @override
  String get wrongMoveRetry => 'Movimiento incorrecto. ¡Inténtalo de nuevo!';

  @override
  String get correctMove => '¡Movimiento correcto!';

  @override
  String get correctMoveYourTurn => '¡Movimiento correcto! Tu turno.';

  @override
  String get yourTurnFindMove => '¡Tu turno! Encuentra el movimiento correcto.';

  @override
  String get greatMove => '¡Gran movimiento!';

  @override
  String get hint => 'Pista';

  @override
  String get getHint => 'Obtener pista';

  @override
  String get hintUsed => 'Pista utilizada';

  @override
  String get hintUsage => 'Uso de pistas';

  @override
  String get hintStartSquare => 'Casilla inicial del movimiento correcto:';

  @override
  String get refreshBoard => 'Actualizar tablero';

  @override
  String get refreshPuzzle => 'Actualizar problema';

  @override
  String get returnToDailyPuzzle => 'Volver al problema diario';

  @override
  String get goBack => 'Volver';

  @override
  String get solveAgain => 'Resolver de nuevo';

  @override
  String get time => 'Tiempo';

  @override
  String get remainingTime => 'Tiempo restante';

  @override
  String get solutionTime => 'Tiempo de resolución';

  @override
  String get completed => 'Completado';

  @override
  String get used => 'Utilizado';

  @override
  String get notUsed => 'No utilizado';

  @override
  String get puzzleStatus => 'Estado del problema';

  @override
  String get attemptStatistics => 'Estadísticas del intento';

  @override
  String get difficultyEasy => 'Fácil';

  @override
  String get difficultyMedium => 'Medio';

  @override
  String get difficultyHard => 'Difícil';

  @override
  String get puzzleLoading => 'Cargando problema...';

  @override
  String get puzzleLoadFailed => 'No se pudo cargar el problema';

  @override
  String get puzzleNotFound => 'Problema no encontrado.';

  @override
  String get puzzleBoardFailed => 'No se pudo crear el tablero.';

  @override
  String get puzzleCompleted => '¡Problema completado!';

  @override
  String get bonusPuzzleCompleted => '¡Problema extra completado!';

  @override
  String get operationFailed => 'No se pudo completar la operación';

  @override
  String get starting => 'Iniciando...';

  @override
  String puzzleNumber(int id) {
    return 'Problema #$id';
  }

  @override
  String hintMovePiece(String square) {
    return 'Pista: Mueve la pieza de $square.';
  }

  @override
  String secondsShort(int seconds) {
    return '$seconds s';
  }

  @override
  String serverRemainingTime(int seconds) {
    return 'Tiempo restante en el servidor: $seconds segundos';
  }

  @override
  String bonusScoreValue(int score) {
    return 'Puntuación extra: $score';
  }

  @override
  String get bonusPreparing => 'Preparando problema extra...';

  @override
  String get puzzlePreviouslyCompleted => 'Ya has completado este problema.';

  @override
  String get puzzleReady => 'Puedes empezar el problema cuando estés listo.';

  @override
  String get puzzleSessionStarting => 'Iniciando sesión del problema...';

  @override
  String get sessionAlreadyCompleted => 'Esta sesión ya se ha completado.';

  @override
  String get puzzleStartFailed => 'No se pudo iniciar el problema.';

  @override
  String get waitForOpponent => 'Espera a que termine el movimiento del rival.';

  @override
  String get moveSendFailed => 'No se pudo enviar el movimiento.';

  @override
  String get moveSendRetry =>
      'No se pudo enviar el movimiento. Puedes intentarlo de nuevo.';

  @override
  String get replayCompleted => '¡Has resuelto el problema de nuevo!';

  @override
  String get puzzleSolvedCongratulations =>
      '¡Felicidades! Has resuelto el problema.';

  @override
  String get sessionContinues =>
      'La sesión sigue activa en el servidor. Puedes seguir enviando movimientos.';

  @override
  String get bonusReady =>
      'Puedes empezar el problema extra cuando estés listo.';

  @override
  String get bonusResumed => 'Tu intento extra se ha reanudado.';

  @override
  String get bonusStarting => 'Iniciando problema extra...';

  @override
  String get bonusTimerStarted =>
      '¡Tus 5 minutos han comenzado! Encuentra el movimiento correcto.';

  @override
  String get bonusStartFailed => 'No se pudo iniciar el problema extra.';

  @override
  String get bonusExpirationChecking =>
      '¡Se acabó el tiempo! Comprobando el estado del problema extra.';

  @override
  String get bonusExpirationUnconfirmed =>
      'Se acabó el tiempo. Aún no se pudo confirmar el estado del servidor.';

  @override
  String get bonusTimeExpired => 'El tiempo extra ha terminado.';

  @override
  String get bonusStatusChecked =>
      'Estado del problema extra comprobado en el servidor.';

  @override
  String get bonusAlreadyCompleted => 'El problema extra ya se ha completado.';

  @override
  String get bonusResultSaving => 'Guardando resultado extra...';

  @override
  String get bonusScoreSaved =>
      '¡Felicidades! Tu puntuación extra se ha guardado.';

  @override
  String get bonusResultSaveFailed =>
      'El problema extra se resolvió, pero no se pudo guardar el resultado.';

  @override
  String get bonusScreenExited => 'Has salido de la pantalla extra.';

  @override
  String get puzzleWaiting => '¡El problema te espera!';

  @override
  String get dailyPuzzleAlreadySolvedDescription =>
      'Has completado el problema diario. Puedes resolverlo de nuevo o aprovechar tu oportunidad extra.';

  @override
  String get puzzleStartDescription =>
      'Empieza cuando estés listo. El tiempo comenzará al pulsar el botón.';

  @override
  String get solutionScore => 'Tu puntuación de resolución';

  @override
  String get serverCalculatesScore =>
      'El servidor calcula tu puntuación al completar el problema.';

  @override
  String get maximumScoreTip =>
      '¡Resuelve rápido y sin errores para obtener la máxima puntuación!';

  @override
  String get replayCongratulations => '¡Felicidades de nuevo!';

  @override
  String get greatJob => '¡Excelente trabajo!';

  @override
  String get replayResultDescription =>
      'Esta sesión se ha puntuado por separado. Se conservan tu primera puntuación diaria y tu registro en la clasificación.';

  @override
  String get dailyPuzzleSuccessDescription =>
      'Has completado el problema diario con éxito.';

  @override
  String get sessionScore => 'Puntuación de esta sesión';

  @override
  String get sessionScoreDescription =>
      'La puntuación calculada según el tiempo, los errores y las pistas de este intento.';

  @override
  String get acceptedDailyScore =>
      'Tu puntuación diaria registrada en la clasificación';

  @override
  String get scoreUnavailable => 'Puntuación no disponible';

  @override
  String get replayScorePreserved =>
      'Se conserva tu primera puntuación diaria; este nuevo intento no ha cambiado la clasificación.';

  @override
  String get firstDailyScoreDescription =>
      'Esta es tu primera puntuación diaria registrada en la clasificación.';

  @override
  String get bonusLoadFailed => 'No se pudo cargar el problema extra.';

  @override
  String get bonusTimeDescription =>
      'Tienes 300 segundos para ganar puntos extra.';

  @override
  String get bonusWaiting => '¡Tu problema extra te espera!';

  @override
  String get bonusStartDescription =>
      'Resuelve el problema extra para ganar puntos adicionales. Tus cinco minutos comenzarán cuando pulses el botón de inicio.';

  @override
  String get startBonusPuzzle => 'Iniciar problema extra';

  @override
  String get bonusExpiredTitle => 'Tiempo extra agotado';

  @override
  String get bonusCompletedTitle => '¡Extra completado!';

  @override
  String get bonusExpiredDescription =>
      'No terminaste dentro del límite de cinco minutos.';

  @override
  String get bonusSuccessDescription =>
      'Has resuelto el problema extra con éxito.';

  @override
  String get yourBonusScore => 'Tu puntuación extra';

  @override
  String get bonusNoScore => 'No has ganado puntos en este intento.';

  @override
  String get bonusScoreRecorded =>
      'Tu puntuación se ha guardado en el servidor.';

  @override
  String get continueBonusPuzzle => 'Continuar problema extra';

  @override
  String get solveBonusPuzzle => 'Resolver problema extra';

  @override
  String get todayBonusExpired => 'El tiempo extra de hoy se ha agotado.';

  @override
  String get todayBonusCompleted => 'Has completado el problema extra de hoy.';

  @override
  String get bonusActiveDescription =>
      'Tu intento extra ha comenzado. El tiempo sigue corriendo. No se puede reiniciar un intento activo.';

  @override
  String get bonusEarnedDescription =>
      'Tu solución sin errores te ha dado acceso a un problema extra de cinco minutos. Puedes iniciarlo cuando estés listo.';

  @override
  String get bonusPuzzleResult => 'Resultado del problema extra';

  @override
  String get bonusAttemptStarted => 'Intento extra iniciado';

  @override
  String get bonusPuzzleEarned => '¡Has ganado un problema extra!';

  @override
  String get openBonusPuzzle => 'Abrir problema extra';

  @override
  String get countryPreferenceUpdateFailed =>
      'No se pudo actualizar la preferencia de país.';

  @override
  String get player => 'Jugador';

  @override
  String get noRankingData => 'Aún no hay datos de clasificación.';

  @override
  String get topPlayers => 'Mejores jugadores';

  @override
  String get topPlayersDescription =>
      'Jugadores con las puntuaciones más altas';

  @override
  String get global => 'Global';

  @override
  String get selectCountry => 'Seleccionar país';

  @override
  String get periodDaily => 'Diario';

  @override
  String get periodWeekly => 'Semanal';

  @override
  String get periodMonthly => 'Mensual';

  @override
  String get periodAllTime => 'Histórico';

  @override
  String get youBadge => 'TÚ';

  @override
  String get otherRankings => 'Otras posiciones';

  @override
  String get yourRanking => 'TU CLASIFICACIÓN';

  @override
  String get leaderboardLoadFailed => 'No se pudo cargar la clasificación.';

  @override
  String get searchCountry => 'Buscar país';

  @override
  String puzzleCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count problemas',
      one: '1 problema',
    );
    return '$_temp0';
  }

  @override
  String playerSolvedPuzzleCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Resolvió $count problemas',
      one: 'Resolvió 1 problema',
    );
    return '$_temp0';
  }

  @override
  String yourSolvedPuzzleCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Has resuelto $count problemas',
      one: 'Has resuelto 1 problema',
    );
    return '$_temp0';
  }

  @override
  String pointsValue(int points) {
    String _temp0 = intl.Intl.pluralLogic(
      points,
      locale: localeName,
      other: '$points puntos',
      one: '1 punto',
    );
    return '$_temp0';
  }

  @override
  String get noCountriesFound => 'No se encontraron países.';

  @override
  String get clearSearch => 'Borrar búsqueda';

  @override
  String get login => 'Iniciar sesión';

  @override
  String get register => 'Registrarse';

  @override
  String get loginSuccess => 'Sesión iniciada correctamente. ¡Bienvenido!';

  @override
  String get loginFailed => 'No se pudo iniciar sesión.';

  @override
  String get googleLoginSuccess => 'Sesión con Google iniciada. ¡Bienvenido!';

  @override
  String get googleLoginFailed => 'No se pudo iniciar sesión con Google.';

  @override
  String get serverConnectionFailed =>
      'No se pudo conectar con el servidor. Inténtalo de nuevo.';

  @override
  String get googleAccountLinkRequired =>
      'Ya existe una cuenta con este correo electrónico. Primero inicia sesión con tu correo y contraseña.';

  @override
  String get googleLoginRetry =>
      'Se produjo un error al iniciar sesión con Google. Inténtalo de nuevo.';

  @override
  String get welcomeBack => '¡Bienvenido de nuevo!';

  @override
  String get loginDescription =>
      'Inicia sesión y continúa tu aventura de ajedrez.';

  @override
  String get email => 'Correo electrónico';

  @override
  String get emailRequired => 'Introduce tu correo electrónico.';

  @override
  String get invalidEmail => 'Introduce un correo electrónico válido.';

  @override
  String get password => 'Contraseña';

  @override
  String get passwordRequired => 'Introduce tu contraseña.';

  @override
  String get forgotPassword => 'Olvidé mi contraseña';

  @override
  String get or => 'o';

  @override
  String get signInWithGoogle => 'Iniciar sesión con Google';

  @override
  String get noAccountYet => '¿Aún no tienes cuenta?';

  @override
  String get registrationSuccess =>
      'Tu cuenta se ha creado. Después de iniciar sesión, puedes verificar tu correo desde tu perfil.';

  @override
  String get registrationFailed => 'Error al registrarse.';

  @override
  String get createAccount => 'Crear cuenta';

  @override
  String get joinUs => '¡Únete a nosotros!';

  @override
  String get registrationDescription =>
      'Crea tu cuenta y continúa tu aventura de ajedrez con tu propio perfil.';

  @override
  String get username => 'Nombre de usuario';

  @override
  String get usernameRequired => 'Introduce un nombre de usuario.';

  @override
  String get usernameLength =>
      'El nombre de usuario debe tener entre 3 y 50 caracteres.';

  @override
  String get firstName => 'Nombre';

  @override
  String get lastName => 'Apellido';

  @override
  String get firstNameRequired => 'Introduce tu nombre.';

  @override
  String get lastNameRequired => 'Introduce tu apellido.';

  @override
  String get firstNameLength => 'El nombre no puede superar los 50 caracteres.';

  @override
  String get lastNameLength =>
      'El apellido no puede superar los 50 caracteres.';

  @override
  String get passwordLength =>
      'La contraseña debe tener entre 8 y 128 caracteres.';

  @override
  String get confirmPassword => 'Confirmar contraseña';

  @override
  String get confirmPasswordRequired => 'Introduce tu contraseña de nuevo.';

  @override
  String get passwordsDoNotMatch => 'Las contraseñas no coinciden.';

  @override
  String get guestProgressSeparate =>
      'Tu nueva cuenta empezará desde cero. Tu historial y tus puntuaciones como invitado permanecerán separados.';

  @override
  String get sessionChangedReturnToProfile =>
      'Tu sesión ha cambiado. Vuelve a tu perfil.';

  @override
  String get verificationCodeRequired =>
      'Introduce el código de verificación de 6 dígitos.';

  @override
  String get verificationCodeRequestReceived =>
      'Solicitud de código recibida. Revisa tu bandeja de entrada y correo no deseado.';

  @override
  String get operationFailedRetry =>
      'La operación ha fallado. Inténtalo de nuevo.';

  @override
  String get operationNotCompleted =>
      'No se pudo completar la operación. Inténtalo de nuevo.';

  @override
  String get emailVerification => 'Verificación de correo';

  @override
  String get verifyEmailAddress => 'Verifica tu correo electrónico';

  @override
  String get emailVerificationDescription =>
      'Introduce el código de verificación de 6 dígitos enviado a tu correo electrónico.';

  @override
  String get verificationCodeValidity =>
      'El código de verificación es válido durante 15 minutos.';

  @override
  String get verificationCode => 'Código de verificación';

  @override
  String get verifyEmail => 'Verificar correo';

  @override
  String get resendCode => 'Reenviar código';

  @override
  String get later => 'Más tarde';

  @override
  String get requestSendFailed => 'No se pudo enviar la solicitud.';

  @override
  String get passwordResetCodeSent =>
      'Si la cuenta existe, se ha enviado un código de restablecimiento por correo.';

  @override
  String get passwordResetSuccess =>
      'Tu contraseña se ha actualizado. Ya puedes iniciar sesión.';

  @override
  String get passwordResetFailed => 'No se pudo restablecer la contraseña.';

  @override
  String get emailSixDigitCode => 'Código de 6 dígitos del correo';

  @override
  String get newPassword => 'Nueva contraseña';

  @override
  String get pleaseWait => 'Espera...';

  @override
  String get updatePassword => 'Actualizar contraseña';

  @override
  String get sendPasswordResetCode => 'Enviar código de restablecimiento';

  @override
  String get changePassword => 'Cambiar contraseña';

  @override
  String get setPassword => 'Establecer contraseña';

  @override
  String get currentPasswordRequired => 'Introduce tu contraseña actual.';

  @override
  String get newPasswordLength =>
      'La nueva contraseña debe tener entre 8 y 128 caracteres.';

  @override
  String get newPasswordsDoNotMatch => 'Las nuevas contraseñas no coinciden.';

  @override
  String get newPasswordMustDiffer =>
      'Tu nueva contraseña no puede ser igual a la actual.';

  @override
  String get passwordOperationFailed =>
      'No se pudo completar la operación de contraseña.';

  @override
  String get passwordChangedSignInAgain =>
      'Tu contraseña se ha cambiado. Vuelve a iniciar sesión.';

  @override
  String get passwordSetSuccess =>
      'Tu contraseña se ha establecido correctamente.';

  @override
  String get passwordOperationError =>
      'Se produjo un error durante la operación de contraseña.';

  @override
  String get invalidPasswordOrSession =>
      'Tu contraseña actual es incorrecta o tu sesión no es válida.';

  @override
  String get invalidSubmittedData =>
      'Los datos enviados no son válidos. Revísalos.';

  @override
  String get serverUnreachable =>
      'No se pudo contactar con el servidor. Inténtalo de nuevo.';

  @override
  String get invalidCurrentPassword => 'Tu contraseña actual es incorrecta.';

  @override
  String get passwordAlreadySet => 'Tu cuenta ya tiene una contraseña.';

  @override
  String get passwordNotSet => 'Tu cuenta todavía no tiene una contraseña.';

  @override
  String get userNotFound => 'No se encontró la cuenta de usuario.';

  @override
  String get invalidSessionSignInAgain =>
      'Tu sesión no es válida. Vuelve a iniciar sesión.';

  @override
  String get changePasswordDescription =>
      'Por la seguridad de tu cuenta, verifica primero tu contraseña actual.';

  @override
  String get setPasswordDescription =>
      'Crea una contraseña para poder iniciar sesión también con tu correo y contraseña.';

  @override
  String get currentPassword => 'Contraseña actual';

  @override
  String get confirmNewPassword => 'Confirmar nueva contraseña';

  @override
  String get passwordLengthDescription =>
      'Tu contraseña debe tener entre 8 y 128 caracteres.';

  @override
  String get profileLoadError => 'Se produjo un error al cargar tu perfil.';

  @override
  String get linkGoogleAccount => 'Vincular cuenta de Google';

  @override
  String get continueAction => 'Continuar';

  @override
  String get googleAccountLinked => 'Cuenta de Google vinculada.';

  @override
  String get googleAccountLinkFailed =>
      'No se pudo vincular la cuenta de Google.';

  @override
  String get chessPlayer => 'Jugador de ajedrez';

  @override
  String get logout => 'Cerrar sesión';

  @override
  String get logoutConfirmation =>
      '¿Seguro que quieres cerrar sesión? Tu identidad de invitado se conservará en este dispositivo.';

  @override
  String get deleteAccountConfirmation => '¿Eliminar cuenta?';

  @override
  String get deleteAccountWarning =>
      'Tu cuenta y tu progreso se eliminarán permanentemente.';

  @override
  String get googleReauthenticationRequired =>
      'Debes volver a verificar tu cuenta de Google.';

  @override
  String get deleteAccount => 'Eliminar cuenta';

  @override
  String get accountDeletionFailed => 'No se pudo eliminar la cuenta.';

  @override
  String get accountDeletionRetry =>
      'No se pudo eliminar la cuenta. Inténtalo de nuevo.';

  @override
  String get signedOut => 'Sesión cerrada.';

  @override
  String get logoutFailed => 'Se produjo un error al cerrar sesión.';

  @override
  String get sessionRefreshing => 'Actualizando sesión...';

  @override
  String get myProfile => 'Mi perfil';

  @override
  String get refresh => 'Actualizar';

  @override
  String get profileLoading => 'Cargando perfil...';

  @override
  String get playerInformationPreparing =>
      'Preparando tu información de jugador.';

  @override
  String get statistics => 'Estadísticas';

  @override
  String get playerInformation => 'Información del jugador';

  @override
  String get achievements => 'Logros';

  @override
  String get puzzleHistory => 'Historial de problemas';

  @override
  String get refreshProgress => 'Actualizar progreso';

  @override
  String get registeredPlayer => 'Jugador registrado';

  @override
  String get guestPlayer => 'Jugador invitado';

  @override
  String get usingGuestAccount => 'Estás usando una cuenta de invitado.';

  @override
  String get guestAccountDescription =>
      'Crea una cuenta para guardar tus puntos de forma permanente y acceder a ellos desde distintos dispositivos.';

  @override
  String get emailVerified => 'Correo verificado';

  @override
  String get emailNotVerified => 'Correo no verificado';

  @override
  String get emailVerifiedDescription =>
      'Tu dirección de correo ha sido verificada.';

  @override
  String get emailNotVerifiedDescription =>
      'Verifica tu correo electrónico para mejorar la seguridad de tu cuenta.';

  @override
  String get accountActive => 'Tu cuenta está activa';

  @override
  String get loggingOut => 'Cerrando sesión...';

  @override
  String get globalRanking => 'Clasificación global';

  @override
  String get notYetAvailable => 'Aún no disponible';

  @override
  String get profileStatisticsPending =>
      'Las estadísticas aparecerán cuando se cargue tu perfil.';

  @override
  String get notLoadedYet => 'Aún no cargado';

  @override
  String get noScoreRecordYet => 'Aún no hay puntos registrados';

  @override
  String get activePlayer => 'Jugador activo';

  @override
  String get notSetYet => 'Aún no establecido';

  @override
  String get changeAccountCountry => 'Cambiar país de la cuenta';

  @override
  String get countryChangeDescription =>
      'Tus puntos anteriores permanecerán en tu país anterior. Las nuevas sesiones contarán para el país seleccionado.';

  @override
  String get accountCountryUpdated => 'País de la cuenta actualizado.';

  @override
  String get accountCountryUpdateFailed =>
      'No se pudo actualizar el país de la cuenta.';

  @override
  String get accountCountryUpdateRetry =>
      'No se pudo actualizar el país de la cuenta. Inténtalo de nuevo.';

  @override
  String get playerIdentity => 'Identidad del jugador';

  @override
  String get accountCountry => 'País de la cuenta';

  @override
  String get rankingPeriod => 'Período de clasificación';

  @override
  String get playerStatus => 'Estado del jugador';

  @override
  String get profileScoreUpdateDescription =>
      'El servidor actualiza tus puntos y tu clasificación después de resolver problemas.';

  @override
  String get profileLoadFailed => 'No se pudo cargar el perfil';

  @override
  String get profileInformationUnavailable =>
      'No se pudo obtener la información del perfil.';

  @override
  String get informationLoading => 'Cargando información...';

  @override
  String get informationRefreshing => 'Actualizando información...';

  @override
  String get informationRefreshFailed => 'No se pudo actualizar la información';

  @override
  String get cachedDataDescription =>
      'Se muestra la última información obtenida.';

  @override
  String get retrying => 'Reintentando...';

  @override
  String accountIdentity(String id) {
    return 'Cuenta #$id';
  }

  @override
  String get playerRank => 'Rango del jugador';

  @override
  String get totalXp => 'XP total';

  @override
  String get levelProgress => 'Progreso de nivel';

  @override
  String get rankBronze => 'Bronce';

  @override
  String get rankSilver => 'Plata';

  @override
  String get rankGold => 'Oro';

  @override
  String get rankPlatinum => 'Platino';

  @override
  String get rankDiamond => 'Diamante';

  @override
  String get rankMaster => 'Maestro';

  @override
  String get rankGrandmaster => 'Gran maestro';

  @override
  String get rankLegend => 'Leyenda';

  @override
  String get generalPerformance => 'Rendimiento general';

  @override
  String get puzzleStatistics => 'Estadísticas de problemas';

  @override
  String get totalSolvedPuzzles => 'Total de problemas resueltos';

  @override
  String get puzzleDistribution => 'Distribución de problemas';

  @override
  String get solutionQuality => 'Calidad de resolución';

  @override
  String get perfectSolution => 'Resolución perfecta';

  @override
  String get noWrongSolution => 'Resolución sin errores';

  @override
  String get noHintSolution => 'Resolución sin pistas';

  @override
  String get hardPuzzleSolution => 'Problema difícil resuelto';

  @override
  String get solutionQualityDescription =>
      'Un problema puede pertenecer a varias categorías de calidad de resolución.';

  @override
  String get solutionPerformance => 'Rendimiento de resolución';

  @override
  String get averageSolutionTime => 'Tiempo medio de resolución';

  @override
  String get averageWrongMoves => 'Media de jugadas incorrectas';

  @override
  String get emptyPerformanceDescription =>
      'Tus estadísticas de rendimiento aparecerán aquí cuando resuelvas tu primer problema.';

  @override
  String percentageValue(int percentage) {
    return '$percentage por ciento';
  }

  @override
  String dailyPercentage(String percentage) {
    return 'Diario $percentage';
  }

  @override
  String bonusPercentage(String percentage) {
    return 'Bonus $percentage';
  }

  @override
  String get achievementFirstSolveTitle => 'Primer paso';

  @override
  String get achievementFirstSolveDescription => 'Resuelve tu primer problema.';

  @override
  String get achievementDaily10Title => 'Buen hábito';

  @override
  String get achievementDaily10Description => 'Resuelve 10 problemas diarios.';

  @override
  String get achievementDaily50Title => 'Jugador habitual';

  @override
  String get achievementDaily50Description => 'Resuelve 50 problemas diarios.';

  @override
  String get achievementDaily100Title => 'Centésima victoria';

  @override
  String get achievementDaily100Description =>
      'Resuelve 100 problemas diarios.';

  @override
  String get achievementDaily365Title => 'Un año ante el tablero';

  @override
  String get achievementDaily365Description =>
      'Resuelve 365 problemas diarios.';

  @override
  String get achievementStreak3Title => 'Racha de tres días';

  @override
  String get achievementStreak3Description => 'Consigue una racha de 3 días.';

  @override
  String get achievementStreak7Title => 'Racha semanal';

  @override
  String get achievementStreak7Description => 'Consigue una racha de 7 días.';

  @override
  String get achievementStreak30Title => 'Racha mensual';

  @override
  String get achievementStreak30Description => 'Consigue una racha de 30 días.';

  @override
  String get achievementStreak100Title => 'Disciplina de hierro';

  @override
  String get achievementStreak100Description =>
      'Consigue una racha de 100 días.';

  @override
  String get achievementBonus1Title => 'Ronda extra';

  @override
  String get achievementBonus1Description =>
      'Resuelve tu primer problema de bonificación.';

  @override
  String get achievementBonus10Title => 'Cazador de bonus';

  @override
  String get achievementBonus10Description =>
      'Resuelve 10 problemas de bonificación.';

  @override
  String get achievementBonus50Title => 'Maestro de bonus';

  @override
  String get achievementBonus50Description =>
      'Resuelve 50 problemas de bonificación.';

  @override
  String get achievementPerfect1Title => 'Solución impecable';

  @override
  String get achievementPerfect1Description =>
      'Resuelve un problema sin errores ni pistas.';

  @override
  String get achievementPerfect10Title => 'Visión aguda';

  @override
  String get achievementPerfect10Description =>
      'Resuelve 10 problemas a la perfección.';

  @override
  String get achievementPerfect50Title => 'Maestro impecable';

  @override
  String get achievementPerfect50Description =>
      'Resuelve 50 problemas a la perfección.';

  @override
  String get achievementSolves25Title => 'Estudiante de táctica';

  @override
  String get achievementSolves25Description => 'Resuelve 25 problemas.';

  @override
  String get achievementSolves250Title => 'Experto en táctica';

  @override
  String get achievementSolves250Description => 'Resuelve 250 problemas.';

  @override
  String get achievementSolves1000Title => 'Máquina de ajedrez';

  @override
  String get achievementSolves1000Description => 'Resuelve 1000 problemas.';

  @override
  String get achievementXp500Title => 'Primer logro';

  @override
  String get achievementXp500Description => 'Gana 500 XP.';

  @override
  String get achievementXp2500Title => 'Experiencia';

  @override
  String get achievementXp2500Description => 'Gana 2500 XP.';

  @override
  String get achievementXp10000Title => 'Veterano';

  @override
  String get achievementXp10000Description => 'Gana 10000 XP.';

  @override
  String get achievementXp50000Title => 'Leyenda';

  @override
  String get achievementXp50000Description => 'Gana 50000 XP.';

  @override
  String get achievementHard1Title => 'Gran desafío';

  @override
  String get achievementHard1Description =>
      'Resuelve un problema con una valoración de 2001 o superior.';

  @override
  String get achievementHard10Title => 'Imparable';

  @override
  String get achievementHard10Description => 'Resuelve 10 problemas difíciles.';

  @override
  String get achievementHard50Title => 'Maestro táctico';

  @override
  String get achievementHard50Description => 'Resuelve 50 problemas difíciles.';

  @override
  String get achievementNoHint25Title => 'Confía en tu instinto';

  @override
  String get achievementNoHint25Description =>
      'Resuelve 25 problemas sin pistas.';

  @override
  String get achievementNoWrong25Title => 'Cabeza fría';

  @override
  String get achievementNoWrong25Description =>
      'Resuelve 25 problemas sin errores.';

  @override
  String get achievementMixed10Title => 'Jugador versátil';

  @override
  String get achievementMixed10Description =>
      'Resuelve 10 problemas de bonificación y 10 diarios.';

  @override
  String get achievementStreak14Title => 'Racha de dos semanas';

  @override
  String get achievementStreak14Description => 'Consigue una racha de 14 días.';

  @override
  String get achievementStreak60Title => 'Fiel al tablero';

  @override
  String get achievementStreak60Description => 'Consigue una racha de 60 días.';

  @override
  String get achievementsLoading => 'Cargando logros...';

  @override
  String get achievementsNotLoaded => 'Los logros aún no se han cargado';

  @override
  String get achievementsLoadFailed => 'No se pudieron cargar los logros';

  @override
  String get achievementsRetryDescription =>
      'Intenta recuperar la información de nuevo.';

  @override
  String get achievementsRefreshing => 'Actualizando logros...';

  @override
  String get achievementsRefreshFailed =>
      'No se pudieron actualizar los logros';

  @override
  String get noAchievementsYet => 'Todavía no hay logros.';

  @override
  String get allAchievementsUnlocked =>
      '¡Felicidades! Has desbloqueado todos los logros.';

  @override
  String get achievementCollection => 'Colección de logros';

  @override
  String get unlockedAchievements => 'Logros desbloqueados';

  @override
  String get totalAchievementProgress => 'Progreso total de logros';

  @override
  String get filterAll => 'Todos';

  @override
  String get filterUnlocked => 'Desbloqueados';

  @override
  String get filterLocked => 'Bloqueados';

  @override
  String get allAchievements => 'Todos los logros';

  @override
  String get lockedAchievements => 'Logros bloqueados';

  @override
  String get noAchievementsFound => 'No se encontraron logros';

  @override
  String get noAchievementsToDisplay => 'Todavía no hay logros que mostrar.';

  @override
  String get noAchievementsUnlockedYet =>
      'Aún no has desbloqueado ningún logro';

  @override
  String get buildAchievementCollection =>
      '¡Resuelve problemas para crear tu colección!';

  @override
  String get noLockedAchievements => 'No hay logros bloqueados';

  @override
  String get noAchievementsMatchFilter =>
      'Ningún logro coincide con este filtro.';

  @override
  String get achievementProgress => 'Progreso del logro';

  @override
  String get achievementUnlocked => 'Logro desbloqueado';

  @override
  String remainingAchievements(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count logros esperan ser descubiertos.',
      one: '1 logro espera ser descubierto.',
    );
    return '$_temp0';
  }

  @override
  String achievementUnlockedCount(int unlocked, int total) {
    return '$unlocked de $total logros desbloqueados';
  }

  @override
  String achievementCompletionPercentage(int percentage) {
    return '$percentage por ciento completado';
  }

  @override
  String achievementCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count logros',
      one: '1 logro',
    );
    return '$_temp0';
  }

  @override
  String achievementUnlockedOn(String date) {
    return 'Desbloqueado: $date';
  }

  @override
  String get streakRewards => 'Recompensas de racha';

  @override
  String get solutionStreak => 'Racha de resolución';

  @override
  String get keepStreakGoing => '¡Mantén tu racha!';

  @override
  String get startNewStreak => '¡Inicia una nueva racha!';

  @override
  String get statusActive => 'Activa';

  @override
  String get statusInactive => 'Inactiva';

  @override
  String get rewardUnlocked => 'Recompensa obtenida';

  @override
  String get streakRewardsDescription =>
      'Resuelve problemas diarios en días consecutivos para ampliar tu racha. Las recompensas de racha solo se pueden obtener una vez por cuenta.';

  @override
  String streakTarget(int days) {
    return 'Racha de $days días';
  }

  @override
  String streakRemainingDays(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'Quedan $days días',
      one: 'Queda 1 día',
    );
    return '$_temp0';
  }

  @override
  String streakRewardTarget(int days) {
    return 'Recompensa por una racha de $days días';
  }

  @override
  String streakRewardProgress(int completed, int target) {
    return '$completed / $target días';
  }

  @override
  String get solutionHistory => 'Historial de soluciones';

  @override
  String get historyLoading => 'Cargando historial...';

  @override
  String get totalSolutionHistory => 'Historial total de soluciones';

  @override
  String get solutionHistoryRefreshing =>
      'Actualizando historial de soluciones...';

  @override
  String get loadedHistoryRecords => 'Registros del historial cargados';

  @override
  String get nextRecordsLoading => 'Cargando más registros...';

  @override
  String get nextPageLoadFailed => 'No se pudo cargar la siguiente página';

  @override
  String get solutionHistoryRefreshFailed =>
      'No se pudo actualizar el historial de soluciones';

  @override
  String get loadMore => 'Cargar más';

  @override
  String get allHistoryDisplayed =>
      'Se muestra todo el historial de soluciones.';

  @override
  String get solutionHistoryLoading => 'Cargando historial de soluciones...';

  @override
  String get solutionHistoryLoadFailed =>
      'No se pudo cargar el historial de soluciones';

  @override
  String get noSolutionHistoryYet => 'Todavía no hay historial de soluciones';

  @override
  String get solutionHistoryEmptyDescription =>
      'Tus registros aparecerán aquí a medida que resuelvas problemas.';

  @override
  String get solutionHistoryNotLoaded =>
      'El historial de soluciones aún no se ha cargado';

  @override
  String get loadHistoryDescription =>
      'Carga tu historial para ver tus registros.';

  @override
  String get score => 'Puntuación';

  @override
  String get earnedXp => 'XP obtenida';

  @override
  String get hintAvailable => 'Pista: Sí';

  @override
  String get hintUnavailable => 'Pista: No';

  @override
  String get puzzleThemes => 'Temas del problema';

  @override
  String get watchSolutionAgain => 'Volver a ver la solución';

  @override
  String totalSolutionRecords(String count) {
    return 'Total de registros de soluciones: $count';
  }

  @override
  String displayedHistoryRecords(String loaded, String total) {
    return 'Mostrando $loaded / $total registros';
  }

  @override
  String historyPageLoadFailed(int page) {
    return 'No se pudo cargar la página $page';
  }

  @override
  String difficultyValue(String difficulty) {
    return 'Dificultad: $difficulty';
  }

  @override
  String puzzleRatingValue(int rating) {
    return 'Valoración del problema: $rating';
  }

  @override
  String solutionDurationValue(String duration) {
    return 'Tiempo de resolución: $duration';
  }

  @override
  String wrongMoveCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count errores',
      one: '1 error',
    );
    return '$_temp0';
  }

  @override
  String get watchSolution => 'Ver solución';

  @override
  String get flipBoard => 'Girar el tablero';

  @override
  String get puzzleSolution => 'Solución del problema';

  @override
  String get whiteSide => 'Blancas';

  @override
  String get blackSide => 'Negras';

  @override
  String get solvedWithWhite => 'Solución con blancas';

  @override
  String get solvedWithBlack => 'Solución con negras';

  @override
  String get solverSide => 'Bando que resuelve';

  @override
  String get initialPosition => 'Posición inicial';

  @override
  String get finalPosition => 'Posición final';

  @override
  String get checkmate => 'Jaque mate';

  @override
  String get solutionCompleted => 'Solución completada';

  @override
  String get previousMove => 'Jugada anterior';

  @override
  String get nextMove => 'Siguiente jugada';

  @override
  String get pausePlayback => 'Pausar';

  @override
  String get replayPlayback => 'Reproducir de nuevo';

  @override
  String get playPlayback => 'Reproducir';

  @override
  String get playbackSpeed => 'Velocidad de reproducción';

  @override
  String get moveList => 'Lista de jugadas';

  @override
  String get moveNumberHeader => 'N.º';

  @override
  String get watchLoginRequired => 'Inicia sesión para ver la solución.';

  @override
  String get watchLoadCancelled => 'Se canceló la carga de la solución.';

  @override
  String get watchLoadFailed => 'No se pudo cargar la solución';

  @override
  String get watchInvalidPuzzle =>
      'La posición o la secuencia de jugadas no es válida.';

  @override
  String get watchPositionFailed =>
      'No se pudo mostrar la posición del problema.';

  @override
  String get watchDataNotFound => 'No se encontraron los datos de la solución.';

  @override
  String get watchPreparing => 'Preparando la solución...';

  @override
  String get watchSolutionNotFound => 'Solución no encontrada';

  @override
  String get watchSessionChanged => 'Sesión modificada';

  @override
  String get watchSessionChangedDescription =>
      'Tu sesión ha cambiado. Vuelve a abrir tu historial de soluciones.';

  @override
  String get watchInformationNote =>
      'Esta pantalla muestra la secuencia correcta de la solución. La reproducción no modifica tu puntuación, XP ni historial de soluciones.';

  @override
  String lastMoveValue(String move) {
    return 'Última jugada: $move';
  }

  @override
  String moveCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count jugadas',
      one: '1 jugada',
    );
    return '$_temp0';
  }

  @override
  String moveProgress(int current, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$total jugadas',
      one: '1 jugada',
    );
    return '$current / $_temp0';
  }

  @override
  String chessTurn(String side) {
    String _temp0 = intl.Intl.selectLogic(side, {
      'white': 'Turno de las blancas',
      'black': 'Turno de las negras',
      'other': 'Turno de juego',
    });
    return '$_temp0';
  }

  @override
  String chessSideInCheck(String side) {
    String _temp0 = intl.Intl.selectLogic(side, {
      'white': 'Las blancas están en jaque',
      'black': 'Las negras están en jaque',
      'other': 'En jaque',
    });
    return '$_temp0';
  }

  @override
  String get themeAdvantage => 'Ventaja';

  @override
  String get themeAnastasiaMate => 'Mate de Anastasia';

  @override
  String get themeArabianMate => 'Mate árabe';

  @override
  String get themeAttackingF2F7 => 'Ataque a f2/f7';

  @override
  String get themeAttraction => 'Atracción';

  @override
  String get themeBackRankMate => 'Mate de la última fila';

  @override
  String get themeBishopEndgame => 'Final de alfiles';

  @override
  String get themeBodenMate => 'Mate de Boden';

  @override
  String get themeCapturingDefender => 'Captura del defensor';

  @override
  String get themeCastling => 'Enroque';

  @override
  String get themeClearance => 'Despeje';

  @override
  String get themeCrushing => 'Ventaja aplastante';

  @override
  String get themeDefensiveMove => 'Jugada defensiva';

  @override
  String get themeDeflection => 'Desviación';

  @override
  String get themeDiscoveredAttack => 'Ataque a la descubierta';

  @override
  String get themeDoubleBishopMate => 'Mate de dos alfiles';

  @override
  String get themeDoubleCheck => 'Jaque doble';

  @override
  String get themeDovetailMate => 'Mate de cola de golondrina';

  @override
  String get themeEnPassant => 'Captura al paso';

  @override
  String get themeEndgame => 'Final';

  @override
  String get themeEquality => 'Igualdad';

  @override
  String get themeExposedKing => 'Rey expuesto';

  @override
  String get themeFork => 'Horquilla';

  @override
  String get themeHangingPiece => 'Pieza indefensa';

  @override
  String get themeHookMate => 'Mate del gancho';

  @override
  String get themeInterference => 'Interferencia';

  @override
  String get themeIntermezzo => 'Jugada intermedia';

  @override
  String get themeKingsideAttack => 'Ataque en el flanco de rey';

  @override
  String get themeKnightEndgame => 'Final de caballos';

  @override
  String get themeLong => 'Solución larga';

  @override
  String get themeMaster => 'Partida de maestro';

  @override
  String get themeMasterVsMaster => 'Maestro contra maestro';

  @override
  String get themeMate => 'Jaque mate';

  @override
  String get themeMateIn1 => 'Mate en 1';

  @override
  String get themeMateIn2 => 'Mate en 2';

  @override
  String get themeMateIn3 => 'Mate en 3';

  @override
  String get themeMateIn4 => 'Mate en 4';

  @override
  String get themeMateIn5 => 'Mate en 5 o más jugadas';

  @override
  String get themeMiddlegame => 'Medio juego';

  @override
  String get themeOneMove => 'Una jugada';

  @override
  String get themeOpening => 'Apertura';

  @override
  String get themePawnEndgame => 'Final de peones';

  @override
  String get themePin => 'Clavada';

  @override
  String get themePromotion => 'Promoción';

  @override
  String get themeQueenEndgame => 'Final de damas';

  @override
  String get themeQueenRookEndgame => 'Final de damas y torres';

  @override
  String get themeQueensideAttack => 'Ataque en el flanco de dama';

  @override
  String get themeQuietMove => 'Jugada tranquila';

  @override
  String get themeRookEndgame => 'Final de torres';

  @override
  String get themeSacrifice => 'Sacrificio';

  @override
  String get themeShort => 'Solución corta';

  @override
  String get themeSkewer => 'Enfilada';

  @override
  String get themeSmotheredMate => 'Mate de la coz';

  @override
  String get themeSuperGM => 'Partida de supergran maestro';

  @override
  String get themeTrappedPiece => 'Pieza atrapada';

  @override
  String get themeUnderPromotion => 'Subpromoción';

  @override
  String get themeVeryLong => 'Solución muy larga';

  @override
  String get themeXRayAttack => 'Ataque de rayos X';

  @override
  String get themeZugzwang => 'Zugzwang';

  @override
  String get apiInvalidCredentials =>
      'El correo electrónico o la contraseña son incorrectos.';

  @override
  String get apiAuthenticationRequired =>
      'Inicia sesión para realizar esta acción.';

  @override
  String get apiSessionExpired =>
      'Tu sesión ha caducado. Vuelve a iniciar sesión.';

  @override
  String get apiSessionRefreshFailed =>
      'No se pudo renovar tu sesión temporalmente. Inténtalo de nuevo.';

  @override
  String get apiForbidden => 'No tienes permiso para realizar esta acción.';

  @override
  String get apiInvalidUsername => 'Nombre de usuario no válido.';

  @override
  String get apiUsernameAlreadyExists =>
      'Este nombre de usuario ya está en uso.';

  @override
  String get apiEmailAlreadyExists =>
      'Esta dirección de correo electrónico ya está en uso.';

  @override
  String get apiInvalidCountryCode => 'El país seleccionado no es válido.';

  @override
  String get apiEmailMismatch =>
      'El correo electrónico no coincide con la cuenta.';

  @override
  String get apiVerificationCodeInvalid =>
      'El código de verificación no es válido o ha caducado.';

  @override
  String get apiEmailDeliveryFailed =>
      'No se pudo enviar el correo electrónico. Inténtalo más tarde.';

  @override
  String get apiPasswordResetCodeInvalid =>
      'El código de restablecimiento no es válido o ha caducado.';

  @override
  String get apiGoogleEmailNotVerified =>
      'El correo electrónico de tu cuenta de Google no está verificado.';

  @override
  String get apiGoogleUnavailable =>
      'El inicio de sesión con Google no está disponible temporalmente. Inténtalo más tarde.';

  @override
  String get apiGoogleEmailMismatch =>
      'El correo electrónico de la cuenta de Google no coincide.';

  @override
  String get apiGoogleAlreadyLinked =>
      'La cuenta de Google ya está vinculada a una cuenta.';

  @override
  String get apiInvalidGoogleToken =>
      'La autenticación con Google ha fallado. Inténtalo de nuevo.';

  @override
  String get apiGoogleAccountMismatch =>
      'La cuenta de Google seleccionada no coincide.';

  @override
  String get apiPuzzleSessionRequired =>
      'Se requiere una sesión de problema válida.';

  @override
  String get apiPuzzleSessionNotFound =>
      'No se encontró la sesión del problema.';

  @override
  String get apiPuzzleSessionNotCompleted =>
      'La sesión del problema aún no ha finalizado.';

  @override
  String get apiInvalidMove => 'Jugada no válida.';

  @override
  String get apiInvalidMoveIndex => 'La secuencia de jugadas no es válida.';

  @override
  String get apiInvalidClientIdentity =>
      'No se pudo validar la identidad del dispositivo. Inténtalo de nuevo.';

  @override
  String get apiInvalidPuzzleMoves =>
      'La secuencia de jugadas del problema no es válida.';

  @override
  String get apiBonusNotFound => 'No se encontró el problema de bonificación.';

  @override
  String get apiBonusAlreadySolved =>
      'El problema de bonificación ya se ha resuelto.';

  @override
  String get apiBonusNotStarted =>
      'El problema de bonificación aún no se ha iniciado.';

  @override
  String get apiBonusNotSolved =>
      'El problema de bonificación aún no se ha resuelto.';

  @override
  String get apiBonusAttemptNotFound =>
      'No se encontró el intento de bonificación.';

  @override
  String get apiInvalidLeaderboardPeriod =>
      'El período de clasificación seleccionado no es válido.';

  @override
  String get apiLeaderboardRangeTooLarge =>
      'El intervalo de fechas seleccionado es demasiado amplio.';

  @override
  String get apiResourceNotFound => 'No se encontró la información solicitada.';

  @override
  String get apiInternalServerError =>
      'Se ha producido un error del servidor. Inténtalo más tarde.';

  @override
  String get apiRateLimitExceeded =>
      'Demasiadas solicitudes. Espera un momento e inténtalo de nuevo.';

  @override
  String get apiTimeout =>
      'La solicitud ha agotado el tiempo de espera. Inténtalo de nuevo.';

  @override
  String get apiInvalidResponse =>
      'Se recibió una respuesta no válida del servidor. Inténtalo de nuevo.';

  @override
  String get apiRequestCancelled => 'La solicitud se ha cancelado.';

  @override
  String get apiAuthenticationFailed =>
      'No se pudo autenticar tu sesión. Inténtalo de nuevo.';

  @override
  String get accountSecurity => 'Cuenta y seguridad';

  @override
  String get accountManagement => 'Gestión de la cuenta';

  @override
  String get accountDeletionCodeDescription =>
      'Introduce el código de verificación de 6 dígitos enviado a tu correo electrónico registrado para eliminar tu cuenta.';

  @override
  String get accountDeletionSendCode => 'Enviar código de verificación';

  @override
  String get accountDeletionResendCode => 'Reenviar código';

  @override
  String get accountDeletionCodeSent =>
      'Se ha enviado un código de verificación a tu correo electrónico.';

  @override
  String get accountDeletionCodeLabel => 'Código de verificación';

  @override
  String get accountDeletionCodeValidity =>
      'El código de verificación es válido durante 5 minutos.';

  @override
  String get accountDeletionCodeRequired =>
      'Introduce el código de verificación de 6 dígitos.';

  @override
  String get accountDeletionCodeInvalid =>
      'El código de verificación es incorrecto o ha caducado.';

  @override
  String get accountDeletionCodeCooldown =>
      'Espera 60 segundos antes de solicitar un nuevo código.';

  @override
  String get accountDeletionCodeAttemptLimit =>
      'Demasiados intentos incorrectos. Inténtalo de nuevo cuando caduque el código.';

  @override
  String get accountDeletionEmailVerificationRequired =>
      'Debes verificar tu correo electrónico antes de eliminar tu cuenta.';

  @override
  String get accountDeletionNotAllowed =>
      'La eliminación mediante código de verificación no está disponible para esta cuenta.';

  @override
  String get accountDeletionSendingCode => 'Enviando código...';

  @override
  String get accountDeletionDeleting => 'Eliminando cuenta...';

  @override
  String get accountDeletionPasswordLocked =>
      'Demasiados intentos de contraseña incorrecta. La eliminación de la cuenta se ha bloqueado durante 30 minutos. Inténtalo de nuevo más tarde.';

  @override
  String get scoreDepleted => '¡Puntuación agotada!';

  @override
  String get scoreDepletedDescription =>
      'Tu sesión terminó porque tu puntuación llegó a cero.';

  @override
  String get changeEmail => 'Cambiar correo electrónico';

  @override
  String get emailChangeSuccess =>
      'Correo electrónico cambiado. Vuelve a iniciar sesión.';

  @override
  String get emailVerificationSuccess =>
      'Correo electrónico verificado. Ya puedes iniciar sesión.';

  @override
  String get invalidEmailChangeInput =>
      'Introduce un correo electrónico válido y tu contraseña actual.';

  @override
  String get mandatoryEmailVerification =>
      'Verifica tu correo electrónico para completar el registro.';

  @override
  String get newEmail => 'Nueva dirección de correo electrónico';

  @override
  String get apiEmailAlreadyVerified =>
      'Esta dirección de correo electrónico ya está verificada.';

  @override
  String get apiEmailChangeRequestNotFound =>
      'No se encontró ninguna solicitud de cambio de correo pendiente.';

  @override
  String get apiEmailChangeSendLimitExceeded =>
      'Se alcanzó el límite de envío de códigos de cambio de correo.';

  @override
  String get apiEmailUnchanged =>
      'El nuevo correo electrónico debe ser diferente del actual.';

  @override
  String get apiEmailVerificationAttemptsExceeded =>
      'Demasiados intentos incorrectos. Solicita un nuevo código.';

  @override
  String get apiEmailVerificationCodeExpired =>
      'El código de verificación ha caducado.';

  @override
  String get apiEmailVerificationResendCooldown =>
      'Espera al menos 60 segundos antes de solicitar otro código.';

  @override
  String get apiEmailVerificationResendLimit =>
      'Se alcanzó el límite de reenvío del código.';

  @override
  String get apiEmailVerificationSendLimitExceeded =>
      'Se alcanzó el límite de envío de códigos de verificación.';

  @override
  String get apiGoogleEmailChangeNotAllowed =>
      'Las cuentas vinculadas a Google no pueden cambiar su correo electrónico.';

  @override
  String get apiRegistrationEmailRateLimitExceeded =>
      'Demasiadas solicitudes de códigos de registro. Inténtalo más tarde.';

  @override
  String get apiRegistrationTicketInvalidOrExpired =>
      'Tu solicitud de registro no es válida o ha caducado. Regístrate de nuevo.';

  @override
  String get apiEmailVerificationRequired =>
      'Debes verificar tu correo electrónico para continuar.';

  @override
  String get rushTitle => 'Maratón de problemas';

  @override
  String get rushDashboard => 'Panel de maratón';

  @override
  String get rushDescription =>
      'Resuelve tantos problemas como puedas antes de que termine el tiempo.';

  @override
  String get rushStart => 'Empezar';

  @override
  String get rushMistakes => 'Errores';

  @override
  String get rushRemainingMistakes => 'Errores restantes';

  @override
  String get rushSolved => '¡Problema resuelto!';

  @override
  String get rushWaitingResult => 'Esperando el resultado del servidor...';

  @override
  String get rushRetryMove => 'Reintentar jugada';

  @override
  String get rushRecoverSession => 'Recuperar sesión';

  @override
  String get rushRecoverPrevious => 'Recuperar sesión anterior';

  @override
  String get rushTimeExpired => '¡Tiempo agotado!';

  @override
  String get rushMistakeLimit => 'Límite de errores alcanzado';

  @override
  String get rushPoolExhausted => 'Todos los problemas disponibles completados';

  @override
  String get rushLeaveTitle => '¿Quieres salir de la partida?';

  @override
  String get rushLeaveBody =>
      'Tu sesión de Puzzle Rush terminará y tu puntuación no se añadirá a la clasificación.';

  @override
  String get rushLeaveContinue => 'Seguir jugando';

  @override
  String get rushLeaveConfirm => 'Salir de la partida';

  @override
  String get rushLeaveFailed =>
      'No se pudo finalizar la sesión. Vuelve a intentarlo.';

  @override
  String get rushAbandoned => 'Sesión abandonada';

  @override
  String get rushFinalScore => 'Puntuación final';

  @override
  String get rushPlayAgain => 'Jugar de nuevo';

  @override
  String get rushRankings => 'Clasificaciones';

  @override
  String get rushHistory => 'Historial';

  @override
  String get rushLoadFailed => 'No se pudieron cargar los datos.';

  @override
  String get rushNoStatistics => 'No hay estadísticas disponibles.';

  @override
  String get rushGamesPlayed => 'Partidas jugadas';

  @override
  String get rushBestScore => 'Mejor puntuación';

  @override
  String get rushSolvedPuzzles => 'Problemas resueltos';

  @override
  String get rushWrongMoves => 'Jugadas incorrectas';

  @override
  String get rushAverageScore => 'Puntuación media';

  @override
  String get rushNoHistory => 'No hay partidas de maratón completadas.';

  @override
  String get rushOpenFailed => 'No se pudo abrir el maratón.';

  @override
  String rushMinutes(int count) {
    return '$count min';
  }

  @override
  String rushPageNumber(int page) {
    return 'Página $page';
  }

  @override
  String rushMistakeValue(int count) {
    return 'Errores: $count';
  }

  @override
  String rushScoreValue(int score) {
    return 'Puntuación: $score';
  }

  @override
  String get gameModes => 'Modos de juego';

  @override
  String get practiceDescription =>
      'Resuelve problemas de ajedrez sin límite de tiempo.';

  @override
  String get practiceTitle => 'Entrenamiento';

  @override
  String get gameModeOpenFailed => 'No se pudo abrir el modo de juego.';

  @override
  String get practiceStatistics => 'Estadísticas de entrenamiento';

  @override
  String get practiceImprove => 'Mejora tus habilidades';

  @override
  String get practiceDifficulty => 'Dificultad';

  @override
  String get practiceAny => 'Cualquiera';

  @override
  String get practiceBeginner => 'Principiante';

  @override
  String get practiceEasy => 'Fácil';

  @override
  String get practiceIntermediate => 'Intermedio';

  @override
  String get practiceHard => 'Difícil';

  @override
  String get practiceExpert => 'Experto';

  @override
  String get practiceMaster => 'Maestro';

  @override
  String get practiceStart => 'Iniciar entrenamiento';

  @override
  String get practiceSolved => 'Resuelto';

  @override
  String get practiceMistakes => 'Errores';

  @override
  String get practiceHints => 'Pistas';

  @override
  String get practiceWrongMove => 'Jugada incorrecta';

  @override
  String get practicePuzzleSolved => '¡Problema resuelto!';

  @override
  String get practicePuzzleSkipped => 'Problema omitido';

  @override
  String get practiceHint => 'Pista';

  @override
  String get practiceSolution => 'Solución';

  @override
  String get practiceSkip => 'Omitir';

  @override
  String get practiceShowSolution => 'Mostrar solución';

  @override
  String get practiceNextPuzzle => 'Siguiente problema';

  @override
  String get practiceFinish => 'Finalizar entrenamiento';

  @override
  String get practiceCancel => 'Cancelar';

  @override
  String get practiceConfirm => 'Confirmar';

  @override
  String get practiceSkipQuestion => '¿Omitir problema?';

  @override
  String get practiceSkipMessage => 'Este problema se marcará como omitido.';

  @override
  String get practiceRevealQuestion => '¿Mostrar solución?';

  @override
  String get practiceRevealMessage => 'La solución se marcará como revelada.';

  @override
  String get practiceFinishQuestion => '¿Finalizar entrenamiento?';

  @override
  String get practiceFinishMessage => 'Tu sesión actual finalizará.';

  @override
  String get practiceRequestFailed => 'No se pudo completar la solicitud.';

  @override
  String get practiceRecover => 'Recuperar sesión';

  @override
  String get practiceChangePreferences => 'Cambiar preferencias';

  @override
  String get practiceCompleted => 'Entrenamiento completado';

  @override
  String get practiceTotalAttempts => 'Intentos totales';

  @override
  String get practicePerfectPuzzles => 'Soluciones perfectas';

  @override
  String get practiceSkippedPuzzles => 'Problemas omitidos';

  @override
  String get practiceRevealedSolutions => 'Soluciones reveladas';

  @override
  String get practiceCorrectMoves => 'Jugadas correctas';

  @override
  String get practiceAgain => 'Entrenar de nuevo';

  @override
  String get practiceSignIn => 'Inicia sesión para ver tus estadísticas.';

  @override
  String get practiceOverview => 'Resumen';

  @override
  String get practiceThemes => 'Temas';

  @override
  String get practiceHistory => 'Historial';

  @override
  String get practiceLoadFailed => 'No se pudieron cargar los datos.';

  @override
  String get practiceNoStats => 'No hay estadísticas disponibles.';

  @override
  String get practiceSolvedPuzzles => 'Problemas resueltos';

  @override
  String get practiceWrongMoves => 'Jugadas incorrectas';

  @override
  String get practiceHintsUsed => 'Pistas utilizadas';

  @override
  String get practiceAverageTime => 'Tiempo medio de resolución';

  @override
  String get practiceTotalTime => 'Tiempo total de entrenamiento';

  @override
  String get practiceAccuracy => 'Precisión';

  @override
  String get practiceSolveRate => 'Tasa de resolución';

  @override
  String get practiceNoThemeStats => 'No hay estadísticas por tema.';

  @override
  String get practiceStrongest => 'Temas más fuertes';

  @override
  String get practiceWeakest => 'Temas por mejorar';

  @override
  String get practiceMorePuzzles =>
      'Resuelve más problemas para desbloquear análisis.';

  @override
  String get practiceMinimumAttempts => 'Intentos mínimos por tema';

  @override
  String get practiceAllThemeStats => 'Todas las estadísticas por tema';

  @override
  String get practiceAttempts => 'Intentos';

  @override
  String get practicePerfect => 'Perfecto';

  @override
  String get practiceAll => 'Todos';

  @override
  String get practiceSkipped => 'Omitido';

  @override
  String get practiceRevealed => 'Solución revelada';

  @override
  String get practiceNoHistory => 'Todavía no hay historial.';

  @override
  String get practicePreviousPage => 'Página anterior';

  @override
  String get practiceNextPage => 'Página siguiente';

  @override
  String get practicePage => 'Página';

  @override
  String get practiceRating => 'Puntuación';

  @override
  String get practicePuzzleThemes => 'Temas de problemas';

  @override
  String get practiceAllThemes => 'Todos los temas';

  @override
  String get practiceClearSelection => 'Borrar selección';

  @override
  String get practiceThemesFailed => 'No se pudieron cargar los temas.';

  @override
  String get practiceSearchThemes => 'Buscar temas';

  @override
  String get practiceNoThemes => 'No se encontraron temas.';

  @override
  String get practiceRefresh => 'Actualizar';

  @override
  String get practiceRetry => 'Reintentar';

  @override
  String get socialFriends => 'Amigos';

  @override
  String get socialFindFriends => 'Buscar amigos';

  @override
  String get socialRequests => 'Solicitudes';

  @override
  String get socialRankings => 'Clasificación';

  @override
  String get socialSettings => 'Ajustes sociales';

  @override
  String get socialBlockedUsers => 'Usuarios bloqueados';

  @override
  String get socialPrivacy => 'Privacidad social';

  @override
  String get socialSignInRequired =>
      'Inicia sesión para usar las funciones sociales.';

  @override
  String get socialSessionChanged =>
      'La sesión ha cambiado. Vuelve a abrir esta página.';

  @override
  String get socialUnblockQuestion => '¿Desbloquear al usuario?';

  @override
  String get socialUnblock => 'Desbloquear';

  @override
  String get socialUnblocked => 'Usuario desbloqueado.';

  @override
  String get socialUnblockFailed => 'No se pudo desbloquear al usuario.';

  @override
  String get socialRefresh => 'Actualizar';

  @override
  String get socialNoBlockedUsers => 'No hay usuarios bloqueados.';

  @override
  String get socialBlockedLoadFailed =>
      'No se pudieron cargar los usuarios bloqueados.';

  @override
  String get socialLoadMore => 'Cargar más';

  @override
  String socialBlockedOn(String date) {
    return 'Bloqueado el $date';
  }

  @override
  String get socialDailyPuzzle => 'Puzzle diario';

  @override
  String get socialPuzzleRush => 'Puzzle Rush';

  @override
  String get socialThreeMinutes => '3 min';

  @override
  String get socialFiveMinutes => '5 min';

  @override
  String get socialPeriod => 'Período';

  @override
  String get socialDaily => 'Diario';

  @override
  String get socialWeekly => 'Semanal';

  @override
  String get socialMonthly => 'Mensual';

  @override
  String get socialAllTime => 'Histórico';

  @override
  String socialSolvedCount(int count) {
    return '$count resueltos';
  }

  @override
  String get socialRankingsLoadFailed => 'No se pudo cargar la clasificación.';

  @override
  String get socialNoRankings => 'No hay datos de clasificación.';

  @override
  String get socialNoFriends => 'Todavía no tienes amigos.';

  @override
  String get socialFriendsLoadFailed => 'No se pudieron cargar los amigos.';

  @override
  String socialFriendsSince(String date) {
    return 'Amigos desde el $date';
  }

  @override
  String get socialOperationCompleted => 'Operación completada.';

  @override
  String get socialOperationFailed => 'No se pudo completar la operación.';

  @override
  String socialSentAt(String date) {
    return 'Enviado: $date';
  }

  @override
  String socialExpiresAt(String date) {
    return 'Caduca: $date';
  }

  @override
  String get socialAccept => 'Aceptar';

  @override
  String get socialReject => 'Rechazar';

  @override
  String get socialRejectQuestion => '¿Rechazar la solicitud?';

  @override
  String get socialCancelRequestQuestion => '¿Cancelar la solicitud?';

  @override
  String get socialCancelRequest => 'Cancelar solicitud';

  @override
  String get socialIncoming => 'Recibidas';

  @override
  String get socialOutgoing => 'Enviadas';

  @override
  String get socialRequestsLoadFailed =>
      'No se pudieron cargar las solicitudes.';

  @override
  String get socialNoIncoming => 'No hay solicitudes recibidas.';

  @override
  String get socialNoOutgoing => 'No hay solicitudes enviadas.';

  @override
  String get socialSearchUsername => 'Buscar nombre de usuario';

  @override
  String get socialClearSearch => 'Borrar búsqueda';

  @override
  String get socialSearchFailed => 'No se pudieron buscar usuarios.';

  @override
  String get socialSearchPrompt => 'Busca un nombre de usuario.';

  @override
  String get socialNoUsers => 'No se encontraron usuarios.';

  @override
  String get socialEveryone => 'Todos';

  @override
  String get socialFriendsOnly => 'Solo amigos';

  @override
  String get socialNobody => 'Nadie';

  @override
  String get socialPrivacySaved => 'Configuración de privacidad guardada.';

  @override
  String get socialPrivacySaveFailed =>
      'No se pudo guardar la configuración de privacidad.';

  @override
  String get socialPrivacyLoadFailed =>
      'No se pudo cargar la configuración de privacidad.';

  @override
  String get socialPrivacyDescription =>
      'Elige quién puede interactuar contigo.';

  @override
  String get socialFriendRequests => 'Solicitudes de amistad';

  @override
  String get socialMessages => 'Mensajes';

  @override
  String get socialBattleInvitations => 'Invitaciones a duelo';

  @override
  String get socialOnlineStatus => 'Estado en línea';

  @override
  String get socialLastSeen => 'Última conexión';

  @override
  String get socialSaveChanges => 'Guardar cambios';

  @override
  String get socialDiscardChanges => 'Descartar cambios';

  @override
  String get socialBlockQuestion => '¿Bloquear al usuario?';

  @override
  String socialBlockDescription(String username) {
    return '¿Bloquear a $username? Tus interacciones con este usuario estarán restringidas.';
  }

  @override
  String get socialBlock => 'Bloquear';

  @override
  String get socialReportSubmitted => 'Denuncia enviada.';

  @override
  String get socialNotFriends => 'No sois amigos';

  @override
  String get socialRequestSent => 'Solicitud enviada';

  @override
  String get socialIncomingRequest => 'Solicitud recibida';

  @override
  String get socialBlocked => 'Bloqueado';

  @override
  String get socialUnavailable => 'No disponible';

  @override
  String get socialOffline => 'Desconectado';

  @override
  String get socialOnline => 'En línea';

  @override
  String get socialInGame => 'En partida';

  @override
  String get socialStatusUnavailable => 'Estado no disponible';

  @override
  String get socialSendFriendRequest => 'Enviar solicitud de amistad';

  @override
  String get socialAcceptRequest => 'Aceptar solicitud';

  @override
  String get socialRejectRequest => 'Rechazar solicitud';

  @override
  String get socialRemoveFriendQuestion => '¿Eliminar amigo?';

  @override
  String get socialRemove => 'Eliminar';

  @override
  String get socialRemoveFriend => 'Eliminar amigo';

  @override
  String get socialBlockUser => 'Bloquear usuario';

  @override
  String get socialReportUser => 'Denunciar usuario';

  @override
  String get socialHarassment => 'Acoso';

  @override
  String get socialSpam => 'Spam';

  @override
  String get socialInappropriateContent => 'Contenido inapropiado';

  @override
  String get socialImpersonation => 'Suplantación de identidad';

  @override
  String get socialCheating => 'Trampas';

  @override
  String get socialOther => 'Otro';

  @override
  String get socialReportCooldown =>
      'Has denunciado recientemente a este usuario.';

  @override
  String get socialReportFailed => 'No se pudo enviar la denuncia.';

  @override
  String get socialReportReason => 'Motivo de la denuncia';

  @override
  String get socialDescriptionRequired => 'Descripción (obligatoria)';

  @override
  String get socialDescriptionOptional => 'Descripción (opcional)';

  @override
  String get socialProvideDescription => 'Introduce una descripción.';

  @override
  String get socialDescriptionTooLong => 'La descripción es demasiado larga.';

  @override
  String get socialSubmitReport => 'Enviar denuncia';

  @override
  String get messagingOperationFailedRetry =>
      'La operación falló. Inténtalo de nuevo.';

  @override
  String get messagingOperationFailed => 'Operación fallida';

  @override
  String get messagingCancel => 'Cancelar';

  @override
  String get messagingConfirm => 'Confirmar';

  @override
  String get messagingEditMessage => 'Editar mensaje';

  @override
  String get messagingSave => 'Guardar';

  @override
  String get messagingReportMessage => 'Denunciar mensaje';

  @override
  String get messagingHarassment => 'Acoso';

  @override
  String get messagingSpam => 'Spam';

  @override
  String get messagingInappropriateContent => 'Contenido inapropiado';

  @override
  String get messagingThreat => 'Amenaza';

  @override
  String get messagingOther => 'Otro';

  @override
  String get messagingDescription => 'Descripción';

  @override
  String get messagingReport => 'Denunciar';

  @override
  String get messagingDeleteEveryoneQuestion => '¿Eliminar para todos?';

  @override
  String get messagingDeleteEveryoneDescription =>
      'Este mensaje se eliminará para ambos usuarios.';

  @override
  String get messagingDeleteSelfQuestion => '¿Eliminar para mí?';

  @override
  String get messagingDeleteSelfDescription =>
      'Este mensaje se ocultará de tu conversación.';

  @override
  String get messagingReportSubmitted => 'Denuncia enviada';

  @override
  String get messagingClearQuestion => '¿Limpiar conversación?';

  @override
  String get messagingClearDescription => 'Tu historial actual quedará oculto.';

  @override
  String get messagingRefresh => 'Actualizar';

  @override
  String get messagingMute => 'Silenciar';

  @override
  String get messagingUnmute => 'Activar sonido';

  @override
  String get messagingClearConversation => 'Limpiar conversación';

  @override
  String get messagingConversationLoadFailed =>
      'No se pudo cargar la conversación. Reintentar';

  @override
  String get messagingApprovalRequired =>
      'Tu primer mensaje puede requerir aprobación.';

  @override
  String get messagingDiscardQuestion => '¿Descartar mensaje pendiente?';

  @override
  String get messagingDiscardDescription =>
      'Se detendrán los reintentos. Es posible que el mensaje ya haya llegado al servidor.';

  @override
  String get messagingMessagesLoadFailed =>
      'No se pudieron cargar los mensajes. Reintentar';

  @override
  String get messagingLoadOlder => 'Cargar mensajes anteriores';

  @override
  String get messagingNoMessagesYet => 'Todavía no hay mensajes';

  @override
  String get messagingRestorePending => 'Restaurar mensajes pendientes';

  @override
  String get messagingSessionChanged => 'Sesión modificada';

  @override
  String get messagingRequests => 'Solicitudes de mensajes';

  @override
  String get messagingNoConversations => 'Todavía no hay conversaciones';

  @override
  String get messagingConversation => 'Conversación';

  @override
  String get messagingLoading => 'Cargando...';

  @override
  String get messagingLoadMore => 'Cargar más';

  @override
  String get messagingIncoming => 'Recibidas';

  @override
  String get messagingOutgoing => 'Enviadas';

  @override
  String get messagingRequestsLoadFailed =>
      'No se pudieron cargar las solicitudes. Reintentar';

  @override
  String get messagingNoRequests => 'No hay solicitudes de mensajes';

  @override
  String get messagingAccept => 'Aceptar';

  @override
  String get messagingReject => 'Rechazar';

  @override
  String get messagingCancelRequest => 'Cancelar solicitud';

  @override
  String get messagingUnavailableUser => 'Usuario no disponible';

  @override
  String get messagingNoMessages => 'Sin mensajes';

  @override
  String get messagingMessageDeleted => 'Mensaje eliminado';

  @override
  String get messagingSystemMessage => 'Mensaje del sistema';

  @override
  String get messagingDeleteEveryone => 'Eliminar para todos';

  @override
  String get messagingDeleteSelf => 'Eliminar para mí';

  @override
  String get messagingEdited => 'Editado';

  @override
  String get messagingWriteMessage => 'Escribe un mensaje';

  @override
  String get messagingSend => 'Enviar';

  @override
  String get messagingSending => 'Enviando...';

  @override
  String get messagingPendingDelivery => 'Envío pendiente';

  @override
  String get messagingRetry => 'Reintentar';

  @override
  String get messagingDiscard => 'Descartar';

  @override
  String get messagingTyping => 'Escribiendo...';

  @override
  String get navigationMore => 'Más';

  @override
  String get battleTitle => 'Duelo';

  @override
  String get battleWhiteToMove => 'Turno de blancas';

  @override
  String get battleBlackToMove => 'Turno de negras';

  @override
  String get battleStatistics => 'Estadísticas de duelo';

  @override
  String get battleChallenge => 'Desafía a tu rival';

  @override
  String get battleChallengeDescription =>
      'Consigue más puntos que tu rival antes de que termine el tiempo.';

  @override
  String get battleThreeMinutes => '3 minutos';

  @override
  String get battleFiveMinutes => '5 minutos';

  @override
  String get battleFindOpponent => 'Buscar rival';

  @override
  String get battleInvitations => 'Invitaciones de duelo';

  @override
  String get battleRankedGames => 'Partidas clasificatorias';

  @override
  String get battleRankedSection => 'Partidas clasificatorias';

  @override
  String get battleWins => 'Victorias';

  @override
  String get battleLosses => 'Derrotas';

  @override
  String get battleDraws => 'Empates';

  @override
  String get battleFriendlyGames => 'Partidas amistosas';

  @override
  String get battleRankedFriendlyGames => 'Partidas amistosas clasificatorias';

  @override
  String get battleWinStreak => 'Racha de victorias';

  @override
  String get battleBestStreak => 'Mejor racha';

  @override
  String get battleStreaksSection => 'Rachas y partidas amistosas';

  @override
  String get battlePuzzlePerformance => 'Rendimiento de problemas';

  @override
  String get battleSolvedPuzzles => 'Problemas resueltos';

  @override
  String get battleSkippedPuzzles => 'Problemas omitidos';

  @override
  String get battleWrongMoves => 'Movimientos incorrectos';

  @override
  String get battleCorrectMoves => 'Movimientos correctos';

  @override
  String get battleHistory => 'Historial de partidas';

  @override
  String get battleAllMatches => 'Todas las partidas';

  @override
  String get battleClearFilter => 'Borrar filtro';

  @override
  String get battleNoMatches => 'No se encontraron partidas.';

  @override
  String get battleLoadMore => 'Mostrar más';

  @override
  String get battleCompleted => 'Partida finalizada';

  @override
  String get battleYou => 'Tú';

  @override
  String get battleOpponent => 'Rival';

  @override
  String get battleSolved => 'Resueltos';

  @override
  String get battleWrong => 'Errores';

  @override
  String get battleSkipped => 'Omitidos';

  @override
  String get battlePeakRating => 'Elo máximo';

  @override
  String get battleWinRate => 'Tasa de victorias';

  @override
  String get battleRatingChange => 'Cambio de Elo';

  @override
  String get battleCurrentRating => 'Elo actual';

  @override
  String get battleRatingPending => 'Finalizando la puntuación Elo...';
}
