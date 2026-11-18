# Oyun hissi, düşman çeşidi, menüler ve arayüz (1. aşama, 2. tur)

Tarih: 2026-11-18
Durum: onay bekliyor

## Niyet

İlk iki uzun oyun oturumundan gelen geri bildirim. Oyuncu:

- 1-1'i sonunda 4:46'da, 36 düşmanın 35'ini öldürerek geçti.
- 1-2'de iki kez çabuk öldü.
- Haritanın kendini tekrar ettiğini söyledi.
- Bu tur istedikleri: oyun hissi düzeltmeleri, devriye gezen ve menzilli
  düşmanlar, her kısımda bir dinlenme yeri, pause ve ana menü, canlı bir
  HUD, görsel bir envanter.

Hedef aynı: oyun uzun ve çeşitli olsun. Kısımlar ortalama 10–15 dakika
sürsün, harita tekrar etmesin, ölüm adil hissettirsin.

## Ölçüm: tahmin ne kadar yanılıyor

| Kısım | Tahmin | Gerçek (tam geçiş) | Öldürülen |
|---|---|---|---|
| 1-1 | 10.5 dk | 4:46 | 35 / 36 |

- Tahmin gerçeğin yaklaşık **2.2 katı**.
- Bu yüzden kısımlar gerçekte ~5 dakika sürüyor.

Kullanıcının kararı: tahmini bu ölçüme göre düzelt, sonra kısımları yeni
tahminle 10 dakikaya kadar doldur.

## Hedefler

1. **Sallanan bıçak kalkanla engellenmez.** Kalkan açıkken de vurur.
2. **Dash'in iki boyu var.**
   - Tuşa bas-bırak: kısa dash.
   - Basılı tut: uzun dash.
3. **Devriye.** Bazı parçalarda düşmanlar oyuncuyu görmeden de hareket
   eder: kendi alanında gidip gelir.
4. **Menzilli düşmanlar.** Her bölgeye bir tür.
5. **Harita tekrar etmez.**
   - Daha çok parça çeşidi.
   - Parçaların her kullanımda farklı ayarı.
   - Parça sırası kısım kısım farklı.
6. **Her kısımda bir dinlenme yeri.** Kısmın başında bir tapınak.
7. **Pause ve ana menü.**
8. **Canlı HUD.**
   - Kırmızı can barı.
   - Altın ve ruh sayaçları.
   - İksir sayısı.
   - Kısım zamanlayıcısı.
   - Ekranda yalnızca bunlar kalır.
9. **Görsel envanter.** Bir karakter silueti, üstünde giyilebilir eşya
   yuvaları.
10. **Bütün statlar envanterde.** HUD'dan kalkar.
11. **Kısım süresi.** Tahmin ölçüme göre düzeltilir, kısımlar yeni tahminle
    hedefe kadar dolar.

## Hedef olmayanlar

- Grafik çizimleri, sprite'lar, ses. Hepsi yine düz şekil ve renk.
- Ayarlar menüsü: ses, tam ekran, tuş atama.
- Play Store yayını ve sürüm imzası. Bu turda yalnızca telefonda denemek
  için hata ayıklama imzalı APK var.
- 7 saatlik içerik: yeni bölgeler ve boss'lar (2. aşama).

## Kaçınılacaklar

- **Menü oyunu bozmasın.** Pause sırasında zamanlayıcı, tuzaklar,
  düşmanlar ve durum etkileri durur. Envanter açıkken Esc pause'u açmaz,
  envanteri kapatır.
- **Yeni oyun kaydı silmesin.** Eski kayıt tarihli bir yedeğe taşınır.
- **Menzilli düşman haksız olmasın.**
  - Her atıştan önce bir uyarı var.
  - Mermi kalkanla önden karşılanabiliyor.
  - Düşman ekranın dışından atmıyor: oyuncuyu görmesi gerekiyor.
- **Devriye düşmanı uçurumdan düşmesin.** Mevcut kenar ışını kullanılıyor.

