# Backend · Oturum regresyonları

| Kaynak ve davranış | Test dosyası | Önceki açık ve yapılan işlem | Öncelik |
|---|---|---|---|
| PuzzleService, PuzzleController · İlk çözüm, sahiplik, cihazlar | PuzzleCacheHttpIntegrationTests.cs | Sahte replay parametresiyle reset reddi, ikinci cihazın başlangıç zamanı ve ipucunu koruması eklendi. Redis kaybında yeni kimlik bekleyen test, yeni 503 ve tek başlangıç kaydı kuralına güncellendi. | P0 |
| PuzzleService.GameSessions · Tekrar çözüm | PuzzleCacheHttpIntegrationTests.cs | İlk puan, XP, başarım sayısı, outbox, bonus hakkı ve tekrar puanı için kontroller eklendi. | P0 |
| PuzzleService · Misafir sıfırlama | PostgresPuzzleServiceTests.cs | Yanlış sahip, eşzamanlı iki reset, yeni kimlik, temiz cezalar ve eski isteğin reddi eklendi. | P0 |
| RedisGameSessionStore · Sürüm ve kurtarma | RedisGameSessionStoreTests.cs | Aynı sürümde reset ve çözen hamle yarışır. Tek kazanan ve TTL'siz kurtarma kaydı doğrulanır. Mevcut bonus yarış testi korunur. | P0 |
| GameSessionOperationFingerprint | GameSessionOperationFingerprintTests.cs | Normalizasyon, istek anahtarından bağımsızlık, içerik çatışması ve geçersiz girdiler eklendi. | P1 |
| ScoringSettingsValidator | ScoringSettingsValidatorTests.cs | Toplam ceza ve minimum rating katsayısının iki taraflı sınır değerleri eklendi. | P2 |

Kaynaklar backend/DailyChessPuzzleApi, testler backend/DailyChessPuzzleApi.Tests altındadır. İki yeni test dosyası, üç güncellenen dosya, yedi yeni test metodu ve bunlardan türeyen 13 vaka vardır. Redis kaybına ilişkin güncellenen eski test bu sayıya dahil değildir. Testler derlendi. Çalıştırılan vaka sayısı sıfırdır.

Mevcut entegrasyon altyapısı PostgreSQL'de izole şema, Redis'te test anahtar öneki kullanır. Yeni saf iş kuralı testleri altyapı başlatmaz. Yeni HTTP testi denemeleri aynı fixture içinde karşılaştırır. Failover, gerçek çalışma süresi, genel dosya kapsamı, kritik line/branch coverage ve %85/%95 hedefleri ölçülmedi. Güncellenmiş bileşen envanteri aşağıdadır.

## Depo genelinde kaynak ve test envanteri

Başlangıç karşılaştırması 14de950, oturum yönetimi teslimi 8462c63’tür. Aşağıdaki eşleştirme kaynak bildirimlerini, test gövdelerindeki sınıf kullanımlarını, HTTP yollarını ve seçilmiş entegrasyon akışlarını kullanır. Bir bileşenin testte kullanılması bütün dallarının doğrulandığını göstermez. Testler çalıştırılmadı. Satır ve dal kapsamı ölçülmedi.

