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

Mevcut entegrasyon altyapısı PostgreSQL'de izole şema, Redis'te test anahtar öneki kullanır. Yeni saf iş kuralı testleri altyapı başlatmaz. Yeni HTTP testi denemeleri aynı fixture içinde karşılaştırır. Failover, gerçek çalışma süresi, genel dosya kapsamı, kritik line/branch coverage ve %85/%95 hedefleri ölçülmedi. Tüm auth, leaderboard, outbox ve diğer bileşenlerin davranış denetimi sonraki aşamaya bırakıldı.
