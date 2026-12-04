# Flutter · Oturum regresyonları

| Bileşen | Test dosyası | Eklenen doğrulama | Öncelik |
|---|---|---|---|
| PuzzlePage, PuzzleApiService | test/features/puzzle/puzzle_gameplay_test.dart | Kayıtlı ilk çözümde başlangıçtan önce ve sonra yenileme gizli. Misafir sıfırlamasında yanıt beklenirken düğme kilitli. Hatadan sonra tahta ve tekrar deneme korunur. | P1 |
| PuzzlePage sekme yaşam döngüsü | Aynı dosya | Sekme dönüşünden sonra geciken eski hamle cevabı başlangıç ekranını değiştiremez. Mevcut bonus testine günlük tekrar çözümünde görünen düğmenin bonusta gizlendiği kontrolü eklendi. | P1 |
| ProfileSection | test/features/profile/profile_section_test.dart | Kategorinin kapalı başlaması, açma ve kapama geri çağrıları. | P3 |
| ProfileWatchData | test/features/profile/profile_watch_data_test.dart | Tarih sınırında saat dilimi dönüşümü, hamle ve tema ayrıştırma. | P2 |

İki yeni test dosyası ve bir güncellenen dosyada toplam beş yeni test var. Kontrol edilen gecikmeler Completer ile yönetilir. Test çalıştırılmadı. Sekme testi sayfanın yaşam döngüsü metotlarını çağırır. Tüm navigasyon kabuğunu ve iki fiziksel cihazı birlikte çalıştıran uçtan uca doğrulama yapılmadı.

Uygulama genelinde provider, SignalR, storage, ekran, platform ve çeviri testlerinin ayrıntılı denetimi sonraki aşamaya bırakıldı. Genel ve kritik line coverage ölçülmedi. %80 ve %90 hedef değerleridir. Coverage exclusion değiştirilmedi.
