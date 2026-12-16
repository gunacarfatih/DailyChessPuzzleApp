// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Turkish (`tr`).
class AppLocalizationsTr extends AppLocalizations {
  AppLocalizationsTr([String locale = 'tr']) : super(locale);

  @override
  String get playingWhite => 'Beyazla oynuyorsunuz';

  @override
  String get playingBlack => 'Siyahla oynuyorsunuz';

  @override
  String get checkingMove => 'İşleminiz doğrulanıyor…';

  @override
  String get appName => 'Checkrix';

  @override
  String get language => 'Dil';

  @override
  String get selectLanguage => 'Dil seç';

  @override
  String get cancel => 'Vazgeç';

  @override
  String get confirm => 'Onayla';

  @override
  String get save => 'Kaydet';

  @override
  String get close => 'Kapat';

  @override
  String get loading => 'Yükleniyor...';

  @override
  String get retry => 'Tekrar dene';

  @override
  String get home => 'Ana Sayfa';

  @override
  String get puzzle => 'Bulmaca';

  @override
  String get leaderboard => 'Liderlik Tablosu';

  @override
  String get profile => 'Profil';

  @override
  String get settings => 'Ayarlar';

  @override
  String get systemLanguage => 'Sistem dili';

  @override
  String get systemLanguageDescription => 'Cihazınızın dilini kullan';

  @override
  String get languageChangeFailed => 'Dil değiştirilemedi.';

  @override
  String get appSlogan => 'Checkrix - Düşün. Çöz. Ustalaş.';

  @override
  String get refreshStatistics => 'İstatistikleri yenile';

  @override
  String get yourStatistics => 'İstatistiklerin';

  @override
  String get statisticsSubtitle => 'Satranç yolculuğundaki ilerlemen';

  @override
  String get homeWelcome => 'Satranç dünyasına hoş geldin!';

  @override
  String get homeWelcomeDescription =>
      'Bugün kendini geliştir. Her hamle seni daha iyi bir oyuncu yapar.';

  @override
  String get dailyPuzzle => 'Günün bulmacası';

  @override
  String get findYourMove => 'Hamleni bul!';

  @override
  String get dailyPuzzleDescription =>
      'Bugünün satranç problemini çöz ve puanını kazan.';

  @override
  String get startPuzzle => 'Bulmacaya Başla';

  @override
  String get totalScore => 'Toplam Puan';

  @override
  String get solvedPuzzles => 'Çözülen';

  @override
  String get profileProgressLoading => 'Profil ilerlemen yükleniyor...';

  @override
  String get profileProgressError => 'Oyuncu ilerlemesi alınamadı';

  @override
  String get profileNotLoaded => 'Profil bilgileri henüz yüklenmedi.';

  @override
  String levelNumber(int level) {
    return 'Seviye $level';
  }

  @override
  String get totalExperience => 'Toplam deneyim';

  @override
  String nextLevelProgress(int level) {
    return 'Seviye $level ilerlemesi';
  }

  @override
  String streakDays(int count) {
    return '$count gün';
  }

  @override
  String get currentStreak => 'Günlük seri';

  @override
  String get bestStreak => 'En iyi seri';

  @override
  String get profileProgressRefreshing => 'Oyuncu ilerlemesi güncelleniyor...';

  @override
  String get scoreRankRefreshing => 'Puan ve sıralama güncelleniyor...';

  @override
  String get scoreRankRefreshFailed => 'Puan ve sıralama güncellenemedi';

  @override
  String get scoreRankLoading => 'Puan ve sıralama yükleniyor...';

  @override
  String get scoreRankLoadFailed => 'Puan ve sıralama alınamadı';

  @override
  String get informationLoadFailed => 'Bilgiler alınamadı.';

  @override
  String get yourRankLoading => 'Sıralaman yükleniyor...';

  @override
  String yourGlobalRank(int rank) {
    return 'Genel sıralaman: #$rank';
  }

  @override
  String get rankLoadFailed => 'Sıralama bilgisi alınamadı.';

  @override
  String get rankNotLoaded => 'Sıralama bilgisi henüz yüklenmedi.';

  @override
  String get noRankYet => 'Henüz sıralama kaydın yok.';

  @override
  String get competeWithPlayers => 'Diğer oyuncularla yarış!';

  @override
  String get dailyTip => 'Günün tavsiyesi';

  @override
  String get dailyTipDescription =>
      'Hamle yapmadan önce rakibinin tehditlerini ve kendi taşlarının güvenliğini kontrol et.';

  @override
  String get bonusPuzzle => 'Bonus Bulmaca';

  @override
  String get wrongMoveWarning => 'Yanlış Hamle!';

  @override
  String get wrongMove => 'Yanlış hamle';

  @override
  String get wrongMoveRetry => 'Yanlış hamle. Tekrar dene!';

  @override
  String get correctMove => 'Doğru hamle!';

  @override
  String get correctMoveYourTurn => 'Doğru hamle! Sıra sende.';

  @override
  String get yourTurnFindMove => 'Sıra sende! Doğru hamleyi bul.';

  @override
  String get greatMove => 'Harika hamle!';

  @override
  String get hint => 'İpucu';

  @override
  String get getHint => 'İpucu Al';

  @override
  String get hintUsed => 'İpucu Kullanıldı';

  @override
  String get hintUsage => 'İpucu kullanımı';

  @override
  String get hintStartSquare => 'Doğru hamlenin başlangıç karesi:';

  @override
  String get refreshBoard => 'Tahtayı Yenile';

  @override
  String get refreshPuzzle => 'Bulmacayı yenile';

  @override
  String get returnToDailyPuzzle => 'Günlük Bulmacaya Dön';

  @override
  String get goBack => 'Geri Dön';

  @override
  String get solveAgain => 'Tekrar Çöz';

  @override
  String get time => 'Süre';

  @override
  String get remainingTime => 'Kalan süre';

  @override
  String get solutionTime => 'Çözüm süresi';

  @override
  String get completed => 'Tamamlandı';

  @override
  String get used => 'Kullanıldı';

  @override
  String get notUsed => 'Kullanılmadı';

  @override
  String get puzzleStatus => 'Bulmaca durumu';

  @override
  String get attemptStatistics => 'Deneme İstatistikleri';

  @override
  String get difficultyEasy => 'Kolay';

  @override
  String get difficultyMedium => 'Orta';

  @override
  String get difficultyHard => 'Zor';

  @override
  String get puzzleLoading => 'Bulmaca yükleniyor...';

  @override
  String get puzzleLoadFailed => 'Bulmaca yüklenemedi';

  @override
  String get puzzleNotFound => 'Bulmaca bulunamadı.';

  @override
  String get puzzleBoardFailed => 'Bulmaca tahtası oluşturulamadı.';

  @override
  String get puzzleCompleted => 'Bulmaca Tamamlandı!';

  @override
  String get bonusPuzzleCompleted => 'Bonus Bulmaca Tamamlandı!';

  @override
  String get operationFailed => 'İşlem tamamlanamadı';

  @override
  String get starting => 'Başlatılıyor...';

  @override
  String puzzleNumber(int id) {
    return 'Bulmaca #$id';
  }

  @override
  String hintMovePiece(String square) {
    return 'İpucu: $square karesindeki taşı hareket ettir.';
  }

  @override
  String secondsShort(int seconds) {
    return '$seconds sn';
  }

  @override
  String serverRemainingTime(int seconds) {
    return 'Sunucudaki kalan süre: $seconds saniye';
  }

  @override
  String bonusScoreValue(int score) {
    return 'Bonus puanı: $score';
  }

  @override
  String get bonusPreparing => 'Bonus bulmaca hazırlanıyor...';

  @override
  String get puzzlePreviouslyCompleted => 'Bu bulmacayı daha önce tamamladın.';

  @override
  String get puzzleReady => 'Hazır olduğunda bulmacaya başlayabilirsin.';

  @override
  String get puzzleSessionStarting => 'Bulmaca oturumu başlatılıyor...';

  @override
  String get sessionAlreadyCompleted => 'Bu oturum zaten tamamlanmış.';

  @override
  String get puzzleStartFailed => 'Bulmaca başlatılamadı.';

  @override
  String get waitForOpponent => 'Rakip hamlesinin tamamlanmasını bekle.';

  @override
  String get moveSendFailed => 'Hamle gönderilemedi.';

  @override
  String get moveSendRetry => 'Hamle gönderilemedi. Tekrar deneyebilirsin.';

  @override
  String get replayCompleted => 'Tekrar çözümü başarıyla tamamladın!';

  @override
  String get puzzleSolvedCongratulations =>
      'Tebrikler! Bulmacayı başarıyla çözdün.';

  @override
  String get sessionContinues =>
      'Oturum sunucuda devam ediyor. Hamlelerini göndermeye devam edebilirsin.';

  @override
  String get bonusReady => 'Hazır olduğunda bonus bulmacaya başlayabilirsin.';

  @override
  String get bonusResumed => 'Bonus denemen kaldığı yerden devam ediyor.';

  @override
  String get bonusStarting => 'Bonus bulmaca başlatılıyor...';

  @override
  String get bonusTimerStarted =>
      '5 dakikalık süren başladı! Doğru hamleyi bul.';

  @override
  String get bonusStartFailed => 'Bonus başlatılamadı.';

  @override
  String get bonusExpirationChecking =>
      'Süre doldu! Bonus durumu kontrol ediliyor.';

  @override
  String get bonusExpirationUnconfirmed =>
      'Süre doldu. Sunucu durumu henüz doğrulanamadı.';

  @override
  String get bonusTimeExpired => 'Bonus süresi doldu.';

  @override
  String get bonusStatusChecked => 'Bonus durumu sunucudan kontrol edildi.';

  @override
  String get bonusAlreadyCompleted => 'Bonus bulmaca zaten tamamlandı.';

  @override
  String get bonusResultSaving => 'Bonus sonucu kaydediliyor...';

  @override
  String get bonusScoreSaved => 'Tebrikler! Bonus puanın kaydedildi.';

  @override
  String get bonusResultSaveFailed =>
      'Bonus çözüldü ancak sonuç kaydedilemedi.';

  @override
  String get bonusScreenExited => 'Bonus ekranından ayrıldın.';

  @override
  String get puzzleWaiting => 'Bulmaca seni bekliyor!';