## Kısıtlar

- Kayıt kuralları değişmiyor:
  - Defter anında yazılır.
  - Kontrol noktası yalnızca tapınakta yazılır.
  - Ölüm %30 ruh cezalı bir dinlenmedir.
- Mevcut tapınak kimlikleri, sandık ve boss kimlikleri korunuyor.
- Durum makinesi deseni korunuyor.
- Test çalıştırıcı ve dört paket korunuyor. Yeni testler bu paketlere
  ekleniyor.

## Yaklaşım

Her madde mevcut mimarinin doğal uzantısı. Ayrı yol seçimi gerektiren tek
yer kısım üretimi; o da önceki turda seçildi (parça kütüphanesi).

## Tasarım

### 1. Sallanan bıçak engellenmez

- `TrapDamage`'a `blockable: bool = true` eklenir. `false` iken paketin
  `source`'u boş (`null`) gider.
- `Player._blocks` kaynaksız vuruşu zaten engellemiyor.
- Bıçak `blockable = false` kullanır.
- Savrulma yönü yine bıçağın konumundan hesaplanır.

### 2. Kısa ve uzun dash

Şimdiki dash: hız 620, süre 0.16 sn, yani ~99 piksel.

| | Süre | Mesafe |
|---|---|---|
| Kısa (bas-bırak) | 0.10 sn | ~62 px |
| Uzun (basılı tut) | 0.28 sn | ~174 px |

- Dash her zaman kısa süreyle başlar.
- Kısa süre dolduğunda tuş hâlâ basılıysa uzun süreye kadar devam eder.
  Tuş bırakıldığı an biter.
- Bekleme süresi uzun dash'te biraz uzar: 0.45'ten 0.6 sn'ye. Bu kurucunun
  kararı.
- Ayarlar `Player`'da dışa açık: `dash_short_duration`,
  `dash_long_duration`.

### 3. Devriye

- `Enemy`'ye `@export var patrol_range: float = 0.0` eklenir.
- 0'dan büyükse düşman boştayken (Idle) başlangıç noktasının ± bu kadar
  içinde gidip gelir.
  - Hız `move_speed`'in %40'ı.
  - Uçta 0.6–1.2 sn bekler.
  - Kenar ışını onu platformda tutuyor.
- Oyuncu algı mesafesine girince her zamanki gibi kovalar.
- Kovalamayı bırakınca alanına geri döner.
- Yeni durum `Patrol`. Idle ile Patrol arasında Idle karar veriyor.
- Üretici bazı parçalardaki düşmanlara `patrol_range` veriyor:
  `duz_yol`, `dusman_arenasi`, `devriye_koridoru`, `ok_yolu`. Değer
  120–260 arası.

### 4. Menzilli düşmanlar

| Bölge | Tür | Mermi | Özellik |
|---|---|---|---|
| 1 | Kemik Okçu | ok | hızlı, düşük hasar |
| 2 | Zıpkıncı | zıpkın | yavaş, ağır, delmez |
| 3 | Kül Büyücüsü | ateş topu | yanma bırakır |

Davranış (yeni durumlar `Keep` ve `Shoot`, mevcut `Attack` yerine):

- **Mesafe:** oyuncuyla 260–480 piksel arasında durmaya çalışır.
  - Oyuncu yaklaşınca geri çekilir; kenar ışını uçurumdan korur.
  - Uzaklaşınca yaklaşır.
- **Uyarı:** atıştan önce görünür bir uyarı var: gövde parlar, nişan
  çizgisi çıkar. Uyarı süresi 0.6–0.8 sn.
- **Mermi:** `EnemyProjectile`. `TrapArrow` genelleştirilerek yapılıyor.
  - Kaynağı merminin kendisi, kalkan önden karşılar.
  - Duvara ve zemine çarpınca kaybolur.
  - En fazla 700 piksel gider.
- **Görüş:** yalnızca oyuncuyu algı mesafesinde ve görüş ışınında (araya
  dünya girmeden) görünce atar.
