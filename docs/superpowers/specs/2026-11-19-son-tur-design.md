# Son tur: düşme hatası, her tapınakta pazar, birleşik menü, Ayarlar, sapaklı kısımlar ve Harita: tasarım

Tarih: 2026-11-19 · Dal: `feat/tapinak-konsol` üstüne yeni dal
(`feat/son-tur`)

## Amaç ve neden

Kullanıcı: "Bu sorunları ve geriye kalanları hallet, artık bitirmemiz
gerekiyor." Bu tur, şimdiye kadar konuşulup yapılmamış her işi kapatıyor.
Kapsam dışında kalanlar:
- grafik ve çizim aşaması (kullanıcı ayrı bir aşamaya bıraktı);
- kısım süresinin ölçümle düzeltilmesi (kullanıcının 1-1'i bitirmesini
  bekliyor);
- dalları `main`'e birleştirme (kullanıcının kararı).

## Kullanıcının verdiği kararlar (önceki konuşmalardan ve bu mesajdan)

1. **Düşme hatası:** Platformdan aşağı düşünce düşülen noktanın tam üstünde
   doğuluyor (ekran görüntüsü: düşen platformların olduğu çukur). Düzelmeli.
2. **Pazar:** Her tapınakta küçük bir pazar olsun. Ufak tefek giysi, silah,
   yüzük vb. satılsın.
3. **Birleşik menü:**
   - Sağ üstte tek bir menü düğmesi.
   - Basınca bir pencere açılıyor, üstünde yana kaydırılan başlıklar var.
   - Başlıklar: Envanter, Harita, Ayarlar ve (benim eklediğim) Oyun.
   - Pause ve envanter bu pencerede birleşiyor.
4. **Ayarlar:**
   - Kontroller: joystick ya da yön tuşu, tuşların yerini değiştirme ve
     boyutlarını büyütme.
   - Ses.
   - Kalite.
5. **Sapaklı kısımlar:** Grimvalor tarzı. Ana yol kısmın sonuna gidiyor;
   aşağı inen ve yukarı tırmanan dallar keşif için (kullanıcı 1. yolu
   seçti).
6. **Harita:** Gezilen yerler açılıyor; tapınaklar ve oyuncunun yeri görünüyor.
7. **Kontroller:** Bugünkü haliyle kalıyor. Ayarlar yalnızca oyuncuya
   değiştirme imkânı veriyor.
8. **Kısımlar kısalıyor:** "Bu şekilde oyunun sonunu görmek zor." Ara
   kısımlar 6 dakika, boss kısımları 4 dakika hedefliyor (bugün 10 ve 7).
   Grafik aşamasına bu işlerden sonra geçilecek.
9. **Kısım atlamaya karşı kilitli arenalar:** Bazı oyuncular hiç düşman
   kesmeden yeni kısımları açmaya çalıştı. Grimvalor gibi kilitli arenalar
   gelecek. Kullanıcının şartı: portal bir kez açıldıktan sonra bir daha
   kapanmayacak.

## Benim önerdiğim, konuşmada geçen küçük işler

- Menülerde yazılar telefonda küçük; menü yazı boyutu büyüyor.
- Kamptaki kukla yolu kapatıyor; oyuncunun içinden geçebileceği hale
  geliyor.
- Telefonda konsol kampta açılamıyor; menünün Oyun başlığından da
  açılabiliyor.
- Ekran kararırken gelen sahne geçişi kayboluyor; kuyruğa alınıyor.
- Ekran dışındaki düşmanlar her karede işleniyor; uzaktakiler uyutuluyor
  (telefon performansı).

## Hedef olmayanlar

- Yeni çizim ya da ses dosyası. Ses kaydırıcıları ses kanallarını kuruyor;
  sesler gelince çalışacaklar.
- Tam metroidvania: kısımlar arası bağlantı ve yetenek kilitleri yok.
- Ekonomi dengesinin yeniden yapılması. Ruh ve altın gelir testleri aynı
  bantta kalmalı. Pazar ve sapak ödülleri eşya, altın değil.

## Başarısızlık sayılacaklar