  @override
  String get dailyPuzzleAlreadySolvedDescription =>
      'Günlük bulmacayı tamamladın. İstersen tekrar çözebilir veya bonus hakkını kullanabilirsin.';

  @override
  String get puzzleStartDescription =>
      'Hazır olduğunda başla. Süren butona bastığın anda başlayacak.';

  @override
  String get solutionScore => 'Çözüm puanın';

  @override
  String get serverCalculatesScore =>
      'Sunucu çözüm tamamlandığında puanı hesaplar.';

  @override
  String get maximumScoreTip => 'En yüksek puan için hızlı ve hatasız çöz!';

  @override
  String get replayCongratulations => 'Tekrar Tebrikler!';

  @override
  String get greatJob => 'Harika İş Çıkardın!';

  @override
  String get replayResultDescription =>
      'Bu oturumun puanı ayrıca hesaplandı. İlk günlük puanın ve liderlik tablosundaki kaydın korunuyor.';

  @override
  String get dailyPuzzleSuccessDescription =>
      'Günün bulmacasını başarıyla tamamladın.';

  @override
  String get sessionScore => 'Bu oturumun puanı';

  @override
  String get sessionScoreDescription =>
      'Bu denemenin süre, hata ve ipucu bilgilerine göre hesaplanan puanı.';

  @override
  String get acceptedDailyScore =>
      'Liderlik tablosuna kaydedilen günlük puanın';

  @override
  String get scoreUnavailable => 'Puan bilgisi alınamadı';

  @override
  String get replayScorePreserved =>
      'İlk günlük puanın korunuyor; bu tekrar denemesi liderlik tablosunu değiştirmedi.';

  @override
  String get firstDailyScoreDescription =>
      'Bu, liderlik tablosuna kaydedilen ilk günlük puanındır.';

  @override
  String get bonusLoadFailed => 'Bonus bulmaca yüklenemedi.';

  @override
  String get bonusTimeDescription => 'Ek puan kazanmak için 300 saniyen var.';

  @override
  String get bonusWaiting => 'Bonus Bulmaca Seni Bekliyor!';

  @override
  String get bonusStartDescription =>
      'Bonus bulmacayı çözerek ek puan kazanabilirsin. 5 dakikalık süren yalnızca başla butonuna bastığında başlayacak.';

  @override
  String get startBonusPuzzle => 'Bonus Bulmacaya Başla';

  @override
  String get bonusExpiredTitle => 'Bonus Süresi Doldu';

  @override
  String get bonusCompletedTitle => 'Bonus Tamamlandı!';

  @override
  String get bonusExpiredDescription =>
      '5 dakikalık bonus süresini tamamlayamadın.';

  @override
  String get bonusSuccessDescription => 'Bonus bulmacayı başarıyla çözdün.';

  @override
  String get yourBonusScore => 'Bonus puanın';

  @override
  String get bonusNoScore => 'Bu denemeden puan kazanamadın.';

  @override
  String get bonusScoreRecorded => 'Puanın sunucuya kaydedildi.';

  @override
  String get continueBonusPuzzle => 'Bonus Bulmacaya Devam Et';

  @override
  String get solveBonusPuzzle => 'Bonus Bulmacayı Çöz';

  @override
  String get todayBonusExpired => 'Bugünkü bonus süren doldu.';

  @override
  String get todayBonusCompleted => 'Bugünkü bonus bulmacanı tamamladın.';

  @override
  String get bonusActiveDescription =>
      'Bonus denemen başlatıldı. Süre işlemeye devam ediyor. Başlatılmış bir deneme yeniden başlatılamaz.';

  @override
  String get bonusEarnedDescription =>
      'Hatasız çözümün sayesinde 5 dakikalık bonus bulmaca hakkı kazandın. İstediğin zaman başlatabilirsin.';

  @override
  String get bonusPuzzleResult => 'Bonus Bulmaca Sonucu';

  @override
  String get bonusAttemptStarted => 'Bonus Denemen Başlatıldı';

  @override
  String get bonusPuzzleEarned => 'Bonus Bulmaca Kazandın!';

  @override
  String get openBonusPuzzle => 'Bonus Bulmacayı Aç';

  @override
  String get countryPreferenceUpdateFailed => 'Ülke tercihi güncellenemedi.';

  @override
  String get player => 'Oyuncu';

  @override
  String get noRankingData => 'Henüz sıralama verisi bulunmuyor.';

  @override
  String get topPlayers => 'En İyi Oyuncular';

  @override
  String get topPlayersDescription => 'En yüksek puana sahip oyuncular';

  @override
  String get global => 'Global';

  @override
  String get selectCountry => 'Ülke seç';

  @override
  String get periodDaily => 'Günlük';

  @override
  String get periodWeekly => 'Haftalık';

  @override
  String get periodMonthly => 'Aylık';

  @override
  String get periodAllTime => 'Tüm Zamanlar';

  @override
  String get youBadge => 'SEN';

  @override
  String get otherRankings => 'Diğer Sıralamalar';

  @override
  String get yourRanking => 'SENİN SIRALAMAN';

  @override
  String get leaderboardLoadFailed => 'Liderlik tablosu yüklenemedi.';

  @override
  String get searchCountry => 'Ülke ara';

  @override
  String puzzleCount(int count) {
    return '$count bulmaca';
  }

  @override
  String playerSolvedPuzzleCount(int count) {
    return '$count bulmaca çözdü';
  }

  @override
  String yourSolvedPuzzleCount(int count) {
    return '$count bulmaca çözdün';
  }

  @override
  String pointsValue(int points) {
    return '$points puan';
  }

  @override
  String get noCountriesFound => 'Ülke bulunamadı.';

  @override
  String get clearSearch => 'Aramayı temizle';

  @override
  String get login => 'Giriş Yap';

  @override
  String get register => 'Kayıt Ol';

  @override
  String get loginSuccess => 'Giriş başarılı. Hoş geldin!';

  @override
  String get loginFailed => 'Giriş yapılamadı.';

  @override
  String get googleLoginSuccess => 'Google ile giriş başarılı. Hoş geldin!';

  @override
  String get googleLoginFailed => 'Google ile giriş yapılamadı.';

  @override
  String get serverConnectionFailed =>
      'Sunucuya bağlanırken bir hata oluştu. Lütfen tekrar deneyin.';

  @override
  String get googleAccountLinkRequired =>
      'Bu e-posta adresiyle daha önce normal kayıt yapılmış. Önce e-posta ve şifrenle giriş yapmalısın.';

  @override
  String get googleLoginRetry =>
      'Google ile giriş sırasında bir hata oluştu. Lütfen tekrar deneyin.';

  @override
  String get welcomeBack => 'Tekrar Hoş Geldin!';

  @override
  String get loginDescription =>
      'Hesabına giriş yap ve satranç yolculuğuna devam et.';

  @override
  String get email => 'E-posta';

  @override
  String get emailRequired => 'E-posta adresini gir.';

  @override
  String get invalidEmail => 'Geçerli bir e-posta gir.';

  @override
  String get password => 'Şifre';

  @override
  String get passwordRequired => 'Şifreni gir.';

  @override
  String get forgotPassword => 'Şifremi unuttum';

  @override
  String get or => 'veya';

  @override
  String get signInWithGoogle => 'Google ile Giriş Yap';

  @override
  String get noAccountYet => 'Henüz hesabın yok mu?';

  @override
  String get registrationSuccess =>
      'Hesabın oluşturuldu. Giriş yaptıktan sonra profil ekranından e-postanı doğrulayabilirsin.';

  @override
  String get registrationFailed => 'Kayıt işlemi başarısız.';

  @override
  String get createAccount => 'Hesap Oluştur';

  @override
  String get joinUs => 'Aramıza Katıl!';

  @override
  String get registrationDescription =>
      'Hesabını oluştur ve satranç yolculuğuna kendi hesabınla devam et.';

  @override
  String get username => 'Kullanıcı adı';

  @override
  String get usernameRequired => 'Kullanıcı adı gir.';

  @override
  String get usernameLength => 'Kullanıcı adı 3-50 karakter olmalı.';

  @override
  String get firstName => 'Ad';

  @override
  String get lastName => 'Soyad';

  @override
  String get firstNameRequired => 'Ad gir.';

  @override
  String get lastNameRequired => 'Soyad gir.';

  @override
  String get firstNameLength => 'Ad en fazla 50 karakter olabilir.';

  @override
  String get lastNameLength => 'Soyad en fazla 50 karakter olabilir.';

  @override
  String get passwordLength => 'Şifre 8-128 karakter olmalı.';

  @override
  String get confirmPassword => 'Şifre tekrar';

  @override
  String get confirmPasswordRequired => 'Şifreni tekrar gir.';

  @override
  String get passwordsDoNotMatch => 'Şifreler eşleşmiyor.';

  @override
  String get guestProgressSeparate =>
      'Yeni hesabın sıfırdan başlayacak. Misafir oyun geçmişin ve puanların ayrı kalacak.';

  @override
  String get sessionChangedReturnToProfile =>
      'Oturum değişti. Lütfen profil ekranına dön.';

  @override
  String get verificationCodeRequired => '6 haneli doğrulama kodunu gir.';

  @override
  String get verificationCodeRequestReceived =>
      'Kod gönderme isteği alındı. Gelen kutunu ve spam klasörünü kontrol et.';

  @override
  String get operationFailedRetry => 'İşlem başarısız. Lütfen tekrar dene.';

  @override
  String get operationNotCompleted =>
      'İşlem tamamlanamadı. Lütfen tekrar dene.';

  @override
  String get emailVerification => 'E-posta Doğrulama';

  @override
  String get verifyEmailAddress => 'E-posta adresini doğrula';

  @override
  String get emailVerificationDescription =>
      'E-posta adresine gönderilen 6 haneli doğrulama kodunu gir.';

  @override
  String get verificationCodeValidity => 'Doğrulama kodu 15 dakika geçerlidir.';

  @override
  String get verificationCode => 'Doğrulama kodu';

  @override
  String get verifyEmail => 'E-postayı Doğrula';

  @override
  String get resendCode => 'Tekrar Kod Gönder';

  @override
  String get later => 'Daha Sonra';

  @override
  String get requestSendFailed => 'İstek gönderilemedi.';

