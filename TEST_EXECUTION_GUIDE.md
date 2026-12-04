# PowerShell ile doğrulama

Komutları depo kökünde çalıştırın. Aşama 3 tesliminde testler ve coverage çalıştırılmadı. Aşağıdaki komutlar kullanıcı koşusu içindir.

```powershell
$tests = 'backend/DailyChessPuzzleApi.Tests/DailyChessPuzzleApi.Tests.csproj'
dotnet restore backend/DailyChessPuzzle.slnx
dotnet build backend/DailyChessPuzzle.slnx -c Release --no-restore
```

**Saf testler.** Yeni bir PowerShell oturumunda DCP_TEST_POSTGRES, DCP_TEST_REDIS ve DCP_TEST_REDIS_FAILOVER tanımsızken aşağıdaki komut ortam gerektiren testleri fixture kurallarına göre atlar.

```powershell
dotnet test $tests -c Release --no-build --logger "console;verbosity=normal"
```

**Entegrasyon ortamı.** Teslim makinesinde günlük test konteynerleri dailychess-postgres-test (127.0.0.1:5434) ve dailychess-redis-test (127.0.0.1:6381) idi. Çalıştırmadan önce eşlemeleri kontrol edin. CI farklı portlar kullanır. Test PostgreSQL kimlik bilgilerini yerel test yapılandırmanızdan alın.

```powershell
docker ps --format '{{.Names}} {{.Ports}}'
$env:DCP_TEST_POSTGRES = Read-Host 'Yalnızca ayrılmış test PostgreSQL bağlantı dizesi'
$env:DCP_TEST_REDIS = '127.0.0.1:6381'
dotnet test $tests -c Release --no-build --filter 'FullyQualifiedName~PostgresPuzzleServiceTests|FullyQualifiedName~PuzzleCacheHttpIntegrationTests'
dotnet test $tests -c Release --no-build --filter 'FullyQualifiedName~RedisGameSessionStoreTests'
```

**Failover.** Test, checkrix-stage4 hizmetinde Sentinel primary değişimi başlatır. Ayrılmış ortamın konteynerleri checkrix-failover-sentinel, checkrix-failover-primary ve checkrix-failover-replica olarak görüldü. Host port eşlemesi görülmedi. Sentinel ve duyurduğu Redis adreslerine ulaşabilen bir test ortamı kullanın.

```powershell
$env:DCP_TEST_REDIS_FAILOVER = Read-Host 'Test Sentinel bağlantı dizesi (serviceName=checkrix-stage4)'
dotnet test $tests -c Release --no-build --filter 'FullyQualifiedName~RedisGameSessionFailoverTests'
Remove-Item Env:DCP_TEST_REDIS_FAILOVER
```

**Tam backend ve coverage.** dotnet-coverage aracının kurulu olması gerekir. TRX dosyasında atlananları ve başarısızları ayrıca inceleyin.

```powershell
New-Item -ItemType Directory -Force coverage | Out-Null
dotnet-coverage collect "dotnet test $tests -c Release --no-build --logger trx" -f xml -o coverage/backend.xml
```

**Flutter.**

```powershell
Push-Location frontend
flutter pub get
flutter gen-l10n
dart format -o none --set-exit-if-changed lib test
flutter analyze --no-pub
flutter test test/features/puzzle/puzzle_gameplay_test.dart
flutter test --coverage
Pop-Location
```

Format kontrolü mevcut biçim farklarını da bildirir. LCOV çıktısı frontend/coverage/lcov.info altındadır. Kapsanmayan satırları ve dosyaları kaynak envanteriyle birlikte inceleyin. Kritik bileşen yüzdeleri için aynı filtrelerle ayrı toplam alın.

**SonarQube.** Sunucu, proje anahtarı ve token değerlerini kendi SonarQube ortamınızdan sağlayın. C# için VS coverage XML, Dart analizini destekleyen sunucu için LCOV kullanılır. Aşağıdaki komutlar tarayıcı ve sunucu gerektirir.

```powershell
dotnet sonarscanner begin "/k:$env:SONAR_PROJECT_KEY" "/d:sonar.host.url=$env:SONAR_HOST_URL" "/d:sonar.token=$env:SONAR_TOKEN" '/d:sonar.cs.vscoveragexml.reportsPaths=coverage/backend.xml' '/d:sonar.dart.lcov.reportPaths=frontend/coverage/lcov.info'
dotnet build backend/DailyChessPuzzle.slnx -c Release --no-incremental
dotnet sonarscanner end "/d:sonar.token=$env:SONAR_TOKEN"
```

SonarQube içe aktarma günlüğünde her iki rapor yolunu kontrol edin. Teslimde SonarQube veya failover analizi yapılmadı.