| Kaynak | Bileşen | Doğrudan test veya entegrasyon akışı | Değerlendirme |
|---|---|---|---|
| [LichessPuzzleCsvRow.cs](backend/DailyChessPuzzle.DataImporter/Import/LichessPuzzleCsvRow.cs) | LichessPuzzleCsvRow | [LichessPuzzleImporterTests.cs](backend/DailyChessPuzzleApi.Tests/LichessPuzzleImporterTests.cs) | Kısmi statik kanıt. Testte kullanılan yollar aşağıdaki senaryo dizininde. |
| [LichessPuzzleImporter.cs](backend/DailyChessPuzzle.DataImporter/Import/LichessPuzzleImporter.cs) | LichessPuzzleImporter | — | Eklendi: Geçersiz satır, alıntılı CSV ve tekrar yükleme. |
| [Program.cs](backend/DailyChessPuzzle.DataImporter/Program.cs) | DailyChessPuzzle.DataImporter.Program | [LichessPuzzleImporterTests.cs](backend/DailyChessPuzzleApi.Tests/LichessPuzzleImporterTests.cs) | Kısmi statik kanıt. Testte kullanılan yollar aşağıdaki senaryo dizininde. |
| [Program.cs](backend/DailyChessPuzzle.SignalRTester/Program.cs) | DailyChessPuzzle.SignalRTester.Program | — | Doğrudan davranış testi eşleştirilemedi. Entegrasyon üzerinden çalışan satırlar ölçülmedi. |
| [AuthController.cs](backend/DailyChessPuzzleApi/Controllers/AuthController.cs) | AuthController | [RegistrationHttpIntegrationTests.cs](backend/DailyChessPuzzleApi.Tests/RegistrationHttpIntegrationTests.cs) | Kısmi statik kanıt. Testte kullanılan yollar aşağıdaki senaryo dizininde. |
| [HealthController.cs](backend/DailyChessPuzzleApi/Controllers/HealthController.cs) | HealthController | [HealthControllerTests.cs](backend/DailyChessPuzzleApi.Tests/HealthControllerTests.cs) | Eklendi: Readiness filtresi ve tanı bilgisinin dışarı sızmaması. |
| [LeaderboardController.cs](backend/DailyChessPuzzleApi/Controllers/LeaderboardController.cs) | LeaderboardController | [LeaderboardEndToEndIntegrationTests.cs](backend/DailyChessPuzzleApi.Tests/LeaderboardEndToEndIntegrationTests.cs) | Kısmi statik kanıt. Testte kullanılan yollar aşağıdaki senaryo dizininde. |
| [ProfileController.cs](backend/DailyChessPuzzleApi/Controllers/ProfileController.cs) | ProfileController | [ProfileSecurityIntegrationTests.cs](backend/DailyChessPuzzleApi.Tests/ProfileSecurityIntegrationTests.cs) | Kısmi statik kanıt. Testte kullanılan yollar aşağıdaki senaryo dizininde. |
| [PuzzleController.cs](backend/DailyChessPuzzleApi/Controllers/PuzzleController.cs) | PuzzleController | [PuzzleCacheHttpIntegrationTests.cs](backend/DailyChessPuzzleApi.Tests/PuzzleCacheHttpIntegrationTests.cs) | Kısmi statik kanıt. Testte kullanılan yollar aşağıdaki senaryo dizininde. |
| [UsersController.cs](backend/DailyChessPuzzleApi/Controllers/UsersController.cs) | UsersController | [CountryUpdateHttpIntegrationTests.cs](backend/DailyChessPuzzleApi.Tests/CountryUpdateHttpIntegrationTests.cs) | Kısmi statik kanıt. Testte kullanılan yollar aşağıdaki senaryo dizininde. |
| [AuthResponse.cs](backend/DailyChessPuzzleApi/DTOs/Auth/AuthResponse.cs) | AuthResponse | [ProfileHttpIntegrationTests.cs](backend/DailyChessPuzzleApi.Tests/ProfileHttpIntegrationTests.cs), [PuzzleCacheHttpIntegrationTests.cs](backend/DailyChessPuzzleApi.Tests/PuzzleCacheHttpIntegrationTests.cs) | Sözleşme veya veri taşıyıcı. Davranış çağıran servis/HTTP sözleşmesiyle değerlendirilir. |
| [ChangePasswordRequest.cs](backend/DailyChessPuzzleApi/DTOs/Auth/ChangePasswordRequest.cs) | ChangePasswordRequest | [AuthServiceIntegrationTests.cs](backend/DailyChessPuzzleApi.Tests/AuthServiceIntegrationTests.cs) | Kısmi statik kanıt. Testte kullanılan yollar aşağıdaki senaryo dizininde. |
| [DeleteAccountRequest.cs](backend/DailyChessPuzzleApi/DTOs/Auth/DeleteAccountRequest.cs) | DeleteAccountRequest | [AccountDeletionHttpIntegrationTests.cs](backend/DailyChessPuzzleApi.Tests/AccountDeletionHttpIntegrationTests.cs) | Kısmi statik kanıt. Testte kullanılan yollar aşağıdaki senaryo dizininde. |
| [EmailVerificationRequest.cs](backend/DailyChessPuzzleApi/DTOs/Auth/EmailVerificationRequest.cs) | EmailVerificationRequest | [AuthServiceIntegrationTests.cs](backend/DailyChessPuzzleApi.Tests/AuthServiceIntegrationTests.cs) | Kısmi statik kanıt. Testte kullanılan yollar aşağıdaki senaryo dizininde. |
| [GoogleLoginRequest.cs](backend/DailyChessPuzzleApi/DTOs/Auth/GoogleLoginRequest.cs) | GoogleLoginRequest | [AuthServiceIntegrationTests.cs](backend/DailyChessPuzzleApi.Tests/AuthServiceIntegrationTests.cs), [AccountDeletionHttpIntegrationTests.cs](backend/DailyChessPuzzleApi.Tests/AccountDeletionHttpIntegrationTests.cs) | Kısmi statik kanıt. Testte kullanılan yollar aşağıdaki senaryo dizininde. |
| [LinkGoogleAccountRequest.cs](backend/DailyChessPuzzleApi/DTOs/Auth/LinkGoogleAccountRequest.cs) | LinkGoogleAccountRequest | [AuthServiceIntegrationTests.cs](backend/DailyChessPuzzleApi.Tests/AuthServiceIntegrationTests.cs) | Kısmi statik kanıt. Testte kullanılan yollar aşağıdaki senaryo dizininde. |
| [LoginRequest.cs](backend/DailyChessPuzzleApi/DTOs/Auth/LoginRequest.cs) | LoginRequest | [TokenVersionHttpIntegrationTests.cs](backend/DailyChessPuzzleApi.Tests/TokenVersionHttpIntegrationTests.cs), [PuzzleCacheHttpIntegrationTests.cs](backend/DailyChessPuzzleApi.Tests/PuzzleCacheHttpIntegrationTests.cs) | Kısmi statik kanıt. Testte kullanılan yollar aşağıdaki senaryo dizininde. |
| [PasswordResetRequests.cs](backend/DailyChessPuzzleApi/DTOs/Auth/PasswordResetRequests.cs) | PasswordResetCodeRequest | [AuthServiceIntegrationTests.cs](backend/DailyChessPuzzleApi.Tests/AuthServiceIntegrationTests.cs) | Kısmi statik kanıt. Testte kullanılan yollar aşağıdaki senaryo dizininde. |
| [RefreshTokenRequest.cs](backend/DailyChessPuzzleApi/DTOs/Auth/RefreshTokenRequest.cs) | RefreshTokenRequest | [AuthServiceIntegrationTests.cs](backend/DailyChessPuzzleApi.Tests/AuthServiceIntegrationTests.cs), [RefreshTokenRequestTests.cs](backend/DailyChessPuzzleApi.Tests/RefreshTokenRequestTests.cs) | Kısmi statik kanıt. Testte kullanılan yollar aşağıdaki senaryo dizininde. |
| [RegisterRequest.cs](backend/DailyChessPuzzleApi/DTOs/Auth/RegisterRequest.cs) | RegisterRequest | [AuthServiceIntegrationTests.cs](backend/DailyChessPuzzleApi.Tests/AuthServiceIntegrationTests.cs), [RegistrationHttpIntegrationTests.cs](backend/DailyChessPuzzleApi.Tests/RegistrationHttpIntegrationTests.cs) | Kısmi statik kanıt. Testte kullanılan yollar aşağıdaki senaryo dizininde. |
| [SetPasswordRequest.cs](backend/DailyChessPuzzleApi/DTOs/Auth/SetPasswordRequest.cs) | SetPasswordRequest | [AuthServiceIntegrationTests.cs](backend/DailyChessPuzzleApi.Tests/AuthServiceIntegrationTests.cs) | Kısmi statik kanıt. Testte kullanılan yollar aşağıdaki senaryo dizininde. |
| [BonusPuzzleResponse.cs](backend/DailyChessPuzzleApi/DTOs/BonusPuzzleResponse.cs) | BonusPuzzleResponse | — | Sözleşme veya veri taşıyıcı. Davranış çağıran servis/HTTP sözleşmesiyle değerlendirilir. |
| [BonusPuzzleSubmitResponse.cs](backend/DailyChessPuzzleApi/DTOs/BonusPuzzleSubmitResponse.cs) | BonusPuzzleSubmitResponse | — | Sözleşme veya veri taşıyıcı. Davranış çağıran servis/HTTP sözleşmesiyle değerlendirilir. |
| [LeaderboardEntryDto.cs](backend/DailyChessPuzzleApi/DTOs/LeaderboardEntryDto.cs) | LeaderboardEntryDto | — | Sözleşme veya veri taşıyıcı. Davranış çağıran servis/HTTP sözleşmesiyle değerlendirilir. |
| [LeaderboardPeriodDto.cs](backend/DailyChessPuzzleApi/DTOs/LeaderboardPeriodDto.cs) | LeaderboardPeriodDto | [LeaderboardCountryIntegrationTests.cs](backend/DailyChessPuzzleApi.Tests/LeaderboardCountryIntegrationTests.cs) | Sözleşme veya veri taşıyıcı. Davranış çağıran servis/HTTP sözleşmesiyle değerlendirilir. |
| [LeaderboardResponse.cs](backend/DailyChessPuzzleApi/DTOs/LeaderboardResponse.cs) | LeaderboardResponse | — | Sözleşme veya veri taşıyıcı. Davranış çağıran servis/HTTP sözleşmesiyle değerlendirilir. |
| [PuzzleMoveRequest.cs](backend/DailyChessPuzzleApi/DTOs/PuzzleMoveRequest.cs) | PuzzleMoveRequest | [PostgresPuzzleServiceTests.cs](backend/DailyChessPuzzleApi.Tests/PostgresPuzzleServiceTests.cs), [LeaderboardEndToEndIntegrationTests.cs](backend/DailyChessPuzzleApi.Tests/LeaderboardEndToEndIntegrationTests.cs) | Kısmi statik kanıt. Testte kullanılan yollar aşağıdaki senaryo dizininde. |
| [PuzzleSessionResponse.cs](backend/DailyChessPuzzleApi/DTOs/PuzzleSessionResponse.cs) | PuzzleSessionResponse | — | Sözleşme veya veri taşıyıcı. Davranış çağıran servis/HTTP sözleşmesiyle değerlendirilir. |
| [PuzzleSubmitResponse.cs](backend/DailyChessPuzzleApi/DTOs/PuzzleSubmitResponse.cs) | PuzzleSubmitResponse | — | Sözleşme veya veri taşıyıcı. Davranış çağıran servis/HTTP sözleşmesiyle değerlendirilir. |
| [PuzzleTodayResponse.cs](backend/DailyChessPuzzleApi/DTOs/PuzzleTodayResponse.cs) | PuzzleTodayResponse | — | Sözleşme veya veri taşıyıcı. Davranış çağıran servis/HTTP sözleşmesiyle değerlendirilir. |
| [UpdateCountryRequest.cs](backend/DailyChessPuzzleApi/DTOs/UpdateCountryRequest.cs) | UpdateCountryRequest | [CountryUpdateHttpIntegrationTests.cs](backend/DailyChessPuzzleApi.Tests/CountryUpdateHttpIntegrationTests.cs) | Kısmi statik kanıt. Testte kullanılan yollar aşağıdaki senaryo dizininde. |
| [ApplicationDbContext.cs](backend/DailyChessPuzzleApi/Data/ApplicationDbContext.cs) | ApplicationDbContext | [ProfileDataIntegrityTests.cs](backend/DailyChessPuzzleApi.Tests/ProfileDataIntegrityTests.cs), [UserStreakOptimizationTests.cs](backend/DailyChessPuzzleApi.Tests/UserStreakOptimizationTests.cs) | Kısmi statik kanıt. Testte kullanılan yollar aşağıdaki senaryo dizininde. |
| [ApplicationDbContextFactory.cs](backend/DailyChessPuzzleApi/Data/ApplicationDbContextFactory.cs) | ApplicationDbContextFactory | — | Doğrudan davranış testi eşleştirilemedi. Entegrasyon üzerinden çalışan satırlar ölçülmedi. |
| [AppException.cs](backend/DailyChessPuzzleApi/Exceptions/AppException.cs) | AppException | [AuthServiceIntegrationTests.cs](backend/DailyChessPuzzleApi.Tests/AuthServiceIntegrationTests.cs), [PostgresPuzzleServiceTests.cs](backend/DailyChessPuzzleApi.Tests/PostgresPuzzleServiceTests.cs) | Kısmi statik kanıt. Testte kullanılan yollar aşağıdaki senaryo dizininde. |
| [PostgreSqlHealthCheck.cs](backend/DailyChessPuzzleApi/HealthChecks/PostgreSqlHealthCheck.cs) | PostgreSqlHealthCheck | [DependencyHealthTests.cs](backend/DailyChessPuzzleApi.Tests/DependencyHealthTests.cs) | Eklendi: İzole PostgreSQL üzerinde readiness. |
| [RedisHealthCheck.cs](backend/DailyChessPuzzleApi/HealthChecks/RedisHealthCheck.cs) | RedisHealthCheck | [DependencyHealthTests.cs](backend/DailyChessPuzzleApi.Tests/DependencyHealthTests.cs) | Eklendi: Test bağlantısında PING ve gecikme. |
| [CountryCodeHelper.cs](backend/DailyChessPuzzleApi/Helpers/CountryCodeHelper.cs) | CountryCodeHelper | [CountryCodeHelperTests.cs](backend/DailyChessPuzzleApi.Tests/CountryCodeHelperTests.cs) | Eklendi: ASCII dışı karakter, desteklenmeyen kod, normalizasyon. |
| [LeaderboardHub.cs](backend/DailyChessPuzzleApi/Hubs/LeaderboardHub.cs) | LeaderboardHub | [LeaderboardSignalRIntegrationTests.cs](backend/DailyChessPuzzleApi.Tests/LeaderboardSignalRIntegrationTests.cs) | Kısmi statik kanıt. Testte kullanılan yollar aşağıdaki senaryo dizininde. |
| [CorrelationIdMiddleware.cs](backend/DailyChessPuzzleApi/Middlewares/CorrelationIdMiddleware.cs) | CorrelationIdMiddleware | [ResponseMiddlewareTests.cs](backend/DailyChessPuzzleApi.Tests/ResponseMiddlewareTests.cs) | Kısmi statik kanıt. Testte kullanılan yollar aşağıdaki senaryo dizininde. |
| [GlobalExceptionMiddleware.cs](backend/DailyChessPuzzleApi/Middlewares/GlobalExceptionMiddleware.cs) | GlobalExceptionMiddleware | [ResponseMiddlewareTests.cs](backend/DailyChessPuzzleApi.Tests/ResponseMiddlewareTests.cs) | Kısmi statik kanıt. Testte kullanılan yollar aşağıdaki senaryo dizininde. |
| [BonusPuzzleAssignment.cs](backend/DailyChessPuzzleApi/Models/BonusPuzzleAssignment.cs) | BonusPuzzleAssignment | [ProfileAchievementMigrationTests.cs](backend/DailyChessPuzzleApi.Tests/ProfileAchievementMigrationTests.cs) | Sözleşme veya veri taşıyıcı. Davranış çağıran servis/HTTP sözleşmesiyle değerlendirilir. |
| [DailyPuzzle.cs](backend/DailyChessPuzzleApi/Models/DailyPuzzle.cs) | DailyPuzzle | [PuzzleCacheHttpIntegrationTests.cs](backend/DailyChessPuzzleApi.Tests/PuzzleCacheHttpIntegrationTests.cs), [ProfileAchievementOptimizationTests.cs](backend/DailyChessPuzzleApi.Tests/ProfileAchievementOptimizationTests.cs) | Sözleşme veya veri taşıyıcı. Davranış çağıran servis/HTTP sözleşmesiyle değerlendirilir. |
| [CachedPuzzle.cs](backend/DailyChessPuzzleApi/Models/Games/CachedPuzzle.cs) | CachedPuzzle | — | Sözleşme veya veri taşıyıcı. Davranış çağıran servis/HTTP sözleşmesiyle değerlendirilir. |
| [GameSession.cs](backend/DailyChessPuzzleApi/Models/Games/GameSession.cs) | GameSession | [PuzzleCacheHttpIntegrationTests.cs](backend/DailyChessPuzzleApi.Tests/PuzzleCacheHttpIntegrationTests.cs), [RedisGameSessionStoreTests.cs](backend/DailyChessPuzzleApi.Tests/RedisGameSessionStoreTests.cs) | Kısmi statik kanıt. Testte kullanılan yollar aşağıdaki senaryo dizininde. |
| [GameSessionOperation.cs](backend/DailyChessPuzzleApi/Models/Games/GameSessionOperation.cs) | GameSessionOperation | [RedisOperationBudgetTests.cs](backend/DailyChessPuzzleApi.Tests/RedisOperationBudgetTests.cs), [RedisGameSessionStoreTests.cs](backend/DailyChessPuzzleApi.Tests/RedisGameSessionStoreTests.cs) | Sözleşme veya veri taşıyıcı. Davranış çağıran servis/HTTP sözleşmesiyle değerlendirilir. |
| [GameSessionOperationRecord.cs](backend/DailyChessPuzzleApi/Models/Games/GameSessionOperationRecord.cs) | GameSessionOperationRecord | [PuzzleCacheHttpIntegrationTests.cs](backend/DailyChessPuzzleApi.Tests/PuzzleCacheHttpIntegrationTests.cs) | Sözleşme veya veri taşıyıcı. Davranış çağıran servis/HTTP sözleşmesiyle değerlendirilir. |
| [GameSessionOperationResult.cs](backend/DailyChessPuzzleApi/Models/Games/GameSessionOperationResult.cs) | GameSessionOperationResult | [PuzzleCacheHttpIntegrationTests.cs](backend/DailyChessPuzzleApi.Tests/PuzzleCacheHttpIntegrationTests.cs) | Sözleşme veya veri taşıyıcı. Davranış çağıran servis/HTTP sözleşmesiyle değerlendirilir. |
| [GameSessionOperationType.cs](backend/DailyChessPuzzleApi/Models/Games/GameSessionOperationType.cs) | GameSessionOperationType | [GameSessionOperationFingerprintTests.cs](backend/DailyChessPuzzleApi.Tests/GameSessionOperationFingerprintTests.cs), [RedisOperationBudgetTests.cs](backend/DailyChessPuzzleApi.Tests/RedisOperationBudgetTests.cs) | Sözleşme veya veri taşıyıcı. Davranış çağıran servis/HTTP sözleşmesiyle değerlendirilir. |
| [GameSessionStatus.cs](backend/DailyChessPuzzleApi/Models/Games/GameSessionStatus.cs) | GameSessionStatus | [RedisGameSessionStoreTests.cs](backend/DailyChessPuzzleApi.Tests/RedisGameSessionStoreTests.cs), [RedisGameSessionFailoverTests.cs](backend/DailyChessPuzzleApi.Tests/RedisGameSessionFailoverTests.cs) | Sözleşme veya veri taşıyıcı. Davranış çağıran servis/HTTP sözleşmesiyle değerlendirilir. |
| [GameSessionType.cs](backend/DailyChessPuzzleApi/Models/Games/GameSessionType.cs) | GameSessionType | [PuzzleCacheHttpIntegrationTests.cs](backend/DailyChessPuzzleApi.Tests/PuzzleCacheHttpIntegrationTests.cs), [PostgresPuzzleServiceTests.cs](backend/DailyChessPuzzleApi.Tests/PostgresPuzzleServiceTests.cs) | Sözleşme veya veri taşıyıcı. Davranış çağıran servis/HTTP sözleşmesiyle değerlendirilir. |
| [GameSessionUpdateResult.cs](backend/DailyChessPuzzleApi/Models/Games/GameSessionUpdateResult.cs) | GameSessionUpdateResult | [RedisGameSessionStoreTests.cs](backend/DailyChessPuzzleApi.Tests/RedisGameSessionStoreTests.cs), [RedisOperationBudgetTests.cs](backend/DailyChessPuzzleApi.Tests/RedisOperationBudgetTests.cs) | Sözleşme veya veri taşıyıcı. Davranış çağıran servis/HTTP sözleşmesiyle değerlendirilir. |
| [LeaderboardCacheOutbox.cs](backend/DailyChessPuzzleApi/Models/LeaderboardCacheOutbox.cs) | LeaderboardCacheOutbox | [LeaderboardOutboxIntegrationTests.cs](backend/DailyChessPuzzleApi.Tests/LeaderboardOutboxIntegrationTests.cs), [AccountDeletionHttpIntegrationTests.cs](backend/DailyChessPuzzleApi.Tests/AccountDeletionHttpIntegrationTests.cs) | Sözleşme veya veri taşıyıcı. Davranış çağıran servis/HTTP sözleşmesiyle değerlendirilir. |
| [LeaderboardCacheOutboxDelivery.cs](backend/DailyChessPuzzleApi/Models/LeaderboardCacheOutboxDelivery.cs) | LeaderboardCacheOutboxDelivery | [LeaderboardOutboxIntegrationTests.cs](backend/DailyChessPuzzleApi.Tests/LeaderboardOutboxIntegrationTests.cs), [AccountDeletionHttpIntegrationTests.cs](backend/DailyChessPuzzleApi.Tests/AccountDeletionHttpIntegrationTests.cs) | Sözleşme veya veri taşıyıcı. Davranış çağıran servis/HTTP sözleşmesiyle değerlendirilir. |
| [LeaderboardCacheOutboxDeliveryStatus.cs](backend/DailyChessPuzzleApi/Models/LeaderboardCacheOutboxDeliveryStatus.cs) | LeaderboardCacheOutboxDeliveryStatus | [LeaderboardOutboxIntegrationTests.cs](backend/DailyChessPuzzleApi.Tests/LeaderboardOutboxIntegrationTests.cs), [AccountDeletionHttpIntegrationTests.cs](backend/DailyChessPuzzleApi.Tests/AccountDeletionHttpIntegrationTests.cs) | Sözleşme veya veri taşıyıcı. Davranış çağıran servis/HTTP sözleşmesiyle değerlendirilir. |
| [LeaderboardScore.cs](backend/DailyChessPuzzleApi/Models/LeaderboardScore.cs) | LeaderboardScore | [LeaderboardCountryIntegrationTests.cs](backend/DailyChessPuzzleApi.Tests/LeaderboardCountryIntegrationTests.cs), [AccountDeletionHttpIntegrationTests.cs](backend/DailyChessPuzzleApi.Tests/AccountDeletionHttpIntegrationTests.cs) | Sözleşme veya veri taşıyıcı. Davranış çağıran servis/HTTP sözleşmesiyle değerlendirilir. |
| [ProfileProgress.cs](backend/DailyChessPuzzleApi/Models/ProfileProgress.cs) | ProfileProgress | [ProfileDataIntegrityTests.cs](backend/DailyChessPuzzleApi.Tests/ProfileDataIntegrityTests.cs), [ProfileDataIntegrityMigrationTests.cs](backend/DailyChessPuzzleApi.Tests/ProfileDataIntegrityMigrationTests.cs) | Sözleşme veya veri taşıyıcı. Davranış çağıran servis/HTTP sözleşmesiyle değerlendirilir. |
| [Puzzle.cs](backend/DailyChessPuzzleApi/Models/Puzzle.cs) | Puzzle | [UserStreakOptimizationTests.cs](backend/DailyChessPuzzleApi.Tests/UserStreakOptimizationTests.cs), [PuzzleCacheHttpIntegrationTests.cs](backend/DailyChessPuzzleApi.Tests/PuzzleCacheHttpIntegrationTests.cs) | Sözleşme veya veri taşıyıcı. Davranış çağıran servis/HTTP sözleşmesiyle değerlendirilir. |
| [PuzzleAttempt.cs](backend/DailyChessPuzzleApi/Models/PuzzleAttempt.cs) | PuzzleAttempt | [ProfileStatisticsIntegrationTests.cs](backend/DailyChessPuzzleApi.Tests/ProfileStatisticsIntegrationTests.cs), [UserStreakOptimizationTests.cs](backend/DailyChessPuzzleApi.Tests/UserStreakOptimizationTests.cs) | Sözleşme veya veri taşıyıcı. Davranış çağıran servis/HTTP sözleşmesiyle değerlendirilir. |
| [PuzzleGameSession.cs](backend/DailyChessPuzzleApi/Models/PuzzleGameSession.cs) | PuzzleGameSession | — | Sözleşme veya veri taşıyıcı. Davranış çağıran servis/HTTP sözleşmesiyle değerlendirilir. |
| [RefreshToken.cs](backend/DailyChessPuzzleApi/Models/RefreshToken.cs) | RefreshToken | [AuthServiceIntegrationTests.cs](backend/DailyChessPuzzleApi.Tests/AuthServiceIntegrationTests.cs), [TokenVersionHttpIntegrationTests.cs](backend/DailyChessPuzzleApi.Tests/TokenVersionHttpIntegrationTests.cs) | Sözleşme veya veri taşıyıcı. Davranış çağıran servis/HTTP sözleşmesiyle değerlendirilir. |
| [ScoringInput.cs](backend/DailyChessPuzzleApi/Models/ScoringInput.cs) | ScoringInput | — | Sözleşme veya veri taşıyıcı. Davranış çağıran servis/HTTP sözleşmesiyle değerlendirilir. |
| [ScoringResult.cs](backend/DailyChessPuzzleApi/Models/ScoringResult.cs) | ScoringResult | — | Sözleşme veya veri taşıyıcı. Davranış çağıran servis/HTTP sözleşmesiyle değerlendirilir. |
| [User.cs](backend/DailyChessPuzzleApi/Models/User.cs) | User | [AuthServiceIntegrationTests.cs](backend/DailyChessPuzzleApi.Tests/AuthServiceIntegrationTests.cs), [TokenVersionHttpIntegrationTests.cs](backend/DailyChessPuzzleApi.Tests/TokenVersionHttpIntegrationTests.cs) | Sözleşme veya veri taşıyıcı. Davranış çağıran servis/HTTP sözleşmesiyle değerlendirilir. |
| [UserAchievement.cs](backend/DailyChessPuzzleApi/Models/UserAchievement.cs) | UserAchievement | [ProfileHistoryIndexMigrationTests.cs](backend/DailyChessPuzzleApi.Tests/ProfileHistoryIndexMigrationTests.cs), [ProfileDataIntegrityMigrationTests.cs](backend/DailyChessPuzzleApi.Tests/ProfileDataIntegrityMigrationTests.cs) | Sözleşme veya veri taşıyıcı. Davranış çağıran servis/HTTP sözleşmesiyle değerlendirilir. |
| [UserStreak.cs](backend/DailyChessPuzzleApi/Models/UserStreak.cs) | UserStreak | [UserStreakOptimizationTests.cs](backend/DailyChessPuzzleApi.Tests/UserStreakOptimizationTests.cs), [ProfileProgressionTests.cs](backend/DailyChessPuzzleApi.Tests/ProfileProgressionTests.cs) | Sözleşme veya veri taşıyıcı. Davranış çağıran servis/HTTP sözleşmesiyle değerlendirilir. |
| [Program.cs](backend/DailyChessPuzzleApi/Program.cs) | DailyChessPuzzleApi.Program | [ProfileSecurityIntegrationTests.cs](backend/DailyChessPuzzleApi.Tests/ProfileSecurityIntegrationTests.cs) | Kısmi statik kanıt. Testte kullanılan yollar aşağıdaki senaryo dizininde. |
| [BaseResponse.cs](backend/DailyChessPuzzleApi/Responses/BaseResponse.cs) | BaseResponse | [ResponseMiddlewareTests.cs](backend/DailyChessPuzzleApi.Tests/ResponseMiddlewareTests.cs) | Kısmi statik kanıt. Testte kullanılan yollar aşağıdaki senaryo dizininde. |
| [ResponseFactory.cs](backend/DailyChessPuzzleApi/Responses/ResponseFactory.cs) | ResponseFactory | [ResponseMiddlewareTests.cs](backend/DailyChessPuzzleApi.Tests/ResponseMiddlewareTests.cs) | Kısmi statik kanıt. Testte kullanılan yollar aşağıdaki senaryo dizininde. |
| [AuthService.cs](backend/DailyChessPuzzleApi/Services/AuthService.cs) | AuthService | [AuthServiceIntegrationTests.cs](backend/DailyChessPuzzleApi.Tests/AuthServiceIntegrationTests.cs) | Eklendi: Sıfırlama kodunun tek kullanımı, beş hatalı giriş ve token iptali. |
| [DailyPuzzleBackgroundService.cs](backend/DailyChessPuzzleApi/Services/DailyPuzzleBackgroundService.cs) | DailyPuzzleBackgroundService | [HostedWorkerTests.cs](backend/DailyChessPuzzleApi.Tests/HostedWorkerTests.cs) | Eklendi: UTC tarihiyle başlatma ve beklerken kapatma. |
| [DailyPuzzleScoreCalculator.cs](backend/DailyChessPuzzleApi/Services/DailyPuzzleScoreCalculator.cs) | DailyPuzzleScoreCalculator | [DailyPuzzleScoreCalculatorTests.cs](backend/DailyChessPuzzleApi.Tests/DailyPuzzleScoreCalculatorTests.cs) | Kısmi statik kanıt. Testte kullanılan yollar aşağıdaki senaryo dizininde. |
| [DailyPuzzleService.cs](backend/DailyChessPuzzleApi/Services/DailyPuzzleService.cs) | DailyPuzzleService | [DailyPuzzleAssignmentTests.cs](backend/DailyChessPuzzleApi.Tests/DailyPuzzleAssignmentTests.cs) | Eklendi: Artık gün, iki kitle, tekrar çağrı, pasif havuz ve tükenme. |
| [GameSessionOperationFingerprint.cs](backend/DailyChessPuzzleApi/Services/Games/GameSessionOperationFingerprint.cs) | GameSessionOperationFingerprint | [GameSessionOperationFingerprintTests.cs](backend/DailyChessPuzzleApi.Tests/GameSessionOperationFingerprintTests.cs) | Kısmi statik kanıt. Testte kullanılan yollar aşağıdaki senaryo dizininde. |
| [GameSessionRecoveryService.cs](backend/DailyChessPuzzleApi/Services/Games/GameSessionRecoveryService.cs) | GameSessionRecoveryService | [PuzzleCacheHttpIntegrationTests.cs](backend/DailyChessPuzzleApi.Tests/PuzzleCacheHttpIntegrationTests.cs) | Kısmi statik kanıt. Testte kullanılan yollar aşağıdaki senaryo dizininde. |
| [GameSessionRedisKeys.cs](backend/DailyChessPuzzleApi/Services/Games/GameSessionRedisKeys.cs) | GameSessionRedisKeys | [RedisGameSessionFailoverTests.cs](backend/DailyChessPuzzleApi.Tests/RedisGameSessionFailoverTests.cs), [RedisGameSessionStoreTests.cs](backend/DailyChessPuzzleApi.Tests/RedisGameSessionStoreTests.cs) | Kısmi statik kanıt. Testte kullanılan yollar aşağıdaki senaryo dizininde. |
| [IGameSessionStore.cs](backend/DailyChessPuzzleApi/Services/Games/IGameSessionStore.cs) | IGameSessionStore | [PuzzleCacheHttpIntegrationTests.cs](backend/DailyChessPuzzleApi.Tests/PuzzleCacheHttpIntegrationTests.cs) | Sözleşme veya veri taşıyıcı. Davranış çağıran servis/HTTP sözleşmesiyle değerlendirilir. |
| [IPuzzleCacheService.cs](backend/DailyChessPuzzleApi/Services/Games/IPuzzleCacheService.cs) | IPuzzleCacheService | [PuzzleCacheHttpIntegrationTests.cs](backend/DailyChessPuzzleApi.Tests/PuzzleCacheHttpIntegrationTests.cs) | Sözleşme veya veri taşıyıcı. Davranış çağıran servis/HTTP sözleşmesiyle değerlendirilir. |
| [PuzzleCacheService.cs](backend/DailyChessPuzzleApi/Services/Games/PuzzleCacheService.cs) | PuzzleCacheService | [PuzzleCacheServiceTests.cs](backend/DailyChessPuzzleApi.Tests/PuzzleCacheServiceTests.cs), [PuzzleCacheExpirationTests.cs](backend/DailyChessPuzzleApi.Tests/PuzzleCacheExpirationTests.cs) | Kısmi statik kanıt. Testte kullanılan yollar aşağıdaki senaryo dizininde. |
| [PuzzleMoveValidator.cs](backend/DailyChessPuzzleApi/Services/Games/PuzzleMoveValidator.cs) | PuzzleMoveValidator | [PuzzleMoveValidatorTests.cs](backend/DailyChessPuzzleApi.Tests/PuzzleMoveValidatorTests.cs) | Kısmi statik kanıt. Testte kullanılan yollar aşağıdaki senaryo dizininde. |
| [RedisGameSessionStore.cs](backend/DailyChessPuzzleApi/Services/Games/RedisGameSessionStore.cs) | RedisGameSessionStore | [RedisOperationBudgetTests.cs](backend/DailyChessPuzzleApi.Tests/RedisOperationBudgetTests.cs), [RedisGameSessionStoreTests.cs](backend/DailyChessPuzzleApi.Tests/RedisGameSessionStoreTests.cs) | Eklendi: Limitte replay, boyut reddinde sürümün ve bütçenin korunması. |
| [GoogleTokenValidator.cs](backend/DailyChessPuzzleApi/Services/GoogleTokenValidator.cs) | GoogleTokenValidator | [ExternalIdentityConfigurationTests.cs](backend/DailyChessPuzzleApi.Tests/ExternalIdentityConfigurationTests.cs) | Eklendi: Eksik audience ve iptal. |
| [IAuthService.cs](backend/DailyChessPuzzleApi/Services/Interfaces/IAuthService.cs) | IAuthService | [TokenVersionHttpIntegrationTests.cs](backend/DailyChessPuzzleApi.Tests/TokenVersionHttpIntegrationTests.cs), [PuzzleCacheHttpIntegrationTests.cs](backend/DailyChessPuzzleApi.Tests/PuzzleCacheHttpIntegrationTests.cs) | Sözleşme veya veri taşıyıcı. Davranış çağıran servis/HTTP sözleşmesiyle değerlendirilir. |
| [IDailyPuzzleService.cs](backend/DailyChessPuzzleApi/Services/Interfaces/IDailyPuzzleService.cs) | IDailyPuzzleService | [ProfileAchievementOptimizationTests.cs](backend/DailyChessPuzzleApi.Tests/ProfileAchievementOptimizationTests.cs), [PostgresPuzzleServiceTests.cs](backend/DailyChessPuzzleApi.Tests/PostgresPuzzleServiceTests.cs) | Sözleşme veya veri taşıyıcı. Davranış çağıran servis/HTTP sözleşmesiyle değerlendirilir. |
| [IEmailSender.cs](backend/DailyChessPuzzleApi/Services/Interfaces/IEmailSender.cs) | IEmailSender | [AuthServiceIntegrationTests.cs](backend/DailyChessPuzzleApi.Tests/AuthServiceIntegrationTests.cs) | Sözleşme veya veri taşıyıcı. Davranış çağıran servis/HTTP sözleşmesiyle değerlendirilir. |
| [IGoogleTokenValidator.cs](backend/DailyChessPuzzleApi/Services/Interfaces/IGoogleTokenValidator.cs) | IGoogleTokenValidator | [AccountDeletionHttpIntegrationTests.cs](backend/DailyChessPuzzleApi.Tests/AccountDeletionHttpIntegrationTests.cs), [AuthServiceIntegrationTests.cs](backend/DailyChessPuzzleApi.Tests/AuthServiceIntegrationTests.cs) | Sözleşme veya veri taşıyıcı. Davranış çağıran servis/HTTP sözleşmesiyle değerlendirilir. |
| [ILeaderboardCacheService.cs](backend/DailyChessPuzzleApi/Services/Interfaces/ILeaderboardCacheService.cs) | ILeaderboardCacheService | [LeaderboardEndToEndIntegrationTests.cs](backend/DailyChessPuzzleApi.Tests/LeaderboardEndToEndIntegrationTests.cs), [LeaderboardOutboxIntegrationTests.cs](backend/DailyChessPuzzleApi.Tests/LeaderboardOutboxIntegrationTests.cs) | Sözleşme veya veri taşıyıcı. Davranış çağıran servis/HTTP sözleşmesiyle değerlendirilir. |
| [ILeaderboardOutboxService.cs](backend/DailyChessPuzzleApi/Services/Interfaces/ILeaderboardOutboxService.cs) | ILeaderboardOutboxService | [HostedWorkerTests.cs](backend/DailyChessPuzzleApi.Tests/HostedWorkerTests.cs) | Sözleşme veya veri taşıyıcı. Davranış çağıran servis/HTTP sözleşmesiyle değerlendirilir. |
| [ILeaderboardPublisher.cs](backend/DailyChessPuzzleApi/Services/Interfaces/ILeaderboardPublisher.cs) | ILeaderboardPublisher | [LeaderboardOutboxIntegrationTests.cs](backend/DailyChessPuzzleApi.Tests/LeaderboardOutboxIntegrationTests.cs), [LeaderboardEndToEndIntegrationTests.cs](backend/DailyChessPuzzleApi.Tests/LeaderboardEndToEndIntegrationTests.cs) | Sözleşme veya veri taşıyıcı. Davranış çağıran servis/HTTP sözleşmesiyle değerlendirilir. |
| [ILeaderboardService.cs](backend/DailyChessPuzzleApi/Services/Interfaces/ILeaderboardService.cs) | ILeaderboardService | — | Sözleşme veya veri taşıyıcı. Davranış çağıran servis/HTTP sözleşmesiyle değerlendirilir. |
| [IPublicIdService.cs](backend/DailyChessPuzzleApi/Services/Interfaces/IPublicIdService.cs) | IPublicIdService | — | Sözleşme veya veri taşıyıcı. Davranış çağıran servis/HTTP sözleşmesiyle değerlendirilir. |
| [IPuzzleService.cs](backend/DailyChessPuzzleApi/Services/Interfaces/IPuzzleService.cs) | IPuzzleService | — | Sözleşme veya veri taşıyıcı. Davranış çağıran servis/HTTP sözleşmesiyle değerlendirilir. |
| [IScoringService.cs](backend/DailyChessPuzzleApi/Services/Interfaces/IScoringService.cs) | IScoringService | — | Sözleşme veya veri taşıyıcı. Davranış çağıran servis/HTTP sözleşmesiyle değerlendirilir. |
| [LeaderboardCacheService.cs](backend/DailyChessPuzzleApi/Services/LeaderboardCacheService.cs) | LeaderboardCacheService | [LeaderboardRedisIntegrationTests.cs](backend/DailyChessPuzzleApi.Tests/LeaderboardRedisIntegrationTests.cs) | Kısmi statik kanıt. Testte kullanılan yollar aşağıdaki senaryo dizininde. |
| [LeaderboardOutboxBackgroundService.cs](backend/DailyChessPuzzleApi/Services/LeaderboardOutboxBackgroundService.cs) | LeaderboardOutboxBackgroundService | [HostedWorkerTests.cs](backend/DailyChessPuzzleApi.Tests/HostedWorkerTests.cs) | Eklendi: Partileri tüketme ve temizlik. |
| [LeaderboardOutboxService.cs](backend/DailyChessPuzzleApi/Services/LeaderboardOutboxService.cs) | LeaderboardOutboxService | [LeaderboardOutboxIntegrationTests.cs](backend/DailyChessPuzzleApi.Tests/LeaderboardOutboxIntegrationTests.cs), [LeaderboardEndToEndIntegrationTests.cs](backend/DailyChessPuzzleApi.Tests/LeaderboardEndToEndIntegrationTests.cs) | Kısmi statik kanıt. Testte kullanılan yollar aşağıdaki senaryo dizininde. |
| [LeaderboardOutboxSignal.cs](backend/DailyChessPuzzleApi/Services/LeaderboardOutboxSignal.cs) | LeaderboardOutboxSignal | [OutboxSignalTests.cs](backend/DailyChessPuzzleApi.Tests/OutboxSignalTests.cs), [HostedWorkerTests.cs](backend/DailyChessPuzzleApi.Tests/HostedWorkerTests.cs) | Eklendi: Bildirim birleştirme ve iptal. |
| [LeaderboardPublisher.cs](backend/DailyChessPuzzleApi/Services/LeaderboardPublisher.cs) | LeaderboardPublisher | [LeaderboardSignalRIntegrationTests.cs](backend/DailyChessPuzzleApi.Tests/LeaderboardSignalRIntegrationTests.cs) | Kısmi statik kanıt. Testte kullanılan yollar aşağıdaki senaryo dizininde. |
| [LeaderboardService.cs](backend/DailyChessPuzzleApi/Services/LeaderboardService.cs) | LeaderboardService | [LeaderboardCountryIntegrationTests.cs](backend/DailyChessPuzzleApi.Tests/LeaderboardCountryIntegrationTests.cs), [LeaderboardServiceValidationTests.cs](backend/DailyChessPuzzleApi.Tests/LeaderboardServiceValidationTests.cs) | Kısmi statik kanıt. Testte kullanılan yollar aşağıdaki senaryo dizininde. |
| [ProfileProgression.cs](backend/DailyChessPuzzleApi/Services/ProfileProgression.cs) | ProfileProgression | [ProfileProgressionTests.cs](backend/DailyChessPuzzleApi.Tests/ProfileProgressionTests.cs), [ProfileStatisticsIntegrationTests.cs](backend/DailyChessPuzzleApi.Tests/ProfileStatisticsIntegrationTests.cs) | Kısmi statik kanıt. Testte kullanılan yollar aşağıdaki senaryo dizininde. |
| [PublicIdService.cs](backend/DailyChessPuzzleApi/Services/PublicIdService.cs) | PublicIdService | [LeaderboardCountryIntegrationTests.cs](backend/DailyChessPuzzleApi.Tests/LeaderboardCountryIntegrationTests.cs) | Eklendi: Kimlik ve anahtar izolasyonu. |
| [PuzzleDifficulty.cs](backend/DailyChessPuzzleApi/Services/PuzzleDifficulty.cs) | PuzzleDifficulty | [ProfileProgressionTests.cs](backend/DailyChessPuzzleApi.Tests/ProfileProgressionTests.cs) | Kısmi statik kanıt. Testte kullanılan yollar aşağıdaki senaryo dizininde. |
| [PuzzleService.GameSessions.cs](backend/DailyChessPuzzleApi/Services/PuzzleService.GameSessions.cs) | PuzzleService | [PostgresPuzzleServiceTests.cs](backend/DailyChessPuzzleApi.Tests/PostgresPuzzleServiceTests.cs), [LeaderboardEndToEndIntegrationTests.cs](backend/DailyChessPuzzleApi.Tests/LeaderboardEndToEndIntegrationTests.cs) | Kısmi statik kanıt. Testte kullanılan yollar aşağıdaki senaryo dizininde. |
| [PuzzleService.cs](backend/DailyChessPuzzleApi/Services/PuzzleService.cs) | PuzzleService | [PostgresPuzzleServiceTests.cs](backend/DailyChessPuzzleApi.Tests/PostgresPuzzleServiceTests.cs), [LeaderboardEndToEndIntegrationTests.cs](backend/DailyChessPuzzleApi.Tests/LeaderboardEndToEndIntegrationTests.cs) | Kısmi statik kanıt. Testte kullanılan yollar aşağıdaki senaryo dizininde. |
| [RefreshTokenCleanupBackgroundService.cs](backend/DailyChessPuzzleApi/Services/RefreshTokenCleanupBackgroundService.cs) | RefreshTokenCleanupBackgroundService | [RefreshTokenCleanupTests.cs](backend/DailyChessPuzzleApi.Tests/RefreshTokenCleanupTests.cs) | Eklendi: Süresi dolan token silinir, geçerli ve döndürülmüş token geçmişi korunur.. |
| [ScoringService.cs](backend/DailyChessPuzzleApi/Services/ScoringService.cs) | ScoringService | [ScoringServiceTests.cs](backend/DailyChessPuzzleApi.Tests/ScoringServiceTests.cs) | Kısmi statik kanıt. Testte kullanılan yollar aşağıdaki senaryo dizininde. |
| [SmtpEmailSender.cs](backend/DailyChessPuzzleApi/Services/SmtpEmailSender.cs) | SmtpEmailSender | [ExternalIdentityConfigurationTests.cs](backend/DailyChessPuzzleApi.Tests/ExternalIdentityConfigurationTests.cs) | Eklendi: Eksik host/gönderici ile iki e-posta yolu. |
| [StreakCalculator.cs](backend/DailyChessPuzzleApi/Services/StreakCalculator.cs) | StreakResult | [ProfileProgressionTests.cs](backend/DailyChessPuzzleApi.Tests/ProfileProgressionTests.cs) | Kısmi statik kanıt. Testte kullanılan yollar aşağıdaki senaryo dizininde. |
| [TokenVersionValidator.cs](backend/DailyChessPuzzleApi/Services/TokenVersionValidator.cs) | TokenVersionValidator | [TokenVersionHttpIntegrationTests.cs](backend/DailyChessPuzzleApi.Tests/TokenVersionHttpIntegrationTests.cs) | Kısmi statik kanıt. Testte kullanılan yollar aşağıdaki senaryo dizininde. |
| [UserStreakService.cs](backend/DailyChessPuzzleApi/Services/UserStreakService.cs) | UserStreakService | [UserStreakOptimizationTests.cs](backend/DailyChessPuzzleApi.Tests/UserStreakOptimizationTests.cs), [PostgresPuzzleServiceTests.cs](backend/DailyChessPuzzleApi.Tests/PostgresPuzzleServiceTests.cs) | Kısmi statik kanıt. Testte kullanılan yollar aşağıdaki senaryo dizininde. |
| [GameSessionSettings.cs](backend/DailyChessPuzzleApi/Settings/GameSessionSettings.cs) | GameSessionSettings | [RedisOperationBudgetTests.cs](backend/DailyChessPuzzleApi.Tests/RedisOperationBudgetTests.cs), [RedisGameSessionStoreTests.cs](backend/DailyChessPuzzleApi.Tests/RedisGameSessionStoreTests.cs) | Sözleşme veya veri taşıyıcı. Davranış çağıran servis/HTTP sözleşmesiyle değerlendirilir. |
| [JwtSettings.cs](backend/DailyChessPuzzleApi/Settings/JwtSettings.cs) | JwtSettings | [AuthServiceIntegrationTests.cs](backend/DailyChessPuzzleApi.Tests/AuthServiceIntegrationTests.cs) | Sözleşme veya veri taşıyıcı. Davranış çağıran servis/HTTP sözleşmesiyle değerlendirilir. |
| [LeaderboardSettings.cs](backend/DailyChessPuzzleApi/Settings/LeaderboardSettings.cs) | LeaderboardSettings | [LeaderboardServiceValidationTests.cs](backend/DailyChessPuzzleApi.Tests/LeaderboardServiceValidationTests.cs), [LeaderboardCountryIntegrationTests.cs](backend/DailyChessPuzzleApi.Tests/LeaderboardCountryIntegrationTests.cs) | Sözleşme veya veri taşıyıcı. Davranış çağıran servis/HTTP sözleşmesiyle değerlendirilir. |
| [PublicIdSettings.cs](backend/DailyChessPuzzleApi/Settings/PublicIdSettings.cs) | PublicIdSettings | [LeaderboardCountryIntegrationTests.cs](backend/DailyChessPuzzleApi.Tests/LeaderboardCountryIntegrationTests.cs) | Sözleşme veya veri taşıyıcı. Davranış çağıran servis/HTTP sözleşmesiyle değerlendirilir. |
| [PuzzleCacheSettings.cs](backend/DailyChessPuzzleApi/Settings/PuzzleCacheSettings.cs) | PuzzleCacheSettings | [PuzzleCacheSettingsTests.cs](backend/DailyChessPuzzleApi.Tests/PuzzleCacheSettingsTests.cs), [PuzzleCacheServiceTests.cs](backend/DailyChessPuzzleApi.Tests/PuzzleCacheServiceTests.cs) | Sözleşme veya veri taşıyıcı. Davranış çağıran servis/HTTP sözleşmesiyle değerlendirilir. |
| [ScoringSettings.cs](backend/DailyChessPuzzleApi/Settings/ScoringSettings.cs) | ScoringSettings | [ScoringSettingsValidatorTests.cs](backend/DailyChessPuzzleApi.Tests/ScoringSettingsValidatorTests.cs) | Sözleşme veya veri taşıyıcı. Davranış çağıran servis/HTTP sözleşmesiyle değerlendirilir. |
| [ScoringSettingsValidator.cs](backend/DailyChessPuzzleApi/Settings/ScoringSettingsValidator.cs) | ScoringSettingsValidator | [ScoringSettingsValidatorTests.cs](backend/DailyChessPuzzleApi.Tests/ScoringSettingsValidatorTests.cs) | Kısmi statik kanıt. Testte kullanılan yollar aşağıdaki senaryo dizininde. |
| [ServiceCollectionExtensions.cs](backend/ReusableCaching/Extensions/ServiceCollectionExtensions.cs) | ServiceCollectionExtensions | — | Eklendi: Geçersiz sağlayıcı ve eksik Redis bağlantısı. |
| [ICacheService.cs](backend/ReusableCaching/Interfaces/ICacheService.cs) | ICacheService | — | Sözleşme veya veri taşıyıcı. Davranış çağıran servis/HTTP sözleşmesiyle değerlendirilir. |
| [CacheSettings.cs](backend/ReusableCaching/Models/CacheSettings.cs) | CacheSettings | [MemoryCacheServiceTests.cs](backend/DailyChessPuzzleApi.Tests/MemoryCacheServiceTests.cs), [CacheRegistrationTests.cs](backend/DailyChessPuzzleApi.Tests/CacheRegistrationTests.cs) | Sözleşme veya veri taşıyıcı. Davranış çağıran servis/HTTP sözleşmesiyle değerlendirilir. |
| [MemoryCacheService.cs](backend/ReusableCaching/Services/MemoryCacheService.cs) | MemoryCacheService | [MemoryCacheServiceTests.cs](backend/DailyChessPuzzleApi.Tests/MemoryCacheServiceTests.cs) | Eklendi: Anahtar bazında güncelleme ve silme. |
| [RedisCacheService.cs](backend/ReusableCaching/Services/RedisCacheService.cs) | RedisCacheService | [CacheRegistrationTests.cs](backend/DailyChessPuzzleApi.Tests/CacheRegistrationTests.cs) | Eklendi: Serileştirme, silme ve cache miss. |

