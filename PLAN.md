# İzmir Dolmuş iOS — Plan

Plan tarihi: 2026-10-08 · Durum (2026-11-20): Faz 0–9, Faz W ve Faz Y bitti (Faz 9'da analitik ertelendi); genel test turu ve ilk düzeltmeleri yapıldı (kalan bulgular aşağıda) · Faz 10: 1.0 App Store'da yayında (2026-11-10, yalnızca Türkiye mağazası); reklamlar henüz gelmiyor: AdMob'da uygulama App Store kaydına bağlanıp incelenmeli (Mert'in hesabı, SF.13); site bağlantısı da kaldı · 1.0.1 (Android 1.0.7 değişiklikleri) 2026-11-20'de yüklendi; kullanıcı App Store Connect'te 1.0.1 sürümünü açıp incelemeye gönderecek · Faz A sürüyor (Firebase Analytics, interaktif; A1–A8 bitti; Mert'ten IDFA cevabı ve gizlilik politikasının yayını, GA4 filtresi bekleniyor; yolculuk UI testinin güzergahı eskimiş (Faz A'dan önce de); zorunlu güncelleme (Remote Config) eklendi; 1.0.2 (6) yüklendi, App Store Connect girişleri ve gizlilik sayfasının yayını bekleniyor; derleme numarası 7) · çalışma düzeni (aşağıda)

Hedef: Android'de yayında olan Flutter uygulamasının (v1.0.6) özellik eşiti bir
native iOS sürümünü SwiftUI ile yazıp App Store'da yayınlamak; bunu yaparken
SwiftUI, Swift 6 eşzamanlılığı ve modern ağ katmanını öğrenmek.

Bu repo yalnızca iOS uygulamasıdır. Android (Flutter) uygulaması ayrı bir
repo'da durur (`izmir_dolmus`); bu repo ona bağımlı olmadan klonlanıp derlenir.

## Kararlar

| Konu | Karar | Gerekçe |
|---|---|---|
| Repo | iOS ayrı repo (`izmir_dolmus_ios`) | Flutter repo'suna iOS dosyası girmez; bu repo tek başına derlenir. |
| Minimum iOS | **26.0** | Liquid Glass API'lerinin tamamı (`glassEffect`, `GlassEffectContainer`, `tabBarMinimizeBehavior`, `tabViewBottomAccessory`…) 26.0'da geldi. NavigationStack (16), `@Observable` (17), MapKit-SwiftUI (17) ve yeni `Tab` API'si (18) bu sürümde olgun; `#available` dallanması gerekmiyor. iOS 27'ye özel SwiftUI eklemeleri (belge API'leri, yeniden sıralama, araç çubuğu taşması) bu uygulamaya lazım değil. Bedeli: iPhone 11 ve sonrası; iOS 18'de kalan cihazlar kapsam dışı. |
| Araçlar | Xcode 27, iOS 27 SDK, Swift 6.4 derleyici, **Swift 6 dil modu** | Xcode 27 şablonu dil sürümünü hâlâ 5 açıyor; S0.1'de elle 6 yapılır. |
| Eşzamanlılık | Uygulama hedefi: varsayılan izolasyon `MainActor` + Approachable Concurrency. `DolmusCore`: izolasyonsuz, `Sendable` değer tipleri | UI kodu ana aktörde, ağır iş (JSON, planlayıcı) açıkça `@concurrent` ile dışarıda. |
| Harita | **MapKit** (SwiftUI `Map`) | Bağımlılık ve anahtar yok, sistem görünümüyle uyumlu. Çizgiye dokunma ve POI seyreltme kendi kodumuzla. |
| Mimari | **`@Observable` store + Router** | ViewModel yalnızca gerçek ekran mantığı olan yerde (Harita, Yol tarifi). Router, UIKit'teki Coordinator'ın karşılığı. |
| Modüller | Uygulama hedefi + yerel Swift paketi `DolmusCore` | Model, veri, arama, planlayıcı ve ağ kodu Mac'te `swift test` ile saniyeler içinde doğrulanır; UI/domain ayrımını derleyici korur. |
| Veri | Bu repo'da kopya: `DolmusCore/Sources/DolmusCore/Resources/` | Tek kaynak Flutter repo'sundaki `assets/data/`. Kopya `Scripts/sync-data.sh` ile güncellenir, elle düzenlenmez; geldiği commit `DATA_SOURCE` dosyasında. |
| Kalıcılık | UserDefaults (favori, son aramalar, Ev/İş, bayraklar) + dosya önbelleği (ücret, etkinlik) | SwiftData'ya değecek hacimde veri yok. |
| Ağ | `URLSession` async/await, 3. parti kütüphane yok | |
| Reklam ve analitik | En sonda ayrı, atlanabilir faz (Faz 9) | |
| Çalışma düzeni | Faz 0–4: dengeli, faz başına 4-6 kilit parçayı sen yazdın. **2026-10-27'den itibaren:** kodu Claude yazar, faz sonunda kısa özet ve açıklamalı commit; konu anlatımları en sonda toplu | Kullanıcının zamanı daraldı. |
| iOS'a özgü özellikler | **Faz W** (widget'lar) ve **Faz Y** (Yolculuk modu: Live Activity ile canlı takip), Faz 8'den önce; ikisi de interaktif | Flutter'da yok; kullanıcı bu konuları öğrenerek yapmak istiyor (2026-10-29). |

Varsayımlar (itirazın varsa değiştiririz): yalnızca iPhone, yalnızca Türkçe,
açık + koyu mod.

## Proje yapısı

```
izmir_dolmus_ios/
├─ IzmirDolmus.xcodeproj
├─ IzmirDolmus/            uygulama hedefi (SwiftUI ekranlar, store'lar, Router)
│  ├─ Assets.xcassets      marka renkleri, ikon
│  ├─ Fonts/               Figtree
│  └─ Support/
├─ DolmusCore/             yerel paket (model, veri, arama, geometri, planlayıcı, ağ)
│  ├─ Sources/DolmusCore/Resources/   veri dosyaları (eşitlenen kopya)
│  └─ Tests/DolmusCoreTests/
├─ Scripts/sync-data.sh    veriyi Flutter repo'sundan eşitler
├─ DATA_SOURCE             verinin geldiği Flutter commit'i
└─ PLAN.md
```

## Flutter repo'suyla ilişki

- **Veri:** Flutter tarafında `assets/data/` değişince burada
  `Scripts/sync-data.sh` çalıştırılır (varsayılan yol `../izmir_dolmus`), testler
  koşulur, sonuç commit edilir.
- **Altın dosyalar:** portların Flutter ile aynı sonucu verdiğini kanıtlayan
  beklenen çıktılar bu repo'da durur (`DolmusCore/Tests/DolmusCoreTests/Golden/`,
  elle düzenlenmez). `Scripts/export-golden.sh`, dışa aktarım testini
  (`Scripts/golden_export_test.dart`) Flutter repo'sunun `test/` klasörüne geçici
  olarak kopyalar, `flutter test` ile çalıştırır ve siler; Flutter repo'suna
  kalıcı dosya eklenmez. Çıktının geldiği commit `Golden/SOURCE`'ta. Flutter'da
  veri ya da veri/arama kodu değişince: `sync-data.sh` → `export-golden.sh` →
  `swift test`.
- **Kod:** paylaşılmaz. Düzeltme kuralları (`hat_overrides`, `board_overrides`)
  iki repo'da ayrı durur; sapmayı altın dosya testleri yakalar.

## Çalışma düzeni (her faz)

Faz 0–4 öğrenme odaklı yürüdü: iskeleti ben yazdım, faz başına 4-6 kilit parçayı
sen yazdın, faz sonunda konu anlatımı yapıldı. **2026-10-27'den itibaren (Faz 5 ve
sonrası):**

1. **Kod:** fazı uçtan uca ben yazarım (port, ekranlar, testler); yer tutucu yok.
2. **Doğrulama:** derleme, testler ve ayrı bir simülatörde ekran görüntüleri;
   dokunma gerektiren akışlar ayrıca belirtilir.
3. **Faz sonu:** kısa özet (ne yapıldı, nasıl doğrulandı, önemli bulgular), bu
   dosyanın güncellenmesi ve açıklamalı İngilizce commit (kalıcı onayınla).
4. **Konu anlatımı:** en sonda, bütün fazların "Konu anlatımı" maddeleri koddan
   alıntılarla toplu anlatılır.

**İstisna, Faz W ve Faz Y (2026-10-29):** yeniden interaktif. Xcode yapılandırmalarını
(hedef, yetenekler, Info ayarları) sen yaparsın. Kilit kod parçalarının kodunu ben
verip açıklarım, sen yazarsın. Ben derler, test eder, simülatörde doğrularım.
Konu anlatımı en sona kalmaz, parçalarla birlikte o anda yapılır. Altyapı
parçalarını (çekirdek modeller ve testleri, derin bağlantılar, doğrulama) ben yazarım.

Süreler senin tarafındaki kaba tahmindir; bu düzende fazlar senin açından kısalır.

## Fazlar

### [x] Faz 0 — Kurulum ve iskelet (~1-2 saat)
- **Çıktı:** simülatörde açılan boş uygulama; Swift 6 dil modu, iOS 26 hedefi;
  `DolmusCore` bağlı; veri dosyaları, Figtree ve marka renkleri projede.
- **Sen:** S0.1 projeyi Xcode'da açıp Swift Language Version'ı 6 yapmak, Team
  seçmek, simülatörde çalıştırmak · S0.2 ilk `View` (`RootView`) + `#Preview` ·
  S0.3 `@main` `App` + `WindowGroup`.
- **Ben (yapıldı):** repo (`git init`, henüz commit yok), Xcode projesi
  (`com.izmirdolmus.app`, iOS 26.0, yalnızca iPhone, geliştirme dili Türkçe),
  `DolmusCore` paketi + veri kaynakları + ilk test, `Scripts/sync-data.sh`,
  `AccentColor`/`BrandSoft` (açık/koyu), uygulama ikonu (düz PNG), `UIAppFonts`
  ile Figtree kaydı, geçici `SetupCheck` yardımcı kodu.
- Proje dosyası Xcode sihirbazıyla değil, Xcode 27 "iOS App (SwiftUI)" şablonunun
  ayarları okunarak elle yazıldı. Şablondaki gibi Swift 5 modunda bırakıldı;
  6'ya geçiş S0.1'in işi. Uygulamanın kendi test hedefi yok: domain testleri
  pakette, UI testi hedefi Faz 8'de Xcode'dan eklenecek.
- Paket testleri Xcode'dan da koşar (2026-10-09): `DolmusCore` projeye klasör
  başvurusuyla bağlı (kök paket) ve paylaşılan `IzmirDolmus` şemasının Test
  eylemi `DolmusCoreTests`'i içeriyor; ⌘U seçili simülatörde çalıştırır. Paket
  `XCLocalSwiftPackageReference` ile bağlıyken şema test hedefini göremiyordu.
- **Konu anlatımı:** UIKit'ten SwiftUI'a zihin haritası — AppDelegate/SceneDelegate
  → `App`/`Scene`; `UIView` (kalıcı nesne) → `View` (geçici tarif); `body`'nin
  yeniden hesaplanması ve kimlik; şablondaki eşzamanlılık ayarlarının anlamı.
- **Bitti sayılır:** temiz derleme, simülatörde açılış, `swift test` yeşil.
- **Sonuç (2026-10-08):** üçü de sağlandı. Team seçilmedi (`DEVELOPMENT_TEAM`
  boş): simülatör için gerekmiyor, gerçek cihaza kurulumdan önce seçilecek.

### [x] Faz 1 — Veri katmanı: Swift 6 ile domain (~3-4 saat)
- **Çıktı:** dört JSON ana aktör dışında yüklenir; bölme/çıkarma kuralları
  uygulanmış hatlar düz bir listede görünür; sonucun Flutter ile aynı olduğu testle kanıtlı.
- **Ben (yapıldı):** modeller (`Coordinate`, `DolmusRoute`, `DolmusHat`,
  `HatGeom`, `PlacePoint`, `Landmark`), güzergah adı temizliği (`HatGeom.clean`),
  `HatOverrides`/`BoardOverrides` portu, `DolmusData` (hatlar, ilçe grupları,
  güzergahlar, hat ve yer araması, yer türü), liste satırı (`HatRow`); birim
  testleri, **altın dosya testleri** (`GoldenTests`) ve onları Flutter kodundan
  üreten `Scripts/export-golden.sh`.
- **Sen:** S1.1 dizi biçimli JSON için özel `Decodable`: `Coordinate`,
  `PlacePoint` (`["Konak · Konak", 38.41, 27.12]`), `Landmark` · S1.2 `trNorm` +
  Swift Testing ile parametreli test · S1.3 `@concurrent` yükleyici · S1.4
  `@Observable` `DataStore` + yükleme durumu `enum`'u · S1.5 ilk `List` + `.task`.
- **Doğrulama (2026-10-08):** beş parça geçici olarak yerine konup sırayla
  denendi. Hepsi yerindeyken 27 test yeşil; altın dosyalarda 410 hat, 846
  güzergah, 30 ilçe, 76 hat sorgusu, 172 yer sorgusu ve 40.493 yerin türü Flutter
  ile birebir. Uygulama simülatörde listeyi, yükleniyor ve hata durumlarını
  gösterdi; yükleme ~0,5 sn (debug), ana thread dışında. Yer tutucularla 22 test
  kırmızıdır; parçalar yazıldıkça yeşile döner (S1.1 → 6, S1.2 → 14, S1.3 → 27).
- **Port notları:**
  - Dart'ın `List.sort`'u 33 elemandan uzun listelerde kararsızdır (eşit
    elemanların sırası değişebilir), Swift'inki kararlı. Uygulamada yer araması
    hep haritanın odağıyla çağrıldığı için eşitlik pratikte çıkmıyor; altın
    dosyalardaki yer sorguları da hep bir odakla (`near`) üretilir.
  - Dart düzenli ifadelerinde `\b` yalnızca ASCII'yi kelime sayar ve büyük/küçük
    harf eşlemesi "ı"/"İ"yi "i"ye bağlamaz; yer türü çıkarımı
    (`PlaceClassifier`) bu kuralları elle uygular.
  - Dart dizgi işlemleri UTF-16 birimiyle, Swift'inkiler yazı birimi ve Unicode
    eşdeğerliğiyle çalışır; veride birleşen işaretli adlar olduğu için arama ve
    sıralama `DartText.swift`'teki bayt düzeyindeki yardımcılarla yapılır.
- **Sonuç (2026-10-09):** S1.1–S1.5 yazıldı ve doğrulandı: 27 test yeşil (altın
  dosyalar dahil), uygulama simülatörde 410 hattı listeliyor, JSON çözmenin ana
  thread dışında yapıldığı testle kanıtlı (`@concurrent` silinince test
  kırılıyor). Yer tutucu hatası (`Unwritten.swift`), `SetupCheck.swift` ve
  `CheckRow` silindi.
- **Konu anlatımı:** Swift 6 eşzamanlılık modeli (izolasyon alanları, MainActor
  varsayılanı, `nonisolated`, `@concurrent`, `Sendable`, veri yarışı güvenliği;
  GCD karşılıkları), değer tipleriyle modelleme, `Codable` derinlemesine, Swift Testing.
- **Bitti sayılır:** altın dosyalar dahil testler yeşil; ana thread'de JSON çözme yok.

### [x] Faz 2 — Gezinme iskeleti: Liquid Glass tab bar + NavigationStack + Router (~4-5 saat)
- **Çıktı:** cam tab bar'lı sekmeli uygulama; Hatlar (ilçe grupları + anlık arama)
  → Hat detayı (temel); sekme başına bağımsız gezinme yığını; alt sayfa örneği.
- **Karar noktası:** sekme düzeni — (A) Android'deki 5 sekme, (B) 4 sekme + ayrık
  arama düğmesi olarak Hatlar. S2.3'teki `hatsIsSearchTab` sabiti ikisi arasında
  geçiş yapar; simülatörde deneyip seçeceksin. Karardan sonra sabit ve
  kullanılmayan dal silinir.
- **Karar (2026-10-14): B.** Hatlar, tab bar'ın yanında ayrı search button;
  seçilince arama açılır (`.tabViewSearchActivation(.searchTabSelection)`).
  Tab'ın başlığı "Hatlar" (görünmez, VoiceOver okur), simgesi büyüteç.
- **Ben (yapıldı):** `AppTab`, kök (`RootView`: yükleme kapısı), `DataStore.data`,
  hat detayının parçaları (`HatSummarySections`, `FareRowsSection`, `FareSheet`),
  `HatDestinationView` (kimlikten hat), `HomeView` (Router ile programatik geçiş
  örneği), `ComingSoonView`; `DolmusData.empty`.
- **Sen:** S2.1 `enum Route: Hashable` + `NavigationStack(path:)` +
  `navigationDestination(for:)` (`Navigation/Route.swift`; yol önce yerel
  `@State`) · S2.2 `@Observable` `Router` (seçili sekme + sekme başına yol) ve
  `@Environment` ile dağıtımı (`Router.swift`, `Route.swift`'in yeni hali,
  `IzmirDolmusApp.swift`) · S2.3 `TabView` + `Tab` API + arama rolü +
  `tabViewSearchActivation` + `tabBarMinimizeBehavior` (`MainTabView.swift`) · S2.4
  `.searchable` + açılır-kapanır ilçe bölümleri (`Hatlar/HatListView.swift`) · S2.5
  `.sheet(item:)` + `presentationDetents` (`Hatlar/HatDetailView.swift`).
- **Doğrulama (2026-10-09):** altı durum (yer tutucular, S2.1 … S2.5) sırayla
  derlendi; ekranlar ayrı bir simülatörde (iOS 27.0) görüntülendi: iki sekme
  düzeni, ilçe bölümleri, arama sonuçları ve boş sonuç, detay, alt sayfa, Router
  ile sekmeler arası geçiş. Dokunma gerektiren akışlar (satıra dokunup itme,
  bölüm açma, yazarak arama, aynı sekmeye yeniden dokunup köke dönme) komut
  satırından sürülemediği için başlangıç durumları ve Router üzerinden denendi;
  elle denemesi sende.