  @override
  String get passwordResetCodeSent =>
      'Hesap varsa sıfırlama kodu e-postayla gönderildi.';

  @override
  String get passwordResetSuccess => 'Şifren güncellendi. Giriş yapabilirsin.';

  @override
  String get passwordResetFailed => 'Şifre sıfırlanamadı.';

  @override
  String get emailSixDigitCode => 'E-postadaki 6 haneli kod';

  @override
  String get newPassword => 'Yeni şifre';

  @override
  String get pleaseWait => 'Lütfen bekle...';

  @override
  String get updatePassword => 'Şifreyi Güncelle';

  @override
  String get sendPasswordResetCode => 'Sıfırlama Kodu Gönder';

  @override
  String get changePassword => 'Şifre Değiştir';

  @override
  String get setPassword => 'Şifre Belirle';

  @override
  String get currentPasswordRequired => 'Mevcut şifreni girmelisin.';

  @override
  String get newPasswordLength =>
      'Yeni şifre 8-128 karakter arasında olmalıdır.';

  @override
  String get newPasswordsDoNotMatch => 'Yeni şifreler birbiriyle eşleşmiyor.';

  @override
  String get newPasswordMustDiffer =>
      'Yeni şifren mevcut şifrenle aynı olamaz.';

  @override
  String get passwordOperationFailed => 'Şifre işlemi gerçekleştirilemedi.';

  @override
  String get passwordChangedSignInAgain =>
      'Şifren değiştirildi. Lütfen yeniden giriş yap.';

  @override
  String get passwordSetSuccess => 'Şifren başarıyla oluşturuldu.';

  @override
  String get passwordOperationError =>
      'Şifre işlemi sırasında bir hata oluştu.';

  @override
  String get invalidPasswordOrSession =>
      'Mevcut şifren hatalı veya oturumun geçersiz.';

  @override
  String get invalidSubmittedData =>
      'Gönderilen bilgiler geçersiz. Lütfen kontrol et.';

  @override
  String get serverUnreachable => 'Sunucuya ulaşılamadı. Lütfen tekrar dene.';

  @override
  String get invalidCurrentPassword => 'Mevcut şifren hatalı.';

  @override
  String get passwordAlreadySet => 'Hesabında zaten bir şifre bulunuyor.';

  @override
  String get passwordNotSet => 'Henüz hesabına bir şifre belirlenmemiş.';

  @override
  String get userNotFound => 'Kullanıcı hesabı bulunamadı.';

  @override
  String get invalidSessionSignInAgain =>
      'Oturum bilgileri geçersiz. Tekrar giriş yap.';

  @override
  String get changePasswordDescription =>
      'Hesabının güvenliği için önce mevcut şifreni doğrula.';

  @override
  String get setPasswordDescription =>
      'Hesabına e-posta ve şifre ile de giriş yapabilmek için bir şifre oluştur.';

  @override
  String get currentPassword => 'Mevcut şifre';

  @override
  String get confirmNewPassword => 'Yeni şifre tekrar';

  @override
  String get passwordLengthDescription =>
      'Şifren en az 8, en fazla 128 karakter olmalıdır.';

  @override
  String get profileLoadError => 'Profil bilgileri alınırken bir hata oluştu.';

  @override
  String get linkGoogleAccount => 'Google hesabını bağla';

  @override
  String get continueAction => 'Devam et';

  @override
  String get googleAccountLinked => 'Google hesabı bağlandı.';

  @override
  String get googleAccountLinkFailed => 'Google hesabı bağlanamadı.';

  @override
  String get chessPlayer => 'Satranç Oyuncusu';

  @override
  String get logout => 'Çıkış Yap';

  @override
  String get logoutConfirmation =>
      'Hesabından çıkış yapmak istediğine emin misin? Misafir kimliğin bu cihazda korunacak.';

  @override
  String get deleteAccountConfirmation => 'Hesabı sil?';

  @override
  String get deleteAccountWarning =>
      'Hesabın ve ilerlemen kalıcı olarak silinecek.';

  @override
  String get googleReauthenticationRequired =>
      'Google hesabını yeniden doğrulaman gerekiyor.';

  @override
  String get deleteAccount => 'Hesabı Sil';

  @override
  String get accountDeletionFailed => 'Hesap silinemedi.';

  @override
  String get accountDeletionRetry => 'Hesap silinemedi. Lütfen tekrar dene.';

  @override
  String get signedOut => 'Oturum kapatıldı.';

  @override
  String get logoutFailed => 'Çıkış yapılırken bir hata oluştu.';

  @override
  String get sessionRefreshing => 'Oturum güncelleniyor...';

  @override
  String get myProfile => 'Profilim';

  @override
  String get refresh => 'Yenile';

  @override
  String get profileLoading => 'Profil yükleniyor...';

  @override
  String get playerInformationPreparing => 'Oyuncu bilgilerin hazırlanıyor.';

  @override
  String get statistics => 'İstatistikler';

  @override
  String get playerInformation => 'Oyuncu Bilgileri';

  @override
  String get achievements => 'Başarımlar';

  @override
  String get puzzleHistory => 'Bulmaca Geçmişi';

  @override
  String get refreshProgress => 'İlerlemeyi yenile';

  @override
  String get registeredPlayer => 'Kayıtlı oyuncu';

  @override
  String get guestPlayer => 'Misafir oyuncu';

  @override
  String get usingGuestAccount => 'Misafir hesabı kullanıyorsun.';

  @override
  String get guestAccountDescription =>
      'Hesap oluşturarak puanlarını kalıcı olarak saklayabilir ve farklı cihazlardan erişebilirsin.';

  @override
  String get emailVerified => 'E-posta doğrulandı';

  @override
  String get emailNotVerified => 'E-posta doğrulanmadı';

  @override
  String get emailVerifiedDescription =>
      'E-posta adresin başarıyla doğrulandı.';

  @override
  String get emailNotVerifiedDescription =>
      'Hesap güvenliğini artırmak için e-posta adresini doğrulayabilirsin.';

  @override
  String get accountActive => 'Hesabın aktif';

  @override
  String get loggingOut => 'Çıkış yapılıyor...';

  @override
  String get globalRanking => 'Genel Sıralama';

  @override
  String get notYetAvailable => 'Henüz yok';

  @override
  String get profileStatisticsPending =>
      'İstatistikler, profil bilgileri alındığında gösterilecek.';

  @override
  String get notLoadedYet => 'Henüz yüklenmedi';

  @override
  String get noScoreRecordYet => 'Henüz puan kaydı yok';

  @override
  String get activePlayer => 'Aktif oyuncu';

  @override
  String get notSetYet => 'Henüz belirlenmedi';

  @override
  String get changeAccountCountry => 'Hesap ülkesini değiştir';

  @override
  String get countryChangeDescription =>
      'Geçmiş puanların eski ülkende kalacaktır. Yeni bulmaca oturumların seçtiğin ülkeye göre değerlendirilecektir.';

  @override
  String get accountCountryUpdated => 'Hesap ülkesi güncellendi.';

  @override
  String get accountCountryUpdateFailed => 'Hesap ülkesi güncellenemedi.';

  @override
  String get accountCountryUpdateRetry =>
      'Hesap ülkesi güncellenemedi. Lütfen tekrar dene.';

  @override
  String get playerIdentity => 'Oyuncu kimliği';

  @override
  String get accountCountry => 'Hesap ülkesi';

  @override
  String get rankingPeriod => 'Sıralama dönemi';

  @override
  String get playerStatus => 'Oyuncu durumu';

  @override
  String get profileScoreUpdateDescription =>
      'Puan ve sıralama bilgilerin, çözdüğün bulmacalardan sonra sunucu üzerinden güncellenir.';

  @override
  String get profileLoadFailed => 'Profil yüklenemedi';

  @override
  String get profileInformationUnavailable => 'Profil bilgileri alınamadı.';

  @override
  String get informationLoading => 'Bilgiler yükleniyor...';

  @override
  String get informationRefreshing => 'Bilgiler güncelleniyor...';

  @override
  String get informationRefreshFailed => 'Bilgiler güncellenemedi';

  @override
  String get cachedDataDescription => 'Son alınan bilgiler gösteriliyor.';

  @override
  String get retrying => 'Yeniden deneniyor...';

  @override
  String accountIdentity(String id) {
    return 'Hesap #$id';
  }

  @override
  String get playerRank => 'Oyuncu rütbesi';

  @override
  String get totalXp => 'Toplam XP';

  @override
  String get levelProgress => 'Seviye ilerlemesi';

  @override
  String get rankBronze => 'Bronz';

  @override
  String get rankSilver => 'Gümüş';

  @override
  String get rankGold => 'Altın';

  @override
  String get rankPlatinum => 'Platin';

  @override
  String get rankDiamond => 'Elmas';

  @override
  String get rankMaster => 'Usta';

  @override
  String get rankGrandmaster => 'Büyükusta';

  @override
  String get rankLegend => 'Efsane';

  @override
  String get generalPerformance => 'Genel performans';

  @override
  String get puzzleStatistics => 'Bulmaca istatistikleri';

  @override
  String get totalSolvedPuzzles => 'Toplam çözülen bulmaca';

  @override
  String get puzzleDistribution => 'Bulmaca dağılımı';

  @override
  String get solutionQuality => 'Çözüm kalitesi';

  @override
  String get perfectSolution => 'Kusursuz çözüm';

  @override
  String get noWrongSolution => 'Hatasız çözüm';

  @override
  String get noHintSolution => 'İpuçsuz çözüm';

  @override
  String get hardPuzzleSolution => 'Zor bulmaca çözümü';

  @override
  String get solutionQualityDescription =>
      'Bir bulmaca birden fazla çözüm kalitesi kategorisine dahil olabilir.';

  @override
  String get solutionPerformance => 'Çözüm performansı';

  @override
  String get averageSolutionTime => 'Ortalama çözüm süresi';

  @override
  String get averageWrongMoves => 'Ortalama yanlış hamle';

  @override
  String get emptyPerformanceDescription =>
      'İlk bulmacanı çözdüğünde performans istatistiklerin burada görünecek.';

  @override
  String percentageValue(int percentage) {
    return 'Yüzde $percentage';
  }

  @override
  String dailyPercentage(String percentage) {
    return 'Günlük $percentage';
  }

  @override
  String bonusPercentage(String percentage) {
    return 'Bonus $percentage';
  }