### Test dosyalarının davranış dizini

Dosya başına test bildirimleri aşağıda verilmiştir. Parametreli satırlar ve döngüler koşu sonucunda birden fazla vakaya dönüşebilir. Fixture ve yardımcılar vaka sayısına dahil edilmedi.

<details><summary>AccountDeletionHttpIntegrationTests.cs · 22 bildirim</summary>

[Test dosyası](backend/DailyChessPuzzleApi.Tests/AccountDeletionHttpIntegrationTests.cs)

- Anonymous_deletion_is_rejected
- Password_account_requires_password_even_with_google_token
- Correct_password_deletes_account_and_revokes_tokens_and_queues_removal
- Sixth_deletion_request_is_rate_limited_without_blocking_other_user
- Google_only_deletion_requires_matching_recent_authentication
- Removal_clears_redis_notifies_signalr_and_ignores_late_update
- Archive_rows_are_deleted_only_for_target_user
- Failed_user_delete_rolls_back_scores_and_tokens
- Account_deletion_removes_only_target_user_profile_progress_and_achievements
- Concurrent_account_deletion_preserves_data_integrity
- Account_deletion_DailyStart_DeletionFirst
- Account_deletion_DailyStart_PuzzleFirst
- Account_deletion_DailyStart_Simultaneous
- Account_deletion_DailyCompletion_DeletionFirst
- Account_deletion_DailyCompletion_PuzzleFirst
- Account_deletion_DailyCompletion_Simultaneous
- Account_deletion_BonusStart_DeletionFirst
- Account_deletion_BonusStart_PuzzleFirst
- Account_deletion_BonusStart_Simultaneous
- Account_deletion_BonusCompletion_DeletionFirst
- Account_deletion_BonusCompletion_PuzzleFirst
- Account_deletion_BonusCompletion_Simultaneous

