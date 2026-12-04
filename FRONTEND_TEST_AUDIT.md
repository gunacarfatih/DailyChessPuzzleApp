# Flutter · Oturum regresyonları

| Bileşen | Test dosyası | Eklenen doğrulama | Öncelik |
|---|---|---|---|
| PuzzlePage, PuzzleApiService | test/features/puzzle/puzzle_gameplay_test.dart | Kayıtlı ilk çözümde başlangıçtan önce ve sonra yenileme gizli. Misafir sıfırlamasında yanıt beklenirken düğme kilitli. Hatadan sonra tahta ve tekrar deneme korunur. | P1 |
| PuzzlePage sekme yaşam döngüsü | Aynı dosya | Sekme dönüşünden sonra geciken eski hamle cevabı başlangıç ekranını değiştiremez. Mevcut bonus testine günlük tekrar çözümünde görünen düğmenin bonusta gizlendiği kontrolü eklendi. | P1 |
| ProfileSection | test/features/profile/profile_section_test.dart | Kategorinin kapalı başlaması, açma ve kapama geri çağrıları. | P3 |
| ProfileWatchData | test/features/profile/profile_watch_data_test.dart | Tarih sınırında saat dilimi dönüşümü, hamle ve tema ayrıştırma. | P2 |

İki yeni test dosyası ve bir güncellenen dosyada toplam beş yeni test var. Kontrol edilen gecikmeler Completer ile yönetilir. Test çalıştırılmadı. Sekme testi sayfanın yaşam döngüsü metotlarını çağırır. Tüm navigasyon kabuğunu ve iki fiziksel cihazı birlikte çalıştıran uçtan uca doğrulama yapılmadı.

Güncellenmiş bileşen envanteri aşağıdadır. Genel ve kritik line coverage ölçülmedi. %80 ve %90 hedef değerleridir. Coverage exclusion değiştirilmedi.

## Depo genelinde kaynak ve test envanteri

Başlangıç karşılaştırması 14de950, oturum yönetimi teslimi 8462c63’tür. Aşağıdaki eşleştirme kaynak bildirimlerini, test gövdelerindeki sınıf kullanımlarını, HTTP yollarını ve seçilmiş entegrasyon akışlarını kullanır. Bir bileşenin testte kullanılması bütün dallarının doğrulandığını göstermez. Testler çalıştırılmadı. Satır ve dal kapsamı ölçülmedi.

