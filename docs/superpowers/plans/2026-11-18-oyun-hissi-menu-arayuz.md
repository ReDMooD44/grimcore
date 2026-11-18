# Oyun hissi, düşman çeşidi, menüler ve arayüz: uygulama planı

> **Ajanlar için:** GEREKLİ ALT BECERİ: superpowers:executing-plans (kullanıcı
> bu oturumda, alt ajansız uygulamayı seçti). Adımlar `- [ ]` ile izleniyor.

**Amaç:** Tasarımdaki on bir maddeyi, ölçüme göre düzeltilmiş kısım
süresini, dokunmatik kontrolleri ve telefonda denenecek bir APK'yı uygulamak.

**Mimari:**
- Oyuncu hissi (bıçak, dash) ve düşman davranışı (devriye, menzilli) mevcut
  durum makinelerine yeni durumlar olarak ekleniyor.
- Pause, ana menü ve HUD yeni UI betikleri.
- Harita değişiklikleri tamamen `tools/gen_sections.py` içinde.

**Teknoloji:** Godot 4.7.2, GDScript, Python 3 üreticiler, `test.ps1`.

**Tasarım belgesi:**
`docs/superpowers/specs/2026-11-18-oyun-hissi-menu-arayuz-design.md`.

## Genel kısıtlar

- **Kayıt kuralları değişmiyor:**
  - Defter anında yazılır.
  - Kontrol noktası yalnızca tapınakta yazılır.
  - Ölüm %30 ruh cezalıdır.
- **Korunan kimlikler:**
  - Tapınaklar: `arena_start`, `mahzen_derinlik`, `batik_kale`,
    `batik_derinlik`, `kul_tapinagi`, `kul_derinlik`.
  - Sandıklar ve boss'lar: önceki planın tablosu.
- **Yeni tapınaklar:** `mahzen_esigi` 1-1, `mahzen_dehlizi` 1-2,
  `bekci_onu` 1-4, `batik_avlu` 2-2, `kral_onu` 2-4, `kul_koridoru` 3-2,
  `lord_onu` 3-4.
- **Dash:**
  - Hız 620 aynı kalıyor.
  - Kısa 0.10 sn, uzun 0.28 sn.
  - Bekleme 0.6 sn.
- **Devriye:** hız `move_speed × 0.4`, uçta 0.6–1.2 sn bekleme,
  `patrol_range` 120–260.
- **Menzilli düşmanlar:**

  | Bölge | Tür | Id |
  |---|---|---|
  | 1 | Kemik Okçu | `z1_kemik_okcu` |
  | 2 | Zıpkıncı | `z2_zipkinci` |
  | 3 | Kül Büyücüsü | `z3_kul_buyucusu` |

  - Mesafe 260–480 px.
  - Uyarı 0.6–0.8 sn.
  - Mermi en fazla 700 px gider.
  - Mermi kalkanla önden karşılanır.
  - Görüş ışınında duvar varsa atmaz.
- **Denge (menzilli):**
  - Girişte 1–3 komboda ölür.
  - Oyuncuyu 8–16 isabette öldürür.
  - Ödül, bölgenin sıradan ortalamasında.
- **Süre:**
  - `MEASURED_SCALE = 0.45`.
  - Hedef 10 (ara kısım) ve 7 (boss kısmı) dakika.
  - Test sınırları 9–16 ve 6–12 dakika.
  - Menzilli düşmana +3 sn yaklaşma.
- **Tekrar:**
  - 6 parçalık pencerede aynı parça yok.
  - Kısımların parça dizileri birbirinden farklı.
  - 5 yeni parça: `tirmanis`, `okcu_kulesi`, `devriye_koridoru`,
    `dikenli_kopru`, `karma_salon`.
- **HUD'da yalnızca:** can barı, iksir, altın, ruh, kısım saati ve 3 sn'lik
  olay satırı.
- **Yeni oyun** kayıt klasörünü `saves_yedek_<yyyy-MM-dd_HH-mm>`'e taşır.
- **Commit:** İngilizce, şu satırla bitiyor:
  `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`.
- **Python:** betikler dosyaya yazılıp çalıştırılıyor; uzun heredoc yok.

## İnceleme odağı