  @override
  String get achievementFirstSolveTitle => 'İlk Adım';

  @override
  String get achievementFirstSolveDescription => 'İlk bulmacanı çöz.';

  @override
  String get achievementDaily10Title => 'Alışkanlık';

  @override
  String get achievementDaily10Description => '10 günlük bulmaca çöz.';

  @override
  String get achievementDaily50Title => 'Düzenli Oyuncu';

  @override
  String get achievementDaily50Description => '50 günlük bulmaca çöz.';

  @override
  String get achievementDaily100Title => 'Yüzüncü Zafer';

  @override
  String get achievementDaily100Description => '100 günlük bulmaca çöz.';

  @override
  String get achievementDaily365Title => 'Her Gün Tahta Başında';

  @override
  String get achievementDaily365Description => '365 günlük bulmaca çöz.';

  @override
  String get achievementStreak3Title => 'Üç Günlük Seri';

  @override
  String get achievementStreak3Description => '3 günlük seri yap.';

  @override
  String get achievementStreak7Title => 'Haftalık Seri';

  @override
  String get achievementStreak7Description => '7 günlük seri yap.';

  @override
  String get achievementStreak30Title => 'Aylık Seri';

  @override
  String get achievementStreak30Description => '30 günlük seri yap.';

  @override
  String get achievementStreak100Title => 'Demir Disiplin';

  @override
  String get achievementStreak100Description => '100 günlük seri yap.';

  @override
  String get achievementBonus1Title => 'Ekstra Tur';

  @override
  String get achievementBonus1Description => 'İlk bonus bulmacanı çöz.';

  @override
  String get achievementBonus10Title => 'Bonus Avcısı';

  @override
  String get achievementBonus10Description => '10 bonus bulmaca çöz.';

  @override
  String get achievementBonus50Title => 'Bonus Ustası';

  @override
  String get achievementBonus50Description => '50 bonus bulmaca çöz.';

  @override
  String get achievementPerfect1Title => 'Temiz Çözüm';

  @override
  String get achievementPerfect1Description => 'Hata ve ipucu olmadan çöz.';

  @override
  String get achievementPerfect10Title => 'Keskin Görüş';

  @override
  String get achievementPerfect10Description => '10 kusursuz çözüm yap.';

  @override
  String get achievementPerfect50Title => 'Hatasız Usta';

  @override
  String get achievementPerfect50Description => '50 kusursuz çözüm yap.';

  @override
  String get achievementSolves25Title => 'Taktik Öğrencisi';

  @override
  String get achievementSolves25Description => '25 bulmaca çöz.';

  @override
  String get achievementSolves250Title => 'Taktik Uzmanı';

  @override
  String get achievementSolves250Description => '250 bulmaca çöz.';

  @override
  String get achievementSolves1000Title => 'Satranç Makinesi';

  @override
  String get achievementSolves1000Description => '1000 bulmaca çöz.';

  @override
  String get achievementXp500Title => 'İlk Birikim';

  @override
  String get achievementXp500Description => '500 XP kazan.';

  @override
  String get achievementXp2500Title => 'Tecrübe';

  @override
  String get achievementXp2500Description => '2500 XP kazan.';

  @override
  String get achievementXp10000Title => 'Kıdemli';

  @override
  String get achievementXp10000Description => '10000 XP kazan.';

  @override
  String get achievementXp50000Title => 'Efsane';

  @override
  String get achievementXp50000Description => '50000 XP kazan.';

  @override
  String get achievementHard1Title => 'Zorlu Mücadele';

  @override
  String get achievementHard1Description =>
      '2001 ve üzeri rating bulmacayı çöz.';

  @override
  String get achievementHard10Title => 'Zorluk Tanımaz';

  @override
  String get achievementHard10Description => '10 zor bulmaca çöz.';

  @override
  String get achievementHard50Title => 'Usta Taktikçi';

  @override
  String get achievementHard50Description => '50 zor bulmaca çöz.';

  @override
  String get achievementNoHint25Title => 'Kendi Sezgine Güven';

  @override
  String get achievementNoHint25Description => '25 bulmacayı ipucusuz çöz.';

  @override
  String get achievementNoWrong25Title => 'Soğukkanlı';

  @override
  String get achievementNoWrong25Description => '25 bulmacayı hatasız çöz.';

  @override
  String get achievementMixed10Title => 'Çok Yönlü';

  @override
  String get achievementMixed10Description =>
      '10 bonus ve 10 günlük bulmaca çöz.';

  @override
  String get achievementStreak14Title => 'İki Haftalık Seri';

  @override
  String get achievementStreak14Description => '14 günlük seri yap.';

  @override
  String get achievementStreak60Title => 'Tahtanın Daimîsi';

  @override
  String get achievementStreak60Description => '60 günlük seri yap.';

  @override
  String get achievementsLoading => 'Başarımlar yükleniyor...';

  @override
  String get achievementsNotLoaded => 'Başarımlar henüz yüklenmedi';

  @override
  String get achievementsLoadFailed => 'Başarımlar alınamadı';

  @override
  String get achievementsRetryDescription =>
      'Bilgileri almak için tekrar dene.';

  @override
  String get achievementsRefreshing => 'Başarımlar güncelleniyor...';

  @override
  String get achievementsRefreshFailed => 'Başarımlar güncellenemedi';

  @override
  String get noAchievementsYet => 'Henüz başarım bulunmuyor.';

  @override
  String get allAchievementsUnlocked => 'Tebrikler! Tüm başarımları kazandın.';

  @override
  String get achievementCollection => 'Başarım koleksiyonu';

  @override
  String get unlockedAchievements => 'Kazanılan başarımlar';

  @override
  String get totalAchievementProgress => 'Toplam başarım ilerlemesi';

  @override
  String get filterAll => 'Tümü';

  @override
  String get filterUnlocked => 'Kazanılan';

  @override
  String get filterLocked => 'Kilitli';

  @override
  String get allAchievements => 'Tüm başarımlar';

  @override
  String get lockedAchievements => 'Kilitli başarımlar';

  @override
  String get noAchievementsFound => 'Başarım bulunmuyor';

  @override
  String get noAchievementsToDisplay =>
      'Henüz gösterilecek başarım bulunmuyor.';

  @override
  String get noAchievementsUnlockedYet => 'Henüz başarım kazanmadın';

  @override
  String get buildAchievementCollection =>
      'Bulmacaları çözerek koleksiyonunu oluştur!';

  @override
  String get noLockedAchievements => 'Kilitli başarım bulunmuyor';

  @override
  String get noAchievementsMatchFilter =>
      'Bu filtreye uygun başarım bulunmuyor.';

  @override
  String get achievementProgress => 'Başarım ilerlemesi';

  @override
  String get achievementUnlocked => 'Başarım kazanıldı';

  @override
  String remainingAchievements(int count) {
    return '$count başarım keşfedilmeyi bekliyor.';
  }

  @override
  String achievementUnlockedCount(int unlocked, int total) {
    return '$total başarımdan $unlocked tanesi kazanıldı';
  }

  @override
  String achievementCompletionPercentage(int percentage) {
    return 'Yüzde $percentage tamamlandı';
  }

  @override
  String achievementCount(int count) {
    return '$count başarım';
  }

  @override
  String achievementUnlockedOn(String date) {
    return 'Kazanıldı: $date';
  }

  @override
  String get streakRewards => 'Seri ödülleri';

  @override
  String get solutionStreak => 'Çözüm Serisi';

  @override
  String get keepStreakGoing => 'Serini devam ettir!';

  @override
  String get startNewStreak => 'Yeni bir seri başlat!';

  @override
  String get statusActive => 'Aktif';

  @override
  String get statusInactive => 'Pasif';

  @override
  String get rewardUnlocked => 'Ödül kazanıldı';

  @override
  String get streakRewardsDescription =>
      'Günlük bulmacaları art arda çözerek serini artır. Seri ödülleri her hesap için yalnızca bir kez kazanılır.';

  @override
  String streakTarget(int days) {
    return '$days günlük seri';
  }

  @override
  String streakRemainingDays(int days) {
    return '$days gün kaldı';
  }

  @override
  String streakRewardTarget(int days) {
    return '$days günlük seri ödülü';
  }

  @override
  String streakRewardProgress(int completed, int target) {
    return '$completed / $target gün';
  }

  @override
  String get solutionHistory => 'Çözüm Geçmişi';

  @override
  String get historyLoading => 'Geçmiş yükleniyor...';

  @override
  String get totalSolutionHistory => 'Toplam çözüm geçmişi';

  @override
  String get solutionHistoryRefreshing => 'Çözüm geçmişi yenileniyor...';

  @override
  String get loadedHistoryRecords => 'Yüklenen geçmiş kayıtları';

  @override
  String get nextRecordsLoading => 'Sonraki kayıtlar yükleniyor...';

  @override
  String get nextPageLoadFailed => 'Sonraki sayfa yüklenemedi';

  @override
  String get solutionHistoryRefreshFailed => 'Çözüm geçmişi güncellenemedi';

  @override
  String get loadMore => 'Daha Fazla Yükle';

  @override
  String get allHistoryDisplayed => 'Tüm çözüm geçmişi gösteriliyor.';

  @override
  String get solutionHistoryLoading => 'Çözüm geçmişi yükleniyor...';

  @override
  String get solutionHistoryLoadFailed => 'Çözüm geçmişi alınamadı';

  @override
  String get noSolutionHistoryYet => 'Henüz çözüm geçmişi yok';

  @override
  String get solutionHistoryEmptyDescription =>
      'Bulmacaları çözdükçe kayıtların burada görünecek.';

  @override
  String get solutionHistoryNotLoaded => 'Çözüm geçmişi henüz yüklenmedi';

  @override
  String get loadHistoryDescription => 'Kayıtlarını görmek için geçmişi yükle.';

  @override
  String get score => 'Puan';

  @override
  String get earnedXp => 'Kazanılan XP';

  @override
  String get hintAvailable => 'İpucu: Var';

  @override
  String get hintUnavailable => 'İpucu: Yok';

  @override
  String get puzzleThemes => 'Bulmaca temaları';

  @override
  String get watchSolutionAgain => 'Çözümü tekrar izle';

  @override
  String totalSolutionRecords(String count) {
    return 'Toplam $count çözüm kaydı';
  }

