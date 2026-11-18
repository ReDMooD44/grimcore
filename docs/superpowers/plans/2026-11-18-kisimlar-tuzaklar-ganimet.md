# Kısımlar, tuzaklar ve nadirliğe göre ganimet: uygulama planı

> **Ajanlar için:** GEREKLİ ALT BECERİ: Bu planı görev görev uygulamak için
> superpowers:subagent-driven-development (önerilen) ya da
> superpowers:executing-plans kullan. Adımlar `- [ ]` onay kutusuyla
> izleniyor.

**Amaç:** Üç bölgeyi her biri dört kısımdan oluşan, portallarla bağlı
ayrı sahnelere bölmek; yeni tuzaklar eklemek; boss ganimetini nadirliğe
göre şansla düşürmek.

**Mimari:**
- Kısımlar `tools/gen_sections.py` tarafından bir parça kütüphanesinden
  üretilen sabit `.tscn` sahneleri.
- `Portal` düğümü bir doğma noktası ve sahne değiştirici. `SceneFader`
  autoload'u her sahne değişimini karartıyor.
- Tuzaklar mevcut `Hazard`, `Hurtbox` ve `DamagePacket` yolundan hasar
  veriyor.
- Ganimet oranları bir `LootTable` kaynağında duruyor.

**Teknoloji:** Godot 4.7.2 (GL Compatibility), GDScript, Python 3
üretici betikler, ekransız test paketleri (`test.ps1`).

**Tasarım belgesi:**
`docs/superpowers/specs/2026-11-18-kisimlar-tuzaklar-ganimet-design.md`.
Uygulayıcı önce onu okur. Bu plan, oradaki kararların nereye ve hangi
adla gideceğini söyler.

## Genel kısıtlar

- **Kayıt katmanları değişmiyor.**
  - Defter anında yazılır.
  - Kontrol noktası yalnızca tapınakta yazılır.
  - Oturum hiç yazılmaz.
  - Portal geçişi hiçbir şey yazmaz.
- **Durum makinesi deseni korunuyor.** Durumlar birbirine başvurmuyor ve
  `transition_requested` yayıyor.
- **Oyuncu hareketi değişmiyor:** `max_speed` 330, `jump_velocity` -520,
  `gravity` 1750, çift zıplama ve dash var.
- **Korunan kimlikler:**
  - Sandık `persist_id`'leri: `arena/chest_floor`, `arena/chest_high`,
    `z1/chest_ledge`, `z2/chest_floor`, `z2/chest_high`, `z3/chest_high`.
  - Boss `spawn_id`'leri: `arena/mahzen_bekcisi`, `arena/bogulmus_kral`,
    `arena/kul_lordu`.
  - Tapınak kimlikleri: `arena_start`, `mahzen_derinlik`, `batik_kale`,
    `kul_tapinagi`.
- **Yeni tapınak kimlikleri:** `batik_derinlik`, `kul_derinlik`.
- **Kamp** `scenes/levels/test_arena.tscn` olarak kalıyor ve şu düğüm
  adlarını koruyor: Floor, PlatformLeft, PlatformRight, KillZone, Shrine,
  ChestFloor, ChestHigh, Spikes, Player, Dummy, DummyOnPlatform, UI,
  InventoryMenu.
- **Ganimet oranları** (eşya başına, kesiliş başına): Sıradan 0.40,
  Nadir 0.30, Özel 0.20, Epik 0.08, Efsanevi 0.02.
- **Bölge gelir hedefleri değişmiyor:**
  - Ruh 800 / 2000 / 3700.
  - Altın 600 / 1200 / 1000.
  - Düşman başına altın en az 1.
- **Kısım süresi tahmini:** 1–3. kısımlar 9–16 dk, boss kısmı 6–12 dk.
- **Testler:** her paket "N kontrol, 0 kaldı" satırını basar. Yeni paket
  `world_test` `test.ps1`'in `$suites` listesine eklenir.
- **Commit mesajları** İngilizce ve şu satırla bitiyor:
  `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`.
- **Python betikleri** dosyaya yazılıp öyle çalıştırılıyor. Bash'te uzun
  heredoc kullanılmıyor; tırnaklarda takılıyor.

## İnceleme odağı

Testlerin doğrudan ölçmediği ama oyuncuyu en çok ısırabilecek beş durum.
Her birinin testi, o kodun sahibi olan göreve eklendi:

1. **Ölüm portal geçişinin tam ortasında.** Örneğin ekran kararırken bir
   ok çarpıyor. Beklenen: geçiş sırasında oyuncu hasar almıyor.
   (Görev 2: `portal geçerken oyuncu dokunulmaz`.)
2. **Oyuncu varış portalının üstünde doğuyor.** Beklenen: geri
   fırlatılmıyor, ancak dışarı çıkıp yeniden girince tetikleniyor.
   (Görev 2.)