| Kaynak | Bileşen | Doğrudan test veya entegrasyon akışı | Değerlendirme |
|---|---|---|---|
| [api_constants.dart](frontend/lib/core/constants/api_constants.dart) | ApiConstants | [logout_test.dart](frontend/test/network/logout_test.dart) | Kısmi statik kanıt. Testte kullanılan yollar aşağıdaki senaryo dizininde. |
| [country_catalog.dart](frontend/lib/core/constants/country_catalog.dart) | CountryCatalog | [country_catalog_test.dart](frontend/test/core/constants/country_catalog_test.dart), [country_names_test.dart](frontend/test/core/localization/country_names_test.dart) | Kısmi statik kanıt. Testte kullanılan yollar aşağıdaki senaryo dizininde. |
| [api_error_localizer.dart](frontend/lib/core/localization/api_error_localizer.dart) | ApiErrorLocalizer | [api_client_test.dart](frontend/test/network/api_client_test.dart), [api_error_localizer_test.dart](frontend/test/core/localization/api_error_localizer_test.dart) | Kısmi statik kanıt. Testte kullanılan yollar aşağıdaki senaryo dizininde. |
| [app_formatters.dart](frontend/lib/core/localization/app_formatters.dart) | AppFormatters | [app_formatters_test.dart](frontend/test/core/localization/app_formatters_test.dart) | Kısmi statik kanıt. Testte kullanılan yollar aşağıdaki senaryo dizininde. |
| [chess_theme_localizer.dart](frontend/lib/core/localization/chess_theme_localizer.dart) | ChessThemeLocalizer | [profile_content_test.dart](frontend/test/features/profile/profile_content_test.dart) | Kısmi statik kanıt. Testte kullanılan yollar aşağıdaki senaryo dizininde. |
| [country_names.dart](frontend/lib/core/localization/country_names.dart) | CountryNames | [country_names_test.dart](frontend/test/core/localization/country_names_test.dart) | Kısmi statik kanıt. Testte kullanılan yollar aşağıdaki senaryo dizininde. |
| [api_failure.dart](frontend/lib/core/models/api_failure.dart) | ApiFailureKind | [api_failure_test.dart](frontend/test/core/models/api_failure_test.dart), [api_error_localizer_test.dart](frontend/test/core/localization/api_error_localizer_test.dart) | Kısmi statik kanıt. Testte kullanılan yollar aşağıdaki senaryo dizininde. |
| [api_response.dart](frontend/lib/core/models/api_response.dart) | ApiResponse | [leaderboard_provider_test.dart](frontend/test/features/leaderboard/leaderboard_provider_test.dart), [leaderboard_page_test.dart](frontend/test/features/leaderboard/leaderboard_page_test.dart) | Kısmi statik kanıt. Testte kullanılan yollar aşağıdaki senaryo dizininde. |
| [api_client.dart](frontend/lib/core/network/api_client.dart) | ApiClient | [api_client_test.dart](frontend/test/network/api_client_test.dart), [logout_test.dart](frontend/test/network/logout_test.dart) | Kısmi statik kanıt. Testte kullanılan yollar aşağıdaki senaryo dizininde. |
| [leaderboard_signalr_service.dart](frontend/lib/core/services/leaderboard_signalr_service.dart) | LeaderboardUpdateEvent | [leaderboard_signalr_service_test.dart](frontend/test/core/services/leaderboard_signalr_service_test.dart) | Kısmi statik kanıt. Testte kullanılan yollar aşağıdaki senaryo dizininde. |
| [auth_storage.dart](frontend/lib/core/storage/auth_storage.dart) | AuthStorage | [auth_storage_test.dart](frontend/test/storage/auth_storage_test.dart), [api_client_test.dart](frontend/test/network/api_client_test.dart) | Kısmi statik kanıt. Testte kullanılan yollar aşağıdaki senaryo dizininde. |
| [client_id_storage.dart](frontend/lib/core/storage/client_id_storage.dart) | ClientIdStorage | [preferences_test.dart](frontend/test/storage/preferences_test.dart) | Eklendi: Boş kimliğin yenilenmesi ve yeni instance ile korunması.. |
| [country_preference_storage.dart](frontend/lib/core/storage/country_preference_storage.dart) | CountryPreferenceStorage | [preferences_test.dart](frontend/test/storage/preferences_test.dart) | Kısmi statik kanıt. Testte kullanılan yollar aşağıdaki senaryo dizininde. |
| [language_preference_storage.dart](frontend/lib/core/storage/language_preference_storage.dart) | LanguagePreferenceStorage | [preferences_test.dart](frontend/test/storage/preferences_test.dart) | Kısmi statik kanıt. Testte kullanılan yollar aşağıdaki senaryo dizininde. |
| [app_theme.dart](frontend/lib/core/theme/app_theme.dart) | AppTheme | [profile_section_test.dart](frontend/test/features/profile/profile_section_test.dart) | Kısmi statik kanıt. Testte kullanılan yollar aşağıdaki senaryo dizininde. |
| [country_picker.dart](frontend/lib/core/widgets/country_picker.dart) | CountryPicker | [country_picker_test.dart](frontend/test/core/widgets/country_picker_test.dart) | Eklendi: Boş sonuçtan seçim ekranına dönüş. |
| [language_picker.dart](frontend/lib/core/widgets/language_picker.dart) | LanguagePicker | [language_picker_test.dart](frontend/test/core/widgets/language_picker_test.dart) | Kısmi statik kanıt. Testte kullanılan yollar aşağıdaki senaryo dizininde. |
| [auth_response.dart](frontend/lib/features/auth/models/auth_response.dart) | AuthResponse | [api_client_test.dart](frontend/test/network/api_client_test.dart), [auth_storage_test.dart](frontend/test/storage/auth_storage_test.dart) | Kısmi statik kanıt. Testte kullanılan yollar aşağıdaki senaryo dizininde. |
| [email_verification_page.dart](frontend/lib/features/auth/screens/email_verification_page.dart) | EmailVerificationPage | [account_forms_test.dart](frontend/test/features/auth/account_forms_test.dart) | Eklendi: Hesap sahipliği kaybolduğunda kod gönderiminin engellenmesi. |
| [login_page.dart](frontend/lib/features/auth/screens/login_page.dart) | LoginPage | [login_page_test.dart](frontend/test/features/auth/login_page_test.dart) | Eklendi: Yerelleştirilmiş geçersiz e-posta ve boş parola. |
| [password_reset_page.dart](frontend/lib/features/auth/screens/password_reset_page.dart) | PasswordResetPage | [account_forms_test.dart](frontend/test/features/auth/account_forms_test.dart) | Eklendi: Sunucu onayından önce ve sonra alanlar. |
| [register_page.dart](frontend/lib/features/auth/screens/register_page.dart) | RegisterPage | [account_forms_test.dart](frontend/test/features/auth/account_forms_test.dart) | Eklendi: Zorunlu alan doğrulama. |
| [auth_api_service.dart](frontend/lib/features/auth/services/auth_api_service.dart) | AuthApiService | [logout_test.dart](frontend/test/network/logout_test.dart) | Kısmi statik kanıt. Testte kullanılan yollar aşağıdaki senaryo dizininde. |
| [home_page.dart](frontend/lib/features/home/screens/home_page.dart) | HomePage | [widget_test.dart](frontend/test/widget_test.dart) | Kısmi statik kanıt. Testte kullanılan yollar aşağıdaki senaryo dizininde. |
| [leaderboard_entry.dart](frontend/lib/features/leaderboard/models/leaderboard_entry.dart) | LeaderboardEntry | [leaderboard_provider_test.dart](frontend/test/features/leaderboard/leaderboard_provider_test.dart) | Kısmi statik kanıt. Testte kullanılan yollar aşağıdaki senaryo dizininde. |
| [leaderboard_period.dart](frontend/lib/features/leaderboard/models/leaderboard_period.dart) | LeaderboardPeriod | [leaderboard_provider_test.dart](frontend/test/features/leaderboard/leaderboard_provider_test.dart), [leaderboard_page_test.dart](frontend/test/features/leaderboard/leaderboard_page_test.dart) | Kısmi statik kanıt. Testte kullanılan yollar aşağıdaki senaryo dizininde. |
| [leaderboard_response.dart](frontend/lib/features/leaderboard/models/leaderboard_response.dart) | LeaderboardResponse | [leaderboard_provider_test.dart](frontend/test/features/leaderboard/leaderboard_provider_test.dart), [leaderboard_page_test.dart](frontend/test/features/leaderboard/leaderboard_page_test.dart) | Kısmi statik kanıt. Testte kullanılan yollar aşağıdaki senaryo dizininde. |
| [leaderboard_page.dart](frontend/lib/features/leaderboard/screens/leaderboard_page.dart) | LeaderboardPage | [leaderboard_page_test.dart](frontend/test/features/leaderboard/leaderboard_page_test.dart) | Kısmi statik kanıt. Testte kullanılan yollar aşağıdaki senaryo dizininde. |
| [leaderboard_api_service.dart](frontend/lib/features/leaderboard/services/leaderboard_api_service.dart) | LeaderboardApiService | [service_contract_test.dart](frontend/test/network/service_contract_test.dart), [leaderboard_provider_test.dart](frontend/test/features/leaderboard/leaderboard_provider_test.dart) | Eklendi: Filtrelerin atlanması ve tarih sınırları. |
| [main_navigation_page.dart](frontend/lib/features/navigation/main_navigation_page.dart) | MainNavigationPage | [widget_test.dart](frontend/test/widget_test.dart) | Kısmi statik kanıt. Testte kullanılan yollar aşağıdaki senaryo dizininde. |
| [achievement_localizer.dart](frontend/lib/features/profile/localization/achievement_localizer.dart) | AchievementLocalizer | [profile_content_test.dart](frontend/test/features/profile/profile_content_test.dart) | Kısmi statik kanıt. Testte kullanılan yollar aşağıdaki senaryo dizininde. |
| [profile_achievement.dart](frontend/lib/features/profile/models/profile_achievement.dart) | ProfileAchievement | [profile_content_test.dart](frontend/test/features/profile/profile_content_test.dart) | Kısmi statik kanıt. Testte kullanılan yollar aşağıdaki senaryo dizininde. |
| [profile_history_item.dart](frontend/lib/features/profile/models/profile_history_item.dart) | ProfileHistoryItem | [profile_content_test.dart](frontend/test/features/profile/profile_content_test.dart) | Kısmi statik kanıt. Testte kullanılan yollar aşağıdaki senaryo dizininde. |
| [profile_history_response.dart](frontend/lib/features/profile/models/profile_history_response.dart) | ProfileHistoryResponse | [profile_provider_test.dart](frontend/test/features/profile/profile_provider_test.dart) | Kısmi statik kanıt. Testte kullanılan yollar aşağıdaki senaryo dizininde. |
| [profile_summary.dart](frontend/lib/features/profile/models/profile_summary.dart) | ProfileSummary | [profile_tabs_test.dart](frontend/test/features/profile/profile_tabs_test.dart) | Kısmi statik kanıt. Testte kullanılan yollar aşağıdaki senaryo dizininde. |
| [profile_watch_data.dart](frontend/lib/features/profile/models/profile_watch_data.dart) | ProfileWatchData | [profile_watch_data_test.dart](frontend/test/features/profile/profile_watch_data_test.dart) | Kısmi statik kanıt. Testte kullanılan yollar aşağıdaki senaryo dizininde. |
| [password_management_page.dart](frontend/lib/features/profile/screens/password_management_page.dart) | PasswordManagementPage | [profile_content_test.dart](frontend/test/features/profile/profile_content_test.dart) | Eklendi: Mevcut parola zorunluluğu. |
| [profile_achievements_page.dart](frontend/lib/features/profile/screens/profile_achievements_page.dart) | ProfileAchievementsPage | [profile_tabs_test.dart](frontend/test/features/profile/profile_tabs_test.dart) | Kısmi statik kanıt. Testte kullanılan yollar aşağıdaki senaryo dizininde. |
| [profile_history_page.dart](frontend/lib/features/profile/screens/profile_history_page.dart) | ProfileHistoryPage | [profile_tabs_test.dart](frontend/test/features/profile/profile_tabs_test.dart) | Kısmi statik kanıt. Testte kullanılan yollar aşağıdaki senaryo dizininde. |
| [profile_page.dart](frontend/lib/features/profile/screens/profile_page.dart) | ProfilePage | [profile_tabs_test.dart](frontend/test/features/profile/profile_tabs_test.dart) | Eklendi: Kimlik ve XP başlığı sekme geçişlerinde sabit. |
| [profile_watch_page.dart](frontend/lib/features/profile/screens/profile_watch_page.dart) | ProfileWatchPage | [profile_content_test.dart](frontend/test/features/profile/profile_content_test.dart) | Eklendi: Oturumsuz çözüm izleme engeli. |
| [settings_page.dart](frontend/lib/features/profile/screens/settings_page.dart) | SettingsPage | [settings_page_test.dart](frontend/test/features/profile/settings_page_test.dart) | Kısmi statik kanıt. Testte kullanılan yollar aşağıdaki senaryo dizininde. |
| [profile_api_service.dart](frontend/lib/features/profile/services/profile_api_service.dart) | ProfileApiService | [service_contract_test.dart](frontend/test/network/service_contract_test.dart) | Eklendi: Sayfalama sınırları, HTTP hatası, bozuk başarılı yanıt. |
| [user_stats_api_service.dart](frontend/lib/features/profile/services/user_stats_api_service.dart) | UserStatsApiService | — | Doğrudan davranış testi eşleştirilemedi. Entegrasyon üzerinden çalışan satırlar ölçülmedi. |
| [profile_achievement_card.dart](frontend/lib/features/profile/widgets/profile_achievement_card.dart) | ProfileAchievementCard | [profile_content_test.dart](frontend/test/features/profile/profile_content_test.dart) | Eklendi: Yerel başarım başlığı. |
| [profile_achievement_summary_card.dart](frontend/lib/features/profile/widgets/profile_achievement_summary_card.dart) | ProfileAchievementSummaryCard | — | Doğrudan davranış testi eşleştirilemedi. Entegrasyon üzerinden çalışan satırlar ölçülmedi. |
| [profile_history_card.dart](frontend/lib/features/profile/widgets/profile_history_card.dart) | ProfileHistoryCard | [profile_content_test.dart](frontend/test/features/profile/profile_content_test.dart) | Eklendi: Tema tekilleştirme, yerelleştirme, izleme eylemi. |
| [profile_progress_card.dart](frontend/lib/features/profile/widgets/profile_progress_card.dart) | ProfileProgressCard | [profile_tabs_test.dart](frontend/test/features/profile/profile_tabs_test.dart) | Kısmi statik kanıt. Testte kullanılan yollar aşağıdaki senaryo dizininde. |
| [profile_section.dart](frontend/lib/features/profile/widgets/profile_section.dart) | ProfileSection | [profile_tabs_test.dart](frontend/test/features/profile/profile_tabs_test.dart), [profile_section_test.dart](frontend/test/features/profile/profile_section_test.dart) | Kısmi statik kanıt. Testte kullanılan yollar aşağıdaki senaryo dizininde. |
| [profile_state_widgets.dart](frontend/lib/features/profile/widgets/profile_state_widgets.dart) | ProfileLoadingState | [profile_tabs_test.dart](frontend/test/features/profile/profile_tabs_test.dart) | Kısmi statik kanıt. Testte kullanılan yollar aşağıdaki senaryo dizininde. |
| [profile_statistics_card.dart](frontend/lib/features/profile/widgets/profile_statistics_card.dart) | ProfileStatisticsCard | [profile_tabs_test.dart](frontend/test/features/profile/profile_tabs_test.dart) | Kısmi statik kanıt. Testte kullanılan yollar aşağıdaki senaryo dizininde. |
| [profile_streak_card.dart](frontend/lib/features/profile/widgets/profile_streak_card.dart) | ProfileStreakCard | [profile_tabs_test.dart](frontend/test/features/profile/profile_tabs_test.dart) | Kısmi statik kanıt. Testte kullanılan yollar aşağıdaki senaryo dizininde. |
| [bonus_puzzle.dart](frontend/lib/features/puzzle/models/bonus_puzzle.dart) | BonusPuzzle | [daily_and_bonus_contract_test.dart](frontend/test/features/puzzle/models/daily_and_bonus_contract_test.dart) | Eklendi: PascalCase, hatalı sayısal veriler, zaman dilimi. |
| [puzzle.dart](frontend/lib/features/puzzle/models/puzzle.dart) | Puzzle | [daily_and_bonus_contract_test.dart](frontend/test/features/puzzle/models/daily_and_bonus_contract_test.dart) | Eklendi: Eski ve yeni reset hedefi sözleşmesi. |
| [puzzle_action_result.dart](frontend/lib/features/puzzle/models/puzzle_action_result.dart) | PuzzleActionResult | [puzzle_gameplay_test.dart](frontend/test/features/puzzle/puzzle_gameplay_test.dart), [puzzle_action_result_test.dart](frontend/test/features/puzzle/models/puzzle_action_result_test.dart) | Kısmi statik kanıt. Testte kullanılan yollar aşağıdaki senaryo dizininde. |
| [puzzle_session.dart](frontend/lib/features/puzzle/models/puzzle_session.dart) | PuzzleSession | [puzzle_session_test.dart](frontend/test/features/puzzle/models/puzzle_session_test.dart) | Kısmi statik kanıt. Testte kullanılan yollar aşağıdaki senaryo dizininde. |
| [puzzle_page.dart](frontend/lib/features/puzzle/screens/puzzle_page.dart) | PuzzlePage | [puzzle_gameplay_test.dart](frontend/test/features/puzzle/puzzle_gameplay_test.dart) | Kısmi statik kanıt. Testte kullanılan yollar aşağıdaki senaryo dizininde. |
| [puzzle_api_service.dart](frontend/lib/features/puzzle/services/puzzle_api_service.dart) | PuzzleApiService | [service_contract_test.dart](frontend/test/network/service_contract_test.dart) | Eklendi: Beklenen oturum kimliği ve temiz başlangıç sözleşmesi. |
| [splash_page.dart](frontend/lib/features/splash/screens/splash_page.dart) | SplashPage | [widget_test.dart](frontend/test/widget_test.dart) | Kısmi statik kanıt. Testte kullanılan yollar aşağıdaki senaryo dizininde. |
| [app_de.arb](frontend/lib/l10n/app_de.arb) | Çeviri kataloğu | [translation_catalog_test.dart](frontend/test/core/localization/translation_catalog_test.dart) | Beş dilde anahtar, boş metin ve parametre karşılaştırması eklendi. |
| [app_en.arb](frontend/lib/l10n/app_en.arb) | Çeviri kataloğu | [translation_catalog_test.dart](frontend/test/core/localization/translation_catalog_test.dart) | Beş dilde anahtar, boş metin ve parametre karşılaştırması eklendi. |
| [app_es.arb](frontend/lib/l10n/app_es.arb) | Çeviri kataloğu | [translation_catalog_test.dart](frontend/test/core/localization/translation_catalog_test.dart) | Beş dilde anahtar, boş metin ve parametre karşılaştırması eklendi. |
| [app_fr.arb](frontend/lib/l10n/app_fr.arb) | Çeviri kataloğu | [translation_catalog_test.dart](frontend/test/core/localization/translation_catalog_test.dart) | Beş dilde anahtar, boş metin ve parametre karşılaştırması eklendi. |
| [app_tr.arb](frontend/lib/l10n/app_tr.arb) | Çeviri kataloğu | [translation_catalog_test.dart](frontend/test/core/localization/translation_catalog_test.dart) | Beş dilde anahtar, boş metin ve parametre karşılaştırması eklendi. |
| [main.dart](frontend/lib/main.dart) | DailyChessPuzzleApp | [widget_test.dart](frontend/test/widget_test.dart) | Kısmi statik kanıt. Testte kullanılan yollar aşağıdaki senaryo dizininde. |
| [auth_provider.dart](frontend/lib/providers/auth_provider.dart) | AuthProvider | [leaderboard_page_test.dart](frontend/test/features/leaderboard/leaderboard_page_test.dart), [widget_test.dart](frontend/test/widget_test.dart) | Kısmi statik kanıt. Testte kullanılan yollar aşağıdaki senaryo dizininde. |
| [leaderboard_provider.dart](frontend/lib/providers/leaderboard_provider.dart) | LeaderboardProvider | [leaderboard_page_test.dart](frontend/test/features/leaderboard/leaderboard_page_test.dart), [profile_tabs_test.dart](frontend/test/features/profile/profile_tabs_test.dart) | Kısmi statik kanıt. Testte kullanılan yollar aşağıdaki senaryo dizininde. |
| [locale_provider.dart](frontend/lib/providers/locale_provider.dart) | LocaleProvider | [locale_provider_test.dart](frontend/test/providers/locale_provider_test.dart), [widget_test.dart](frontend/test/widget_test.dart) | Eklendi: Çakışan değişiklikler, kalıcı yazma hatası, sistem dili. |
| [profile_provider.dart](frontend/lib/providers/profile_provider.dart) | ProfileHistoryFailureKind | [profile_provider_test.dart](frontend/test/features/profile/profile_provider_test.dart) | Kısmi statik kanıt. Testte kullanılan yollar aşağıdaki senaryo dizininde. |