- **Sekme çubuğu notları (iOS 27.0 simülatörü):**
  - `Tab(role: .search)` tek başına ayrık düğme olmaz; sıradan bir sekme gibi
    sona yerleşir. Ayrık düğme ve alttaki arama alanı ancak `TabView`'a
    `.tabViewSearchActivation(.searchTabSelection)` eklenince gelir: sekme
    seçilince arama açılır, kapatılınca önceki sekmeye dönülür.
  - `.searchable` `TabView`'a konursa arama alanı bütün sekmelerin gezinme
    çubuğuna sızar; arama sekmesinin içinde (`HatListView`) durmalı.
  - iOS 27'de `TabRole.prominent` ayrık düğmeyi özel simgeyle verir; en düşük
    hedef 26.0 olduğu için kullanılmadı.
  - Belge açıklamaları SDK'daki `.swiftdoc` dosyalarından okunabilir
    (`strings` ile); `.swiftinterface` yalnızca imzaları verir.
- **Gözlemler (2026-10-15, `Self._printChanges()` ile):**
  - Tab içerikleri ilk seçildiklerinde oluşturuluyor; açılışta yalnızca
    Anasayfa'nın `RouteStack`'i var.
  - `Router.paths` tek property olduğu için bir tab'ın path'i değişince o ana
    kadar oluşturulmuş bütün `RouteStack`'ler yeniden hesaplanıyor. Tab başına
    ayrı bir `@Observable` nesne (`TabNavigation`, `let` ile tutulan) bunu yalnızca
    path'i değişen tab'a indiriyor; deponun kopyasında denendi. Beş tab için
    gerek görülmedi; ölçek büyürse geçilecek.
  - Anasayfa'daki örnek düğme detail'i Hatlar tab'ının stack'ine açıyor; path
    tab değişince korunuyor.
- **Konu anlatımı:** NavigationStack derinlemesine (değer tabanlı gezinme, yol
  durumu, hedeflerin nerede tanımlanacağı, köke dönme, sheet mi push mu, sık
  hatalar), TabView ve Liquid Glass davranışı, UINavigationController/Coordinator karşılıkları.
- **Bitti sayılır:** liste → detay → geri, sekme değiştirme ve köke dönme tutarlı;
  Router'dan programatik geçiş çalışır.

### [x] Faz 3 — Durum yönetimi ve tasarım sistemi (~4-5 saat)
- **Çıktı:** Favoriler, Ayarlar (Ev/İş, son aramalar), tam Hat detayı (ücret
  bölgeleri, kilit nokta çipleri, oy/not); tema jetonları, Figtree, koyu mod, Dynamic Type.
- **Sen:** S3.1 `UserStore` (favoriler, Ev/İş, son aramalar; UserDefaults
  kalıcılığı; `Stores/UserStore.swift`) · S3.2 `@Bindable`/`Binding` ile Ev/İş
  düzenleme (`Sekmeler/SettingsView.swift`) · S3.3 `Layout` protokolüyle
  `FlowLayout` (`Design/FlowLayout.swift`) · S3.4 `ViewModifier` + `ButtonStyle`
  ile kart ve buton stilleri (`Design/Styles.swift`) · S3.5 `glassEffect` +
  `GlassEffectContainer` ile yüzen kontrol (`Hatlar/HatActionBar.swift`).
- **Ben (yapıldı):** tema token'ları ve Figtree yardımcıları (`Design/Theme.swift`,
  ücret renkleri Assets'te açık/koyu), navigation bar başlıkları Figtree,
  `FavoritesView`, Ayarlar parçaları (`SavedPlaceRow`, `PlacePickerView`,
  `RecentPlacesSection`, `AboutSection`), `HatRow`'da favori yıldızı ve ücret
  rengi, detail'de chip'ler; erişilebilirlik boyutlarında satırların alt alta
  dizilmesi; `PlacePoint: Encodable` (+2 test); `UserDefaults` JSON yardımcısı.
- **Kapsam değişikliği:** hat detail'indeki oy ve not Faz 4'e taşındı. Flutter'da
  bunlar bir geri bildirim formu (`feedback_service` ile gönderiliyor); yerel oy
  sayısı tek başına 0/1'den ibaret. Gönderimle birlikte yazılacak.
- **Doğrulama (2026-10-15):** altı durum (yer tutucular, S3.1 … S3.5) derlendi.
  Çözümler yerindeyken ayrı simülatörde: favoriler ekleniyor ve uygulama yeniden
  açılınca kalıyor; Hatlar listesinde favori yıldızı görünüyor; Ev adresi
  kaydediliyor; chip'ler satıra sarıyor; cam kontroller detail'de; açık, koyu ve
  en büyük erişilebilirlik boyutunda görüntülendi. Erişilebilirlik boyutunda
  satırlar ilk denemede kelime ortasından bölünüyordu, alt alta dizilerek
  düzeltildi. Dokunarak yapılan akışlar (yıldıza basmak, yer seçmek, uzun basıp
  favoriden çıkarmak) elle denenecek.
- **Sonuç (2026-10-15):** S3.1–S3.5 yazıldı; verilen kodla birebir aynı, derleniyor,
  29 test yeşil. Kontrolde benim tarafımda bir hata çıktı: `Theme.applyNavigationBarFonts()`
  `App.init` içinde çağrılınca uygulamanın vurgu rengi (AccentColor) sistem
  mavisine düşüyordu (seçili tab, varsayılan button'lar). Çağrı `RootView`'un
  `onAppear`'ına taşındı; marka rengi açık ve koyu modda geri geldi, başlıklar
  Figtree kaldı. Not: başlık puntosu açılıştaki yazı boyutuna göre bir kez
  ayarlanıyor; uygulama açıkken yazı boyutu değişirse ancak yeniden açılışta
  güncellenir.
- **Konu anlatımı:** SwiftUI veri akışı (`@State`, `@Binding`, `@Observable`,
  `@Bindable`, `@Environment`), view kimliği ve ömrü, özel `Layout`, stiller,
  Liquid Glass'ın nerede kullanılıp nerede kullanılmayacağı.
- **Bitti sayılır:** favori değişikliği tüm ekranlara anında yansır ve yeniden
  açılışta kalır; koyu modda ve en büyük yazı boyutunda ekranlar bozulmaz.
- **Not:** bir tab'dan açılan hat detail'i o tab'ın kendi stack'ine push edilir
  (Favoriler → Favoriler'in stack'i); her `RouteStack` `Route.hat`'i zaten tanıyor.

### [x] Faz 4 — Modern ağ katmanı (~4-5 saat)
- **Çıktı:** İBB'den ücret tazeleme (yaklaşık 400 hat kodu, en çok 6 eşzamanlı
  istek, ilerleme, iptal); Etkinlikler (liste, filtreler, detay, 6 saatlik
  önbellek); hava durumu; geri bildirim gönderimi.
- **Sen:** S4.1 `APIClient.send`: `Endpoint` → `URLRequest`, transport, durum
  kodu, decode, typed throws ile `APIError`, `@concurrent`
  (`DolmusCore/.../Network/APIClient.swift`) · S4.2 `FareRefresher.refresh`:
  `withTaskGroup` ile en çok 6 eşzamanlı istek, ilerleme, iptal
  (`DolmusCore/.../Fares/FareRefresher.swift`) · S4.3 `EventsView`: `.task` +
  `.refreshable` + yükleniyor/hata/boş/liste (`Etkinlikler/EventsView.swift`) ·
  S4.4 `EventCard`: `AsyncImage` fazları + `AnyLayout` (`Etkinlikler/EventCard.swift`)
  · S4.5 `APIClientTests`: `actor FakeTransport` ile gerçek sunucuya gitmeyen
  testler (`DolmusCoreTests/APIClientTests.swift`).
- **Ben (yapıldı):**
  - `DolmusCore`: `HTTPTransport` (+ `URLSession` uyumu), `APIError`,
    `Endpoint` protocol'ü ve dört endpoint (İBB ücret, etkinlikler, Open-Meteo,
    Google Form), `FileCache` (zaman damgalı JSON), `FareRow`/`FareTable`/
    `FareRefreshResult`, `DolmusData.applyingLiveFares` + `fareCodes`
    (`DolmusRoute`: `bakedFee`, `liveFee`, hesaplanan `fee`), `EventItem` (esnek
    decode, iki tarih biçimi), `EventFeed`, `EventFilter`/`EventCategory`, Türkçe
    tarih ve fiyat etiketleri, `WeatherInfo`, `HatFeedback`. Testler:
    `NetworkModelTests`, `EventTests`, `LiveFaresTests`, `FileCacheTests`,
    `FareRefresherTests`.
  - Uygulama: `FareStore` (önbellek, 14 günde bir kendiliğinden tazeleme,
    ilerleme, iptal), `EventsStore` (6 saatlik önbellek, süren isteği paylaşma),
    `FeedbackStore` (oy ve not kalıcılığı, gönderim), `EnvironmentValues.apiClient`
    (`@Entry`), etkinlik detayı ve filtre çubuğu (cam chip'ler, mekan sheet'i),
    Ayarlar'da "Ücretler", hat detail'inde geri bildirim, Anasayfa'da hava durumu
    (`async let`) ve Etkinlikler girişi.
  - Senin dosyalarında küçük bağlantı değişiklikleri: `Route` (`.events`,
    `.event(id:)`), `DataStore.applyLiveFares`, `SettingsView` (`FaresSection`),
    `HatDetailView` (`HatFeedbackSection`), `IzmirDolmusApp` (üç yeni store).
- **Doğrulama (2026-10-15):** altı durum (yer tutucular, S4.1 … S4.5) derlendi.
  Yer tutucularla 53 test var, `FareRefresherTests`'in 4'ü kırmızı (S4.1 + S4.2
  ile yeşile döner); hepsi yerindeyken 58 test yeşil. Çözümler yerindeyken ayrı
  simülatörde gerçek ağla:
  - 396 hat kodu yaklaşık 10 sn'de geldi, hiçbiri başarısız olmadı. 2235 ücret
    satırının 1852'si İBB'deki adlarla eşleşti, 12'si gömülü veriden farklı
    (ör. KRB02/KRB03 "Karaburun-Mordoğan" 45 → 130, MND07 yok → 70, TİR05 245 → 240).
  - Etkinlikler (106 görünür), detay, filtreler, mekan sheet'i, boş sonuç, hava
    durumu; açık, koyu ve en büyük yazı boyutu.
  - Ağ yokluğu, iptal ve canlı ücretin detail'e yansıması sahte transport'la
    denendi (gerçek sunucuya yük bindirmeden). Geri bildirim gerçek forma hiç
    gönderilmedi; gönderim yolu sahte transport'la denendi.
  - Dokunma gerektirenler (aşağı çekip yenileme, filtre menüleri, mekan seçimi,
    iptal düğmesi, oy düğmeleri, gönderim) elle denenecek.