3. **Eski kayıt.** Kontrol noktası `test_arena.tscn` ve
   `batik_kale`'yi gösteriyor. Beklenen: oyun Batık Kale 2-1'de, tapınağın
   önünde açılıyor. (Görev 2: `eski kontrol noktası doğru sahneye
   yönleniyor`.)
4. **Düşen platformun düşerken üstünde kalan oyuncu.** Beklenen: oyuncu
   platformla birlikte içinden geçmiyor, düşüyor. Platform geri gelince
   oyuncunun içine doğmuyor. (Görev 4: `geri gelen platform oyuncuyu
   içine almıyor`.)
5. **Boss canlıyken çıkış portalı.** Beklenen: sönük ve tetiklenmiyor.
   Bölüm tamamlanınca açılıyor. (Görev 2.)

---

## Dosya yapısı

| Dosya | Görev | İşi |
|---|---|---|
| `scripts/rpg/loot_table.gd`, `data/loot_table.tres` | 1 | Nadirlik başına düşme şansı |
| `scripts/core/game_state.gd` | 1, 2 | `roll_boss_loot`, yolculuk API'si, kontrol noktası taşıma |
| `scripts/core/scene_fader.gd` (autoload `SceneFader`) | 2 | Karartma ve sahne değişimi |
| `scripts/world/portal.gd`, `scenes/world/portal.tscn` | 2 | Portal |
| `scripts/world/shrine_index.gd`, `data/world/shrine_index.tres` | 2 | Tapınak → sahne eşlemesi |
| `scripts/levels/section_clock.gd` | 2 | Kısım süresini log'a yazmak |
| `scripts/traps/*.gd`, `scenes/traps/*.tscn` | 3, 4 | Tuzaklar |
| `scripts/rpg/zone_profile.gd` | 3 | `trap_damage` |
| `tools/scene_kit.py` | 5 | Ortak `.tscn` yazıcı: zemin, oyuncu, UI, ölüm alanı, kamera sınırları |
| `tools/gen_sections.py` | 5, 6 | Parça kütüphanesi, kısım tabloları; kısım sahnelerini, tapınak dizinini ve `data/world/sections.json`'u yazar |
| `tools/gen_map.py` | 5 | Yalnızca kamp; sağ uçta 1-1'e portal |
| `tools/gen_enemies.py` | 6 | Düşman başına ödülü yeni düşman sayısına göre düşürmek |
| `tests/world_test.gd`, `tests/world_test.tscn` | 2–4 | Portal ve tuzak testleri |
| `tests/rpg_test.gd` | 1, 5, 6 | Ganimet, harita, kısım süresi ve kimlik testleri |

---

### Görev 1: Nadirliğe göre ganimet

**Dosyalar:**
- Oluştur:
  - `scripts/rpg/loot_table.gd`
  - `data/loot_table.tres`
- Değiştir:
  - `scripts/core/game_state.gd`: `reward_defeat`, `roll_boss_drop`
    (silinir)
  - `scripts/combat/enemy_data.gd`: `drops` açıklaması
- Test:
  - `tests/enemy_test.gd`: `_test_boss_rewards`
  - `tests/rpg_test.gd`: `_test_zones`

**Arayüzler:**
- Üretir:
  - `class_name LootTable extends Resource`, alanı
    `@export var chances: Dictionary` (nadirlik int → float).
  - `LootTable.chance(rarity: int) -> float`.
  - `GameState.LOOT_TABLE: LootTable`, bir preload.
  - `GameState.roll_boss_loot(data: EnemyData, include_signature: bool) -> Array[StringName]`.
    Düşenleri envantere ekler, `_mark_dirty()` çağırır ve listeyi döner.
- Kullanır: `GameState.rng`, `ITEM_CATALOG.find(id).rarity`.

- [ ] **Adım 1: Başarısız testleri yaz**
  - `enemy_test._test_boss_rewards` içindeki üç eski ganimet kontrolünü
    ("bir eşya da düşüyor", "başka bir eşya", "hiçbiri iki kez düşmedi")
    şu kontrollerle değiştir:
    - `ilk kesilişte özel eşya garanti, ganimet şansla`. Ganimetten düşen
      sayısı 0 ile `drops.size()` arasında.
    - `tekrar kesilişte özel eşya garanti değil`. `GameState.rng.seed = 7`
      ile 200 kez `roll_boss_loot(data, true)` çağır. Özel eşyanın düşme
      oranı `LOOT_TABLE.chance(epic)` ±0.05 içinde olmalı.
    - `sahip olunan eşya da düşüyor`. Bütün ganimeti envantere ekle, sonra
      tohumlu 50 zar at. En az bir eşyanın sayısı 2 veya daha fazla
      olmalı.
  - `rpg_test` içinde yeni bir `_test_loot_rates` bölümü:
    - `rng.seed = 1234`.
    - Her nadirlik için o nadirlikten bir eşyayla 10 000 zar at.
    - Gözlenen oran tablonun ±0.01'i içinde olmalı.
    - Tablo değerleri tam olarak 0.40 / 0.30 / 0.20 / 0.08 / 0.02.