### Test dosyalarının davranış dizini

Dosya başına test bildirimleri aşağıda verilmiştir. Parametreli satırlar ve döngüler koşu sonucunda birden fazla vakaya dönüşebilir. Fixture ve yardımcılar vaka sayısına dahil edilmedi.

<details><summary>country_catalog_test.dart · 11 bildirim</summary>

[Test dosyası](frontend/test/core/constants/country_catalog_test.dart)

- contains exactly 249 country codes
- contains no duplicate country codes
- contains only uppercase ISO alpha-2 codes
- country code list cannot be modified
- normalizes every supported country code
- normalizes lowercase and whitespace
- rejects invalid country codes
- recognizes every supported country code
- generates correct flag emojis
- generates flags for every supported country
- returns globe for invalid country codes

</details>

<details><summary>api_error_localizer_test.dart · 4 bildirim</summary>

[Test dosyası](frontend/test/core/localization/api_error_localizer_test.dart)

- never exposes backend detail for a known code
- unknown codes and statuses use a localized safe default
- French zero counts are not treated as one
- keeps special puzzle and account workflow codes mapped

</details>

<details><summary>app_formatters_test.dart · 1 bildirim</summary>

[Test dosyası](frontend/test/core/localization/app_formatters_test.dart)

- formats numbers, percentages, dates and durations per locale