  @override
  String displayedHistoryRecords(String loaded, String total) {
    return '$loaded / $total kayıt gösteriliyor';
  }

  @override
  String historyPageLoadFailed(int page) {
    return '$page. sayfa yüklenemedi';
  }

  @override
  String difficultyValue(String difficulty) {
    return 'Zorluk: $difficulty';
  }

  @override
  String puzzleRatingValue(int rating) {
    return 'Bulmaca reytingi: $rating';
  }

  @override
  String solutionDurationValue(String duration) {
    return 'Çözüm süresi: $duration';
  }

  @override
  String wrongMoveCount(int count) {
    return '$count hata';
  }

  @override
  String get watchSolution => 'Çözümü İzle';

  @override
  String get flipBoard => 'Tahtayı çevir';

  @override
  String get puzzleSolution => 'Bulmaca çözümü';

  @override
  String get whiteSide => 'Beyaz';

  @override
  String get blackSide => 'Siyah';

  @override
  String get solvedWithWhite => 'Beyaz ile çözüm';

  @override
  String get solvedWithBlack => 'Siyah ile çözüm';

  @override
  String get solverSide => 'Çözen taraf';

  @override
  String get initialPosition => 'Başlangıç konumu';

  @override
  String get finalPosition => 'Son konum';

  @override
  String get checkmate => 'Şah mat';

  @override
  String get solutionCompleted => 'Çözüm tamamlandı';

  @override
  String get previousMove => 'Önceki hamle';

  @override
  String get nextMove => 'Sonraki hamle';

  @override
  String get pausePlayback => 'Duraklat';

  @override
  String get replayPlayback => 'Yeniden oynat';

  @override
  String get playPlayback => 'Oynat';

  @override
  String get playbackSpeed => 'Oynatma hızı';

  @override
  String get moveList => 'Hamle listesi';

  @override
  String get moveNumberHeader => 'No';

  @override
  String get watchLoginRequired => 'Çözümü izlemek için giriş yapmalısınız.';

  @override
  String get watchLoadCancelled => 'Çözüm yükleme işlemi iptal edildi.';

  @override
  String get watchLoadFailed => 'Çözüm yüklenemedi';

  @override
  String get watchInvalidPuzzle => 'Bulmaca konumu veya hamle dizisi geçersiz.';

  @override
  String get watchPositionFailed => 'Bulmaca konumu gösterilemedi.';

  @override
  String get watchDataNotFound => 'Çözüm bilgileri bulunamadı.';

  @override
  String get watchPreparing => 'Bulmaca çözümü hazırlanıyor...';

  @override
  String get watchSolutionNotFound => 'Çözüm bulunamadı';

  @override
  String get watchSessionChanged => 'Oturum değişti';

  @override
  String get watchSessionChangedDescription =>
      'Oturumunuz değişti. Çözüm geçmişini yeniden açın.';

  @override
  String get watchInformationNote =>
      'Bu ekran bulmacanın doğru çözüm dizisini gösterir. Oynatma işlemi puanınızı, XP miktarınızı veya çözüm geçmişinizi değiştirmez.';

  @override
  String lastMoveValue(String move) {
    return 'Son hamle: $move';
  }

  @override
  String moveCount(int count) {
    return '$count hamle';
  }

  @override
  String moveProgress(int current, int total) {
    return '$current / $total hamle';
  }

  @override
  String chessTurn(String side) {
    String _temp0 = intl.Intl.selectLogic(side, {
      'white': 'Sıra: Beyaz',
      'black': 'Sıra: Siyah',
      'other': 'Hamle sırası',
    });
    return '$_temp0';
  }

  @override
  String chessSideInCheck(String side) {
    String _temp0 = intl.Intl.selectLogic(side, {
      'white': 'Beyaz şah altında',
      'black': 'Siyah şah altında',
      'other': 'Şah altında',
    });
    return '$_temp0';
  }

  @override
  String get themeAdvantage => 'Avantaj';

  @override
  String get themeAnastasiaMate => 'Anastasia matı';

  @override
  String get themeArabianMate => 'Arap matı';

  @override
  String get themeAttackingF2F7 => 'f2/f7 saldırısı';

  @override
  String get themeAttraction => 'Çekme';

  @override
  String get themeBackRankMate => 'Arka sıra matı';

  @override
  String get themeBishopEndgame => 'Fil oyun sonu';

  @override
  String get themeBodenMate => 'Boden matı';

  @override
  String get themeCapturingDefender => 'Savunucuyu alma';

  @override
  String get themeCastling => 'Rok';

  @override
  String get themeClearance => 'Hat açma';

  @override
  String get themeCrushing => 'Ezici avantaj';

  @override
  String get themeDefensiveMove => 'Savunma hamlesi';

  @override
  String get themeDeflection => 'Saptırma';

  @override
  String get themeDiscoveredAttack => 'Açarak saldırı';

  @override
  String get themeDoubleBishopMate => 'Çift fil matı';

  @override
  String get themeDoubleCheck => 'Çifte şah';

  @override
  String get themeDovetailMate => 'Kırlangıç kuyruğu matı';

  @override
  String get themeEnPassant => 'Geçerken alma';

  @override
  String get themeEndgame => 'Oyun sonu';

  @override
  String get themeEquality => 'Eşitlik';

  @override
  String get themeExposedKing => 'Savunmasız şah';

  @override
  String get themeFork => 'Çatal';

  @override
  String get themeHangingPiece => 'Boşta taş';

  @override
  String get themeHookMate => 'Kanca matı';

  @override
  String get themeInterference => 'Hat kesme';

  @override
  String get themeIntermezzo => 'Ara hamle';

  @override
  String get themeKingsideAttack => 'Şah kanadı saldırısı';

  @override
  String get themeKnightEndgame => 'At oyun sonu';

  @override
  String get themeLong => 'Uzun çözüm';

  @override
  String get themeMaster => 'Usta oyunu';

  @override
  String get themeMasterVsMaster => 'Ustalar arası oyun';

  @override
  String get themeMate => 'Mat';

  @override
  String get themeMateIn1 => '1 hamlede mat';

  @override
  String get themeMateIn2 => '2 hamlede mat';

  @override
  String get themeMateIn3 => '3 hamlede mat';

  @override
  String get themeMateIn4 => '4 hamlede mat';

  @override
  String get themeMateIn5 => '5 veya daha fazla hamlede mat';

  @override
  String get themeMiddlegame => 'Oyun ortası';

  @override
  String get themeOneMove => 'Tek hamle';

  @override
  String get themeOpening => 'Açılış';

  @override
  String get themePawnEndgame => 'Piyon oyun sonu';

  @override
  String get themePin => 'Açmaz';

  @override
  String get themePromotion => 'Terfi';

  @override
  String get themeQueenEndgame => 'Vezir oyun sonu';

  @override
  String get themeQueenRookEndgame => 'Vezir ve kale oyun sonu';

  @override
  String get themeQueensideAttack => 'Vezir kanadı saldırısı';

  @override
  String get themeQuietMove => 'Sessiz hamle';

  @override
  String get themeRookEndgame => 'Kale oyun sonu';

  @override
  String get themeSacrifice => 'Feda';

  @override
  String get themeShort => 'Kısa çözüm';

  @override
  String get themeSkewer => 'Şiş';

  @override
  String get themeSmotheredMate => 'Boğmaca matı';

  @override
  String get themeSuperGM => 'Süper büyükusta oyunu';

  @override
  String get themeTrappedPiece => 'Sıkışmış taş';

  @override
  String get themeUnderPromotion => 'Eksik terfi';

  @override
  String get themeVeryLong => 'Çok uzun çözüm';

  @override
  String get themeXRayAttack => 'Röntgen saldırısı';

  @override
  String get themeZugzwang => 'Zugzwang';

  @override
  String get apiInvalidCredentials => 'E-posta veya şifre hatalı.';

  @override
  String get apiAuthenticationRequired => 'Bu işlem için giriş yapmalısın.';

  @override
  String get apiSessionExpired =>
      'Oturumunun süresi doldu. Lütfen yeniden giriş yap.';

  @override
  String get apiSessionRefreshFailed =>
      'Oturum geçici olarak yenilenemedi. Tekrar dene.';

  @override
  String get apiForbidden => 'Bu işlemi gerçekleştirme yetkin yok.';

  @override
  String get apiInvalidUsername => 'Kullanıcı adı geçersiz.';

  @override
  String get apiUsernameAlreadyExists => 'Bu kullanıcı adı zaten kullanılıyor.';

  @override
  String get apiEmailAlreadyExists => 'Bu e-posta adresi zaten kullanılıyor.';

  @override
  String get apiInvalidCountryCode => 'Seçilen ülke geçersiz.';

  @override
  String get apiEmailMismatch =>
      'E-posta adresi hesap bilgileriyle eşleşmiyor.';

  @override
  String get apiVerificationCodeInvalid =>
      'Doğrulama kodu geçersiz veya süresi dolmuş.';

  @override
  String get apiEmailDeliveryFailed =>
      'E-posta gönderilemedi. Daha sonra tekrar dene.';

  @override
  String get apiPasswordResetCodeInvalid =>
      'Şifre sıfırlama kodu geçersiz veya süresi dolmuş.';

  @override
  String get apiGoogleEmailNotVerified =>
      'Google hesabındaki e-posta adresi doğrulanmamış.';

  @override
  String get apiGoogleUnavailable =>
      'Google ile giriş geçici olarak kullanılamıyor. Daha sonra tekrar dene.';

  @override
  String get apiGoogleEmailMismatch =>
      'Google hesabının e-posta adresi eşleşmiyor.';

  @override
  String get apiGoogleAlreadyLinked => 'Google hesabı zaten bir hesaba bağlı.';

  @override
  String get apiInvalidGoogleToken =>
      'Google doğrulaması başarısız. Tekrar dene.';

  @override
  String get apiGoogleAccountMismatch => 'Seçilen Google hesabı eşleşmiyor.';

  @override
  String get apiPuzzleSessionRequired => 'Geçerli bir bulmaca oturumu gerekli.';

  @override
  String get apiPuzzleSessionNotFound => 'Bulmaca oturumu bulunamadı.';

  @override
  String get apiPuzzleSessionNotCompleted =>
      'Bulmaca oturumu henüz tamamlanmadı.';