- [ ] **Adım 2: Çalıştır, kaldıklarını gör**
  - Komut: `.\test.ps1`
  - Beklenen: `enemy_test` ve `rpg_test` "KALDI" satırları basıyor;
    `roll_boss_loot` yok.

- [ ] **Adım 3: Uygula**
  - `LootTable`'ı ve `data/loot_table.tres`'i yaz.
  - `roll_boss_loot` her ganimet eşyası için `rng.randf() < chance(rarity)`
    ile zar atıyor. `include_signature` true ise özel eşya da kendi
    nadirliğiyle zar atıyor.
  - `reward_defeat` şöyle çalışıyor:
    - İlk kesilişte `collect(...)` özel eşyayı garanti veriyor, ardından
      `roll_boss_loot(data, false)`.
    - Tekrar kesilişte tekrar ödülü ve `roll_boss_loot(data, true)`.
  - Olay satırı: `"…, Ganimet: A, B"`. Hiç düşmediyse ganimet kısmı
    yazılmıyor.
  - `roll_boss_drop`'u kaldır.

- [ ] **Adım 4: Çalıştır, geçtiğini gör**
  - Komut: `.\test.ps1`
  - Beklenen: "Butun paketler gecti."

- [ ] **Adım 5: Commit**
  - `feat: boss loot rolls per item by rarity chance`

---

### Görev 2: Portal, karartma, tapınak dizini, kısım saati

**Dosyalar:**
- Oluştur:
  - `scripts/core/scene_fader.gd`; `project.godot`'ta autoload
    `SceneFader`.
  - `scripts/world/portal.gd`, `scenes/world/portal.tscn`
  - `scripts/world/shrine_index.gd`, `data/world/shrine_index.tres`.
    Şimdilik elle yazılıyor, Görev 5'te üretici yazacak.
  - `scripts/levels/section_clock.gd`
  - `tests/world_test.gd`, `tests/world_test.tscn`. Kendi zemini ve oyuncusu
    olan küçük bir sahne. İki portal ve iki fixture sahnesi:
    `tests/fixtures/room_a.tscn`, `tests/fixtures/room_b.tscn`.
- Değiştir:
  - `scripts/core/game_state.gd`
  - `test.ps1`: `$suites` listesine `world_test`.
  - `scripts/player/player.gd`: geçişte kontrol kilidi ve dokunulmazlık.

**Arayüzler:**
- Üretir:
  - `GameState.travel(target_scene: String, target_portal: StringName) -> void`:
    1. `_pending_spawn = target_portal` ve `_arrival_portal = target_portal`
       atıyor.
    2. `travel_requested(scene_path, portal_id)` sinyalini yayıyor.
    3. `auto_change_scene` açıksa `SceneFader.change_scene(target_scene)`
       çağırıyor.
  - `GameState.is_traveling() -> bool`. Karartma bitene kadar true.
  - `GameState.arrival_portal() -> StringName`. Portalın "geldiğim
    portal" sorusu.
  - `GameState.clear_arrival()`.
  - `SceneFader.change_scene(path: String) -> void`.
  - `SceneFader.duration: float = 0.35`.
  - `SceneFader.fading_changed(active: bool)` sinyali.
  - `class_name Portal extends Area2D`:
    - `@export var portal_id: StringName`
    - `@export var target_scene: String`
    - `@export var target_portal: StringName`
    - `@export var label: String`
    - `@export var requires_chapter: int = 0`. 0 her zaman açık; n ise
      `GameState.chapter() > n` olmalı.
    - `var spawn_id` getter'ı `portal_id`'yi döner.
    - `func is_open() -> bool`.
  - `class_name ShrineIndex extends Resource`,
    `@export var scenes: Dictionary` (shrine_id → scene path).
  - `GameState.SHRINE_INDEX` preload.
  - `class_name SectionClock extends Node`. Kısım kökünde duruyor.
    `@export var section_id: String`. `_exit_tree`'de şu satırı basıyor:
    `[Kısım] <id>: <dk>:<sn>, ölüm <n>, öldürülen <n>`.
- Kullanır: `GameState.place_player`, `SPAWN_GROUP`, `Checkpoint`.