- **Bulgular:**
  - `withTaskGroup`'un body'si, onu çağıran fonksiyon `nonisolated(nonsending)`
    olsa da çağıranın aktöründe kalmıyor (bu SDK'da deneyle görüldü). Body closure'ı
    ancak `isolated` parametreyi yakalarsa onun aktöründe çalışıyor; parametreyi
    `withTaskGroup(isolation:)`'a geçirmek tek başına yetmiyor. Bu yüzden
    `FareRefresher`'ın ilerleme callback'i tipinde `@MainActor`.
  - İçi boş bir `List` gruplu zemini çizmiyor (beyaz kalıyor); Etkinlikler'de
    `scrollContentBackground(.hidden)` + `Color.canvas`.
  - List satırındaki devre dışı button siyah çiziliyor; gönder düğmesinin rengi
    duruma göre veriliyor.
  - Kaynaktaki Ticketmaster saatleri UTC (`17:30Z` = 20:30). Flutter uygulaması
    çevirmediği (`toLocal` yok) için büyük olasılıkla 3 saat erken (17:30)
    gösteriyor; iOS İzmir saatiyle gösteriyor. Android'de düzeltilmeli.
  - Flutter, bütün ücret istekleri başarısız olsa da tazeleme tarihini ilerletiyor
    (14 gün yeniden denemiyor). iOS'ta hiç cevap gelmezse tarih ilerlemez.
  - Canlı ücretlerin bindirilmesi debug'da 12 ms. İlk hali 38 ms'ydi; satırlar
    artık kod başına bir kez normalize ediliyor, ilçe kopyaları kimlikle bulunuyor.
  - Geri bildirim metnine "Platform: iOS …" satırı eklendi (iki uygulama aynı
    forma yazıyor).
  - Etkinlik detayındaki "Yol tarifi" Faz 6'da; "Haritada göster" şimdilik Harita
    sekmesini açıyor (mekan Faz 5'te işaretlenecek).
  - `@concurrent` deneyle: `APIClient.send` ana aktörden çağrıldığında transport
    ana thread dışında çalışıyor; `@concurrent` silinince ana thread'de. Gerçek
    `URLSession` iptal edilen isteği `URLError.cancelled` (-999) ile bitiriyor.
- **Sonuç (2026-10-15):** S4.1–S4.5 yazıldı; verilen kodla birebir aynı, 58 test
  yeşil. Kullanıcı Etkinlikler'de bir titreme buldu: listeyi aşağı kaydırıp tek
  hamlede hızla yukarı fırlatınca, tepeye varırken navigation bar büyük başlıkla
  küçük başlık arasında gidip geliyor ve bozuk bir yerleşimde (başlık geri
  düğmesinin üstünde, arama alanı yok) kalabiliyordu.
  - Ölçüm: geçici bir XCUITest projesi uygulamayı paket kimliğiyle açıp
    fırlattı; ekran kaydının karelerinden içeriğin dikey kayması çıkarıldı.
    Tepeye varışta kayma yönü 20 kez değişiyordu.
  - Kök neden: `.safeAreaBar(edge: .top)` ile kaydırırken yüksekliği değişen bir
    navigation bar (büyük başlığın küçülmesi ya da arama alanının gizlenmesi)
    birlikte. Varyantlar: bar'sız 0, `safeAreaInset` 0 (ama kenar efekti yok,
    içerik chip'lerin arasından görünüyor), büyük başlık + arama hep açık 21,
    inline başlık + gizlenen arama 27, aramasız büyük başlık 25, inline başlık +
    arama hep açık 0.
  - Düzeltme (`EventsView`): `.navigationBarTitleDisplayMode(.inline)` ve
    `.searchable(…, placement: .navigationBarDrawer(displayMode: .always), …)`;
    üç ayrı fırlatmada yön değişimi 0, kenar efekti duruyor.
- **Konu anlatımı:** yapılandırılmış eşzamanlılık (`async let`, `TaskGroup`, iptal,
  `.task` ömrü), ağ katmanı tasarımı (uç nokta, hata tipleri, zaman aşımı,
  önbellek), completion handler/OperationQueue karşılıkları.
- **Bitti sayılır:** uçak modunda önbellekle çalışır; tazeleme iptal edilebilir;
  ağ testleri gerçek sunucuya gitmeden yeşil.

### [x] Faz 5 — Harita I: MapKit (~5-6 saat)
- **Altlık kararı (2026-10-16/27):** Bergama, Tire, Çeşme, Ödemiş, Karaburun ve
  Mordoğan'da Apple Haritalar ile OSM yan yana karşılaştırıldı. Apple'da sokak ağı
  ve adları altı noktada da var, otogarlar işaretli; bina şekilleri ve bazı ana
  yolların vurgusu OSM'den zayıf. Dolmuş bilgisi (çizgiler, duraklar, noktalar)
  kendi verimizden çizildiği için **MapKit'le devam** edildi.
- **Yapılanlar (hepsi Claude):**
  - `DolmusCore/Map`: Vincenty uzaklığı (`latlong2` ile aynı, tam metreye
    yuvarlanmış), çizgiye düzlem uzaklığı, `HatGeom.nearestBoardable` (otoyol
    parçaları atlanır), `nearbyHats` (800 m, 25), `nearestGeomIndex`, POI dizini
    (~400 m ızgara, tür başına en düşük zoom ve öncelik) ve `poisInView`,
    `placesInCategory`, çizgiye dokunma için `hats(onLinesOf:near:toleranceMeters:)`.
  - Altın dosyalar: `nearby_hats.json` (107 sorgu), `pois_in_view.json` (20),
    `places_in_category.json` (24); `MapGoldenTests` Dart'ın kararsız sıralamasını
    hesaba katarak (eşit anahtarlı gruplar küme olarak) karşılaştırır.
  - Uygulama (`Harita/`): `MapModel` (seçilen nokta, yakın hatlar, renkli
    önizleme çizgileri, tek hat ve güzergah çipleri, bir adım geri, kamera ve
    noktalar), `MapScreen` (`Map(position:bounds:)`, `MapReader` + uzun basma için
    `UIGestureRecognizerRepresentable`, dokunmayla çizgi tanıma, kamera durunca
    noktaların yenilenmesi), `LocationProvider` (`CLServiceSession` +
    `CLLocationUpdate.liveUpdates()`, 12 sn sınır), yakın hatlar sheet'i
    (arkadaki harita kullanılabilir), "Önemli Noktalar" kategorileri, haritada arama.
  - `Router.showOnMap`: hat detail'i ve etkinlik detayındaki "Haritada göster"
    haritayı ilgili hat ya da yerle açar; harita boşaltılınca gelinen sekmeye dönülür.
- **Doğrulama:** 64 test yeşil; bilerek bozulan üç kural (durak önceliği,
  binilebilir parçanın iki ucu, kategori tekrar anahtarı) yakalandı. Gerçek
  hareketlerle (geçici XCUITest projesi: uzun basma, dokunma, kıstırma) ayrı
  simülatörde: boş harita, uzun basma → yakın hatlar, önizleme çizgileri, tek hat
  ve güzergah çipleri, geri adımları, konumum (simüle konum), kategoriler,
  arama, yakınlaşınca noktalar, hat detail'inden "Haritada göster" ve geri dönüş;
  açık ve koyu mod. Çizgiye dokunmanın hesabı birim testli; dokunmanın kendisi
  elle denenecek.
- **Bulgular:**
  - Güzergah çiplerinde `ForEach(geoms.indices)` + `geoms[index]` "geri"de
    çöktürüyordu: dizi boşalırken bant bir kez daha çiziliyor. Çipler elemanın
    kendisi üzerinden kuruldu.
  - Koyu haritada beyaz etiket dış hattı okunmuyordu; dış hat renk şemasına
    göre (koyuda siyah).
  - Flutter haritada aynı anda en çok 30 nokta çiziyor (`poisInView`'in 160'lık
    varsayılanı değil); aynısı yapıldı.
  - Yol tarifi düğmeleri (nokta panelinde, etkinlik detayında) Faz 6'da.
- **Konu anlatımı (en sonda):** MapKit for SwiftUI (içerik oluşturucu, `MapCameraPosition`,
  `MapReader`, performans), CoreLocation'ın async API'leri, jestler;
  `UIViewRepresentable` ile `MKMapView`'a ne zaman inilir.
- **Bitti sayılır:** Flutter'daki harita senaryoları çalışır; kaydırma akıcı.

### [x] Faz 6 — Yol tarifi (~4-5 saat)
- **Yapılanlar (hepsi Claude):**
  - `DolmusCore/Trip`: `journey_planner.dart` ve `walk_barriers.dart` portu.
    `JourneyPlanner` aktarmasız (halka hatlar için bütün geçişler) ve tek
    aktarmalı rotaları bulur, yürüme engelini (havalimanı) geçenleri eler, sıralar,
    aynı hat kombinasyonundan tek seçenek bırakır, "önerilen" için baskınlık
    güvencesi uygular. `planTrip` uygulamadaki akışı izler: yürüme bacaklarını
    çöz (kuş uçuşu × 1,2), yeniden sırala. Kurulum ve planlama `@concurrent`
    yardımcılarla ana aktör dışında. Ücretler planlama anında güncel veriden okunur.
  - Altın dosya `trips.json`: Flutter'ın gerçek koduyla 38 uç çifti (17'sinde rota,
    toplam 74 seçenek). Hat sırası, süre, aktarma, yürüme, ücret, puan ve her
    bacağın biniş/iniş noktaları karşılaştırılır.
  - Uygulama: "Nereden → Nereye" sayfası (`TripPlannerView`: yazarken
    `.task(id:)` ile 200 ms beklemeli öneriler, takas, "Konumumu kullan", Ev/İş,
    son aramalar); haritada yol tarifi modu (yürüme kesik gri, dolmuşlar renkli,
    biniş ve uç işaretleri), seçenekler listesi ("Önerilen"), alt bant, adım adım
    tarif, yürüme bacağını Apple Haritalar'da yaya yol tarifiyle açma
    (`MKMapItem(location:address:)`). Girişler: Anasayfa, seçilen noktanın
    panelindeki "Yol tarifi" (varış dolu gelir), etkinlik detayı, haritadaki
    "Nereden → Nereye" çipi (düzenleme).
- **Doğrulama:** 66 test yeşil; bilerek bozulan üç kural (yürüme katsayısı,
  aktarma yürüme sınırı, yürüme engeli süzgeci) yakalandı. Gerçek hareketlerle
  (geçici XCUITest): Anasayfa → Bornova Metro → Şirinyer, seçenekler, ikinci
  seçenek, adım adım; haritada nokta → Yol tarifi → Konumumu kullan → rotalar;
  Konak → Havalimanı (rota yok, engel notu, başlangıç çevresindeki hatlar).
  Debug'da planlayıcının kurulumu ~64 ms (846 çizgi), bir planlama ~230 ms; ikisi
  de ana aktör dışında.
- **Bulgular:**
  - Bazı hatların iki varyantı aynı yoldan geçiyor (ör. M19#manavkuyu'nun gündüz
    ve akşam RİNG'leri): seçenekler her ölçüde eşit ve Dart'ın kararsız sıralaması
    hangisini öne koyacağını rastgele seçiyor. Altın test bu durumda varyant
    numarasını karşılaştırmıyor.
  - Nokta seçilince yakın hatlar listesi kendiliğinden açılınca alttaki "Yol
    tarifi" düğmesini örtüyordu; Flutter'daki gibi liste düğmeyle açılıyor.
  - List satırındaki `Label` rozeti bozuyordu (simge ayrı sütuna konuyor);
    rozet `HStack` ile kuruldu.
- **Faz 5–6 test turu (2026-10-28):** geçici XCUITest ile 18 senaryo gerçek
  hareketlerle koşturuldu. Senaryolar: nokta, önizleme, çizgiye dokunma (dokunulan
  piksel ekran görüntüsünde çizgi renginden bulunur), karttan hat, güzergah çipleri,
  POI'ye dokunma, konumum, izin yok uyarısı, kategoriler, arama, hat ve etkinlik
  detayından "Haritada göster" ile geri, koyu mod, yol tarifinin bütün girişleri,
  düzenleme, Apple Haritalar'a geçiş, havalimanı, planlayıcı doğrulaması.
  Bulunup düzeltilenler:
  - Haritada düzenlenen yol tarifi dönülecek sekmeyi siliyordu; "Geri" Anasayfa
    yerine haritada kalıyordu. `Router.showOnMap` artık haritanın içinden gelen
    istekte saklı sekmeyi korur.
  - Yalnızca nokta seçiliyken (ör. etkinlikten "Haritada göster") "Geri" noktayı
    kaldırıp haritada kalıyordu ve geri düğmesi de kayboluyordu. Harita boşalınca
    gelinen sekmeye dönülüyor. Flutter'da bu çıkışı Android'in sistem geri tuşu yapıyor.
  - POI adları ve simgeleri üst üste biniyordu. Noktalar önem sırasıyla ekrana
    yerleştiriliyor: çarpışan simge o zoom'da çizilmez, çarpışan ad yazılmaz.
    Seçilen noktanın ve yol tarifi uçlarının iğne ve ad alanı önceden ayrılır;
    önceden mahalle etiketine çarpan iğnenin adını MapKit gizliyordu.
  - Koyu modda POI adları (koyu tür rengi) ve yakın hatlar listesindeki uzaklık
    okunmuyordu. Uzaklıktaki `.secondary` button içinde tint'ten türüyordu,
    `Color.secondary` kullanılıyor. Adlar koyu modda beyazla açılıyor (`Color.mix`).
  - Apple Haritalar'ın kendi mahalle adları bizimkilerle yer yer tekrarlanıyor.
    Flutter'daki OpenFreeMap altlığında da aynısı var; eşitlik için bırakıldı.
- **Konu anlatımı (en sonda):** CPU işi için aktör mü `Sendable` değer tipi mi, `Task` iptali
  ve debounce, ViewModel'in gerçekten gerektiği yer, `@FocusState`.
- **Bitti sayılır:** aynı uçlar için iOS ve Android aynı rotaları aynı sırada
  verir (testle); planlama sırasında arayüz donmaz.

### [x] Faz 7 — Anasayfa, onboarding, açılış animasyonu (~4-5 saat)
- **Yapılanlar (hepsi Claude):**
  - `DolmusCore/Places`: `nearestPlace(to:)` (Flutter'daki
    `LocationService.currentWithNearest`, 34.638 yer üzerinde Vincenty) ve
    `IzmirDistrict` (etiketten ilçe adı; 30 ilçe, `trNorm` ile). 4 yeni test.
  - Anasayfa (`HomeView`, `HomeParts`, `HomeModel`):
    - Başlık ve konumun ilçesiyle hava durumu.
    - "Konum veya adres ara" girişi (yol tarifini açar).
    - Ev/İş/Önemli Noktalar çipleri. Ayarlı değilse adres sorar; basılı
      tutunca değiştir/kaldır.
    - Etkinlik kartı.
    - Yakındaki hatlar: gezinmeyen mini harita, 5 renkli hat ve özet etiketi.
      Satıra ya da haritaya dokununca konum Harita'da açılır.
    - Son 3 arama: dokununca haritada, okla yol tarifi.
    - Konum alınamazsa açıklama ve yeniden dene; izin reddedildiyse "Ayarlar'ı aç".
    - En yakın yer araması `@concurrent` ile ana aktörün dışında (debug'da ~12 ms).
  - Açılış (`SplashView`, `KeyframeAnimator`):
    - Dolmuş soldan easeOutCubic ile kayar; yazı animasyonun %35'inden sonra
      belirip yukarı kayar. Hareket azaltılmışsa dolmuş kaymaz.
    - Veri en baştan arka planda yüklenir. İlk açılışta tanıtım hemen gelir;
      sonraki açılışlarda açılış ekranı veri hazır olunca kapanır, uzarsa
      "Yükleniyor…" yazar.
  - Tanıtım (`OnboardingView`):
    - Sayfalı `TabView`: Atla/İleri/Başla düğmeleri ve sayfa noktaları.
    - Karşılama sayfasında dolmuş `PhaseAnimator` ile hafifçe sallanır.
    - Son sayfada konum izni bağlam içinde istenir.
    - Görülme bayrağı `@AppStorage("onboarding_done")`.
  - Zoom geçişi: `RouteStack` bir `@Namespace`'i environment ile paylaşır.
    Anasayfa'daki etkinlik kartı → Etkinlikler ve etkinlik kartı → detay
    `matchedTransitionSource` + `.navigationTransition(.zoom)` kullanır.
    Belgede kaynağı bulunamayan zoom'un ne yaptığı yazmadığı için zoom
    yalnızca kaynağı kesin bu iki geçişte.
  - Uygulama ikonu Icon Composer biçiminde (`AppIcon.icon`):
    - Android'in düz ikonu görüntü işlenerek katmanlara ayrıldı: marka
      mavisinden otomatik gradyan zemin, beyaz rota+iğne ve dolmuş. Katmanlar
      birleşince asıl ikonla aynı.
    - Eski `AppIcon.appiconset` kaldırıldı.
- **Doğrulama:** 70 test yeşil. Gerçek hareketlerle (geçici XCUITest) denenenler:
  - İlk açılış: tanıtımın üç sayfası, konum izni, "Başla".
  - Anasayfa: konum, mini harita, satırdan Harita'ya ve geri.
  - Ev'i ayarlayıp yol tarifi, basılı tutup kaldırma.
  - Önemli Noktalar → kategori → Harita → geri.
  - Etkinlik kartı ve detayda zoom geçişi; son aramadan yol tarifi.
  - Koyu mod ve büyük yazı boyutu.

  Açılış animasyonu karelerle, ikon ana ekranda görüldü. Faz 5–6 senaryoları
  yeniden geçti.
- **Bulgular:**
  - Kübik anahtar kare Hermite eğrisi kuruyor: başlangıç hızı 3 × yol ÷ süre,
    bitiş hızı 0 verilince eğri tam easeOutCubic oluyor, (t−1)³.
  - Devre dışı birincil düğme yarı saydamdı; klavyenin üstünde dururken
    altındaki liste içinden görünüyordu. Artık soluk ama opak.
  - Simülatörün simüle konumu `simctl privacy` işlemlerinden sonra zaman zaman
    düşüyor. Anasayfa o zaman 12 sn sonra "Konumun alınamadı." gösteriyor
    (beklenen davranış); konum yeniden verilince düzeliyor.
  - Icon Composer biçimi Xcode'un dosya şablonundaki `icon.json` (`fill`,
    `groups[].layers[].image-name`) ve `Assets/` klasörü. actool derliyor ve
    yedek PNG'leri (`AppIcon60x60@2x.png`…) de üretiyor. Cam, gölge ve koyu/tonlu
    görünüm ince ayarı Icon Composer'da açılıp yapılabilir.
- **Çıktı:** Anasayfa (hava durumu, arama girişi, Ev/İş/Önemli Noktalar çipleri,
  yakınındaki hatlar mini haritası, etkinlik girişi, son aramalar), ilk açılış
  tanıtımı (bağlam içinde konum izni), kayan dolmuş animasyonu; Icon Composer ile
  katmanlı (Liquid Glass) uygulama ikonu — şimdilik Android'deki düz ikon kullanılıyor.
- **Parçalar:** S7.1 `KeyframeAnimator`/`PhaseAnimator` ile açılış animasyonu · S7.2
  sayfalı onboarding · S7.3 anasayfa bileşimi (mini harita kartı, yatay çipler) ·
  S7.4 `matchedTransitionSource` + zoom geçişi · S7.5 `@AppStorage` bayrağı.
- **Konu anlatımı (en sonda):** animasyon sistemi (örtük/açık, geçişler, faz ve anahtar kare
  animasyonları), kaydırma API'leri, view bileşimi.
- **Bitti sayılır:** reklam/analitik dışında Android ile özellik eşitliği.
- **Erken yayın noktası:** buradan Faz 8 + Faz 10 ile reklamsız yayınlanabilir.

### [x] Faz W — Widget'lar (iOS'a özgü, interaktif, ~5-7 saat)
- **Kapsam (v1):**
  1. "Eve / İşe": küçük, orta ve kilit ekranı (dikdörtgen, satır içi, yuvarlak).
     Yön saate göre (04:00–13:59 İşe, sonrası Eve); ⇄ düğmesi uygulamayı açmadan
     çevirir. Dokununca tarif haritada açılır. Ev ya da İş yoksa "adresini ekle".
  2. "Favori hatlarım": küçük (seçilen tek hat, `AppIntentConfiguration`), orta
     (ilk 3–4 favori). Dokununca hat detayı açılır.
  3. Control Center kontrolü: "Yol tarifi" ve "Eve git".
- **Mimari kararlar:**
  - **Widget veriyi kendisi yüklemez.** Ölçüm: bütün veri belleğe +32,4 MB,
    planlayıcı +3,6 MB ekliyor; eklentinin bellek sınırı dar (Apple sayı vermiyor).
    Uygulama `WidgetSnapshot`'ı kurup App Group'a (`group.com.izmirdolmus.app`)
    yazar, widget yalnızca okur. Özet 36 KB (çoğu 410 hatlık katalog; tarifler ve
    favoriler 1,5 KB); release'de kurulması ~57 ms.
  - **Özet ne zaman yazılır:** favoriler, Ev/İş ya da ücretler değişince ve uygulama
    arka plana geçince. Ardından `WidgetCenter.shared.reloadTimelines(ofKind:)`.
  - **Dokunuş:** `widgetURL`/`Link` ile `izmirdolmus://…` → `onOpenURL` → Router.
    `widgetURL` adresi kapsayan uygulamada açar (SDK belgesi), özel şema yeterli.
    Faz 8'deki S8.4 burada yapılır.
  - **Kontrol:** `OpenURLIntent` yalnızca Universal Link açıyor (SDK belgesi).
    Kontrol bu yüzden uygulamayı kendisi açan bir App Intent ile yapılır
    (`supportedModes`); ayrıntı SW.10'da doğrulanacak.
  - **Sefer saati verisi yok:** widget'lar uygulamadaki gibi tahmini süre ve ücret gösterir.
  - **İmza:** projede Team yok. Simülatörde App Group hesapsız çalışır; gerçek
    cihaz için Apple Developer hesabı gerekir (Faz 10).
- **Parçalar** (S = sen, B = ben):
  - SW.1 (S, yapılandırma) Widget Extension hedefi: ürün adı `IzmirDolmusWidgets`;
    Live Activity, Control ve Configuration App Intent seçenekleri açık; iOS 26.0,
    Swift 6; `DolmusCore` bağlantısı.
  - SW.2 (S) App Groups yeteneği (iki hedef), `izmirdolmus` URL şeması, paylaşılan
    depo kodu (`AppGroup`).
  - SW.3 (B, yapıldı) `WidgetSnapshot` ve `CommuteDirection` (`DolmusCore/Widget`),
    4 test.
  - SW.4 (S) uygulama tarafı: özeti yazmak ve widget'ı tazelemek (`WidgetSync`).
  - SW.5 (S) `TimelineProvider`: placeholder, snapshot, timeline, yenileme politikası.
  - SW.6 (S) görünümler: aileler (`widgetFamily`), `containerBackground`,
    `widgetURL`, renk modları (`widgetRenderingMode`, `widgetAccentable`).
  - SW.7 (S) `Widget` ve `WidgetBundle` tanımları.
  - SW.8 (S) etkileşimli ⇄ düğmesi: `AppIntent` + `Button(intent:)`.
  - SW.9 (S) yapılandırılabilir favori hat widget'ı: `AppEntity`, `EntityQuery`,
    `WidgetConfigurationIntent`.
  - SW.10 (S) Control Center kontrolü: `ControlWidget`, `ControlWidgetButton`.
  - SW.11 (B) derin bağlantılar (`onOpenURL` → Router). Doğrulama: widget'ları
    simülatörde ana ekrana ve kilit ekranına ekleyip açık, koyu ve renklendirilmiş
    görünümde bakmak.
- **Yapılanlar (2026-10-29):**
  - **Kim yaptı:** SW.1'i ve iki entitlements dosyasındaki grubu sen yaptın. App
    Group penceresi Team olmadan açılmadı, Info.plist düzenleyicisinde de zorlandın.
    Kalan yapılandırmayı ve, isteğin üzerine, SW.5–SW.11'i ben yazdım; anlatımı
    parçalarla birlikte verdim.
  - **`DolmusCore/Widget`:**
    - `WidgetSnapshot`: tarifler, favoriler, hat kataloğu.
    - `CommuteDirection` ve `CommuteOverride`: ⇄ ile seçilen yön sıradaki
      otomatik değişime kadar geçerli.
    - `AppGroup`: ortak klasör ve ayarlar.
    - `DeepLink`: `izmirdolmus://` adresleri.
  - **`DolmusCore/Fares/FeeTier`:** ücret renk eşikleri tek yerde; uygulama ve
    widget'lar kendi renk kataloğuna çeviriyor.
  - **Uygulama:**
    - `WidgetSync`: girdiler (Ev, İş, favoriler, ücretler) değişince özeti yazar ve
      widget'ları tazeler.
    - `Router.open(_:)` ile `RootView`'daki `onOpenURL` ve `PendingDeepLink`: dışarıdan
      gelen adresleri ekrana çevirir.
  - **Eklenti (`IzmirDolmusWidgets`):**
    - "Eve / İşe": küçük, orta, kilit ekranı; ⇄ `ToggleCommuteDirectionIntent`.
    - "Favori hatlar": `AppIntentConfiguration`, `HatEntity`, `HatQuery` (öneriler ve
      Türkçe harf duyarsız arama).
    - Kontroller: "Yol tarifi", "Eve git".
  - **`Shared/` klasörü:** iki hedefte birden derlenir; kontrollerin intent'leri ve
    `PendingDeepLink` orada.
- **Doğrulama:** 79 paket testi yeşil. Simülatörde UI testiyle, gerçek hareketlerle:
  - widget'ları ana ekrana ekleme;
  - İş değişince tazelenme;
  - ⇄ (uygulama açılmadan);
  - "Edit Widget" ile hat seçme (öneri listesinde favoriler, arama kutusu var);
  - orta boyda satırdan hat detayı;
  - widget'tan haritada tarif;
  - Control Center'a kontrol ekleyip uygulama kapalıyken dokunma ("Yol tarifi"
    sayfası açıldı);
  - dört adresin (`hat`, `trip`, `plan?to=home`, `settings`) doğru ekranı açması.

  Hat seçicideki arama kutusunu denemedim.
- **Bulgular:**
  - **App Group penceresi:** Team yokken grupları hesaptan yükleyemiyor
    (`IDEDynamicCapabilityItemModelError error 3`). Simülatörde `.entitlements`
    dosyasına elle yazmak yetiyor. Simülatör derlemeleri yetkileri
    `__TEXT,__entitlements` bölümüne gömüyor; `codesign -d` boş görünüyor.
  - **Etkileşimli düğme:** `Button(intent:)` dokunuşundan sonra widget,
    `reloadTimelines` çağrılmadan yeni çizelgeyle çizildi.
  - **`MemberImportVisibility`:** eklenti hedefinde açık; `Button(intent:)` kullanan
    dosya `AppIntents`'i kendisi import etmeli.
  - **Yapılandırma farkı:** `StaticConfiguration`'lı widget'ın bağlam menüsünde
    "Edit Widget" yok, `AppIntentConfiguration`'lının var.
  - **Dokunma alanları:** orta boyda her `Link` ayrı bir dokunma alanı (erişilebilirlik
    ağacında ayrı düğme). Küçük boyda tek `widgetURL` kullanıldı.
  - **Kontroller:**
    - `OpenURLIntent` yalnızca Universal Link açıyor. Kontrol bu yüzden
      `supportedModes = .foreground` bir intent'le yapıldı: uygulama öne gelir,
      `perform` uygulamada çalışır.
    - Intent'in iki hedefte birden derlenmesi gerekti: iki hedefin paylaştığı,
      Xcode'la eşitlenen `Shared/` klasörü.
    - Uygulama kapalıyken açılışta istek ilk çizimden önce geliyor;
      `onChange(…, initial: true)` yakalıyor.
  - **Dış adres onayı:** `simctl openurl` ve `XCUIApplication.open` "Open in …?"
    onayı gösteriyor. Widget dokunuşu göstermiyor.
  - **iOS 26/27 API'leri:** iOS 26'da `openAppWhenRun` kullanımdan kaldırıldı,
    yerine `supportedModes`. iOS 27 SDK'da `allowedExecutionTargets` var; en düşük
    hedef 26 olduğu için kullanılmıyor.
- **Konu anlatımı (parçalarla birlikte):**
  - widget eklentisinin yaşam döngüsü: ayrı süreç, zaman çizelgesi, yenileme bütçesi;
  - uygulama ↔ widget veri akışı (App Group);
  - aileler ve renk modları;
  - App Intents: yapılandırma, etkileşim, kontrol;
  - derin bağlantılar;
  - UIKit dönemi karşılıkları (Today extension, `NCWidgetProviding`).
- **Bitti sayılır:**
  - widget'lar ana ekranda ve kilit ekranında doğru veriyle görünür;
  - ⇄ düğmesi uygulamayı açmadan yönü çevirir;
  - dokunuşlar doğru ekrana gider;
  - favori ya da Ev/İş değişince widget kendiliğinden tazelenir.

### [x] Faz Y — Yolculuk modu (Live Activity, interaktif, acele yok, ~8-12 saat)
- **Fikir:** seçilen tarif "Yolculuğu başlat" ile canlı takip edilir. Kilit ekranında
  ve Dynamic Island'da o anki adım görünür: "Durağa yürü · 210 m" → "Bornova–Altındağ'a
  bin" → "İnişe 2,3 km" → "Sıradaki durakta in" → "Aktarma" → "Vardın". İnişe
  yaklaşınca uyarı verilir.
- **SDK'da doğrulanan sınırlar (2026-10-29):**
  - **Live Activity:**
    - Yalnızca uygulama öndeyken başlatılır (ya da `LiveActivityIntent` ile).
    - Arka planda güncellenir ve bitirilir.
    - İçerik durumu en çok 4 KB.
    - Biten etkinlik kilit ekranında en çok dört saat kalır.
    - `update(_:alertConfiguration:)` güncellemeyle birlikte uyarı verir.
    - `ActivityStyle` (`.standard`/`.transient`) iOS 18'de geldi.
  - **Arka planda konum (`CLBackgroundActivitySession`, iOS 17):**
    - "Kullanırken" izniyle arka planda konum verir; mavi durum çubuğu/hap görünür.
    - `UIBackgroundModes`'ta `location` gerekir.
    - Oturum yalnızca uygulama öndeyken başlar, arka planda sürer.
    - Uygulama arka planda yeniden açılırsa oturum hemen yeniden kurulmalıdır.
    - "Her zaman" izni gerekmez.
  - **Konum akışı:** `CLLocationUpdate.liveUpdates(.otherNavigation)` navigasyon
    kullanımına ayarlı. Bölge izleme için `CLMonitor` (iOS 17) da var.
  - **Simülatör:** `simctl location start --speed=<m/sn> <enlem,boylam>…` bir rota
    boyunca konum üretir. Bir dolmuş yolculuğu bacak bacak benzetilebilir.
- **Tasarım:**
  - **Çekirdek (`DolmusCore`), `JourneyTracker`:** tarifin bacakları ve konumdan
    şunları çıkarır:
    - o anki adım,
    - binişe ve inişe kalan yol boyu mesafe (güzergaha izdüşüm),
    - uyarı eşikleri (inişe ~400 m ve ~150 m),
    - GPS gürültüsüne karşı histerezis,
    - rotadan çıkma.

    Gerçek tarifler boyunca üretilmiş gürültülü sentetik izlerle test edilir.
  - **Uygulama, `JourneySession`:**
    - Live Activity'yi başlatır, günceller, bitirir.
    - Konum akışını yönetir; yeniden açılışta sürdürür.
    - Live Activity kapalıysa uyarı için yerel bildirim yedeği.
  - **Live Activity arayüzü** (widget eklentisinde, `ActivityConfiguration`):
    - kilit ekranı görünümü;
    - Dynamic Island: genişletilmiş bölgeler, compact leading/trailing, minimal;
    - düğmeler: "Bitir" ve "Sonraki adım" (`LiveActivityIntent`).
  - **Paylaşılan tür:** `ActivityAttributes` hem uygulamada hem eklentide
    derlenmeli (hedef üyeliği). `DolmusCore`'a konamaz: ActivityKit macOS'ta yok,
    paket ise Mac'te test ediliyor.
- **Parçalar:**
  - SY.1 (B) tasarım ve sınırlar anlatımı.
  - SY.2 (B) `JourneyTracker` ve sentetik iz testleri.
  - SY.3 (S, yapılandırma) `NSSupportsLiveActivities`, Background Modes › Location
    updates, paylaşılan dosyanın hedef üyeliği, konum izni metninin güncellenmesi.
  - SY.4 (S) `ActivityAttributes` ve `ContentState`.
  - SY.5 (S) kilit ekranı ve Dynamic Island arayüzü.
  - SY.6 (S) başlatma, güncelleme, bitirme (`JourneySession`).
  - SY.7 (S) arka planda konum ve yeniden açılışta sürdürme.
  - SY.8 (S) uyarılar (`AlertConfiguration`, yerel bildirim yedeği).
  - SY.9 (S) `LiveActivityIntent` düğmeleri.
  - SY.10 (B+S) simülatörde rota benzetimiyle uçtan uca deneme. Gerçek cihazda
    yürüyüş ve dolmuş denemesi sende.
- **Adımlar ve ilerleme (2026-10-31):** kodu sen ekliyorsun, yapılandırmayı ben yapıyorum;
  kod önce bende derlenip simülatörde denenir, sonra verilir.
  - [x] **Y1:** Live Activity iskeleti (SY.3–SY.6'nın elle ilerleyen hali): başlat,
    sonraki adım, bitir; kilit ekranı ve Dynamic Island. Eklendi; derleniyor ve
    simülatörde çalışıyor.
  - [x] **Y2 (SY.2):** `JourneyTracker` (`DolmusCore/Trip`) ve sentetik iz testleri
    repoda; 8 test geçiyor, bilerek yapılan yedi bozma yakalandı.
  - [x] **Y3 (SY.7, SY.8, Claude, 2026-11-02):** `JourneySession` konumu
    `CLLocationUpdate.liveUpdates(.otherNavigation)` ile dinler; `CLBackgroundActivitySession`
    açık kaldıkça "kullanırken" izniyle arka planda da gelir (`UIBackgroundModes`:
    `location`). Ölçümler `JourneyTracker`'a gider; kart yalnızca ekranda görünen bir şey
    değişince (adım, uyarı, 10 m'lik mesafe adımı) ya da 3 dakikada bir güncellenir.
    Uyarılar `AlertConfiguration` ile: durağa gelince, inişe ~400 m ve ~150 m kala,
    güzergahtan çıkınca, varınca. Kart 5 dakika güncellenmezse "Konum güncellenmiyor"
    (`staleDate`). Varınca konum kapanır, "Vardın" kartı 5 dakika kalır. Canlı Etkinlikler
    kapalıysa uyarılar yerel bildirimle gelir; ilerleme uygulamadaki bantta da yazar.
  - [x] **Y4 (SY.9, Claude, 2026-11-02):** karttaki "Sonraki adım" ve "Bitir"
    (`LiveActivityIntent`, uygulamanın sürecinde çalışır). Süren yolculuk cihazda saklanır
    (`Journey` artık `Codable`); açılışta kart hâlâ duruyorsa takip kaldığı bacaktan
    sürer, kaydı olmayan kartlar kapatılır, yeni yolculuk eskileri kaldırır. Kullanıcı
    kartı kilit ekranından kaldırırsa yolculuk da biter. Karta dokununca
    `izmirdolmus://journey` süren tarifi haritada (yeniden planlamadan) açar.
- **Deneme (2026-11-02, kullanıcının isteğiyle Claude yaptı):** iPhone 18 Pro simülatöründe
  UI testiyle: kompakt ve genişletilmiş ada, kilit ekranı kartı (gerçek kilitle de),
  her adımda güncelleme, varış, varmadan "Bitir" (kart hemen kalkıyor), arka plan →
  ön plan → bildirim merkezi → harita. Kullanıcının bildirdiği "donma" bizden değil:
  kayıtlarda SpringBoard'un üst kenar hareketi (`_UIExclusiveTouchGestureRecognizer:
  Changed`) bitmeden kalmış, dokunuşları o tutuyordu; uygulamanın ana thread'i boştaydı.
- **Deneme (Y3–Y4):** UI testi konumu Bornova Metro → Şirinyer tarifinin gerçek
  noktaları boyunca adım adım taşıdı, uygulama arka plandayken: kart "Buca - Bornova
  dolmuşu · 10,8 km" → "Hazırlan, inişe az kaldı · 240 m" (Dynamic Island kendiliğinden
  genişledi) → "Varışa yürü · 250 m" → "Vardın"; uygulamada yolculuk kendiliğinden
  kapandı. Karttaki düğmeler, uygulamayı kapatıp açınca sürdürme, karta dokununca
  harita ve karttan "Bitir" ayrı bir testte geçti. Denenmedi: yerel bildirim yedeği
  (Canlı Etkinlikler kapalıyken), bayat kart, kartı kaydırıp kaldırma, güzergahtan
  çıkma uyarısı (çekirdek testleri var), gerçek cihazda yürüyüş ve dolmuş.
- **Bulgular (Y1):**
  - Uygulama kapanıp yeniden açılınca (Xcode'un her ⌘R'ı da) `JourneySession` süren
    etkinliği unutuyor: eski kart kilit ekranında güncellenmeden kalıyor, yeni yolculuk
    ikinci bir kart açıyor. Varıştan sonra beş dakika kalan "Vardın" kartı da yeni
    yolculuğun kartının üstüne biniyor. Y4'te çözüldü.
  - Uygulama yeni kurulduğunda sistem eklentiyi birkaç saniye tanımıyor
    (`chronod`: "Ignoring restricted or unknown extension"). O sırada başlatılan
    etkinlik oluşuyor ama çizilmiyor.
  - Yeni kurulumda ilk etkinliğin altında sistem "Allow Live Activities from …?"
    diye soruyor.
  - `Activity` `Sendable` değil, `update`/`end` ana aktörde çalışmıyor; Swift 6
    "sending 'activity' risks causing data races" hatası veriyor. Etkinlik kimlikle
    tutulup `@concurrent` fonksiyonda `Activity.activities`'ten yeniden bulunuyor.
- **Riskler:**
  - GPS doğruluğu (şehir içi, kapalı alan).
  - Dolmuşun güzergahtan sapması.
  - Pil.
  - App Review'da arka planda konumun gerekçesi: kullanıcının başlattığı, görünür
    ve yolculuk bitince kapanan bir özellik olmalı.
- **Konu anlatımı:**
  - ActivityKit: öznitelikler, içerik durumu, yaşam döngüsü, eskime;
  - Dynamic Island düzeni;
  - arka planda konum ve iOS'un uygulama yaşam döngüsü;
  - App Intents'in uygulama sürecinde çalışması;
  - yerel bildirimler;
  - UIKit/GCD karşılıkları (`allowsBackgroundLocationUpdates`, `CLLocationManager` delegeleri).
- **Bitti sayılır:**
  - simülatörde benzetilen bir yolculukta adımlar doğru sırayla ilerler;
  - inişe yaklaşınca uyarı gelir;
  - Dynamic Island ve kilit ekranı doğru görünür;
  - yolculuk bitince etkinlik ve konum oturumu kapanır.

### [x] Faz 8 — Kalite: erişilebilirlik, performans, testler (~3-4 saat)
- **Çıktı:** VoiceOver ve Dynamic Type uyumu, gereksiz yeniden çizimlerin
  temizliği, kritik akış UI testi, değerlendirme isteği; isteğe bağlı olarak
  izmirdolmus.com hat sayfalarından uygulamaya Universal Link.
- **Parçalar:** S8.1 erişilebilirlik etiketleri · S8.2 `Self._printChanges()` ile
  yeniden çizim avı · S8.3 bir akış için XCUITest · S8.4 `onOpenURL` → Router ·
  S8.5 `requestReview` kuralları.
- **Yapılanlar (hepsi Claude, 2026-10-31 – 11-02):**
  - **Kalıcı UI testi (S8.3):** `IzmirDolmusUITests` hedefi, paylaşılan şemanın Test
    eyleminde (⌘U paket testleriyle birlikte koşar). Test modu (`-uiTesting`, yalnızca
    Debug, `AppEnvironment`): ağ istekleri hazır cevaplarla döner, ayarlar her açılışta
    silinen ayrı bir alanda, önbellekler geçici klasörde; gerçek sunuculara ve
    simülatördeki asıl veriye dokunulmaz. Akışlar: tanıtım; hat arama → favori →
    Favoriler → çıkarma; yol tarifi → seçenek → adım adım; etkinlik (konumsuz ve
    konumlu) → haritada göster → geri; Önemli Noktalar → tür → yer; haritada uzun
    basma → yakın hatlar → hat;
    geri bildirim gönderimi (sahte forma); derin bağlantı; değerlendirme isteği (koşullar
    hazırken kart çıkar, ilk kullanım gününde çıkmaz).
    Elemanlar koordinatla değil erişilebilirlik etiketleriyle bulunur. Yolculuk modu
    için `JourneyModeTests`: konum gerçek bir tarifin noktaları boyunca taşınırken
    (uygulama arka planda) kart, uyarı ve varış; karttaki düğmeler, yeniden açılışta
    sürdürme, karta dokunma.
  - **Erişilebilirlik (S8.1):**
    - Apple'ın denetimi (`performAccessibilityAudit`) 14 ana ekranda, varsayılan ve
      en büyük yazı boyutunda. Test dokunma alanı, açıklama ve öğe türü denetimlerinde
      düşer; kontrast, Dynamic Type ve kesik metin raporlanır (aşağıda, Bulgular).
    - Dokunma alanları en az 44 pt (`tapTarget()`): Tümünü gör, Temizle, Yenile, yol
      tarifi oku, iki "Konumumu kullan", kapatma düğmeleri, yakın hat oku, Haritalar'da aç.
    - İkincil metin rengi `TextSecondary` (açık #5F6979, koyu #9C9CA3; yüksek
      kontrastta daha koyu/açık). Sistemin `.secondary`'si küçük yazıda beyaz zeminde
      yaklaşık 3,5:1 kalıyordu; yeni renk açık zeminlerde 4,9–5,6:1 (Flutter'daki
      #667085 tonuna yakın). Arama ipucu ve kaynak satırı soluk (`.tertiary`) değil.
    - VoiceOver: `~`, `–`, `₺` ve `→` içeren etiketlerin okunuşu açık (`spokenFee`,
      `spokenDistance`; "40–65 ₺" → "40 ile 65 lira arası"). Hat satırı, ücret bölgesi,
      yakın hat, tarif kartı ve şeridi tek öğe; seçili çip ve satırlar `isSelected`;
      iki sorudaki "Evet" sorusuyla birlikte; basılı tutma menülerinin karşılığı
      (`accessibilityActions`); haritadaki noktalar adıyla düğme; harita mesajı ve geri
      bildirim sonucu okunur (`AccessibilityNotification.Announcement`); başlıklar
      `isHeader`; dekoratif görseller gizli. Widget'lar ve Live Activity'de süre,
      ücret, adım ve mesafe okunuşları.
    - Dynamic Type: büyük boyutlarda yan yana sığmayan düğmeler alt alta (tarif bandı,
      nokta paneli, yolculuk düğmeleri), satırlar alt alta, sabit yükseklikler
      `minHeight`, Önemli Noktalar ızgarası genişler. Harita üstündeki yüzen kontroller
      xxxLarge'da, alt bant accessibility2'de durur: yazı sınırsız büyüyünce haritayı
      kaplıyordu.
  - **Yeniden çizim avı (S8.2):** geçici bir kopyada 18 görünümün `body`'sine
    `Self._logChanges()` kondu, uygulama UI testiyle gezdirildi, kayıtlar
    `log stream` ile toplandı. Boşta bekleme ve Anasayfa kaydırma: 0 yeniden hesaplama.
    Haritayı kaydırma: yalnızca nokta işaretleri (16), `MapScreen` 0. Hat aramada her
    harfte yalnızca görünen 5–10 satır. Bulunup düzeltilen: bu fazda eklenen
    `@Environment(\.requestReview)` her ortam güncellemesinde "değişmiş" sayılıyor,
    sekme değişince bütün haritayı yeniden kurduruyordu; istek `MainTabView`'a taşındı.
    Bilerek bırakılan: açılışta `HomeView` 6 kez `_client changed` ile (APIClient
    `Equatable` değil; açılıştan sonra olmuyor). Tek sözlükteki `Router.paths`
    yüzünden sekme değişince var olan `RouteStack`'ler yeniden hesaplanıyor (Faz 2'deki
    karar; ucuz).
  - **Ana aktörde iş:** release'de Mac'te ölçüldü: yer araması 2,5–6 ms (en kötü 18 ms),
    hat araması 0,5 ms, kategori listesi 4–15 ms. Önemli Noktalar listesi artık bir kez
    ve ana aktörün dışında hesaplanıyor (önceden her çizimde, ana thread'de). Yer
    araması değiştirilmedi.
  - **Değerlendirme isteği (S8.5):** `ReviewPolicy` (DolmusCore, Flutter'daki
    `ReviewPrompt` kuralları: en az 2 başarılı yol tarifi, ilk kullanım gününden
    sonraki bir gün, en çok 3 deneme, aralarında 7 gün; 7 test) ve `ReviewStore`.
    Başarılı yol tarifinden sonra haritadan çıkılırken (Geri ya da başka sekme)
    `requestReview`. Debug'da sistem kartı her istekte gösteriyor ("Enjoying İzmir
    Dolmuş?", beş yıldız, "Not Now"); TestFlight ve App Store'da gösterip göstermemeye
    sistem karar verir.
  - **S8.4** (`onOpenURL` → Router) Faz W'de yapıldı. Universal Link Faz 10'a kaldı
    (alan adında `apple-app-site-association` ve Team gerekir).
- **Doğrulama (iPhone 18 Pro simülatörü):** şemanın bütün testleri geçiyor: 99 paket
  testi, 10 akış testi, 2 Yolculuk modu testi ve iki erişilebilirlik denetimi
  (varsayılan ve en büyük yazı boyutu; zorunlu denetimlerde sorun yok). İlk denetimde
  Anasayfa'da 20 sorun vardı (kontrast, dokunma alanı, kesik metin); düzeltmelerden
  sonra kalanlar aşağıdaki yanlış alarm türlerinden.
- **Bulgular:**
  - **Denetimin yanlış alarmları:** cam düğmelerin ve iOS 26'nın yarı saydam
    sheet'lerinin arkasında harita olunca kontrast ölçümü haritaya göre değişiyor; harita
    üstü kontrollerde bilerek sınırlanan yazı boyutu "Dynamic Type yok" sayılıyor;
    VoiceOver etiketi görünen metinden uzun olunca ("40 ile 65 lira arası" / "40–65 ₺")
    metin "kesik" sayılıyor; sistemin araç çubuğu düğmeleri, liste başlıkları, MapKit'in
    "Yasal" bağlantısı. Gerçek cihazda güneş altında bakılmalı: renkli camlı düğmelerde
    beyaz yazı ve "Adım adım" sheet'i haritanın üstünde yarı saydam; gerekirse
    `presentationBackground` ile opaklaştırılır.
  - **Argüman alanı:** `-anahtar değer` başlatma argümanları ad verilmiş `UserDefaults`
    alanında da öncelikli (macOS'ta denendi, testlerde görüldü). Testin başlangıç
    değerleri için iyi, ama uygulamanın değiştireceği bir değeri sabitler: tanıtım testi
    `-onboarding_done NO` ile "Başla"dan sonra hiç bitmiyordu.
  - **Test konumu:** `XCUIDevice.shared.location` UI testinden simülatöre konum veriyor;
    uygulama arka plandayken de ulaşıyor (Faz Y'nin rota testi bununla).
  - VoiceOver simülatörde çalışmıyor: ağaç ve etiketler testlerle denendi, sesli okuma
    gerçek cihazda denenmeli.
- **Konu anlatımı (en sonda):** SwiftUI performans modeli (bağımlılık takibi, kimlik,
  Instruments), erişilebilirlik, derin bağlantılar.
- **Bitti sayılır:** harita ve listeler takılmasız; VoiceOver ile ana akışlar
  tamamlanabilir; testler yeşil.

### Genel test turu ve düzeltmeler (2026-11-02/03)
- **Tur (kullanıcının isteğiyle, Claude):** sıfırlanmış iPhone 18 Pro'da yeni kurulum ve
  gerçek ağla, geçici bir XCUITest projesiyle 20'yi aşkın senaryo; açık, koyu, en büyük
  yazı ve yatay; konum yok, izin yok, İzmir dışı; widget'lar; Canlı Etkinlikler kapalıyken
  yolculuk; ayrıca geçici bir iPhone SE (küçük ekran). Uygulama günlüğünde SwiftUI,
  yerleşim, ActivityKit ya da widget hatası yok; uygulama hiç çökmedi. Canlı Etkinlikler
  kapalıyken yerel bildirim yedeği ("Durağa geldin", "Güzergahtan çıktın") ilk kez
  uçtan uca denendi ve çalışıyor.
- **Düzeltilenler:**
  - Yolculuk sürerken başka bir tarif açılınca bant eski yolculuğun durumunu ve
    "Bitir"ini gösteriyordu. Kontroller artık yalnızca süren yolculuğun kendi tarifinde
    (aynı seçenek, aynı uçlar); başka tarifte "Yolculuğu başlat" ve süren yolculuğun
    biteceği notu.
  - Süren yolculuk uygulamada görünmüyordu (Canlı Etkinlikler kapalıysa yeniden
    açılıştan sonra konum arka planda sürüp bitirecek yer yoktu). Anasayfa'da süren
    yolculuk kartı: uçlar, o anki adım, "Haritada göster", "Bitir". Kayıt 4 saatte
    düşer (`maxDuration`; açılışta ve takipte): unutulan yolculuk konumu günlerce açık
    tutmasın.
  - Anasayfa konumu bir kez alıyordu. Artık uygulama öne gelince konum alınamamışsa ya
    da 5 dakikadan eskiyse yeniden alınır; zamanında gelmeyen konum arkada beklenir
    (gelince kendiliğinden dolar); aşağı çekince konum, hava ve etkinlikler tazelenir;
    izin Ayarlar'dan verilip dönülünce kendiliğinden alınır. Yenilenirken eski sonuç
    görünür, konum gelmezse kalır. Bunu denerken çıkan: mini harita yeni konuma
    geçmiyordu (`Map(initialPosition:)` yalnızca ilk çizimde okunur); `.id` ile düzeldi.
  - iPhone yalnız dikey: yatayda Yol tarifi sayfası kullanılamıyordu (klavye ve "Rota
    bul" alanları örtüyordu), yakın hatlar listesi tam ekran ve kapatılamaz açılıyordu.
  - Koyu modda tarif şeridindeki hat adı ve Adım adım'daki dolmuş simgesi okunmuyordu
    (sabit `rideColors`); yazı ve simgede koyu zeminde açılıyor (`rideTextColor`).
  - UI testleri: `testOtherTripWhileJourneyActive` (başka tarif, Anasayfa kartı, karttan
    bitirme); sürdürme testi yeniden açılışta kartı da bekliyor. Derin bağlantılar
    `openLink` ile açılıyor: `app.open(_:)` uygulamayı adresle yeniden başlatıp test
    argümanlarını düşürebiliyordu (iki testte aralıklı hata kaynağıydı).
- **Doğrulama:** düzeltmelerin ilk halinde şemanın bütün testleri koştu: 99 paket ve 14
  UI testi geçti; yeni test `app.open(_:)` sorunu yüzünden düştü, `openLink` ile tek
  başına geçti. Son kodda 10 akış ve 3 Yolculuk testi yeniden koştu, 12'si geçti;
  değerlendirme testi, simülatörde sistem arayüzüne dokunan sorgular ~15 dakika takılınca
  düştü (o akışa dokunan değişiklik yok, ilk koşuda geçmişti). O gece Mac'in
  `mediaanalysisd`'si de yüklüydü; testler bu yüzden saatler sürdü. Ayrı denemelerle: konum
  sonradan gelince Anasayfa kendiliğinden doluyor; 5 dakika arka planda kalıp başka yerde
  dönünce ve aşağı çekince yenileniyor (mini harita dahil); izin arka plandayken verilip
  dönünce hatlar geliyor; 5 saatlik kayıtla açılışta yolculuk ve kartı kalkıyor, kayıt
  siliniyor; yatay çevirince uygulama dikey kalıyor; koyu modda şerit okunuyor; kart en
  büyük yazıda düğmeleri alt alta diziyor. Denenmedi: takip sürerken 4 saatte kapanma.
- **Kalan bulgular (düzeltilmedi):**
  - En büyük yazı boyutunda kelime ortasından bölünme: Anasayfa'da "Yakındaki Dolmuş
    Hatları" başlığı, haritadaki yakın hatlar listesinin satırları, Hatlar'daki ilçe adları.
  - (Düzeltildi, 2026-11-05: sheet'ler opak.) Haritanın üstündeki yarı saydam sheet'lerde
    (seçenekler, Adım adım, yakın hatlar) mavi güzergah çizgisi satırın arkasından bulanık
    şerit olarak görünüp satırı seçili gösteriyordu.
  - Flutter'la ortak:
    - İzmir dışında başlıkta en yakın İzmir yerinin ilçesi ve oranın havası görünüyor
      (İstanbul'da "Bergama · Yağmurlu"; en yakın yer aramasında uzaklık sınırı yok).
      Haritada "Konumum" kamera sınırına takılıyor.
    - Çok kısa mesafede (~70 m) yürümek yerine dolmuş öneriliyor.
    - "Yukarıda Belirtilen Sınırlar Arası Bindi" ve "İndi" kilit nokta çipi olarak
      görünüyor (routes.json'da 136 kez).
    - Önemli Noktalar listelerinde aynı yer iki kez ("X" ve "X · İlçe").
    - "~0 m" mesafeler ve hat bandında "~0 m yürü"; mini harita özeti "Bornova ·
      Bornova · 5 hat" (yer adı tekrarı; 5 üst sınır, 800 m'de 21 hat vardı).
    - Android hava durumu için Open-Meteo'nun ücretsiz API'sini kullanıyor; bu API
      yalnızca ticari olmayan kullanıma açık (reklamlı uygulama ticari sayılıyor), CC BY
      4.0 ile verinin yanında kaynak bağlantısı istiyor ve koordinat üç ondalıkla
      gidiyor (Apple'ın tanımında kesin konum). iOS WeatherKit'e geçti (Faz 10).
  - Küçük: `izmirdolmus://hat/m19` (küçük harf) bulunamıyor; harita ve planlayıcıdaki
    izin uyarısında "Ayarlar'ı aç" yok; planlayıcıda sonuçsuz aramada boş "Öneriler"
    başlığı; resmi dil karışıyor (sistemin "Yazım denetimi yapın"ı, Ayarlar'da "şoföre
    danışın"); SE'de "Sonraki adım" iki satıra kırılıyor; tek favorili orta boy widget
    boş görünüyor.
  - Sıfırlanmış simülatörde "Ayarlar'ı aç" Ayarlar'ın kök sayfasına açıldı (o sırada
    simülatörün SettingsSearchReindexService süreci çöküyordu); gerçek cihazda bakılmalı.

### Test kullanıcısı geri bildirimi (2026-11-05)
TestFlight'taki sürümü deneyen kullanıcının yedi maddesi ve yapılanlar:
- **Tema:** telefon koyu moddayken uygulama da koyuydu, haritada hat renkleri seçilmiyordu.
  Asıl tema artık açık (Flutter sürümü de yalnız açık); Ayarlar › Görünüm'deki "Cihazın
  koyu modunu kullan" açılırsa cihazı izler. Widget'lar ve Canlı Etkinlik sistemin
  görünümünü izlemeye devam ediyor.
- **Hatlar sekmesi:** ayrı büyüteç düğmesi yerine adı yazılı, otobüs simgeli sekme; sıra
  Flutter'daki gibi (Anasayfa, Harita, Hatlar, Favoriler, Ayarlar). Arama alanı başlığın
  altında hep görünür ama kendiliğinden açılmaz (sekme seçilince klavye açılıyor, liste
  görülemiyordu); kaydırınca klavye kapanır. Hatlar'ın kökünde de banner var.
- **Ücretler:** Ayarlar'daki elle güncelleme bölümü kaldırıldı (Flutter'da da yok); ücretler
  14 günde bir kendiliğinden güncellenmeye devam ediyor. `FareStore`'daki ilerleme durumu ve
  iptal de kaldırıldı.
- **WeatherKit künyesi:** kaldırılamaz: Apple, hava verisi gösteren uygulamada " Weather"
  işaretinin ve veri kaynakları bağlantısının görünür olmasını şart koşuyor. Değişmedi.
- **Yazı boyutu:** bütün metin stilleri 2 punto büyük (Figtree aynı puntoda SF'ten küçük
  görünüyor); Dynamic Type ile büyüme sürüyor. Navigation bar başlıkları aynı kaldı.
- **Yol tarifi:** Nereden → Nereye sayfasının ve haritanın üstündeki sheet'lerin (seçenekler,
  Adım adım, yakın hatlar, harita araması, Önemli Noktalar) zemini opak; arkadaki bulanık
  harita okumayı zorlaştırıyordu. Önerilen seçenek açık mavi zeminde ve büyük süreyle
  (Flutter'daki öne çıkan kart gibi).
- **Doğrulama:** UI testleri (15/15, iki erişilebilirlik denetimi dahil); simülatör koyu
  moddayken QA turu: uygulama açık temada açılıyor; Hatlar'da
  klavye kendiliğinden açılmıyor, kaydırınca kapanıyor; Ayarlar'da ücret bölümü yok;
  anahtar açılınca koyu, kapanınca açık; tarif sayfası opak; önerilen seçenek belirgin;
  büyük yazıyla Anasayfa, Hatlar, Ayarlar ve tarif paneli düzgün.
- **Bulgu:** cihaz koyu moddayken anahtar açılıp kapatılınca bulunulan sekmede tab bar'ın koyu
  cam rengi kalıyor; sekme değişince düzeliyor.

### [x] Faz 9 — Reklam (analitik ertelendi)
- **Ön koşul (sende):** AdMob'da iOS uygulaması ve reklam birimleri (banner, App Open,
  geçiş). Kullanıcı 2026-11-05'te oluşturdu; kimlikler `AdUnit.swift`'te ve Release'in
  `ADMOB_APP_ID`'sinde.
- **Kullanıcının yapacakları (hesap):**
  1. (yapıldı) admob.google.com › Apps › Add app › iOS › "Is the app listed on a supported app
     store?" No › ad "İzmir Dolmuş" › Add app; sonra Ad units › Add ad unit ile Banner,
     App open ve Interstitial. Uygulama kimliğini ve üç birim kimliğini Claude'a ver.
  2. Uygulama AB ya da Birleşik Krallık'ta da yayınlanacaksa: AdMob › Privacy & messaging ›
     European regulations › mesaj oluştur ve yayınla (yoksa oradaki kullanıcılara reklam
     gösterilmez). Yalnızca Türkiye'de yayınlanacaksa gerekmez (App Store Connect ›
     Pricing and Availability).
  3. App Store Connect › App Privacy: `AppStore/metadata-tr.md`'deki yeni cevaplar.
  4. Flutter repo'sunda `privacy-ios` dalını birleştir, siteyi yayına al (güncel gizlilik
     politikası ve `app-ads.txt`). (Yapıldı, 2026-11-05) Claude yerelde birleştirdi
     (`798ff92`), kullanıcı VS Code terminalinden push etti; site push'tan ~50 dk sonra
     yayına girdi (gizlilik sayfası "4 Kasım 2026", `app-ads.txt` düz metin). Site push'la
     hemen yayınlanmıyor; yayını Cloudflare hesabı olan Mert yapıyor.
  5. Yayından sonra AdMob › Apps › İzmir Dolmuş › App settings'te uygulamayı App Store
     kaydına bağla.
