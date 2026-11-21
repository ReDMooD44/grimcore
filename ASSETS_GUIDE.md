# Asset rehberi

Oyundaki her görsel ve ses şu an yer tutucu: renkli çokgenler
(`Polygon2D`), kodla üretilen dokular ve kodla üretilen sesler. Bu rehber
hepsinin eksiksiz listesi; her madde için dosyanın nereye konacağını, önerilen
boyutu ve oyuna nasıl takılacağını söylüyor.

## Durum

**Takıldı** (lisanslar ve kaynaklar [CREDITS.md](CREDITS.md)'de): oyuncu,
12 düşman ve 3 boss, düşman ve oyuncu mermileri (Kemik Okçu'nun kemik oku
dahil), tapınak, sandık, portal, dükkân tezgâhı (tüccar), kamp kuklaları,
diken, ezici, sarkaç, ateş heykeli, ok atar gövdesi, zehirli su
(gölgelendirici), zemin/duvar/platform taşı, üç bölgenin ve kampın uzak,
orta ve sis arka planı, vuruş kıvılcımı, 32 eşya ikonu, HUD ve dokunmatik
tuş ikonları, menü teması (düğme ve panel), yazı tipleri, 23 ses ve 5
müzik. Takma yolları:

- karakter, düşman, mermi, sandık, portal, tapınak: `scripts/visual/skin_catalog.gd`
- tuzaklar, tezgâh, kukla, zehirli su, oyuncu mermileri: `scripts/visual/trap_skins.gd`
- eşya ikonları: `art/items/<eşya>.png` (dosyayı koymak yeterli)
- dokunmatik tuşlar: `art/ui/touch_<eylem>.png`
- menü teması: `art/ui/theme/grimcore_theme.tres` (proje ayarı `gui/theme/custom`)
- zemin: `art/tiles/stone_fill.png`, `stone_top.png`; ton `data/looks/*.tres` `tile_tint`
- arka plan: `art/parallax/<bölge>_far.png`, `_mid.png`, `_fog.png`
- vuruş kıvılcımı: `art/fx/spark.png` (32x32 kareler yan yana)
- sesler: `audio/sfx/<ad>_N.ogg` (adlar `AudioManager.SOUNDS`)
- müzik: `audio/music/<parça>.ogg`
- ikinci turun hazırlanışı: `tools/prepare_extra_assets.py`

**Hâlâ yer tutucu:** düşen ve hareketli platformun kendine özel görseli
(taş dokusu alıyor).

İki tür madde var:

- **Hazır**: dosyayı yazılan yola koymak yeterli, kod onu kendisi buluyor
  ve yer tutucunun yerine kullanıyor. Sahne ya da kod değişmez.
- **Bağlantı gerekiyor**: kodda o görsel için bir yuva henüz yok. Dosyayı
  yine yazılan yola ve adla koy; bağlantıyı (birkaç satır) ayrıca yaparız.
  Adlar şimdiden sabit, böylece bağlantı mekanik bir iş olur.

## Genel kurallar

- **Piksel sanatı, 1x.** Proje doku süzgeci `Nearest` (bulanıklaşmaz).
  Kamera 1.1 yakınlaştırıyor; çizimi büyütmeden, 1x çiz.
- **Ölçü birimi:** oyuncu 24×40 piksellik bir gövde. Bütün boyutlar buna
  göre.
- **Orijin ayakta:** karakter, düşman, tapınak, sandık, portal, tezgâh gibi
  yere basan her şeyde (0, 0) ayakların ortası. Çizimde ayakları karenin
  alt kenarının ortasına koy.
- **Sağa bakan çiz:** kod sola dönerken `Visual` düğümünü yatayda
  çeviriyor (`scale.x = -1`).
- **Sprite sayfası:** her animasyon tek satır, kareler eşit boyda, kareler
  arasında boşluk yok. Dosya adı `<ad>.png`, satır başına bir animasyon ya da
  her animasyon ayrı dosya (`<ad>_<animasyon>.png`); ikisi de olur.
- **Biçim:** görsel PNG (RGBA), ses OGG (döngüsüz efektlerde WAV da olur).
- **Renk:** her bölgenin karanlık tonu (`data/looks/*.tres` içindeki
  `tint`) dünyayı karartıyor. Görselleri bu tonun altında okunur kalacak
  kadar kontrastlı yap; en karanlık yerler oyuncunun ışığında görünür.
- **Işık:** 2D ışıklar gölgesiz ve normal haritasız. Normal harita
  gerekmez.

---

## 1. Oyuncu — bağlantı gerekiyor

Şu an: `scenes/player/player.tscn` içinde `Visual/Body` (gövde), `Face`,
`SwordPivot/Blade` ve `Guard` çokgenleri. Animasyonlar
`resources/animations/player_anims.tres` içinde; zamanlamanın tamamı
(vuruşun açılıp kapanması, kombo penceresi, öne adım) bu animasyonlardaki
yöntem anahtarlarında.

- [ ] `res://art/characters/player.png` — kare **64×64**, gövde ~24×40,
  ayaklar alt ortada. Kılıç kareye dahil (savurmada 46 piksel öne uzanıyor,
  64 genişlik yetmezse kare **96×64**).

| Animasyon | Kare (öneri) | Döngü | Not |
|---|---|---|---|
| `idle` | 4–6 | evet | |
| `run` | 6–8 | evet | |
| `jump` | 2–3 | hayır | yükselirken |
| `double_jump` | 3–4 | hayır | havada ikinci zıplama (takla) |
| `fall` | 2 | evet | |
| `dash` | 3–4 | hayır | 0.10 sn sürüyor, kısa |
| `attack_1` | 4–6 | hayır | hafif yatay savuruş |
| `attack_2` | 4–6 | hayır | ters yönde savuruş |
| `attack_3` | 5–7 | hayır | ağır bitiriş, en geniş yay |
| `shoot` | 3–4 | hayır | yan el atışı (yay, arbalet, bıçak, bomba) |
| `drink` | 4–6 | hayır | iksir içme |
| `hurt` | 2 | hayır | şu an animasyonu yok, kod yalnızca savruluyor |
| `block` | 1–2 | evet | kalkan tutarken; şu an kalkan ayrı bir çokgen |
| `die` | 5–8 | hayır | şu an yok; ölünce ekran kararıyor |

**Takma yolu:** `Visual`'ın altına bir `AnimatedSprite2D` (adı `Sprite`)
ekle; `Body`, `Face`, `Blade`, `Guard` çokgenlerini `visible = false` yap
ama **silme ve adlarını değiştirme** (animasyonlar ve kod onlara yazıyor;
gizliyken zararsız). Her animasyona, aynı adla `Visual/Sprite:animation`
ve `:frame` izleri eklenir; mevcut yöntem anahtarları olduğu gibi kalır.
`Visual` düğümü kalmalı: sola dönme ve hasar parlaması onun üzerinden.

## 2. Düşmanlar — bağlantı gerekiyor

Şu an: bütün düşmanlar tek sahne (`scenes/enemies/enemy.tscn`), görünüşü
`Visual/Body` (gövde, rengi verideki `color`), `Eye` ve `Telegraph`
(saldırıdan önceki uyarı üçgeni). Boyu verideki `body_scale` ile
büyütülüyor. Kod `Visual/Body`'nin rengini uyarı anında açıyor, `Telegraph`'ı
gösterip gizliyor; bu iki düğüm kalmalı (gizlenebilir).

Her düşman için: `res://art/enemies/<kimlik>.png`. Kare boyu: normal
düşmanda **64×64**, bossta **128×128** (bossu 64'ten büyütme, piksel
bozulur; 128'de kendi boyunda çiz). Gövde, aşağıdaki boya yakın olsun:

| Kimlik | Ad | Bölge | Tür | Gövde (yaklaşık) |
|---|---|---|---|---|
| `z1_kemik_asker` | Kemik Asker | Mahzen | yakın | 30×50 |
| `z1_magara_sicani` | Mağara Sıçanı | Mahzen | yakın, hızlı | 21×35 |
| `z1_kemik_okcu` | Kemik Okçu | Mahzen | menzilli (ok) | 27×45 |
| `z1_mahzen_bekcisi` | Mahzen Bekçisi | Mahzen | **boss** | 54×90 |
| `z2_pasli_sovalye` | Paslı Şövalye | Batık Kale | yakın, zırhlı | 35×58 |
| `z2_batik_ruh` | Batık Ruh | Batık Kale | yakın | 29×48 |
| `z2_zipkinci` | Zıpkıncı | Batık Kale | menzilli (zıpkın) | 30×50 |
| `z2_bogulmus_kral` | Boğulmuş Kral | Batık Kale | **boss** | 60×100 |
| `z3_kul_muhafizi` | Kül Muhafızı | Kül Tapınağı | yakın, zırhlı | 38×63 |
| `z3_alev_cini` | Alev Cini | Kül Tapınağı | yakın, yakıcı | 27×45 |
| `z3_kul_buyucusu` | Kül Büyücüsü | Kül Tapınağı | menzilli (ateş topu) | 30×50 |
| `z3_kul_lordu` | Kül Lordu | Kül Tapınağı | **boss** | 66×110 |
| `training_dummy` | Eğitim Kuklası | kamp | kukla | 30×50 |
| `armored_dummy` | Zırhlı Kukla | kamp | kukla | 30×50 |

Animasyonlar (durum makinesindeki durumlara göre):

| Animasyon | Durum | Kare | Döngü | Not |
|---|---|---|---|---|
| `idle` | Idle | 4 | evet | |
| `walk` | Patrol, Chase, Keep | 6 | evet | kovalarken hızlı oynatılır |
| `windup` | Attack (uyarı) | 2–4 | hayır | vuruştan önceki hazırlık; okunur olmalı |
| `attack` | Attack (vuruş) | 3–5 | hayır | |
| `shoot` | Shoot | 3–5 | hayır | yalnızca menzilliler |
| `hurt` | (vurulunca) | 1–2 | hayır | kod şu an beyaz parlatıyor |
| `die` | Dead | 5–8 | hayır | sonra kod saydamlaştırıp siliyor |

Kuklalara yalnızca `idle` ve `hurt` yeter.

**Takma yolu:** `EnemyData`'ya bir `frames: SpriteFrames` alanı ya da
`res://art/enemies/<kimlik>.png` kuralı eklenecek; `Visual`'ın altındaki
`AnimatedSprite2D` durum değişiminde animasyonu seçecek. `Body`, `Eye`,
`Telegraph` gizlenir ama kalır.

## 3. Mermiler — bağlantı gerekiyor

| Dosya | Boyut | Şu an |
|---|---|---|
| [ ] `res://art/projectiles/ok.png` | 16×6 | Av Yayı, Fırtına Yayı, Zehirli Yay ve tuzak oku (`trap_arrow`) |
| [ ] `res://art/projectiles/arbalet_oku.png` | 20×6 | Ağır Arbalet (deliyor) |
| [ ] `res://art/projectiles/bicak.png` | 12×6 | Fırlatma Bıçakları |
| [ ] `res://art/projectiles/bomba.png` | 12×12 | Ateş Bombası |
| [ ] `res://art/projectiles/dusman_oku.png` | 24×6 | Kemik Okçu |
| [ ] `res://art/projectiles/zipkin.png` | 28×6 | Zıpkıncı |
| [ ] `res://art/projectiles/ates_topu.png` | 16×16, 4 kare döngü | Kül Büyücüsü |

Sağa bakan çiz; kod uçuş yönüne çeviriyor. Şu an mermiler
`scenes/combat/projectile.tscn` ve `enemy_projectile.gd` içinde çokgen.

## 4. Tuzaklar — bağlantı gerekiyor

Tuzakların görünüşü betiklerinde kodla kuruluyor (`scripts/traps/`).
Boyutlar sahnedeki dışa açık değerlerden, varsayılanlar:

| Dosya | Boyut | Animasyon | Şu an |
|---|---|---|---|
| [ ] `res://art/traps/dikenler.png` | 100×14 (yatay döşenir, 20×14 tekrarlanan parça) | — | `scenes/world/spikes.tscn` |
| [ ] `res://art/traps/ates_heykeli.png` | 32×48 | `idle`, `warn` (2 kare), `fire` | `fire_statue.gd` |
| [ ] `res://art/traps/alev.png` | 140×36, 4 kare döngü | — | heykelin alevi (`flame_length`) |
| [ ] `res://art/traps/ok_atar.png` | 28×24 | `idle`, `warn`, `shoot` | `arrow_launcher.gd` |
| [ ] `res://art/traps/ezici.png` | 90×40 (+ yukarı uzanan zincir, 8×64 döşenir) | — | `crusher.gd` |
| [ ] `res://art/traps/sarkac_bicagi.png` | bıçak 64×24, ip 4×170 döşenir, bağlantı 20×12 | — | `pendulum_blade.gd` |
| [ ] `res://art/traps/zehirli_su.png` | 64×16 yüzey döşemesi (4 kare dalga) + 64×64 gövde döşemesi | — | `poison_water.gd` (boyu 300×80'den başlıyor) |
| [ ] `res://art/traps/dusen_platform.png` | 120×20 | `idle`, `shake` (titreşim), `break` | `falling_platform.gd` |
| [ ] `res://art/traps/hareketli_platform.png` | 140×20 | — | `moving_platform.gd` |

## 5. Dünya nesneleri — bağlantı gerekiyor

| Dosya | Boyut | Animasyon | Şu an |
|---|---|---|---|
| [ ] `res://art/world/tapinak.png` | 96×96 (gövde 68×56, kristal üstte) | `idle` (kristal parıltısı, 4–6 kare) | `scenes/world/shrine.tscn` `Visual` |
| [ ] `res://art/world/sandik.png` | 48×40 | `closed`, `open` (3–4 kare, tek sefer) | `chest.tscn` `Closed` / açık hali |
| [ ] `res://art/world/portal.png` | 64×112 | `idle` (6–8 kare döngü), `locked` (kapalıyken sönük) | `portal.tscn` `Visual` + `Core` |
| [ ] `res://art/world/tezgah.png` | 72×72 | — | `shop_counter.tscn` `Visual` |
| [ ] `res://art/world/arena_duvari.png` | 40×64 dikey döşenen parça (duvar 1400 boyunda) | `close` (yükselme, 3–4 kare) | `arena_gate.gd`, kodla kuruluyor |

Tapınak ve portalın ışığı (Atmosphere) görsellerden bağımsız; yerinde
kalır.

## 6. Zemin, duvar ve platform döşemeleri — bağlantı gerekiyor

Şu an kısımlardaki zemin, duvar ve platformlar bölge rengindeki düz
çokgenler; üretici (`tools/gen_sections.py`, `tools/scene_kit.py`)
yazıyor. Renkler: Mahzen zemin (0.20, 0.21, 0.26), Batık Kale (0.14, 0.24,
0.26), Kül Tapınağı (0.27, 0.15, 0.12); platformlar biraz açık.

- [ ] `res://art/tiles/z1_tiles.png` — Unutulmuş Mahzen
- [ ] `res://art/tiles/z2_tiles.png` — Batık Kale
- [ ] `res://art/tiles/z3_tiles.png` — Kül Tapınağı
- [ ] `res://art/tiles/kamp_tiles.png` — kamp

Her biri **32×32** döşemelik bir sayfa: zemin üst kenarı (sol, orta, sağ),
zemin içi (2–3 çeşit), duvar yüzü (sol ve sağ kenar, iç), ince platform
(sol, orta, sağ; 32×20 kullanılan), tavan kenarı. Godot TileSet'in
"3x3 minimal" otomatik döşeme düzenine göre çizersen bağlantı kolaylaşır.

**Takma yolu:** üretici çokgen yerine `TileMapLayer` yazacak ve kısımlar
yeniden üretilecek. Çarpışma şekilleri değişmez.

## 7. Paralaks arka plan — HAZIR

Her bölge için üç katman. Dosyayı koymak yeterli: `ZoneLook.texture_for`
önce bu yola bakıyor, yoksa kodla ürettiğini kullanıyor.

| Dosya | Boyut (öneri) | Ekranda | Not |
|---|---|---|---|
| [ ] `res://art/parallax/z1_far.png` | 512×256 | 2 kat büyütülür | uzak siluet: dağ, yıkık kule |
| [ ] `res://art/parallax/z1_mid.png` | 512×256 | 1.6 kat | orta: sütun, kemer |
| [ ] `res://art/parallax/z1_fog.png` | 256×64 | 4 kat | yakın sis şeridi, yarı saydam |
| [ ] `z2_far.png`, `z2_mid.png`, `z2_fog.png` | aynı | | Batık Kale |
| [ ] `z3_far.png`, `z3_mid.png`, `z3_fog.png` | aynı | | Kül Tapınağı |
| [ ] `kamp_far.png`, `kamp_mid.png`, `kamp_fog.png` | aynı | | kamp |

- **Yatayda dikişsiz** olmalı (sol ve sağ kenar birleşiyor; katman tekrar
  ediyor).
- **Alt kenar dolu:** katmanın altı zeminin arkasında kalıyor; alt satır
  opak olsun, altındaki boşluğu kod aynı renkle dolduruyor.
- Gökyüzü saydam bırakılır (arka plan rengi görünür). Başka genişlik de
  olur; tekrar boyu dokunun genişliğinden hesaplanıyor.
- Katmanlar ışık almıyor ve karanlık tonla çarpılıyor: biraz açık çiz.
- Bir dosyayı bölgenin `data/looks/<bölge>.tres` dosyasındaki
  `far_texture` / `mid_texture` / `fog_texture` alanına da verebilirsin;
  verilmişse yol kuralının önüne geçer.

## 8. Işık ve ortam parçacıkları — hazır (isteğe bağlı)

- Işık dokusu kodla üretilen 128×128 yumuşak bir daire
  (`Atmosphere.light_texture`). Değiştirmek gerekmez; istersen
  `res://art/fx/isik.png` (128×128, beyaz, kenara doğru saydam) çizilip
  oraya bağlanır.
- Işık renkleri, ortam tonu ve havadaki parçacıkların rengi ve yönü
  `data/looks/*.tres` içinde; editörde değiştirilir.

## 9. Vuruş efektleri — bağlantı kolay

Parçacıklar dokusuz (her parçacık düz bir kare). Her efekt ayrı sahne;
sahnede `texture` alanına doku vermek yeterli, kod değişmez.

| Sahne | Doku (öneri) |
|---|---|
| [ ] `res://scenes/feel/hit_spark.tscn` | `res://art/fx/kivilcim.png` 8×8 |
| [ ] `res://scenes/feel/dust.tscn` | `res://art/fx/toz.png` 8×8 (yumuşak) |
| [ ] `res://scenes/feel/death_burst.tscn` | `res://art/fx/parca.png` 8×8 (kemik, kül parçası) |
| [ ] ortam parçacıkları (Atmosphere) | `res://art/fx/kul.png` 4×4 |

Hasar sayıları yazı tipini kullanıyor (bkz. 11).

## 10. Arayüz — bağlantı gerekiyor (HUD dokuları hazır sayılır)

**HUD** (`scenes/ui/hud.tscn`): altı doku şu an `GradientTexture2D`.
Editörde sahneyi açıp aynı alana PNG vermek yeterli (sahne bozulmaz):

| Dosya | Boyut | Alan |
|---|---|---|
| [ ] `res://art/ui/can_bari.png` | 300×24 | `HealthBar.texture_progress` |
| [ ] `res://art/ui/can_bari_iz.png` | 300×24 | `TrailBar.texture_progress` (düşen canın izi) |
| [ ] `res://art/ui/can_bari_zemin.png` | 300×24 | `texture_under` |
| [ ] `res://art/ui/iksir_dolu.png` | 18×24 | dolu iksir |
| [ ] `res://art/ui/iksir_bos.png` | 18×24 | boş iksir |
| [ ] `res://art/ui/ruh.png` | 20×20 | ruh sayacı ikonu |
| [ ] `res://art/ui/altin.png` | 20×20 | altın sayacı ikonu |

**Dokunmatik tuş ikonları** (`scripts/ui/touch_controls.gd`, şu an yazılı
daireler): 96×96, beyaz, saydam zeminli (kod saydamlık ve renk veriyor).

- [ ] `res://art/ui/tus_saldir.png` (Saldır; etkileşimde üstüne yazı geliyor)
- [ ] `res://art/ui/tus_zipla.png`
- [ ] `res://art/ui/tus_dash.png`
- [ ] `res://art/ui/tus_yan_el.png`
- [ ] `res://art/ui/tus_iksir.png`
- [ ] `res://art/ui/tus_menu.png` (88×88)
- [ ] `res://art/ui/tus_sol.png`, `tus_sag.png` (yön tuşları), `joystick_taban.png` 200×200, `joystick_top.png` 96×96

**Envanter yuvaları** (siluetin etrafında beş yuva): 64×64 çerçeve +
yuvanın türünü gösteren soluk ikon.

- [ ] `res://art/ui/yuva_silah.png`, `yuva_zirh.png`, `yuva_aksesuar.png`, `yuva_menzilli.png`, `yuva_kalkan.png`
- [ ] `res://art/ui/siluet.png` — envanterdeki karakter silueti, 160×240

**Eşya ikonları** — 32 eşya, her biri **32×32** (menüde 2 kat
gösterilir). Şu an eşyaların ikonu yok, adları ve nadirlik rengiyle
listeleniyor; bağlantı için `ItemData`'ya `icon` alanı ya da
`res://art/items/<kimlik>.png` kuralı eklenecek.

| Tür | Kimlikler |
|---|---|
| Silah | `demir_kilic`, `gumus_pala`, `kemikkiran`, `kor_kilici`, `ejder_disi`, `zehirli_hancer` |
| Menzilli | `av_yayi`, `firtina_yayi`, `zehirli_yay`, `agir_arbalet`, `firlatma_bicaklari`, `ates_bombasi` |
| Kalkan | `tahta_kalkan`, `demir_kalkan`, `kule_kalkani`, `bekcinin_kalkani` |
| Zırh | `deri_yelek`, `zincir_zirh`, `bataklik_pelerini`, `kor_zirhi`, `kul_lordunun_zirhi` |
| Aksesuar | `cevik_bilezik`, `delici_tilsim`, `keskinlik_tilsimi`, `kan_yuzugu`, `kor_yuzugu`, `ruzgar_yuzugu`, `vampir_yuzugu`, `ates_tasi_kolye`, `panzehir_muskasi`, `ruh_feneri`, `bogulmus_tac` |

(Tür, `data/items/<kimlik>.tres` içindeki `slot` alanından.)

**Menüler** (ana menü, oyun menüsü, Tapınak, Dükkân): Godot'nun
varsayılan teması.

- [ ] `res://art/ui/theme.tres` — düğme, panel, kaydırıcı, sekme
  görünüşü (9-dilim dokular: `panel.png` 48×48, `dugme.png` 48×24,
  `dugme_basili.png`, `dugme_kapali.png`); proje ayarında
  `gui/theme/custom` olarak verilince bütün menülere geçer.
- [ ] `res://art/ui/logo.png` — ana menü başlığı, 480×120.

## 11. Yazı tipi — bağlantı kolay

- [ ] `res://art/fonts/ana.ttf` (ya da `.otf`) — **Türkçe karakterleri**
  (ç ğ ı İ ö ş ü) içermeli. Projede menüler ve HUD tek yazı tipinden;
  `theme.tres`'te varsayılan yazı tipi yapılınca her yere geçer. Hasar
  sayıları için yalnızca rakamlar yeterli, kalın ve dış çizgili bir piksel
  yazı tipi önerilir.
- Not: testler arayüzdeki her karakterin yazı tipinde olduğunu kontrol
  ediyor; yeni yazı tipinde eksik karakter varsa test kalır.

## 12. Sesler — HAZIR

Dosyayı koymak yeterli: `AudioManager` önce bu yola bakıyor (`.ogg`, sonra
`.wav`), yoksa kodla ürettiği sesi çalıyor. Perde her çalışta 0.9–1.1
arasında değişiyor; sessizlikle başlamasın, kısa olsun.

| Dosya | Süre | Ne zaman |
|---|---|---|
| [ ] `res://audio/sfx/swing.ogg` | 0.1–0.2 sn | her kombo savuruşu |
| [ ] `res://audio/sfx/hit.ogg` | 0.1 sn | düşmana isabet |
| [ ] `res://audio/sfx/crit.ogg` | 0.15–0.25 sn | kritik isabet (daha parlak, çınlamalı) |
| [ ] `res://audio/sfx/hurt.ogg` | 0.2 sn | oyuncu hasar alınca |
| [ ] `res://audio/sfx/dash.ogg` | 0.15 sn | dash |
| [ ] `res://audio/sfx/jump.ogg` | 0.1 sn | zıplama |
| [ ] `res://audio/sfx/land.ogg` | 0.1 sn | yere iniş |
| [ ] `res://audio/sfx/death.ogg` | 0.3–0.5 sn | düşman ölümü |
| [ ] `res://audio/sfx/click.ogg` | 0.03–0.06 sn | menü düğmesi |

Henüz sesi olmayan, eklenmesi iyi olacak olanlar (bağlantı gerekiyor; ad
şimdiden): `block` (kalkanla karşılama), `perfect_block`, `shoot`
(yan el), `drink` (iksir), `chest_open`, `rest` (tapınakta dinlenme),
`portal`, `arena_close`, `arena_open`, `trap_fire`, `trap_arrow`,
`crusher`, `boss_roar`, `player_death`, `buy` (dükkân), `upgrade`
(tapınak).

**Müzik** (bağlantı gerekiyor): Music ses kanalı ve ayarlardaki Müzik
sürgüsü hazır, çalan bir şey yok. Döngülü OGG, bölge başına bir parça:
`res://audio/music/kamp.ogg`, `z1.ogg`, `z2.ogg`, `z3.ogg`, `boss.ogg`,
`menu.ogg`.

---

## Yerleştirme sırası (öneri)

1. Sesler ve paralaks (hazır; koyup oyna).
2. Yazı tipi ve tema (bütün menüler bir anda değişir).
3. Oyuncu (en çok görülen; animasyon adları sabit).
4. Mahzen düşmanları ve bossu, sonra öbür bölgeler.
5. Döşemeler (üretici değişikliği gerektiriyor, tek seferde üç bölge).
6. Tuzaklar, dünya nesneleri, mermiler, eşya ikonları.

Her adımdan sonra `test.cmd` çalıştır: testler görseli değil davranışı
ölçüyor, görsel değişiklikte hepsi geçmeli.