</details>

<details><summary>country_names_test.dart · 11 bildirim</summary>

[Test dosyası](frontend/test/core/localization/country_names_test.dart)

- supports exactly five application languages
- contains a translation for every country and language
- returns correct Turkish country names
- returns correct English country names
- returns correct German country names
- returns correct Spanish country names
- returns correct French country names
- normalizes country codes before lookup
- normalizes language codes before lookup
- falls back to English for unsupported languages
- returns null for invalid country codes

</details>

<details><summary>translation_catalog_test.dart · 1 bildirim</summary>

[Test dosyası](frontend/test/core/localization/translation_catalog_test.dart)

- Catalog $code supplies all messages and interpolation arguments

</details>

<details><summary>api_failure_test.dart · 6 bildirim</summary>

[Test dosyası](frontend/test/core/models/api_failure_test.dart)

- keeps API codes and metadata while preserving backend diagnostics
- classifies HTTP $status as a timeout
- classifies each Dio timeout type as a timeout
- Dio timeout type takes precedence over response body status
- distinguishes real request cancellation from auth state signals
- recognizes AUTH_REQUIRED as a client authentication signal

</details>

<details><summary>api_response_test.dart · 3 bildirim</summary>

[Test dosyası](frontend/test/core/models/api_response_test.dart)