- **Kararlar (2026-11-04):**
  - Kapsam yalnızca reklam: kullanıcı reklamı istedi; analitik (Firebase) ayrı SDK ve
    ayrı hesap adımı, bu sürüme alınmadı.
  - SDK: Google Mobile Ads 13.12.0, Swift paketi (UMP 3.1.0 onunla geliyor); projenin
    ilk uzak paketi, `Package.resolved` repo'da.
  - Formatlar ve kurallar Android'deki gibi (`AdPolicy`): banner; App Open öne gelişte
    günde bir, istendikten sonra 4 sn içinde hazırsa (geç kalırsa sonraki öne gelişe
    saklanır, 4 saatte bayatlar); geçiş reklamı kullanıcı bir ekrandan geri dönünce günde
    bir, 350 ms sonra; ilk oturumda tam ekran reklam yok; iki tam ekran reklam arası 90
    sn. iOS'a özgü: yolculuk sürerken, uygulama bir adresle (widget, Live Activity,
    Control Center) açılınca ve aynı öne gelişte bir izin penceresi açıldıysa App Open yok.
  - Banner (karar noktası): her ekranın altında, tab bar'ın hemen üstünde; ekranın kendi
    alt çubuğu (hat detayındaki "Haritada göster") banner'ın üstünde. Harita'da yok
    (altını sheet'ler kullanıyor), Hatlar'ın kökünde yok (arama ve klavye), yol tarifi
    sheet'inde yok; Favoriler'in kökünde collapsible (Flutter'daki gibi); klavye açıkken
    gizli. Boyut standart adaptive (~60 pt, kullanıcının kararı): SDK 13'ün önerdiği
    "large" (~125 pt) tab bar'la birlikte ekranın dörtte birini kaplıyordu; standart boyut
    deprecated, derlemede bir uyarı kalıyor.
  - Geri dönüş, yığının yolu kullanıcı geri gidince kısaldığında anlaşılır (`RouteStack`'in
    yol bağlantısı); `Router`'ın kendi gezinmesi bu bağlantıdan geçmediği için Flutter'daki
    "eylem pop'u" ayrımına gerek kalmadı.
  - İzin sırası: UMP rıza bilgisi (oturumda bir kez; AB ve Birleşik Krallık'ta form,
    Türkiye'de yok) → izleme izni (ATT, bir kez; konum izni cevaplanmadan sorulmaz) → SDK.
    Tanıtımı geçmiş kullanıcıda rıza, SDK ve ön yükleme açılış ekranında başlar. İzleme
    izni reddedilse de reklam gelir. Reklam içeriği genel izleyiciyle (G) sınırlı:
    uygulama 4+.
  - UI testlerinde reklam kapalı (`-uiTesting`).
- **Parçalar:**
  - [x] `AdPolicy` (DolmusCore) ve testleri; gün anahtarı değerlendirme kurallarıyla ortak.
  - [x] S9.2 Banner: `AdBanner` (`UIViewRepresentable`; reklam pencereye girince istenir,
    yüklenene kadar yer kaplamaz), `adBanner(_:)` ve `BannerPlacement`.
  - [x] S9.3 Rıza ve izleme izni (`AdsController`); Ayarlar › Hakkında'da yalnızca rıza
    gereken yerde "Reklam gizlilik seçenekleri".
  - [x] S9.4 `scenePhase` ile App Open; geri dönüşte geçiş reklamı.
  - [x] Info.plist: `GADApplicationIdentifier` (`ADMOB_APP_ID` yapı ayarı), Google'ın 50
    SKAdNetwork kimliği, `NSUserTrackingUsageDescription`.
  - [x] Gizlilik: politika güncellendi ve siteye `app-ads.txt` eklendi (Flutter repo'su,
    `privacy-ios` dalı, iki commit); App Privacy cevapları ve inceleme notu
    `AppStore/metadata-tr.md`'de (Google'ın SDK manifestlerinden).
  - [x] Gerçek kimlikler (2026-11-05): `AdUnit.swift`'teki derleme engelinin yerine birimler,
    Release'in `ADMOB_APP_ID`'sine uygulama kimliği. Release derleniyor; 1.0 (2) arşivi
    alındı (bkz. Faz 10).
  - [ ] S9.1 Analitik (ertelendi).
- **Doğrulama (2026-11-04):** paket testleri (109, reklam kuralları dahil); UI testleri
  (15/15, reklamsız test modunda; erişilebilirlik denetimleri dahil); Debug derlemesi (tek
  uyarı: banner boyutu), Release kimlik engelinde duruyor. Simülatörde (iPhone 18 Pro,
  gerçek ağ, Google'ın test birimleri) QA sürücüsüyle:
  - İlk oturum: tanıtımda konum izni → sekmeler açılınca Google'ın test kimliğindeki
    açıklama penceresi → izleme izni sorusu Türkçe metnimizle; App Open ve geçiş reklamı
    yok.
  - Banner Anasayfa, hat detayı, Favoriler (collapsible) ve Ayarlar'da; Harita'da ve
    Hatlar'ın kökünde yok; klavye açılınca gizleniyor; hat detayında "Haritada göster"
    banner'ın üstünde. Türkiye'de reklam gizlilik seçeneği görünmüyor.
  - İkinci oturum: App Open soğuk açılışta 4 sn'de yetişmedi (simülatörde ilk istek SDK'nın
    başlangıcıyla uzuyor), saklandı ve sonraki öne gelişte gösterildi; "Continue to app"
    ile kapandı.
  - Geçiş reklamı: hat detayından geri dönünce gösterildi, "Close" ile kapandı; aynı gün
    ikinci geri dönüşte gösterilmedi.
  - Release, gerçek kimliklerle (2026-11-05): simülatörde açıldı; izleme izni sorusu
    Google'ın ara penceresi olmadan doğrudan Türkçe metnimizle (AdMob hesabında açıklama
    mesajı yok); banner gerçek birimden "Test mode" etiketiyle yüklendi (simülatör test
    cihazı). "Ask App Not to Track" denince uygulama çalışmaya, banner yüklenmeye devam etti.
  - Denenmedi: tanıtımı "Atla"yla geçip konum iznini Anasayfa'da verme yolunda izleme
    izninin sırası (simülatörde izleme kararı sıfırlanmadı); gerçek cihazda gerçek reklam.
- **Bulgular:**
  - Hat detayındaki geri bildirim notunun klavye çubuğu dört "Bitti" gösteriyordu
    (`Section`'a eklenen `toolbar` her satıra uygulanıyordu); düzeltildi.
  - Hat detayında klavye açılınca "Haritada göster" çubuğu klavyenin üstüne biniyor
    (reklamdan önce de böyleydi); sonra bakılacak.
  - Simülatörde `simctl uninstall` uygulamanın izleme izni kararını sıfırlamıyor; soruyu
    yeniden görmek için `simctl privacy … reset` gerekir.
  - App Open'da kapatma "Continue to app" (reklamın içinde); "Close Advertisement" orada
    devre dışı.
- **Konu anlatımı (en sonda):** UIKit ↔ SwiftUI köprüleme (`UIViewRepresentable`),
  Objective-C SDK'ların Swift 6'da MainActor işaretleri, ATT ve rıza kuralları.
- **Bitti sayılır:** test reklamları doğru anlarda görünür; izin reddinde uygulama sorunsuz
  çalışır; gerçek kimliklerle Release derlenir.

### [ ] Faz 10 — Yayın (~3-4 saat + inceleme süresi)
- **Çıktı:** imzalama, App Store Connect kaydı, gizlilik etiketleri, ekran
  görüntüleri, TestFlight, incelemeye gönderim; web sitesine App Store bağlantısı;
  Figtree (SIL OFL) lisans bildirimi.
- **Çalışma düzeni (2026-11-03):** kullanıcı başta interaktif yapmak istedi (SF.1–SF.3'ü
  kendisi yaptı), sonra "bu fazı sen yap" dedi; kalanını Claude yapıyor. Hesaba bağlı
  adımlar kullanıcıda.
- **Kararlar (2026-11-03):**
  - Apple Developer üyeliği onaylandı (takım `C96G54LS5G`, bkz. SF.8).
  - Hava durumu Open-Meteo'dan **WeatherKit**'e geçti: Faz 9'da reklam gelecek;
    Open-Meteo'nun ücretsiz API'si ticari kullanıma kapalı. WeatherKit üyelikle ayda
    500.000 isteğe kadar ücretsiz, künyesi ("Apple Weather" logosu ve yasal bağlantı)
    verinin yanında gösterilmeli.
  - Universal Link 1.1'e kaldı.
  - Gizlilik politikası iki sürümü de kapsayacak şekilde güncellendi (Flutter repo'su,
    `privacy-ios` dalı; birleştirip siteyi yayına almak kullanıcıda).
- **Parçalar:**
  - [x] SF.1 Gizlilik manifesti (kullanıcı): uygulamada UserDefaults gerekçeleri `CA92.1`
    ve `1C8F.1`, widget'ta `1C8F.1`; izleme yok. Uygulamanın manifestini widget hedefine
    de ekleyen üyelik istisnası "Multiple commands produce" hatası verdi, düzeltildi.
    Sonra toplanan veri bölümü eklendi: diğer kullanıcı içeriği (geri bildirim) ve
    yaklaşık konum; ikisi de kimlikle ilişkisiz, izleme yok, amaç uygulama işlevi.
  - [x] SF.2 Info (kullanıcı + Claude): `ITSAppUsesNonExemptEncryption = NO`; widget'ın
    görünen adı "İzmir Dolmuş".
  - [x] SF.3 Konum hassasiyeti (kullanıcı): hava durumu isteğinde koordinat iki ondalık
    (~1 km; Apple'ın tanımında yaklaşık konum). WeatherKit'e geçişte de korunuyor.
  - [x] SF.4 Lisanslar ve kaynaklar: Ayarlar › Hakkında › "Lisanslar ve kaynaklar"
    (WeatherKit künyesi ve veri kaynakları bağlantısı; Figtree'nin resmi `OFL.txt`'i,
    paragrafları birleştirilerek). Anasayfa'da hava durumunun altında künye bağlantısı.
  - [x] WeatherKit'e geçiş: `WeatherProvider` (uygulamada `AppleWeatherProvider`, UI
    testlerinde sabit değer), `WeatherInfo` kaynaktan bağımsız (WeatherKit'in durum
    adından Türkçe ad ve simge, gece ay; 34 durumun hepsi testli), WeatherKit yetkisi
    entitlements'ta. Open-Meteo uç noktası silindi. Künye alınamazsa hava durumu da
    gösterilmez.
  - [x] SF.5 Gizlilik politikası (Flutter repo'su, `site/gizlilik.html` ve `PRIVACY.md`).
  - [x] SF.6 Mağaza metinleri, inceleme notu ve gizlilik etiketi cevapları:
    `AppStore/metadata-tr.md`.
  - [x] SF.7 Ekran görüntüleri: `AppStore/screenshots-6.9/` (1320×2868, JPEG; iPhone 18
    Pro Max simülatörü, Türkçe sistem dili, 9:41, gerçek veri ve WeatherKit): Anasayfa,
    haritada tarif, kilit ekranında Canlı Etkinlik, süren yolculuk, haritada yakın hatlar,
    Hatlar araması, Etkinlikler. Bilerek dışarıda kalanlar: seçenekler listesi (yarı saydam
    sheet'te mavi şerit) ve hat detayı ("Yukarıda Belirtilen Sınırlar Arası Bindi" çipi;
    396 hat grubunun 300'ünde var).
  - [x] SF.7b Ekran görüntülerini yenileme (2026-11-05): test kullanıcısının geri
    bildiriminden sonra tab bar ve yazı boyutu değişmişti. Aynı simülatörde, reklamsız
    (`-noAds`, yalnızca Debug) yeniden çekildi; altısı yenilendi, kilit ekranı aynı kaldı
    (Live Activity kartı değişmedi, eskisinde "Carrier" yazısı yok). Seçenekler listesi
    artık opak ve önerilen belirgin olduğu için sekizinci görüntü oldu (`08-secenekler`).
  - [x] SF.8 Team ve imzalama (2026-11-03): üyelik onaylandı, takım `C96G54LS5G` (Mert
    Ozturk, bireysel) üç hedefte; kullanıcı WeatherKit'i App Services'ta açtı ve telefona
    (iPhone 15) Xcode'dan derleyince cihaz kaydoldu, profiller oluştu (uygulamada
    WeatherKit ve App Group, widget'ta App Group; Kasım 2027'ye kadar). Takım imzalı
    simülatör derlemesinde WeatherKit gerçek veri döndü ("18° Bornova · Çiseleme", Apple
    Weather logosu).
  - [x] SF.9 Arşiv ve yükleme (2026-11-03): Release arşivi doğrulandı (1.0 (1), şifreleme
    beyanı, simgeler, manifestler, yetkiler); kullanıcı App Store Connect kaydını açınca
    `xcodebuild -exportArchive` ile yüklendi (~8 dk). Xcode "Account credentials have
    expired" uyarısıyla yerel doğrulamayı atladı, yükleme yine de geçti (kullanıcı Xcode'da
    hesaba yeniden girmeli). Bu yüzden zorunlu gerekçeli API'ler arşivdeki iki ikili
    dosyada elle tarandı: yalnızca `UserDefaults` var, iki manifestte de beyanlı. Sonraki
    yükleme için derleme numarası 2'ye çıkarıldı.
  - [x] SF.9b Reklamlı 1.0 (2) (2026-11-05): `build/IzmirDolmus.xcarchive` alındı ve
    doğrulandı (gerçek AdMob uygulama kimliği, 50 SKAdNetwork, izleme izni metni, Google'ın
    iki framework'ü kendi gizlilik manifestleriyle, WeatherKit ve App Group yetkileri);
    kullanıcının onayıyla yüklendi (~3 dk, yerel doğrulama geçti). Uyarı: Google'ın iki
    framework'ünün dSYM'i yok, o framework'lerin içindeki çökmeler sembolsüz görünür.
    Sonraki yükleme için derleme numarası 3.
  - [x] SF.9c 1.0 (3) (2026-11-05): test kullanıcısının geri bildirimiyle yapılan
    düzeltmeler; kullanıcının onayıyla arşivlenip yüklendi (~3 dk). Sonraki yükleme için
    derleme numarası 4.
  - [x] SF.10 App Store Connect bilgileri (2026-11-05, kullanıcı): App Privacy yayımlandı;
    App Information (kategoriler, yaş anketi, içerik hakları), fiyat ve ülkeler, 1.0 sürüm
    sayfası. Yeni App Store Connect'te zorunlu iPhone sınıfı "Dynamic Island (medium
    display)" (1206×2622); 6,9 inç görüntüler orada reddedildi, `screenshots-6.3/` eklendi.
  - [x] SF.11 TestFlight: 1.0 (1)–(3) iç test grubunda.
  - [x] SF.12 İncelemeye gönderme (2026-11-05 17:08): 1.0 (3), "Waiting for Review". Yayın
    elle (onaydan sonra "Release This Version"). App Store kimliği `6830207329`.
  - [x] SF.12b Ret ve 1.0 (4) (2026-11-05): 1.0 (3) ikili dosya denetiminde reddedildi.
    Gerekçe App Store Connect'te görünmedi, yalnızca hesap sahibine (Mert) e-postayla geldi:
    ITMS-91056, `PlugIns/IzmirDolmusWidgetsExtension.appex/PrivacyInfo.xcprivacy` geçersiz.
    Widget manifesti SF.1'den beri `<?xml>` başlığı ve `<plist>` kökü olmadan, yalnızca
    `<dict>` ile duruyordu; `plutil -lint` bunu kabul ediyor, SF.9'daki doğrulama da yalnızca
    beyanlara bakmıştı. `plutil -convert xml1` ile kanonik plist'e çevrildi, içerik aynı;
    arşivdeki dört manifestin dördü de `<plist>` köklü. Gerekçeli API'ler yeniden tarandı:
    widget yalnızca `NSUserDefaults` kullanıyor (App Group, `1C8F.1`). Ana uygulamadaki disk
    alanı ve açılış süresi sembolleri Google Mobile Ads'in ana ikili dosyaya gömülen kodundan
    geliyor (framework'ü 51 KB'lık bir taslak) ve Google'ın manifestinde beyanlı. 1.0 (4)
    kullanıcının onayıyla yüklendi (~3 dk). Sonraki yükleme için derleme numarası 5.
  - [x] SF.12c Yeniden gönderme ve yayın (kullanıcı): 1.0 onaylandı, 2026-11-10'da yayına
    alındı. Mağaza sorgusunda (iTunes lookup) yalnızca Türkiye'de var, Hollanda ve ABD'de
    yok; geliştirici sitesi `https://izmirdolmus.com`.
  - [ ] SF.13 Web sitesine App Store bağlantısı ve "iPhone sürümü var mı?" sorusunun cevabı;
    AdMob'da uygulamayı App Store kaydına bağlama (ikisi de yayından sonra).
    - Reklamlar yayından sonra gelmedi (2026-11-11). AdMob'un uygulama hazırlık kuralı: yeni
      uygulama mağazaya bağlanmadan incelenmez, incelenip `app-ads.txt` ile doğrulanmadan tam
      reklam sunmaz (inceleme 2-3 gün). AdMob hesabı Mert'te; konsolda bölge kısıtı yok.
      Yeni yayınlanan uygulama aramada 24-48 saatte, bazen bir haftada çıkıyor; Google'ın
      sayfaları yalnızca bazı ülkelerde yayınlanan uygulamalar için bir şey söylemiyor.
      `izmirdolmus.com/app-ads.txt` canlı ve doğru (2026-11-11). Kodda değişiklik gerekmiyor.
- **Doğrulama (2026-11-03):** derleme; paket testleri (WeatherKit'in 34 durumu dahil);
  pakette iki manifest, `OFL.txt`, widget adı ve gömülü WeatherKit yetkisi; simülatörde UI
  test modunda başlıkta "21° Bornova · Açık" ve künye, Lisanslar ekranı; normal modda
  Team olmadığı için WeatherKit cevap vermiyor, başlıkta yalnızca ilçe (beklenen).
  Gerçek WeatherKit verisi ve logo SF.8'de denendi.
- **Hesap onaylanınca kullanıcının yapacakları:**
  1. (yapıldı) Xcode › Settings › Accounts › (+) › Apple ID ile giriş. Team ID'yi Claude'a
     ver (Signing & Capabilities'te Team seçmek de olur); otomatik imza App ID'leri, App
     Group'u ve WeatherKit yeteneğini kaydeder.
  2. (yapıldı) developer.apple.com › Certificates, Identifiers & Profiles › Identifiers ›
     `com.izmirdolmus.app` › **App Services** sekmesinde WeatherKit'i işaretle (Capabilities
     sekmesinde de açık olmalı). Etkinleşmesi yarım saat kadar sürebilir.
  3. (yapıldı) appstoreconnect.apple.com › Apps › (+) › New App: iOS, ad "İzmir Dolmuş",
     birincil dil Türkçe, Bundle ID `com.izmirdolmus.app`, SKU `izmirdolmus-ios`.
  4. Flutter repo'sunda `privacy-ios` dalını birleştir, siteyi yayına al
     (izmirdolmus.com/gizlilik güncel olmalı). Yapıldı, 2026-11-05; bkz. Faz 9.
  5. (yapıldı, 1.0 (1)) Yükleme App Store Connect'e gider: Claude arşivi hazırlar,
     yüklemeden önce onay ister (ya da Xcode › Organizer › Distribute App).
  6. TestFlight: "işleme tamamlandı" e-postasından sonra App Store Connect › İzmir Dolmuş ›
     TestFlight › Internal Testing (+) › grup (otomatik dağıtım açık) › Testers (+) ›
     kendin; telefonda TestFlight uygulamasından kur. İç test Beta App Review istemez;
     şifreleme sorusu Info'daki beyanla cevaplı.
  7. App Store Connect'te `AppStore/metadata-tr.md`'deki bilgileri ve gizlilik cevaplarını
     gir; ekran görüntülerini yükle; gerçek cihazda dene (yolculuk modu dışarıda, VoiceOver,
     hava durumu); incelemeye gönder.
- **Konu anlatımı (en sonda):** imzalama ve provisioning, App Review'da sık ret nedenleri
  (konum izni metni, ATT), sürümleme, aşamalı yayın, yayın sonrası izleme.
- **Bitti sayılır:** uygulama App Store'da.

### [x] Sürüm 1.0.1 — Android 1.0.7 değişiklikleri (2026-11-19/20)
- **İstek:** Mert, Android'deki 12–17 Kasım değişikliklerini iOS'a istedi; ayrıntılar
  Flutter repo'sunda `docs/ios-guncelleme-1.0.7.md` (13 madde, commit aralığı
  `4ab06ee` → `68cfe33`). Kullanıcı sürümü TestFlight'a ve App Store Connect'e yüklemeyi
  istedi.
- **Veri (1–3, 10):** `sync-data.sh` ile `hat_geoms.json`, `landmarks.json` ve yeni
  `walk_graph.bin` (gzip'li yaya ağı, ~5 MB) geldi. Betikler `walk_graph.bin`'i de taşıyor
  ve karşılaştırıyor; `basemap_dups.json` alınmıyor (madde 12). `HatOverrides`'a M09#borkop
  bölmesi ve M33/M29 "Yeni Garaj" adları; segment'siz bölme hatları ücreti ana hattan
  miras alıyor (`DolmusHat.feeSource`, canlı ücretler de bindiriliyor). Yeni yer türü
  `hamam` (zoom 15, öncelik 3, `bathtub.fill`, #0097A7).
- **Yol tarifi (4–7):** `projectAll` her yerel en yakın noktayı aday veriyor; tek
  aktarmada biniş, aktarma noktası ve iniş toplam süreye göre seçiliyor (aktarma
  yürümesi 2,5 kat); 300 m'den kısa dolmuş bacaklı aktarmalar eleniyor; toleranslı
  baskınlık süzgeci (5 dk, 100 m, 10 ₺; yalnızca daha az aktarmalı rota eler) ve sınır
  süzgeçten sonra.
- **Yürüyüş (8–9):** `WalkGraph` (DolmusCore/Walk): Flutter'daki ağın portu. gzip
  `Compression` ile açılıyor; ızgara, izdüşüm, A* ve çok hedefli Dijkstra (`routeToAny`)
  aynı algoritma, eşit önceliklerde aynı sırayı veren aynı ikili yığın. Uygulama boyunca
  tek ağ (`WalkGraph.shared`, açılışta arka planda yüklenir). `planTrip` akışı: planla →
  yürüyüşleri ağda çöz (`footRoute`: 15 m altı, ağ yok ya da absürt uzunsa kuş uçuşu ×
  1,2) → biniş/inişi gerçek yürüyüşe göre kaydır (`snappingToWalkPaths`: önce ağda
  doğrudan hatta arama, olmazsa kırpma) → yeniden sırala ve süz. `MKDirections`
  kullanılmadı: çok hedefli arama gerekiyor ve iki platform aynı rotayı versin. Yürüyüş
  çizgisi `WalkLeg.path`'te; haritada sokak sokak çiziliyor. Flutter'daki önbellek ve 6
  sn sınırı yok (hesap arka planda ve kısa); widget'ın Ev/İş tarifi de ağı kullanıyor.
- **Harita (11–13):** sözlük ↔ önemli nokta tekrarı (aynı ad, ≤50 m) haritada ve aramada
  atlanıyor. Madde 12 iOS'ta gerekmedi: Apple haritasının yer adları uygulamada kapalı
  (`pointsOfInterest: .excludingAll`), çift yazı oluşmuyor. Madde 13 iOS'ta zaten var:
  en yakın kamera mesafesi 350 m, macOS MapKit'te ölçüldüğünde zoom ~18,9.
- **Doğrulama:** altın dosyalar Flutter'ın güncel kodundan yeniden üretildi. Yol tarifi
  karşılaştırması uygulamadaki akışın aynısı (yaya ağı ve kaydırma dahil; Flutter'daki
  önbellek çağrı geçmişine bağlı olduğu için dışa aktarımda önbelleksiz `footRoute`),
  Mert'in 7 kabul rotası eklendi; her yürüme bacağının uzunluğu ve çizgi nokta sayısı da
  karşılaştırılıyor. Görünür noktalar karşılaştırmasında Flutter'ın altlık gizlemesi
  kapatıldı (iOS'ta yok). Bir hattın iki varyantı aynı yoldan geçince Dart'ın kararsız
  sıralaması rastgele birini seçiyor; varyant farkında sürüş 25 m toleranslı. Yaya ağı
  için Flutter testlerinin karşılıkları ve paketteki ağın açılması test ediliyor.
  Paketin 118 testi ve şemanın UI testleri geçti; simülatörde FP Arena → Looffy's: M21,
  ~17 dk, ilk yürüyüş 122 m (Mert'in kabul değeri).
- **Yayın:** 1.0.1 (5) arşivlendi ve yüklendi (2026-11-20, ~3 dk; yerel doğrulama geçti).
  Sonraki yükleme için derleme numarası 6. "Yenilikler" metni `AppStore/metadata-tr.md`'de.
  App Store Connect'te 1.0.1 sürümünü açıp derlemeyi seçmek ve göndermek kullanıcıda.
- **Not:** paket kaynakları (veri ve ağ) widget uzantısına da kopyalanıyor; ağ widget'ta
  kullanılmıyor (~5 MB fazlalık). Kaynakları ayırmak sonraki bir sürüme kaldı.

### [ ] Faz A — Analitik: Firebase Analytics (interaktif, acele yok)
- **İstek (2026-11-20):** kullanıcı verileri izleyip fikir sahibi olmak istiyor; birlikte,
  öğrenerek yapılacak. Faz 9'da ertelenen analitik.
- **Çalışma düzeni:** Faz W/Y gibi. Hesap ve Xcode yapılandırması (Firebase konsolu,
  paket ekleme, plist) kullanıcıda; kilit kodu Claude açıklar, kullanıcı yazar; altyapıyı
  (olay modeli ve testleri, doğrulama) Claude yazar. Konu anlatımı parçalarla birlikte, o
  anda. Her parça derlenip doğrulanmadan sonrakine geçilmez.
- **Çıkış noktası (incelendi):**
  - Android'de Firebase Analytics zaten var (`lib/analytics.dart`, Firebase projesi
    `dddd-663e7`). iOS **aynı projeye** ikinci uygulama olarak eklenir; olay ve parametre
    adları Android'le **aynı** tutulur. Böylece GA4'te iki platform tek raporda, `platform`
    boyutuyla ayrılır.
  - Android'in olayları: `screen_view` (sekme adları Anasayfa, Harita, Hatlar, Favoriler,
    Ayarlar; iOS'takilerle aynı), `route_search` (from, to, results, found),
    `route_no_result`, `place_view` (place), `hat_view` (hat_id, hat_name, where: map |
    detail), `favorite_add` / `favorite_remove`, `event_view` (event_title,
    event_category), `event_action` (map | directions), `review_request` (attempt).
    Dizgiler 100 karaktere kırpılır; koordinat gönderilmez, yalnızca yer ve hat adları.
  - Gizlilik politikası Firebase'i yalnızca Android bölümünde anıyor; App Store'daki
    inceleme notu "No analytics" diyor; App Privacy cevapları analitiği içermiyor.
- **Parçalar:**
  - [ ] A0 Hazırlık (kullanıcı, Mert): Firebase konsoluna erişim (proje Mert'te; kullanıcı
    üye olarak eklenmeli), projeye iOS uygulaması (`com.izmirdolmus.app`),
    `GoogleService-Info.plist`. Konu: Firebase projesi, uygulama ve GA4 veri akışı ilişkisi.
    - 2026-11-24: kullanıcı projeye Editor olarak eklendi (ilk denemede Mert'in eklediği
      hesap açık değildi: "does not exist or you do not have permission"). Integrations:
      Google Analytics bağlı, AdMob'da 1 bağlı uygulama (Android), Google Ads bağlı. iOS
      uygulaması kaydedildi: `GOOGLE_APP_ID` `1:528816028861:ios:a9e6e48d24ef73bbc10bd4`;
      plist kullanıcının İndirilenler klasöründe, projeye A2'de girer (repo'ya girip
      girmeyeceği A2'de). Kalan: IDFA kararı (Mert'in cevabı), GA4'te iOS data stream'i.
    - Plist'teki `IS_ANALYTICS_ENABLED = false` toplamayı kapatmıyor: FirebaseCore
      (`FIROptions.m`, main) bu anahtarı okumuyor; toplamayı Info.plist'teki
      `FIREBASE_ANALYTICS_COLLECTION_ENABLED` / `_DEACTIVATED`, eski `IS_MEASUREMENT_ENABLED`
      ve genel `FirebaseDataCollectionDefaultEnabled` belirliyor (varsayılan açık); Info.plist
      değeri GoogleService-Info.plist'tekinin önüne geçiyor. A1'de kurulan sürümde yeniden bak.
  - [x] A1 SDK (kullanıcı, Xcode): `firebase-ios-sdk` 13.2.0 (Swift 6.2.3+, iOS 15+), yalnızca
    uygulama hedefine. 2026-11-25: kullanıcı `FirebaseAnalytics`'i ekledi, derleme geçti.
    **Düzeltme:** `FirebaseAnalytics` IDFA'yı getiriyor. Zincir: `FirebaseAnalytics` →
    `GoogleAppMeasurement` ürünü → `GoogleAppMeasurementIdentitySupport` (ikilide
    `ASIdentifierManager`, `ATTrackingManager`) ve `GoogleAdsOnDeviceConversion` (Google Ads
    on-device conversion). IDFA'sız ürün `FirebaseAnalyticsCore` (→ `GoogleAppMeasurementCore`,
    yalnızca `GoogleAppMeasurement` ikilisi); Firebase SSS'si de "Analytics without IDFA" için
    `FirebaseAnalytics/Core`'u gösteriyor. A0'daki öneriye göre hedefte `FirebaseAnalyticsCore`'a
    geçildi (2026-11-25; hedefteki tek ürün "−" ile çıkınca paket de projeden çıktı, paket yeniden
    eklendi). Linker doğrulaması (simülatör derlemesi, `IzmirDolmus.debug.dylib`): framework olarak
    `FirebaseAnalytics` ve `GoogleAppMeasurement`; IdentitySupport ve OnDeviceConversion yok.
    `AdSupport` yine bağlı ama Google Mobile Ads'ten geliyor; Core ikilisinde IDFA kodu yok. Doğrulama: `GoogleAppMeasurement` açılışta "GoogleAppMeasurementIdentitySupport
    dependency is not currently linked. IDFA will not be accessible." yazar (ikilideki dizgi; A2'de
    konsolda görülecek). Kaynaktan derlenenler: FirebaseCore, FirebaseCoreInternal,
    FirebaseInstallations, GoogleUtilities (8 modül), nanopb, FBLPromises. ikili: FirebaseAnalytics,
    GoogleAppMeasurement (+ seçilen ürüne göre IdentitySupport ve OnDeviceConversion). Package.resolved
    15 paket listeliyor (grpc, abseil, leveldb, Firestore ikilisi de iniyor) ama bunlar derlenmiyor ve
    bağlanmıyor. Google Mobile Ads 13.12.0'ın SPM'de UMP dışında bağımlılığı yok, yani ortak
    bağımlılık yok. Projede `-ObjC` yok; Firebase'in kurulum sayfası Analytics için istiyor (biri
    koşulsuz, biri "transitively" diyor), A2'de çalışırken denenir. Boyut A2'de, kod Firebase'i
    çağırınca 1.0.1 arşiviyle karşılaştırılır.
  - [x] A2 Başlatma (kullanıcı yazar): `FirebaseApp.configure()` ve ortamlar. UI test
    modunda toplama kapalı; Debug'da DebugView (`-FIRDebugEnabled`); Release'te gerçek
    veri. Konu: uygulama yaşam döngüsünde başlatma yeri, `AppEnvironment`.
    - Claude'un denemesi (2026-11-25, iPhone 17e simülatörü, sonra geri alındı): plist
      `IzmirDolmus/` altına (eşitlenen klasör, yalnızca uygulama hedefine girer);
      `AppDelegate` + `@UIApplicationDelegateAdaptor`; `AppEnvironment.collectsAnalytics`
      (Release'te `true`; Debug'da `!isUITesting && -FIRDebugEnabled`) yanlışsa `configure()`
      hiç çağrılmaz. Bayraksız Debug açılışında Firebase'ten tek log yok.
    - **`-ObjC` gerekli:** onsuz derleme geçiyor ama binary'de `FIRAnalytics` ve `APM…`
      sınıfları yok (kod onları doğrudan çağırmıyor, linker static arşivden almıyor),
      Analytics hiç başlamıyor; yalnızca FirebaseCore logu var. `OTHER_LDFLAGS = -ObjC` ile
      "Analytics v.13.2.0 started", "GoogleAppMeasurementIdentitySupport dependency is not
      currently linked. IDFA will not be accessible.", "Conversion service disabled.
      GoogleAdsOnDeviceConversion framework is not linked.", `first_open` "Marking event as
      debug and real-time", yükleme 204. Debug simülatör dylib'i 16,71 → 18,40 MB.
    - Gözlemler: `-FIRDebugEnabled` kullanıcı ayarlarına `/google/firebase/debug_mode = 1`
      yazıyor (kalıcı; `-FIRDebugDisabled` kapatır). Otomatik ekran raporlaması UMP'nin
      `UMPConsentViewController`'ını `screen_view` olarak kaydetti (A5). UMP'den `_tcf` olayı
      geliyor (A7). GoogleUtilities App Delegate Proxy'yi kendiliğinden kuruyor
      (`GoogleUtilitiesAppDelegateProxyEnabled` ile kapatılabilir).
    - 2026-11-25: kullanıcı yazdı (plist, `-ObjC` yalnızca uygulama hedefinin Debug ve Release'ine,
      `AppDelegate`, `collectsAnalytics`, şemaya `-FIRDebugEnabled`). Claude'un doğrulaması (iPhone
      17e): `-FIRDebugEnabled` ile Analytics başladı, IDFA ve OnDeviceConversion bağlı değil,
      `first_open`/`session_start`/`user_engagement`; `-uiTesting -FIRDebugEnabled` ile Firebase'ten
      tek log yok. Plist repo'da (repo özel; Firebase'e göre gizli değil, Android'de de öyle).
      Şemadaki argüman repo'ya kapalı girdi; DebugView için Xcode'da işaretlenir. Release
      derlemesi ve arşiv taraması A8'de.
  - [x] A3 Olay modeli (Claude, DolmusCore): Firebase'e bağımlı olmayan `AnalyticsEvent`:
    ad, parametreler, kırpma; Android'le aynı adlar. Testleri ile. Konu: alan modelini
    SDK'dan ayırmak.
    - 2026-11-25: `DolmusCore/Sources/DolmusCore/Analytics/AnalyticsEvent.swift`: ad +
      `[String: Value]` (`string`/`int`), Android'deki `Track`'in her metoduna bir fabrika
      (`routeSearch` sonuç yoksa iki olay döner). Dizgiler 100 UTF-16 birimine kırpılır ama
      karakter bölünmez (Dart'ın `substring`'i vekil çiftini bölebilir). Ad kuralları SDK'nın
      `FIRAnalytics.h` belgesinden; `init` geçersiz adda `assert` eder. `AnalyticsEventTests`
      (15 test): Android'le aynı ad kümesi, her olayın parametreleri, kırpma, ad kuralları.
  - [x] A4 İzleyici ve enjeksiyon (kullanıcı yazar): protokol, Firebase'e gönderen ve
    testte hiçbir şey yapmayan iki uygulaması; SwiftUI environment ile dağıtım. Konu:
    environment ve protokolle bağımlılık; UIKit'teki singleton/delegate karşılığı.
    - 2026-11-25: kullanıcı yazdı, `IzmirDolmus/Analytics/`: `nonisolated protocol
      AnalyticsTracker: Sendable` (WeatherProvider deseni), `DisabledTracker`, `FirebaseTracker`
      (`Value` → `Any` tek yerde), `@Entry var analytics` varsayılanı `DisabledTracker()`
      (önizleme sessiz); `AppEnvironment.analytics` kökte environment'a veriliyor, view olmayan
      kod da ona ulaşabilir. Denemede: `nonisolated` olmayan uzantıda "cannot form key path to
      main actor-isolated property" (uygulama hedefinin varsayılan izolasyonu); SDK
      `screen_view`'i tanıdı ("Logging screen view with screen name and screen class") ve
      sonraki olaylara `ga_screen` ekledi; bayraksız açılışta Firebase'ten log yok.
  - [x] A5 Ekran görüntülemeleri (kullanıcı): Firebase'in otomatik ekran raporlamasını
    kapatmak (SwiftUI'da hosting controller adları anlamsız), sekmeler ve itilen ekranlar
    için elle `screen_view`. Konu: SwiftUI'da görünürlük (`onAppear`, sekme seçimi).
    - Claude'un denemesi (2026-11-25, geçici UI testi + olayları sistem loguna yazan izleyici,
      sonra geri alındı): `.analyticsScreen(_:)` (`onAppear`'da `screen_view`) `RouteStack`'te
      kökte (`tab.screenName`) ve hedeflerde (`route.screenName`), iki sheet'te (YolTarifi,
      YerArama). Her geçişte tam bir olay: açılış, sekme değişimi (dönülen sekmeler dahil),
      itme, geri, sekmeye yeniden dokunup köke dönme, programatik geçiş (Haritada göster →
      Harita; "Geri" → Anasayfa yığınında açık kalan EtkinlikDetay). Sheet açılınca olay var,
      kapanınca yok; arka plan/ön plan olay üretmiyor. İlk koşuda sekme dokunuşları olay
      vermemiş gibiydi: Hatlar'daki arama klavyesi tab bar'ı kapatmış, dokunuşlar işlememişti
      (testte her geçiş doğrulanınca düzeldi). `FirebaseAutomaticScreenReportingEnabled = NO`
      ile "screen reporting is enabled" ve "Tracking view controller" logları ve UMP'nin
      otomatik `screen_view`'i kayboluyor.
    - Android'den farklar: geri dönüşte Android kökte "/" gönderiyor, iOS sekme adını;
      Android haritaya atlarken itilen ekranları kapatıyor, iOS'ta sekme yığınları kalıyor;
      "Lisanslar" yalnızca iOS'ta. Sheet kapanınca alttaki ekran yeniden gönderilmiyor:
      sonraki olaylarda `ga_screen` bir süre sheet'in adı kalır (Android sayfa kapanınca
      önceki route'u gönderiyor). Şimdilik kabul.
    - 2026-11-25: kullanıcı yazdı (Info.plist anahtarı, `Analytics/AnalyticsScreen.swift`, `RouteStack`'te
      iki satır, iki sheet); kod denemedekiyle aynı, derleme uyarısız.
  - [x] A6 Olayları bağlamak (birlikte): Android'deki olayların iOS karşılıkları
    (`MapModel.startTrip`, nokta seçimi, hat görüntüleme, favoriler, etkinlikler,
    değerlendirme isteği). iOS'a özgü adaylar: yolculuk başladı/bitti (nasıl bitti), widget
    ve Denetim Merkezi'nden açılış, Live Activity'den dönüş. Hangilerinin ekleneceği A6'da
    birlikte seçilir; Android'e de önerilecekse Mert'e not.
    - 2026-11-26: kullanıcı iOS olaylarından `journey_start`/`journey_end` ve `deep_link_open`'ı
      seçti (`route_select` yok), A6'yı Claude yazdı. Yerler: `MapModel` (`showHat` → `hat_view`
      map, `startTrip` → `route_search`, yeni `showPlace` → `place_view`: arama, Önemli Noktalar,
      haritadaki nokta, Ev/İş, başka sekmeden yer; uzun basma ve "Konumum" hariç);
      `UserStore.toggleFavorite(_ hat:)` (her düğmeden tek yer); `ReviewStore.mapExited`;
      `JourneySession` (`start` ve `finish(_ reason:)`: arrived, stopped, dismissed, timeout,
      replaced); `RootView` (`onOpenURL` → `source=url`, Denetim Merkezi → `source=control`);
      hat ve etkinlik detayı `analyticsOnFirstAppear` (`@State` bayraklı `onAppear`: geri dönüşte
      tekrar göndermez); etkinlik düğmeleri. View olmayanlar izleyiciyi init'ten
      (`AppEnvironment.analytics` varsayılanı) alıyor.
    - Doğrulama: geçici log izleyicisiyle mevcut UI testleri tek tek: favori, tarif, etkinlikler,
      Önemli Noktalar, uzun basma, değerlendirme, deep link ve iki yolculuk testinde olaylar
      beklendiği gibi (ör. `journey_start rides=1`, karttan dönüş `deep_link_open target=journey`,
      `journey_end reason=stopped`). `testTrackingAlongRoute` iki kez ortam yüzünden kaldı (gece
      çok yavaş koşu: Canlı Etkinlik içeriği ve testmanagerd zaman aşımı); `journey_end arrived`,
      `dismissed`, `timeout`, `replaced` çalışırken görülmedi, A8'de yeniden. Paket testleri 136.
    - Android'den farklar: `event_view` her açılışta (Anasayfa kartından da), Android yalnızca
      Etkinlikler listesinden; `place_view` haritadaki noktalara ve Önemli Noktalar'a da.
  - [x] A7 Rıza ve gizlilik (birlikte): UMP'nin rıza sonucunu Firebase Consent Mode'a
    aktarmak (AB/Birleşik Krallık; uygulama şimdilik yalnızca Türkiye mağazasında ama doğru
    kurulsun), ATT ile ilişki, Firebase SDK'sının gizlilik manifesti, App Privacy
    cevaplarının güncellenmesi, gizlilik politikasının iPhone bölümü (Flutter repo'su,
    yayını Mert yapar), inceleme notu.
    - 2026-11-26 (kararlar kullanıcıyla, kodu Claude yazdı):
      - Manifest: Google'a göre Analytics SDK'sı "not subject to the May 1, 2024 requirements
        and does not include a privacy manifest"; 13.2.0 ikililerinde yok. GoogleAppMeasurement
        required-reason API'lerini doğrudan değil GoogleUtilities üzerinden kullanıyor
        (harici sembollerde yalnızca `NSProcessInfo`; manifestleri uygulamada). A8'de arşivde
        yeniden bakılacak.
      - Rıza: GoogleAppMeasurement UMP'nin TCF anahtarlarını okuyor (`IABTCF_*`, `_tcf`
        olayı); Google'a göre TCF'ten yalnızca reklam izinleri çıkıyor, `analytics_storage`
        çıkmıyor. `AnalyticsConsent.allowsAnalyticsStorage` (DolmusCore, testli): GDPR yoksa
        izin var, varsa TCF 1. amaç. `AdsController.syncAnalyticsConsent` UMP akışından ve
        gizlilik seçeneklerinden sonra `AnalyticsTracker.setAnalyticsStorage` →
        `Analytics.setConsent`. Info.plist'e varsayılan konmadı (Türkiye'de UMP çevrimdışı
        kalırsa analitik kapanmasın).
      - Doğrulama (geçici UI testi, UMP test coğrafyası AB, reklamlar açık): "Do not consent" →
        `IABTCF_PurposeConsents=00000000000` → "analytics_storage is denied"; "Consent" →
        izleme açıklaması ve ATT'den sonra "analytics_storage is granted". Türkiye'de UMP'nin
        "rıza gerekli" demesi GDPR değil, AdMob'daki izleme izni açıklama mesajı. SDK'nın
        "ad_storage is ..." satırı her durumda granted; TCF'ten çıkan reklam izinleri ayrı
        tutuluyor olabilir (`consent_settings_tcf`), doğrulanmadı. Launch argument'la verilen
        TCF değerleri dizgi olduğundan `integer(forKey:)` ile okunuyor.
      - Gizlilik: `PrivacyInfo.xcprivacy`'ye ürün etkileşimi, arama geçmişi, cihaz kimliği
        (Analiz, ilişkilendirilmez, izleme yok) ve yaklaşık konuma Analiz amacı (plistlib ile,
        kanonik XML). `AppStore/metadata-tr.md`: App Privacy'ye **Arama geçmişi** (Analiz,
        ilişkilendirilmez), diğer türlere açıklama; inceleme notunda "No analytics" yerine
        Firebase Analytics cümlesi. App Store Connect'e girişi kullanıcı A9'da yapar.
      - Gizlilik politikası (Mert yayınlar): Firebase Analytics maddesi "Her iki sürüm"e taşınır;
        metin kullanıcıya verildi (açılan ekranlar, aramalardaki yer adları, hat ve etkinlikler,
        favoriler; koordinat yok, IP'den yaklaşık konum; uygulamaya özgü rastgele kimlik,
        iPhone'da IDFA yok; rıza bölgelerinde saklama reddedilirse kimlik kullanılmaz).
  - [x] A8 Doğrulama: DebugView'da olayların akışı, UI testleri (toplama kapalı), Release
    arşivinde manifest ve ayarların taranması.
    - 2026-11-26: imzasız Release arşivi (`build/IzmirDolmus-A8.xcarchive`, yüklenmedi):
      `FirebaseAutomaticScreenReportingEnabled = false`, `GoogleService-Info.plist` pakette;
      strip'lenmiş binary'nin ObjC sınıf adlarında `FIRAnalytics`, `APMMeasurement` var
      (`-ObjC` Release'te de çalışıyor), `APMPlatformIdentitySupport` ve `ODCConversionManager`
      yok. Boyut 1.0.1 (5) arşivine göre: çalıştırılabilir 5,76 → 7,38 MB, paket 33,6 → 35,3 MB.
      Required-reason taraması: 1.0.1'e göre yeni olan yalnızca `NSURLCreationDateKey`
      (GoogleUtilities-Network, `GULNetworkURLSession.m`; o paketin manifesti FileTimestamp
      C617.1 beyan ediyor); disk alanı (GMA, E174.1) ve UserDefaults önceden olduğu gibi beyanlı.
    - UI testleri (iPhone 17e, paralel değil, 21 dk): 15'ten 14'ü geçti. `testTrackingAlongRoute`
      kalıyor, ama **Faz A'dan önce de** (c06979b'de ayrı worktree'de koşuldu: "inişe yaklaşınca
      uyarmalı"; Faz A'dan sonra "dolmuşta kart hattı göstermeli"). Testteki `routeLegs`
      planlayıcı çıktısından sabit alınmış ("veri değişirse yeniden üretilmeli"); 1.0.1'de hat
      verisi ve yaya ağı değişti, önerilen tarif başka. Testin güzergahı yeniden üretilmeli;
      `journey_end arrived` bu test düzelince görülecek.
    - 2026-11-27: `routeLegs` güncel planlayıcıdan yeniden üretildi (biniş noktası ~100 m batıda,
      yürümeler yaya ağının yolu); üretici `DolmusCoreTests/RouteLegsExport` (varsayılan kapalı).
      Dolmuş adımı kontrolü artık geçiyor; `continueAfterFailure` ile koşuda yolculuk varışa
      ulaştı ve `journey_end reason=arrived` görüldü (geçici log izleyicisiyle). Kalan:
      inişe yaklaşınca "Hazırlan" ve inince "Varışa yürü" kart kontrolleri (Faz A'dan önce de
      kalıyordu) — Faz Y'nin kart güncellemesine ayrıca bakılmalı. `testCardButtonsAndResume`
      bildirim merkezinde ara sıra kalıyor (tam süitte geçti).
    - GA4 Developer traffic filtresi: adımlar kullanıcıya verildi (Admin › Data collection and
      modification › Data filters › Create Filter › Developer Traffic › Exclude, önce Testing).
      Property ortak, önce Mert'e haber. Google: Active'te dışlanan veri kalıcı olarak işlenmez,
      geçmişi etkilemez, devreye girmesi 24–36 saat.
  - [x] AU Zorunlu güncelleme (2026-11-27, kullanıcı istedi; interaktif, "bana yaptır"; A9'dan
    önce, 1.0.2'ye girer). Neden şimdi: mekanizma yalnızca onu içeren sürümlerde çalışır;
    1.0/1.0.1 kullanıcıları zorlanamaz. Değer Firebase Remote Config'te (`ios_min_version`,
    String); kullanıcı Editor olduğu için Mert'e gerek yok. Okunamazsa asla kilitlemez; Remote
    Config son etkin değeri diskte tutar. Firebase yalnızca `collectsAnalytics` iken başlıyor:
    Debug'da deneme `-FIRDebugEnabled` ile. `FirebaseRemoteConfig` kendi manifestiyle geliyor.
    - [x] U0 (kullanıcı) Firebase konsolunda parametre, varsayılan `1.0.0`, yayınla; App Store
      Connect'ten uygulamanın Apple ID'si (App Store bağlantısı için).
    - [x] U1 (kullanıcı, Xcode) `FirebaseRemoteConfig` ürününü uygulama hedefine ekle.
    - [x] U2 (Claude) `DolmusCore/Update/AppVersion.swift`: `AppVersion` (sayısal, eksik kısım 0)
      ve `UpdateRequirement.isRequired(current:minimum:)` (okunamayan değer kilitlemez), testli.
    - [x] U3 (kullanıcı yazar) `UpdateChecker`: Remote Config'ten okur (Debug'da
      `minimumFetchInterval` 0), açılışta ve öne gelişte.
    - [x] U4 (kullanıcı yazar) "Yeni sürüm gerekli" ekranı ve App Store bağlantısı; kökte gösterim.
    - [x] U5 Deneme: konsolda değeri 1.0.3 yap → ekran çıkar; 1.0.0'a geri al → kalkar.
      (Kullanıcı denedi: öne gelişte çıktı ve kalktı. Simülatörde App Store olmadığı için düğme
      Safari'yi açıyor; link doğru: lookup id6830207329 → İzmir Dolmuş. Yayın öncesi değerin
      1.0.0'a döndüğü uygulamayla doğrulandı.)
    - 2026-11-27: Apple ID 6830207329 (App Store bağlantısı). Kod `IzmirDolmus/Update/`
      (`UpdateChecker`, `UpdateRequiredView`); kökte `.overlay` ve `onChange(of: scenePhase,
      initial: true)` (öne her gelişte; `.task` yalnızca soğuk açılışta çalışırdı). Claude'un
      denemesi: değer uzaktan geliyor (`source=remote`, `1.0.0`), engel yok; zorlanınca ekran
      tasarıma uygun. Rıza/ATT henüz sorulmadıysa UMP'nin penceresi ekranın üstünde açılıyor,
      kapanınca ekran kalıyor (kabul). Konsoldaki fiyat duyurusu: Spark'ta günde 100.000
      fetch ücretsiz; Blaze'e geçilmedi.
  - [ ] A9 Yayın: 1.0.2 (ya da sıradaki sürümle birlikte).
    - 2026-11-27: 1.0.2 (6) arşivlendi (imzalı; manifestler kanonik, 19 tane; `FIRAnalytics`,
      `APMMeasurement`, `FIRRemoteConfig` var, IDFA sınıfı yok) ve yüklendi ("Upload
      succeeded", ~3,5 dk; Google'ın ikili SDK'ları için dSYM uyarıları zararsız). Derleme
      numarası artık 7. Kalan (kullanıcı): App Store Connect'te 1.0.2 sürümü, derleme seçimi,
      Yenilikler, App Privacy'ye Arama geçmişi, inceleme notu; gizlilik sayfası yayına girince
      incelemeye gönder. Gizlilik sayfası 2026-11-27'de hâlâ eski (repo'da da değişiklik yok).
    - 2026-11-29: kullanıcının isteğiyle gizlilik politikası Flutter repo'sunda güncellendi ve
      push edildi (`marfuj/izmir_dolmus` `7f6fbcc`; `site/gizlilik.html`, `PRIVACY.md` Türkçe ve
      İngilizce): Firebase Analytics "Her iki sürüm"de, ölçülenler açık; reklam kimliği ve
      rıza cümleleri yalnızca iPhone için (Android'de AAID kullanılabiliyor, analytics_storage
      aktarımı yalnızca iOS'ta). Özet ve tarih (29 Kasım 2026). Yayını Mert yapar (Cloudflare;
      Kasım'da push'tan ~50 dk sonra görünmüştü). App Privacy'de Search History'nin soruları
      cevaplanıp yayınlanmalı (ekranda "finish setting up" uyarısı vardı).
  - [ ] A10 GA4'ü okumak (birlikte): özel boyutların kaydı (Android için yapıldıysa
    paylaşılır), gerçek zamanlı rapor, keşif raporları (ör. huni: route_search →
    rota seçildi → yolculuk başladı; en çok aranan ve bulunamayan rotalar).
- **A0'da karar verilecekler (Claude'un önerisiyle):**
  - Analitik reklam kimliğini (IDFA) kullansın mı? Öneri: hayır. Analitiğin IDFA'ya
    ihtiyacı yok; izleme izni zaten AdMob için soruluyor. IDFA'nın getirisi Google Ads
    kampanyalarının iOS'ta ölçülmesi (yalnızca izin verenlerde); projede Google Ads bağlı
    olduğu için kullanıcı Mert'e kampanya yürütüp yürütmediğini soruyor (2026-11-24).
    Kolay geri alınır: IDFA'sız `FirebaseAnalyticsCore`; IDFA istenirse ona
    `FirebaseAnalyticsIdentitySupport` eklenir (ya da on-device conversion da istenirse
    `FirebaseAnalytics`'e geçilir). Bkz. A1'deki düzeltme.
  - **Karar (2026-11-24, kullanıcı onayladı): tek Firebase projesi; Debug derlemede toplama
    kapalı**, olaylar yalnızca `-FIRDebugEnabled` ile DebugView'a; GA4'te Developer traffic
    data filter'ı (property ortak, Mert'e haber verilerek; A8). Elenenler: ayrı Debug projesi
    (iki plist, yapı betiği; bu ölçekte getirisi yok), hiçbir şey yapmamak (iOS'un az
    kullanıcısı varken deneme açılışları raporları bozar). Not: Android'de Debug ayrımı yok
    (`lib/main.dart`), Mert'in deneme çalıştırmaları gerçek raporlara gidiyor.
  - iOS'a özgü olaylar (A6).