</details>

<details><summary>AuthServiceIntegrationTests.cs · 39 bildirim</summary>

[Test dosyası](backend/DailyChessPuzzleApi.Tests/AuthServiceIntegrationTests.cs)

- Registration_verification_login_and_refresh_rotation_work_as_one_flow
- Concurrent_refresh_reuse_revokes_the_family
- Different_token_families_can_refresh_independently
- Logout_with_rotated_token_revokes_only_its_family
- Concurrent_refresh_and_logout_leave_no_active_family_token
- Password_change_revokes_all_refresh_families
- Concurrent_refresh_and_password_change_leave_no_active_old_session
- Concurrent_reuse_in_two_families_increments_version_twice
- Jwt_version_claim_matches_current_user_version_after_password_change
- Concurrent_login_and_password_change_leave_no_active_old_session
- Old_password_cannot_create_session_after_password_change
- Concurrent_set_password_allows_only_one_success
- Concurrent_google_login_and_password_change_preserve_session_consistency
- Concurrent_google_login_requests_cannot_take_over_unverified_account
- Google_link_rejects_old_password_when_changed_during_validation
- Rejected_google_takeover_preserves_old_refresh_token
- Concurrent_authorized_google_links_are_idempotent
- Google_login_cannot_take_over_verified_unlinked_account
- Concurrent_registration_with_same_email_allows_only_one_user
- Concurrent_registration_with_same_username_allows_only_one_user
- Concurrent_registration_with_different_username_casing_allows_only_one_user
- Sequential_registration_rejects_username_with_different_casing
- Concurrent_registration_of_distinct_users_succeeds
- Database_rejects_usernames_that_differ_only_by_case
- Concurrent_first_google_login_creates_only_one_user
- Concurrent_google_registrations_with_same_username_prefix_create_distinct_users
- Concurrent_password_registration_and_google_registration_preserve_single_account
- Concurrent_different_google_subjects_with_same_email_cannot_create_two_accounts
- Concurrent_google_link_and_new_google_registration_preserve_unique_google_identity
- Registration_trims_username_and_rejects_duplicate
- Registration_validates_username_length_after_trim
- Registration_username_comparison_matches_postgres_in_all_tested_cultures
- Google_username_generation_matches_postgres_under_turkish_culture
- Registration_ignores_supplied_country_code
- New_google_user_has_no_country
- Password_login_preserves_existing_country
- Google_login_preserves_existing_country
- Password_reset_consumes_the_code_and_revokes_prior_sessions
- Fifth_incorrect_reset_code_invalidates_the_challenge_without_changing_password