- parses response metadata without translating backend messages
- parses typed data and safely ignores invalid optional fields
- keeps unknown server details available for diagnostics

</details>

<details><summary>leaderboard_signalr_service_test.dart · 2 bildirim</summary>

[Test dosyası](frontend/test/core/services/leaderboard_signalr_service_test.dart)

- Country switches leave the old group and reconnect joins only once
- Invalid events and callbacks from disconnected hubs do not refresh a board

</details>

<details><summary>country_picker_test.dart · 1 bildirim</summary>

[Test dosyası](frontend/test/core/widgets/country_picker_test.dart)

- Country search recovers from an empty result and returns the selected code

</details>

<details><summary>language_picker_test.dart · 1 bildirim</summary>

[Test dosyası](frontend/test/core/widgets/language_picker_test.dart)

- selects a supported language from the picker

</details>

<details><summary>account_forms_test.dart · 3 bildirim</summary>

[Test dosyası](frontend/test/features/auth/account_forms_test.dart)

- Reset form reveals code and password only after a successful request
- Verification route detects a missing account before resending mail
- Registration reports required fields without an account request

</details>

<details><summary>login_page_test.dart · 1 bildirim</summary>

[Test dosyası](frontend/test/features/auth/login_page_test.dart)

- Login validates malformed email and missing password in the selected language