- **Konu anlatımı:** parçalarla birlikte, koddan alıntılarla, UIKit karşılıklarıyla.
- **Bitti sayılır:** iOS olayları GA4'te Android'inkilerle aynı adlarla görünüyor;
  gizlilik metinleri ve App Privacy cevapları güncel; sürüm yayında.

## Flutter → iOS karşılıkları

Sol sütundaki dosyalar Flutter repo'sunda, `lib/` altındadır.

| Flutter | iOS | Faz |
|---|---|---|
| `models.dart` | `DolmusCore` modelleri (`Sendable` struct) | 1 |
| `repository.dart` | yükleyici, hat/yer araması, POI ızgarası, yakın hat geometrisi | 1, 5 |
| `hat_overrides.dart`, `board_overrides.dart` | `DolmusCore` düzeltme kuralları | 1 |
| `main.dart` (sekmeler, harita sinyalleri) | `App`, kök `TabView`, `Router` | 2 |
| `screens/search_screen.dart`, `hat_detail.dart` | Hatlar, Hat detayı | 2-3 |
| `user_prefs.dart`, `favorites_screen.dart`, `settings_screen.dart` | `UserStore`, Favoriler, Ayarlar | 3 |
| `theme.dart` | tema jetonları ve stiller | 3 |
| `fare_service.dart`, `events_service.dart`, `weather_service.dart`, `feedback_service.dart` | ağ katmanı + ilgili store'lar | 4 |
| `screens/events_screen.dart`, `event_detail_screen.dart` | Etkinlikler | 4 |
| `screens/map_screen.dart`, `location_service.dart`, `place_search_screen.dart`, `widgets/category_sheet.dart` | Harita ekranı, `MapModel`, konum servisi, yer arama | 5 |
| `journey_planner.dart`, `walk_barriers.dart`, `routing_service.dart`, `trip_planner_screen.dart` | planlayıcı, Yol tarifi ekranı | 6 |
| `home_screen.dart`, `onboarding_screen.dart`, `splash_screen.dart` | Anasayfa, onboarding, açılış | 7 |
| `review_prompt.dart` | değerlendirme isteği | 8 |
| `analytics.dart`, `ads_service.dart` | analitik, reklam | 9 |
| `basemap.dart`, `config.dart` içindeki döşeme ayarı | gerekmiyor (MapKit) | — |