- [ ] **Adım 1: Başarısız testleri yaz** (`world_test`, bölüm "Portal")
  - `portal içine yürüyünce yolculuk isteniyor`. Oyuncuyu portalın
    soluna koy, sağa bas. `travel_requested`
    `("res://tests/fixtures/room_b.tscn", &"b_in")` ile gelmeli.
  - `varış portalında doğan oyuncu geri fırlatılmıyor`.
    1. `travel` çağrısından sonra `room_b`'yi ağaca ekle.
       `place_player` oyuncuyu `b_in`'in önüne koymalı.
    2. 30 kare bekle: `travel_requested` yayılmamalı.
    3. Oyuncuyu dışarı yürüt, sonra yeniden içine yürüt: yayılmalı.
  - `portal geçerken oyuncu dokunulmaz ve kontrolü kilitli`. Portal
    tetiklendikten sonraki karede iki şey kontrol ediliyor:
    - `player.is_invulnerable()` true.
    - Sağa basınca `velocity.x == 0`.
  - `geçiş kontrol noktası ve Defter yazmıyor`. Diskteki `checkpoint` ve
    `ledger` dosyalarının değişiklik zamanı ve içeriği aynı kalmalı.
  - `öldürülen geçici düşman kısımlar arası geri gelmiyor`. `room_a`'da
    bir düşmanı öldür, `room_b`'ye git, sonra `room_a`'ya dön. Düşman
    yok olmalı. Bu Oturum davranışı.
  - `bölüm tamamlanmadan boss çıkış portalı kapalı`.
    - `requires_chapter = 1` ve `chapter() == 1` iken `is_open()` false;
      içine yürüyünce yolculuk yok.
    - `complete_chapter(1)` sonrası `is_open()` true.
  - `eski kontrol noktası doğru sahneye yönleniyor`. Diske
    `{"scene_path": "res://scenes/levels/test_arena.tscn", "shrine_id": "batik_kale"}`
    yaz ve `load_game()` çağır. `checkpoint.scene_path` şuna eşit olmalı:
    `SHRINE_INDEX.scenes["batik_kale"]`.
  - `kısım saati log satırı basıyor`. `SectionClock.format_line(…)` saf bir
    fonksiyon. `(id "1-2", 702.4 sn, 1 ölüm, 17 öldürme)` için şunu
    vermeli: `"[Kısım] 1-2: 11:42, ölüm 1, öldürülen 17"`.

- [ ] **Adım 2: Çalıştır, kaldıklarını gör**
  - Komut: `.\test.ps1`
  - Beklenen: `world_test` derlenmiyor ya da "KALDI" basıyor. Çalıştırıcı
    bunu "kaldı" sayıyor.

- [ ] **Adım 3: Uygula**
  - **Portal:**
    - Oyuncu gövdesine çarpınca tetikleniyor. Çarpışma maskesi 2, yani
      oyuncu katmanı.
    - `_arrival_guard` şöyle çalışıyor: `portal_id ==
      GameState.arrival_portal()` ise, oyuncu alandan bir kez çıkana kadar
      yok sayılıyor. Çıkınca `clear_arrival()` çağrılıyor.
    - Görünüş:
      - Kapalıyken sönük renk ve "Kapalı" etiketi.
      - Açıkken dönen oval (`Polygon2D`) ve hedef etiketi.
  - **Oyuncu kilidi:**
    - `player.gd` `GameState.is_traveling()` true iken girdiyi yok sayıyor
      (`try_common_transitions` ve hareket) ve `is_invulnerable()` true
      dönüyor.
    - Yeni bir durum yok, çünkü durumlar birbirine başvurmuyor. Kilit bir
      bayrak.
  - **SceneFader:**
    - `CanvasLayer`, `layer = 100`. Üstünde siyah bir `ColorRect`.
    - Bir `Tween` ile alfa 0→1, `change_scene_to_file`, bir kare bekleme,
      sonra 1→0.
    - Bitince `GameState._end_travel()` çağrılıyor.
  - **Tek yol:** `GameState._respawn_at_checkpoint` de artık
    `SceneFader.change_scene`'i kullanıyor. Testlerde `auto_change_scene`
    false olduğu için çağrılmıyor.
  - **Kontrol noktası taşıma:** `load_game`'de kontrol noktası okunduktan
    sonra:
    ```
    if SHRINE_INDEX.scenes.has(shrine_id) and SHRINE_INDEX.scenes[shrine_id] != scene_path:
        scene_path = SHRINE_INDEX.scenes[shrine_id]
    ```
    Diske yazılmıyor. Dinlenince zaten doğru yol yazılacak.
  - **`shrine_index.tres`:** şimdilik bütün tapınaklar
    `res://scenes/levels/test_arena.tscn`'yi gösteriyor. Görev 5 bunu
    üretecek.
  - **SectionClock:** `_ready`'de zamanı alıyor. `GameState.player_died`
    ile ölümleri, `register_kill` ile öldürmeleri sayıyor. Öldürmeler için
    yeni bir `GameState.enemy_killed(spawn_id)` sinyali ekleniyor;
    `register_kill` ve `defeat_boss` bunu yayıyor.

- [ ] **Adım 4: Çalıştır, geçtiğini gör**
  - Komut: `.\test.ps1`
  - Beklenen: dört paket de geçiyor.

- [ ] **Adım 5: Commit**
  - `feat: portals with fade, shrine index, section clock`

---

### Görev 3: Zamanlı tuzaklar (ateş heykeli, ok, ezen tavan, sallanan bıçak)