  @override
  String get apiInvalidMove => 'Geçersiz hamle.';

  @override
  String get apiInvalidMoveIndex => 'Hamle sırası geçersiz.';

  @override
  String get apiInvalidClientIdentity =>
      'Cihaz kimliği doğrulanamadı. Tekrar dene.';

  @override
  String get apiInvalidPuzzleMoves => 'Bulmacanın hamle dizisi geçersiz.';

  @override
  String get apiBonusNotFound => 'Bonus bulmaca bulunamadı.';

  @override
  String get apiBonusAlreadySolved => 'Bonus bulmaca zaten çözüldü.';

  @override
  String get apiBonusNotStarted => 'Bonus bulmaca henüz başlatılmadı.';

  @override
  String get apiBonusNotSolved => 'Bonus bulmaca henüz çözülmedi.';

  @override
  String get apiBonusAttemptNotFound => 'Bonus denemesi bulunamadı.';

  @override
  String get apiInvalidLeaderboardPeriod => 'Seçilen sıralama dönemi geçersiz.';

  @override
  String get apiLeaderboardRangeTooLarge => 'Seçilen tarih aralığı çok geniş.';

  @override
  String get apiResourceNotFound => 'İstenen bilgi bulunamadı.';

  @override
  String get apiInternalServerError =>
      'Sunucuda bir hata oluştu. Daha sonra tekrar dene.';

  @override
  String get apiRateLimitExceeded =>
      'Çok fazla istek gönderdin. Bir süre sonra tekrar dene.';

  @override
  String get apiTimeout => 'İşlem zaman aşımına uğradı. Tekrar dene.';

  @override
  String get apiInvalidResponse =>
      'Sunucudan geçersiz bir yanıt alındı. Tekrar dene.';

  @override
  String get apiRequestCancelled => 'İşlem iptal edildi.';

  @override
  String get apiAuthenticationFailed => 'Oturum doğrulanamadı. Tekrar dene.';

  @override
  String get accountSecurity => 'Hesap ve güvenlik';

  @override
  String get accountManagement => 'Hesap yönetimi';

  @override
  String get accountDeletionCodeDescription =>
      'Hesabını silmek için kayıtlı e-posta adresine gönderilen 6 haneli doğrulama kodunu gir.';

  @override
  String get accountDeletionSendCode => 'Doğrulama Kodu Gönder';

  @override
  String get accountDeletionResendCode => 'Tekrar Kod Gönder';

  @override
  String get accountDeletionCodeSent =>
      'Doğrulama kodu e-posta adresine gönderildi.';

  @override
  String get accountDeletionCodeLabel => 'Doğrulama Kodu';

  @override
  String get accountDeletionCodeValidity =>
      'Doğrulama kodu 5 dakika geçerlidir.';

  @override
  String get accountDeletionCodeRequired => '6 haneli doğrulama kodunu gir.';

  @override
  String get accountDeletionCodeInvalid =>
      'Doğrulama kodu hatalı veya süresi dolmuş.';

  @override
  String get accountDeletionCodeCooldown =>
      'Yeni kod istemek için 60 saniye beklemelisin.';

  @override
  String get accountDeletionCodeAttemptLimit =>
      'Çok fazla hatalı deneme yaptın. Kodun süresi dolduktan sonra tekrar dene.';

  @override
  String get accountDeletionEmailVerificationRequired =>
      'Hesabını silmeden önce e-posta adresini doğrulamalısın.';

  @override
  String get accountDeletionNotAllowed =>
      'Bu hesap için doğrulama koduyla silme işlemi kullanılamıyor.';

  @override
  String get accountDeletionSendingCode => 'Kod gönderiliyor...';

  @override
  String get accountDeletionDeleting => 'Hesap siliniyor...';

  @override
  String get accountDeletionPasswordLocked =>
      'Çok fazla hatalı şifre girdiniz. Hesap silme işlemi 30 dakika süreyle kilitlendi. Lütfen daha sonra tekrar deneyin.';

  @override
  String get scoreDepleted => 'Puanın tükendi!';

  @override
  String get scoreDepletedDescription =>
      'Puanın sıfıra ulaştığı için bu oturum sona erdi.';

  @override
  String get changeEmail => 'E-posta değiştir';

  @override
  String get emailChangeSuccess =>
      'E-posta adresiniz değiştirildi. Lütfen tekrar giriş yapın.';

  @override
  String get emailVerificationSuccess =>
      'E-posta adresiniz doğrulandı. Artık giriş yapabilirsiniz.';

  @override
  String get invalidEmailChangeInput =>
      'Geçerli bir e-posta adresi ve mevcut parolanızı girin.';

  @override
  String get mandatoryEmailVerification =>
      'Kaydınızı tamamlamak için e-posta adresinizi doğrulayın.';

  @override
  String get newEmail => 'Yeni e-posta adresi';

  @override
  String get apiEmailAlreadyVerified => 'Bu e-posta adresi zaten doğrulanmış.';

  @override
  String get apiEmailChangeRequestNotFound =>
      'Bekleyen bir e-posta değiştirme isteği bulunamadı.';

  @override
  String get apiEmailChangeSendLimitExceeded =>
      'E-posta değiştirme kodu gönderim sınırına ulaşıldı.';

  @override
  String get apiEmailUnchanged =>
      'Yeni e-posta adresi mevcut adresinizden farklı olmalıdır.';

  @override
  String get apiEmailVerificationAttemptsExceeded =>
      'Çok fazla hatalı doğrulama denemesi yapıldı. Yeni kod isteyin.';

  @override
  String get apiEmailVerificationCodeExpired =>
      'Doğrulama kodunun süresi doldu.';

  @override
  String get apiEmailVerificationResendCooldown =>
      'Yeni kod istemeden önce en az 60 saniye bekleyin.';

  @override
  String get apiEmailVerificationResendLimit =>
      'Doğrulama kodu tekrar gönderim sınırına ulaşıldı.';

  @override
  String get apiEmailVerificationSendLimitExceeded =>
      'Doğrulama kodu gönderim sınırına ulaşıldı.';

  @override
  String get apiGoogleEmailChangeNotAllowed =>
      'Google hesabı bağlı kullanıcılar e-posta adreslerini değiştiremez.';

  @override
  String get apiRegistrationEmailRateLimitExceeded =>
      'Çok fazla kayıt kodu isteği gönderildi. Lütfen daha sonra tekrar deneyin.';

  @override
  String get apiRegistrationTicketInvalidOrExpired =>
      'Kayıt isteğiniz geçersiz veya süresi dolmuş. Yeniden kayıt olun.';

  @override
  String get apiEmailVerificationRequired =>
      'Devam etmek için e-posta adresinizi doğrulamanız gerekiyor.';

  @override
  String get rushTitle => 'Bulmaca Maratonu';

  @override
  String get rushDashboard => 'Maraton Paneli';

  @override
  String get rushDescription =>
      'Süre dolmadan mümkün olduğunca çok bulmaca çöz.';

  @override
  String get rushStart => 'Başla';

  @override
  String get rushMistakes => 'Hatalar';

  @override
  String get rushRemainingMistakes => 'Kalan hatalar';

  @override
  String get rushSolved => 'Bulmaca çözüldü!';

  @override
  String get rushWaitingResult => 'Sunucu sonucu bekleniyor...';

  @override
  String get rushRetryMove => 'Hamleyi tekrar gönder';

  @override
  String get rushRecoverSession => 'Oturumu kurtar';

  @override
  String get rushRecoverPrevious => 'Önceki oturumu kurtar';

  @override
  String get rushTimeExpired => 'Süre doldu!';

  @override
  String get rushMistakeLimit => 'Hata sınırına ulaşıldı';

  @override
  String get rushPoolExhausted => 'Tüm mevcut bulmacalar tamamlandı';

  @override
  String get rushLeaveTitle => 'Oyundan ayrılmak istiyor musunuz?';

  @override
  String get rushLeaveBody =>
      'Devam eden Puzzle Rush oturumunuz sonlandırılacak ve kazandığınız puan liderlik tablosuna eklenmeyecektir.';

  @override
  String get rushLeaveContinue => 'Oyuna devam et';

  @override
  String get rushLeaveConfirm => 'Oyundan ayrıl';

  @override
  String get rushLeaveFailed =>
      'Oturum sonlandırılamadı. Lütfen tekrar deneyin.';

  @override
  String get rushAbandoned => 'Oturum terk edildi';

  @override
  String get rushFinalScore => 'Son puan';

  @override
  String get rushPlayAgain => 'Tekrar oyna';

  @override
  String get rushRankings => 'Sıralamalar';

  @override
  String get rushHistory => 'Geçmiş';

  @override
  String get rushLoadFailed => 'Maraton verileri yüklenemedi.';

  @override
  String get rushNoStatistics => 'İstatistik bulunamadı.';

  @override
  String get rushGamesPlayed => 'Oynanan oyunlar';

  @override
  String get rushBestScore => 'En iyi puan';

  @override
  String get rushSolvedPuzzles => 'Çözülen bulmacalar';

  @override
  String get rushWrongMoves => 'Yanlış hamleler';

  @override
  String get rushAverageScore => 'Ortalama puan';

  @override
  String get rushNoHistory => 'Tamamlanmış maraton oyunu yok.';

  @override
  String get rushOpenFailed => 'Bulmaca Maratonu açılamadı.';

  @override
  String rushMinutes(int count) {
    return '$count dk';
  }

  @override
  String rushPageNumber(int page) {
    return 'Sayfa $page';
  }

  @override
  String rushMistakeValue(int count) {
    return 'Hatalar: $count';
  }

  @override
  String rushScoreValue(int score) {
    return 'Puan: $score';
  }

  @override
  String get gameModes => 'Oyun Modları';

  @override
  String get practiceDescription =>
      'Süre sınırı olmadan satranç bulmacaları çöz.';

  @override
  String get practiceTitle => 'Antrenman';

  @override
  String get gameModeOpenFailed => 'Oyun modu açılamadı.';

  @override
  String get practiceStatistics => 'Antrenman istatistikleri';

  @override
  String get practiceImprove => 'Satranç becerilerini geliştir';

  @override
  String get practiceDifficulty => 'Zorluk';

  @override
  String get practiceAny => 'Fark etmez';

  @override
  String get practiceBeginner => 'Başlangıç';