- Düşünce yine boşluğa ya da hareketli bir platformun eski yerine doğmak.
- Menü açıkken oyun dönmeye devam ediyor, ya da iki menü üst üste
  açılıyor.
- Yerini değiştirdiğin tuşlar bir sonraki açılışta eski yerine dönüyor.
- Tuşlar ekran dışına sürüklenebiliyor ya da HUD'un üstüne bırakılabiliyor.
- Sapak, ana yolu kesiyor ya da sapağa giren oyuncu geri dönemiyor.
- Harita yeni oyunda açık geliyor, ya da gezilen yer kayıttan sonra
  kayboluyor.
- Mevcut kayıtlar bozuluyor. Tapınak, sandık ve düşman kimlikleri
  korunmalı.

## Tasarım

### 1. Düşme: güvenli zemin yalnızca sabit zemin

- **`player.gd`:** "Güvenli konum" yalnızca oyuncunun bastığı gövde sabit
  olduğunda kaydediliyor.
  - Sabit sayılmayanlar: `FallingPlatform`, `MovingPlatform` ve grubu
    `unsafe_ground` olan her şey.
  - Bastığı gövde: `get_slide_collision` içinden normali yukarı bakan
    çarpışma.
- Bugünkü 0,25 saniye kuralı kalıyor.
- **Test:** Düşen platformun üstünde 0,5 sn durup platformla birlikte
  çukura düşen oyuncu, platformun yerinde değil, platformdan önceki son
  sabit zeminde doğuyor.

### 2. Her tapınakta pazar

- **Stoklar (`tools/gen_sections.py`):** Her tapınağın `shop_stock`'u
  dolu:
  - kampta bugünkü stok;
  - bölge başlarında (`batik_kale`, `kul_tapinagi`) bugünkü stok;
  - diğer tapınaklarda bölgenin "ufak tefek" listesinden 3–4 eşya. Bu
    liste o bölgenin seviyesindeki sıradan ve nadir silah, zırh, yüzük ve
    tılsımlar, yan el de olabilir. Tohumlu seçim, aynı bölgedeki komşu
    tapınaklar farklı.
- Efsanevi ve epik eşya pazarda yok.
- **Test:**
  - 37 tapınağın hepsinin stoğu 3 eşya ya da daha fazla.
  - Stoktaki her eşya katalogda, efsanevi ya da epik değil.
  - Her tezgâh görünür.

### 3. Birleşik menü (`scenes/ui/game_menu.tscn`, `GameMenu extends MenuPanel`)

**Açılış:**
- Menü düğmesi (II, sağ üst), Esc ve Android geri tuşu menüyü son açık
  başlıkla açıyor. İlk açılışta başlık Oyun.
- I / Tab menüyü Envanter'de açıyor.
- Çanta düğmesi kalkıyor.
- `PauseMenu` ve ayrı `InventoryMenu` katmanları sahnelerden çıkıyor.

**Başlık çubuğu:**
- Üstte: `‹  Envanter │ Harita │ Ayarlar │ Oyun  ›`.
- Düğmeler, sola ve sağa kaydırma hareketi, bilgisayarda ← → ile geçiliyor.
- Sağda Kapat.

**Başlıklar:** Her biri ayrı bir Control betiği.
- **Envanter (`InventoryTab`):** Bugünkü envanterin içeriği (siluet, liste,
  ayrıntı, statlar). Kod `InventoryMenu`'den buraya taşınıyor; kuşanma
  kuralları ve test API'si aynı adlarla kalıyor (`rows`, `activate`,
  `select_slot`, `stat_lines`, `paper_doll`, `message`, `hint_text`).
- **Harita (`MapTab`):** Bölüm 6'da.
- **Ayarlar (`SettingsTab`):** Bölüm 4'te.
- **Oyun (`GameTab`):**
  - Devam, Ana menü, Çıkış.
  - Bilgisayarda Tuşlar.
  - Başlık yazısı ("GRIMCORE"): 2 sn içinde 5 dokunuş geliştirici konsolunu
    açıyor (`UiEvents.hud_timer_tapped`, mevcut sinyal).