</details>

<details><summary>leaderboard_page_test.dart · 3 bildirim</summary>

[Test dosyası](frontend/test/features/leaderboard/leaderboard_page_test.dart)

- loads global data without requesting device location
- guest can choose and persist a country manually
- API failure exits loading and shows a localized safe message

</details>

<details><summary>leaderboard_provider_test.dart · 7 bildirim</summary>

[Test dosyası](frontend/test/features/leaderboard/leaderboard_provider_test.dart)

- caches all periods with a single request and clears data on account change
- deduplicates concurrent requests across periods for the same country
- stores API failure across all periods for the requested country
- keeps global and country caches independent
- does not send additional requests when switching cached periods
- force refresh requests all periods again
- ignores stale responses after account change

</details>

<details><summary>profile_content_test.dart · 4 bildirim</summary>

[Test dosyası](frontend/test/features/profile/profile_content_test.dart)

- Guest cannot load another player’s replay board
- Changing an existing password requires the current password
- Known achievements use the localized title even if the server sends a different title
- History card translates known themes once and opens the selected replay

</details>

<details><summary>profile_provider_test.dart · 2 bildirim</summary>

[Test dosyası](frontend/test/features/profile/profile_provider_test.dart)

- Rebinding an account cancels history and drops a late response
- Initial history failure can retry the same page