  @override
  String get practiceEasy => 'Kolay';

  @override
  String get practiceIntermediate => 'Orta';

  @override
  String get practiceHard => 'Zor';

  @override
  String get practiceExpert => 'Uzman';

  @override
  String get practiceMaster => 'Usta';

  @override
  String get practiceStart => 'Antrenmana başla';

  @override
  String get practiceSolved => 'Çözüldü';

  @override
  String get practiceMistakes => 'Hatalar';

  @override
  String get practiceHints => 'İpuçları';

  @override
  String get practiceWrongMove => 'Yanlış hamle';

  @override
  String get practicePuzzleSolved => 'Bulmaca çözüldü!';

  @override
  String get practicePuzzleSkipped => 'Bulmaca atlandı';

  @override
  String get practiceHint => 'İpucu';

  @override
  String get practiceSolution => 'Çözüm';

  @override
  String get practiceSkip => 'Atla';

  @override
  String get practiceShowSolution => 'Çözümü göster';

  @override
  String get practiceNextPuzzle => 'Sonraki bulmaca';

  @override
  String get practiceFinish => 'Antrenmanı bitir';

  @override
  String get practiceCancel => 'İptal';

  @override
  String get practiceConfirm => 'Onayla';

  @override
  String get practiceSkipQuestion => 'Bulmaca atlansın mı?';

  @override
  String get practiceSkipMessage => 'Bu bulmaca atlandı olarak kaydedilecek.';

  @override
  String get practiceRevealQuestion => 'Çözüm gösterilsin mi?';

  @override
  String get practiceRevealMessage =>
      'Bu bulmaca çözümü gösterilmiş olarak kaydedilecek.';

  @override
  String get practiceFinishQuestion => 'Antrenman bitirilsin mi?';

  @override
  String get practiceFinishMessage => 'Mevcut antrenman oturumun sona erecek.';

  @override
  String get practiceRequestFailed => 'İşlem tamamlanamadı.';

  @override
  String get practiceRecover => 'Oturumu kurtar';

  @override
  String get practiceChangePreferences => 'Tercihleri değiştir';

  @override
  String get practiceCompleted => 'Antrenman tamamlandı';

  @override
  String get practiceTotalAttempts => 'Toplam deneme';

  @override
  String get practicePerfectPuzzles => 'Kusursuz çözümler';

  @override
  String get practiceSkippedPuzzles => 'Atlanan bulmacalar';

  @override
  String get practiceRevealedSolutions => 'Gösterilen çözümler';

  @override
  String get practiceCorrectMoves => 'Doğru hamleler';

  @override
  String get practiceAgain => 'Tekrar antrenman yap';

  @override
  String get practiceSignIn => 'İstatistiklerini görmek için giriş yap.';

  @override
  String get practiceOverview => 'Genel bakış';

  @override
  String get practiceThemes => 'Temalar';

  @override
  String get practiceHistory => 'Geçmiş';

  @override
  String get practiceLoadFailed => 'Antrenman verileri yüklenemedi.';

  @override
  String get practiceNoStats => 'Henüz istatistik bulunmuyor.';

  @override
  String get practiceSolvedPuzzles => 'Çözülen bulmacalar';

  @override
  String get practiceWrongMoves => 'Yanlış hamleler';

  @override
  String get practiceHintsUsed => 'Kullanılan ipuçları';

  @override
  String get practiceAverageTime => 'Ortalama çözüm süresi';

  @override
  String get practiceTotalTime => 'Toplam antrenman süresi';

  @override
  String get practiceAccuracy => 'Doğruluk';

  @override
  String get practiceSolveRate => 'Çözüm oranı';

  @override
  String get practiceNoThemeStats => 'Tema istatistikleri bulunmuyor.';

  @override
  String get practiceStrongest => 'Güçlü olduğun temalar';

  @override
  String get practiceWeakest => 'Geliştirilmesi gereken temalar';

  @override
  String get practiceMorePuzzles =>
      'Analizleri açmak için daha fazla bulmaca çöz.';

  @override
  String get practiceMinimumAttempts => 'Tema başına minimum deneme';

  @override
  String get practiceAllThemeStats => 'Tüm tema istatistikleri';

  @override
  String get practiceAttempts => 'Denemeler';

  @override
  String get practicePerfect => 'Kusursuz';

  @override
  String get practiceAll => 'Tümü';

  @override
  String get practiceSkipped => 'Atlandı';

  @override
  String get practiceRevealed => 'Çözüm gösterildi';

  @override
  String get practiceNoHistory => 'Henüz antrenman geçmişi yok.';

  @override
  String get practicePreviousPage => 'Önceki sayfa';

  @override
  String get practiceNextPage => 'Sonraki sayfa';

  @override
  String get practicePage => 'Sayfa';

  @override
  String get practiceRating => 'Zorluk puanı';

  @override
  String get practicePuzzleThemes => 'Bulmaca temaları';

  @override
  String get practiceAllThemes => 'Tüm temalar';

  @override
  String get practiceClearSelection => 'Seçimleri temizle';

  @override
  String get practiceThemesFailed => 'Bulmaca temaları yüklenemedi.';

  @override
  String get practiceSearchThemes => 'Tema ara';

  @override
  String get practiceNoThemes => 'Tema bulunamadı.';

  @override
  String get practiceRefresh => 'Yenile';

  @override
  String get practiceRetry => 'Tekrar dene';

  @override
  String get socialFriends => 'Arkadaşlar';

  @override
  String get socialFindFriends => 'Arkadaş bul';

  @override
  String get socialRequests => 'İstekler';

  @override
  String get socialRankings => 'Sıralama';

  @override
  String get socialSettings => 'Sosyal ayarlar';

  @override
  String get socialBlockedUsers => 'Engellenen kullanıcılar';

  @override
  String get socialPrivacy => 'Sosyal gizlilik';

  @override
  String get socialSignInRequired =>
      'Sosyal özellikleri kullanmak için giriş yapın.';

  @override
  String get socialSessionChanged =>
      'Oturum değişti. Lütfen ekranı yeniden açın.';

  @override
  String get socialUnblockQuestion => 'Kullanıcının engeli kaldırılsın mı?';

  @override
  String get socialUnblock => 'Engeli kaldır';

  @override
  String get socialUnblocked => 'Kullanıcının engeli kaldırıldı.';

  @override
  String get socialUnblockFailed => 'Kullanıcının engeli kaldırılamadı.';

  @override
  String get socialRefresh => 'Yenile';

  @override
  String get socialNoBlockedUsers => 'Engellenen kullanıcı yok.';

  @override
  String get socialBlockedLoadFailed => 'Engellenen kullanıcılar yüklenemedi.';

  @override
  String get socialLoadMore => 'Daha fazla yükle';

  @override
  String socialBlockedOn(String date) {
    return 'Engellenme tarihi: $date';
  }

  @override
  String get socialDailyPuzzle => 'Günlük Bulmaca';

  @override
  String get socialPuzzleRush => 'Puzzle Rush';

  @override
  String get socialThreeMinutes => '3 dk';

  @override
  String get socialFiveMinutes => '5 dk';

  @override
  String get socialPeriod => 'Dönem';

  @override
  String get socialDaily => 'Günlük';

  @override
  String get socialWeekly => 'Haftalık';

  @override
  String get socialMonthly => 'Aylık';

  @override
  String get socialAllTime => 'Tüm zamanlar';

  @override
  String socialSolvedCount(int count) {
    return '$count çözüldü';
  }

  @override
  String get socialRankingsLoadFailed => 'Sıralama yüklenemedi.';

  @override
  String get socialNoRankings => 'Sıralama verisi yok.';

  @override
  String get socialNoFriends => 'Henüz arkadaşın yok.';

  @override
  String get socialFriendsLoadFailed => 'Arkadaşlar yüklenemedi.';

  @override
  String socialFriendsSince(String date) {
    return 'Arkadaşlık başlangıcı: $date';
  }

  @override
  String get socialOperationCompleted => 'İşlem tamamlandı.';

  @override
  String get socialOperationFailed => 'İşlem tamamlanamadı.';

  @override
  String socialSentAt(String date) {
    return 'Gönderildi: $date';
  }

  @override
  String socialExpiresAt(String date) {
    return 'Son geçerlilik: $date';
  }

  @override
  String get socialAccept => 'Kabul et';

  @override
  String get socialReject => 'Reddet';

  @override
  String get socialRejectQuestion => 'İstek reddedilsin mi?';

  @override
  String get socialCancelRequestQuestion => 'İstek iptal edilsin mi?';

  @override
  String get socialCancelRequest => 'İsteği iptal et';

  @override
  String get socialIncoming => 'Gelen';

  @override
  String get socialOutgoing => 'Giden';

  @override
  String get socialRequestsLoadFailed => 'İstekler yüklenemedi.';

  @override
  String get socialNoIncoming => 'Gelen istek yok.';

  @override
  String get socialNoOutgoing => 'Giden istek yok.';

  @override
  String get socialSearchUsername => 'Kullanıcı adı ara';

  @override
  String get socialClearSearch => 'Aramayı temizle';

  @override
  String get socialSearchFailed => 'Kullanıcı araması yapılamadı.';

  @override
  String get socialSearchPrompt => 'Bir kullanıcı adı ara.';

  @override
  String get socialNoUsers => 'Kullanıcı bulunamadı.';

  @override
  String get socialEveryone => 'Herkes';

  @override
  String get socialFriendsOnly => 'Sadece arkadaşlar';

  @override
  String get socialNobody => 'Hiç kimse';

  @override
  String get socialPrivacySaved => 'Gizlilik ayarları kaydedildi.';

  @override
  String get socialPrivacySaveFailed => 'Gizlilik ayarları kaydedilemedi.';

  @override
  String get socialPrivacyLoadFailed => 'Gizlilik ayarları yüklenemedi.';

  @override
  String get socialPrivacyDescription =>
      'Seninle kimlerin etkileşim kurabileceğini seç.';

  @override
  String get socialFriendRequests => 'Arkadaşlık istekleri';

  @override
  String get socialMessages => 'Mesajlar';

  @override
  String get socialBattleInvitations => 'Düello davetleri';

  @override
  String get socialOnlineStatus => 'Çevrim içi durum';

  @override
  String get socialLastSeen => 'Son görülme';