1. **Tamponlanmış dash.** Dash tuşu, oyuncu dash'e girmeden önce basılıp
   bırakıldıysa dash kısa olmalı. (Task 1: `tamponlanmış bas-bırak kısa
   dash`)
2. **Dar platformda devriye.** `patrol_range` platformdan genişse düşman
   kenarda dönmeli, düşmemeli. (Task 2: `devriye platformdan düşmüyor`)
3. **Duvarın arkasındaki okçu.** Arada duvar varsa okçu atmamalı. (Task 3:
   `araya duvar girince atmıyor`)
4. **Kayıtsızken yeni oyun.** Kayıt yokken "Yeni oyun" boş bir yedek klasörü
   oluşturmamalı ve hata vermemeli. (Task 4: `kayıt yokken yeni oyun yedek
   açmıyor`)
5. **Envanter açıkken Esc, ya da karartma sırasında Esc.** Pause
   açılmamalı. (Task 4)
6. **Telefonda iki parmak aynı anda.** Biri ok tuşunda, öbürü saldırıda
   olmalı. Çoklu dokunuş çalışmalı. `TouchScreenButton` buna izin veriyor;
   Task 8'de, iki düğmeye aynı anda basılı tutunca iki eylemin de basılı
   olduğu test ediliyor.

---

### Task 1: Bıçak engellenmez, kısa ve uzun dash

**Dosyalar:**
- Değiştir:
  - `scripts/traps/trap_damage.gd`: `var blockable := true`; `false` ise
    `packet.source = null`.
  - `scripts/traps/pendulum_blade.gd`: `_area.blockable = false`.
  - `scripts/player/player.gd`:
    - `@export var dash_short_duration := 0.10`
    - `@export var dash_long_duration := 0.28`
    - `dash_cooldown` 0.6 oluyor.
    - `dash_duration` kalkıyor.
  - `scripts/player/states/dash_state.gd`: kısa süreden sonra
    `input_queue.is_held(&"dash")` ise uzun süreye kadar devam; bırakılınca
    biter.
- Test: `tests/world_test.gd`.

**Arayüzler:** Üretir `TrapDamage.blockable`, `Player.dash_short_duration`,
`Player.dash_long_duration`.

- [ ] **Adım 1: Testler**
  - `kalkan sallanan bıçağı engellemiyor`:
    - Kalkan kalkık, bıçağa dönük.
    - Düşen can tam `damage`.
    - Durum `Hurt`.
  - `bas-bırak kısa dash`: 2 kare bas. Yer değiştirme 62 ± 12 px.
  - `basılı tut uzun dash`: 30 kare bas. Yer değiştirme 174 ± 20 px.
  - `uzun dash kısanın en az 2.5 katı`.
  - `tamponlanmış bas-bırak kısa dash`:
    - Saldırı sırasında dash'e 1 kare bas.
    - Dash başlarken tuş bırakılmış.
    - Yer değiştirme kısa dash'in sınırında.
- [ ] **Adım 2:** `.\test.ps1 -Only world_test` → bu testler KALDI.
- [ ] **Adım 3:** Uygula.
  - `smoke_test`'teki dash testlerinin beklenen değerleri yeni sürelere göre
    güncelleniyor: dash hızı ve bekleme.
- [ ] **Adım 4:** `.\test.ps1` → "Butun paketler gecti."
- [ ] **Adım 5:** Commit: `feat: unblockable pendulums, short and long dash`.

### Task 2: Devriye