**Yazı boyutu:**
- `MenuPanel`'e `ui_scale` geliyor. Ayarlar'daki "Menü yazı boyutu":
  Normal 1.0, Büyük 1.25 (telefonda varsayılan), Çok büyük 1.5.
- CanvasLayer dönüşümüyle ölçekleniyor; kök Control boyutu
  `görünür alan / ölçek`, yani menü ekrana sığıyor.
- Uygulandığı menüler: Tapınak, Dükkân ve birleşik menü.

### 4. Ayarlar (`Settings` autoload, `user://settings.json`)

- **Kayıt:** Oyun kaydından ayrı. Yeni oyun ayarları silmiyor.
- **Alanlar:**
  - `move_style` (joystick / dpad);
  - `button_scale` (0.8–1.5, adım 0.1);
  - `button_opacity` (0.3–1.0);
  - `layout` (eylem → konum, 1152×648 tabanında);
  - `volume_master`, `volume_music`, `volume_sfx` (0–100);
  - `quality` (`pil` 30 FPS / `dengeli` 60 FPS / `yuksek` sınırsız ve VSync);
  - `ui_scale` (1.0 / 1.25 / 1.5).
- **`TouchControls`:** Değerleri `Settings`'ten okuyor ve
  `Settings.changed` gelince yeniden kuruluyor.
  `grimcore/touch_move_style` proje ayarı kalkıyor.
  `force_touch_controls` kalıyor (masaüstünde deneme).
- **Ses:** `Settings` açılışta Music ve SFX ses kanallarını kuruyor (yoksa
  ekliyor) ve sesleri uyguluyor.
- **Düzeni düzenle:**
  - Ayarlar'da düğme var. Basınca menü kapanıyor ve `TouchControls`
    düzenleme kipine giriyor: oyun durmuş, dokunmatik düğmeler görünür.
  - Bir düğmeye dokunup sürükleyince yeri değişiyor.
  - Düğmeler ekranın içinde tutuluyor, HUD alanına ve birbirinin üstüne
    bırakılamıyor; bırakılırsa geri dönüyor.
  - Üstte Kaydet, Varsayılan ve Vazgeç.
  - Kaydet `layout`'u yazıyor. Joystick'in boştaki yeri de taşınabiliyor.
- **Test:**
  - Ayarlar diske yazılıp geri okunuyor.
  - Bozuk ya da eksik dosya varsayılanlara dönüyor.
  - Boyut değişince düğme yarıçapları ölçekleniyor.
  - Düzenleme kipinde sürüklenen düğme yeni yerinde kalıyor, Kaydet'ten
    sonra yeniden kurulumda da.
  - Ekran dışına ya da başka düğmenin üstüne bırakılan düğme geri dönüyor.
  - Kalite 30 FPS'te `Engine.max_fps == 30`.
  - Ses kaydırıcısı kanal sesini değiştiriyor.

### 5. Sapaklı kısımlar (`tools/gen_sections.py`)

**Yeni parçalar (ikisi de havuzda, kısım başına 2–4 sapak):**
- **`yukari_sapak`:**
  - Ana zemin düz devam ediyor.
  - Üstte platform basamaklarıyla tırmanılan, 2–3 kat yukarıda bir oda
    var: bir sandık, 1–2 düşman, dönüş için aşağı inen kenar.
- **`asagi_sapak`:**
  - Ana yol bir köprüyle geçiliyor.
  - Köprünün yanındaki delikten aşağıda bir mağaraya iniliyor: bir sandık,
    1–2 düşman, yukarı çıkan basamaklar.
  - Köprü tek yol değil; oyuncu sapağa girmeden geçebiliyor.

**Sandıklar:**
- Sapak sandıkları eşya veriyor: bölgenin "ufak tefek" listesinden ya da
  bir üstü (nadir). Ruh ve altın vermiyorlar; gelir testleri değişmiyor.
- Kimlikleri `z<b>_s<k>/sapak_<n>`.

**Süre tahmini:**
- Sapaklar tahmine eklenmiyor; isteğe bağlılar.
- Ana yol hedef süreye göre aynı kalıyor.
- Sapakların toplam keşif süresi rapora yazılıyor.