  @override
  String get socialSaveChanges => 'Değişiklikleri kaydet';

  @override
  String get socialDiscardChanges => 'Değişiklikleri iptal et';

  @override
  String get socialBlockQuestion => 'Kullanıcı engellensin mi?';

  @override
  String socialBlockDescription(String username) {
    return '$username engellensin mi? Bu kullanıcıyla sosyal etkileşimlerin kısıtlanacak.';
  }

  @override
  String get socialBlock => 'Engelle';

  @override
  String get socialReportSubmitted => 'Şikâyet gönderildi.';

  @override
  String get socialNotFriends => 'Arkadaş değil';

  @override
  String get socialRequestSent => 'İstek gönderildi';

  @override
  String get socialIncomingRequest => 'Gelen istek';

  @override
  String get socialBlocked => 'Engellendi';

  @override
  String get socialUnavailable => 'Kullanılamıyor';

  @override
  String get socialOffline => 'Çevrim dışı';

  @override
  String get socialOnline => 'Çevrim içi';

  @override
  String get socialInGame => 'Oyunda';

  @override
  String get socialStatusUnavailable =>
      'Durum bilgisi gizli veya kullanılamıyor';

  @override
  String get socialSendFriendRequest => 'Arkadaşlık isteği gönder';

  @override
  String get socialAcceptRequest => 'İsteği kabul et';

  @override
  String get socialRejectRequest => 'İsteği reddet';

  @override
  String get socialRemoveFriendQuestion => 'Arkadaşlıktan çıkarılsın mı?';

  @override
  String get socialRemove => 'Kaldır';

  @override
  String get socialRemoveFriend => 'Arkadaşlıktan çıkar';

  @override
  String get socialBlockUser => 'Kullanıcıyı engelle';

  @override
  String get socialReportUser => 'Kullanıcıyı şikâyet et';

  @override
  String get socialHarassment => 'Taciz';

  @override
  String get socialSpam => 'Spam';

  @override
  String get socialInappropriateContent => 'Uygunsuz içerik';

  @override
  String get socialImpersonation => 'Kimliğe bürünme';

  @override
  String get socialCheating => 'Hile';

  @override
  String get socialOther => 'Diğer';

  @override
  String get socialReportCooldown =>
      'Bu kullanıcıyı yakın zamanda şikâyet ettin.';

  @override
  String get socialReportFailed => 'Şikâyet gönderilemedi.';

  @override
  String get socialReportReason => 'Şikâyet nedeni';

  @override
  String get socialDescriptionRequired => 'Açıklama (zorunlu)';

  @override
  String get socialDescriptionOptional => 'Açıklama (isteğe bağlı)';

  @override
  String get socialProvideDescription => 'Lütfen bir açıklama gir.';

  @override
  String get socialDescriptionTooLong => 'Açıklama çok uzun.';

  @override
  String get socialSubmitReport => 'Şikâyeti gönder';

  @override
  String get messagingOperationFailedRetry =>
      'İşlem başarısız. Lütfen tekrar deneyin.';

  @override
  String get messagingOperationFailed => 'İşlem başarısız';

  @override
  String get messagingCancel => 'İptal';

  @override
  String get messagingConfirm => 'Onayla';

  @override
  String get messagingEditMessage => 'Mesajı düzenle';

  @override
  String get messagingSave => 'Kaydet';

  @override
  String get messagingReportMessage => 'Mesajı bildir';

  @override
  String get messagingHarassment => 'Taciz';

  @override
  String get messagingSpam => 'Spam';

  @override
  String get messagingInappropriateContent => 'Uygunsuz içerik';

  @override
  String get messagingThreat => 'Tehdit';

  @override
  String get messagingOther => 'Diğer';

  @override
  String get messagingDescription => 'Açıklama';

  @override
  String get messagingReport => 'Bildir';

  @override
  String get messagingDeleteEveryoneQuestion => 'Herkes için silinsin mi?';

  @override
  String get messagingDeleteEveryoneDescription =>
      'Bu mesaj her iki kullanıcı için silinecek.';

  @override
  String get messagingDeleteSelfQuestion => 'Benim için silinsin mi?';

  @override
  String get messagingDeleteSelfDescription =>
      'Bu mesaj sohbetinizden gizlenecek.';

  @override
  String get messagingReportSubmitted => 'Bildirim gönderildi';

  @override
  String get messagingClearQuestion => 'Sohbet temizlensin mi?';

  @override
  String get messagingClearDescription => 'Mevcut mesaj geçmişiniz gizlenecek.';

  @override
  String get messagingRefresh => 'Yenile';

  @override
  String get messagingMute => 'Sessize al';

  @override
  String get messagingUnmute => 'Sesi aç';

  @override
  String get messagingClearConversation => 'Sohbeti temizle';

  @override
  String get messagingConversationLoadFailed =>
      'Sohbet yüklenemedi. Tekrar dene';

  @override
  String get messagingApprovalRequired => 'İlk mesajınız onay gerektirebilir.';

  @override
  String get messagingDiscardQuestion => 'Bekleyen mesajdan vazgeçilsin mi?';

  @override
  String get messagingDiscardDescription =>
      'Mesajın yeniden gönderilmesi durdurulur. Mesaj sunucuya ulaşmış olabilir.';

  @override
  String get messagingMessagesLoadFailed => 'Mesajlar yüklenemedi. Tekrar dene';

  @override
  String get messagingLoadOlder => 'Eski mesajları yükle';

  @override
  String get messagingNoMessagesYet => 'Henüz mesaj yok';

  @override
  String get messagingRestorePending => 'Bekleyen mesajları geri yükle';

  @override
  String get messagingSessionChanged => 'Oturum değişti';

  @override
  String get messagingRequests => 'Mesaj istekleri';

  @override
  String get messagingNoConversations => 'Henüz sohbet yok';

  @override
  String get messagingConversation => 'Sohbet';

  @override
  String get messagingLoading => 'Yükleniyor...';

  @override
  String get messagingLoadMore => 'Daha fazla yükle';

  @override
  String get messagingIncoming => 'Gelen';

  @override
  String get messagingOutgoing => 'Giden';

  @override
  String get messagingRequestsLoadFailed => 'İstekler yüklenemedi. Tekrar dene';

  @override
  String get messagingNoRequests => 'Mesaj isteği yok';

  @override
  String get messagingAccept => 'Kabul et';

  @override
  String get messagingReject => 'Reddet';

  @override
  String get messagingCancelRequest => 'İsteği iptal et';

  @override
  String get messagingUnavailableUser => 'Kullanıcı mevcut değil';

  @override
  String get messagingNoMessages => 'Mesaj yok';

  @override
  String get messagingMessageDeleted => 'Mesaj silindi';

  @override
  String get messagingSystemMessage => 'Sistem mesajı';

  @override
  String get messagingDeleteEveryone => 'Herkes için sil';

  @override
  String get messagingDeleteSelf => 'Benim için sil';

  @override
  String get messagingEdited => 'Düzenlendi';

  @override
  String get messagingWriteMessage => 'Bir mesaj yaz';

  @override
  String get messagingSend => 'Gönder';

  @override
  String get messagingSending => 'Gönderiliyor...';

  @override
  String get messagingPendingDelivery => 'Gönderim bekleniyor';

  @override
  String get messagingRetry => 'Tekrar dene';

  @override
  String get messagingDiscard => 'Vazgeç';

  @override
  String get messagingTyping => 'Yazıyor...';

  @override
  String get navigationMore => 'Diğer';

  @override
  String get battleTitle => 'Battle';

  @override
  String get battleWhiteToMove => 'Beyazın hamlesi';

  @override
  String get battleBlackToMove => 'Siyahın hamlesi';

  @override
  String get battleStatistics => 'Battle istatistikleri';

  @override
  String get battleChallenge => 'Rakibine meydan oku';

  @override
  String get battleChallengeDescription =>
      'Süre bitmeden rakibinden daha yüksek puan topla.';

  @override
  String get battleThreeMinutes => '3 dakika';

  @override
  String get battleFiveMinutes => '5 dakika';

  @override
  String get battleFindOpponent => 'Rakip bul';

  @override
  String get battleInvitations => 'Battle davetleri';

  @override
  String get battleRankedGames => 'Dereceli maçlar';

  @override
  String get battleRankedSection => 'Dereceli karşılaşmalar';

  @override
  String get battleWins => 'Galibiyet';

  @override
  String get battleLosses => 'Mağlubiyet';

  @override
  String get battleDraws => 'Beraberlik';

  @override
  String get battleFriendlyGames => 'Arkadaş maçları';

  @override
  String get battleRankedFriendlyGames => 'Dereceli arkadaş maçları';

  @override
  String get battleWinStreak => 'Galibiyet serisi';

  @override
  String get battleBestStreak => 'En iyi seri';

  @override
  String get battleStreaksSection => 'Seriler ve arkadaş maçları';

  @override
  String get battlePuzzlePerformance => 'Bulmaca performansı';

  @override
  String get battleSolvedPuzzles => 'Çözülen bulmaca';

  @override
  String get battleSkippedPuzzles => 'Atlanan bulmaca';

  @override
  String get battleWrongMoves => 'Yanlış hamle';

  @override
  String get battleCorrectMoves => 'Doğru hamle';

  @override
  String get battleHistory => 'Karşılaşma geçmişi';

  @override
  String get battleAllMatches => 'Tüm karşılaşmalar';

  @override
  String get battleClearFilter => 'Filtreyi temizle';

  @override
  String get battleNoMatches => 'Karşılaşma bulunamadı.';

  @override
  String get battleLoadMore => 'Daha fazla göster';

  @override
  String get battleCompleted => 'Karşılaşma tamamlandı';

  @override
  String get battleYou => 'Sen';

  @override
  String get battleOpponent => 'Rakip';

  @override
  String get battleSolved => 'Çözülen';

  @override
  String get battleWrong => 'Yanlış';

  @override
  String get battleSkipped => 'Atlanan';

  @override
  String get battlePeakRating => 'En yüksek Elo';

  @override
  String get battleWinRate => 'Galibiyet oranı';

  @override
  String get battleRatingChange => 'Elo değişimi';

  @override
  String get battleCurrentRating => 'Güncel Elo';

  @override
  String get battleRatingPending => 'Elo sonucu kesinleşiyor...';
}