**Dosyalar:**
- Oluştur:
  - `scripts/traps/timed_trap.gd`: ortak döngü. Sırası: bekleme, uyarı,
    etkin, dinlenme.
  - `scripts/traps/fire_statue.gd`, `scenes/traps/fire_statue.tscn`
  - `scripts/traps/arrow_launcher.gd`, `scripts/traps/trap_arrow.gd`,
    `scenes/traps/arrow_launcher.tscn`, `scenes/traps/trap_arrow.tscn`
  - `scripts/traps/crusher.gd`, `scenes/traps/crusher.tscn`
  - `scripts/traps/pendulum_blade.gd`, `scenes/traps/pendulum_blade.tscn`
- Değiştir:
  - `scripts/rpg/zone_profile.gd`: `@export var trap_damage: int = 12`
  - `tools/gen_enemies.py`, `ZONES`: `trap_damage` 12 / 22 / 32. Bölge
    dosyalarını yeniden üret.
- Test: `tests/world_test.gd`, bölüm "Tuzaklar".

**Arayüzler:**
- Üretir:
  - `class_name TimedTrap extends Node2D`. Ayarları:
    - `@export var damage: int`
    - `@export var period: float`
    - `@export var warn_time: float`
    - `@export var active_time: float`
    - `@export var phase: float`
    - `@export var burn: float = 0.0`
    - `@export var knockback: Vector2`
  - `TimedTrap` sinyalleri: `warned`, `fired`, `stopped`.
  - `func stage() -> StringName`; değerleri `&"idle"`, `&"warn"`,
    `&"active"`.
  - Bütün tuzaklar hasarı bir `Hitbox` benzeri tarayıcıyla veriyor. Paket
    kuralları:
    - `packet.source = self`.
    - `packet.burn` atanıyor.
    - Kaynak yönü, tuzağın oyuncuya göre konumundan.
  - Tuzak, oyuncu hurtbox katmanını (6, maske 32) tarıyor. Düşmanlara
    vurmuyor.
  - `TrapArrow` duvara ya da zemine çarpınca kayboluyor (maske 1) ya da
    `max_distance`'tan sonra.
- Kullanır: `Hurtbox.take_hit`, `DamagePacket`, `Player._blocks`.
  Kalkan, `source` olduğu için kendiliğinden çalışıyor.

- [ ] **Adım 1: Başarısız testleri yaz**
  - `ateş heykeli uyarı süresi kadar bekleyip yakıyor`:
    - Uyarı başladıktan sonra `warn_time` boyunca hasar 0.
    - Ardından tam `damage` kadar hasar.
    - `status.is_active(BURN)`.
  - `ok tuzağı oku uyarıdan sonra atıyor, ok kısmı boydan boya geçiyor`:
    - Fırlatıcı x=0, oyuncu x=900 ve okun yüksekliğinde.
    - Ok oyuncuya ulaşıp `damage` kadar vuruyor.
    - Ok yoldaki 1200 piksellik boşlukta kaybolmuyor.
  - `kalkan önden gelen oku karşılıyor`. Oyuncu fırlatıcıya dönük, kalkan
    kalkık (Block durumu, tam blok penceresi geçmiş). Düşen hasar
    `damage * (1 - block_reduction)` kadar.
  - `ezen tavan uyarıdan sonra iniyor, altındakini savuruyor`. Hasar
    `damage`, oyuncu Hurt durumunda.
  - `sallanan bıçak salınımın ortasında vuruyor, kenarında vurmuyor`.
  - `tuzak hasarı bölgeyle artıyor`:
    `zone_1.trap_damage < zone_2.trap_damage < zone_3.trap_damage`.

- [ ] **Adım 2: Çalıştır, kaldıklarını gör**
  - Komut: `.\test.ps1`
  - Beklenen: `world_test` "KALDI".

- [ ] **Adım 3: Uygula**
  - Tasarımdaki tablo geçerli.
  - Varsayılan süreler:

    | Tuzak | Periyot | Uyarı | Etkin |
    |---|---|---|---|
    | Ateş | 2.4 sn | 0.5 sn | 0.9 sn |
    | Ok | 2.0 sn | 0.6 sn | (atış anı) |
    | Ezici | 3.0 sn | 0.4 sn | 0.25 sn iniş |

  - Diğer ölçüler:
    - Ateş dili uzunluğu 140 piksel.
    - Ok hızı 520.
    - Bıçak açı genliği 70°, periyodu 2.2 sn.
  - Uyarılar: modulate parlaması, yanıp sönme, titreme. Hepsi aynı
    `warned` sinyaliyle.

- [ ] **Adım 4: Çalıştır, geçtiğini gör**
  - Komut: `.\test.ps1`
  - Beklenen: dört paket de geçiyor.

- [ ] **Adım 5: Commit**
  - `feat: fire statues, arrow launchers, crushers and pendulum blades`

---

### Görev 4: Ortam tuzakları (zehirli su, düşen platform, hareketli platform, dikenli uçurum)