</details>

<details><summary>CacheRegistrationTests.cs · 2 bildirim</summary>

[Test dosyası](backend/DailyChessPuzzleApi.Tests/CacheRegistrationTests.cs)

- Invalid_provider_or_missing_endpoint_is_rejected
- Redis_provider_round_trips_typed_values_and_removes_only_its_key

</details>

<details><summary>CountryCodeHelperTests.cs · 1 bildirim</summary>

[Test dosyası](backend/DailyChessPuzzleApi.Tests/CountryCodeHelperTests.cs)

- Only_supported_two_letter_ASCII_codes_normalize

</details>

<details><summary>CountryUpdateHttpIntegrationTests.cs · 21 bildirim</summary>

[Test dosyası](backend/DailyChessPuzzleApi.Tests/CountryUpdateHttpIntegrationTests.cs)

- FirstCountryAssignment_ShouldSucceed
- SameCountry_ShouldNotChangeTimestamps
- CountryChangesWithoutCooldown_ShouldSucceed
- ChangeAfter24Hours_ShouldSucceed
- LegacyUserWithoutTimestamp_ShouldChangeCountry
- LowercaseCountry_ShouldBeNormalized
- InvalidIsoCountry_ShouldBeRejected
- EmptyCountry_ShouldBeRejected
- NullCountry_ShouldBeRejected
- UnauthenticatedRequest_ShouldBeRejected
- ConcurrentDifferentCountries_BothShouldSucceed
- ConcurrentSameCountry_BothShouldSucceed
- Concurrent_country_change_and_daily_start_preserve_session_country
- Concurrent_country_change_and_daily_completion_preserve_original_country
- Daily_replay_after_country_change_does_not_create_second_score
- Concurrent_country_change_and_bonus_start_preserve_assignment_country
- Concurrent_country_change_and_bonus_completion_preserve_original_country
- Concurrent_country_change_and_repeated_bonus_submission_create_single_score
- Expired_bonus_after_country_change_preserves_original_country
- Repeated_expired_bonus_submission_after_country_change_does_not_create_score
- Solved_bonus_submitted_after_expiration_and_country_change_preserves_score