</details>

<details><summary>profile_section_test.dart · 1 bildirim</summary>

[Test dosyası](frontend/test/features/profile/profile_section_test.dart)

- Profile category begins collapsed and reports both transitions

</details>

<details><summary>profile_tabs_test.dart · 1 bildirim</summary>

[Test dosyası](frontend/test/features/profile/profile_tabs_test.dart)

- Rank and XP header stays in place when switching profile tabs

</details>

<details><summary>profile_watch_data_test.dart · 1 bildirim</summary>

[Test dosyası](frontend/test/features/profile/profile_watch_data_test.dart)

- History replay preserves the played day and normalizes server offsets and move separators

</details>

<details><summary>settings_page_test.dart · 1 bildirim</summary>

[Test dosyası](frontend/test/features/profile/settings_page_test.dart)

- Link action follows verification and guest state on the open route

</details>

<details><summary>daily_and_bonus_contract_test.dart · 3 bildirim</summary>

[Test dosyası](frontend/test/features/puzzle/models/daily_and_bonus_contract_test.dart)

- Older daily payloads do not invent a reset target and new payloads preserve it
- Bonus resume restores server moves, deadline offset and remaining seconds
- Malformed optional bonus data does not create score, time or moves

</details>

<details><summary>puzzle_action_result_test.dart · 2 bildirim</summary>

[Test dosyası](frontend/test/features/puzzle/models/puzzle_action_result_test.dart)

- parses successful move response and score
- accepts PascalCase server properties and totalScore fallback

</details>

<details><summary>puzzle_session_test.dart · 1 bildirim</summary>

[Test dosyası](frontend/test/features/puzzle/models/puzzle_session_test.dart)

- parses a resumed daily session

</details>

<details><summary>puzzle_gameplay_test.dart · 6 bildirim</summary>

[Test dosyası](frontend/test/features/puzzle/puzzle_gameplay_test.dart)