**Dosyalar:**
- Oluştur:
  - `scripts/traps/poison_water.gd`, `scenes/traps/poison_water.tscn`
  - `scripts/traps/falling_platform.gd`, `scenes/traps/falling_platform.tscn`
  - `scripts/traps/moving_platform.gd`, `scenes/traps/moving_platform.tscn`.
    `AnimatableBody2D` kullanılıyor, böylece oyuncu taşınıyor.
- Değiştir:
  - `scripts/player/player.gd`:
    - `var water_slow: float = 1.0`. Yatay hız ve zıplamayla çarpılıyor.
      Su girince 0.5, çıkınca 1.0 yapıyor.
- Test: `tests/world_test.gd`.

**Arayüzler:**
- Üretir:
  - `class_name PoisonWater extends Area2D`:
    - `@export var poison_per_tick: float`
    - `@export var slow: float = 0.5`
    - Her 0.5 sn `player.status.apply(POISON, …)`. Dirençler uygulanıyor:
      `player` üzerindeki mevcut `_apply_status` yolu.
  - `class_name FallingPlatform extends AnimatableBody2D`:
    - `@export var shake_time := 0.5`
    - `@export var respawn_time := 3.0`
    - `func state() -> StringName`; değerleri `&"solid"`, `&"shaking"`,
      `&"fallen"`.
  - `class_name MovingPlatform extends AnimatableBody2D`:
    - `@export var travel: Vector2`
    - `@export var period: float`
  - Dikenli uçurum ayrı bir tür değil: çukur tabanına konan mevcut
    `spikes.tscn` ve `KillZone`. Görev 5'teki parça bunu kuruyor.

- [ ] **Adım 1: Başarısız testleri yaz**
  - `zehirli su yavaşlatıyor ve zehirliyor`:
    - İçeride `velocity.x` en fazla `max_speed * 0.5`.
    - 2 sn sonra `status.is_active(POISON)`.
    - Çıkınca hız normale dönüyor.
  - `Panzehir Muskası sudaki zehri de süzüyor`. Kuşanılıyken 3 sn sonra
    düşen can, kuşanılmamışken düşenden az.
  - `düşen platform basınca titreyip düşüyor, sonra geri geliyor`.
    `shaking` → 0.5 sn → `fallen` → 3 sn → `solid`.
  - `geri gelen platform oyuncuyu içine almıyor`. Platform düşmüşken
    oyuncu platformun eski yerinde duruyorsa, platform oyuncu çıkana kadar
    `solid`'e dönmüyor.
  - `hareketli platform üstündeki oyuncuyu taşıyor`. Oyuncu girdi
    vermeden bir periyotta en az `travel.x * 0.8` kadar yer değiştiriyor.

- [ ] **Adım 2: Çalıştır, kaldıklarını gör**
  - Komut: `.\test.ps1`
  - Beklenen: "KALDI".

- [ ] **Adım 3: Uygula**
  - Zehirli suyun görünüşü: yeşil, yarı saydam, yüzeyde basit kabarcık
    `Polygon2D`'leri.
  - Düşen platform geri gelmeden önce kendi şekliyle bir
    `ShapeCast2D`/`test_move` kontrolü yapıyor.

- [ ] **Adım 4: Çalıştır, geçtiğini gör**
  - Komut: `.\test.ps1`
  - Beklenen: dört paket de geçiyor.

- [ ] **Adım 5: Commit**
  - `feat: poison water, falling and moving platforms`

---

### Görev 5: Kısım üreticisi, kamp ve dört kısımlık bölgeler

**Dosyalar:**
- Oluştur:
  - `tools/scene_kit.py`. `gen_map.py`'deki ortak parçalar buraya
    taşınıyor:
    - ext/sub kaynak yöneticisi;
    - zemin ve platform düğümleri;
    - Player, UI, Hud, InventoryMenu, KillZone;
    - sol ve sağ duvar;
    - kamera sınırları.
  - `tools/gen_sections.py`
  - `scenes/levels/zones/z{1..3}_s{1..4}.tscn` (üretilir)
  - `data/world/shrine_index.tres` (üretilir, Görev 2'deki elle yazılmış
    halin yerine)
  - `data/world/sections.json` (üretilir)
- Değiştir:
  - `tools/gen_map.py`: bölgeler kaldırılıyor, kamp kalıyor. Sağ uca
    `PortalZ1` ekleniyor: `portal_id = &"camp_east"`, hedef `z1_s1`,
    `&"z1_s1_west"`.
  - `scripts/player/player.gd`: kamera sınırlarını sahne kökündeki
    `metadata/camera_limits` (Rect2i) değerinden alıyor; yoksa sınırsız.
  - `tests/rpg_test.gd`:
    - `_test_map`, `_all_shop_items` ve `_item_sources` kamp ve
      `sections.json`'daki bütün sahneleri tarıyor. Yeni yardımcı
      `_world_scenes() -> Array[String]`.
