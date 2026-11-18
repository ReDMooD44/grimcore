# Arayüz sahneleri: HUD, Tapınak menüsü, Dükkân menüsü — tasarım

Tarih: 2026-11-18 · Dal: `feat/arayuz-sahneleri` (`feat/oyun-hissi` üstüne)

## Amaç ve neden

Oyunun üç arayüz parçası ayrı, modüler Godot sahnelerine (.tscn) taşınıyor.
Bu parçalar oyunla yalnızca sinyallerle haberleşiyor:

1. **HUD:**
   - Sol üstte can barı (TextureProgressBar), altında iksirler.
   - Sağ üstte ruh ve altın sayaçları, altlarında kısım zamanlayıcısı.
   - Değerler `_process` ile her karede okunmuyor. Veri değişince gelen
     sinyalle güncelleniyor.
2. **Tapınak menüsü:**
   - Tapınakta E ile açılıyor.
   - İçinde "Dinlen" düğmesi var.
   - Ruh harcanarak stat yükseltiliyor. Ruh yetmiyorsa düğme kapalı
     (disabled).
3. **Dükkân menüsü:**
   - Tapınağın yanındaki tüccar tezgâhında E ile açılıyor.
   - Altınla kılıç ve yüzük satın alınıyor.
   - Alınan eşya, yuvası boşsa hemen kuşanılıyor. Stat'lar tavanlarını
     aşmadan uygulanıyor.

Neden: Arayüz bugün kendini çizen tek bir HUD'dan ve sekmeli tek bir
envanter menüsünden oluşuyor. Dükkân ve yükseltme bu menünün sekmeleri.
Ayrı sahneler, 2. aşamada (grafik ve çizim) her parçanın görselini
diğerlerine dokunmadan değiştirmeyi mümkün kılıyor. Ayrıca her parça tek
başına test edilebiliyor.

## Kullanıcının verdiği kararlar

- Karakterin durum makinesine (`scripts/player/states/*`, `player.gd`)
  ve savaş mekaniklerine (`scripts/combat/*`, düşman durumları) **dokunulmaz**.
- Her bileşen ayrı bir sahne.
- **Etkileşim:**
  - Tapınakta E, Tapınak menüsünü açar. Menüde "Dinlen" düğmesi ve
    yükseltmeler var.
  - Tapınağın yanında ayrı bir tüccar tezgâhı var; orada E, Dükkân
    menüsünü açar.
  - Envanterdeki Dükkân ve Tapınak sekmeleri kalkar. Envanter (I) yalnızca
    kuşanma ve stat'lar için kalır.
- **Satın alma:**
  - Eşyanın yuvası boşsa hemen kuşanılır.
  - Yuva doluysa eşya çantaya girer.
  - Elde olan eşya hiçbir zaman sormadan çıkarılmaz.
- **Bağlantı yolu:** olay kanalı. `UiEvents` autoload'u yalnızca sinyal
  taşır. Dünya nesneleri sinyal yayar, menüler dinler.

## Hedefler

- Üç sahne: `scenes/ui/hud.tscn`, `scenes/ui/shrine_menu.tscn`,
  `scenes/ui/shop_menu.tscn`.
  - Yerleşim .tscn içinde duruyor, kodla kurulmuyor.
  - Tekrar eden satırlar kendi küçük sahnelerinden çoğaltılıyor:
    `upgrade_row.tscn`, `shop_row.tscn`.
- Menüler veriyi yalnızca `GameState`'in mevcut okuma fonksiyonlarından
  alıyor: `souls()`, `gold()`, `upgrade_cost()`, `can_upgrade()`,
  `ITEM_CATALOG` vb.
- Menüler değişiklik isteğini `GameState`'in mevcut işlem
  fonksiyonlarıyla yapıyor: `upgrade_stat()`, `buy_item()`, `sell_item()`.
- Menüler `GameState` sinyalleriyle yenileniyor: `souls_changed`,
  `gold_changed`, `stats_changed`, `inventory_changed`.
- Mobilde çalışıyor:
  - Düğmeler en az 64 px yüksek.
  - Dokunuşla seçiliyor.
  - Android'in geri tuşu açık menüyü kapatıyor.

## Hedef olmayanlar

- Yeni çizim yok. Dokular .tscn içindeki `GradientTexture2D` ve basit
  şekillerle geliyor; 2. aşamada gerçek çizimle değişecek.
- Ekonomi değişmiyor: fiyatlar, yükseltme maliyetleri, stat tavanları ve
  dükkân stokları aynı kalıyor.