</details>

<details><summary>DailyPuzzleAssignmentTests.cs · 2 bildirim</summary>

[Test dosyası](backend/DailyChessPuzzleApi.Tests/DailyPuzzleAssignmentTests.cs)

- Assigns_one_unused_active_puzzle_per_audience_and_day_even_on_retry
- Empty_pool_reports_failure_and_does_not_create_assignments

</details>

<details><summary>DailyPuzzleScoreCalculatorTests.cs · 1 bildirim</summary>

[Test dosyası](backend/DailyChessPuzzleApi.Tests/DailyPuzzleScoreCalculatorTests.cs)

- Calculate_applies_server_scoring_rules

</details>

<details><summary>DependencyHealthTests.cs · 2 bildirim</summary>

[Test dosyası](backend/DailyChessPuzzleApi.Tests/DependencyHealthTests.cs)

- PostgreSQL_readiness_uses_the_disposable_database
- Redis_readiness_reports_latency_from_the_test_connection

</details>

<details><summary>ExternalIdentityConfigurationTests.cs · 2 bildirim</summary>

[Test dosyası](backend/DailyChessPuzzleApi.Tests/ExternalIdentityConfigurationTests.cs)

- Google_validation_requires_an_audience_and_honors_early_cancellation
- Both_email_challenges_report_unconfigured_delivery_before_opening_a_connection

</details>

<details><summary>GameSessionOperationFingerprintTests.cs · 2 bildirim</summary>

[Test dosyası](backend/DailyChessPuzzleApi.Tests/GameSessionOperationFingerprintTests.cs)

- Equivalent_moves_share_a_fingerprint_across_request_ids
- Invalid_requests_cannot_create_operation_records

</details>

<details><summary>HealthControllerTests.cs · 1 bildirim</summary>

[Test dosyası](backend/DailyChessPuzzleApi.Tests/HealthControllerTests.cs)

- Readiness_filters_checks_and_public_failure_hides_diagnostics

</details>

<details><summary>HostedWorkerTests.cs · 2 bildirim</summary>

[Test dosyası](backend/DailyChessPuzzleApi.Tests/HostedWorkerTests.cs)

- Daily_worker_assigns_the_current_UTC_date_and_stops_during_the_wait
- Outbox_worker_drains_pending_batches_and_runs_one_cleanup_per_day

</details>

<details><summary>LeaderboardCountryIntegrationTests.cs · 5 bildirim</summary>

[Test dosyası](backend/DailyChessPuzzleApi.Tests/LeaderboardCountryIntegrationTests.cs)

- Global_leaderboard_includes_all_country_scores
- Country_leaderboards_preserve_independent_scores
- Country_change_does_not_move_historical_scores
- Custom_range_filters_scores_by_original_country
- Custom_range_excludes_attempts_outside_selected_dates

</details>

<details><summary>LeaderboardEndToEndIntegrationTests.cs · 3 bildirim</summary>

[Test dosyası](backend/DailyChessPuzzleApi.Tests/LeaderboardEndToEndIntegrationTests.cs)

- Daily_completion_updates_postgres_redis_and_signalr_once
- Daily_and_bonus_scores_remain_independent_across_countries
- Countryless_completion_updates_only_global_leaderboard

</details>

<details><summary>LeaderboardOutboxIntegrationTests.cs · 2 bildirim</summary>

[Test dosyası](backend/DailyChessPuzzleApi.Tests/LeaderboardOutboxIntegrationTests.cs)

- Pending_delivery_updates_postgres_and_cache_then_completes_once
- Country_deliveries_preserve_separate_scores_and_global_total

</details>

<details><summary>LeaderboardRedisIntegrationTests.cs · 4 bildirim</summary>

[Test dosyası](backend/DailyChessPuzzleApi.Tests/LeaderboardRedisIntegrationTests.cs)

- Global_and_country_scores_are_stored_independently
- New_country_score_does_not_modify_previous_country
- Score_without_country_updates_only_global_cache
- Daily_cache_versions_are_independent_by_country

</details>

<details><summary>LeaderboardRedisRevisionTests.cs · 7 bildirim</summary>

[Test dosyası](backend/DailyChessPuzzleApi.Tests/LeaderboardRedisRevisionTests.cs)

- Older_revision_cannot_overwrite_newer_score
- Equal_revision_cannot_update_score_or_version
- Revisions_are_independent_between_countries
- Cache_rebuild_preserves_newer_live_revision
- Removed_score_cannot_be_restored_by_old_revision
- Cache_rebuild_preserves_removal_tombstone
- Custom_range_caches_preserve_country_score_isolation

</details>

<details><summary>LeaderboardServiceValidationTests.cs · 3 bildirim</summary>

[Test dosyası](backend/DailyChessPuzzleApi.Tests/LeaderboardServiceValidationTests.cs)

- Rejects_unknown_period_with_stable_error_code
- Rejects_custom_ranges_longer_than_92_days
- Rejects_limits_above_configured_maximum

</details>

<details><summary>LeaderboardSignalRIntegrationTests.cs · 5 bildirim</summary>

[Test dosyası](backend/DailyChessPuzzleApi.Tests/LeaderboardSignalRIntegrationTests.cs)

- SignalR_connection_should_succeed
- Global_notification_reaches_global_and_country_subscribers
- Country_notification_reaches_only_matching_country_subscribers
- Leaving_country_group_stops_country_and_global_notifications
- Leaderboard_period_subscriptions_are_independent

</details>

<details><summary>LichessPuzzleImporterTests.cs · 1 bildirim</summary>

[Test dosyası](backend/DailyChessPuzzleApi.Tests/LichessPuzzleImporterTests.cs)

- Import_ignores_invalid_ratings_and_duplicates_across_files

</details>

<details><summary>MemoryCacheServiceTests.cs · 1 bildirim</summary>

[Test dosyası](backend/DailyChessPuzzleApi.Tests/MemoryCacheServiceTests.cs)

- Replacement_and_removal_only_affect_the_requested_key

</details>

<details><summary>OutboxSignalTests.cs · 1 bildirim</summary>

[Test dosyası](backend/DailyChessPuzzleApi.Tests/OutboxSignalTests.cs)

- Burst_of_notifications_wakes_one_waiter_and_cancellation_does_not_consume_the_next_signal

</details>

<details><summary>PostgresPuzzleServiceTests.cs · 36 bildirim</summary>

[Test dosyası](backend/DailyChessPuzzleApi.Tests/PostgresPuzzleServiceTests.cs)

- Guest_reset_is_owner_scoped_and_duplicate_requests_cannot_reset_the_next_session
- Guest_session_resumes_counts_wrong_moves_and_finalizes_once
- Registered_completion_creates_score_outbox_and_bonus_assignment
- Concurrent_registered_session_starts_create_only_one_session
- Concurrent_registered_completions_create_only_one_attempt
- Concurrent_correct_moves_do_not_penalize_duplicate_request
- Concurrent_hint_and_move_preserve_session_state
- Concurrent_bonus_starts_preserve_single_assignment
- Concurrent_bonus_completions_create_only_one_bonus_attempt
- Future_move_index_is_rejected_without_changing_session
- Stale_move_index_returns_current_state_without_penalty
- Wrong_move_at_current_index_is_penalized
- Concurrent_bonus_moves_do_not_penalize_duplicate_request
- Repeated_final_bonus_move_preserves_completion_time
- Repeated_bonus_submission_returns_original_score
- Daily_session_preserves_country_after_country_change
- Daily_session_without_country_remains_global_only
- Guest_session_has_no_country_or_leaderboard_outbox
- Bonus_country_is_captured_at_start_not_assignment
- Bonus_session_preserves_country_after_country_change
- Bonus_session_without_country_remains_global_only
- Daily_and_bonus_scores_remain_in_separate_countries
- Registered_daily_completion_unlocks_expected_achievements
- Registered_bonus_completion_unlocks_expected_achievements
- Guest_completion_does_not_award_profile_progress_or_achievements
- Repeated_daily_completion_preserves_original_achievements
- Repeated_bonus_submission_preserves_original_achievements
- New_daily_session_does_not_award_duplicate_xp_or_achievements
- Achievement_insert_failure_rolls_back_daily_completion
- Achievement_insert_failure_rolls_back_bonus_completion
- Unlocked_achievements_remain_after_progress_is_removed
- Database_rejects_duplicate_user_achievement
- Daily_completion_awards_seven_day_reward_at_first_threshold
- Daily_completion_awards_thirty_day_reward_at_first_threshold
- Seven_day_reward_is_awarded_once_across_separate_streaks
- Thirty_day_reward_is_awarded_once_across_separate_streaks

</details>

<details><summary>ProfileAchievementMigrationTests.cs · 6 bildirim</summary>

[Test dosyası](backend/DailyChessPuzzleApi.Tests/ProfileAchievementMigrationTests.cs)

- Empty_database_migrates_successfully
- Historical_attempts_backfill_xp_and_exclude_guests
- Out_of_order_daily_dates_unlock_streak_only_when_gap_is_filled
- All_thirty_achievements_are_backfilled_with_first_unlock_dates
- Seven_day_milestone_contributes_to_xp_achievement
- Streak_migration_backfills_first_rewards_and_latest_run