**`sections.json`:**
- Her parçanın kaydı: `pieces: [{"name", "x0", "x1", "y", "branch": "" | "up" | "down", "by0", "by1"}]`.
- Sapaklarda dikey aralık da var.

**Test:**
- Her kısımda en az 2 sapak var.
- Her sapağın içinde bir sandık var.
- Sapağın girişi ve çıkışı ana yoldan ulaşılabilir; mevcut parkur
  ölçüsü olan yükseklik farkı ≤ 3 basamak.
- Sapak sandığı eşya veriyor.
- Gelir testleri geçiyor.

### 6. Harita (`MapTab` + `ExploreTracker`)

**`ExploreTracker` (`scripts/levels/explore_tracker.gd`):**
- Her kısım sahnesinde. Saniyede 4 kez oyuncunun bulunduğu parçayı
  `sections.json`'dan buluyor.
- İlk girişte `GameState.set_flag("harita/<kısım>/<parça no>")`. Defter'e,
  yani anında yazılıyor.
- Sapaklar oyuncu sapak dikdörtgenine girince işaretleniyor.

**`MapTab`:**
- Seçili kısmın şemasını çiziyor:
  - ana yol: soldan sağa kutular (uzunluğa göre ölçekli);
  - sapaklar: üstte ya da altta küçük kutular;
  - gezilmemiş parçalar karanlık;
  - tapınaklar işaretli, oyuncunun yeri yanıp sönen bir nokta.
- Üstte kısım seçici: bulunduğun kısım ve gezdiğin diğer kısımlar.
- Gezilmemiş kısım seçilemiyor.
- Kampta "Kamp" yazıyor, harita yok.

**Test:**
- Parçaya giren oyuncu bayrağı kuruyor.
- Yeni oyunda harita kapalı.
- Kayıt yüklenince açık parçalar korunuyor.
- Harita gezilen parçaları açık, gezilmeyenleri kapalı çiziyor
  (`MapTab.piece_states()`).

### 7. Kısa kısımlar (`tools/gen_sections.py`, `tools/gen_enemies.py`)

- **Hedefler:** `TARGET_MID = 6.0`, `TARGET_BOSS = 4.0`. Tahmin formülü ve
  ölçüm katsayısı (`MEASURED_SCALE`) aynı. Ara tapınaklar yine sürenin
  %50'sinde ve %85'inde.
- **Ödüller:** Kısımlar kısalınca düşman sayısı azalıyor. Bölgelerin ruh ve
  altın gelir hedefleri aynı kalıyor; `gen_enemies.py` düşman başına ödülü
  yeni sayılarla yeniden hesaplıyor (`rescale_rewards`, mevcut kural).
  Bir bölgenin geliri ve oyuncunun gücü bölge sonunda yine aynı.
- **Testler:**
  - rpg_test'teki kısım süresi bantları: ara 5–8, boss 3–6 dakika.
  - Gelir, denge ve "en az N düşman" sınırları yeni sayılara göre
    gözden geçiriliyor. Değişen her sınır gerekçesiyle Ruling'e yazılıyor.

### 8. Kilitli arenalar ve kısım çıkışı

**Arena parçası (`kilitli_arena`, `tools/gen_sections.py`):**
- Ana yolda düz, geniş bir alan. Her kısımda 2 tane, kısmın tahmini
  süresinin yaklaşık %35'inde ve %70'inde. Tapınakların yerleriyle (%50,
  %85) çakışmıyor.
- **Giriş:** Oyuncu alanın ortasına girince iki yanda kamera tavanına kadar
  uzanan duvarlar kapanıyor.
- **Düşmanlar:** İçeride 3–5 düşman, bölgenin karışımı, bir menzilli dahil.
  Hepsi ölünce duvarlar açılıyor.
- **Kalıcılık:** Arena bir kez temizlenince Defter'e
  `arena/<kısım>/<n>` bayrağı yazılıyor (anında). O arena bir daha
  kapanmıyor; dinlenince ya da ölünce düşmanları geri gelse de duvarları
  açık.