- Ayarlar menüsü yok. Pause menüsü olduğu gibi kalıyor; yalnızca açık
  menüyü tanıması genelleşiyor.
- Envanterin kuşanma ve kâğıt bebek kısmı yeniden yazılmıyor. Yalnızca
  sekmeler ve "Sat" düğmesi çıkıyor.

## Başarısızlık sayılacaklar (çalışsa bile)

- Menü açıkken pause menüsü ya da envanter de açılıp iki menü üst üste
  biniyor.
- Oyun durmuş halde kilitli kalıyor.
- Portal geçişinde, ölümde ya da dinlenme yüklemesinde menü açılıyor.
- Bir dokunuşla iki kez satın alınıyor, ya da altın/ruh eksiye düşüyor.
- Yükseltme ya da satın alma sonrası düğmeler eski durumda kalıyor
  (yetmeyen ruha rağmen açık).
- HUD'un can barının izi ve sayaçların sayma animasyonu kayboluyor.
  Bunları kullanıcı önceki turda istedi.

## Kısıtlar

- Godot 4.7.2, GL Compatibility, GDScript.
- Testler `test.ps1` içindeki dört pakette.
  - Her görevde önce test, sonra kod yazılıyor.
  - Her başarılı görevden sonra ayrı bir commit atılıyor.
  - Commit mesajları İngilizce.
- Bölüm sahneleri üreticilerle yazılıyor (`tools/scene_kit.py`,
  `gen_map.py`, `gen_sections.py`). Elle düzenlenmiyor, yeniden üretiliyor.
- APK her tur sonunda `export_apk.cmd` ile yeniden çıkarılıyor.

## Yaklaşımlar

1. **Olay kanalı (seçildi):**
   - `UiEvents` autoload'unda yalnızca sinyaller var.
   - Tapınak ve tezgâh istek yayar, menüler dinler.
   - Dünya ile arayüz birbirini tanımıyor. Her menü tek başına test
     edilebiliyor.
   - Bedeli: dördüncü bir autoload.
2. **Nesne sinyali ve bağlayıcı:**
   - Tapınak kendi sinyalini yayar. Her sahnenin arayüz kökü açılışta
     nesneleri tarayıp menülere bağlar.
   - Autoload gerekmiyor. Ama sonradan doğan nesneler unutulabiliyor ve
     her sahnede bu bağlama adımı gerekiyor.
3. **Doğrudan açma:**
   - Tapınak menü sahnesini kendisi yükler.
   - En kısa yol, ama dünya arayüzü tanıyor. "Sinyallerle haberleşsin"
     isteğine aykırı olduğu için elendi.

## Tasarım

### UiEvents (autoload, `scripts/ui/ui_events.gd`)

Durumu yok, yalnızca sinyalleri var:

```
signal shrine_menu_requested(shrine_id: StringName, scene_path: String)
signal shop_requested(shrine_id: StringName, stock: Array[StringName])
signal section_time_changed(seconds: int)   # SectionClock yayar, saniyede bir
signal section_clock_stopped                 # SectionClock ağaçtan çıkınca
```

- `project.godot` içinde GameState ve SceneFader'dan sonra kaydediliyor.
- Zamanlayıcı sinyalleri `SectionClock` (`scripts/levels/section_clock.gd`)
  içinden yayılıyor. Saat süreyi yine kendi `_process`'inde topluyor ama
  HUD artık saati aramıyor, yalnızca sinyali dinliyor.

### MenuPanel (`scripts/ui/menu_panel.gd`, class_name MenuPanel)

İki menünün ortak tabanı. `CanvasLayer`, `process_mode = ALWAYS`.

**Fonksiyonlar:**
- `is_open() -> bool`
- `open()`
- `close()`
- `signal opened`
- `signal closed`

**`open()` davranışı:**
- Şu durumlarda açılmaz:
  - `get_tree().paused` doğruysa (başka bir menü ya da pause açık);
  - `GameState.is_traveling()` doğruysa;
  - `SceneFader.is_busy()` doğruysa.
- Açılınca ağacı durdurur ve ilk etkin düğmeye odak verir.

**Kapatma:**
- Esc (`pause` eylemi) açık menüyü kapatır ve olayı yutar, böylece pause
  menüsü açılmaz.
- Android'in geri tuşu da açık menüyü kapatır.
- "Kapat" düğmesi de kapatır.

**Grup:** `modal_menu`. Pause menüsünün `_notification`'ı bugün
`inventory_menu` grubuna bakıyor. Artık `modal_menu` grubunda açık bir
menü arıyor ve onu kapatıyor. InventoryMenu de bu gruba katılıyor.