</details>

<details><summary>ProfileAchievementOptimizationTests.cs · 6 bildirim</summary>

[Test dosyası](backend/DailyChessPuzzleApi.Tests/ProfileAchievementOptimizationTests.cs)

- All_achievements_unlocked_skips_statistics_query
- Early_exit_preserves_daily_xp_and_streak
- Early_exit_preserves_bonus_xp
- Missing_achievement_executes_statistics_query
- Unknown_achievement_does_not_trigger_early_exit
- Early_exit_preserves_original_unlock_timestamps

</details>

<details><summary>ProfileDataIntegrityMigrationTests.cs · 13 bildirim</summary>

[Test dosyası](backend/DailyChessPuzzleApi.Tests/ProfileDataIntegrityMigrationTests.cs)

- Migration_preserves_valid_historical_data
- Migration_rejects_invalid_progress_kind
- Migration_rejects_non_positive_xp
- Migration_rejects_invalid_difficulty_bonus
- Migration_rejects_negative_wrong_moves
- Migration_rejects_duplicate_daily_progress
- Migration_rejects_duplicate_bonus_progress
- Migration_rejects_mismatched_attempt_owner
- Migration_rejects_progress_for_guest_attempt
- Migration_rejects_invalid_achievement_identifier
- Failed_migration_can_be_retried_after_data_correction
- Down_migration_preserves_data_and_removes_constraints
- Integrity_migration_supports_down_and_up_cycle

</details>

<details><summary>ProfileDataIntegrityTests.cs · 20 bildirim</summary>

[Test dosyası](backend/DailyChessPuzzleApi.Tests/ProfileDataIntegrityTests.cs)

- Database_rejects_invalid_progress_kind
- Database_rejects_non_positive_xp
- Database_rejects_invalid_difficulty_bonus
- Database_rejects_negative_wrong_moves
- Database_rejects_duplicate_daily_xp
- Database_rejects_duplicate_bonus_xp
- Database_allows_daily_and_bonus_xp_on_same_day
- Database_allows_same_kind_on_different_days
- Database_allows_different_users_on_same_day
- Database_rejects_duplicate_attempt_progress
- Database_rejects_progress_for_another_users_attempt
- Database_rejects_progress_for_guest_attempt
- Database_allows_progress_for_correct_attempt_owner
- Database_rejects_changing_attempt_owner_with_progress
- Deleting_attempt_cascades_to_profile_progress
- Direct_user_deletion_preserves_database_integrity
- Database_rejects_invalid_achievement_identifiers
- Database_allows_valid_achievement_identifiers
- Database_rejects_duplicate_achievement
- Database_allows_same_achievement_for_different_users

</details>

<details><summary>ProfileHistoryIndexMigrationTests.cs · 8 bildirim</summary>

[Test dosyası](backend/DailyChessPuzzleApi.Tests/ProfileHistoryIndexMigrationTests.cs)

- Migration_creates_profile_history_index
- Profile_history_index_is_valid_non_unique_btree
- Profile_history_index_has_correct_column_order
- Profile_history_index_excludes_guest_attempts
- Up_migration_preserves_existing_profile_data
- Down_migration_removes_only_profile_history_index
- Index_migration_supports_down_and_up_cycle
- Profile_history_index_matches_current_model_snapshot

</details>

<details><summary>ProfileHistoryIntegrationTests.cs · 12 bildirim</summary>

[Test dosyası](backend/DailyChessPuzzleApi.Tests/ProfileHistoryIntegrationTests.cs)

- History_uses_default_pagination
- History_clamps_non_positive_page_number
- History_clamps_non_positive_page_size
- History_limits_page_size_to_fifty
- History_limits_page_number_to_ten_thousand
- History_pages_do_not_overlap_or_omit_records
- History_orders_equal_timestamps_by_descending_id
- History_orders_by_submission_time_before_id
- History_returns_empty_page_beyond_available_records
- History_total_is_independent_of_page_size
- History_returns_zero_xp_when_progress_is_missing
- History_pagination_excludes_other_users_records

</details>

<details><summary>ProfileHttpIntegrationTests.cs · 7 bildirim</summary>

[Test dosyası](backend/DailyChessPuzzleApi.Tests/ProfileHttpIntegrationTests.cs)

- Anonymous_profile_endpoints_are_rejected
- New_user_has_empty_profile_and_complete_locked_catalog
- Daily_completion_returns_correct_profile_and_unlock_dates
- Bonus_completion_updates_profile_without_changing_daily_unlock_dates
- Profile_preserves_unlocked_achievements_after_progress_correction
- Profile_history_and_watch_are_isolated_by_user
- Profile_get_does_not_recreate_missing_achievement_or_change_progress

</details>

<details><summary>ProfileProgressionTests.cs · 35 bildirim</summary>

[Test dosyası](backend/DailyChessPuzzleApi.Tests/ProfileProgressionTests.cs)

- AwardXp_applies_base_difficulty_and_clean_play_bonus
- Difficulty_uses_shared_rating_band
- XpForLevel_returns_expected_threshold
- LevelFor_uses_progression_thresholds
- LevelProgressFor_returns_expected_fraction
- XpForLevel_rejects_invalid_levels
- XpForLevel_throws_on_numeric_overflow
- LevelFor_handles_maximum_integer_xp
- LevelProgressFor_handles_maximum_integer_xp
- Level_thresholds_are_consistent
- RankFor_uses_expected_level_thresholds
- RankFor_is_consistent_with_xp_progression
- RankFor_does_not_unlock_rank_before_xp_threshold
- Streak_empty_history_returns_zero
- Streak_single_day_respects_expiration
- Streak_restarts_after_gap_and_preserves_best
- Streak_consecutive_days_award_expected_xp
- Streak_duplicate_days_count_once
- Streak_bonus_only_does_not_start_streak
- Streak_bonus_does_not_fill_missing_daily_date
- Streak_counts_successful_solves_regardless_of_assistance
- Streak_future_only_returns_zero
- Streak_future_days_cannot_unlock_reward
- Streak_out_of_order_dates_are_sorted
- Streak_multiple_islands_preserve_longest_run
- Streak_expired_run_preserves_latest_best_and_reward
- Streak_continues_across_calendar_boundaries
- Streak_milestone_xp_uses_thresholds
- Streak_milestone_xp_rejects_negative_values
- Streak_calculator_rejects_null_history
- Stored_streak_null_returns_zero_for_all_metrics
- Stored_streak_without_last_date_returns_zero
- Stored_streak_current_respects_date
- Stored_streak_expiration_does_not_remove_rewards
- Stored_streak_update_rejects_null_context

</details>

<details><summary>ProfileRateLimitIntegrationTests.cs · 8 bildirim</summary>

[Test dosyası](backend/DailyChessPuzzleApi.Tests/ProfileRateLimitIntegrationTests.cs)

- Sixty_first_profile_request_is_rate_limited
- Profile_endpoints_share_the_same_rate_limit
- Rate_limits_are_independent_for_different_users
- Different_tokens_for_same_user_share_rate_limit
- Anonymous_requests_are_rate_limited
- Anonymous_rate_limit_does_not_block_authenticated_user
- Rate_limit_response_uses_standard_error_envelope
- Rate_limit_rejection_does_not_revoke_user_session

</details>

<details><summary>ProfileSecurityIntegrationTests.cs · 15 bildirim</summary>

[Test dosyası](backend/DailyChessPuzzleApi.Tests/ProfileSecurityIntegrationTests.cs)

- Malformed_token_is_rejected
- Expired_token_is_rejected
- Not_yet_valid_token_is_rejected
- Incorrect_signature_is_rejected
- Unsigned_token_is_rejected
- Incorrect_issuer_is_rejected
- Incorrect_audience_is_rejected
- Missing_user_id_claim_is_rejected
- Invalid_user_id_claim_is_rejected
- Zero_user_id_claim_is_rejected
- Missing_token_version_is_rejected
- Invalid_token_version_is_rejected
- Revoked_token_cannot_access_profile_endpoints
- Deleted_user_cannot_access_profile_endpoints
- Valid_token_can_access_profile_endpoints

</details>

<details><summary>ProfileStatisticsIntegrationTests.cs · 8 bildirim</summary>

[Test dosyası](backend/DailyChessPuzzleApi.Tests/ProfileStatisticsIntegrationTests.cs)

- Empty_profile_returns_zero_statistics
- Mixed_completions_return_correct_aggregate_statistics
- Average_seconds_rounds_midpoint_to_lower_even_integer
- Average_seconds_rounds_midpoint_to_upper_even_integer
- Seven_day_reward_is_included_in_total_profile_xp
- Thirty_day_rewards_are_included_in_total_profile_xp
- Aggregate_statistics_are_isolated_by_user
- Profile_statistics_use_single_database_aggregate_query

</details>

<details><summary>PublicIdServiceTests.cs · 2 bildirim</summary>

[Test dosyası](backend/DailyChessPuzzleApi.Tests/PublicIdServiceTests.cs)

- Identifier_survives_restart_and_changes_with_owner_or_key
- Missing_key_or_invalid_owner_cannot_generate_identifier

</details>

<details><summary>PuzzleCacheConcurrencyTests.cs · 6 bildirim</summary>

[Test dosyası](backend/DailyChessPuzzleApi.Tests/PuzzleCacheConcurrencyTests.cs)

- GetAsync_ConcurrentRequests_LoadPuzzleOnlyOnce
- GetAsync_WarmCache_DoesNotQueryDatabase
- GetAsync_DifferentPuzzles_LoadEachPuzzleOnlyOnce
- GetAsync_AfterInvalidation_ReloadsOnlyOnce
- GetAsync_ConcurrentCancellation_DoesNotCorruptCache
- GetAsync_ConcurrentRequests_ReturnConsistentPuzzleData

</details>

<details><summary>PuzzleCacheExpirationTests.cs · 8 bildirim</summary>

[Test dosyası](backend/DailyChessPuzzleApi.Tests/PuzzleCacheExpirationTests.cs)

- Cache_hit_before_sliding_expiration
- Cache_miss_after_sliding_expiration
- Cache_access_renews_sliding_expiration
- Cache_hit_before_absolute_expiration
- Absolute_expiration_overrides_sliding_renewal
- Expired_cache_reloads_updated_database_values
- Concurrent_requests_after_expiration_reload_only_once
- Reloaded_cache_entry_receives_new_expiration_periods

</details>

<details><summary>PuzzleCacheHttpIntegrationTests.cs · 18 bildirim</summary>

[Test dosyası](backend/DailyChessPuzzleApi.Tests/PuzzleCacheHttpIntegrationTests.cs)

- Daily_start_reuses_the_assignment_loaded_by_today
- Daily_wrong_move_and_hint_use_warm_cache
- Daily_cache_invalidation_reloads_puzzle_once
- Daily_completion_persists_attempt_and_profile_progress
- Bonus_wrong_move_and_hint_use_warm_cache
- Bonus_cache_invalidation_reloads_puzzle_once
- Bonus_completion_persists_attempt_and_profile_progress
- Cached_puzzle_does_not_bypass_session_ownership
- Daily_start_does_not_expose_future_solution_moves
- Bonus_start_does_not_expose_future_solution_moves
- Daily_operation_replays_exact_response_and_rejects_conflict_and_foreign_owner
- Recovery_worker_persists_pending_daily_result_after_database_failure
- First_attempt_denies_reset_and_replay_does_not_change_rewards
- Redis_key_loss_denies_a_new_scored_session
- Bonus_redis_key_loss_cannot_restart_or_award_points
- Redis_failure_after_database_commit_replays_without_duplicate_awards
- Warm_daily_and_bonus_actions_measure_redis_and_do_not_write_postgres
- Real_redis_connection_failure_returns_503_without_writing_game_progress

</details>

<details><summary>PuzzleCacheServiceTests.cs · 17 bildirim</summary>