- **Ölüm:** Arenada ölmek arenayı sıfırlıyor; bayrak yoksa bir sonraki
  girişte yine kapanıyor.

**Kısım çıkışı (doğu portalı):**
- Kısmın bütün arenaları temizlenmiş değilse portal kapalı. Üstünde
  "Arenalar: 1/2" yazıyor.
- Hepsi temizlenince portal açılıyor ve kısmın açıldığı Defter'e yazılıyor
  (`portal/<kısım>`). Bu portal bir daha hiç kapanmıyor.
- Batı portalları (geri dönüş) her zaman açık.
- Boss çıkışının bugünkü bölüm şartı da duruyor.

**Eski kayıtlar:** Oyuncunun kontrol noktası hangi kısımdaysa, ondan önceki
kısımların portalları ve arenaları açık sayılıyor. Tapınak dizinindeki
sıraya göre karar veriliyor. İlerlemiş bir oyuncu geri dönüp tekrar arena
temizlemek zorunda kalmıyor.

**Geliştirici konsolu:** `go` komutu kilitleri atlamaya devam ediyor
(geliştirme aracı).

**Test:**
- Arenaya giren oyuncu kapanan duvarlarla içeride kalıyor.
- İçerideki düşmanlar ölünce duvarlar açılıyor ve bayrak yazılıyor.
- Bayrak varken arena bir daha kapanmıyor.
- Portal, arenalar temizlenene kadar kapalı ve sayıyı gösteriyor.
  Temizlenince açılıyor; dinlenmeden ve yeniden yüklemeden sonra da açık
  kalıyor.
- Eski kayıtta önceki kısımların portalları açık.
- Her kısımda 2 arena var; arenalar tapınaklarla ve tuzaklarla
  çakışmıyor.

### 9. Küçük işler

- **Kukla:** `dummy.tscn` gövde katmanı 0. Oyuncu içinden geçiyor; vuruş
  alanı (hurtbox) ve dünya ile çarpışma aynı.
- **Sahne geçişi kuyruğu:** `SceneFader.change_scene` meşgulken son isteği
  saklıyor, karartma bitince onu çalıştırıyor.
- **Uzak düşmanlar:** Her kısımda bir `EnemyCuller`. 0,25 sn'de bir,
  oyuncuya yatayda 2200 pikselden uzak düşmanların `process_mode`'unu
  `DISABLED` yapıyor, yaklaşınca geri açıyor.
  - Boss'lar hep açık.
  - Düşman kodu değişmiyor.

## Kısıtlar

- Önce test, sonra kod; her görev ayrı commit; commit mesajları İngilizce.
- Durum makinesine ve savaş koduna dokunulmuyor.
  - Düşme düzeltmesi `player.gd`'nin güvenli konum satırlarında.
  - Kukla değişikliği sahne ayarı.
- Mevcut kimlikler korunuyor. Sahneler üreticiyle yeniden üretiliyor.
- Yazı tipinde olmayan karakter yok; yazı tipi testi yeni menüleri de
  kapsıyor.
- Sonunda yeni APK ve web sürümü.

## Benim kararlarım (düzeltilebilir)

- Oyun başlığı, menünün ilk açılışında seçili başlık.
- Kalite seçenekleri: kare hızı ve VSync. 2D oyunda başka anlamlı bir
  kalite düğmesi yok.
- Menü yazı boyutu telefonda varsayılan olarak Büyük.
- Sapak ödülleri eşya, para değil.
- Kısım başına 2–4 sapak (kısa kısımlarda çoğunlukla 2–3).
- Uzak düşmanları uyutma mesafesi 2200 piksel. Arena düşmanları ve
  boss'lar hiç uyutulmuyor.
- Arenaların yeri (%35 ve %70), sayısı (2) ve içindeki düşman sayısı
  (3–5).
- Arena temizlenince kalıcı olarak açık kalıyor. Bu, portalın bir daha
  kapanmaması isteğinin doğal sonucu: arena tekrar kapanırsa portala giden
  yol da kapanırdı.
- Telefonda konsol, kampta da menüdeki oyun başlığına 5 dokunuşla açılıyor.