**Dosyalar:**
- Oluştur: `scripts/enemies/states/enemy_patrol.gd`.
- Değiştir:
  - `scripts/enemies/enemy.gd`:
    - `@export var patrol_range := 0.0`
    - `var home_x` (`_ready`'de atanıyor)
  - `scripts/enemies/states/enemy_idle.gd`: `patrol_range > 0` ise
    `Patrol`'a geç.
  - `scripts/enemies/states/enemy_chase.gd`: oyuncu kaybolunca `Patrol`'a
    dön (patrol varsa).
  - `scenes/enemies/enemy.tscn`: yeni `Patrol` durum düğümü.
- Test: `tests/enemy_test.gd`, bölüm "Devriye".

**Arayüzler:** Üretir `Enemy.patrol_range: float`, `Enemy.home_x: float`,
durum adı `&"Patrol"`.

- [ ] **Adım 1: Testler**
  - `devriye düşmanı oyuncu yokken hareket ediyor`: 3 sn'de en az 60 px yol.
  - `devriye alanının dışına çıkmıyor`: 8 sn boyunca
    `|x - home_x| <= patrol_range + 5`.
  - `devriye hızı move_speed'in %40'ı`: en yüksek `|vx|`, ±%10.
  - `devriye platformdan düşmüyor`:
    - Platform 200 px, `patrol_range` 300.
    - 8 sn sonra hâlâ platformun üstünde.
  - `oyuncu görünce kovalıyor, sonra alanına dönüyor`:
    - Durum `Chase` oluyor.
    - Oyuncu uzaklaşınca 6 sn içinde alanın içinde.
- [ ] **Adım 2:** `.\test.ps1 -Only enemy_test` → KALDI.
- [ ] **Adım 3:** Uygula.
- [ ] **Adım 4:** `.\test.ps1` → geçti.
- [ ] **Adım 5:** Commit: `feat: patrolling enemies`.

### Task 3: Menzilli düşmanlar

**Dosyalar:**
- Oluştur:
  - `scripts/combat/enemy_projectile.gd`, `scenes/combat/enemy_projectile.tscn`.
    `TrapArrow`'dan genelleştiriliyor: hız, hasar, yanma, renk,
    `max_distance`.
  - `scripts/enemies/states/enemy_keep.gd`: mesafe koru.
  - `scripts/enemies/states/enemy_shoot.gd`: uyarı, sonra atış.
  - 3 düşman verisi `gen_enemies.py` tablosundan.
- Değiştir:
  - `scripts/combat/enemy_data.gd`: `@export_group("Menzilli")`; alanları
    `ranged`, `projectile_speed`, `preferred_min`, `preferred_max`,
    `projectile_color`, `projectile_burn`.
  - `scripts/enemies/enemy.gd`: `func has_line_of_sight() -> bool`. Dünya
    katmanına ışın atıyor.
  - `scripts/enemies/states/enemy_chase.gd`: menzilli düşman `Keep`'e geçer.
  - `scripts/traps/trap_arrow.gd`: `EnemyProjectile`'ı kullanacak şekilde
    sadeleşebilir. Kurucunun kararı.
  - `scripts/rpg/zone_profile.gd`: `@export var ranged_enemies: Array[EnemyData]`.
  - `tools/gen_enemies.py`: 3 tür, `ZONES` satırlarına menzilliler,
    `rescale_rewards` menzillileri de sayıyor.
- Test:
  - `tests/enemy_test.gd`, bölüm "Menzilli".
  - `tests/rpg_test.gd`: `_test_zones`'a menzilli denge ve büyüme.

**Arayüzler:**
- Üretir:
  - `EnemyProjectile`: `launch(dir: Vector2, data: EnemyData, damage: int)`.
    Kaynağı kendisi.
  - Durumlar `&"Keep"` ve `&"Shoot"`.
  - `ZoneProfile.ranged_enemies`.
  - `sections.json` düşman listelerinde menzilli id'ler. Task 7 yerleştirir.

- [ ] **Adım 1: Testler**
  - `menzilli düşman mesafe koruyor`: oyuncu 150 px'e gelince 2 sn içinde
    mesafe ≥ 240.
  - `uyarıdan sonra atıyor`: uyarı başladıktan en az 0.6 sn sonra mermi.
  - `mermi oyuncuya hasarı kadar vuruyor`.
  - `kalkan mermiyi önden karşılıyor`: hasar × (1 − blok).
  - `araya duvar girince atmıyor`: aradaki duvarla 4 sn'de mermi 0.
  - `Kül Büyücüsü'nün ateş topu yakıyor`.
  - `rpg_test`:
    - Her bölgede bir menzilli tür var.
    - Girişte 1–3 kombo.
    - Oyuncu 8–16 isabette ölüyor.
    - Ödülü bölge ortalamasının ±%30'unda.
    - Bölgeden bölgeye güçleniyor.
- [ ] **Adım 2:** `.\test.ps1` → bu testler KALDI.
- [ ] **Adım 3:** Uygula.
  - `python tools/gen_enemies.py .`
- [ ] **Adım 4:** `.\test.ps1` → geçti.
- [ ] **Adım 5:** Commit: `feat: ranged enemies, one kind per zone`.

### Task 4: Pause, ana menü, oyun içi kısım saati

**Dosyalar:**
- Oluştur:
  - `scripts/ui/pause_menu.gd` (CanvasLayer, `PROCESS_MODE_ALWAYS`).
  - `scripts/ui/main_menu.gd`, `scenes/ui/main_menu.tscn`.
- Değiştir:
  - `project.godot`:
    - `pause` eylemi (Esc).
    - `run/main_scene` → `scenes/ui/main_menu.tscn`.
  - `scripts/core/save_manager.gd`: `func backup_and_clear() -> String`.
    Klasörü taşır, yedek yolunu döner; kayıt yoksa `""` döner, klasör
    açmaz.
  - `scripts/levels/section_clock.gd`:
    - Süre `_process` `delta` toplamı.
    - Grup `section_clock`.
    - `func elapsed() -> float`.
  - `tools/scene_kit.py`: `ui()` PauseMenu düğümü ekliyor.
  - `scripts/ui/inventory_menu.gd`: açıkken Esc'i tüketiyor.
- Test:
  - `tests/world_test.gd`, bölüm "Menü".
  - `tests/rpg_test.gd`: yedek.

**Arayüzler:**
- Üretir:
  - `PauseMenu.open()`, `close()`, `is_open()`.
  - `MainMenu.continue_game()`, `new_game()`.
  - `SaveManager.backup_and_clear() -> String`.
  - `SectionClock.elapsed()`.

- [ ] **Adım 1: Testler**
  - `Esc pause'u açıyor, ağaç duruyor`.
  - `pause'da kısım saati ilerlemiyor`.
  - `envanter açıkken Esc pause açmıyor`.
  - `karartma sırasında pause açılmıyor`.
  - `yeni oyun kaydı yedekliyor`: test klasöründe yedek klasörü var, içinde
    `ledger.json`.
  - `kayıt yokken yeni oyun yedek açmıyor`: `backup_and_clear()` `""`
    dönüyor, klasör yok.
  - `devam et kontrol noktasının sahnesini hedefliyor`.
- [ ] **Adım 2:** KALDI.
- [ ] **Adım 3:** Uygula.
  - `python tools/gen_map.py .`
  - `python tools/gen_sections.py .`
- [ ] **Adım 4:** `.\test.ps1` → geçti.
- [ ] **Adım 5:** Commit: `feat: pause menu, main menu, paused section clock`.

### Task 5: Canlı HUD

**Dosyalar:**
- Oluştur: `scripts/ui/hud_bar.gd`. Kırmızı bar ve iz; `Control._draw`.
- Değiştir:
  - `scripts/ui/hud.gd`, `Control` oluyor:
    - can barı;
    - iksir şişeleri;
    - altın ve ruh sayaçları (tween'le sayan);
    - kısım saati;
    - 3 sn'lik olay satırı.
    - Tuş listesi ve eşya satırları kalkıyor.
  - `tools/scene_kit.py`:
    - `ui()` `Hints` etiketini kaldırıyor; tuş listesi PauseMenu'de.
    - Hud düğümü `Control`.
- Test: `tests/world_test.gd`, bölüm "HUD". HUD koddan kuruluyor.

**Arayüzler:**
- Üretir:
  - `Hud.shown_health()`, `trail_health()`, `shown_gold()`, `shown_souls()`
    (testler için değil, çizim için gereken değerler).
  - `Hud.timer_text()`.
  - `Hud.event_text()`.

- [ ] **Adım 1: Testler**
  - `hasar alınca bar hemen düşüyor, iz 0.4 sn sonra yetişiyor`.
  - `altın sayacı 0.5 sn içinde hedefe varıyor`.
  - `kısım saati mm:ss biçiminde sayıyor`.
  - `kampta saat gizli`.
  - `olay satırı 3 sn sonra kayboluyor`.
  - `HUD'da tuş listesi ve eşya satırı yok`.
- [ ] **Adım 2:** KALDI.
- [ ] **Adım 3:** Uygula.
  - `gen_map.py` ve `gen_sections.py`.
- [ ] **Adım 4:** `.\test.ps1` → geçti.
  - Smoke testin HUD'a dokunan kontrolleri yeni yapıya göre güncelleniyor.
- [ ] **Adım 5:** Commit: `feat: animated HUD`.

### Task 6: Siluetli envanter ve stat paneli

**Dosyalar:**
- Oluştur: `scripts/ui/paper_doll.gd`. Siluet ve 5 yuva kutusu; `_draw` ve
  düğmeler.
- Değiştir: `scripts/ui/inventory_menu.gd`:
  - Solda siluet.
  - Ortada liste. Bir yuva seçiliyse yalnızca o yuvaya uyanlar.
  - Sağda stat paneli.
- Test: `tests/rpg_test.gd`, `_test_inventory_menu` yanında.

**Arayüzler:**
- Üretir:
  - `InventoryMenu.select_slot(slot: StringName)`
  - `InventoryMenu.slot_filter() -> StringName`
  - `InventoryMenu.stat_lines() -> PackedStringArray`
  - `PaperDoll.slot_rect(slot) -> Rect2`

- [ ] **Adım 1: Testler**
  - `siluette beş yuva var, kuşanılan eşyanın adı yuvasında`.
  - `yuva seçince liste yalnızca o yuvaya uyanları gösteriyor`.
  - `listeden seçmek o yuvaya kuşanıyor`.
  - `stat panelinde can, hasar, saldırı hızı her zaman; sıfır olmayanlar
    ek olarak`: Kor Kılıcı kuşanınca "Yakma" satırı çıkıyor.
- [ ] **Adım 2:** KALDI.
- [ ] **Adım 3:** Uygula.
- [ ] **Adım 4:** `.\test.ps1` → geçti.
- [ ] **Adım 5:** Commit: `feat: paper-doll inventory and full stat panel`.

### Task 7: Harita: her kısma tapınak, çeşitlilik, menzilli ve devriye yerleşimi, düzeltilmiş süre

**Dosyalar:**
- Değiştir:
  - `tools/gen_sections.py`:
    - `SHRINE_AT` bütün kısımlar.
    - Kısım başına tohumlu `random.Random(zone*100 + index)`.
    - Parça ayarları rastgele aralıktan.
    - Havuz tur tur karışıyor; 6 parçalık pencerede tekrar yok.
    - 5 yeni parça.
    - Menzilli düşman yerleşimi.
    - `patrol_range`.
    - `MEASURED_SCALE`.
  - `tests/rpg_test.gd`:
    - `MEASURED_SCALE = 0.45` ile tahmin.
    - Menzilli +3 sn.
    - Yeni kontroller:
      - `her kısımda tek tapınak, dizinde 13 kimlik`;
      - `6 parçalık pencerede tekrar yok`;
      - `kısımların parça dizileri birbirinden farklı`;
      - `her parça türü haritada kullanılıyor`;
      - `her bölgede devriye ve menzilli düşman var`.
  - `tools/gen_enemies.py`: yeniden çalıştırılıyor (ekonomi).
  - Belgeler: README, `docs/denge.md`, `docs/dusmanlar.md`, `docs/mimari.md`.
- Test: `tests/rpg_test.gd`.

- [ ] **Adım 1:** Testleri yaz.
- [ ] **Adım 2:** KALDI.
- [ ] **Adım 3:** Uygula.
  - `python tools/gen_sections.py .`
  - `python tools/gen_enemies.py .`
- [ ] **Adım 4:** `.\test.ps1` → geçti.
  - Bütün sahneleri ekransız aç: hata yok.
  - `--write-movie` ile 1-1'den bir kare; gözle kontrol.
- [ ] **Adım 5:** Commit: `feat: shrine per section, varied chunks, calibrated pacing`.

### Task 8: Dokunmatik kontroller ve dokunmayla menüler

**Dosyalar:**
- Oluştur: `scripts/ui/touch_controls.gd`. CanvasLayer;
  `TouchScreenButton`'ları kodla kuruyor, şekilleri kodla çiziyor.
- Değiştir:
  - `project.godot`:
    - `display/window/handheld/orientation = landscape`
    - `display/window/stretch/aspect = "expand"`
    - Proje ayarı `grimcore/force_touch_controls = false`.
  - `tools/scene_kit.py`: `ui()` TouchControls ekliyor; sahneler yeniden
    üretiliyor.
  - `scripts/ui/inventory_menu.gd`: dokunma için sekme düğmeleri, Sat ve
    Kapat.
  - Pause ve ana menü zaten düğmeli (Task 4).
- Test: `tests/world_test.gd`, bölüm "Dokunmatik".

**Arayüzler:**
- Üretir:
  - `TouchControls.button_for(action: StringName) -> TouchScreenButton`.
  - `TouchControls.visible_on_this_device() -> bool`.
  - Etkileşim düğmesi `GameState`'in tapınak ve sandık alanı bilgisine
    bakıyor. Gerekirse `Interactable` bir sinyal yayar: kurucunun kararı.

- [ ] **Adım 1: Testler**
  - `her oyun eyleminin bir dokunmatik düğmesi var`: `move_left`,
    `move_right`, `attack`, `jump`, `dash`, `shoot`, `heal`, `inventory`,
    `pause`, `interact`.
  - `zıpla düğmesine dokunmak oyuncuyu zıplatıyor`:
    - Düğmenin `pressed` sinyali ya da `Input.action_press` yolu.
    - `vy < 0`.
  - `dash düğmesine basılı tutmak uzun dash veriyor`.
  - `masaüstünde dokunmatik düğmeler gizli, zorla ayarıyla görünüyor`.
  - `düğmeler HUD ile ve birbiriyle çakışmıyor`:
    - Dikdörtgen kesişimi yok.
    - En küçüğü ≥ 96 px.
  - `etkileşim düğmesi yalnızca tapınak ya da sandık yakınında görünüyor`.
  - `envanterde Kapat ve Sat düğmeleri çalışıyor`.
- [ ] **Adım 2:** KALDI.
- [ ] **Adım 3:** Uygula.
  - `gen_map.py` ve `gen_sections.py`.
- [ ] **Adım 4:** `.\test.ps1` → geçti.
  - `--write-movie` ile zorla açık bir karede düğmeler gözle kontrol.
- [ ] **Adım 5:** Commit: `feat: touch controls and touch-friendly menus`.

### Task 9: Android APK

**Dosyalar:**
- Oluştur:
  - `export_presets.cfg`: Android ön ayarı.
    - Paket `com.grimcore.game`, ad "Grimcore".
    - `arm64-v8a`.
    - Hata ayıklama.
    - Sürüm kodu 1, adı "0.2".
    - Yatay yön.
  - `export_apk.cmd`.
  - `.gitignore`'a `build/`.
- Değiştir: Godot düzenleyici ayarları
  (`%APPDATA%\Godot\editor_settings-4.7.tres`), `export/android/*`
  anahtarları:
  - JDK: `C:/Program Files/Eclipse Adoptium/jdk-17.0.21.9-hotspot`
  - SDK: `C:/Users/harun/AppData/Local/Android/Sdk`
  - Anahtar: `C:/Users/harun/.android/debug.keystore`, parola `android`,
    takma ad `androiddebugkey`.
  - Dosyanın önce bir yedeği alınıyor.
- Test: komut ve çıktı.

- [ ] **Adım 1:** Ayarları yedekle ve güncelle; ön ayarı yaz.
- [ ] **Adım 2:**
  `godot --headless --path . --export-debug "Android" build/grimcore-debug.apk`
  → çıkış kodu 0, dosya var.
- [ ] **Adım 3:** `apksigner verify --verbose build/grimcore-debug.apk`
  ("Verified using v2 scheme" ya da v1) ve boyut < 150 MB.
- [ ] **Adım 4:** `adb devices`. Telefon bağlıysa `adb install -r`;
  değilse APK'yı kullanıcıya dosya olarak gönder.
- [ ] **Adım 5:** Commit: `build: android export preset and apk script`.

### Task 10: Oyunda doğrulama

- [ ] Oyunu masaüstünde aç. Ana menü görünüyor.
- [ ] Kullanıcı telefonda ve masaüstünde oynadıktan sonra `[Kısım]`
  satırlarını oku. Telefondaki log için gerekirse `adb logcat -s godot`.
- [ ] `MEASURED_SCALE`'i yeni ölçümle güncelle, gerekirse yeniden üret ve
  commit et.