[Test dosyası](backend/DailyChessPuzzleApi.Tests/PuzzleCacheServiceTests.cs)

- GetAsync_CacheMiss_LoadsPuzzleFromDatabase
- GetAsync_CacheHit_ReturnsSameInstance
- GetAsync_CacheHit_PreservesCachedSnapshot
- GetAsync_NonexistentPuzzle_ReturnsNull
- GetAsync_InvalidPuzzleIds_ReturnNull
- GetAsync_ParsesMovesAndRemovesEmptyEntries
- GetAsync_InactivePuzzle_PreservesActiveFlag
- GetAsync_DifferentPuzzleIds_ReturnDifferentSnapshots
- Invalidate_ExistingPuzzle_RemovesCachedSnapshot
- Invalidate_UpdatedPuzzle_ReloadsCurrentDatabaseValues
- Invalidate_DeletedPuzzle_ReturnsNullOnNextLoad
- Invalidate_DoesNotRemoveOtherCachedPuzzles
- Invalidate_NonexistentPuzzle_DoesNotThrow
- GetAsync_CancelledCacheMiss_ThrowsCancellationException
- GetAsync_CachedMoves_CannotBeModifiedInPlace
- GetAsync_CapacityLimit_DoesNotRetainAllPuzzles
- GetAsync_MissingPuzzle_CanBeLoadedAfterInsertion

</details>

<details><summary>PuzzleCacheSettingsTests.cs · 4 bildirim</summary>

[Test dosyası](backend/DailyChessPuzzleApi.Tests/PuzzleCacheSettingsTests.cs)

- DefaultSettings_HaveExpectedValues
- SectionName_HasExpectedValue
- Constructor_ValidSettings_CreatesService
- Constructor_InvalidSettings_ThrowsException

</details>

<details><summary>PuzzleMoveValidatorTests.cs · 13 bildirim</summary>

[Test dosyası](backend/DailyChessPuzzleApi.Tests/PuzzleMoveValidatorTests.cs)

- IsValidMoveIndex_ValidIndex_ReturnsTrue
- IsValidMoveIndex_InvalidIndex_ReturnsFalse
- IsValidMoveIndex_EmptyMoves_ReturnsFalse
- IsValidMoveIndex_DefaultMoves_ReturnsFalse
- IsCorrectMove_ExpectedMove_ReturnsTrue
- IsCorrectMove_NormalizedMove_ReturnsTrue
- IsCorrectMove_WrongMove_ReturnsFalse
- IsCorrectMove_EmptyMove_ReturnsFalse
- IsCorrectMove_InvalidIndex_ReturnsFalse
- IsCorrectMove_EmptyMoves_ReturnsFalse
- IsCorrectMove_DefaultMoves_ReturnsFalse
- IsCorrectMove_CorrectPromotion_ReturnsTrue
- IsCorrectMove_WrongPromotion_ReturnsFalse

</details>

<details><summary>RedisGameSessionFailoverTests.cs · 1 bildirim</summary>

[Test dosyası](backend/DailyChessPuzzleApi.Tests/RedisGameSessionFailoverTests.cs)

- Replicated_terminal_state_survives_sentinel_primary_promotion

</details>

<details><summary>RedisGameSessionStoreTests.cs · 3 bildirim</summary>

[Test dosyası](backend/DailyChessPuzzleApi.Tests/RedisGameSessionStoreTests.cs)

- Operation_replays_and_expires_with_finalized_session
- Daily_reset_and_solving_move_compete_for_one_recoverable_terminal_state
- Concurrent_bonus_moves_update_only_one_version

</details>

<details><summary>RedisInfrastructureTests.cs · 2 bildirim</summary>

[Test dosyası](backend/DailyChessPuzzleApi.Tests/RedisInfrastructureTests.cs)

- Redis_connection_should_succeed
- Redis_test_keys_should_be_isolated_and_cleaned

</details>

<details><summary>RedisOperationBudgetTests.cs · 1 bildirim</summary>

[Test dosyası](backend/DailyChessPuzzleApi.Tests/RedisOperationBudgetTests.cs)

- Rejected_payloads_do_not_consume_version_or_budget_and_full_sessions_still_replay

</details>

<details><summary>RefreshTokenCleanupTests.cs · 1 bildirim</summary>

[Test dosyası](backend/DailyChessPuzzleApi.Tests/RefreshTokenCleanupTests.cs)

- Startup_cleanup_removes_expired_tokens_and_preserves_unexpired_family_history

</details>

<details><summary>RefreshTokenRequestTests.cs · 2 bildirim</summary>

[Test dosyası](backend/DailyChessPuzzleApi.Tests/RefreshTokenRequestTests.cs)

- RefreshToken_must_be_present_and_long_enough
- RefreshToken_accepts_expected_token_length

</details>

<details><summary>RegistrationHttpIntegrationTests.cs · 10 bildirim</summary>

[Test dosyası](backend/DailyChessPuzzleApi.Tests/RegistrationHttpIntegrationTests.cs)

- Valid_registration_returns_created
- Duplicate_email_returns_conflict
- Duplicate_username_returns_conflict
- Username_with_different_casing_returns_conflict
- Concurrent_registration_with_same_email_returns_created_and_conflict
- Concurrent_registration_with_same_username_returns_created_and_conflict
- Concurrent_registration_with_different_username_casing_returns_created_and_conflict
- Concurrent_registration_of_distinct_users_returns_two_created_responses
- Username_shorter_than_minimum_after_trim_returns_bad_request
- Username_duplicate_after_trim_returns_conflict

</details>

<details><summary>ResponseMiddlewareTests.cs · 17 bildirim</summary>

[Test dosyası](backend/DailyChessPuzzleApi.Tests/ResponseMiddlewareTests.cs)

- Successful_response_uses_standard_envelope
- Missing_correlation_id_is_generated
- Valid_correlation_id_is_preserved
- Correlation_id_of_exactly_100_characters_is_accepted
- Invalid_correlation_id_is_replaced
- Correlation_id_longer_than_100_characters_is_replaced
- Non_ascii_correlation_id_is_replaced
- Independent_requests_receive_different_generated_ids
- Correlation_header_is_restored_after_response_clear
- Exceptions_use_standard_error_envelope
- Unexpected_error_preserves_generated_correlation_id
- Unexpected_error_clears_partial_response_headers
- Response_factory_falls_back_to_trace_identifier
- Response_factory_prefers_correlation_header
- Response_factory_preserves_validation_errors
- Response_factory_preserves_custom_success_status
- Response_timestamp_is_current_utc_time

</details>

<details><summary>ScoringServiceTests.cs · 24 bildirim</summary>

[Test dosyası](backend/DailyChessPuzzleApi.Tests/ScoringServiceTests.cs)

- Calculate_PerfectCompletion_ReturnsMaximumScore
- Calculate_MaximumPenalties_ReturnsMinimumScore
- Calculate_IncompletePuzzle_ReturnsZero
- Calculate_Rating_IsClamped
- Calculate_RatingFactor_IsCorrect
- Calculate_MoveFactor_UsesSquareRoot
- Calculate_ReferenceTime_IsCorrect
- Calculate_TimePenalty_IsLinearAndCapped
- Calculate_WrongMovePenalty_IsQuadraticAndCapped
- Calculate_HintPenalty_IsCorrect
- Calculate_AnimationCompensation_IsCorrect
- Calculate_ServerCompensation_IsCapped
- Calculate_CombinedCompensation_IsCorrect
- Calculate_AdjustedTime_CannotBeNegative
- Calculate_FinalScore_IsRoundedToFourDecimals
- Calculate_BonusAndMain_UseSameScoringFormula
- Calculate_BonusExpiration_UsesRawElapsedTime
- Calculate_MainPuzzle_DoesNotUseBonusTimeLimit
- Calculate_NullInput_ThrowsException
- Calculate_InvalidRequiredMoves_ThrowsException
- Calculate_NegativeWrongMoves_ThrowsException
- Calculate_NegativeElapsedTime_ThrowsException
- Calculate_InvalidAnimationCount_ThrowsException
- Calculate_NegativeServerCompensation_ThrowsException

</details>

<details><summary>ScoringSettingsValidatorTests.cs · 2 bildirim</summary>

[Test dosyası](backend/DailyChessPuzzleApi.Tests/ScoringSettingsValidatorTests.cs)

- Combined_penalties_must_fit_the_available_score_range
- Minimum_rating_factor_must_remain_positive

</details>

<details><summary>TokenVersionHttpIntegrationTests.cs · 10 bildirim</summary>

[Test dosyası](backend/DailyChessPuzzleApi.Tests/TokenVersionHttpIntegrationTests.cs)

- Valid_access_token_can_access_protected_endpoint
- Old_access_token_is_rejected_after_password_change
- New_access_token_is_accepted_after_password_change
- Refresh_token_reuse_invalidates_previous_access_tokens
- Access_token_for_nonexistent_user_is_rejected
- Current_token_burst_reuses_postgres_version
- Missing_migration_reads_authoritative_version_on_every_request
- Migration_rollback_drains_cached_versions_before_removing_fence
- Concurrent_cold_read_observes_committed_revocation
- Deleted_account_cannot_use_token_on_other_instance

</details>

<details><summary>UserStreakOptimizationTests.cs · 12 bildirim</summary>

[Test dosyası](backend/DailyChessPuzzleApi.Tests/UserStreakOptimizationTests.cs)

- First_daily_completion_creates_streak
- Consecutive_day_uses_incremental_update_without_history_query
- Reprocessing_same_day_does_not_increment_streak
- Gap_restarts_current_streak_and_preserves_rewards
- Historical_completion_bridges_two_streaks
- Unprocessed_intermediate_dates_trigger_full_recalculation
- Future_completion_does_not_increase_streak
- Missing_streak_state_is_rebuilt_from_history
- Incremental_update_awards_seven_day_reward
- Incremental_update_awards_thirty_day_reward
- Incremental_update_requires_active_transaction
- Incremental_update_rejects_non_utc_completion_time

</details>

### Tarama sınırları

- İncelenen kaynak dosyası: 187. Elle yazılmış ve davranış/validation/katalog içeren dosya grubu: 67. Bu bir sınıf veya coverage sayısı değildir.
- Test içeren dosya: başlangıçta 38, oturum tesliminde 40, bu sürümde 53. Yeni dosya: 15. Güncellenen başlangıç test dosyası: 4.
- Test gövdesi veya yönlendirilmiş entegrasyon bağlantısı bulunan kaynak dosyası: 101. Doğrudan eşleşmesi olmayan davranış dosyası: 2. Artıklar dolaylı kapsamı olmayan dosya olarak yorumlanamaz.
- Ayrı davranış hedefi konmayan üretilmiş dosyalar: 66. Bunlar EF migration, designer ve model snapshot dosyalarıdır. Migration entegrasyon testleri ayrıca dizinde yer alır.
- Koşulan test: 0. Başarılı ve başarısız vaka sayıları ile kritik ve genel coverage henüz ölçülmedi. Coverage exclusion değiştirilmedi.

**P2 · İçe aktarma sınırı.** LichessPuzzleImporter döngüsü maxRecords kontrolünde yalnızca kaydedilmiş partileri sayıyor. Örneğin sınır 1 iken iki geçerli satır aynı bekleyen partiye girebiliyor. Kaynak üzerinden doğrulandı. İçe aktarma iş kuralında değişiklik yapılmadı.

**Altyapı sınırları.** Failover testi replikanın terminal kaydı aldığını kontrol ederek promotion başlatır. Tüm Redis düğümlerinin veri kaybını test etmez. SMTP/Google dış servislerine gerçek ağ isteği gönderilmedi. İki bekleme döngüsü, Redis failover ve kurtarma servisi için süre sınırlı durum yoklaması kullanıyor. Salt beklemeyi başarı kanıtı saymıyorlar.