- `EnemyData`'ya yeni bir `@export_group("Menzilli")` eklenir:
  - `ranged: bool`
  - `projectile_speed`
  - `preferred_min`, `preferred_max`
  - `projectile_color`
  - `projectile_burn`
- Denge, mevcut bölge testlerinin menzilli karşılığıyla kontrol ediliyor:
  - Girişte 1–3 komboda ölür.
  - Oyuncuyu 8–16 isabette öldürür.
  - Ödül, bölgenin sıradan düşmanlarının ortalamasında.
- Menzilli düşmanlar `ZoneProfile`'da ayrı bir listede: `ranged_enemies`.
  Böylece yakın dövüşçü varsayımları (savrulma, uyarı) onları kapsamaz.
- Bölgeden bölgeye büyüme kuralı onlara da uygulanır.
- Yerleşim:
  - Kule ve platformların tepesi.
  - Düşman arenasının arkası.
  - Ok yolunun ucu.
  - Yeni `okcu_kulesi` parçası.

### 5. Harita tekrar etmesin

- **Yeni parçalar** (en az 5):

  | Parça | İçerik |
  |---|---|
  | `tirmanis` | dikey tırmanış: platformlarla yükselip öbür taraftan inmek |
  | `okcu_kulesi` | yüksekte 2–3 menzilli düşman, altta yakın dövüşçüler |
  | `devriye_koridoru` | uzun koridor, devriye gezen düşmanlar ve aralarında ateş heykelleri |
  | `dikenli_kopru` | dikenli uçurumun üstünde düşen platformlar ve uçlarda okçular |
  | `karma_salon` | sallanan bıçak, ezen tavan ve 2 düşman bir arada |

- **Parça çeşitlemeleri:** her parça kendi sayılarını, kısım başına
  tohumlanan bir rastgele üreteçten seçer:
  - çukur genişliği, heykel ve bıçak sayısı;
  - faz kaymaları;
  - düşman sayısı ve karışımı;
  - yükseklik.
  Üretim sabit: aynı tohum aynı haritayı verir.
- **Parça sırası:** her kısım kendi tohumuyla havuzu karıştırıyor, tur tur
  yeniden karıştırıyor. Kurallar:
  - 6 parçalık herhangi bir pencerede aynı parça iki kez yok.
  - İki kısmın parça dizisi aynı değil.
- **Testler:**
  - Her kısımda art arda 6 parçada tekrar yok.
  - Bütün kısımların parça dizileri birbirinden farklı.
  - Her parça türü haritada kullanılıyor.

### 6. Her kısımda bir dinlenme yeri

- Her kısmın başında, güvenli düzlükten hemen sonra bir tapınak.
- Mevcut tapınaklar yerinde kalıyor:
  - 1-3 `mahzen_derinlik`
  - 2-1 `batik_kale`, dükkânlı
  - 2-3 `batik_derinlik`
  - 3-1 `kul_tapinagi`, dükkânlı
  - 3-3 `kul_derinlik`
- Yeni tapınaklar (yalnızca dinlenme):

  | Kısım | Kimlik |
  |---|---|
  | 1-1 | `mahzen_esigi` |
  | 1-2 | `mahzen_dehlizi` |
  | 1-4 | `bekci_onu` |
  | 2-2 | `batik_avlu` |
  | 2-4 | `kral_onu` |
  | 3-2 | `kul_koridoru` |
  | 3-4 | `lord_onu` |

- Test: her kısımda tam bir tapınak. Tapınak dizini 13 kimlik içeriyor
  (kamp dahil).

### 7. Pause ve ana menü

**Pause** (`scripts/ui/pause_menu.gd`, her sahnede, `PROCESS_MODE_ALWAYS`):

- `Esc` ya da yeni `pause` eylemi açar ve kapatır. `get_tree().paused`
  kullanılır.
- Envanter açıkken Esc envanteri kapatır, pause açılmaz.
- Düğmeler:
  - **Devam**
  - **Tuşlar**: ekrandaki eski tuş listesi buraya taşınıyor.
  - **Ana menü**: kaydı zaten anında yazılı; ana menüye döner.
  - **Çıkış**
