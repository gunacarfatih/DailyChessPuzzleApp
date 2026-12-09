import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_de.dart';
import 'app_localizations_en.dart';
import 'app_localizations_es.dart';
import 'app_localizations_fr.dart';
import 'app_localizations_tr.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('de'),
    Locale('es'),
    Locale('fr'),
    Locale('tr'),
  ];

  /// No description provided for @playingWhite.
  ///
  /// In tr, this message translates to:
  /// **'Beyazla oynuyorsunuz'**
  String get playingWhite;

  /// No description provided for @playingBlack.
  ///
  /// In tr, this message translates to:
  /// **'Siyahla oynuyorsunuz'**
  String get playingBlack;

  /// No description provided for @checkingMove.
  ///
  /// In tr, this message translates to:
  /// **'İşleminiz doğrulanıyor…'**
  String get checkingMove;

  /// No description provided for @appName.
  ///
  /// In tr, this message translates to:
  /// **'Checkrix'**
  String get appName;

  /// No description provided for @language.
  ///
  /// In tr, this message translates to:
  /// **'Dil'**
  String get language;

  /// No description provided for @selectLanguage.
  ///
  /// In tr, this message translates to:
  /// **'Dil seç'**
  String get selectLanguage;

  /// No description provided for @cancel.
  ///
  /// In tr, this message translates to:
  /// **'Vazgeç'**
  String get cancel;

  /// No description provided for @confirm.
  ///
  /// In tr, this message translates to:
  /// **'Onayla'**
  String get confirm;

  /// No description provided for @save.
  ///
  /// In tr, this message translates to:
  /// **'Kaydet'**
  String get save;

  /// No description provided for @close.
  ///
  /// In tr, this message translates to:
  /// **'Kapat'**
  String get close;

  /// No description provided for @loading.
  ///
  /// In tr, this message translates to:
  /// **'Yükleniyor...'**
  String get loading;

  /// No description provided for @retry.
  ///
  /// In tr, this message translates to:
  /// **'Tekrar dene'**
  String get retry;

  /// No description provided for @home.
  ///
  /// In tr, this message translates to:
  /// **'Ana Sayfa'**
  String get home;

  /// No description provided for @puzzle.
  ///
  /// In tr, this message translates to:
  /// **'Bulmaca'**
  String get puzzle;

  /// No description provided for @leaderboard.
  ///
  /// In tr, this message translates to:
  /// **'Liderlik Tablosu'**
  String get leaderboard;

  /// No description provided for @profile.
  ///
  /// In tr, this message translates to:
  /// **'Profil'**
  String get profile;

  /// No description provided for @settings.
  ///
  /// In tr, this message translates to:
  /// **'Ayarlar'**
  String get settings;

  /// No description provided for @systemLanguage.
  ///
  /// In tr, this message translates to:
  /// **'Sistem dili'**
  String get systemLanguage;

  /// No description provided for @systemLanguageDescription.
  ///
  /// In tr, this message translates to:
  /// **'Cihazınızın dilini kullan'**
  String get systemLanguageDescription;

  /// No description provided for @languageChangeFailed.
  ///
  /// In tr, this message translates to:
  /// **'Dil değiştirilemedi.'**
  String get languageChangeFailed;

  /// No description provided for @appSlogan.
  ///
  /// In tr, this message translates to:
  /// **'Checkrix - Düşün. Çöz. Ustalaş.'**
  String get appSlogan;

  /// No description provided for @refreshStatistics.
  ///
  /// In tr, this message translates to:
  /// **'İstatistikleri yenile'**
  String get refreshStatistics;

  /// No description provided for @yourStatistics.
  ///
  /// In tr, this message translates to:
  /// **'İstatistiklerin'**
  String get yourStatistics;

  /// No description provided for @statisticsSubtitle.
  ///
  /// In tr, this message translates to:
  /// **'Satranç yolculuğundaki ilerlemen'**
  String get statisticsSubtitle;

  /// No description provided for @homeWelcome.
  ///
  /// In tr, this message translates to:
  /// **'Satranç dünyasına hoş geldin!'**
  String get homeWelcome;

  /// No description provided for @homeWelcomeDescription.
  ///
  /// In tr, this message translates to:
  /// **'Bugün kendini geliştir. Her hamle seni daha iyi bir oyuncu yapar.'**
  String get homeWelcomeDescription;

  /// No description provided for @dailyPuzzle.
  ///
  /// In tr, this message translates to:
  /// **'Günün bulmacası'**
  String get dailyPuzzle;

  /// No description provided for @findYourMove.
  ///
  /// In tr, this message translates to:
  /// **'Hamleni bul!'**
  String get findYourMove;

  /// No description provided for @dailyPuzzleDescription.
  ///
  /// In tr, this message translates to:
  /// **'Bugünün satranç problemini çöz ve puanını kazan.'**
  String get dailyPuzzleDescription;

  /// No description provided for @startPuzzle.
  ///
  /// In tr, this message translates to:
  /// **'Bulmacaya Başla'**
  String get startPuzzle;

  /// No description provided for @totalScore.
  ///
  /// In tr, this message translates to:
  /// **'Toplam Puan'**
  String get totalScore;

  /// No description provided for @solvedPuzzles.
  ///
  /// In tr, this message translates to:
  /// **'Çözülen'**
  String get solvedPuzzles;

  /// No description provided for @profileProgressLoading.
  ///
  /// In tr, this message translates to:
  /// **'Profil ilerlemen yükleniyor...'**
  String get profileProgressLoading;

  /// No description provided for @profileProgressError.
  ///
  /// In tr, this message translates to:
  /// **'Oyuncu ilerlemesi alınamadı'**
  String get profileProgressError;

  /// No description provided for @profileNotLoaded.
  ///
  /// In tr, this message translates to:
  /// **'Profil bilgileri henüz yüklenmedi.'**
  String get profileNotLoaded;

  /// No description provided for @levelNumber.
  ///
  /// In tr, this message translates to:
  /// **'Seviye {level}'**
  String levelNumber(int level);

  /// No description provided for @totalExperience.
  ///
  /// In tr, this message translates to:
  /// **'Toplam deneyim'**
  String get totalExperience;

  /// No description provided for @nextLevelProgress.
  ///
  /// In tr, this message translates to:
  /// **'Seviye {level} ilerlemesi'**
  String nextLevelProgress(int level);

  /// No description provided for @streakDays.
  ///
  /// In tr, this message translates to:
  /// **'{count} gün'**
  String streakDays(int count);

  /// No description provided for @currentStreak.
  ///
  /// In tr, this message translates to:
  /// **'Günlük seri'**
  String get currentStreak;

  /// No description provided for @bestStreak.
  ///
  /// In tr, this message translates to:
  /// **'En iyi seri'**
  String get bestStreak;

  /// No description provided for @profileProgressRefreshing.
  ///
  /// In tr, this message translates to:
  /// **'Oyuncu ilerlemesi güncelleniyor...'**
  String get profileProgressRefreshing;

  /// No description provided for @scoreRankRefreshing.
  ///
  /// In tr, this message translates to:
  /// **'Puan ve sıralama güncelleniyor...'**
  String get scoreRankRefreshing;

  /// No description provided for @scoreRankRefreshFailed.
  ///
  /// In tr, this message translates to:
  /// **'Puan ve sıralama güncellenemedi'**
  String get scoreRankRefreshFailed;

  /// No description provided for @scoreRankLoading.
  ///
  /// In tr, this message translates to:
  /// **'Puan ve sıralama yükleniyor...'**
  String get scoreRankLoading;

  /// No description provided for @scoreRankLoadFailed.
  ///
  /// In tr, this message translates to:
  /// **'Puan ve sıralama alınamadı'**
  String get scoreRankLoadFailed;

  /// No description provided for @informationLoadFailed.
  ///
  /// In tr, this message translates to:
  /// **'Bilgiler alınamadı.'**
  String get informationLoadFailed;

  /// No description provided for @yourRankLoading.
  ///
  /// In tr, this message translates to:
  /// **'Sıralaman yükleniyor...'**
  String get yourRankLoading;

  /// No description provided for @yourGlobalRank.
  ///
  /// In tr, this message translates to:
  /// **'Genel sıralaman: #{rank}'**
  String yourGlobalRank(int rank);

  /// No description provided for @rankLoadFailed.
  ///
  /// In tr, this message translates to:
  /// **'Sıralama bilgisi alınamadı.'**
  String get rankLoadFailed;

  /// No description provided for @rankNotLoaded.
  ///
  /// In tr, this message translates to:
  /// **'Sıralama bilgisi henüz yüklenmedi.'**
  String get rankNotLoaded;

  /// No description provided for @noRankYet.
  ///
  /// In tr, this message translates to:
  /// **'Henüz sıralama kaydın yok.'**
  String get noRankYet;

  /// No description provided for @competeWithPlayers.
  ///
  /// In tr, this message translates to:
  /// **'Diğer oyuncularla yarış!'**
  String get competeWithPlayers;

  /// No description provided for @dailyTip.
  ///
  /// In tr, this message translates to:
  /// **'Günün tavsiyesi'**
  String get dailyTip;

  /// No description provided for @dailyTipDescription.
  ///
  /// In tr, this message translates to:
  /// **'Hamle yapmadan önce rakibinin tehditlerini ve kendi taşlarının güvenliğini kontrol et.'**
  String get dailyTipDescription;

  /// No description provided for @bonusPuzzle.
  ///
  /// In tr, this message translates to:
  /// **'Bonus Bulmaca'**
  String get bonusPuzzle;

  /// No description provided for @wrongMoveWarning.
  ///
  /// In tr, this message translates to:
  /// **'Yanlış Hamle!'**
  String get wrongMoveWarning;

  /// No description provided for @wrongMove.
  ///
  /// In tr, this message translates to:
  /// **'Yanlış hamle'**
  String get wrongMove;

  /// No description provided for @wrongMoveRetry.
  ///
  /// In tr, this message translates to:
  /// **'Yanlış hamle. Tekrar dene!'**
  String get wrongMoveRetry;

  /// No description provided for @correctMove.
  ///
  /// In tr, this message translates to:
  /// **'Doğru hamle!'**
  String get correctMove;

  /// No description provided for @correctMoveYourTurn.
  ///
  /// In tr, this message translates to:
  /// **'Doğru hamle! Sıra sende.'**
  String get correctMoveYourTurn;

  /// No description provided for @yourTurnFindMove.
  ///
  /// In tr, this message translates to:
  /// **'Sıra sende! Doğru hamleyi bul.'**
  String get yourTurnFindMove;

  /// No description provided for @greatMove.
  ///
  /// In tr, this message translates to:
  /// **'Harika hamle!'**
  String get greatMove;

  /// No description provided for @hint.
  ///
  /// In tr, this message translates to:
  /// **'İpucu'**
  String get hint;

  /// No description provided for @getHint.
  ///
  /// In tr, this message translates to:
  /// **'İpucu Al'**
  String get getHint;

  /// No description provided for @hintUsed.
  ///
  /// In tr, this message translates to:
  /// **'İpucu Kullanıldı'**
  String get hintUsed;

  /// No description provided for @hintUsage.
  ///
  /// In tr, this message translates to:
  /// **'İpucu kullanımı'**
  String get hintUsage;

  /// No description provided for @hintStartSquare.
  ///
  /// In tr, this message translates to:
  /// **'Doğru hamlenin başlangıç karesi:'**
  String get hintStartSquare;

  /// No description provided for @refreshBoard.
  ///
  /// In tr, this message translates to:
  /// **'Tahtayı Yenile'**
  String get refreshBoard;

  /// No description provided for @refreshPuzzle.
  ///
  /// In tr, this message translates to:
  /// **'Bulmacayı yenile'**
  String get refreshPuzzle;

  /// No description provided for @returnToDailyPuzzle.
  ///
  /// In tr, this message translates to:
  /// **'Günlük Bulmacaya Dön'**
  String get returnToDailyPuzzle;

  /// No description provided for @goBack.
  ///
  /// In tr, this message translates to:
  /// **'Geri Dön'**
  String get goBack;

  /// No description provided for @solveAgain.
  ///
  /// In tr, this message translates to:
  /// **'Tekrar Çöz'**
  String get solveAgain;

  /// No description provided for @time.
  ///
  /// In tr, this message translates to:
  /// **'Süre'**
  String get time;

  /// No description provided for @remainingTime.
  ///
  /// In tr, this message translates to:
  /// **'Kalan süre'**
  String get remainingTime;

  /// No description provided for @solutionTime.
  ///
  /// In tr, this message translates to:
  /// **'Çözüm süresi'**
  String get solutionTime;

  /// No description provided for @completed.
  ///
  /// In tr, this message translates to:
  /// **'Tamamlandı'**
  String get completed;

  /// No description provided for @used.
  ///
  /// In tr, this message translates to:
  /// **'Kullanıldı'**
  String get used;

  /// No description provided for @notUsed.
  ///
  /// In tr, this message translates to:
  /// **'Kullanılmadı'**
  String get notUsed;

  /// No description provided for @puzzleStatus.
  ///
  /// In tr, this message translates to:
  /// **'Bulmaca durumu'**
  String get puzzleStatus;

  /// No description provided for @attemptStatistics.
  ///
  /// In tr, this message translates to:
  /// **'Deneme İstatistikleri'**
  String get attemptStatistics;

  /// No description provided for @difficultyEasy.
  ///
  /// In tr, this message translates to:
  /// **'Kolay'**
  String get difficultyEasy;

  /// No description provided for @difficultyMedium.
  ///
  /// In tr, this message translates to:
  /// **'Orta'**
  String get difficultyMedium;

  /// No description provided for @difficultyHard.
  ///
  /// In tr, this message translates to:
  /// **'Zor'**
  String get difficultyHard;

  /// No description provided for @puzzleLoading.
  ///
  /// In tr, this message translates to:
  /// **'Bulmaca yükleniyor...'**
  String get puzzleLoading;

  /// No description provided for @puzzleLoadFailed.
  ///
  /// In tr, this message translates to:
  /// **'Bulmaca yüklenemedi'**
  String get puzzleLoadFailed;

  /// No description provided for @puzzleNotFound.
  ///
  /// In tr, this message translates to:
  /// **'Bulmaca bulunamadı.'**
  String get puzzleNotFound;

  /// No description provided for @puzzleBoardFailed.
  ///
  /// In tr, this message translates to:
  /// **'Bulmaca tahtası oluşturulamadı.'**
  String get puzzleBoardFailed;

  /// No description provided for @puzzleCompleted.
  ///
  /// In tr, this message translates to:
  /// **'Bulmaca Tamamlandı!'**
  String get puzzleCompleted;

  /// No description provided for @bonusPuzzleCompleted.
  ///
  /// In tr, this message translates to:
  /// **'Bonus Bulmaca Tamamlandı!'**
  String get bonusPuzzleCompleted;

  /// No description provided for @operationFailed.
  ///
  /// In tr, this message translates to:
  /// **'İşlem tamamlanamadı'**
  String get operationFailed;

  /// No description provided for @starting.
  ///
  /// In tr, this message translates to:
  /// **'Başlatılıyor...'**
  String get starting;

  /// No description provided for @puzzleNumber.
  ///
  /// In tr, this message translates to:
  /// **'Bulmaca #{id}'**
  String puzzleNumber(int id);

  /// No description provided for @hintMovePiece.
  ///
  /// In tr, this message translates to:
  /// **'İpucu: {square} karesindeki taşı hareket ettir.'**
  String hintMovePiece(String square);

  /// No description provided for @secondsShort.
  ///
  /// In tr, this message translates to:
  /// **'{seconds} sn'**
  String secondsShort(int seconds);

  /// No description provided for @serverRemainingTime.
  ///
  /// In tr, this message translates to:
  /// **'Sunucudaki kalan süre: {seconds} saniye'**
  String serverRemainingTime(int seconds);

  /// No description provided for @bonusScoreValue.
  ///
  /// In tr, this message translates to:
  /// **'Bonus puanı: {score}'**
  String bonusScoreValue(int score);

  /// No description provided for @bonusPreparing.
  ///
  /// In tr, this message translates to:
  /// **'Bonus bulmaca hazırlanıyor...'**
  String get bonusPreparing;

  /// No description provided for @puzzlePreviouslyCompleted.
  ///
  /// In tr, this message translates to:
  /// **'Bu bulmacayı daha önce tamamladın.'**
  String get puzzlePreviouslyCompleted;

  /// No description provided for @puzzleReady.
  ///
  /// In tr, this message translates to:
  /// **'Hazır olduğunda bulmacaya başlayabilirsin.'**
  String get puzzleReady;

  /// No description provided for @puzzleSessionStarting.
  ///
  /// In tr, this message translates to:
  /// **'Bulmaca oturumu başlatılıyor...'**
  String get puzzleSessionStarting;

  /// No description provided for @sessionAlreadyCompleted.
  ///
  /// In tr, this message translates to:
  /// **'Bu oturum zaten tamamlanmış.'**
  String get sessionAlreadyCompleted;

  /// No description provided for @puzzleStartFailed.
  ///
  /// In tr, this message translates to:
  /// **'Bulmaca başlatılamadı.'**
  String get puzzleStartFailed;

  /// No description provided for @waitForOpponent.
  ///
  /// In tr, this message translates to:
  /// **'Rakip hamlesinin tamamlanmasını bekle.'**
  String get waitForOpponent;

  /// No description provided for @moveSendFailed.
  ///
  /// In tr, this message translates to:
  /// **'Hamle gönderilemedi.'**
  String get moveSendFailed;

  /// No description provided for @moveSendRetry.
  ///
  /// In tr, this message translates to:
  /// **'Hamle gönderilemedi. Tekrar deneyebilirsin.'**
  String get moveSendRetry;

  /// No description provided for @replayCompleted.
  ///
  /// In tr, this message translates to:
  /// **'Tekrar çözümü başarıyla tamamladın!'**
  String get replayCompleted;

  /// No description provided for @puzzleSolvedCongratulations.
  ///
  /// In tr, this message translates to:
  /// **'Tebrikler! Bulmacayı başarıyla çözdün.'**
  String get puzzleSolvedCongratulations;

  /// No description provided for @sessionContinues.
  ///
  /// In tr, this message translates to:
  /// **'Oturum sunucuda devam ediyor. Hamlelerini göndermeye devam edebilirsin.'**
  String get sessionContinues;

  /// No description provided for @bonusReady.
  ///
  /// In tr, this message translates to:
  /// **'Hazır olduğunda bonus bulmacaya başlayabilirsin.'**
  String get bonusReady;

  /// No description provided for @bonusResumed.
  ///
  /// In tr, this message translates to:
  /// **'Bonus denemen kaldığı yerden devam ediyor.'**
  String get bonusResumed;

  /// No description provided for @bonusStarting.
  ///
  /// In tr, this message translates to:
  /// **'Bonus bulmaca başlatılıyor...'**
  String get bonusStarting;

  /// No description provided for @bonusTimerStarted.
  ///
  /// In tr, this message translates to:
  /// **'5 dakikalık süren başladı! Doğru hamleyi bul.'**
  String get bonusTimerStarted;

  /// No description provided for @bonusStartFailed.
  ///
  /// In tr, this message translates to:
  /// **'Bonus başlatılamadı.'**
  String get bonusStartFailed;

  /// No description provided for @bonusExpirationChecking.
  ///
  /// In tr, this message translates to:
  /// **'Süre doldu! Bonus durumu kontrol ediliyor.'**
  String get bonusExpirationChecking;

  /// No description provided for @bonusExpirationUnconfirmed.
  ///
  /// In tr, this message translates to:
  /// **'Süre doldu. Sunucu durumu henüz doğrulanamadı.'**
  String get bonusExpirationUnconfirmed;

  /// No description provided for @bonusTimeExpired.
  ///
  /// In tr, this message translates to:
  /// **'Bonus süresi doldu.'**
  String get bonusTimeExpired;

  /// No description provided for @bonusStatusChecked.
  ///
  /// In tr, this message translates to:
  /// **'Bonus durumu sunucudan kontrol edildi.'**
  String get bonusStatusChecked;

  /// No description provided for @bonusAlreadyCompleted.
  ///
  /// In tr, this message translates to:
  /// **'Bonus bulmaca zaten tamamlandı.'**
  String get bonusAlreadyCompleted;

  /// No description provided for @bonusResultSaving.
  ///
  /// In tr, this message translates to:
  /// **'Bonus sonucu kaydediliyor...'**
  String get bonusResultSaving;

  /// No description provided for @bonusScoreSaved.
  ///
  /// In tr, this message translates to:
  /// **'Tebrikler! Bonus puanın kaydedildi.'**
  String get bonusScoreSaved;

  /// No description provided for @bonusResultSaveFailed.
  ///
  /// In tr, this message translates to:
  /// **'Bonus çözüldü ancak sonuç kaydedilemedi.'**
  String get bonusResultSaveFailed;

  /// No description provided for @bonusScreenExited.
  ///
  /// In tr, this message translates to:
  /// **'Bonus ekranından ayrıldın.'**
  String get bonusScreenExited;

  /// No description provided for @puzzleWaiting.
  ///
  /// In tr, this message translates to:
  /// **'Bulmaca seni bekliyor!'**
  String get puzzleWaiting;

  /// No description provided for @dailyPuzzleAlreadySolvedDescription.
  ///
  /// In tr, this message translates to:
  /// **'Günlük bulmacayı tamamladın. İstersen tekrar çözebilir veya bonus hakkını kullanabilirsin.'**
  String get dailyPuzzleAlreadySolvedDescription;

  /// No description provided for @puzzleStartDescription.
  ///
  /// In tr, this message translates to:
  /// **'Hazır olduğunda başla. Süren butona bastığın anda başlayacak.'**
  String get puzzleStartDescription;

  /// No description provided for @solutionScore.
  ///
  /// In tr, this message translates to:
  /// **'Çözüm puanın'**
  String get solutionScore;

  /// No description provided for @serverCalculatesScore.
  ///
  /// In tr, this message translates to:
  /// **'Sunucu çözüm tamamlandığında puanı hesaplar.'**
  String get serverCalculatesScore;

  /// No description provided for @maximumScoreTip.
  ///
  /// In tr, this message translates to:
  /// **'En yüksek puan için hızlı ve hatasız çöz!'**
  String get maximumScoreTip;

  /// No description provided for @replayCongratulations.
  ///
  /// In tr, this message translates to:
  /// **'Tekrar Tebrikler!'**
  String get replayCongratulations;

  /// No description provided for @greatJob.
  ///
  /// In tr, this message translates to:
  /// **'Harika İş Çıkardın!'**
  String get greatJob;

  /// No description provided for @replayResultDescription.
  ///
  /// In tr, this message translates to:
  /// **'Bu oturumun puanı ayrıca hesaplandı. İlk günlük puanın ve liderlik tablosundaki kaydın korunuyor.'**
  String get replayResultDescription;

  /// No description provided for @dailyPuzzleSuccessDescription.
  ///
  /// In tr, this message translates to:
  /// **'Günün bulmacasını başarıyla tamamladın.'**
  String get dailyPuzzleSuccessDescription;

  /// No description provided for @sessionScore.
  ///
  /// In tr, this message translates to:
  /// **'Bu oturumun puanı'**
  String get sessionScore;

  /// No description provided for @sessionScoreDescription.
  ///
  /// In tr, this message translates to:
  /// **'Bu denemenin süre, hata ve ipucu bilgilerine göre hesaplanan puanı.'**
  String get sessionScoreDescription;

  /// No description provided for @acceptedDailyScore.
  ///
  /// In tr, this message translates to:
  /// **'Liderlik tablosuna kaydedilen günlük puanın'**
  String get acceptedDailyScore;

  /// No description provided for @scoreUnavailable.
  ///
  /// In tr, this message translates to:
  /// **'Puan bilgisi alınamadı'**
  String get scoreUnavailable;

  /// No description provided for @replayScorePreserved.
  ///
  /// In tr, this message translates to:
  /// **'İlk günlük puanın korunuyor; bu tekrar denemesi liderlik tablosunu değiştirmedi.'**
  String get replayScorePreserved;

  /// No description provided for @firstDailyScoreDescription.
  ///
  /// In tr, this message translates to:
  /// **'Bu, liderlik tablosuna kaydedilen ilk günlük puanındır.'**
  String get firstDailyScoreDescription;

  /// No description provided for @bonusLoadFailed.
  ///
  /// In tr, this message translates to:
  /// **'Bonus bulmaca yüklenemedi.'**
  String get bonusLoadFailed;

  /// No description provided for @bonusTimeDescription.
  ///
  /// In tr, this message translates to:
  /// **'Ek puan kazanmak için 300 saniyen var.'**
  String get bonusTimeDescription;

  /// No description provided for @bonusWaiting.
  ///
  /// In tr, this message translates to:
  /// **'Bonus Bulmaca Seni Bekliyor!'**
  String get bonusWaiting;

  /// No description provided for @bonusStartDescription.
  ///
  /// In tr, this message translates to:
  /// **'Bonus bulmacayı çözerek ek puan kazanabilirsin. 5 dakikalık süren yalnızca başla butonuna bastığında başlayacak.'**
  String get bonusStartDescription;

  /// No description provided for @startBonusPuzzle.
  ///
  /// In tr, this message translates to:
  /// **'Bonus Bulmacaya Başla'**
  String get startBonusPuzzle;

  /// No description provided for @bonusExpiredTitle.
  ///
  /// In tr, this message translates to:
  /// **'Bonus Süresi Doldu'**
  String get bonusExpiredTitle;

  /// No description provided for @bonusCompletedTitle.
  ///
  /// In tr, this message translates to:
  /// **'Bonus Tamamlandı!'**
  String get bonusCompletedTitle;

  /// No description provided for @bonusExpiredDescription.
  ///
  /// In tr, this message translates to:
  /// **'5 dakikalık bonus süresini tamamlayamadın.'**
  String get bonusExpiredDescription;

  /// No description provided for @bonusSuccessDescription.
  ///
  /// In tr, this message translates to:
  /// **'Bonus bulmacayı başarıyla çözdün.'**
  String get bonusSuccessDescription;

  /// No description provided for @yourBonusScore.
  ///
  /// In tr, this message translates to:
  /// **'Bonus puanın'**
  String get yourBonusScore;

  /// No description provided for @bonusNoScore.
  ///
  /// In tr, this message translates to:
  /// **'Bu denemeden puan kazanamadın.'**
  String get bonusNoScore;

  /// No description provided for @bonusScoreRecorded.
  ///
  /// In tr, this message translates to:
  /// **'Puanın sunucuya kaydedildi.'**
  String get bonusScoreRecorded;

  /// No description provided for @continueBonusPuzzle.
  ///
  /// In tr, this message translates to:
  /// **'Bonus Bulmacaya Devam Et'**
  String get continueBonusPuzzle;

  /// No description provided for @solveBonusPuzzle.
  ///
  /// In tr, this message translates to:
  /// **'Bonus Bulmacayı Çöz'**
  String get solveBonusPuzzle;

  /// No description provided for @todayBonusExpired.
  ///
  /// In tr, this message translates to:
  /// **'Bugünkü bonus süren doldu.'**
  String get todayBonusExpired;

  /// No description provided for @todayBonusCompleted.
  ///
  /// In tr, this message translates to:
  /// **'Bugünkü bonus bulmacanı tamamladın.'**
  String get todayBonusCompleted;

  /// No description provided for @bonusActiveDescription.
  ///
  /// In tr, this message translates to:
  /// **'Bonus denemen başlatıldı. Süre işlemeye devam ediyor. Başlatılmış bir deneme yeniden başlatılamaz.'**
  String get bonusActiveDescription;

  /// No description provided for @bonusEarnedDescription.
  ///
  /// In tr, this message translates to:
  /// **'Hatasız çözümün sayesinde 5 dakikalık bonus bulmaca hakkı kazandın. İstediğin zaman başlatabilirsin.'**
  String get bonusEarnedDescription;

  /// No description provided for @bonusPuzzleResult.
  ///
  /// In tr, this message translates to:
  /// **'Bonus Bulmaca Sonucu'**
  String get bonusPuzzleResult;

  /// No description provided for @bonusAttemptStarted.
  ///
  /// In tr, this message translates to:
  /// **'Bonus Denemen Başlatıldı'**
  String get bonusAttemptStarted;

  /// No description provided for @bonusPuzzleEarned.
  ///
  /// In tr, this message translates to:
  /// **'Bonus Bulmaca Kazandın!'**
  String get bonusPuzzleEarned;

  /// No description provided for @openBonusPuzzle.
  ///
  /// In tr, this message translates to:
  /// **'Bonus Bulmacayı Aç'**
  String get openBonusPuzzle;

  /// No description provided for @countryPreferenceUpdateFailed.
  ///
  /// In tr, this message translates to:
  /// **'Ülke tercihi güncellenemedi.'**
  String get countryPreferenceUpdateFailed;

  /// No description provided for @player.
  ///
  /// In tr, this message translates to:
  /// **'Oyuncu'**
  String get player;

  /// No description provided for @noRankingData.
  ///
  /// In tr, this message translates to:
  /// **'Henüz sıralama verisi bulunmuyor.'**
  String get noRankingData;

  /// No description provided for @topPlayers.
  ///
  /// In tr, this message translates to:
  /// **'En İyi Oyuncular'**
  String get topPlayers;

  /// No description provided for @topPlayersDescription.
  ///
  /// In tr, this message translates to:
  /// **'En yüksek puana sahip oyuncular'**
  String get topPlayersDescription;

  /// No description provided for @global.
  ///
  /// In tr, this message translates to:
  /// **'Global'**
  String get global;

  /// No description provided for @selectCountry.
  ///
  /// In tr, this message translates to:
  /// **'Ülke seç'**
  String get selectCountry;

  /// No description provided for @periodDaily.
  ///
  /// In tr, this message translates to:
  /// **'Günlük'**
  String get periodDaily;

  /// No description provided for @periodWeekly.
  ///
  /// In tr, this message translates to:
  /// **'Haftalık'**
  String get periodWeekly;

  /// No description provided for @periodMonthly.
  ///
  /// In tr, this message translates to:
  /// **'Aylık'**
  String get periodMonthly;

  /// No description provided for @periodAllTime.
  ///
  /// In tr, this message translates to:
  /// **'Tüm Zamanlar'**
  String get periodAllTime;

  /// No description provided for @youBadge.
  ///
  /// In tr, this message translates to:
  /// **'SEN'**
  String get youBadge;

  /// No description provided for @otherRankings.
  ///
  /// In tr, this message translates to:
  /// **'Diğer Sıralamalar'**
  String get otherRankings;

  /// No description provided for @yourRanking.
  ///
  /// In tr, this message translates to:
  /// **'SENİN SIRALAMAN'**
  String get yourRanking;

  /// No description provided for @leaderboardLoadFailed.
  ///
  /// In tr, this message translates to:
  /// **'Liderlik tablosu yüklenemedi.'**
  String get leaderboardLoadFailed;

  /// No description provided for @searchCountry.
  ///
  /// In tr, this message translates to:
  /// **'Ülke ara'**
  String get searchCountry;

  /// No description provided for @puzzleCount.
  ///
  /// In tr, this message translates to:
  /// **'{count} bulmaca'**
  String puzzleCount(int count);

  /// No description provided for @playerSolvedPuzzleCount.
  ///
  /// In tr, this message translates to:
  /// **'{count} bulmaca çözdü'**
  String playerSolvedPuzzleCount(int count);

  /// No description provided for @yourSolvedPuzzleCount.
  ///
  /// In tr, this message translates to:
  /// **'{count} bulmaca çözdün'**
  String yourSolvedPuzzleCount(int count);

  /// No description provided for @pointsValue.
  ///
  /// In tr, this message translates to:
  /// **'{points} puan'**
  String pointsValue(int points);

  /// No description provided for @noCountriesFound.
  ///
  /// In tr, this message translates to:
  /// **'Ülke bulunamadı.'**
  String get noCountriesFound;

  /// No description provided for @clearSearch.
  ///
  /// In tr, this message translates to:
  /// **'Aramayı temizle'**
  String get clearSearch;

  /// No description provided for @login.
  ///
  /// In tr, this message translates to:
  /// **'Giriş Yap'**
  String get login;

  /// No description provided for @register.
  ///
  /// In tr, this message translates to:
  /// **'Kayıt Ol'**
  String get register;

  /// No description provided for @loginSuccess.
  ///
  /// In tr, this message translates to:
  /// **'Giriş başarılı. Hoş geldin!'**
  String get loginSuccess;

  /// No description provided for @loginFailed.
  ///
  /// In tr, this message translates to:
  /// **'Giriş yapılamadı.'**
  String get loginFailed;

  /// No description provided for @googleLoginSuccess.
  ///
  /// In tr, this message translates to:
  /// **'Google ile giriş başarılı. Hoş geldin!'**
  String get googleLoginSuccess;

  /// No description provided for @googleLoginFailed.
  ///
  /// In tr, this message translates to:
  /// **'Google ile giriş yapılamadı.'**
  String get googleLoginFailed;

  /// No description provided for @serverConnectionFailed.
  ///
  /// In tr, this message translates to:
  /// **'Sunucuya bağlanırken bir hata oluştu. Lütfen tekrar deneyin.'**
  String get serverConnectionFailed;

  /// No description provided for @googleAccountLinkRequired.
  ///
  /// In tr, this message translates to:
  /// **'Bu e-posta adresiyle daha önce normal kayıt yapılmış. Önce e-posta ve şifrenle giriş yapmalısın.'**
  String get googleAccountLinkRequired;

  /// No description provided for @googleLoginRetry.
  ///
  /// In tr, this message translates to:
  /// **'Google ile giriş sırasında bir hata oluştu. Lütfen tekrar deneyin.'**
  String get googleLoginRetry;

  /// No description provided for @welcomeBack.
  ///
  /// In tr, this message translates to:
  /// **'Tekrar Hoş Geldin!'**
  String get welcomeBack;

  /// No description provided for @loginDescription.
  ///
  /// In tr, this message translates to:
  /// **'Hesabına giriş yap ve satranç yolculuğuna devam et.'**
  String get loginDescription;

  /// No description provided for @email.
  ///
  /// In tr, this message translates to:
  /// **'E-posta'**
  String get email;

  /// No description provided for @emailRequired.
  ///
  /// In tr, this message translates to:
  /// **'E-posta adresini gir.'**
  String get emailRequired;

  /// No description provided for @invalidEmail.
  ///
  /// In tr, this message translates to:
  /// **'Geçerli bir e-posta gir.'**
  String get invalidEmail;

  /// No description provided for @password.
  ///
  /// In tr, this message translates to:
  /// **'Şifre'**
  String get password;

  /// No description provided for @passwordRequired.
  ///
  /// In tr, this message translates to:
  /// **'Şifreni gir.'**
  String get passwordRequired;

  /// No description provided for @forgotPassword.
  ///
  /// In tr, this message translates to:
  /// **'Şifremi unuttum'**
  String get forgotPassword;

  /// No description provided for @or.
  ///
  /// In tr, this message translates to:
  /// **'veya'**
  String get or;

  /// No description provided for @signInWithGoogle.
  ///
  /// In tr, this message translates to:
  /// **'Google ile Giriş Yap'**
  String get signInWithGoogle;

  /// No description provided for @noAccountYet.
  ///
  /// In tr, this message translates to:
  /// **'Henüz hesabın yok mu?'**
  String get noAccountYet;

  /// No description provided for @registrationSuccess.
  ///
  /// In tr, this message translates to:
  /// **'Hesabın oluşturuldu. Giriş yaptıktan sonra profil ekranından e-postanı doğrulayabilirsin.'**
  String get registrationSuccess;

  /// No description provided for @registrationFailed.
  ///
  /// In tr, this message translates to:
  /// **'Kayıt işlemi başarısız.'**
  String get registrationFailed;

  /// No description provided for @createAccount.
  ///
  /// In tr, this message translates to:
  /// **'Hesap Oluştur'**
  String get createAccount;

  /// No description provided for @joinUs.
  ///
  /// In tr, this message translates to:
  /// **'Aramıza Katıl!'**
  String get joinUs;

  /// No description provided for @registrationDescription.
  ///
  /// In tr, this message translates to:
  /// **'Hesabını oluştur ve satranç yolculuğuna kendi hesabınla devam et.'**
  String get registrationDescription;

  /// No description provided for @username.
  ///
  /// In tr, this message translates to:
  /// **'Kullanıcı adı'**
  String get username;

  /// No description provided for @usernameRequired.
  ///
  /// In tr, this message translates to:
  /// **'Kullanıcı adı gir.'**
  String get usernameRequired;

  /// No description provided for @usernameLength.
  ///
  /// In tr, this message translates to:
  /// **'Kullanıcı adı 3-50 karakter olmalı.'**
  String get usernameLength;

  /// No description provided for @firstName.
  ///
  /// In tr, this message translates to:
  /// **'Ad'**
  String get firstName;

  /// No description provided for @lastName.
  ///
  /// In tr, this message translates to:
  /// **'Soyad'**
  String get lastName;

  /// No description provided for @firstNameRequired.
  ///
  /// In tr, this message translates to:
  /// **'Ad gir.'**
  String get firstNameRequired;

  /// No description provided for @lastNameRequired.
  ///
  /// In tr, this message translates to:
  /// **'Soyad gir.'**
  String get lastNameRequired;

  /// No description provided for @firstNameLength.
  ///
  /// In tr, this message translates to:
  /// **'Ad en fazla 50 karakter olabilir.'**
  String get firstNameLength;

  /// No description provided for @lastNameLength.
  ///
  /// In tr, this message translates to:
  /// **'Soyad en fazla 50 karakter olabilir.'**
  String get lastNameLength;

  /// No description provided for @passwordLength.
  ///
  /// In tr, this message translates to:
  /// **'Şifre 8-128 karakter olmalı.'**
  String get passwordLength;

  /// No description provided for @confirmPassword.
  ///
  /// In tr, this message translates to:
  /// **'Şifre tekrar'**
  String get confirmPassword;

  /// No description provided for @confirmPasswordRequired.
  ///
  /// In tr, this message translates to:
  /// **'Şifreni tekrar gir.'**
  String get confirmPasswordRequired;

  /// No description provided for @passwordsDoNotMatch.
  ///
  /// In tr, this message translates to:
  /// **'Şifreler eşleşmiyor.'**
  String get passwordsDoNotMatch;

  /// No description provided for @guestProgressSeparate.
  ///
  /// In tr, this message translates to:
  /// **'Yeni hesabın sıfırdan başlayacak. Misafir oyun geçmişin ve puanların ayrı kalacak.'**
  String get guestProgressSeparate;

  /// No description provided for @sessionChangedReturnToProfile.
  ///
  /// In tr, this message translates to:
  /// **'Oturum değişti. Lütfen profil ekranına dön.'**
  String get sessionChangedReturnToProfile;

  /// No description provided for @verificationCodeRequired.
  ///
  /// In tr, this message translates to:
  /// **'6 haneli doğrulama kodunu gir.'**
  String get verificationCodeRequired;

  /// No description provided for @verificationCodeRequestReceived.
  ///
  /// In tr, this message translates to:
  /// **'Kod gönderme isteği alındı. Gelen kutunu ve spam klasörünü kontrol et.'**
  String get verificationCodeRequestReceived;

  /// No description provided for @operationFailedRetry.
  ///
  /// In tr, this message translates to:
  /// **'İşlem başarısız. Lütfen tekrar dene.'**
  String get operationFailedRetry;

  /// No description provided for @operationNotCompleted.
  ///
  /// In tr, this message translates to:
  /// **'İşlem tamamlanamadı. Lütfen tekrar dene.'**
  String get operationNotCompleted;

  /// No description provided for @emailVerification.
  ///
  /// In tr, this message translates to:
  /// **'E-posta Doğrulama'**
  String get emailVerification;

  /// No description provided for @verifyEmailAddress.
  ///
  /// In tr, this message translates to:
  /// **'E-posta adresini doğrula'**
  String get verifyEmailAddress;

  /// No description provided for @emailVerificationDescription.
  ///
  /// In tr, this message translates to:
  /// **'E-posta adresine gönderilen 6 haneli doğrulama kodunu gir.'**
  String get emailVerificationDescription;

  /// No description provided for @verificationCodeValidity.
  ///
  /// In tr, this message translates to:
  /// **'Doğrulama kodu 15 dakika geçerlidir.'**
  String get verificationCodeValidity;

  /// No description provided for @verificationCode.
  ///
  /// In tr, this message translates to:
  /// **'Doğrulama kodu'**
  String get verificationCode;

  /// No description provided for @verifyEmail.
  ///
  /// In tr, this message translates to:
  /// **'E-postayı Doğrula'**
  String get verifyEmail;

  /// No description provided for @resendCode.
  ///
  /// In tr, this message translates to:
  /// **'Tekrar Kod Gönder'**
  String get resendCode;

  /// No description provided for @later.
  ///
  /// In tr, this message translates to:
  /// **'Daha Sonra'**
  String get later;

  /// No description provided for @requestSendFailed.
  ///
  /// In tr, this message translates to:
  /// **'İstek gönderilemedi.'**
  String get requestSendFailed;

  /// No description provided for @passwordResetCodeSent.
  ///
  /// In tr, this message translates to:
  /// **'Hesap varsa sıfırlama kodu e-postayla gönderildi.'**
  String get passwordResetCodeSent;

  /// No description provided for @passwordResetSuccess.
  ///
  /// In tr, this message translates to:
  /// **'Şifren güncellendi. Giriş yapabilirsin.'**
  String get passwordResetSuccess;

  /// No description provided for @passwordResetFailed.
  ///
  /// In tr, this message translates to:
  /// **'Şifre sıfırlanamadı.'**
  String get passwordResetFailed;

  /// No description provided for @emailSixDigitCode.
  ///
  /// In tr, this message translates to:
  /// **'E-postadaki 6 haneli kod'**
  String get emailSixDigitCode;

  /// No description provided for @newPassword.
  ///
  /// In tr, this message translates to:
  /// **'Yeni şifre'**
  String get newPassword;

  /// No description provided for @pleaseWait.
  ///
  /// In tr, this message translates to:
  /// **'Lütfen bekle...'**
  String get pleaseWait;

  /// No description provided for @updatePassword.
  ///
  /// In tr, this message translates to:
  /// **'Şifreyi Güncelle'**
  String get updatePassword;

  /// No description provided for @sendPasswordResetCode.
  ///
  /// In tr, this message translates to:
  /// **'Sıfırlama Kodu Gönder'**
  String get sendPasswordResetCode;

  /// No description provided for @changePassword.
  ///
  /// In tr, this message translates to:
  /// **'Şifre Değiştir'**
  String get changePassword;

  /// No description provided for @setPassword.
  ///
  /// In tr, this message translates to:
  /// **'Şifre Belirle'**
  String get setPassword;

  /// No description provided for @currentPasswordRequired.
  ///
  /// In tr, this message translates to:
  /// **'Mevcut şifreni girmelisin.'**
  String get currentPasswordRequired;

  /// No description provided for @newPasswordLength.
  ///
  /// In tr, this message translates to:
  /// **'Yeni şifre 8-128 karakter arasında olmalıdır.'**
  String get newPasswordLength;

  /// No description provided for @newPasswordsDoNotMatch.
  ///
  /// In tr, this message translates to:
  /// **'Yeni şifreler birbiriyle eşleşmiyor.'**
  String get newPasswordsDoNotMatch;

  /// No description provided for @newPasswordMustDiffer.
  ///
  /// In tr, this message translates to:
  /// **'Yeni şifren mevcut şifrenle aynı olamaz.'**
  String get newPasswordMustDiffer;

  /// No description provided for @passwordOperationFailed.
  ///
  /// In tr, this message translates to:
  /// **'Şifre işlemi gerçekleştirilemedi.'**
  String get passwordOperationFailed;

  /// No description provided for @passwordChangedSignInAgain.
  ///
  /// In tr, this message translates to:
  /// **'Şifren değiştirildi. Lütfen yeniden giriş yap.'**
  String get passwordChangedSignInAgain;

  /// No description provided for @passwordSetSuccess.
  ///
  /// In tr, this message translates to:
  /// **'Şifren başarıyla oluşturuldu.'**
  String get passwordSetSuccess;

  /// No description provided for @passwordOperationError.
  ///
  /// In tr, this message translates to:
  /// **'Şifre işlemi sırasında bir hata oluştu.'**
  String get passwordOperationError;

  /// No description provided for @invalidPasswordOrSession.
  ///
  /// In tr, this message translates to:
  /// **'Mevcut şifren hatalı veya oturumun geçersiz.'**
  String get invalidPasswordOrSession;

  /// No description provided for @invalidSubmittedData.
  ///
  /// In tr, this message translates to:
  /// **'Gönderilen bilgiler geçersiz. Lütfen kontrol et.'**
  String get invalidSubmittedData;

  /// No description provided for @serverUnreachable.
  ///
  /// In tr, this message translates to:
  /// **'Sunucuya ulaşılamadı. Lütfen tekrar dene.'**
  String get serverUnreachable;

  /// No description provided for @invalidCurrentPassword.
  ///
  /// In tr, this message translates to:
  /// **'Mevcut şifren hatalı.'**
  String get invalidCurrentPassword;

  /// No description provided for @passwordAlreadySet.
  ///
  /// In tr, this message translates to:
  /// **'Hesabında zaten bir şifre bulunuyor.'**
  String get passwordAlreadySet;

  /// No description provided for @passwordNotSet.
  ///
  /// In tr, this message translates to:
  /// **'Henüz hesabına bir şifre belirlenmemiş.'**
  String get passwordNotSet;

  /// No description provided for @userNotFound.
  ///
  /// In tr, this message translates to:
  /// **'Kullanıcı hesabı bulunamadı.'**
  String get userNotFound;

  /// No description provided for @invalidSessionSignInAgain.
  ///
  /// In tr, this message translates to:
  /// **'Oturum bilgileri geçersiz. Tekrar giriş yap.'**
  String get invalidSessionSignInAgain;

  /// No description provided for @changePasswordDescription.
  ///
  /// In tr, this message translates to:
  /// **'Hesabının güvenliği için önce mevcut şifreni doğrula.'**
  String get changePasswordDescription;

  /// No description provided for @setPasswordDescription.
  ///
  /// In tr, this message translates to:
  /// **'Hesabına e-posta ve şifre ile de giriş yapabilmek için bir şifre oluştur.'**
  String get setPasswordDescription;

  /// No description provided for @currentPassword.
  ///
  /// In tr, this message translates to:
  /// **'Mevcut şifre'**
  String get currentPassword;

  /// No description provided for @confirmNewPassword.
  ///
  /// In tr, this message translates to:
  /// **'Yeni şifre tekrar'**
  String get confirmNewPassword;

  /// No description provided for @passwordLengthDescription.
  ///
  /// In tr, this message translates to:
  /// **'Şifren en az 8, en fazla 128 karakter olmalıdır.'**
  String get passwordLengthDescription;

  /// No description provided for @profileLoadError.
  ///
  /// In tr, this message translates to:
  /// **'Profil bilgileri alınırken bir hata oluştu.'**
  String get profileLoadError;

  /// No description provided for @linkGoogleAccount.
  ///
  /// In tr, this message translates to:
  /// **'Google hesabını bağla'**
  String get linkGoogleAccount;

  /// No description provided for @continueAction.
  ///
  /// In tr, this message translates to:
  /// **'Devam et'**
  String get continueAction;

  /// No description provided for @googleAccountLinked.
  ///
  /// In tr, this message translates to:
  /// **'Google hesabı bağlandı.'**
  String get googleAccountLinked;

  /// No description provided for @googleAccountLinkFailed.
  ///
  /// In tr, this message translates to:
  /// **'Google hesabı bağlanamadı.'**
  String get googleAccountLinkFailed;

  /// No description provided for @chessPlayer.
  ///
  /// In tr, this message translates to:
  /// **'Satranç Oyuncusu'**
  String get chessPlayer;

  /// No description provided for @logout.
  ///
  /// In tr, this message translates to:
  /// **'Çıkış Yap'**
  String get logout;

  /// No description provided for @logoutConfirmation.
  ///
  /// In tr, this message translates to:
  /// **'Hesabından çıkış yapmak istediğine emin misin? Misafir kimliğin bu cihazda korunacak.'**
  String get logoutConfirmation;

  /// No description provided for @deleteAccountConfirmation.
  ///
  /// In tr, this message translates to:
  /// **'Hesabı sil?'**
  String get deleteAccountConfirmation;

  /// No description provided for @deleteAccountWarning.
  ///
  /// In tr, this message translates to:
  /// **'Hesabın ve ilerlemen kalıcı olarak silinecek.'**
  String get deleteAccountWarning;

  /// No description provided for @googleReauthenticationRequired.
  ///
  /// In tr, this message translates to:
  /// **'Google hesabını yeniden doğrulaman gerekiyor.'**
  String get googleReauthenticationRequired;

  /// No description provided for @deleteAccount.
  ///
  /// In tr, this message translates to:
  /// **'Hesabı Sil'**
  String get deleteAccount;

  /// No description provided for @accountDeletionFailed.
  ///
  /// In tr, this message translates to:
  /// **'Hesap silinemedi.'**
  String get accountDeletionFailed;

  /// No description provided for @accountDeletionRetry.
  ///
  /// In tr, this message translates to:
  /// **'Hesap silinemedi. Lütfen tekrar dene.'**
  String get accountDeletionRetry;

  /// No description provided for @signedOut.
  ///
  /// In tr, this message translates to:
  /// **'Oturum kapatıldı.'**
  String get signedOut;

  /// No description provided for @logoutFailed.
  ///
  /// In tr, this message translates to:
  /// **'Çıkış yapılırken bir hata oluştu.'**
  String get logoutFailed;

  /// No description provided for @sessionRefreshing.
  ///
  /// In tr, this message translates to:
  /// **'Oturum güncelleniyor...'**
  String get sessionRefreshing;

  /// No description provided for @myProfile.
  ///
  /// In tr, this message translates to:
  /// **'Profilim'**
  String get myProfile;

  /// No description provided for @refresh.
  ///
  /// In tr, this message translates to:
  /// **'Yenile'**
  String get refresh;

  /// No description provided for @profileLoading.
  ///
  /// In tr, this message translates to:
  /// **'Profil yükleniyor...'**
  String get profileLoading;

  /// No description provided for @playerInformationPreparing.
  ///
  /// In tr, this message translates to:
  /// **'Oyuncu bilgilerin hazırlanıyor.'**
  String get playerInformationPreparing;

  /// No description provided for @statistics.
  ///
  /// In tr, this message translates to:
  /// **'İstatistikler'**
  String get statistics;

  /// No description provided for @playerInformation.
  ///
  /// In tr, this message translates to:
  /// **'Oyuncu Bilgileri'**
  String get playerInformation;

  /// No description provided for @achievements.
  ///
  /// In tr, this message translates to:
  /// **'Başarımlar'**
  String get achievements;

  /// No description provided for @puzzleHistory.
  ///
  /// In tr, this message translates to:
  /// **'Bulmaca Geçmişi'**
  String get puzzleHistory;

  /// No description provided for @refreshProgress.
  ///
  /// In tr, this message translates to:
  /// **'İlerlemeyi yenile'**
  String get refreshProgress;

  /// No description provided for @registeredPlayer.
  ///
  /// In tr, this message translates to:
  /// **'Kayıtlı oyuncu'**
  String get registeredPlayer;

  /// No description provided for @guestPlayer.
  ///
  /// In tr, this message translates to:
  /// **'Misafir oyuncu'**
  String get guestPlayer;

  /// No description provided for @usingGuestAccount.
  ///
  /// In tr, this message translates to:
  /// **'Misafir hesabı kullanıyorsun.'**
  String get usingGuestAccount;

  /// No description provided for @guestAccountDescription.
  ///
  /// In tr, this message translates to:
  /// **'Hesap oluşturarak puanlarını kalıcı olarak saklayabilir ve farklı cihazlardan erişebilirsin.'**
  String get guestAccountDescription;

  /// No description provided for @emailVerified.
  ///
  /// In tr, this message translates to:
  /// **'E-posta doğrulandı'**
  String get emailVerified;

  /// No description provided for @emailNotVerified.
  ///
  /// In tr, this message translates to:
  /// **'E-posta doğrulanmadı'**
  String get emailNotVerified;

  /// No description provided for @emailVerifiedDescription.
  ///
  /// In tr, this message translates to:
  /// **'E-posta adresin başarıyla doğrulandı.'**
  String get emailVerifiedDescription;

  /// No description provided for @emailNotVerifiedDescription.
  ///
  /// In tr, this message translates to:
  /// **'Hesap güvenliğini artırmak için e-posta adresini doğrulayabilirsin.'**
  String get emailNotVerifiedDescription;

  /// No description provided for @accountActive.
  ///
  /// In tr, this message translates to:
  /// **'Hesabın aktif'**
  String get accountActive;

  /// No description provided for @loggingOut.
  ///
  /// In tr, this message translates to:
  /// **'Çıkış yapılıyor...'**
  String get loggingOut;

  /// No description provided for @globalRanking.
  ///
  /// In tr, this message translates to:
  /// **'Genel Sıralama'**
  String get globalRanking;

  /// No description provided for @notYetAvailable.
  ///
  /// In tr, this message translates to:
  /// **'Henüz yok'**
  String get notYetAvailable;

  /// No description provided for @profileStatisticsPending.
  ///
  /// In tr, this message translates to:
  /// **'İstatistikler, profil bilgileri alındığında gösterilecek.'**
  String get profileStatisticsPending;

  /// No description provided for @notLoadedYet.
  ///
  /// In tr, this message translates to:
  /// **'Henüz yüklenmedi'**
  String get notLoadedYet;

  /// No description provided for @noScoreRecordYet.
  ///
  /// In tr, this message translates to:
  /// **'Henüz puan kaydı yok'**
  String get noScoreRecordYet;

  /// No description provided for @activePlayer.
  ///
  /// In tr, this message translates to:
  /// **'Aktif oyuncu'**
  String get activePlayer;

  /// No description provided for @notSetYet.
  ///
  /// In tr, this message translates to:
  /// **'Henüz belirlenmedi'**
  String get notSetYet;

  /// No description provided for @changeAccountCountry.
  ///
  /// In tr, this message translates to:
  /// **'Hesap ülkesini değiştir'**
  String get changeAccountCountry;

  /// No description provided for @countryChangeDescription.
  ///
  /// In tr, this message translates to:
  /// **'Geçmiş puanların eski ülkende kalacaktır. Yeni bulmaca oturumların seçtiğin ülkeye göre değerlendirilecektir.'**
  String get countryChangeDescription;

  /// No description provided for @accountCountryUpdated.
  ///
  /// In tr, this message translates to:
  /// **'Hesap ülkesi güncellendi.'**
  String get accountCountryUpdated;

  /// No description provided for @accountCountryUpdateFailed.
  ///
  /// In tr, this message translates to:
  /// **'Hesap ülkesi güncellenemedi.'**
  String get accountCountryUpdateFailed;

  /// No description provided for @accountCountryUpdateRetry.
  ///
  /// In tr, this message translates to:
  /// **'Hesap ülkesi güncellenemedi. Lütfen tekrar dene.'**
  String get accountCountryUpdateRetry;

  /// No description provided for @playerIdentity.
  ///
  /// In tr, this message translates to:
  /// **'Oyuncu kimliği'**
  String get playerIdentity;

  /// No description provided for @accountCountry.
  ///
  /// In tr, this message translates to:
  /// **'Hesap ülkesi'**
  String get accountCountry;

  /// No description provided for @rankingPeriod.
  ///
  /// In tr, this message translates to:
  /// **'Sıralama dönemi'**
  String get rankingPeriod;

  /// No description provided for @playerStatus.
  ///
  /// In tr, this message translates to:
  /// **'Oyuncu durumu'**
  String get playerStatus;

  /// No description provided for @profileScoreUpdateDescription.
  ///
  /// In tr, this message translates to:
  /// **'Puan ve sıralama bilgilerin, çözdüğün bulmacalardan sonra sunucu üzerinden güncellenir.'**
  String get profileScoreUpdateDescription;

  /// No description provided for @profileLoadFailed.
  ///
  /// In tr, this message translates to:
  /// **'Profil yüklenemedi'**
  String get profileLoadFailed;

  /// No description provided for @profileInformationUnavailable.
  ///
  /// In tr, this message translates to:
  /// **'Profil bilgileri alınamadı.'**
  String get profileInformationUnavailable;

  /// No description provided for @informationLoading.
  ///
  /// In tr, this message translates to:
  /// **'Bilgiler yükleniyor...'**
  String get informationLoading;

  /// No description provided for @informationRefreshing.
  ///
  /// In tr, this message translates to:
  /// **'Bilgiler güncelleniyor...'**
  String get informationRefreshing;

  /// No description provided for @informationRefreshFailed.
  ///
  /// In tr, this message translates to:
  /// **'Bilgiler güncellenemedi'**
  String get informationRefreshFailed;

  /// No description provided for @cachedDataDescription.
  ///
  /// In tr, this message translates to:
  /// **'Son alınan bilgiler gösteriliyor.'**
  String get cachedDataDescription;

  /// No description provided for @retrying.
  ///
  /// In tr, this message translates to:
  /// **'Yeniden deneniyor...'**
  String get retrying;

  /// No description provided for @accountIdentity.
  ///
  /// In tr, this message translates to:
  /// **'Hesap #{id}'**
  String accountIdentity(String id);

  /// No description provided for @playerRank.
  ///
  /// In tr, this message translates to:
  /// **'Oyuncu rütbesi'**
  String get playerRank;

  /// No description provided for @totalXp.
  ///
  /// In tr, this message translates to:
  /// **'Toplam XP'**
  String get totalXp;

  /// No description provided for @levelProgress.
  ///
  /// In tr, this message translates to:
  /// **'Seviye ilerlemesi'**
  String get levelProgress;

  /// No description provided for @rankBronze.
  ///
  /// In tr, this message translates to:
  /// **'Bronz'**
  String get rankBronze;

  /// No description provided for @rankSilver.
  ///
  /// In tr, this message translates to:
  /// **'Gümüş'**
  String get rankSilver;

  /// No description provided for @rankGold.
  ///
  /// In tr, this message translates to:
  /// **'Altın'**
  String get rankGold;

  /// No description provided for @rankPlatinum.
  ///
  /// In tr, this message translates to:
  /// **'Platin'**
  String get rankPlatinum;

  /// No description provided for @rankDiamond.
  ///
  /// In tr, this message translates to:
  /// **'Elmas'**
  String get rankDiamond;

  /// No description provided for @rankMaster.
  ///
  /// In tr, this message translates to:
  /// **'Usta'**
  String get rankMaster;

  /// No description provided for @rankGrandmaster.
  ///
  /// In tr, this message translates to:
  /// **'Büyükusta'**
  String get rankGrandmaster;

  /// No description provided for @rankLegend.
  ///
  /// In tr, this message translates to:
  /// **'Efsane'**
  String get rankLegend;

  /// No description provided for @generalPerformance.
  ///
  /// In tr, this message translates to:
  /// **'Genel performans'**
  String get generalPerformance;

  /// No description provided for @puzzleStatistics.
  ///
  /// In tr, this message translates to:
  /// **'Bulmaca istatistikleri'**
  String get puzzleStatistics;

  /// No description provided for @totalSolvedPuzzles.
  ///
  /// In tr, this message translates to:
  /// **'Toplam çözülen bulmaca'**
  String get totalSolvedPuzzles;

  /// No description provided for @puzzleDistribution.
  ///
  /// In tr, this message translates to:
  /// **'Bulmaca dağılımı'**
  String get puzzleDistribution;

  /// No description provided for @solutionQuality.
  ///
  /// In tr, this message translates to:
  /// **'Çözüm kalitesi'**
  String get solutionQuality;

  /// No description provided for @perfectSolution.
  ///
  /// In tr, this message translates to:
  /// **'Kusursuz çözüm'**
  String get perfectSolution;

  /// No description provided for @noWrongSolution.
  ///
  /// In tr, this message translates to:
  /// **'Hatasız çözüm'**
  String get noWrongSolution;

  /// No description provided for @noHintSolution.
  ///
  /// In tr, this message translates to:
  /// **'İpuçsuz çözüm'**
  String get noHintSolution;

  /// No description provided for @hardPuzzleSolution.
  ///
  /// In tr, this message translates to:
  /// **'Zor bulmaca çözümü'**
  String get hardPuzzleSolution;

  /// No description provided for @solutionQualityDescription.
  ///
  /// In tr, this message translates to:
  /// **'Bir bulmaca birden fazla çözüm kalitesi kategorisine dahil olabilir.'**
  String get solutionQualityDescription;

  /// No description provided for @solutionPerformance.
  ///
  /// In tr, this message translates to:
  /// **'Çözüm performansı'**
  String get solutionPerformance;

  /// No description provided for @averageSolutionTime.
  ///
  /// In tr, this message translates to:
  /// **'Ortalama çözüm süresi'**
  String get averageSolutionTime;

  /// No description provided for @averageWrongMoves.
  ///
  /// In tr, this message translates to:
  /// **'Ortalama yanlış hamle'**
  String get averageWrongMoves;

  /// No description provided for @emptyPerformanceDescription.
  ///
  /// In tr, this message translates to:
  /// **'İlk bulmacanı çözdüğünde performans istatistiklerin burada görünecek.'**
  String get emptyPerformanceDescription;

  /// No description provided for @percentageValue.
  ///
  /// In tr, this message translates to:
  /// **'Yüzde {percentage}'**
  String percentageValue(int percentage);

  /// No description provided for @dailyPercentage.
  ///
  /// In tr, this message translates to:
  /// **'Günlük {percentage}'**
  String dailyPercentage(String percentage);

  /// No description provided for @bonusPercentage.
  ///
  /// In tr, this message translates to:
  /// **'Bonus {percentage}'**
  String bonusPercentage(String percentage);

  /// No description provided for @achievementFirstSolveTitle.
  ///
  /// In tr, this message translates to:
  /// **'İlk Adım'**
  String get achievementFirstSolveTitle;

  /// No description provided for @achievementFirstSolveDescription.
  ///
  /// In tr, this message translates to:
  /// **'İlk bulmacanı çöz.'**
  String get achievementFirstSolveDescription;

  /// No description provided for @achievementDaily10Title.
  ///
  /// In tr, this message translates to:
  /// **'Alışkanlık'**
  String get achievementDaily10Title;

  /// No description provided for @achievementDaily10Description.
  ///
  /// In tr, this message translates to:
  /// **'10 günlük bulmaca çöz.'**
  String get achievementDaily10Description;

  /// No description provided for @achievementDaily50Title.
  ///
  /// In tr, this message translates to:
  /// **'Düzenli Oyuncu'**
  String get achievementDaily50Title;

  /// No description provided for @achievementDaily50Description.
  ///
  /// In tr, this message translates to:
  /// **'50 günlük bulmaca çöz.'**
  String get achievementDaily50Description;

  /// No description provided for @achievementDaily100Title.
  ///
  /// In tr, this message translates to:
  /// **'Yüzüncü Zafer'**
  String get achievementDaily100Title;

  /// No description provided for @achievementDaily100Description.
  ///
  /// In tr, this message translates to:
  /// **'100 günlük bulmaca çöz.'**
  String get achievementDaily100Description;

  /// No description provided for @achievementDaily365Title.
  ///
  /// In tr, this message translates to:
  /// **'Her Gün Tahta Başında'**
  String get achievementDaily365Title;

  /// No description provided for @achievementDaily365Description.
  ///
  /// In tr, this message translates to:
  /// **'365 günlük bulmaca çöz.'**
  String get achievementDaily365Description;

  /// No description provided for @achievementStreak3Title.
  ///
  /// In tr, this message translates to:
  /// **'Üç Günlük Seri'**
  String get achievementStreak3Title;

  /// No description provided for @achievementStreak3Description.
  ///
  /// In tr, this message translates to:
  /// **'3 günlük seri yap.'**
  String get achievementStreak3Description;

  /// No description provided for @achievementStreak7Title.
  ///
  /// In tr, this message translates to:
  /// **'Haftalık Seri'**
  String get achievementStreak7Title;

  /// No description provided for @achievementStreak7Description.
  ///
  /// In tr, this message translates to:
  /// **'7 günlük seri yap.'**
  String get achievementStreak7Description;

  /// No description provided for @achievementStreak30Title.
  ///
  /// In tr, this message translates to:
  /// **'Aylık Seri'**
  String get achievementStreak30Title;

  /// No description provided for @achievementStreak30Description.
  ///
  /// In tr, this message translates to:
  /// **'30 günlük seri yap.'**
  String get achievementStreak30Description;

  /// No description provided for @achievementStreak100Title.
  ///
  /// In tr, this message translates to:
  /// **'Demir Disiplin'**
  String get achievementStreak100Title;

  /// No description provided for @achievementStreak100Description.
  ///
  /// In tr, this message translates to:
  /// **'100 günlük seri yap.'**
  String get achievementStreak100Description;

  /// No description provided for @achievementBonus1Title.
  ///
  /// In tr, this message translates to:
  /// **'Ekstra Tur'**
  String get achievementBonus1Title;

  /// No description provided for @achievementBonus1Description.
  ///
  /// In tr, this message translates to:
  /// **'İlk bonus bulmacanı çöz.'**
  String get achievementBonus1Description;

  /// No description provided for @achievementBonus10Title.
  ///
  /// In tr, this message translates to:
  /// **'Bonus Avcısı'**
  String get achievementBonus10Title;

  /// No description provided for @achievementBonus10Description.
  ///
  /// In tr, this message translates to:
  /// **'10 bonus bulmaca çöz.'**
  String get achievementBonus10Description;

  /// No description provided for @achievementBonus50Title.
  ///
  /// In tr, this message translates to:
  /// **'Bonus Ustası'**
  String get achievementBonus50Title;

  /// No description provided for @achievementBonus50Description.
  ///
  /// In tr, this message translates to:
  /// **'50 bonus bulmaca çöz.'**
  String get achievementBonus50Description;

  /// No description provided for @achievementPerfect1Title.
  ///
  /// In tr, this message translates to:
  /// **'Temiz Çözüm'**
  String get achievementPerfect1Title;

  /// No description provided for @achievementPerfect1Description.
  ///
  /// In tr, this message translates to:
  /// **'Hata ve ipucu olmadan çöz.'**
  String get achievementPerfect1Description;

  /// No description provided for @achievementPerfect10Title.
  ///
  /// In tr, this message translates to:
  /// **'Keskin Görüş'**
  String get achievementPerfect10Title;

  /// No description provided for @achievementPerfect10Description.
  ///
  /// In tr, this message translates to:
  /// **'10 kusursuz çözüm yap.'**
  String get achievementPerfect10Description;

  /// No description provided for @achievementPerfect50Title.
  ///
  /// In tr, this message translates to:
  /// **'Hatasız Usta'**
  String get achievementPerfect50Title;

  /// No description provided for @achievementPerfect50Description.
  ///
  /// In tr, this message translates to:
  /// **'50 kusursuz çözüm yap.'**
  String get achievementPerfect50Description;

  /// No description provided for @achievementSolves25Title.
  ///
  /// In tr, this message translates to:
  /// **'Taktik Öğrencisi'**
  String get achievementSolves25Title;

  /// No description provided for @achievementSolves25Description.
  ///
  /// In tr, this message translates to:
  /// **'25 bulmaca çöz.'**
  String get achievementSolves25Description;

  /// No description provided for @achievementSolves250Title.
  ///
  /// In tr, this message translates to:
  /// **'Taktik Uzmanı'**
  String get achievementSolves250Title;

  /// No description provided for @achievementSolves250Description.
  ///
  /// In tr, this message translates to:
  /// **'250 bulmaca çöz.'**
  String get achievementSolves250Description;

  /// No description provided for @achievementSolves1000Title.
  ///
  /// In tr, this message translates to:
  /// **'Satranç Makinesi'**
  String get achievementSolves1000Title;

  /// No description provided for @achievementSolves1000Description.
  ///
  /// In tr, this message translates to:
  /// **'1000 bulmaca çöz.'**
  String get achievementSolves1000Description;

  /// No description provided for @achievementXp500Title.
  ///
  /// In tr, this message translates to:
  /// **'İlk Birikim'**
  String get achievementXp500Title;

  /// No description provided for @achievementXp500Description.
  ///
  /// In tr, this message translates to:
  /// **'500 XP kazan.'**
  String get achievementXp500Description;

  /// No description provided for @achievementXp2500Title.
  ///
  /// In tr, this message translates to:
  /// **'Tecrübe'**
  String get achievementXp2500Title;

  /// No description provided for @achievementXp2500Description.
  ///
  /// In tr, this message translates to:
  /// **'2500 XP kazan.'**
  String get achievementXp2500Description;

  /// No description provided for @achievementXp10000Title.
  ///
  /// In tr, this message translates to:
  /// **'Kıdemli'**
  String get achievementXp10000Title;

  /// No description provided for @achievementXp10000Description.
  ///
  /// In tr, this message translates to:
  /// **'10000 XP kazan.'**
  String get achievementXp10000Description;

  /// No description provided for @achievementXp50000Title.
  ///
  /// In tr, this message translates to:
  /// **'Efsane'**
  String get achievementXp50000Title;

  /// No description provided for @achievementXp50000Description.
  ///
  /// In tr, this message translates to:
  /// **'50000 XP kazan.'**
  String get achievementXp50000Description;

  /// No description provided for @achievementHard1Title.
  ///
  /// In tr, this message translates to:
  /// **'Zorlu Mücadele'**
  String get achievementHard1Title;

  /// No description provided for @achievementHard1Description.
  ///
  /// In tr, this message translates to:
  /// **'2001 ve üzeri rating bulmacayı çöz.'**
  String get achievementHard1Description;

  /// No description provided for @achievementHard10Title.
  ///
  /// In tr, this message translates to:
  /// **'Zorluk Tanımaz'**
  String get achievementHard10Title;

  /// No description provided for @achievementHard10Description.
  ///
  /// In tr, this message translates to:
  /// **'10 zor bulmaca çöz.'**
  String get achievementHard10Description;

  /// No description provided for @achievementHard50Title.
  ///
  /// In tr, this message translates to:
  /// **'Usta Taktikçi'**
  String get achievementHard50Title;

  /// No description provided for @achievementHard50Description.
  ///
  /// In tr, this message translates to:
  /// **'50 zor bulmaca çöz.'**
  String get achievementHard50Description;

  /// No description provided for @achievementNoHint25Title.
  ///
  /// In tr, this message translates to:
  /// **'Kendi Sezgine Güven'**
  String get achievementNoHint25Title;

  /// No description provided for @achievementNoHint25Description.
  ///
  /// In tr, this message translates to:
  /// **'25 bulmacayı ipucusuz çöz.'**
  String get achievementNoHint25Description;

  /// No description provided for @achievementNoWrong25Title.
  ///
  /// In tr, this message translates to:
  /// **'Soğukkanlı'**
  String get achievementNoWrong25Title;

  /// No description provided for @achievementNoWrong25Description.
  ///
  /// In tr, this message translates to:
  /// **'25 bulmacayı hatasız çöz.'**
  String get achievementNoWrong25Description;

  /// No description provided for @achievementMixed10Title.
  ///
  /// In tr, this message translates to:
  /// **'Çok Yönlü'**
  String get achievementMixed10Title;

  /// No description provided for @achievementMixed10Description.
  ///
  /// In tr, this message translates to:
  /// **'10 bonus ve 10 günlük bulmaca çöz.'**
  String get achievementMixed10Description;

  /// No description provided for @achievementStreak14Title.
  ///
  /// In tr, this message translates to:
  /// **'İki Haftalık Seri'**
  String get achievementStreak14Title;

  /// No description provided for @achievementStreak14Description.
  ///
  /// In tr, this message translates to:
  /// **'14 günlük seri yap.'**
  String get achievementStreak14Description;

  /// No description provided for @achievementStreak60Title.
  ///
  /// In tr, this message translates to:
  /// **'Tahtanın Daimîsi'**
  String get achievementStreak60Title;

  /// No description provided for @achievementStreak60Description.
  ///
  /// In tr, this message translates to:
  /// **'60 günlük seri yap.'**
  String get achievementStreak60Description;

  /// No description provided for @achievementsLoading.
  ///
  /// In tr, this message translates to:
  /// **'Başarımlar yükleniyor...'**
  String get achievementsLoading;

  /// No description provided for @achievementsNotLoaded.
  ///
  /// In tr, this message translates to:
  /// **'Başarımlar henüz yüklenmedi'**
  String get achievementsNotLoaded;

  /// No description provided for @achievementsLoadFailed.
  ///
  /// In tr, this message translates to:
  /// **'Başarımlar alınamadı'**
  String get achievementsLoadFailed;

  /// No description provided for @achievementsRetryDescription.
  ///
  /// In tr, this message translates to:
  /// **'Bilgileri almak için tekrar dene.'**
  String get achievementsRetryDescription;

  /// No description provided for @achievementsRefreshing.
  ///
  /// In tr, this message translates to:
  /// **'Başarımlar güncelleniyor...'**
  String get achievementsRefreshing;

  /// No description provided for @achievementsRefreshFailed.
  ///
  /// In tr, this message translates to:
  /// **'Başarımlar güncellenemedi'**
  String get achievementsRefreshFailed;

  /// No description provided for @noAchievementsYet.
  ///
  /// In tr, this message translates to:
  /// **'Henüz başarım bulunmuyor.'**
  String get noAchievementsYet;

  /// No description provided for @allAchievementsUnlocked.
  ///
  /// In tr, this message translates to:
  /// **'Tebrikler! Tüm başarımları kazandın.'**
  String get allAchievementsUnlocked;

  /// No description provided for @achievementCollection.
  ///
  /// In tr, this message translates to:
  /// **'Başarım koleksiyonu'**
  String get achievementCollection;

  /// No description provided for @unlockedAchievements.
  ///
  /// In tr, this message translates to:
  /// **'Kazanılan başarımlar'**
  String get unlockedAchievements;

  /// No description provided for @totalAchievementProgress.
  ///
  /// In tr, this message translates to:
  /// **'Toplam başarım ilerlemesi'**
  String get totalAchievementProgress;

  /// No description provided for @filterAll.
  ///
  /// In tr, this message translates to:
  /// **'Tümü'**
  String get filterAll;

  /// No description provided for @filterUnlocked.
  ///
  /// In tr, this message translates to:
  /// **'Kazanılan'**
  String get filterUnlocked;

  /// No description provided for @filterLocked.
  ///
  /// In tr, this message translates to:
  /// **'Kilitli'**
  String get filterLocked;

  /// No description provided for @allAchievements.
  ///
  /// In tr, this message translates to:
  /// **'Tüm başarımlar'**
  String get allAchievements;

  /// No description provided for @lockedAchievements.
  ///
  /// In tr, this message translates to:
  /// **'Kilitli başarımlar'**
  String get lockedAchievements;

  /// No description provided for @noAchievementsFound.
  ///
  /// In tr, this message translates to:
  /// **'Başarım bulunmuyor'**
  String get noAchievementsFound;

  /// No description provided for @noAchievementsToDisplay.
  ///
  /// In tr, this message translates to:
  /// **'Henüz gösterilecek başarım bulunmuyor.'**
  String get noAchievementsToDisplay;

  /// No description provided for @noAchievementsUnlockedYet.
  ///
  /// In tr, this message translates to:
  /// **'Henüz başarım kazanmadın'**
  String get noAchievementsUnlockedYet;

  /// No description provided for @buildAchievementCollection.
  ///
  /// In tr, this message translates to:
  /// **'Bulmacaları çözerek koleksiyonunu oluştur!'**
  String get buildAchievementCollection;

  /// No description provided for @noLockedAchievements.
  ///
  /// In tr, this message translates to:
  /// **'Kilitli başarım bulunmuyor'**
  String get noLockedAchievements;

  /// No description provided for @noAchievementsMatchFilter.
  ///
  /// In tr, this message translates to:
  /// **'Bu filtreye uygun başarım bulunmuyor.'**
  String get noAchievementsMatchFilter;

  /// No description provided for @achievementProgress.
  ///
  /// In tr, this message translates to:
  /// **'Başarım ilerlemesi'**
  String get achievementProgress;

  /// No description provided for @achievementUnlocked.
  ///
  /// In tr, this message translates to:
  /// **'Başarım kazanıldı'**
  String get achievementUnlocked;

  /// No description provided for @remainingAchievements.
  ///
  /// In tr, this message translates to:
  /// **'{count} başarım keşfedilmeyi bekliyor.'**
  String remainingAchievements(int count);

  /// No description provided for @achievementUnlockedCount.
  ///
  /// In tr, this message translates to:
  /// **'{total} başarımdan {unlocked} tanesi kazanıldı'**
  String achievementUnlockedCount(int unlocked, int total);

  /// No description provided for @achievementCompletionPercentage.
  ///
  /// In tr, this message translates to:
  /// **'Yüzde {percentage} tamamlandı'**
  String achievementCompletionPercentage(int percentage);

  /// No description provided for @achievementCount.
  ///
  /// In tr, this message translates to:
  /// **'{count} başarım'**
  String achievementCount(int count);

  /// No description provided for @achievementUnlockedOn.
  ///
  /// In tr, this message translates to:
  /// **'Kazanıldı: {date}'**
  String achievementUnlockedOn(String date);

  /// No description provided for @streakRewards.
  ///
  /// In tr, this message translates to:
  /// **'Seri ödülleri'**
  String get streakRewards;

  /// No description provided for @solutionStreak.
  ///
  /// In tr, this message translates to:
  /// **'Çözüm Serisi'**
  String get solutionStreak;

  /// No description provided for @keepStreakGoing.
  ///
  /// In tr, this message translates to:
  /// **'Serini devam ettir!'**
  String get keepStreakGoing;

  /// No description provided for @startNewStreak.
  ///
  /// In tr, this message translates to:
  /// **'Yeni bir seri başlat!'**
  String get startNewStreak;

  /// No description provided for @statusActive.
  ///
  /// In tr, this message translates to:
  /// **'Aktif'**
  String get statusActive;

  /// No description provided for @statusInactive.
  ///
  /// In tr, this message translates to:
  /// **'Pasif'**
  String get statusInactive;

  /// No description provided for @rewardUnlocked.
  ///
  /// In tr, this message translates to:
  /// **'Ödül kazanıldı'**
  String get rewardUnlocked;

  /// No description provided for @streakRewardsDescription.
  ///
  /// In tr, this message translates to:
  /// **'Günlük bulmacaları art arda çözerek serini artır. Seri ödülleri her hesap için yalnızca bir kez kazanılır.'**
  String get streakRewardsDescription;

  /// No description provided for @streakTarget.
  ///
  /// In tr, this message translates to:
  /// **'{days} günlük seri'**
  String streakTarget(int days);

  /// No description provided for @streakRemainingDays.
  ///
  /// In tr, this message translates to:
  /// **'{days} gün kaldı'**
  String streakRemainingDays(int days);

  /// No description provided for @streakRewardTarget.
  ///
  /// In tr, this message translates to:
  /// **'{days} günlük seri ödülü'**
  String streakRewardTarget(int days);

  /// No description provided for @streakRewardProgress.
  ///
  /// In tr, this message translates to:
  /// **'{completed} / {target} gün'**
  String streakRewardProgress(int completed, int target);

  /// No description provided for @solutionHistory.
  ///
  /// In tr, this message translates to:
  /// **'Çözüm Geçmişi'**
  String get solutionHistory;

  /// No description provided for @historyLoading.
  ///
  /// In tr, this message translates to:
  /// **'Geçmiş yükleniyor...'**
  String get historyLoading;

  /// No description provided for @totalSolutionHistory.
  ///
  /// In tr, this message translates to:
  /// **'Toplam çözüm geçmişi'**
  String get totalSolutionHistory;

  /// No description provided for @solutionHistoryRefreshing.
  ///
  /// In tr, this message translates to:
  /// **'Çözüm geçmişi yenileniyor...'**
  String get solutionHistoryRefreshing;

  /// No description provided for @loadedHistoryRecords.
  ///
  /// In tr, this message translates to:
  /// **'Yüklenen geçmiş kayıtları'**
  String get loadedHistoryRecords;

  /// No description provided for @nextRecordsLoading.
  ///
  /// In tr, this message translates to:
  /// **'Sonraki kayıtlar yükleniyor...'**
  String get nextRecordsLoading;

  /// No description provided for @nextPageLoadFailed.
  ///
  /// In tr, this message translates to:
  /// **'Sonraki sayfa yüklenemedi'**
  String get nextPageLoadFailed;

  /// No description provided for @solutionHistoryRefreshFailed.
  ///
  /// In tr, this message translates to:
  /// **'Çözüm geçmişi güncellenemedi'**
  String get solutionHistoryRefreshFailed;

  /// No description provided for @loadMore.
  ///
  /// In tr, this message translates to:
  /// **'Daha Fazla Yükle'**
  String get loadMore;

  /// No description provided for @allHistoryDisplayed.
  ///
  /// In tr, this message translates to:
  /// **'Tüm çözüm geçmişi gösteriliyor.'**
  String get allHistoryDisplayed;

  /// No description provided for @solutionHistoryLoading.
  ///
  /// In tr, this message translates to:
  /// **'Çözüm geçmişi yükleniyor...'**
  String get solutionHistoryLoading;

  /// No description provided for @solutionHistoryLoadFailed.
  ///
  /// In tr, this message translates to:
  /// **'Çözüm geçmişi alınamadı'**
  String get solutionHistoryLoadFailed;

  /// No description provided for @noSolutionHistoryYet.
  ///
  /// In tr, this message translates to:
  /// **'Henüz çözüm geçmişi yok'**
  String get noSolutionHistoryYet;

  /// No description provided for @solutionHistoryEmptyDescription.
  ///
  /// In tr, this message translates to:
  /// **'Bulmacaları çözdükçe kayıtların burada görünecek.'**
  String get solutionHistoryEmptyDescription;

  /// No description provided for @solutionHistoryNotLoaded.
  ///
  /// In tr, this message translates to:
  /// **'Çözüm geçmişi henüz yüklenmedi'**
  String get solutionHistoryNotLoaded;

  /// No description provided for @loadHistoryDescription.
  ///
  /// In tr, this message translates to:
  /// **'Kayıtlarını görmek için geçmişi yükle.'**
  String get loadHistoryDescription;

  /// No description provided for @score.
  ///
  /// In tr, this message translates to:
  /// **'Puan'**
  String get score;

  /// No description provided for @earnedXp.
  ///
  /// In tr, this message translates to:
  /// **'Kazanılan XP'**
  String get earnedXp;

  /// No description provided for @hintAvailable.
  ///
  /// In tr, this message translates to:
  /// **'İpucu: Var'**
  String get hintAvailable;

  /// No description provided for @hintUnavailable.
  ///
  /// In tr, this message translates to:
  /// **'İpucu: Yok'**
  String get hintUnavailable;

  /// No description provided for @puzzleThemes.
  ///
  /// In tr, this message translates to:
  /// **'Bulmaca temaları'**
  String get puzzleThemes;

  /// No description provided for @watchSolutionAgain.
  ///
  /// In tr, this message translates to:
  /// **'Çözümü tekrar izle'**
  String get watchSolutionAgain;

  /// No description provided for @totalSolutionRecords.
  ///
  /// In tr, this message translates to:
  /// **'Toplam {count} çözüm kaydı'**
  String totalSolutionRecords(String count);

  /// No description provided for @displayedHistoryRecords.
  ///
  /// In tr, this message translates to:
  /// **'{loaded} / {total} kayıt gösteriliyor'**
  String displayedHistoryRecords(String loaded, String total);

  /// No description provided for @historyPageLoadFailed.
  ///
  /// In tr, this message translates to:
  /// **'{page}. sayfa yüklenemedi'**
  String historyPageLoadFailed(int page);

  /// No description provided for @difficultyValue.
  ///
  /// In tr, this message translates to:
  /// **'Zorluk: {difficulty}'**
  String difficultyValue(String difficulty);

  /// No description provided for @puzzleRatingValue.
  ///
  /// In tr, this message translates to:
  /// **'Bulmaca reytingi: {rating}'**
  String puzzleRatingValue(int rating);

  /// No description provided for @solutionDurationValue.
  ///
  /// In tr, this message translates to:
  /// **'Çözüm süresi: {duration}'**
  String solutionDurationValue(String duration);

  /// No description provided for @wrongMoveCount.
  ///
  /// In tr, this message translates to:
  /// **'{count} hata'**
  String wrongMoveCount(int count);

  /// No description provided for @watchSolution.
  ///
  /// In tr, this message translates to:
  /// **'Çözümü İzle'**
  String get watchSolution;

  /// No description provided for @flipBoard.
  ///
  /// In tr, this message translates to:
  /// **'Tahtayı çevir'**
  String get flipBoard;

  /// No description provided for @puzzleSolution.
  ///
  /// In tr, this message translates to:
  /// **'Bulmaca çözümü'**
  String get puzzleSolution;

  /// No description provided for @whiteSide.
  ///
  /// In tr, this message translates to:
  /// **'Beyaz'**
  String get whiteSide;

  /// No description provided for @blackSide.
  ///
  /// In tr, this message translates to:
  /// **'Siyah'**
  String get blackSide;

  /// No description provided for @solvedWithWhite.
  ///
  /// In tr, this message translates to:
  /// **'Beyaz ile çözüm'**
  String get solvedWithWhite;

  /// No description provided for @solvedWithBlack.
  ///
  /// In tr, this message translates to:
  /// **'Siyah ile çözüm'**
  String get solvedWithBlack;

  /// No description provided for @solverSide.
  ///
  /// In tr, this message translates to:
  /// **'Çözen taraf'**
  String get solverSide;

  /// No description provided for @initialPosition.
  ///
  /// In tr, this message translates to:
  /// **'Başlangıç konumu'**
  String get initialPosition;

  /// No description provided for @finalPosition.
  ///
  /// In tr, this message translates to:
  /// **'Son konum'**
  String get finalPosition;

  /// No description provided for @checkmate.
  ///
  /// In tr, this message translates to:
  /// **'Şah mat'**
  String get checkmate;

  /// No description provided for @solutionCompleted.
  ///
  /// In tr, this message translates to:
  /// **'Çözüm tamamlandı'**
  String get solutionCompleted;

  /// No description provided for @previousMove.
  ///
  /// In tr, this message translates to:
  /// **'Önceki hamle'**
  String get previousMove;

  /// No description provided for @nextMove.
  ///
  /// In tr, this message translates to:
  /// **'Sonraki hamle'**
  String get nextMove;

  /// No description provided for @pausePlayback.
  ///
  /// In tr, this message translates to:
  /// **'Duraklat'**
  String get pausePlayback;

  /// No description provided for @replayPlayback.
  ///
  /// In tr, this message translates to:
  /// **'Yeniden oynat'**
  String get replayPlayback;

  /// No description provided for @playPlayback.
  ///
  /// In tr, this message translates to:
  /// **'Oynat'**
  String get playPlayback;

  /// No description provided for @playbackSpeed.
  ///
  /// In tr, this message translates to:
  /// **'Oynatma hızı'**
  String get playbackSpeed;

  /// No description provided for @moveList.
  ///
  /// In tr, this message translates to:
  /// **'Hamle listesi'**
  String get moveList;

  /// No description provided for @moveNumberHeader.
  ///
  /// In tr, this message translates to:
  /// **'No'**
  String get moveNumberHeader;

  /// No description provided for @watchLoginRequired.
  ///
  /// In tr, this message translates to:
  /// **'Çözümü izlemek için giriş yapmalısınız.'**
  String get watchLoginRequired;

  /// No description provided for @watchLoadCancelled.
  ///
  /// In tr, this message translates to:
  /// **'Çözüm yükleme işlemi iptal edildi.'**
  String get watchLoadCancelled;

  /// No description provided for @watchLoadFailed.
  ///
  /// In tr, this message translates to:
  /// **'Çözüm yüklenemedi'**
  String get watchLoadFailed;

  /// No description provided for @watchInvalidPuzzle.
  ///
  /// In tr, this message translates to:
  /// **'Bulmaca konumu veya hamle dizisi geçersiz.'**
  String get watchInvalidPuzzle;

  /// No description provided for @watchPositionFailed.
  ///
  /// In tr, this message translates to:
  /// **'Bulmaca konumu gösterilemedi.'**
  String get watchPositionFailed;

  /// No description provided for @watchDataNotFound.
  ///
  /// In tr, this message translates to:
  /// **'Çözüm bilgileri bulunamadı.'**
  String get watchDataNotFound;

  /// No description provided for @watchPreparing.
  ///
  /// In tr, this message translates to:
  /// **'Bulmaca çözümü hazırlanıyor...'**
  String get watchPreparing;

  /// No description provided for @watchSolutionNotFound.
  ///
  /// In tr, this message translates to:
  /// **'Çözüm bulunamadı'**
  String get watchSolutionNotFound;

  /// No description provided for @watchSessionChanged.
  ///
  /// In tr, this message translates to:
  /// **'Oturum değişti'**
  String get watchSessionChanged;

  /// No description provided for @watchSessionChangedDescription.
  ///
  /// In tr, this message translates to:
  /// **'Oturumunuz değişti. Çözüm geçmişini yeniden açın.'**
  String get watchSessionChangedDescription;

  /// No description provided for @watchInformationNote.
  ///
  /// In tr, this message translates to:
  /// **'Bu ekran bulmacanın doğru çözüm dizisini gösterir. Oynatma işlemi puanınızı, XP miktarınızı veya çözüm geçmişinizi değiştirmez.'**
  String get watchInformationNote;

  /// No description provided for @lastMoveValue.
  ///
  /// In tr, this message translates to:
  /// **'Son hamle: {move}'**
  String lastMoveValue(String move);

  /// No description provided for @moveCount.
  ///
  /// In tr, this message translates to:
  /// **'{count} hamle'**
  String moveCount(int count);

  /// No description provided for @moveProgress.
  ///
  /// In tr, this message translates to:
  /// **'{current} / {total} hamle'**
  String moveProgress(int current, int total);

  /// No description provided for @chessTurn.
  ///
  /// In tr, this message translates to:
  /// **'{side, select, white{Sıra: Beyaz} black{Sıra: Siyah} other{Hamle sırası}}'**
  String chessTurn(String side);

  /// No description provided for @chessSideInCheck.
  ///
  /// In tr, this message translates to:
  /// **'{side, select, white{Beyaz şah altında} black{Siyah şah altında} other{Şah altında}}'**
  String chessSideInCheck(String side);

  /// No description provided for @themeAdvantage.
  ///
  /// In tr, this message translates to:
  /// **'Avantaj'**
  String get themeAdvantage;

  /// No description provided for @themeAnastasiaMate.
  ///
  /// In tr, this message translates to:
  /// **'Anastasia matı'**
  String get themeAnastasiaMate;

  /// No description provided for @themeArabianMate.
  ///
  /// In tr, this message translates to:
  /// **'Arap matı'**
  String get themeArabianMate;

  /// No description provided for @themeAttackingF2F7.
  ///
  /// In tr, this message translates to:
  /// **'f2/f7 saldırısı'**
  String get themeAttackingF2F7;

  /// No description provided for @themeAttraction.
  ///
  /// In tr, this message translates to:
  /// **'Çekme'**
  String get themeAttraction;

  /// No description provided for @themeBackRankMate.
  ///
  /// In tr, this message translates to:
  /// **'Arka sıra matı'**
  String get themeBackRankMate;

  /// No description provided for @themeBishopEndgame.
  ///
  /// In tr, this message translates to:
  /// **'Fil oyun sonu'**
  String get themeBishopEndgame;

  /// No description provided for @themeBodenMate.
  ///
  /// In tr, this message translates to:
  /// **'Boden matı'**
  String get themeBodenMate;

  /// No description provided for @themeCapturingDefender.
  ///
  /// In tr, this message translates to:
  /// **'Savunucuyu alma'**
  String get themeCapturingDefender;

  /// No description provided for @themeCastling.
  ///
  /// In tr, this message translates to:
  /// **'Rok'**
  String get themeCastling;

  /// No description provided for @themeClearance.
  ///
  /// In tr, this message translates to:
  /// **'Hat açma'**
  String get themeClearance;

  /// No description provided for @themeCrushing.
  ///
  /// In tr, this message translates to:
  /// **'Ezici avantaj'**
  String get themeCrushing;

  /// No description provided for @themeDefensiveMove.
  ///
  /// In tr, this message translates to:
  /// **'Savunma hamlesi'**
  String get themeDefensiveMove;

  /// No description provided for @themeDeflection.
  ///
  /// In tr, this message translates to:
  /// **'Saptırma'**
  String get themeDeflection;

  /// No description provided for @themeDiscoveredAttack.
  ///
  /// In tr, this message translates to:
  /// **'Açarak saldırı'**
  String get themeDiscoveredAttack;

  /// No description provided for @themeDoubleBishopMate.
  ///
  /// In tr, this message translates to:
  /// **'Çift fil matı'**
  String get themeDoubleBishopMate;

  /// No description provided for @themeDoubleCheck.
  ///
  /// In tr, this message translates to:
  /// **'Çifte şah'**
  String get themeDoubleCheck;

  /// No description provided for @themeDovetailMate.
  ///
  /// In tr, this message translates to:
  /// **'Kırlangıç kuyruğu matı'**
  String get themeDovetailMate;

  /// No description provided for @themeEnPassant.
  ///
  /// In tr, this message translates to:
  /// **'Geçerken alma'**
  String get themeEnPassant;

  /// No description provided for @themeEndgame.
  ///
  /// In tr, this message translates to:
  /// **'Oyun sonu'**
  String get themeEndgame;

  /// No description provided for @themeEquality.
  ///
  /// In tr, this message translates to:
  /// **'Eşitlik'**
  String get themeEquality;

  /// No description provided for @themeExposedKing.
  ///
  /// In tr, this message translates to:
  /// **'Savunmasız şah'**
  String get themeExposedKing;

  /// No description provided for @themeFork.
  ///
  /// In tr, this message translates to:
  /// **'Çatal'**
  String get themeFork;

  /// No description provided for @themeHangingPiece.
  ///
  /// In tr, this message translates to:
  /// **'Boşta taş'**
  String get themeHangingPiece;

  /// No description provided for @themeHookMate.
  ///
  /// In tr, this message translates to:
  /// **'Kanca matı'**
  String get themeHookMate;

  /// No description provided for @themeInterference.
  ///
  /// In tr, this message translates to:
  /// **'Hat kesme'**
  String get themeInterference;

  /// No description provided for @themeIntermezzo.
  ///
  /// In tr, this message translates to:
  /// **'Ara hamle'**
  String get themeIntermezzo;

  /// No description provided for @themeKingsideAttack.
  ///
  /// In tr, this message translates to:
  /// **'Şah kanadı saldırısı'**
  String get themeKingsideAttack;

  /// No description provided for @themeKnightEndgame.
  ///
  /// In tr, this message translates to:
  /// **'At oyun sonu'**
  String get themeKnightEndgame;

  /// No description provided for @themeLong.
  ///
  /// In tr, this message translates to:
  /// **'Uzun çözüm'**
  String get themeLong;

  /// No description provided for @themeMaster.
  ///
  /// In tr, this message translates to:
  /// **'Usta oyunu'**
  String get themeMaster;

  /// No description provided for @themeMasterVsMaster.
  ///
  /// In tr, this message translates to:
  /// **'Ustalar arası oyun'**
  String get themeMasterVsMaster;

  /// No description provided for @themeMate.
  ///
  /// In tr, this message translates to:
  /// **'Mat'**
  String get themeMate;

  /// No description provided for @themeMateIn1.
  ///
  /// In tr, this message translates to:
  /// **'1 hamlede mat'**
  String get themeMateIn1;

  /// No description provided for @themeMateIn2.
  ///
  /// In tr, this message translates to:
  /// **'2 hamlede mat'**
  String get themeMateIn2;

  /// No description provided for @themeMateIn3.
  ///
  /// In tr, this message translates to:
  /// **'3 hamlede mat'**
  String get themeMateIn3;

  /// No description provided for @themeMateIn4.
  ///
  /// In tr, this message translates to:
  /// **'4 hamlede mat'**
  String get themeMateIn4;

  /// No description provided for @themeMateIn5.
  ///
  /// In tr, this message translates to:
  /// **'5 veya daha fazla hamlede mat'**
  String get themeMateIn5;

  /// No description provided for @themeMiddlegame.
  ///
  /// In tr, this message translates to:
  /// **'Oyun ortası'**
  String get themeMiddlegame;

  /// No description provided for @themeOneMove.
  ///
  /// In tr, this message translates to:
  /// **'Tek hamle'**
  String get themeOneMove;

  /// No description provided for @themeOpening.
  ///
  /// In tr, this message translates to:
  /// **'Açılış'**
  String get themeOpening;

  /// No description provided for @themePawnEndgame.
  ///
  /// In tr, this message translates to:
  /// **'Piyon oyun sonu'**
  String get themePawnEndgame;

  /// No description provided for @themePin.
  ///
  /// In tr, this message translates to:
  /// **'Açmaz'**
  String get themePin;

  /// No description provided for @themePromotion.
  ///
  /// In tr, this message translates to:
  /// **'Terfi'**
  String get themePromotion;

  /// No description provided for @themeQueenEndgame.
  ///
  /// In tr, this message translates to:
  /// **'Vezir oyun sonu'**
  String get themeQueenEndgame;

  /// No description provided for @themeQueenRookEndgame.
  ///
  /// In tr, this message translates to:
  /// **'Vezir ve kale oyun sonu'**
  String get themeQueenRookEndgame;

  /// No description provided for @themeQueensideAttack.
  ///
  /// In tr, this message translates to:
  /// **'Vezir kanadı saldırısı'**
  String get themeQueensideAttack;

  /// No description provided for @themeQuietMove.
  ///
  /// In tr, this message translates to:
  /// **'Sessiz hamle'**
  String get themeQuietMove;

  /// No description provided for @themeRookEndgame.
  ///
  /// In tr, this message translates to:
  /// **'Kale oyun sonu'**
  String get themeRookEndgame;

  /// No description provided for @themeSacrifice.
  ///
  /// In tr, this message translates to:
  /// **'Feda'**
  String get themeSacrifice;

  /// No description provided for @themeShort.
  ///
  /// In tr, this message translates to:
  /// **'Kısa çözüm'**
  String get themeShort;

  /// No description provided for @themeSkewer.
  ///
  /// In tr, this message translates to:
  /// **'Şiş'**
  String get themeSkewer;

  /// No description provided for @themeSmotheredMate.
  ///
  /// In tr, this message translates to:
  /// **'Boğmaca matı'**
  String get themeSmotheredMate;

  /// No description provided for @themeSuperGM.
  ///
  /// In tr, this message translates to:
  /// **'Süper büyükusta oyunu'**
  String get themeSuperGM;

  /// No description provided for @themeTrappedPiece.
  ///
  /// In tr, this message translates to:
  /// **'Sıkışmış taş'**
  String get themeTrappedPiece;

  /// No description provided for @themeUnderPromotion.
  ///
  /// In tr, this message translates to:
  /// **'Eksik terfi'**
  String get themeUnderPromotion;

  /// No description provided for @themeVeryLong.
  ///
  /// In tr, this message translates to:
  /// **'Çok uzun çözüm'**
  String get themeVeryLong;

  /// No description provided for @themeXRayAttack.
  ///
  /// In tr, this message translates to:
  /// **'Röntgen saldırısı'**
  String get themeXRayAttack;

  /// No description provided for @themeZugzwang.
  ///
  /// In tr, this message translates to:
  /// **'Zugzwang'**
  String get themeZugzwang;

  /// No description provided for @apiInvalidCredentials.
  ///
  /// In tr, this message translates to:
  /// **'E-posta veya şifre hatalı.'**
  String get apiInvalidCredentials;

  /// No description provided for @apiAuthenticationRequired.
  ///
  /// In tr, this message translates to:
  /// **'Bu işlem için giriş yapmalısın.'**
  String get apiAuthenticationRequired;

  /// No description provided for @apiSessionExpired.
  ///
  /// In tr, this message translates to:
  /// **'Oturumunun süresi doldu. Lütfen yeniden giriş yap.'**
  String get apiSessionExpired;

  /// No description provided for @apiSessionRefreshFailed.
  ///
  /// In tr, this message translates to:
  /// **'Oturum geçici olarak yenilenemedi. Tekrar dene.'**
  String get apiSessionRefreshFailed;

  /// No description provided for @apiForbidden.
  ///
  /// In tr, this message translates to:
  /// **'Bu işlemi gerçekleştirme yetkin yok.'**
  String get apiForbidden;

  /// No description provided for @apiInvalidUsername.
  ///
  /// In tr, this message translates to:
  /// **'Kullanıcı adı geçersiz.'**
  String get apiInvalidUsername;

  /// No description provided for @apiUsernameAlreadyExists.
  ///
  /// In tr, this message translates to:
  /// **'Bu kullanıcı adı zaten kullanılıyor.'**
  String get apiUsernameAlreadyExists;

  /// No description provided for @apiEmailAlreadyExists.
  ///
  /// In tr, this message translates to:
  /// **'Bu e-posta adresi zaten kullanılıyor.'**
  String get apiEmailAlreadyExists;

  /// No description provided for @apiInvalidCountryCode.
  ///
  /// In tr, this message translates to:
  /// **'Seçilen ülke geçersiz.'**
  String get apiInvalidCountryCode;

  /// No description provided for @apiEmailMismatch.
  ///
  /// In tr, this message translates to:
  /// **'E-posta adresi hesap bilgileriyle eşleşmiyor.'**
  String get apiEmailMismatch;

  /// No description provided for @apiVerificationCodeInvalid.
  ///
  /// In tr, this message translates to:
  /// **'Doğrulama kodu geçersiz veya süresi dolmuş.'**
  String get apiVerificationCodeInvalid;

  /// No description provided for @apiEmailDeliveryFailed.
  ///
  /// In tr, this message translates to:
  /// **'E-posta gönderilemedi. Daha sonra tekrar dene.'**
  String get apiEmailDeliveryFailed;

  /// No description provided for @apiPasswordResetCodeInvalid.
  ///
  /// In tr, this message translates to:
  /// **'Şifre sıfırlama kodu geçersiz veya süresi dolmuş.'**
  String get apiPasswordResetCodeInvalid;

  /// No description provided for @apiGoogleEmailNotVerified.
  ///
  /// In tr, this message translates to:
  /// **'Google hesabındaki e-posta adresi doğrulanmamış.'**
  String get apiGoogleEmailNotVerified;

  /// No description provided for @apiGoogleUnavailable.
  ///
  /// In tr, this message translates to:
  /// **'Google ile giriş geçici olarak kullanılamıyor. Daha sonra tekrar dene.'**
  String get apiGoogleUnavailable;

  /// No description provided for @apiGoogleEmailMismatch.
  ///
  /// In tr, this message translates to:
  /// **'Google hesabının e-posta adresi eşleşmiyor.'**
  String get apiGoogleEmailMismatch;

  /// No description provided for @apiGoogleAlreadyLinked.
  ///
  /// In tr, this message translates to:
  /// **'Google hesabı zaten bir hesaba bağlı.'**
  String get apiGoogleAlreadyLinked;

  /// No description provided for @apiInvalidGoogleToken.
  ///
  /// In tr, this message translates to:
  /// **'Google doğrulaması başarısız. Tekrar dene.'**
  String get apiInvalidGoogleToken;

  /// No description provided for @apiGoogleAccountMismatch.
  ///
  /// In tr, this message translates to:
  /// **'Seçilen Google hesabı eşleşmiyor.'**
  String get apiGoogleAccountMismatch;

  /// No description provided for @apiPuzzleSessionRequired.
  ///
  /// In tr, this message translates to:
  /// **'Geçerli bir bulmaca oturumu gerekli.'**
  String get apiPuzzleSessionRequired;

  /// No description provided for @apiPuzzleSessionNotFound.
  ///
  /// In tr, this message translates to:
  /// **'Bulmaca oturumu bulunamadı.'**
  String get apiPuzzleSessionNotFound;

  /// No description provided for @apiPuzzleSessionNotCompleted.
  ///
  /// In tr, this message translates to:
  /// **'Bulmaca oturumu henüz tamamlanmadı.'**
  String get apiPuzzleSessionNotCompleted;

  /// No description provided for @apiInvalidMove.
  ///
  /// In tr, this message translates to:
  /// **'Geçersiz hamle.'**
  String get apiInvalidMove;

  /// No description provided for @apiInvalidMoveIndex.
  ///
  /// In tr, this message translates to:
  /// **'Hamle sırası geçersiz.'**
  String get apiInvalidMoveIndex;

  /// No description provided for @apiInvalidClientIdentity.
  ///
  /// In tr, this message translates to:
  /// **'Cihaz kimliği doğrulanamadı. Tekrar dene.'**
  String get apiInvalidClientIdentity;

  /// No description provided for @apiInvalidPuzzleMoves.
  ///
  /// In tr, this message translates to:
  /// **'Bulmacanın hamle dizisi geçersiz.'**
  String get apiInvalidPuzzleMoves;

  /// No description provided for @apiBonusNotFound.
  ///
  /// In tr, this message translates to:
  /// **'Bonus bulmaca bulunamadı.'**
  String get apiBonusNotFound;

  /// No description provided for @apiBonusAlreadySolved.
  ///
  /// In tr, this message translates to:
  /// **'Bonus bulmaca zaten çözüldü.'**
  String get apiBonusAlreadySolved;

  /// No description provided for @apiBonusNotStarted.
  ///
  /// In tr, this message translates to:
  /// **'Bonus bulmaca henüz başlatılmadı.'**
  String get apiBonusNotStarted;

  /// No description provided for @apiBonusNotSolved.
  ///
  /// In tr, this message translates to:
  /// **'Bonus bulmaca henüz çözülmedi.'**
  String get apiBonusNotSolved;

  /// No description provided for @apiBonusAttemptNotFound.
  ///
  /// In tr, this message translates to:
  /// **'Bonus denemesi bulunamadı.'**
  String get apiBonusAttemptNotFound;

  /// No description provided for @apiInvalidLeaderboardPeriod.
  ///
  /// In tr, this message translates to:
  /// **'Seçilen sıralama dönemi geçersiz.'**
  String get apiInvalidLeaderboardPeriod;

  /// No description provided for @apiLeaderboardRangeTooLarge.
  ///
  /// In tr, this message translates to:
  /// **'Seçilen tarih aralığı çok geniş.'**
  String get apiLeaderboardRangeTooLarge;

  /// No description provided for @apiResourceNotFound.
  ///
  /// In tr, this message translates to:
  /// **'İstenen bilgi bulunamadı.'**
  String get apiResourceNotFound;

  /// No description provided for @apiInternalServerError.
  ///
  /// In tr, this message translates to:
  /// **'Sunucuda bir hata oluştu. Daha sonra tekrar dene.'**
  String get apiInternalServerError;

  /// No description provided for @apiRateLimitExceeded.
  ///
  /// In tr, this message translates to:
  /// **'Çok fazla istek gönderdin. Bir süre sonra tekrar dene.'**
  String get apiRateLimitExceeded;

  /// No description provided for @apiTimeout.
  ///
  /// In tr, this message translates to:
  /// **'İşlem zaman aşımına uğradı. Tekrar dene.'**
  String get apiTimeout;

  /// No description provided for @apiInvalidResponse.
  ///
  /// In tr, this message translates to:
  /// **'Sunucudan geçersiz bir yanıt alındı. Tekrar dene.'**
  String get apiInvalidResponse;

  /// No description provided for @apiRequestCancelled.
  ///
  /// In tr, this message translates to:
  /// **'İşlem iptal edildi.'**
  String get apiRequestCancelled;

  /// No description provided for @apiAuthenticationFailed.
  ///
  /// In tr, this message translates to:
  /// **'Oturum doğrulanamadı. Tekrar dene.'**
  String get apiAuthenticationFailed;

  /// No description provided for @accountSecurity.
  ///
  /// In tr, this message translates to:
  /// **'Hesap ve güvenlik'**
  String get accountSecurity;

  /// No description provided for @accountManagement.
  ///
  /// In tr, this message translates to:
  /// **'Hesap yönetimi'**
  String get accountManagement;

  /// No description provided for @accountDeletionCodeDescription.
  ///
  /// In tr, this message translates to:
  /// **'Hesabını silmek için kayıtlı e-posta adresine gönderilen 6 haneli doğrulama kodunu gir.'**
  String get accountDeletionCodeDescription;

  /// No description provided for @accountDeletionSendCode.
  ///
  /// In tr, this message translates to:
  /// **'Doğrulama Kodu Gönder'**
  String get accountDeletionSendCode;

  /// No description provided for @accountDeletionResendCode.
  ///
  /// In tr, this message translates to:
  /// **'Tekrar Kod Gönder'**
  String get accountDeletionResendCode;

  /// No description provided for @accountDeletionCodeSent.
  ///
  /// In tr, this message translates to:
  /// **'Doğrulama kodu e-posta adresine gönderildi.'**
  String get accountDeletionCodeSent;

  /// No description provided for @accountDeletionCodeLabel.
  ///
  /// In tr, this message translates to:
  /// **'Doğrulama Kodu'**
  String get accountDeletionCodeLabel;

  /// No description provided for @accountDeletionCodeValidity.
  ///
  /// In tr, this message translates to:
  /// **'Doğrulama kodu 5 dakika geçerlidir.'**
  String get accountDeletionCodeValidity;

  /// No description provided for @accountDeletionCodeRequired.
  ///
  /// In tr, this message translates to:
  /// **'6 haneli doğrulama kodunu gir.'**
  String get accountDeletionCodeRequired;

  /// No description provided for @accountDeletionCodeInvalid.
  ///
  /// In tr, this message translates to:
  /// **'Doğrulama kodu hatalı veya süresi dolmuş.'**
  String get accountDeletionCodeInvalid;

  /// No description provided for @accountDeletionCodeCooldown.
  ///
  /// In tr, this message translates to:
  /// **'Yeni kod istemek için 60 saniye beklemelisin.'**
  String get accountDeletionCodeCooldown;

  /// No description provided for @accountDeletionCodeAttemptLimit.
  ///
  /// In tr, this message translates to:
  /// **'Çok fazla hatalı deneme yaptın. Kodun süresi dolduktan sonra tekrar dene.'**
  String get accountDeletionCodeAttemptLimit;

  /// No description provided for @accountDeletionEmailVerificationRequired.
  ///
  /// In tr, this message translates to:
  /// **'Hesabını silmeden önce e-posta adresini doğrulamalısın.'**
  String get accountDeletionEmailVerificationRequired;

  /// No description provided for @accountDeletionNotAllowed.
  ///
  /// In tr, this message translates to:
  /// **'Bu hesap için doğrulama koduyla silme işlemi kullanılamıyor.'**
  String get accountDeletionNotAllowed;

  /// No description provided for @accountDeletionSendingCode.
  ///
  /// In tr, this message translates to:
  /// **'Kod gönderiliyor...'**
  String get accountDeletionSendingCode;

  /// No description provided for @accountDeletionDeleting.
  ///
  /// In tr, this message translates to:
  /// **'Hesap siliniyor...'**
  String get accountDeletionDeleting;

  /// No description provided for @accountDeletionPasswordLocked.
  ///
  /// In tr, this message translates to:
  /// **'Çok fazla hatalı şifre girdiniz. Hesap silme işlemi 30 dakika süreyle kilitlendi. Lütfen daha sonra tekrar deneyin.'**
  String get accountDeletionPasswordLocked;

  /// No description provided for @scoreDepleted.
  ///
  /// In tr, this message translates to:
  /// **'Puanın tükendi!'**
  String get scoreDepleted;

  /// No description provided for @scoreDepletedDescription.
  ///
  /// In tr, this message translates to:
  /// **'Puanın sıfıra ulaştığı için bu oturum sona erdi.'**
  String get scoreDepletedDescription;

  /// No description provided for @changeEmail.
  ///
  /// In tr, this message translates to:
  /// **'E-posta değiştir'**
  String get changeEmail;

  /// No description provided for @emailChangeSuccess.
  ///
  /// In tr, this message translates to:
  /// **'E-posta adresiniz değiştirildi. Lütfen tekrar giriş yapın.'**
  String get emailChangeSuccess;

  /// No description provided for @emailVerificationSuccess.
  ///
  /// In tr, this message translates to:
  /// **'E-posta adresiniz doğrulandı. Artık giriş yapabilirsiniz.'**
  String get emailVerificationSuccess;

  /// No description provided for @invalidEmailChangeInput.
  ///
  /// In tr, this message translates to:
  /// **'Geçerli bir e-posta adresi ve mevcut parolanızı girin.'**
  String get invalidEmailChangeInput;

  /// No description provided for @mandatoryEmailVerification.
  ///
  /// In tr, this message translates to:
  /// **'Kaydınızı tamamlamak için e-posta adresinizi doğrulayın.'**
  String get mandatoryEmailVerification;

  /// No description provided for @newEmail.
  ///
  /// In tr, this message translates to:
  /// **'Yeni e-posta adresi'**
  String get newEmail;

  /// No description provided for @apiEmailAlreadyVerified.
  ///
  /// In tr, this message translates to:
  /// **'Bu e-posta adresi zaten doğrulanmış.'**
  String get apiEmailAlreadyVerified;

  /// No description provided for @apiEmailChangeRequestNotFound.
  ///
  /// In tr, this message translates to:
  /// **'Bekleyen bir e-posta değiştirme isteği bulunamadı.'**
  String get apiEmailChangeRequestNotFound;

  /// No description provided for @apiEmailChangeSendLimitExceeded.
  ///
  /// In tr, this message translates to:
  /// **'E-posta değiştirme kodu gönderim sınırına ulaşıldı.'**
  String get apiEmailChangeSendLimitExceeded;

  /// No description provided for @apiEmailUnchanged.
  ///
  /// In tr, this message translates to:
  /// **'Yeni e-posta adresi mevcut adresinizden farklı olmalıdır.'**
  String get apiEmailUnchanged;

  /// No description provided for @apiEmailVerificationAttemptsExceeded.
  ///
  /// In tr, this message translates to:
  /// **'Çok fazla hatalı doğrulama denemesi yapıldı. Yeni kod isteyin.'**
  String get apiEmailVerificationAttemptsExceeded;

  /// No description provided for @apiEmailVerificationCodeExpired.
  ///
  /// In tr, this message translates to:
  /// **'Doğrulama kodunun süresi doldu.'**
  String get apiEmailVerificationCodeExpired;

  /// No description provided for @apiEmailVerificationResendCooldown.
  ///
  /// In tr, this message translates to:
  /// **'Yeni kod istemeden önce en az 60 saniye bekleyin.'**
  String get apiEmailVerificationResendCooldown;

  /// No description provided for @apiEmailVerificationResendLimit.
  ///
  /// In tr, this message translates to:
  /// **'Doğrulama kodu tekrar gönderim sınırına ulaşıldı.'**
  String get apiEmailVerificationResendLimit;

  /// No description provided for @apiEmailVerificationSendLimitExceeded.
  ///
  /// In tr, this message translates to:
  /// **'Doğrulama kodu gönderim sınırına ulaşıldı.'**
  String get apiEmailVerificationSendLimitExceeded;

  /// No description provided for @apiGoogleEmailChangeNotAllowed.
  ///
  /// In tr, this message translates to:
  /// **'Google hesabı bağlı kullanıcılar e-posta adreslerini değiştiremez.'**
  String get apiGoogleEmailChangeNotAllowed;

  /// No description provided for @apiRegistrationEmailRateLimitExceeded.
  ///
  /// In tr, this message translates to:
  /// **'Çok fazla kayıt kodu isteği gönderildi. Lütfen daha sonra tekrar deneyin.'**
  String get apiRegistrationEmailRateLimitExceeded;

  /// No description provided for @apiRegistrationTicketInvalidOrExpired.
  ///
  /// In tr, this message translates to:
  /// **'Kayıt isteğiniz geçersiz veya süresi dolmuş. Yeniden kayıt olun.'**
  String get apiRegistrationTicketInvalidOrExpired;

  /// No description provided for @apiEmailVerificationRequired.
  ///
  /// In tr, this message translates to:
  /// **'Devam etmek için e-posta adresinizi doğrulamanız gerekiyor.'**
  String get apiEmailVerificationRequired;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['de', 'en', 'es', 'fr', 'tr'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'de':
      return AppLocalizationsDe();
    case 'en':
      return AppLocalizationsEn();
    case 'es':
      return AppLocalizationsEs();
    case 'fr':
      return AppLocalizationsFr();
    case 'tr':
      return AppLocalizationsTr();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
