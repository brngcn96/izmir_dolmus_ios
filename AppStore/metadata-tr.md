# App Store Connect bilgileri (sürüm 1.0)

App Store Connect'te girilecek metinler. Alan sınırları içinde (ad ve alt başlık 30,
tanıtım metni 170 karakter, anahtar kelimeler 100 bayt). Hesaba bağlı adımlar için
`PLAN.md`'deki Faz 10 listesine bak.

## Uygulama bilgileri (App Information)

| Alan | Değer |
|---|---|
| Ad (Name) | İzmir Dolmuş |
| Alt başlık (Subtitle) | Dolmuş hatları ve yol tarifi |
| Birincil dil | Türkçe |
| Paket kimliği (Bundle ID) | com.izmirdolmus.app |
| SKU | izmirdolmus-ios |
| Birincil kategori | Navigasyon (Navigation) |
| İkincil kategori | Seyahat (Travel) |
| Yaş sınırı | Anket: Capabilities › Advertising "Evet"; diğer bütün sorular (sosyal medya dahil) "Hayır / Yok". Derecelendirmeyi Apple hesaplar, beklenen 4+ (reklamlar uygulamada genel izleyiciye uygun içerikle sınırlı) |
| Fiyat | Ücretsiz |
| Gizlilik politikası adresi | https://izmirdolmus.com/gizlilik (güncel sayfa yayına alınmış olmalı) |
| Destek adresi (Support URL) | https://izmirdolmus.com |
| Pazarlama adresi (Marketing URL) | https://izmirdolmus.com |
| Telif (Copyright) | 2026 Mert Ozturk (geliştirici hesabındaki ad) |
| Üçüncü taraf içerik | Evet: İBB'nin açık verisi (hatlar, ücretler) ve kamuya açık etkinlik listeleri; kullanım hakkı var |

Ad App Store'da başka bir uygulamada kullanılıyorsa: "İzmir Dolmuş: Hat ve Ücret".

## Sürüm sayfası (1.0)

**Tanıtım metni (Promotional Text)**

İzmir'deki dolmuş hatları, güncel ücretler ve kapıdan kapıya yol tarifi tek uygulamada. Yolculuk modu inişine yaklaşınca seni uyarır.

**Açıklama (Description)**

İzmir Dolmuş, İzmir'in bütün dolmuş hatlarını, güzergahlarını ve güncel ücretlerini tek yerde toplar; nereden nereye gideceğini söyle, hangi dolmuşa bineceğini göstersin.

HATLAR VE ÜCRETLER
• İlçe ilçe bütün dolmuş hatları; ada ya da durağa göre anında arama
• Her hattın resmi güzergahı, geçtiği kilit noktalar ve ücret bölgeleri
• Ücretler İzmir Büyükşehir Belediyesi'nin servisinden güncellenir

HARİTA VE YOL TARİFİ
• Haritada bir yere uzun bas, oradan geçen hatları gör
• Nereden → Nereye: aktarmalı ya da aktarmasız seçenekler, süre ve ücret tahminiyle
• Adım adım tarif; yürüme bacağını Apple Haritalar'da aç
• Yakınındaki hatlar ve önemli noktalar (hastane, okul, iskele, metro…)

YOLCULUK MODU
• Tarifi başlat, kilit ekranında ve Dynamic Island'da o anki adımı gör
• İnişine yaklaşınca uyarı; güzergahtan çıkarsan haber verir
• Yolculuk bitince ya da sen bitirince konum kullanımı durur

WIDGET'LAR
• "Eve / İşe" widget'ı: saate göre doğru yönde en iyi tarif
• Favori hatların ana ekranda; Denetim Merkezi'nden tek dokunuşla yol tarifi

DAHA FAZLASI
• İzmir'deki konserler, tiyatrolar ve etkinlikler; etkinliğe nasıl gideceğin
• Favoriler, Ev ve İş adresleri, son aramalar
• Hesap yok, kayıt yok; hat verisi telefonda, internet olmadan da hat arayıp tarif alabilirsin

Süreler ve ücretler yaklaşıktır; sefer saati verisi yoktur. İzmir Dolmuş resmi bir İBB uygulaması değildir.