### HUD (`scenes/ui/hud.tscn` + `scripts/ui/hud.gd` yeniden)

Sahne ağacı:

```
Hud (Control, tam ekran, mouse_filter=IGNORE, process_mode=ALWAYS)
├─ TopLeft (VBoxContainer, sol üst, 24 px kenar)
│  ├─ Bar (Control 300×24)
│  │  ├─ TrailBar   (TextureProgressBar, koyu kırmızı iz)
│  │  ├─ HealthBar  (TextureProgressBar, kırmızı dolgu)
│  │  └─ HealthText (Label "75 / 100")
│  └─ Potions (HBoxContainer; şişe başına TextureRect, dolu/boş dokusu)
├─ TopRight (VBoxContainer, sağ üst, 24 px kenar)
│  ├─ Counters (HBoxContainer: SoulIcon, SoulLabel, GoldIcon, GoldLabel)
│  └─ TimerLabel (sağa yaslı; kısım saati yokken gizli)
└─ EventLabel (alt orta, 3 sn görünür, sonra solar)
```

- **Dokular:** `GradientTexture2D` alt kaynakları .tscn içinde (arka,
  iz, dolgu). Şişe ve simgeler küçük `GradientTexture2D`'ler.
- **Güncelleme sinyallerle oluyor:**
  - `GameState.health_changed`
  - `gold_changed`
  - `souls_changed`
  - `potions_changed`
  - `stats_changed` (maks. can ya da iksir sayısı değişince barın
    `max_value`'su ve şişe sayısı)
  - `event_logged`
  - `UiEvents.section_time_changed`
  - `UiEvents.section_clock_stopped`
- **Canlılık, `_process` yerine Tween'le:**
  - **Can düşünce:** HealthBar hemen düşer. TrailBar 0.4 sn bekleyip
    saniyede 90 can hızla yetişir.
  - **İyileşince:** HealthBar 0.3 sn yeşilimsi parlar (`tint_progress`).
  - **Altın ve ruh:** sayaç 0.5 sn içinde sayarak hedefe gider (ease-out
    kübik). Simge kısa bir zıplama yapar (`scale` tween).
  - **Olay satırı:** 2.5 sn görünür, 0.5 sn içinde solar.
  - HUD `process_mode = ALWAYS` olduğu için tween'ler oyun dururken de
    çalışır. Tapınak menüsünde yükseltme yapınca ruh sayacının azaldığı
    görülür.
- **Test API'si korunur:** `shown_health()`, `trail_health()`,
  `shown_gold()`, `shown_souls()`, `timer_text()`, `event_text()`,
  `visible_texts()`, `occupied_rects()`. `occupied_rects` artık
  TopLeft ve TopRight düğümlerinin gerçek dikdörtgenlerini döndürür.
- `hud.gd` içinde `_process` ve `_draw` kalmaz.

### Tapınak menüsü (`scenes/ui/shrine_menu.tscn`, `scripts/ui/shrine_menu.gd`, extends MenuPanel)

Açılış: `UiEvents.shrine_menu_requested(shrine_id, scene_path)` gelir,
menü `open()` olur.

Yerleşim:

```
┌──────────────── TAPINAK · Mahzen Eşiği ────────────────┐
│                                           ◈ 240 ruh    │
│ [  Dinlen  ]   can dolar, düşmanlar geri döner         │
│                                                        │
│ Maksimum can    Sv 3/12   130 → 140     [Yükselt 80 ◈] │
│ Hasar           Sv 1/10   ×1.10 → 1.20  [Yükselt 60 ◈] │
│ Kritik şansı    Sv 0/8    %5 → %8       [Yükselt 50 ◈] │
│ İksir sayısı    Sv 2/3    3 → 4         [Yükselt 300 ◈]│
│ İksir gücü      Sv 5/5    %55           [ En üst ]     │
│                                             [ Kapat ]  │
└────────────────────────────────────────────────────────┘
```

- **Satırlar:** Her satır bir `upgrade_row.tscn` örneği:
  - Label'lar: ad, seviye, şimdi → sonra.
  - Bir Button: `Yükselt N ◈`.
  - `GameState.STAT_TABLE` içindeki bütün `upgradable` stat'lar listelenir
    (bugün beş tane). Sıra tablodaki gibi; maksimum can ve hasar en üstte.
- **Düğme durumu:**
  - `disabled = not GameState.can_upgrade(stat)`.
  - Ruh yetmiyorsa düğme kapalı ve soluk görünür.
  - Tavandaysa düğmede "En üst" yazar ve düğme kapalı kalır.
- **Tıklama:** `GameState.upgrade_stat(stat)` çağrılır. Satırlar
  `souls_changed` ve `stats_changed` gelince yenilenir. Düğme kendi
  durumunu elle değiştirmez, her şey sinyalden gelir.
- **Dinlen:** önce menüyü kapatır (ağaç devam eder), sonra
  `GameState.rest_at(shrine_id, scene_path)` çağrılır. Bugünkü E davranışı
  böylece bir düğme arkasına geçiyor.
  - Menü açılınca odak "Dinlen" düğmesinde olur. Klavyede E, sonra
    Enter/Space ile eskisi gibi hızlı dinlenilir.
- **Tapınak tarafı (`scripts/world/shrine.gd`):**
  - `interact()` artık `UiEvents.shrine_menu_requested.emit(shrine_id,
    _room_path())` yapıyor.
  - Bilgi metni: `[E] Tapınak`.
  - `enter_shrine` / `exit_shrine` aynı kalıyor.

### Dükkân menüsü (`scenes/ui/shop_menu.tscn`, `scripts/ui/shop_menu.gd`, extends MenuPanel)

**Tezgâh (`scenes/world/shop_counter.tscn`, `scripts/world/shop_counter.gd`, extends Interactable):**
- `shrine.tscn`'nin çocuğu, tapınağın 120 px sağında. Böylece 13
  tapınağın (kamp dahil) her birinin tezgâhı kendiliğinden oluyor;
  üreticilerde ayrı yerleştirme gerekmiyor.
- Stok, üst tapınağın `shop_stock`'undan okunuyor. Stok boşsa tezgâh
  görünmez ve etkileşime girmez.
- `interact()` → `UiEvents.shop_requested.emit(shrine_id, stock)`.
- Bilgi metni: `[E] Dükkân`.
- Görseli basit Polygon2D'lerden: tezgâh tahtası ve bir çadır.

**Dükkânda bulunma (`GameState`, durum makinesi değil):**
- Yeni fonksiyonlar: `enter_shop(id)`, `exit_shop(id)`, `is_at_shop()`.
- Tezgâh alanına girip çıkınca çağrılıyor.
- `buy_item` ve `sell_item`/`can_sell` artık `is_at_shrine()` yerine
  `is_at_shop()` istiyor.
- Yükseltme `is_at_shrine()` istemeye devam ediyor.

**Satın alma sonrası kuşanma:**
- `GameState.buy_item` başarılı olunca `equip_if_free(item_id)` çağırıyor.
  Para, envanter ve kuşanma aynı yazmaya giriyor.
- Olay satırı: kuşanıldıysa "X alındı ve kuşanıldı", değilse "X alındı
  (çantada)".
- Stat'lar mevcut `PlayerStats` hesabından, tavanla (`cap`) kırpılarak
  uygulanıyor. Burada yeni sınır kodu yok, mevcut kırpma test ediliyor.

Yerleşim:

```
┌──────────────────── DÜKKÂN ─────────────────── ● 512 altın ┐
│ [ Satın al ] [ Sat ]                                        │
│ ┌───────────────────────────────┐ ┌───────────────────────┐ │
│ │ Kılıç  Paslı Kılıç   120 ● [Al]│ │ Paslı Kılıç (sıradan)│ │
│ │ Yüzük  Kan Yüzüğü    300 ● [Al]│ │ Hasar +10%           │ │
│ │ Yüzük  Keskinlik T.  450 ● [Al]│ │ Kuşanılınca: Kılıç   │ │
│ └───────────────────────────────┘ │ yuvası boş → takılır │ │
│                                    └───────────────────────┘ │
│                                                  [ Kapat ] │
└─────────────────────────────────────────────────────────────┘
```

- **Satırlar:** Her satır bir `shop_row.tscn` örneği:
  - Nadirlik renginde ad, yuva, fiyat, "sende N".
  - `Al` düğmesi: `disabled = GameState.gold() < price`.
- **Ayrıntı paneli:** Seçili eşyanın stat değişiklikleri ve yuva durumu
  ("boş → takılır" ya da "dolu → çantaya").
- **"Sat" sekmesi:**
  - Çantadaki, kuşanılmamış kopyası olan eşyalar listelenir.
  - Her birinde `Sat N ●` düğmesi var: `disabled = not can_sell(id)`.
  - Satış bugün envanterdeydi; dükkân sekmesi kalkınca buraya taşınıyor.
- **Yenileme:** `gold_changed` ve `inventory_changed` gelince.
- **Çift tıklama koruması:** Satın alınca düğme sinyalle yeniden
  hesaplanır. Altın yetmiyorsa aynı karede ikinci dokunuş zaten
  `buy_item` içinde reddedilir.

### Envanter (`scripts/ui/inventory_menu.gd`)

- Dükkân ve Tapınak sekmeleri, ilgili `_fill_*` fonksiyonları ve "Sat"
  düğmesi çıkıyor.
- Sekme düğmeleri tek sekmede gizleniyor.
- `modal_menu` grubuna katılıyor.
- `open()` başka bir modal menü açıkken açılmıyor.

### Sahnelere yerleştirme (`tools/scene_kit.py`)

- `ui()` artık şunları ekliyor:
  - `Hud` → `scenes/ui/hud.tscn` örneği, `UI` CanvasLayer'ının altında;
  - `ShrineMenu`;
  - `ShopMenu`;
  - `InventoryMenu`;
  - `PauseMenu`;
  - `TouchControls`.
- Kamp ve 12 kısım sahnesi yeniden üretiliyor (`gen_map.py`,
  `gen_sections.py`). Sonra `gen_enemies.py` çalışmıyor; ekonomi değişmedi.

## Test edilecekler (her görevde önce test)

- **UiEvents:**
  - Tapınakta etkileşim `shrine_menu_requested` yayıyor.
  - Tezgâhta etkileşim `shop_requested` yayıyor.
  - Boş stoklu tezgâh görünmüyor ve yaymıyor.
- **HUD:**
  - Can düşünce bar hemen düşüyor, iz geride kalıp yetişiyor.
  - Sayaçlar sayarak gidiyor.
  - Zamanlayıcı saat sinyaliyle doluyor; saat yokken gizli.
  - `_process` ve `_draw` yok (betikte `has_method` ile kontrol).
  - Oyun dururken sayaç yine hedefe varıyor.
  - Dokunmatik düğmelerle çakışmıyor.
  - Bar TextureProgressBar ve dokusu var.
- **Tapınak menüsü:**
  - İstekle açılıyor, oyunu durduruyor, Esc ile kapanıyor ve pause'u
    açmıyor.
  - Beş yükseltme satırı var.
  - Ruh yetmeyince düğme kapalı. Yetince açık; tıklayınca ruh düşüyor,
    seviye artıyor ve düğmeler yenileniyor.
  - Tavanda "En üst" yazıyor ve kapalı.
  - Dinlen düğmesi kontrol noktasını yazıyor ve oyunu devam ettiriyor.
  - Geçiş ya da karartma sırasında açılmıyor.
- **Dükkân menüsü:**
  - Stokla açılıyor.
  - Altın yetmeyince `Al` kapalı.
  - Boş yuvada alınan eşya kuşanılıyor ve stat artıyor.
  - Dolu yuvada çantaya giriyor; eldeki eşya değişmiyor.
  - Tavanı aşan eşya stat'ı tavanda tutuyor.
  - Sat sekmesi fazla kopyayı satıyor, kuşanılanı satmıyor.
  - Tezgâhtan çıkınca alım reddediliyor.
- **Envanter:**
  - Tapınakta da yalnızca "Envanter" sekmesi var.
  - Tapınak menüsü açıkken I envanteri açmıyor.
  - Android geri tuşu önce açık menüyü kapatıyor.
- **Sahneler:**
  - Kamp ve her kısımda üç sahne örneği var.
  - Her tapınağın tezgâhı tuzak ve portal alanına girmiyor.
- **Görüntü:** Üç ekranın `--write-movie` ile birer görüntüsü alınıp
  bakılıyor.

## Builder'a bırakılanlar (benim kararlarım, düzeltilebilir)

- **Dokular:** Renkler bugünkü HUD sabitlerinden (`BAR_FILL`, `GOLD_COLOR`
  vb.).
- **Tezgâhın yeri:** 120 px sağ. Bir kısımda bu, bir tuzağa ya da
  basamağa denk gelirse üreticideki tapınak düzlüğü genişletilir.
- **Satış:** Dükkân sekmesi kalktığı için satış Dükkân menüsüne taşındı.
- **Yükseltme listesi:** Beş yükseltilebilir stat'ın beşi de menüde.
  Maksimum can ve hasar en üstte.
- **Dinlen düğmesi:** Menü açılınca odak "Dinlen"de. E, sonra Enter ile
  eski hızda dinlenilir.
- **Eski testler:** Alım artık boş yuvaya kuşandırdığı için "al, sonra
  fazlasını sat" diyen eski rpg testleri ya iki kopya alacak ya da önce
  yuvayı dolduracak. Testin anlamı değişmeden kurulumu güncellenir.