- A board touch dismisses the hint without restoring its use until reset
- First scored attempt hides refresh before and after start
- Guest reset waits for confirmation, disables duplicates and permits retry
- Returning guest ignores the previous pending move response
- Bonus expiry takes precedence over a wrong move and return restores daily entry
- Wrong move keeps board fixed and next move is accepted immediately

</details>

<details><summary>api_client_test.dart · 11 bildirim</summary>

[Test dosyası](frontend/test/network/api_client_test.dart)

- concurrent 401 requests share one refresh
- late 401 uses already refreshed token
- refresh cannot overwrite ${switchAccount ? "new account" : "cleared session"}
- old successful response is rejected after account switch
- refresh ${networkError ? "network failure" : "429"} preserves session
- refresh 401 clears storage and notifies provider
- request retries at most once
- profile ${entry.key} preserves session without refresh
- profile 500 preserves session and error response
- profile 401 refreshes token and retries successfully
- refresh 500 preserves existing profile session

</details>

<details><summary>logout_test.dart · 13 bildirim</summary>

[Test dosyası](frontend/test/network/logout_test.dart)

- logout sends correct refresh token and clears session
- provider and storage are logged out before server responds
- refresh cannot restore session after real logout
- late logout $status response cannot clear new account
- network failure leaves provider and storage logged out
- logout 500 leaves provider and storage logged out
- logout 401 is treated as successful logout
- concurrent logout calls complete without session errors
- repeated logout while server response is pending
- new account can logout while old logout is pending
- logout without an active session is a no-op
- disposing provider during pending logout is safe
- logout cancels pending login before tokens are stored

</details>

<details><summary>service_contract_test.dart · 4 bildirim</summary>

[Test dosyası](frontend/test/network/service_contract_test.dart)

- Leaderboard date range preserves calendar boundaries and omits unfiltered values
- Profile clamps pagination and discards a misleading success payload on HTTP failure
- Malformed profile success payload fails explicitly
- Practice reset uses the captured session id and requests a clean start

</details>

<details><summary>locale_provider_test.dart · 2 bildirim</summary>

[Test dosyası](frontend/test/providers/locale_provider_test.dart)

- Overlapping writes cannot replace an unconfirmed language preference
- System locale selection uses the first supported language and falls back to English

</details>

<details><summary>auth_storage_test.dart · 1 bildirim</summary>

[Test dosyası](frontend/test/storage/auth_storage_test.dart)

- stale writes and expiry cannot affect new account

</details>

<details><summary>preferences_test.dart · 5 bildirim</summary>

[Test dosyası](frontend/test/storage/preferences_test.dart)

- Guest identity repairs an empty value and survives a new storage instance
- country preference normalizes saved codes and clears
- country preference rejects unsupported codes
- language preference accepts only the five supported languages
- LocaleProvider loads, changes, and clears the saved locale

</details>

<details><summary>widget_test.dart · 1 bildirim</summary>

[Test dosyası](frontend/test/widget_test.dart)

- Checkrix uygulaması açılıyor ve ana navigasyona geçiyor

</details>

### Tarama sınırları

- İncelenen kaynak dosyası: 75. Elle yazılmış ve davranış/validation/katalog içeren dosya grubu: 69. Bu bir sınıf veya coverage sayısı değildir.
- Test içeren dosya: başlangıçta 18, oturum tesliminde 20, bu sürümde 31. Yeni dosya: 13. Güncellenen başlangıç test dosyası: 3.
- Test gövdesi veya yönlendirilmiş entegrasyon bağlantısı bulunan kaynak dosyası: 62. Doğrudan eşleşmesi olmayan davranış dosyası: 2. Artıklar dolaylı kapsamı olmayan dosya olarak yorumlanamaz.
- Ayrı davranış hedefi konmayan üretilmiş dosyalar: 6. Bunlar Flutter tarafından üretilen yerelleştirme sınıflarıdır. Çeviri katalogları ve gerçek widget metinleri ayrıca incelendi.
- Koşulan test: 0. Başarılı ve başarısız vaka sayıları ile kritik ve genel coverage henüz ölçülmedi. Coverage exclusion değiştirilmedi.

**Test edilebilirlik değişikliği.** LeaderboardSignalRService isteğe bağlı bir HubConnection üreticisi alır. Uygulama aynı URL, otomatik yeniden bağlanma ve varsayılan builder ile çalışır. Test gerçek abonelik ve olay işleyicisine denetlenebilir bir hub bağlar. Cihaz üzerinde arka plana geçiş ve ağ üzerinden yeniden bağlanma ölçülmedi.