## Riskler

- **Veri kopyasının eskimesi:** Flutter tarafında veri değişip burada eşitleme
  unutulursa iki uygulama farklı veri gösterir. `DATA_SOURCE` hangi commit'te
  olduğumuzu söyler; her yayın öncesi `Scripts/sync-data.sh` çalıştırılır.
  Kalıcı çözüm, veriyi iki uygulamanın da tükettiği ortak bir yere taşımak
  (bu planın kapsamı dışında).
- **Apple Haritalar altlığı:** dış ilçelerde sokak/POI ayrıntısı OpenStreetMap'ten
  zayıf olabilir. Faz 5'in ilk işi bu kontrol. Harita kodu tek bir view sınırının
  arkasında tutulacak; gerekirse MapLibre'ye geçiş o sınırda yapılır.
- **SwiftUI `Map` ve çok sayıda işaret:** görünür POI sayısı sınırlanacak;
  yetmezse `MKMapView` + `UIViewRepresentable` kaçış kapısı.
- **Düzeltme kurallarının iki kopyası:** `hat_overrides`/`board_overrides` hem
  Dart'ta hem Swift'te olacak. Altın dosya testleri sapmayı yakalar.
- **Dart ↔ Swift davranış farkları:** Türkçe büyük/küçük harf, regex kelime
  sınırı, dizgi karşılaştırması (UTF-16 birimi / Unicode eşdeğerliği), sıralama
  kararlılığı, mesafe yuvarlama. Bu yüzden portlar altın dosyalarla doğrulanıyor.
