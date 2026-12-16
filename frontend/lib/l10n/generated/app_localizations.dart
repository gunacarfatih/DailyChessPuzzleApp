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

  /// No description provided for @rushTitle.
  ///
  /// In tr, this message translates to:
  /// **'Bulmaca Maratonu'**
  String get rushTitle;

  /// No description provided for @rushDashboard.
  ///
  /// In tr, this message translates to:
  /// **'Maraton Paneli'**
  String get rushDashboard;

  /// No description provided for @rushDescription.
  ///
  /// In tr, this message translates to:
  /// **'Süre dolmadan mümkün olduğunca çok bulmaca çöz.'**
  String get rushDescription;

  /// No description provided for @rushStart.
  ///
  /// In tr, this message translates to:
  /// **'Başla'**
  String get rushStart;

  /// No description provided for @rushMistakes.
  ///
  /// In tr, this message translates to:
  /// **'Hatalar'**
  String get rushMistakes;

  /// No description provided for @rushRemainingMistakes.
  ///
  /// In tr, this message translates to:
  /// **'Kalan hatalar'**
  String get rushRemainingMistakes;

  /// No description provided for @rushSolved.
  ///
  /// In tr, this message translates to:
  /// **'Bulmaca çözüldü!'**
  String get rushSolved;

  /// No description provided for @rushWaitingResult.
  ///
  /// In tr, this message translates to:
  /// **'Sunucu sonucu bekleniyor...'**
  String get rushWaitingResult;

  /// No description provided for @rushRetryMove.
  ///
  /// In tr, this message translates to:
  /// **'Hamleyi tekrar gönder'**
  String get rushRetryMove;

  /// No description provided for @rushRecoverSession.
  ///
  /// In tr, this message translates to:
  /// **'Oturumu kurtar'**
  String get rushRecoverSession;

  /// No description provided for @rushRecoverPrevious.
  ///
  /// In tr, this message translates to:
  /// **'Önceki oturumu kurtar'**
  String get rushRecoverPrevious;

  /// No description provided for @rushTimeExpired.
  ///
  /// In tr, this message translates to:
  /// **'Süre doldu!'**
  String get rushTimeExpired;

  /// No description provided for @rushMistakeLimit.
  ///
  /// In tr, this message translates to:
  /// **'Hata sınırına ulaşıldı'**
  String get rushMistakeLimit;

  /// No description provided for @rushPoolExhausted.
  ///
  /// In tr, this message translates to:
  /// **'Tüm mevcut bulmacalar tamamlandı'**
  String get rushPoolExhausted;

  /// No description provided for @rushLeaveTitle.
  ///
  /// In tr, this message translates to:
  /// **'Oyundan ayrılmak istiyor musunuz?'**
  String get rushLeaveTitle;

  /// No description provided for @rushLeaveBody.
  ///
  /// In tr, this message translates to:
  /// **'Devam eden Puzzle Rush oturumunuz sonlandırılacak ve kazandığınız puan liderlik tablosuna eklenmeyecektir.'**
  String get rushLeaveBody;

  /// No description provided for @rushLeaveContinue.
  ///
  /// In tr, this message translates to:
  /// **'Oyuna devam et'**
  String get rushLeaveContinue;

  /// No description provided for @rushLeaveConfirm.
  ///
  /// In tr, this message translates to:
  /// **'Oyundan ayrıl'**
  String get rushLeaveConfirm;

  /// No description provided for @rushLeaveFailed.
  ///
  /// In tr, this message translates to:
  /// **'Oturum sonlandırılamadı. Lütfen tekrar deneyin.'**
  String get rushLeaveFailed;

  /// No description provided for @rushAbandoned.
  ///
  /// In tr, this message translates to:
  /// **'Oturum terk edildi'**
  String get rushAbandoned;

  /// No description provided for @rushFinalScore.
  ///
  /// In tr, this message translates to:
  /// **'Son puan'**
  String get rushFinalScore;

  /// No description provided for @rushPlayAgain.
  ///
  /// In tr, this message translates to:
  /// **'Tekrar oyna'**
  String get rushPlayAgain;

  /// No description provided for @rushRankings.
  ///
  /// In tr, this message translates to:
  /// **'Sıralamalar'**
  String get rushRankings;

  /// No description provided for @rushHistory.
  ///
  /// In tr, this message translates to:
  /// **'Geçmiş'**
  String get rushHistory;

  /// No description provided for @rushLoadFailed.
  ///
  /// In tr, this message translates to:
  /// **'Maraton verileri yüklenemedi.'**
  String get rushLoadFailed;

  /// No description provided for @rushNoStatistics.
  ///
  /// In tr, this message translates to:
  /// **'İstatistik bulunamadı.'**
  String get rushNoStatistics;

  /// No description provided for @rushGamesPlayed.
  ///
  /// In tr, this message translates to:
  /// **'Oynanan oyunlar'**
  String get rushGamesPlayed;

  /// No description provided for @rushBestScore.
  ///
  /// In tr, this message translates to:
  /// **'En iyi puan'**
  String get rushBestScore;

  /// No description provided for @rushSolvedPuzzles.
  ///
  /// In tr, this message translates to:
  /// **'Çözülen bulmacalar'**
  String get rushSolvedPuzzles;

  /// No description provided for @rushWrongMoves.
  ///
  /// In tr, this message translates to:
  /// **'Yanlış hamleler'**
  String get rushWrongMoves;

  /// No description provided for @rushAverageScore.
  ///
  /// In tr, this message translates to:
  /// **'Ortalama puan'**
  String get rushAverageScore;

  /// No description provided for @rushNoHistory.
  ///
  /// In tr, this message translates to:
  /// **'Tamamlanmış maraton oyunu yok.'**
  String get rushNoHistory;

  /// No description provided for @rushOpenFailed.
  ///
  /// In tr, this message translates to:
  /// **'Bulmaca Maratonu açılamadı.'**
  String get rushOpenFailed;

  /// No description provided for @rushMinutes.
  ///
  /// In tr, this message translates to:
  /// **'{count} dk'**
  String rushMinutes(int count);

  /// No description provided for @rushPageNumber.
  ///
  /// In tr, this message translates to:
  /// **'Sayfa {page}'**
  String rushPageNumber(int page);

  /// No description provided for @rushMistakeValue.
  ///
  /// In tr, this message translates to:
  /// **'Hatalar: {count}'**
  String rushMistakeValue(int count);

  /// No description provided for @rushScoreValue.
  ///
  /// In tr, this message translates to:
  /// **'Puan: {score}'**
  String rushScoreValue(int score);

  /// No description provided for @gameModes.
  ///
  /// In tr, this message translates to:
  /// **'Oyun Modları'**
  String get gameModes;

  /// No description provided for @practiceDescription.
  ///
  /// In tr, this message translates to:
  /// **'Süre sınırı olmadan satranç bulmacaları çöz.'**
  String get practiceDescription;

  /// No description provided for @practiceTitle.
  ///
  /// In tr, this message translates to:
  /// **'Antrenman'**
  String get practiceTitle;

  /// No description provided for @gameModeOpenFailed.
  ///
  /// In tr, this message translates to:
  /// **'Oyun modu açılamadı.'**
  String get gameModeOpenFailed;

  /// No description provided for @practiceStatistics.
  ///
  /// In tr, this message translates to:
  /// **'Antrenman istatistikleri'**
  String get practiceStatistics;

  /// No description provided for @practiceImprove.
  ///
  /// In tr, this message translates to:
  /// **'Satranç becerilerini geliştir'**
  String get practiceImprove;

  /// No description provided for @practiceDifficulty.
  ///
  /// In tr, this message translates to:
  /// **'Zorluk'**
  String get practiceDifficulty;

  /// No description provided for @practiceAny.
  ///
  /// In tr, this message translates to:
  /// **'Fark etmez'**
  String get practiceAny;

  /// No description provided for @practiceBeginner.
  ///
  /// In tr, this message translates to:
  /// **'Başlangıç'**
  String get practiceBeginner;

  /// No description provided for @practiceEasy.
  ///
  /// In tr, this message translates to:
  /// **'Kolay'**
  String get practiceEasy;

  /// No description provided for @practiceIntermediate.
  ///
  /// In tr, this message translates to:
  /// **'Orta'**
  String get practiceIntermediate;

  /// No description provided for @practiceHard.
  ///
  /// In tr, this message translates to:
  /// **'Zor'**
  String get practiceHard;

  /// No description provided for @practiceExpert.
  ///
  /// In tr, this message translates to:
  /// **'Uzman'**
  String get practiceExpert;

  /// No description provided for @practiceMaster.
  ///
  /// In tr, this message translates to:
  /// **'Usta'**
  String get practiceMaster;

  /// No description provided for @practiceStart.
  ///
  /// In tr, this message translates to:
  /// **'Antrenmana başla'**
  String get practiceStart;

  /// No description provided for @practiceSolved.
  ///
  /// In tr, this message translates to:
  /// **'Çözüldü'**
  String get practiceSolved;

  /// No description provided for @practiceMistakes.
  ///
  /// In tr, this message translates to:
  /// **'Hatalar'**
  String get practiceMistakes;

  /// No description provided for @practiceHints.
  ///
  /// In tr, this message translates to:
  /// **'İpuçları'**
  String get practiceHints;

  /// No description provided for @practiceWrongMove.
  ///
  /// In tr, this message translates to:
  /// **'Yanlış hamle'**
  String get practiceWrongMove;

  /// No description provided for @practicePuzzleSolved.
  ///
  /// In tr, this message translates to:
  /// **'Bulmaca çözüldü!'**
  String get practicePuzzleSolved;

  /// No description provided for @practicePuzzleSkipped.
  ///
  /// In tr, this message translates to:
  /// **'Bulmaca atlandı'**
  String get practicePuzzleSkipped;

  /// No description provided for @practiceHint.
  ///
  /// In tr, this message translates to:
  /// **'İpucu'**
  String get practiceHint;

  /// No description provided for @practiceSolution.
  ///
  /// In tr, this message translates to:
  /// **'Çözüm'**
  String get practiceSolution;

  /// No description provided for @practiceSkip.
  ///
  /// In tr, this message translates to:
  /// **'Atla'**
  String get practiceSkip;

  /// No description provided for @practiceShowSolution.
  ///
  /// In tr, this message translates to:
  /// **'Çözümü göster'**
  String get practiceShowSolution;

  /// No description provided for @practiceNextPuzzle.
  ///
  /// In tr, this message translates to:
  /// **'Sonraki bulmaca'**
  String get practiceNextPuzzle;

  /// No description provided for @practiceFinish.
  ///
  /// In tr, this message translates to:
  /// **'Antrenmanı bitir'**
  String get practiceFinish;

  /// No description provided for @practiceCancel.
  ///
  /// In tr, this message translates to:
  /// **'İptal'**
  String get practiceCancel;

  /// No description provided for @practiceConfirm.
  ///
  /// In tr, this message translates to:
  /// **'Onayla'**
  String get practiceConfirm;

  /// No description provided for @practiceSkipQuestion.
  ///
  /// In tr, this message translates to:
  /// **'Bulmaca atlansın mı?'**
  String get practiceSkipQuestion;

  /// No description provided for @practiceSkipMessage.
  ///
  /// In tr, this message translates to:
  /// **'Bu bulmaca atlandı olarak kaydedilecek.'**
  String get practiceSkipMessage;

  /// No description provided for @practiceRevealQuestion.
  ///
  /// In tr, this message translates to:
  /// **'Çözüm gösterilsin mi?'**
  String get practiceRevealQuestion;

  /// No description provided for @practiceRevealMessage.
  ///
  /// In tr, this message translates to:
  /// **'Bu bulmaca çözümü gösterilmiş olarak kaydedilecek.'**
  String get practiceRevealMessage;

  /// No description provided for @practiceFinishQuestion.
  ///
  /// In tr, this message translates to:
  /// **'Antrenman bitirilsin mi?'**
  String get practiceFinishQuestion;

  /// No description provided for @practiceFinishMessage.
  ///
  /// In tr, this message translates to:
  /// **'Mevcut antrenman oturumun sona erecek.'**
  String get practiceFinishMessage;

  /// No description provided for @practiceRequestFailed.
  ///
  /// In tr, this message translates to:
  /// **'İşlem tamamlanamadı.'**
  String get practiceRequestFailed;

  /// No description provided for @practiceRecover.
  ///
  /// In tr, this message translates to:
  /// **'Oturumu kurtar'**
  String get practiceRecover;

  /// No description provided for @practiceChangePreferences.
  ///
  /// In tr, this message translates to:
  /// **'Tercihleri değiştir'**
  String get practiceChangePreferences;

  /// No description provided for @practiceCompleted.
  ///
  /// In tr, this message translates to:
  /// **'Antrenman tamamlandı'**
  String get practiceCompleted;

  /// No description provided for @practiceTotalAttempts.
  ///
  /// In tr, this message translates to:
  /// **'Toplam deneme'**
  String get practiceTotalAttempts;

  /// No description provided for @practicePerfectPuzzles.
  ///
  /// In tr, this message translates to:
  /// **'Kusursuz çözümler'**
  String get practicePerfectPuzzles;

  /// No description provided for @practiceSkippedPuzzles.
  ///
  /// In tr, this message translates to:
  /// **'Atlanan bulmacalar'**
  String get practiceSkippedPuzzles;

  /// No description provided for @practiceRevealedSolutions.
  ///
  /// In tr, this message translates to:
  /// **'Gösterilen çözümler'**
  String get practiceRevealedSolutions;

  /// No description provided for @practiceCorrectMoves.
  ///
  /// In tr, this message translates to:
  /// **'Doğru hamleler'**
  String get practiceCorrectMoves;

  /// No description provided for @practiceAgain.
  ///
  /// In tr, this message translates to:
  /// **'Tekrar antrenman yap'**
  String get practiceAgain;

  /// No description provided for @practiceSignIn.
  ///
  /// In tr, this message translates to:
  /// **'İstatistiklerini görmek için giriş yap.'**
  String get practiceSignIn;

  /// No description provided for @practiceOverview.
  ///
  /// In tr, this message translates to:
  /// **'Genel bakış'**
  String get practiceOverview;

  /// No description provided for @practiceThemes.
  ///
  /// In tr, this message translates to:
  /// **'Temalar'**
  String get practiceThemes;

  /// No description provided for @practiceHistory.
  ///
  /// In tr, this message translates to:
  /// **'Geçmiş'**
  String get practiceHistory;

  /// No description provided for @practiceLoadFailed.
  ///
  /// In tr, this message translates to:
  /// **'Antrenman verileri yüklenemedi.'**
  String get practiceLoadFailed;

  /// No description provided for @practiceNoStats.
  ///
  /// In tr, this message translates to:
  /// **'Henüz istatistik bulunmuyor.'**
  String get practiceNoStats;

  /// No description provided for @practiceSolvedPuzzles.
  ///
  /// In tr, this message translates to:
  /// **'Çözülen bulmacalar'**
  String get practiceSolvedPuzzles;

  /// No description provided for @practiceWrongMoves.
  ///
  /// In tr, this message translates to:
  /// **'Yanlış hamleler'**
  String get practiceWrongMoves;

  /// No description provided for @practiceHintsUsed.
  ///
  /// In tr, this message translates to:
  /// **'Kullanılan ipuçları'**
  String get practiceHintsUsed;

  /// No description provided for @practiceAverageTime.
  ///
  /// In tr, this message translates to:
  /// **'Ortalama çözüm süresi'**
  String get practiceAverageTime;

  /// No description provided for @practiceTotalTime.
  ///
  /// In tr, this message translates to:
  /// **'Toplam antrenman süresi'**
  String get practiceTotalTime;

  /// No description provided for @practiceAccuracy.
  ///
  /// In tr, this message translates to:
  /// **'Doğruluk'**
  String get practiceAccuracy;

  /// No description provided for @practiceSolveRate.
  ///
  /// In tr, this message translates to:
  /// **'Çözüm oranı'**
  String get practiceSolveRate;

  /// No description provided for @practiceNoThemeStats.
  ///
  /// In tr, this message translates to:
  /// **'Tema istatistikleri bulunmuyor.'**
  String get practiceNoThemeStats;

  /// No description provided for @practiceStrongest.
  ///
  /// In tr, this message translates to:
  /// **'Güçlü olduğun temalar'**
  String get practiceStrongest;

  /// No description provided for @practiceWeakest.
  ///
  /// In tr, this message translates to:
  /// **'Geliştirilmesi gereken temalar'**
  String get practiceWeakest;

  /// No description provided for @practiceMorePuzzles.
  ///
  /// In tr, this message translates to:
  /// **'Analizleri açmak için daha fazla bulmaca çöz.'**
  String get practiceMorePuzzles;

  /// No description provided for @practiceMinimumAttempts.
  ///
  /// In tr, this message translates to:
  /// **'Tema başına minimum deneme'**
  String get practiceMinimumAttempts;

  /// No description provided for @practiceAllThemeStats.
  ///
  /// In tr, this message translates to:
  /// **'Tüm tema istatistikleri'**
  String get practiceAllThemeStats;

  /// No description provided for @practiceAttempts.
  ///
  /// In tr, this message translates to:
  /// **'Denemeler'**
  String get practiceAttempts;

  /// No description provided for @practicePerfect.
  ///
  /// In tr, this message translates to:
  /// **'Kusursuz'**
  String get practicePerfect;

  /// No description provided for @practiceAll.
  ///
  /// In tr, this message translates to:
  /// **'Tümü'**
  String get practiceAll;

  /// No description provided for @practiceSkipped.
  ///
  /// In tr, this message translates to:
  /// **'Atlandı'**
  String get practiceSkipped;

  /// No description provided for @practiceRevealed.
  ///
  /// In tr, this message translates to:
  /// **'Çözüm gösterildi'**
  String get practiceRevealed;

  /// No description provided for @practiceNoHistory.
  ///
  /// In tr, this message translates to:
  /// **'Henüz antrenman geçmişi yok.'**
  String get practiceNoHistory;

  /// No description provided for @practicePreviousPage.
  ///
  /// In tr, this message translates to:
  /// **'Önceki sayfa'**
  String get practicePreviousPage;

  /// No description provided for @practiceNextPage.
  ///
  /// In tr, this message translates to:
  /// **'Sonraki sayfa'**
  String get practiceNextPage;

  /// No description provided for @practicePage.
  ///
  /// In tr, this message translates to:
  /// **'Sayfa'**
  String get practicePage;

  /// No description provided for @practiceRating.
  ///
  /// In tr, this message translates to:
  /// **'Zorluk puanı'**
  String get practiceRating;

  /// No description provided for @practicePuzzleThemes.
  ///
  /// In tr, this message translates to:
  /// **'Bulmaca temaları'**
  String get practicePuzzleThemes;

  /// No description provided for @practiceAllThemes.
  ///
  /// In tr, this message translates to:
  /// **'Tüm temalar'**
  String get practiceAllThemes;

  /// No description provided for @practiceClearSelection.
  ///
  /// In tr, this message translates to:
  /// **'Seçimleri temizle'**
  String get practiceClearSelection;

  /// No description provided for @practiceThemesFailed.
  ///
  /// In tr, this message translates to:
  /// **'Bulmaca temaları yüklenemedi.'**
  String get practiceThemesFailed;

  /// No description provided for @practiceSearchThemes.
  ///
  /// In tr, this message translates to:
  /// **'Tema ara'**
  String get practiceSearchThemes;

  /// No description provided for @practiceNoThemes.
  ///
  /// In tr, this message translates to:
  /// **'Tema bulunamadı.'**
  String get practiceNoThemes;

  /// No description provided for @practiceRefresh.
  ///
  /// In tr, this message translates to:
  /// **'Yenile'**
  String get practiceRefresh;

  /// No description provided for @practiceRetry.
  ///
  /// In tr, this message translates to:
  /// **'Tekrar dene'**
  String get practiceRetry;

  /// No description provided for @socialFriends.
  ///
  /// In tr, this message translates to:
  /// **'Arkadaşlar'**
  String get socialFriends;

  /// No description provided for @socialFindFriends.
  ///
  /// In tr, this message translates to:
  /// **'Arkadaş bul'**
  String get socialFindFriends;

  /// No description provided for @socialRequests.
  ///
  /// In tr, this message translates to:
  /// **'İstekler'**
  String get socialRequests;

  /// No description provided for @socialRankings.
  ///
  /// In tr, this message translates to:
  /// **'Sıralama'**
  String get socialRankings;

  /// No description provided for @socialSettings.
  ///
  /// In tr, this message translates to:
  /// **'Sosyal ayarlar'**
  String get socialSettings;

  /// No description provided for @socialBlockedUsers.
  ///
  /// In tr, this message translates to:
  /// **'Engellenen kullanıcılar'**
  String get socialBlockedUsers;

  /// No description provided for @socialPrivacy.
  ///
  /// In tr, this message translates to:
  /// **'Sosyal gizlilik'**
  String get socialPrivacy;

  /// No description provided for @socialSignInRequired.
  ///
  /// In tr, this message translates to:
  /// **'Sosyal özellikleri kullanmak için giriş yapın.'**
  String get socialSignInRequired;

  /// No description provided for @socialSessionChanged.
  ///
  /// In tr, this message translates to:
  /// **'Oturum değişti. Lütfen ekranı yeniden açın.'**
  String get socialSessionChanged;

  /// No description provided for @socialUnblockQuestion.
  ///
  /// In tr, this message translates to:
  /// **'Kullanıcının engeli kaldırılsın mı?'**
  String get socialUnblockQuestion;

  /// No description provided for @socialUnblock.
  ///
  /// In tr, this message translates to:
  /// **'Engeli kaldır'**
  String get socialUnblock;

  /// No description provided for @socialUnblocked.
  ///
  /// In tr, this message translates to:
  /// **'Kullanıcının engeli kaldırıldı.'**
  String get socialUnblocked;

  /// No description provided for @socialUnblockFailed.
  ///
  /// In tr, this message translates to:
  /// **'Kullanıcının engeli kaldırılamadı.'**
  String get socialUnblockFailed;

  /// No description provided for @socialRefresh.
  ///
  /// In tr, this message translates to:
  /// **'Yenile'**
  String get socialRefresh;

  /// No description provided for @socialNoBlockedUsers.
  ///
  /// In tr, this message translates to:
  /// **'Engellenen kullanıcı yok.'**
  String get socialNoBlockedUsers;

  /// No description provided for @socialBlockedLoadFailed.
  ///
  /// In tr, this message translates to:
  /// **'Engellenen kullanıcılar yüklenemedi.'**
  String get socialBlockedLoadFailed;

  /// No description provided for @socialLoadMore.
  ///
  /// In tr, this message translates to:
  /// **'Daha fazla yükle'**
  String get socialLoadMore;

  /// No description provided for @socialBlockedOn.
  ///
  /// In tr, this message translates to:
  /// **'Engellenme tarihi: {date}'**
  String socialBlockedOn(String date);

  /// No description provided for @socialDailyPuzzle.
  ///
  /// In tr, this message translates to:
  /// **'Günlük Bulmaca'**
  String get socialDailyPuzzle;

  /// No description provided for @socialPuzzleRush.
  ///
  /// In tr, this message translates to:
  /// **'Puzzle Rush'**
  String get socialPuzzleRush;

  /// No description provided for @socialThreeMinutes.
  ///
  /// In tr, this message translates to:
  /// **'3 dk'**
  String get socialThreeMinutes;

  /// No description provided for @socialFiveMinutes.
  ///
  /// In tr, this message translates to:
  /// **'5 dk'**
  String get socialFiveMinutes;

  /// No description provided for @socialPeriod.
  ///
  /// In tr, this message translates to:
  /// **'Dönem'**
  String get socialPeriod;

  /// No description provided for @socialDaily.
  ///
  /// In tr, this message translates to:
  /// **'Günlük'**
  String get socialDaily;

  /// No description provided for @socialWeekly.
  ///
  /// In tr, this message translates to:
  /// **'Haftalık'**
  String get socialWeekly;

  /// No description provided for @socialMonthly.
  ///
  /// In tr, this message translates to:
  /// **'Aylık'**
  String get socialMonthly;

  /// No description provided for @socialAllTime.
  ///
  /// In tr, this message translates to:
  /// **'Tüm zamanlar'**
  String get socialAllTime;

  /// No description provided for @socialSolvedCount.
  ///
  /// In tr, this message translates to:
  /// **'{count} çözüldü'**
  String socialSolvedCount(int count);

  /// No description provided for @socialRankingsLoadFailed.
  ///
  /// In tr, this message translates to:
  /// **'Sıralama yüklenemedi.'**
  String get socialRankingsLoadFailed;

  /// No description provided for @socialNoRankings.
  ///
  /// In tr, this message translates to:
  /// **'Sıralama verisi yok.'**
  String get socialNoRankings;

  /// No description provided for @socialNoFriends.
  ///
  /// In tr, this message translates to:
  /// **'Henüz arkadaşın yok.'**
  String get socialNoFriends;

  /// No description provided for @socialFriendsLoadFailed.
  ///
  /// In tr, this message translates to:
  /// **'Arkadaşlar yüklenemedi.'**
  String get socialFriendsLoadFailed;

  /// No description provided for @socialFriendsSince.
  ///
  /// In tr, this message translates to:
  /// **'Arkadaşlık başlangıcı: {date}'**
  String socialFriendsSince(String date);

  /// No description provided for @socialOperationCompleted.
  ///
  /// In tr, this message translates to:
  /// **'İşlem tamamlandı.'**
  String get socialOperationCompleted;

  /// No description provided for @socialOperationFailed.
  ///
  /// In tr, this message translates to:
  /// **'İşlem tamamlanamadı.'**
  String get socialOperationFailed;

  /// No description provided for @socialSentAt.
  ///
  /// In tr, this message translates to:
  /// **'Gönderildi: {date}'**
  String socialSentAt(String date);

  /// No description provided for @socialExpiresAt.
  ///
  /// In tr, this message translates to:
  /// **'Son geçerlilik: {date}'**
  String socialExpiresAt(String date);

  /// No description provided for @socialAccept.
  ///
  /// In tr, this message translates to:
  /// **'Kabul et'**
  String get socialAccept;

  /// No description provided for @socialReject.
  ///
  /// In tr, this message translates to:
  /// **'Reddet'**
  String get socialReject;

  /// No description provided for @socialRejectQuestion.
  ///
  /// In tr, this message translates to:
  /// **'İstek reddedilsin mi?'**
  String get socialRejectQuestion;

  /// No description provided for @socialCancelRequestQuestion.
  ///
  /// In tr, this message translates to:
  /// **'İstek iptal edilsin mi?'**
  String get socialCancelRequestQuestion;

  /// No description provided for @socialCancelRequest.
  ///
  /// In tr, this message translates to:
  /// **'İsteği iptal et'**
  String get socialCancelRequest;

  /// No description provided for @socialIncoming.
  ///
  /// In tr, this message translates to:
  /// **'Gelen'**
  String get socialIncoming;

  /// No description provided for @socialOutgoing.
  ///
  /// In tr, this message translates to:
  /// **'Giden'**
  String get socialOutgoing;

  /// No description provided for @socialRequestsLoadFailed.
  ///
  /// In tr, this message translates to:
  /// **'İstekler yüklenemedi.'**
  String get socialRequestsLoadFailed;

  /// No description provided for @socialNoIncoming.
  ///
  /// In tr, this message translates to:
  /// **'Gelen istek yok.'**
  String get socialNoIncoming;

  /// No description provided for @socialNoOutgoing.
  ///
  /// In tr, this message translates to:
  /// **'Giden istek yok.'**
  String get socialNoOutgoing;

  /// No description provided for @socialSearchUsername.
  ///
  /// In tr, this message translates to:
  /// **'Kullanıcı adı ara'**
  String get socialSearchUsername;

  /// No description provided for @socialClearSearch.
  ///
  /// In tr, this message translates to:
  /// **'Aramayı temizle'**
  String get socialClearSearch;

  /// No description provided for @socialSearchFailed.
  ///
  /// In tr, this message translates to:
  /// **'Kullanıcı araması yapılamadı.'**
  String get socialSearchFailed;

  /// No description provided for @socialSearchPrompt.
  ///
  /// In tr, this message translates to:
  /// **'Bir kullanıcı adı ara.'**
  String get socialSearchPrompt;

  /// No description provided for @socialNoUsers.
  ///
  /// In tr, this message translates to:
  /// **'Kullanıcı bulunamadı.'**
  String get socialNoUsers;

  /// No description provided for @socialEveryone.
  ///
  /// In tr, this message translates to:
  /// **'Herkes'**
  String get socialEveryone;

  /// No description provided for @socialFriendsOnly.
  ///
  /// In tr, this message translates to:
  /// **'Sadece arkadaşlar'**
  String get socialFriendsOnly;

  /// No description provided for @socialNobody.
  ///
  /// In tr, this message translates to:
  /// **'Hiç kimse'**
  String get socialNobody;

  /// No description provided for @socialPrivacySaved.
  ///
  /// In tr, this message translates to:
  /// **'Gizlilik ayarları kaydedildi.'**
  String get socialPrivacySaved;

  /// No description provided for @socialPrivacySaveFailed.
  ///
  /// In tr, this message translates to:
  /// **'Gizlilik ayarları kaydedilemedi.'**
  String get socialPrivacySaveFailed;

  /// No description provided for @socialPrivacyLoadFailed.
  ///
  /// In tr, this message translates to:
  /// **'Gizlilik ayarları yüklenemedi.'**
  String get socialPrivacyLoadFailed;

  /// No description provided for @socialPrivacyDescription.
  ///
  /// In tr, this message translates to:
  /// **'Seninle kimlerin etkileşim kurabileceğini seç.'**
  String get socialPrivacyDescription;

  /// No description provided for @socialFriendRequests.
  ///
  /// In tr, this message translates to:
  /// **'Arkadaşlık istekleri'**
  String get socialFriendRequests;

  /// No description provided for @socialMessages.
  ///
  /// In tr, this message translates to:
  /// **'Mesajlar'**
  String get socialMessages;

  /// No description provided for @socialBattleInvitations.
  ///
  /// In tr, this message translates to:
  /// **'Düello davetleri'**
  String get socialBattleInvitations;

  /// No description provided for @socialOnlineStatus.
  ///
  /// In tr, this message translates to:
  /// **'Çevrim içi durum'**
  String get socialOnlineStatus;

  /// No description provided for @socialLastSeen.
  ///
  /// In tr, this message translates to:
  /// **'Son görülme'**
  String get socialLastSeen;

  /// No description provided for @socialSaveChanges.
  ///
  /// In tr, this message translates to:
  /// **'Değişiklikleri kaydet'**
  String get socialSaveChanges;

  /// No description provided for @socialDiscardChanges.
  ///
  /// In tr, this message translates to:
  /// **'Değişiklikleri iptal et'**
  String get socialDiscardChanges;

  /// No description provided for @socialBlockQuestion.
  ///
  /// In tr, this message translates to:
  /// **'Kullanıcı engellensin mi?'**
  String get socialBlockQuestion;

  /// No description provided for @socialBlockDescription.
  ///
  /// In tr, this message translates to:
  /// **'{username} engellensin mi? Bu kullanıcıyla sosyal etkileşimlerin kısıtlanacak.'**
  String socialBlockDescription(String username);

  /// No description provided for @socialBlock.
  ///
  /// In tr, this message translates to:
  /// **'Engelle'**
  String get socialBlock;

  /// No description provided for @socialReportSubmitted.
  ///
  /// In tr, this message translates to:
  /// **'Şikâyet gönderildi.'**
  String get socialReportSubmitted;

  /// No description provided for @socialNotFriends.
  ///
  /// In tr, this message translates to:
  /// **'Arkadaş değil'**
  String get socialNotFriends;

  /// No description provided for @socialRequestSent.
  ///
  /// In tr, this message translates to:
  /// **'İstek gönderildi'**
  String get socialRequestSent;

  /// No description provided for @socialIncomingRequest.
  ///
  /// In tr, this message translates to:
  /// **'Gelen istek'**
  String get socialIncomingRequest;

  /// No description provided for @socialBlocked.
  ///
  /// In tr, this message translates to:
  /// **'Engellendi'**
  String get socialBlocked;

  /// No description provided for @socialUnavailable.
  ///
  /// In tr, this message translates to:
  /// **'Kullanılamıyor'**
  String get socialUnavailable;

  /// No description provided for @socialOffline.
  ///
  /// In tr, this message translates to:
  /// **'Çevrim dışı'**
  String get socialOffline;

  /// No description provided for @socialOnline.
  ///
  /// In tr, this message translates to:
  /// **'Çevrim içi'**
  String get socialOnline;

  /// No description provided for @socialInGame.
  ///
  /// In tr, this message translates to:
  /// **'Oyunda'**
  String get socialInGame;

  /// No description provided for @socialStatusUnavailable.
  ///
  /// In tr, this message translates to:
  /// **'Durum bilgisi gizli veya kullanılamıyor'**
  String get socialStatusUnavailable;

  /// No description provided for @socialSendFriendRequest.
  ///
  /// In tr, this message translates to:
  /// **'Arkadaşlık isteği gönder'**
  String get socialSendFriendRequest;

  /// No description provided for @socialAcceptRequest.
  ///
  /// In tr, this message translates to:
  /// **'İsteği kabul et'**
  String get socialAcceptRequest;

  /// No description provided for @socialRejectRequest.
  ///
  /// In tr, this message translates to:
  /// **'İsteği reddet'**
  String get socialRejectRequest;

  /// No description provided for @socialRemoveFriendQuestion.
  ///
  /// In tr, this message translates to:
  /// **'Arkadaşlıktan çıkarılsın mı?'**
  String get socialRemoveFriendQuestion;

  /// No description provided for @socialRemove.
  ///
  /// In tr, this message translates to:
  /// **'Kaldır'**
  String get socialRemove;

  /// No description provided for @socialRemoveFriend.
  ///
  /// In tr, this message translates to:
  /// **'Arkadaşlıktan çıkar'**
  String get socialRemoveFriend;

  /// No description provided for @socialBlockUser.
  ///
  /// In tr, this message translates to:
  /// **'Kullanıcıyı engelle'**
  String get socialBlockUser;

  /// No description provided for @socialReportUser.
  ///
  /// In tr, this message translates to:
  /// **'Kullanıcıyı şikâyet et'**
  String get socialReportUser;

  /// No description provided for @socialHarassment.
  ///
  /// In tr, this message translates to:
  /// **'Taciz'**
  String get socialHarassment;

  /// No description provided for @socialSpam.
  ///
  /// In tr, this message translates to:
  /// **'Spam'**
  String get socialSpam;

  /// No description provided for @socialInappropriateContent.
  ///
  /// In tr, this message translates to:
  /// **'Uygunsuz içerik'**
  String get socialInappropriateContent;

  /// No description provided for @socialImpersonation.
  ///
  /// In tr, this message translates to:
  /// **'Kimliğe bürünme'**
  String get socialImpersonation;

  /// No description provided for @socialCheating.
  ///
  /// In tr, this message translates to:
  /// **'Hile'**
  String get socialCheating;

  /// No description provided for @socialOther.
  ///
  /// In tr, this message translates to:
  /// **'Diğer'**
  String get socialOther;

  /// No description provided for @socialReportCooldown.
  ///
  /// In tr, this message translates to:
  /// **'Bu kullanıcıyı yakın zamanda şikâyet ettin.'**
  String get socialReportCooldown;

  /// No description provided for @socialReportFailed.
  ///
  /// In tr, this message translates to:
  /// **'Şikâyet gönderilemedi.'**
  String get socialReportFailed;

  /// No description provided for @socialReportReason.
  ///
  /// In tr, this message translates to:
  /// **'Şikâyet nedeni'**
  String get socialReportReason;

  /// No description provided for @socialDescriptionRequired.
  ///
  /// In tr, this message translates to:
  /// **'Açıklama (zorunlu)'**
  String get socialDescriptionRequired;

  /// No description provided for @socialDescriptionOptional.
  ///
  /// In tr, this message translates to:
  /// **'Açıklama (isteğe bağlı)'**
  String get socialDescriptionOptional;

  /// No description provided for @socialProvideDescription.
  ///
  /// In tr, this message translates to:
  /// **'Lütfen bir açıklama gir.'**
  String get socialProvideDescription;

  /// No description provided for @socialDescriptionTooLong.
  ///
  /// In tr, this message translates to:
  /// **'Açıklama çok uzun.'**
  String get socialDescriptionTooLong;

  /// No description provided for @socialSubmitReport.
  ///
  /// In tr, this message translates to:
  /// **'Şikâyeti gönder'**
  String get socialSubmitReport;

  /// No description provided for @messagingOperationFailedRetry.
  ///
  /// In tr, this message translates to:
  /// **'İşlem başarısız. Lütfen tekrar deneyin.'**
  String get messagingOperationFailedRetry;

  /// No description provided for @messagingOperationFailed.
  ///
  /// In tr, this message translates to:
  /// **'İşlem başarısız'**
  String get messagingOperationFailed;

  /// No description provided for @messagingCancel.
  ///
  /// In tr, this message translates to:
  /// **'İptal'**
  String get messagingCancel;

  /// No description provided for @messagingConfirm.
  ///
  /// In tr, this message translates to:
  /// **'Onayla'**
  String get messagingConfirm;

  /// No description provided for @messagingEditMessage.
  ///
  /// In tr, this message translates to:
  /// **'Mesajı düzenle'**
  String get messagingEditMessage;

  /// No description provided for @messagingSave.
  ///
  /// In tr, this message translates to:
  /// **'Kaydet'**
  String get messagingSave;

  /// No description provided for @messagingReportMessage.
  ///
  /// In tr, this message translates to:
  /// **'Mesajı bildir'**
  String get messagingReportMessage;

  /// No description provided for @messagingHarassment.
  ///
  /// In tr, this message translates to:
  /// **'Taciz'**
  String get messagingHarassment;

  /// No description provided for @messagingSpam.
  ///
  /// In tr, this message translates to:
  /// **'Spam'**
  String get messagingSpam;

  /// No description provided for @messagingInappropriateContent.
  ///
  /// In tr, this message translates to:
  /// **'Uygunsuz içerik'**
  String get messagingInappropriateContent;

  /// No description provided for @messagingThreat.
  ///
  /// In tr, this message translates to:
  /// **'Tehdit'**
  String get messagingThreat;

  /// No description provided for @messagingOther.
  ///
  /// In tr, this message translates to:
  /// **'Diğer'**
  String get messagingOther;

  /// No description provided for @messagingDescription.
  ///
  /// In tr, this message translates to:
  /// **'Açıklama'**
  String get messagingDescription;

  /// No description provided for @messagingReport.
  ///
  /// In tr, this message translates to:
  /// **'Bildir'**
  String get messagingReport;

  /// No description provided for @messagingDeleteEveryoneQuestion.
  ///
  /// In tr, this message translates to:
  /// **'Herkes için silinsin mi?'**
  String get messagingDeleteEveryoneQuestion;

  /// No description provided for @messagingDeleteEveryoneDescription.
  ///
  /// In tr, this message translates to:
  /// **'Bu mesaj her iki kullanıcı için silinecek.'**
  String get messagingDeleteEveryoneDescription;

  /// No description provided for @messagingDeleteSelfQuestion.
  ///
  /// In tr, this message translates to:
  /// **'Benim için silinsin mi?'**
  String get messagingDeleteSelfQuestion;

  /// No description provided for @messagingDeleteSelfDescription.
  ///
  /// In tr, this message translates to:
  /// **'Bu mesaj sohbetinizden gizlenecek.'**
  String get messagingDeleteSelfDescription;

  /// No description provided for @messagingReportSubmitted.
  ///
  /// In tr, this message translates to:
  /// **'Bildirim gönderildi'**
  String get messagingReportSubmitted;

  /// No description provided for @messagingClearQuestion.
  ///
  /// In tr, this message translates to:
  /// **'Sohbet temizlensin mi?'**
  String get messagingClearQuestion;

  /// No description provided for @messagingClearDescription.
  ///
  /// In tr, this message translates to:
  /// **'Mevcut mesaj geçmişiniz gizlenecek.'**
  String get messagingClearDescription;

  /// No description provided for @messagingRefresh.
  ///
  /// In tr, this message translates to:
  /// **'Yenile'**
  String get messagingRefresh;

  /// No description provided for @messagingMute.
  ///
  /// In tr, this message translates to:
  /// **'Sessize al'**
  String get messagingMute;

  /// No description provided for @messagingUnmute.
  ///
  /// In tr, this message translates to:
  /// **'Sesi aç'**
  String get messagingUnmute;

  /// No description provided for @messagingClearConversation.
  ///
  /// In tr, this message translates to:
  /// **'Sohbeti temizle'**
  String get messagingClearConversation;

  /// No description provided for @messagingConversationLoadFailed.
  ///
  /// In tr, this message translates to:
  /// **'Sohbet yüklenemedi. Tekrar dene'**
  String get messagingConversationLoadFailed;

  /// No description provided for @messagingApprovalRequired.
  ///
  /// In tr, this message translates to:
  /// **'İlk mesajınız onay gerektirebilir.'**
  String get messagingApprovalRequired;

  /// No description provided for @messagingDiscardQuestion.
  ///
  /// In tr, this message translates to:
  /// **'Bekleyen mesajdan vazgeçilsin mi?'**
  String get messagingDiscardQuestion;

  /// No description provided for @messagingDiscardDescription.
  ///
  /// In tr, this message translates to:
  /// **'Mesajın yeniden gönderilmesi durdurulur. Mesaj sunucuya ulaşmış olabilir.'**
  String get messagingDiscardDescription;

  /// No description provided for @messagingMessagesLoadFailed.
  ///
  /// In tr, this message translates to:
  /// **'Mesajlar yüklenemedi. Tekrar dene'**
  String get messagingMessagesLoadFailed;

  /// No description provided for @messagingLoadOlder.
  ///
  /// In tr, this message translates to:
  /// **'Eski mesajları yükle'**
  String get messagingLoadOlder;

  /// No description provided for @messagingNoMessagesYet.
  ///
  /// In tr, this message translates to:
  /// **'Henüz mesaj yok'**
  String get messagingNoMessagesYet;

  /// No description provided for @messagingRestorePending.
  ///
  /// In tr, this message translates to:
  /// **'Bekleyen mesajları geri yükle'**
  String get messagingRestorePending;

  /// No description provided for @messagingSessionChanged.
  ///
  /// In tr, this message translates to:
  /// **'Oturum değişti'**
  String get messagingSessionChanged;

  /// No description provided for @messagingRequests.
  ///
  /// In tr, this message translates to:
  /// **'Mesaj istekleri'**
  String get messagingRequests;

  /// No description provided for @messagingNoConversations.
  ///
  /// In tr, this message translates to:
  /// **'Henüz sohbet yok'**
  String get messagingNoConversations;

  /// No description provided for @messagingConversation.
  ///
  /// In tr, this message translates to:
  /// **'Sohbet'**
  String get messagingConversation;

  /// No description provided for @messagingLoading.
  ///
  /// In tr, this message translates to:
  /// **'Yükleniyor...'**
  String get messagingLoading;

  /// No description provided for @messagingLoadMore.
  ///
  /// In tr, this message translates to:
  /// **'Daha fazla yükle'**
  String get messagingLoadMore;

  /// No description provided for @messagingIncoming.
  ///
  /// In tr, this message translates to:
  /// **'Gelen'**
  String get messagingIncoming;

  /// No description provided for @messagingOutgoing.
  ///
  /// In tr, this message translates to:
  /// **'Giden'**
  String get messagingOutgoing;

  /// No description provided for @messagingRequestsLoadFailed.
  ///
  /// In tr, this message translates to:
  /// **'İstekler yüklenemedi. Tekrar dene'**
  String get messagingRequestsLoadFailed;

  /// No description provided for @messagingNoRequests.
  ///
  /// In tr, this message translates to:
  /// **'Mesaj isteği yok'**
  String get messagingNoRequests;

  /// No description provided for @messagingAccept.
  ///
  /// In tr, this message translates to:
  /// **'Kabul et'**
  String get messagingAccept;

  /// No description provided for @messagingReject.
  ///
  /// In tr, this message translates to:
  /// **'Reddet'**
  String get messagingReject;

  /// No description provided for @messagingCancelRequest.
  ///
  /// In tr, this message translates to:
  /// **'İsteği iptal et'**
  String get messagingCancelRequest;

  /// No description provided for @messagingUnavailableUser.
  ///
  /// In tr, this message translates to:
  /// **'Kullanıcı mevcut değil'**
  String get messagingUnavailableUser;

  /// No description provided for @messagingNoMessages.
  ///
  /// In tr, this message translates to:
  /// **'Mesaj yok'**
  String get messagingNoMessages;

  /// No description provided for @messagingMessageDeleted.
  ///
  /// In tr, this message translates to:
  /// **'Mesaj silindi'**
  String get messagingMessageDeleted;

  /// No description provided for @messagingSystemMessage.
  ///
  /// In tr, this message translates to:
  /// **'Sistem mesajı'**
  String get messagingSystemMessage;

  /// No description provided for @messagingDeleteEveryone.
  ///
  /// In tr, this message translates to:
  /// **'Herkes için sil'**
  String get messagingDeleteEveryone;

  /// No description provided for @messagingDeleteSelf.
  ///
  /// In tr, this message translates to:
  /// **'Benim için sil'**
  String get messagingDeleteSelf;

  /// No description provided for @messagingEdited.
  ///
  /// In tr, this message translates to:
  /// **'Düzenlendi'**
  String get messagingEdited;

  /// No description provided for @messagingWriteMessage.
  ///
  /// In tr, this message translates to:
  /// **'Bir mesaj yaz'**
  String get messagingWriteMessage;

  /// No description provided for @messagingSend.
  ///
  /// In tr, this message translates to:
  /// **'Gönder'**
  String get messagingSend;

  /// No description provided for @messagingSending.
  ///
  /// In tr, this message translates to:
  /// **'Gönderiliyor...'**
  String get messagingSending;

  /// No description provided for @messagingPendingDelivery.
  ///
  /// In tr, this message translates to:
  /// **'Gönderim bekleniyor'**
  String get messagingPendingDelivery;

  /// No description provided for @messagingRetry.
  ///
  /// In tr, this message translates to:
  /// **'Tekrar dene'**
  String get messagingRetry;

  /// No description provided for @messagingDiscard.
  ///
  /// In tr, this message translates to:
  /// **'Vazgeç'**
  String get messagingDiscard;

  /// No description provided for @messagingTyping.
  ///
  /// In tr, this message translates to:
  /// **'Yazıyor...'**
  String get messagingTyping;

  /// No description provided for @navigationMore.
  ///
  /// In tr, this message translates to:
  /// **'Diğer'**
  String get navigationMore;

  /// No description provided for @battleTitle.
  ///
  /// In tr, this message translates to:
  /// **'Battle'**
  String get battleTitle;

  /// No description provided for @battleWhiteToMove.
  ///
  /// In tr, this message translates to:
  /// **'Beyazın hamlesi'**
  String get battleWhiteToMove;

  /// No description provided for @battleBlackToMove.
  ///
  /// In tr, this message translates to:
  /// **'Siyahın hamlesi'**
  String get battleBlackToMove;

  /// No description provided for @battleStatistics.
  ///
  /// In tr, this message translates to:
  /// **'Battle istatistikleri'**
  String get battleStatistics;

  /// No description provided for @battleChallenge.
  ///
  /// In tr, this message translates to:
  /// **'Rakibine meydan oku'**
  String get battleChallenge;

  /// No description provided for @battleChallengeDescription.
  ///
  /// In tr, this message translates to:
  /// **'Süre bitmeden rakibinden daha yüksek puan topla.'**
  String get battleChallengeDescription;

  /// No description provided for @battleThreeMinutes.
  ///
  /// In tr, this message translates to:
  /// **'3 dakika'**
  String get battleThreeMinutes;

  /// No description provided for @battleFiveMinutes.
  ///
  /// In tr, this message translates to:
  /// **'5 dakika'**
  String get battleFiveMinutes;

  /// No description provided for @battleFindOpponent.
  ///
  /// In tr, this message translates to:
  /// **'Rakip bul'**
  String get battleFindOpponent;

  /// No description provided for @battleInvitations.
  ///
  /// In tr, this message translates to:
  /// **'Battle davetleri'**
  String get battleInvitations;

  /// No description provided for @battleRankedGames.
  ///
  /// In tr, this message translates to:
  /// **'Dereceli maçlar'**
  String get battleRankedGames;

  /// No description provided for @battleRankedSection.
  ///
  /// In tr, this message translates to:
  /// **'Dereceli karşılaşmalar'**
  String get battleRankedSection;

  /// No description provided for @battleWins.
  ///
  /// In tr, this message translates to:
  /// **'Galibiyet'**
  String get battleWins;

  /// No description provided for @battleLosses.
  ///
  /// In tr, this message translates to:
  /// **'Mağlubiyet'**
  String get battleLosses;

  /// No description provided for @battleDraws.
  ///
  /// In tr, this message translates to:
  /// **'Beraberlik'**
  String get battleDraws;

  /// No description provided for @battleFriendlyGames.
  ///
  /// In tr, this message translates to:
  /// **'Arkadaş maçları'**
  String get battleFriendlyGames;

  /// No description provided for @battleRankedFriendlyGames.
  ///
  /// In tr, this message translates to:
  /// **'Dereceli arkadaş maçları'**
  String get battleRankedFriendlyGames;

  /// No description provided for @battleWinStreak.
  ///
  /// In tr, this message translates to:
  /// **'Galibiyet serisi'**
  String get battleWinStreak;

  /// No description provided for @battleBestStreak.
  ///
  /// In tr, this message translates to:
  /// **'En iyi seri'**
  String get battleBestStreak;

  /// No description provided for @battleStreaksSection.
  ///
  /// In tr, this message translates to:
  /// **'Seriler ve arkadaş maçları'**
  String get battleStreaksSection;

  /// No description provided for @battlePuzzlePerformance.
  ///
  /// In tr, this message translates to:
  /// **'Bulmaca performansı'**
  String get battlePuzzlePerformance;

  /// No description provided for @battleSolvedPuzzles.
  ///
  /// In tr, this message translates to:
  /// **'Çözülen bulmaca'**
  String get battleSolvedPuzzles;

  /// No description provided for @battleSkippedPuzzles.
  ///
  /// In tr, this message translates to:
  /// **'Atlanan bulmaca'**
  String get battleSkippedPuzzles;

  /// No description provided for @battleWrongMoves.
  ///
  /// In tr, this message translates to:
  /// **'Yanlış hamle'**
  String get battleWrongMoves;

  /// No description provided for @battleCorrectMoves.
  ///
  /// In tr, this message translates to:
  /// **'Doğru hamle'**
  String get battleCorrectMoves;

  /// No description provided for @battleHistory.
  ///
  /// In tr, this message translates to:
  /// **'Karşılaşma geçmişi'**
  String get battleHistory;

  /// No description provided for @battleAllMatches.
  ///
  /// In tr, this message translates to:
  /// **'Tüm karşılaşmalar'**
  String get battleAllMatches;

  /// No description provided for @battleClearFilter.
  ///
  /// In tr, this message translates to:
  /// **'Filtreyi temizle'**
  String get battleClearFilter;

  /// No description provided for @battleNoMatches.
  ///
  /// In tr, this message translates to:
  /// **'Karşılaşma bulunamadı.'**
  String get battleNoMatches;

  /// No description provided for @battleLoadMore.
  ///
  /// In tr, this message translates to:
  /// **'Daha fazla göster'**
  String get battleLoadMore;

  /// No description provided for @battleCompleted.
  ///
  /// In tr, this message translates to:
  /// **'Karşılaşma tamamlandı'**
  String get battleCompleted;

  /// No description provided for @battleYou.
  ///
  /// In tr, this message translates to:
  /// **'Sen'**
  String get battleYou;

  /// No description provided for @battleOpponent.
  ///
  /// In tr, this message translates to:
  /// **'Rakip'**
  String get battleOpponent;

  /// No description provided for @battleSolved.
  ///
  /// In tr, this message translates to:
  /// **'Çözülen'**
  String get battleSolved;

  /// No description provided for @battleWrong.
  ///
  /// In tr, this message translates to:
  /// **'Yanlış'**
  String get battleWrong;

  /// No description provided for @battleSkipped.
  ///
  /// In tr, this message translates to:
  /// **'Atlanan'**
  String get battleSkipped;

  /// No description provided for @battlePeakRating.
  ///
  /// In tr, this message translates to:
  /// **'En yüksek Elo'**
  String get battlePeakRating;

  /// No description provided for @battleWinRate.
  ///
  /// In tr, this message translates to:
  /// **'Galibiyet oranı'**
  String get battleWinRate;

  /// No description provided for @battleRatingChange.
  ///
  /// In tr, this message translates to:
  /// **'Elo değişimi'**
  String get battleRatingChange;

  /// No description provided for @battleCurrentRating.
  ///
  /// In tr, this message translates to:
  /// **'Güncel Elo'**
  String get battleCurrentRating;

  /// No description provided for @battleRatingPending.
  ///
  /// In tr, this message translates to:
  /// **'Elo sonucu kesinleşiyor...'**
  String get battleRatingPending;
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