- Klavyeyle (↑ ↓ Enter) ve fareyle çalışır.
- Portal geçişi (karartma) sırasında ve ölüm/dinlenme yeniden yüklemesinde
  pause açılmaz.
- Ana menüye dönerken oyun önce devam ettirilir (`paused = false`), sonra
  sahne değişir.

**Ana menü** (`scenes/ui/main_menu.tscn`, yeni ana sahne):

- **Devam et**: kayıt varsa `GameState.load_game()` çağırır (açılışla aynı
  sonuç: can ve iksir dolu, geçici düşmanlar yerinde, boss'lar geri) ve
  kontrol noktasının sahnesine gider; oyuncu son tapınakta doğar. Kayıt
  yoksa düğme sönük.
- **Yeni oyun**:
  - Kayıt varsa önce onay ister ("Eski kayıt yedeklenecek").
  - Kayıt klasörünü `saves_yedek_<tarih>`'e taşır, yeni oyunu başlatır,
    kampa gider.
  - Yeni oyun başlangıç kılıcını veriyor.
  - `SaveManager.backup_and_clear()` olarak yazılıyor; testler kendi test
    klasöründe deniyor.
- **Çıkış**
- Testler doğrudan sahneleri açtığı için etkilenmez.

### 8. Canlı HUD

Ekranda yalnızca şunlar kalır:

| Öğe | Yer | Canlılık |
|---|---|---|
| **Can barı** (kırmızı) | sol üst | Hasar alınca kırmızı kısım hemen düşer, arkasındaki koyu "iz" 0.4 sn sonra yavaşça yetişir. İyileşince yeşilimsi parlama. Sayı barın üstünde (`72 / 100`). |
| **İksir sayısı** | barın altında | Şişe simgeleri; içince biri boşalır. |
| **Altın** | sağ üst | Sarı simge ve sayı. Değişince sayı yukarı/aşağı sayarak hedefe gider (0.5 sn), simge zıplar. |
| **Ruh** | altının yanında | Mavi simge ve sayı, aynı canlandırma. |
| **Zamanlayıcı** | sağ üst, sayaçların altında | Kısımda geçen süre `mm:ss`; pause'da ve menüde durur. Kampta gizli. `SectionClock` ile aynı saat. |

`SectionClock` artık gerçek zamanı değil, oyun içinde geçen süreyi sayıyor
(`_process`'te `delta` toplanıyor, pause'da durur). HUD saati sahnedeki
`SectionClock`'tan (grup `section_clock`) okuyor. Böylece log'daki
`[Kısım]` süresi de pause'u saymıyor.

- Olay satırı ("Dinlendin", "Ganimet: …") ekranın altında 3 sn görünüp
  kayboluyor. Kalıcı gösterge değil, bu kurucunun kararı.
- Tuş listesi ve kuşanılan eşya satırları HUD'dan kalkıyor.
- Simgeler kodla çizilen basit şekiller: altın daire, ruh damlası, şişe.

### 9. Görsel envanter

- Envanter menüsünün sol tarafında basit bir **karakter silueti**: kafa,
  gövde, kollar, bacaklar. Düz şekillerle çiziliyor.
- Üstünde beş yuva kutusu:

  | Yuva | Yer |
  |---|---|
  | Silah | sağ el |
  | Yan el (menzilli ya da kalkan) | sol el |
  | Zırh | gövde |
  | Aksesuar 1 | boyun |
  | Aksesuar 2 | bel/yüzük |

- Kutular kuşanılan eşyanın nadirlik renginde çerçeveli; içinde kısa adı
  yazıyor.
- Bir kutuya tıklayınca (ya da seçip Enter) listede yalnızca o yuvaya
  uyan eşyalar kalıyor. Birini seçmek kuşanıyor.
- Mevcut liste, dükkân ve tapınak sekmeleri aynen kalıyor.

### 10. Statlar envanterde

Envanterin sağında **Statlar** paneli. Yalnızca sıfır olmayanlar
listelenir, can, hasar ve saldırı hızı ise hep görünür:

- Can
- Hasar (saldırı gücü)
- Saldırı hızı
- Kritik şansı
- Kritik çarpanı
- Zırh
- Zırh delme
- Can çalma
- Yakma
- Zehirleme
- Yanma direnci
- Zehir direnci
- Ruh kazancı
- İksir sayısı ve gücü
- Yan elin bilgisi:
  - menzilli silahsa saniyedeki hasar;
  - kalkansa blok oranı.

Kaynak `PlayerStats` ve kuşanılanlar.

### 11. Kısım süresi: düzeltilmiş tahmin

- Tahmine bir ölçüm katsayısı ekleniyor: `MEASURED_SCALE = 0.45`. Bu,
  1-1'in tam geçişinden geliyor: 4:46 / 10.5 dk.
- Katsayı hem üreticide hem `rpg_test`'te tek bir sabit.
- Kısımlar düzeltilmiş tahminle hedefe kadar doluyor: ara kısım 10, boss
  kısmı 7 dakika. Bu yaklaşık **2.2 kat** daha çok içerik demek.
- Menzilli düşman da tahmine giriyor: kombo süresi ve fazladan 3 sn
  yaklaşma.
- Her yeni ölçümle katsayı güncellenecek.
- Test sınırları aynı: 9–16 ve 6–12 dakika, düzeltilmiş tahminle.

### 12. Mobil: dokunmatik kontroller ve APK

Kullanıcının eklemesi: oyun mobil oyun olarak çıkacak. Bu turun sonunda
bir APK üretilip telefonda denenecek.

**Dokunmatik kontroller** (`scripts/ui/touch_controls.gd`, her sahnede):

- Telefonda klavye yok. Bu olmadan APK kurulur ama oynanamaz.
- Yalnızca dokunmatik ekranda görünüyor:
  `DisplayServer.is_touchscreen_available()`. Masaüstünde gizli.
  Projede bir "dokunmatiği zorla" ayarı var, masaüstünde denemek için.
- Düğmeler Godot'nun `TouchScreenButton`'ı. Her biri bir giriş eylemine
  bağlı, böylece oyuncu kodu klavyedekiyle aynı yoldan çalışıyor. Dash'in
  bas-bırak ve basılı tut farkı da kendiliğinden çalışıyor.
- Yerleşim (yatay ekran):

  | Yer | Düğme | Eylem |
  |---|---|---|
  | Sol alt | ◀ ▶ (iki büyük ok) | `move_left`, `move_right` |
  | Sağ alt, en büyük | Saldır | `attack` |
  | Sağ alt | Zıpla | `jump` |
  | Sağ alt | Dash | `dash` |
  | Sağ alt | Yan el | `shoot` |
  | Sağ üst, küçük | İksir | `heal` |
  | Sağ üst, küçük | Envanter | `inventory` |
  | Sağ üst, küçük | Pause | `pause` |
  | Ortada, yalnızca yakındayken | Etkileşim (dinlen, sandık aç) | `interact` |

  Swordigo'daki gibi oklar seçildi: platformda hassas. Sanal joystick
  seçilmedi; bu benim kararım.
- Başparmak boyu: en küçük düğme ~96 piksel, ana düğmeler ~150 piksel
  (1152×648 tabanında). Düğmeler yarı saydam.
- HUD ve düğmeler çakışmıyor. Bunu bir test kontrol ediyor.
- **Menüler dokunmayla kullanılabilir:**
  - Envanter, pause ve ana menüde her işin bir düğmesi var: sekmeler,
    Sat, Kapat.
  - Dokunma fareyi taklit ediyor (Godot varsayılanı), liste satırları
    dokunmayla seçiliyor.

**Ekran:**
- Yatay yön (`landscape`).
- Taban çözünürlük 1152×648, `canvas_items` ölçekleme, `expand` en-boy
  oranı. Farklı oranlı telefonlarda kenarlar uzuyor, kesilmiyor.

**APK:**
- `export_presets.cfg`'de bir Android ön ayarı:
  - Paket `com.grimcore.game`, ad "Grimcore".
  - `arm64-v8a`.
  - Hata ayıklama imzalı.
  - Sürüm kodu 1.
  - Yatay yön.
- Godot'nun Android ayarları kalıcı kurulumları gösteriyor:
  - JDK `C:\Program Files\Eclipse Adoptium\jdk-17.0.21.9-hotspot`
  - SDK `%LOCALAPPDATA%\Android\Sdk`
  - Hata ayıklama anahtarı `~/.android/debug.keystore`
  Şu an eski, geçici bir klasörü gösteriyorlar.
- Yeni `export_apk.cmd`:
  `godot --headless --export-debug Android build/grimcore-debug.apk`.
  `build/` git dışında.
- Doğrulama:
  - Dışa aktarma hatasız bitiyor.
  - `apksigner verify` imzayı onaylıyor.
  - APK boyutu makul (< 150 MB).
- **Telefona ulaştırma:** APK kullanıcıya dosya olarak gönderiliyor. Telefon
  USB hata ayıklamayla bağlıysa `adb install` ile doğrudan da kurulabiliyor.
  Telefonda "bilinmeyen kaynaklardan yükleme" izni gerekiyor.
- Mağaza için sürüm imzası (Play Store) bu turun dışında.

### 13. Testler (özet)

- **world_test:**
  - Kalkan bıçağı engellemiyor: tam hasar ve Hurt.
  - Kısa dash ~62, uzun dash ~174 piksel. Uzun en az 2.5 × kısa.
  - Devriye: oyuncu yokken hareket ediyor, alanının dışına çıkmıyor,
    oyuncu görünce kovalıyor.
  - Menzilli düşman:
    - mesafe koruyor;
    - uyarıdan sonra atıyor;
    - mermi vuruyor;
    - kalkan önden karşılıyor;
    - araya duvar girince atmıyor.
  - Pause: oyun ağacı duruyor, zamanlayıcı ilerlemiyor, Esc envanterde
    pause açmıyor.
  - HUD: can barı hasarla düşüyor, iz geç yetişiyor, sayaçlar hedefe
    varıyor, zamanlayıcı kısımda sayıyor.
- **rpg_test:**
  - Menzilli düşman dengesi ve büyümesi.
  - Ekonomi (menzilliler dahil).
  - Her kısımda tek tapınak, 13 kimlik.
  - Tekrar kuralları.
  - Düzeltilmiş süre.
  - Ana menünün yeni oyunu kaydı yedekliyor (test klasöründe).
  - Envanterde siluet yuvaları ve stat paneli.

## Kurucuya bırakılanlar

- Menzilli düşmanların tam sayıları; tablo ve testlerin içinde kalmak
  şartıyla.
- HUD'un tam yerleşimi ve renkleri.
- Siluetin şekli.
- Yeni parçaların geometrisi.

## Kararları kim verdi

**Kullanıcı:**
- Bıçak kalkanla engellenmez.
- Dash bas-bırak kısa, basılı uzun.
- Devriye.
- Her bölgeye bir menzilli tür.
- Harita tekrar etmesin.
- Her kısma bir dinlenme yeri.
- Pause ve ana menü (ayarlar yok).
- Can barı ve sayaçlar.
- Siluetli envanter.
- Statlar envantere, ekranda yalnızca can, iksir, altın, ruh, zamanlayıcı.
- Zamanlayıcı kısım süresi.
- Tahmini düzeltip içeriği artırmak.

**Ben:**
- Dash süreleri ve bekleme.
- Devriye hızı ve parçaları.
- Menzilli türlerin adları ve davranışı.
- Yeni parçalar.
- Tapınak kimlikleri.
- Olay satırının kalması.
- Ölçüm katsayısı 0.45.