**Anahtar kelimeler (Keywords)**

dolmuş,minibüs,izmir,ulaşım,hat,güzergah,ücret,yol tarifi,bornova,buca,karşıyaka,otobüs

**Bu sürümdeki yenilikler (What's New)**

1.0: İlk sürüm.

1.0.1:

```
• Yürüyüşler artık sokak sokak: yol tarifindeki yürüme bacakları gerçek sokaklardan çiziliyor ve gerçek mesafeyle hesaplanıyor; internet gerekmez.
• Daha akıllı biniş ve iniş: dolmuşa en kısa yürüyüşle binebileceğin yer seçiliyor. Yeşildere ve Altınyol gibi hızlı yollarda biniş ve iniş önerilmiyor.
• Daha iyi seçenekler: anlamsız kısa aktarmalar ve belirgin şekilde kötü rotalar listeden çıktı; aktarma noktası toplam süreye göre seçiliyor.
• Yeni hat: Karşıyaka - Bornova - Borkop. Buca - Otogar ve Gaziemir - Otogar hatlarının adı Yeni Garaj oldu.
• Bornova - Altındağ dönüş güzergâhı düzeltildi. Buca köy dolmuşları (BUCA1–4) artık Buca köy minibüsleri son durağından kalkıyor; Buca'dan köylere rota bulunuyor.
• Haritada ve aramada hamamlar; aynı yerin iki kez görünmesi giderildi.
```

1.0.2 (Faz A; kullanıcıya görünen bir değişiklik yok, ölçümü açıkça yazıyoruz):

```
• Uygulamanın nasıl kullanıldığını ölçmeye başladık (Firebase Analytics): hangi ekranların açıldığı, hangi rotaların arandığı gibi. Böylece en çok neyin işe yaradığını görüp uygulamayı ona göre geliştireceğiz. Reklam kimliğin kullanılmaz, konumun gönderilmez.
• Küçük düzeltmeler.
```

## Ekran görüntüleri

İki klasör, aynı sekiz görüntü; her birini numara sırasıyla yükle. İlk üçü sayfada öne
çıkıyor: Anasayfa, haritada tarif, kilit ekranında yolculuk. Görüntülerde reklam yok
(Debug derlemesi `-noAds` argümanıyla çekildi).

- `screenshots-6.3/` (1206×2622): **iPhone with Dynamic Island (medium display)**, zorunlu
  sınıf (2026'dan beri). 6,9 inç çekimlerden küçültüldü; en-boy oranı farkı binde birin altında.
- `screenshots-6.9/` (1320×2868): **iPhone with Dynamic Island (large display)**, isteğe bağlı;
  App Store Connect bu sınıfı sunarsa buraya.

## İnceleme notu (App Review Information › Notes)

İnceleme ekibi İngilizce okuyor; not İngilizce:

```
İzmir Dolmuş shows minibus (dolmuş) lines, fares and directions for İzmir, Turkey.
No account or login is needed.

Background location: used only in "Journey mode". The user starts it from a route
by tapping "Yolculuğu başlat" (Start journey). A Live Activity shows the current
step; location is used in the background only while that journey runs, with
When In Use authorization and CLBackgroundActivitySession (no Always
authorization). It stops when the user arrives, taps "Bitir" (End), or after at
most 4 hours.

To try without being in İzmir: tap the search field on the home screen, enter
"Bornova Metro" as the origin and "Şirinyer" as the destination, tap "Rota bul"
(Find route), pick the recommended option and tap "Yolculuğu başlat". Nearby lines
on the home screen need a location in İzmir (e.g. 38.4581, 27.2125).

Weather: Apple WeatherKit. Optional line feedback is sent to the developer's Google
Form.

Ads: Google AdMob. A banner sits above the tab bar (not on the Map tab); an app open
ad is shown at most once a day when the app comes to the foreground, and an
interstitial at most once a day when going back from a pushed screen. There are no
full-screen ads in the first session after installing. The App Tracking Transparency
prompt is shown once, after the location permission has been answered; ads also work
without tracking permission. Where consent is required (EEA, UK), Google's consent
form is shown, and Settings > Hakkında > "Reklam gizlilik seçenekleri" lets the user
change it.

Analytics: Firebase Analytics measures app usage (screens, searches) without IDFA; it
is not used for tracking.
```

## Uygulama gizliliği (App Privacy) cevapları

Sürüm 1.0, reklamlı; Faz A'dan (1.0.2) itibaren Firebase Analytics da var. Uygulamanın
kendi topladıkları (geri bildirim, hava durumu için yaklaşık konum, analitik olayları)
ile Google Mobile Ads 13.12.0 ve UMP 3.1.0'ın gizlilik manifestlerinde beyan ettikleri
birleştirildi; SDK güncellenince manifestlere yeniden bakılmalı. Firebase Analytics
13.2.0 manifest getirmiyor (Google: "not subject to the May 1, 2024 requirements and
does not include a privacy manifest"); topladıkları aşağıda elle eklendi.
Amaçların App Store Connect'teki adları: Third-Party Advertising, Developer's
Advertising or Marketing, Analytics, App Functionality.

- **Veri topluyor musun?** Evet.
- **Konum › Yaklaşık konum**: Uygulama işlevi (hava durumu, ~1 km), Üçüncü taraf
  reklamcılığı, Geliştiricinin reklamcılığı, Analiz. Kimlikle ilişkilendirilir: **Evet**
  (AdMob). İzleme: Hayır.
- **Kullanıcı içeriği › Diğer kullanıcı içeriği** (geri bildirim notu ve cevapları):
  Uygulama işlevi. İlişkilendirilmez. İzleme: Hayır.
- **Tanımlayıcılar › Cihaz kimliği** (reklam kimliği yalnızca izin verilirse ve yalnızca
  AdMob'da; Firebase Analytics'in uygulamaya özgü rastgele kimliği): Üçüncü taraf
  reklamcılığı, Geliştiricinin reklamcılığı, Analiz. İlişkilendirilir: **Evet**.
  İzleme: **Evet**.
- **Kullanım verileri › Ürün etkileşimi** (analitikte açılan ekranlar, görüntülenen hat ve
  etkinlikler, favoriler): Üçüncü taraf reklamcılığı, Geliştiricinin reklamcılığı, Analiz,
  Uygulama işlevi (rıza formu). İlişkilendirilir: **Evet** (AdMob). İzleme: Hayır.
- **Arama geçmişi** (1.0.2'de yeni; nereden–nereye aramalarındaki ve seçilen yerlerin
  adları, analitik olaylarında): Analiz. İlişkilendirilmez. İzleme: Hayır.
- **Kullanım verileri › Reklam verileri**: Üçüncü taraf reklamcılığı, Geliştiricinin
  reklamcılığı, Analiz. İlişkilendirilir: **Evet**. İzleme: Hayır.
- **Tanılama › Çökme verileri**: Analiz. İlişkilendirilmez. İzleme: Hayır.
- **Tanılama › Performans verileri**: Üçüncü taraf reklamcılığı, Geliştiricinin
  reklamcılığı, Analiz, Uygulama işlevi (rıza formu). İlişkilendirilmez. İzleme: Hayır.
- **Tanılama › Diğer tanılama verileri**: Üçüncü taraf reklamcılığı, Geliştiricinin
  reklamcılığı, Analiz. İlişkilendirilmez. İzleme: Hayır.
- Diğer bütün türler: toplanmıyor. Kesin konum cihazdan çıkmıyor.

Cihaz kimliği izleme için kullanıldığından ürün sayfasında "Sizi İzlemek İçin
Kullanılan Veriler" bölümü çıkar; uygulama bunun için izleme izni (ATT) ister.
Uygulamanın kendi gizlilik manifesti (`IzmirDolmus/PrivacyInfo.xcprivacy`) uygulamanın
kendi topladıklarını beyan eder; analitik olaylarını (ürün etkileşimi, arama geçmişi,
cihaz kimliği, yaklaşık konuma Analiz amacı) da, çünkü Firebase Analytics'in manifesti
yok. Diğer SDK'larınki kendi paketlerinde.