- Test: `tests/rpg_test.gd`, bölüm "Harita".

**Arayüzler:**
- Üretir:
  - `sections.json` biçimi:
    ```
    {"sections": [{"id": "1-2", "zone": 1, "index": 2, "scene": "res://…",
      "chunks": ["portal_alani", …], "walk_px": 5200,
      "enemies": ["z1_kemik_asker", …], "traps": [{"kind": "fire", "wait": 1.2}, …],
      "parkour": 6, "boss": "" , "shrines": ["mahzen_derinlik"],
      "portals": [{"id": "z1_s2_west", "target_scene": "…", "target_portal": "z1_s1_east"}, …]}]}
    ```
  - Parça imzası (Python):
    `def chunk(ctx: Ctx, x: int, floor_y: int, **opts) -> Piece`.
    `Piece` şu alanları taşıyor: `nodes`, `width`, `exit_y`, `walk_px`,
    `enemies`, `traps`, `parkour`, `shrines`, `chests`, `portals`.
  - Düğüm adları: `<Parça><sıra>_<öğe>`, örneğin `AtesKoridoru3_Heykel2`.
  - Düşman `spawn_id`'si: `z<b>_s<k>/<parça><sıra>_<n>`.
  - Boss'lar korunan kimliklerini alıyor.
  - Portal kimlikleri: `z<b>_s<k>_west` ve `z<b>_s<k>_east`. Boss
    kısmının doğu portalı `requires_chapter = b`.
  - Kül Lordu kısmının doğu portalı kampa dönüyor (`camp_east`) ve
    `requires_chapter = 3`.
- Kullanır: Görev 2, 3 ve 4'teki sahneler ve sınıflar.

