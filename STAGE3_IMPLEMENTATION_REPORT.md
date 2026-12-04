# Aşama 3 · Günlük bulmaca oturumları

| Oyuncu | Başla ve sekmeye dönüş | Sıfırlama | Kalıcı sonuç |
|---|---|---|---|
| Misafir | Temiz alıştırma | Kendi clientId ve oturum kimliğiyle | Mevcut misafir sonuç gösterimi korunur |
| Kayıtlı ilk çözüm | Aynı Redis oturumunun hamleleri, başlangıç zamanı, yanlışları ve ipucu geri yüklenir | API 403 döndürür | İlk başarılı sonuç puan, XP ve uygun ödülleri üretir |
| Kayıtlı tekrar | Temiz alıştırma | Kendi günlük oturumu için | Yeni çözüm puanı gösterilir. İlk sonuç ve ilerleme korunur |

Önceki yenileme düğmesi yalnızca ekranı yeniden yüklüyordu. Sunucu aynı aktif oturumu döndürdüğünden tahta ve cezalar tekrar görünüyordu. Yeni POST `/api/puzzle/session/{sessionId}/reset` sahibi ve PostgreSQL'deki günlük sonuç kaydını kontrol eder. Başarılı yanıt 204'tür. Günlük GET yanıtındaki isteğe bağlı `resettableSessionId` terk edilmiş alıştırmayı tanımlar. Yeni istemci başlangıçta `requireCleanPractice=true` gönderir. Başka cihaz bu sırada alıştırma başlatırsa sunucu 409 döndürür. Eski istemcilerin normal start çağrıları mevcut oturumu sürdürebilir.

Sıfırlama, Redis'te aynı kimlik ve sürüm üzerinde hamleyle yarışır. Active → Expired geçişi kazanırsa eski kimlikte hamle ve ipucu 404 alır. Çözüm kazanırsa mevcut Solved → PendingFinalization → Finalized yolu sonucu işler. İşlem kayıtları aynı oturum kimliğinde kalır. İşlem yarıda kesilirse mevcut kurtarma servisi terminal kaydı işler. Tekrarlanan reset yalnızca hedef kimliğe uygulanır. Yeni oyuna PostgreSQL yeni bir kimlik verir. Yeni Redis anahtarı, migration veya hamle başına ek SQL sorgusu yoktur. Bonus uygunluğu artık yalnızca ilk kalıcı kayıtlı sonuç oluşturulduğunda değerlendirilir.

Flutter, IndexedStack sekmesinden çıkışta alıştırmanın generation değerini artırır. Geri dönüşte sunucunun bildirdiği alıştırmayı kapatır. Uygulama yeniden açıldığında Başla işlemi de terk edilmiş alıştırmayı kontrol eder. Kullanıcı düğmeyle sıfırlama yaparken ağ hatası oluşursa mevcut tahta korunur. Yeni oyun saati Başla ile açılır. İlk çözüm ve bonus sekme çıkışında devam eder.

**Veri kaybı kararı.** İlk çözümün PostgreSQL başlangıç kaydı durduğu halde Redis oturumu ve kurtarma kopyası okunamıyorsa start 503 döndürür. Böylece ücretsiz ikinci puanlı deneme oluşmaz. Redis verisi geri getirilemezse oyuncu o günkü ilk çözümüne devam edemez. Asenkron Redis replikasyonu, henüz replike edilmemiş son hamlenin veya PostgreSQL'e yazılmamış sonucun tam veri kaybında kurtarılmasını garanti etmez.

**Doğrulama.** Backend Release çözümü test projesi dahil derlendi. NU1900 paket güvenlik verisi uyarısı alındı. Flutter statik analizi uygulandı. Test ve coverage koşusu kullanıcıya bırakıldı. Proje genelindeki tarama ve ek testler aşağıdaki ikinci teslimde yer almaktadır.

## Proje genelinde test denetimi

Karşılaştırma başlangıcı 14de950. Test bildirimleri kaynak üzerinden sayıldı. Parametre satırları ve döngü ile oluşturulan vakalar koşum sayısı değildir.

| Metrik | Backend | Flutter |
|---|---:|---:|
| Taranan production kaynak dosyası (üretilmişler dahil) | 187 | 75 |
| Başlangıç test dosyası | 38 | 18 |
| Son test dosyası | 53 | 31 |
| Yeni test dosyası | 15 | 13 |
| Güncellenen başlangıç test dosyası | 4 | 3 |
| Yeni test bildirimi (yeniden adlandırma hariç) | 28 | 31 |
| Çalıştırılan test | 0 | 0 |
| Genel / kritik line coverage hedefi | %85 / %95 | %80 / %90 |
| Ölçülen line / branch coverage | Ölçülmedi | Ölçülmedi |

Backend kapsamı API, ReusableCaching, veri aktarımı ve SignalR test istemcisi kaynaklarını içerir. Flutter kapsamı lib altındaki Dart ve ARB kaynaklarını içerir. Her iki envanterde kaynak–test eşleşmeleri, test bildirimleri ve ayrı doğrulama kanıtı bulunamayan dosyalar gösterilmiştir. Otomatik üretilen EF ve lokalizasyon dosyaları ayrı sayıldı. Ayrı bir test dosyasının veya tip referansının bulunması coverage yüzdesi olarak kullanılmadı.

| Öncelik | Backend’de ele alınan davranış | Flutter’da ele alınan davranış |
|---|---|---|
| P0 | İlk puanın korunması, Redis kaybı, reset/hamle yarışı, parola sıfırlama kodunun tüketimi, iptal edilen oturumlar | Eski hesap yanıtının profil geçmişine yazılmasının ve eski oyun hamlesinin tahtayı değiştirmesinin engellenmesi |
| P1 | Günlük atama, Redis operasyon bütçesi, outbox, süre dolumu temizliği | SignalR aboneliği, tekrar bağlantı, bonus devam verisi, misafir ipucunun sıfırlanması |
| P2 | Readiness, önbellek sağlayıcıları, SMTP ve Google yapılandırması, CSV aktarımı | Form doğrulama, HTTP sözleşmeleri, profil sekmeleri, beş dilde anahtar ve parametre denetimi |
| P3 | Ülke kodu sınırları | Ülke araması, profil kartları, geçmişte tema ve tarih gösterimi |

**Kalan doğrulama.** Tam test paketleri, süre karşılaştırması, canlı failover ve coverage kullanıcı koşusuna bırakıldı. Başarılı/başarısız vaka, kapsanan gerçek satır/dal ve kritik bileşen toplamları ölçülmedi. Cihaz üzerinde ağ geçişi ile gerçek SMTP ve Google teslimi doğrulanmadı. Veri aktarımındaki maxRecords sınır bulgusu backend raporundadır.

- [Backend denetimi](BACKEND_TEST_AUDIT.md)
- [Flutter denetimi](FRONTEND_TEST_AUDIT.md)
- [PowerShell doğrulama kılavuzu](TEST_EXECUTION_GUIDE.md)