- [ ] **Adım 1: Başarısız testleri yaz** (`rpg_test._test_map`'in yerine)
  - `her kısım geçilebilir`. Mevcut çukur ve basamak hesabı, her kısmın
    zeminine uygulanıyor. Düşen ve hareketli platformlar da zemin parçası
    sayılıyor.
  - `her kısmın iki ucunda portal var, hedefleri gerçek`. Her portalın
    `target_scene`'i yüklenebiliyor ve içinde `target_portal` kimlikli bir
    portal var.
  - `boss kısmının çıkışı bölüm ister`. `z<b>_s4_east.requires_chapter == b`.
  - `tapınak dizini doğru`:
    - Her tapınak kimliği tek bir sahnede.
    - `shrine_index.tres` ile sahneler eşleşiyor.
    - Altı tapınak var: `arena_start`, `mahzen_derinlik`, `batik_kale`,
      `batik_derinlik`, `kul_tapinagi`, `kul_derinlik`.
  - `eski kimlikler yeni haritada`. Altı sandık `persist_id`'si ve üç boss
    `spawn_id`'si bir sahnede bulunuyor.
  - `aynı parça arka arkaya gelmiyor`. `sections.json` üzerinden.
  - `her eşya bir yerden elde ediliyor`. Mevcut kontrol, yeni
    `_item_sources` ile.
  - `kamp: sağ uçta 1-1'e giden portal`.

- [ ] **Adım 2: Çalıştır, kaldıklarını gör**
  - Komut: `.\test.ps1`
  - Beklenen: "KALDI". Sahneler henüz yok.

- [ ] **Adım 3: `scene_kit.py`'yi yaz ve `gen_map.py`'yi kampa indir**
  - `python tools/gen_map.py .` yalnızca kampı üretiyor.
  - Kontrol: `.\test.ps1`. `smoke_test` ve `enemy_test` geçiyor; kampın
    düğüm adları duruyor.

- [ ] **Adım 4: `gen_sections.py`'yi ilk parçalarla yaz**
  - İlk parçalar: `portal_alani`, `tapinak_alani`, `duz_yol`,
    `cukur_atlama`, `boss_odasi`.
  - Kısım tabloları:
    - 1–3. kısımlar en az bu iskelette.
    - 4. kısım: `portal_alani`, `duz_yol`, `boss_odasi`, `portal_alani`.
  - Sandık ve tapınak yerleşimi:

    | Bölge | 1. kısım | 2. kısım | 3. kısım |
    |---|---|---|---|
    | 1 | `z1/chest_ledge` | | tapınak `mahzen_derinlik` |
    | 2 | tapınak ve dükkân `batik_kale` | `z2/chest_floor`, `z2/chest_high` | tapınak `batik_derinlik` |
    | 3 | tapınak ve dükkân `kul_tapinagi` | | `z3/chest_high`, tapınak `kul_derinlik` |

  - Dükkân stokları `gen_map.py`'deki mevcut `SHRINES` listesinden
    taşınıyor.
  - Çalıştır: `python tools/gen_sections.py .`

- [ ] **Adım 5: Çalıştır, geçtiğini gör**
  - Komut: `.\test.ps1`
  - Beklenen: dört paket de geçiyor. Kısım süresi kontrolü Görev 6'da.

- [ ] **Adım 6: Commit**
  - `feat: section generator, camp portal, four sections per zone`

---

### Görev 6: Parça kütüphanesi, kısım doluluğu, süre tahmini, ekonomi

**Dosyalar:**
- Değiştir:
  - `tools/gen_sections.py`: kalan parçalar ve tam kısım tabloları.
  - `tools/gen_enemies.py`: `ZONES` satırındaki `enemy_count`, gerçek
    düşman sayısına göre `sections.json`'dan okunuyor. Düşman başına
    `souls` ve `gold` gelir hedefine göre ölçekleniyor; altın en az 1.
  - `tests/rpg_test.gd`: yeni bölüm "Kısım süresi".
  - Belgeler:
    - `docs/denge.md`: ganimet oranları, kısım tablosu, ekonomi.
    - `docs/dusmanlar.md`
    - `README.md`: harita, tuzaklar, tuşlar, test sayıları,
      "Veri üreticileri".
    - `docs/mimari.md`: portal ve karartma.

**Arayüzler:**
- Kullanır: Görev 5'in `Piece` ve `sections.json` biçimi; Görev 3 ve 4'ün
  tuzak sahneleri.

- [ ] **Adım 1: Başarısız testi yaz** (`rpg_test`, bölüm "Kısım süresi")
  - `_estimate_minutes(section: Dictionary, zone: ZoneProfile) -> float`.
    Sabitler dosyanın başında:
    - `COMBO_SECONDS = 1.3`
    - `DODGE_FACTOR = 2.0`
    - `APPROACH_SECONDS = 4.0`
    - `PARKOUR_SECONDS = 6.0`
    - `BOSS_DODGE_FACTOR = 3.0`
  - Formül:
    ```
    walk_px / 330
    + Σ düşman (combos × COMBO_SECONDS × DODGE_FACTOR + APPROACH_SECONDS)
    + Σ tuzak wait
    + parkour × PARKOUR_SECONDS
    + (boss varsa boss_combos × COMBO_SECONDS × BOSS_DODGE_FACTOR)
    ```
  - `combos` mevcut `_combos(enemy, combo, damage, pen)` ile hesaplanıyor.
    Hasar, bölgenin giriş ve çıkış değerleri arasında kısım sırasına göre
    doğrusal.
  - Kontroller:
    - `1–3. kısımlar 9–16 dakika`
    - `boss kısmı 6–12 dakika`
    - `her bölgenin kısımları orantılı`: en uzun ara kısım, en kısanın
      1.6 katını geçmiyor.
    - `her kısımda zıplama dışı engel var`: en az bir tuzak ve en az bir
      `dusman_arenasi` ya da `pusu`.
    - `her tuzak türü haritada en az bir kez`.

- [ ] **Adım 2: Çalıştır, kaldıklarını gör**
  - Komut: `.\test.ps1`
  - Beklenen: kısım süreleri hedefin altında, "KALDI".

- [ ] **Adım 3: Parçaları ve tabloları tamamla**
  - Tasarımdaki 17 parçanın hepsi.
  - Zorluk bölge sırasıyla artıyor:
    - Düşman sayısı ×1, ×1.2, ×1.4.
    - Tuzak periyodu ×1, ×0.9, ×0.8.
    - Çukur genişliği en fazla 180.
  - Tabloları süre testi geçene kadar ayarla: `python tools/gen_sections.py .`
    ve ardından `.\test.ps1`.

- [ ] **Adım 4: Ekonomi**
  - `python tools/gen_enemies.py .` düşman başına ödülü yeniden hesaplıyor.
  - Mevcut "ruh ve altın geliri hedefin ±%15'i içinde", "ruh tapınağın
    %70–100'ü" ve "altın dükkânların %35–60'ı" kontrolleri geçmeli.

- [ ] **Adım 5: Belgeleri güncelle**
  - Tablolar ve test sayıları gerçek çıktılardan alınıyor.

- [ ] **Adım 6: Bütün testleri çalıştır**
  - Komut: `.\test.ps1`
  - Beklenen: "Butun paketler gecti."

- [ ] **Adım 7: Commit**
  - `feat: chunk library, section pacing, rescaled enemy rewards`

---

### Görev 7: Oyunda doğrulama

- [ ] **Adım 1: Oyunu aç**
  - `Start-Process -Wait -PassThru` ile, arka planda.
  - Açılıştan sonra `%APPDATA%\Godot\app_userdata\Grimcore\logs\godot.log`
    içinde ERROR ve SCRIPT ERROR olmamalı.
- [ ] **Adım 2: Kullanıcı oynadıktan sonra logu oku**
  - `[Kısım]` satırlarını gerçek sürelerle tahminin yanına koy.
  - Fark %30'dan büyükse `rpg_test` sabitlerini ve kısım tablolarını
    ayarla, sonra commit et:
    `tune: section pacing from play session`.
