# Arayüz Sahneleri (HUD, Tapınak, Dükkân) — Uygulama Planı

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Hedef:** HUD, Tapınak menüsü ve Dükkân menüsü ayrı `.tscn` sahneleri
oluyor. Oyunla yalnızca `GameState` ve `UiEvents` sinyalleri üzerinden
haberleşiyorlar.

**Mimari:**
- `UiEvents` autoload'u yalnızca sinyal taşıyor. Tapınak ve tezgâh istek
  yayıyor, menüler dinliyor.
- İki menünün ortak tabanı `MenuPanel` (CanvasLayer). Açılınca oyunu
  durduruyor, Esc ve geri tuşuyla kapanıyor, `modal_menu` grubunda duruyor.
- HUD'da `_process` ve `_draw` kalmıyor. Animasyonlar Tween'le yapılıyor.

**Teknoloji:** Godot 4.7.2 (GL Compatibility), GDScript, Python sahne
üreticileri (`tools/`).

**Spec:** `docs/superpowers/specs/2026-11-18-arayuz-sahneleri-design.md`

## Genel kısıtlar

- `scripts/player/**`, `scripts/combat/**`, `scripts/enemies/**` dosyalarına
  dokunulmaz.
- Ekonomi değişmez: fiyatlar, maliyetler, `cap`'ler ve stoklar aynı kalır.
  `gen_enemies.py` çalıştırılmaz.
- Testler `test.ps1` içindeki dört pakette: `smoke_test`, `rpg_test`,
  `enemy_test`, `world_test`.
  - Önce test yazılır ve kaldığı görülür, sonra kod.
  - Her görev ayrı commit.
  - Commit mesajları İngilizce ve `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>` ile bitiyor.
- Bölüm sahneleri elle düzenlenmez. `python tools/gen_map.py` ve
  `python tools/gen_sections.py` ile yeniden üretilir.
- Mobil: menü düğmeleri en az 64 px yüksek; Android geri tuşu açık menüyü
  kapatır.
- Dokular `.tscn` içinde `GradientTexture2D` alt kaynağı. Yeni resim dosyası
  eklenmez.
- `main`'e birleştirme ve push yok.

## İnceleme odağı

1. **Esc ile kapatma:** Tapınak ya da Dükkân menüsü açıkken gerçek Esc tuşu
   menüyü kapatmalı, pause menüsü açılmamalı. Test Görev 2'de.
2. **Dinlen düğmesi:** Ağaç duruyorken basılır. Önce ağaç devam etmeli,
   sonra `rest_at` çağrılmalı. Karartma tamamlanmalı ve oyun duraklatılmış
   kalmamalı. Test Görev 5'te.
3. **Çift dokunuş:** Tam bir eşyalık altınla iki kez `Al`'a basılırsa
   yalnızca bir alım olmalı, altın eksiye düşmemeli. Test Görev 6'da.
4. **Oyun dururken HUD:** Menü oyunu durdururken ruh ya da altın değişirse
   HUD sayacı yine hedefe varmalı. Test Görev 4'te.
5. **Maks. can yükseltmesi:** Yükseltme sonrası barın `max_value`'su ve
   can metni yeni maksimumu göstermeli. Test Görev 4'te.

---

### Görev 1: UiEvents ve kısım saatinin sinyalleri

**Dosyalar:**
- Oluştur: `scripts/ui/ui_events.gd`
- Değiştir: `project.godot` (`[autoload]` altına SceneFader'dan sonra
  `UiEvents="*res://scripts/ui/ui_events.gd"`)
- Değiştir: `scripts/levels/section_clock.gd`
- Test: `tests/world_test.gd` (yeni `_test_ui_events()`, `_test_hud`'dan önce
  çağrılıyor)

**Arayüzler:**
- Üretir (`UiEvents`, `extends Node`, durumu yok):
  - `signal shrine_menu_requested(shrine_id: StringName, scene_path: String)`
  - `signal shop_requested(shrine_id: StringName, stock: Array[StringName])`
  - `signal section_time_changed(seconds: int)`
  - `signal section_clock_stopped`
- `SectionClock` şunları yayıyor:
  - `section_time_changed`: `floori(elapsed())` değiştiği her karede bir kez.
    `_ready`'de de `0` ile bir kez.
  - `section_clock_stopped`: `_exit_tree`'de.

- [ ] **Adım 1: Kalan testi yaz**

```gdscript
func _test_ui_events() -> void:
	section("Olay kanalı")
	var got: Array[int] = []
	var stopped := [false]
	var on_time := func(s: int) -> void: got.append(s)
	var on_stop := func() -> void: stopped[0] = true
	UiEvents.section_time_changed.connect(on_time)
	UiEvents.section_clock_stopped.connect(on_stop)
	var clock := SectionClock.new()
	clock.section_id = "olay"
	_world.add_child(clock)
	await _wait_seconds(2.2)
	_check("kısım saati saniyede bir zaman sinyali yayıyor",
		got.size() >= 3 and got[0] == 0 and got.has(1) and got.has(2)
			and got.size() <= 4, str(got))
	clock.queue_free()
	await _step(2)
	_check("saat kalkınca durdu sinyali geliyor", stopped[0])
	UiEvents.section_time_changed.disconnect(on_time)
	UiEvents.section_clock_stopped.disconnect(on_stop)
```

- [ ] **Adım 2: Çalıştır, kaldığını gör**
  - Komut: `.\test.ps1 -Only world_test`
  - Beklenen: BASARISIZ. `UiEvents` tanımsız (SCRIPT ERROR ya da
    ayrıştırma hatası).

- [ ] **Adım 3: `ui_events.gd`'yi yaz, autoload'a ekle, `SectionClock`'a
  yayınları ekle**
  - Saat son yaydığı saniyeyi `_last_second: int = -1` alanında tutuyor.

- [ ] **Adım 4: Çalıştır, geçtiğini gör**
  - Komut: `.\test.ps1 -Only world_test`
  - Beklenen: `... kontrol, 0 kaldı`.

- [ ] **Adım 5: Commit**
  - `git add scripts/ui/ui_events.gd project.godot scripts/levels/section_clock.gd tests/world_test.gd`
  - Mesaj: `feat: UiEvents signal channel and section clock time signals`

---

### Görev 2: MenuPanel tabanı ve pause ile birlikte çalışma

**Dosyalar:**
- Oluştur: `scripts/ui/menu_panel.gd` (`class_name MenuPanel extends CanvasLayer`)
- Değiştir: `scripts/ui/pause_menu.gd` (`_notification` `modal_menu`
  grubuna bakıyor)
- Test: `tests/world_test.gd` (yeni `_test_menu_panel()`, `_test_pause_menu`'den
  sonra)

**Arayüzler:**
- Üretir:
  - `const GROUP := &"modal_menu"`
  - `signal opened`
  - `signal closed`
  - `func is_open() -> bool`
  - `func open() -> bool`: açıldıysa true. Şu durumlarda açılmaz:
    `get_tree().paused`, `GameState.is_traveling()`, `SceneFader.is_busy()`.
  - `func close() -> void`
  - Alt sınıfın kancaları:
    - `func _on_open() -> void`: içeriği doldurur, odak verir.
    - `func _on_close() -> void`
- `layer = 55`, `process_mode = ALWAYS`. `_enter_tree`'de gruba katılıyor.
- Açıkken `_input` içinde `pause` eylemi gelirse `close()` çağrılıyor ve
  `set_input_as_handled()` yapılıyor.
- Pause menüsü geri tuşunda önce `modal_menu` grubunda açık olanı kapatıyor.
  `InventoryMenu` Görev 7'de bu gruba katılıyor; o zamana kadar mevcut
  `inventory_menu` grubu kontrolü kalıyor.

- [ ] **Adım 1: Kalan testi yaz**
  - Testte `MenuPanel.new()` ile çıplak bir panel kullan.
  - `_press_esc()` yardımcısı: `_test_pause_menu`'deki gerçek Escape tuşu
    olayını bir fonksiyona çıkar ve orada da kullan.

```gdscript
func _test_menu_panel() -> void:
	section("Menü tabanı")
	var pause := CanvasLayer.new()
	pause.set_script(load("res://scripts/ui/pause_menu.gd"))
	add_child(pause)
	var panel := MenuPanel.new()
	add_child(panel)
	await _step(2)
	_check("açılınca oyun duruyor ve modal_menu grubunda",
		panel.open() and panel.is_open() and get_tree().paused
			and panel.is_in_group(MenuPanel.GROUP))
	var second := MenuPanel.new()
	add_child(second)
	await get_tree().process_frame
	_check("başka menü açıkken ikincisi açılmıyor", not second.open())
	await _press_esc()
	_check("Esc menüyü kapatıyor, pause açılmıyor",
		not panel.is_open() and not pause.is_open() and not get_tree().paused)
	panel.open()
	pause.notification(NOTIFICATION_WM_GO_BACK_REQUEST)
	_check("geri tuşu açık menüyü kapatıyor, pause açmıyor",
		not panel.is_open() and not pause.is_open() and not get_tree().paused)
	GameState.travel("res://scenes/levels/test_arena.tscn", &"none")
	_check("portal geçişinde açılmıyor", not panel.open())
	GameState.end_travel()
	second.queue_free()
	panel.queue_free()
	pause.queue_free()
	get_tree().paused = false
	await _step(2)
```

  - `GameState.travel` sahneyi yalnızca `GameState.auto_change_scene`
    doğruyken değiştiriyor. world_test'in portal testleri bunu nasıl
    kapatıyorsa burada da öyle kapat.

- [ ] **Adım 2: Çalıştır, kaldığını gör**
  - Komut: `.\test.ps1 -Only world_test`
  - Beklenen: BASARISIZ. `MenuPanel` tanımsız.

- [ ] **Adım 3: `menu_panel.gd`'yi yaz, pause menüsünün `_notification`'ını
  genelleştir**

- [ ] **Adım 4: Çalıştır, geçtiğini gör**
  - Komut: `.\test.ps1 -Only world_test`
  - Beklenen: `0 kaldı`.

- [ ] **Adım 5: Commit**
  - Mesaj: `feat: MenuPanel base for modal menus, pause defers to it`

---

### Görev 3: Dükkânda bulunma ve alınca boş yuvaya kuşanma

**Dosyalar:**
- Değiştir: `scripts/core/game_state.gd` (`enter_shop`, `exit_shop`,
  `is_at_shop`; `buy_item`, `can_sell`, `sell_item` artık `is_at_shop()`
  istiyor; `buy_item` sonunda `equip_if_free`)
- Test: `tests/rpg_test.gd`
  - `_test_shop`, `_test_sell_and_ranged_slot`: `enter_shrine` yerine
    `enter_shop`.
  - Yeni kontroller `_test_shop`'ta.

**Arayüzler:**
- Üretir:
  - `var current_shop: StringName`
  - `func enter_shop(shrine_id: StringName) -> void`
  - `func exit_shop(shrine_id: StringName) -> void`
  - `func is_at_shop() -> bool`
- `buy_item(item_id) -> bool` imzası aynı kalıyor.
- Olay satırları:
  - Kuşanıldıysa `"%s alındı ve kuşanıldı: %d altın"`.
  - Değilse `"%s alındı (çantada): %d altın"`.
- Sırayla:
  1. Altın düşüyor.
  2. `_add_item` çağrılıyor.
  3. `equip_if_free` çağrılıyor.
  4. `gold_changed` yayılıyor.
  5. `_mark_dirty` çağrılıyor.

  Tek yazma oluyor; `equip` zaten `_loadout_changed` ile kirli işaretliyor.
- `travel()` bugün `current_shrine`'ı temizliyor; `current_shop`'u da
  temizlemeli.

- [ ] **Adım 1: Kalan testleri yaz** (`_test_shop` içinde, mevcut
  kontrollerden sonra)

```gdscript
	GameState.new_game()
	GameState.add_gold(5000)
	GameState.enter_shrine(&"test")
	_check("tapınakta ama tezgâhta değilken alım reddediliyor",
		not GameState.buy_item(&"kan_yuzugu"))
	GameState.exit_shrine(&"test")
	GameState.enter_shop(&"test")
	var dmg_before := GameState.stats.value(StatId.DAMAGE)
	GameState.buy_item(&"demir_kilic")
	_check("boş silah yuvasına alınan kılıç kuşanılıyor ve stat geliyor",
		GameState.ledger.equipped_in(Ledger.SLOT_WEAPON) == &"demir_kilic"
			and GameState.stats.value(StatId.DAMAGE) > dmg_before)
	GameState.buy_item(&"gumus_pala")
	_check("dolu yuvada alınan eşya çantaya giriyor, eldeki değişmiyor",
		GameState.ledger.equipped_in(Ledger.SLOT_WEAPON) == &"demir_kilic"
			and GameState.item_count(&"gumus_pala") == 1)
	GameState.buy_item(&"kan_yuzugu")
	GameState.buy_item(&"kan_yuzugu")
	GameState.buy_item(&"kan_yuzugu")
	_check("iki yüzük yuvası dolunca üçüncü yüzük çantada",
		GameState.equipped_count(&"kan_yuzugu") == 2 and GameState.item_count(&"kan_yuzugu") == 3)
	GameState.exit_shop(&"test")
	_check("tezgâhtan çıkınca alım reddediliyor", not GameState.buy_item(&"kan_yuzugu"))
```

  - Stat tavanı testi: rpg_test.gd:855 çevresindeki "tavana çarpıp" testi
    mevcut. Satın alma ile aynı tavanı doğrulayan bir kontrol daha ekle:
    kritik tavana yükseltilip dükkândan kritik veren eşya alınınca değer
    `cap`'te kalıyor.

- [ ] **Adım 2: Çalıştır, kaldığını gör**
  - Komut: `.\test.ps1 -Only rpg_test`
  - Beklenen: BASARISIZ. `enter_shop` tanımsız.

- [ ] **Adım 3: `game_state.gd`'deki değişiklikleri yap**
  - Envanterin Sat düğmesi Görev 7'ye kadar duruyor ve `can_sell` artık
    `is_at_shop()` istiyor. Bu yüzden `_test_inventory_menu`'deki tapınak
    bölümü `enter_shrine`'ın yanına `enter_shop(&"test")` da ekler, sonunda
    ikisinden de çıkar.
  - O testteki eşyalar `collect` ile geldiği için beklenen fiyatlar aynı
    kalıyor.

- [ ] **Adım 4: Çalıştır, geçtiğini gör**
  - Komut: `.\test.ps1`
  - Beklenen: dört pakette `0 kaldı`.

- [ ] **Adım 5: Commit**
  - Mesaj: `feat: shop presence gate and auto-equip on purchase into free slot`

---

### Görev 4: HUD sahnesi (TextureProgressBar, Tween, sinyaller)

**Dosyalar:**
- Oluştur: `scenes/ui/hud.tscn`
- Yeniden yaz: `scripts/ui/hud.gd`
- Test: `tests/world_test.gd`
  - `_test_hud` ve `_test_touch_controls`, HUD'u
    `load("res://scenes/ui/hud.tscn").instantiate()` ile kuruyor.
  - Yeni kontroller `_test_hud`'da.

**Arayüzler:**
- Korunan API: `shown_health() -> float`, `trail_health() -> float`,
  `shown_gold() -> int`, `shown_souls() -> int`, `timer_text() -> String`,
  `event_text() -> String`, `visible_texts() -> PackedStringArray`,
  `occupied_rects() -> Array[Rect2]`.
- Yeni API:
  - `health_bar() -> TextureProgressBar`
  - `trail_bar() -> TextureProgressBar`
- Sahne ağacı spec'teki gibi:
  - `Hud/TopLeft/Bar/{TrailBar,HealthBar,HealthText}`
  - `Hud/TopLeft/Potions`
  - `Hud/TopRight/Counters/{SoulIcon,SoulLabel,GoldIcon,GoldLabel}`
  - `Hud/TopRight/TimerLabel`
  - `Hud/EventLabel`
- Kök: `process_mode = ALWAYS`, `mouse_filter = IGNORE`, tam ekran.
- Animasyon değerleri bugünküyle aynı:
  - Bekleme 0.4 sn, iz hızı 90 can/sn.
  - Sayaç 0.5 sn, ease-out kübik.
  - İyileşme parlaması 0.3 sn.
  - Olay satırı 2.5 sn görünür, 0.5 sn solar.
- Renkler bugünkü sabitlerden.
- `shown_*` fonksiyonları tween'in güncellediği alanı döndürüyor.
  Sayaçlarda `tween_method` ile ara değer label'a yazılıyor.

- [ ] **Adım 1: Kalan testleri yaz**
  - `_test_hud` HUD'u sahneden kurar, mevcut kontrolleri korur ve şunları
    ekler:

```gdscript
	_check("HUD bir sahne; can barı dokulu TextureProgressBar, _process/_draw yok",
		hud.health_bar() is TextureProgressBar and hud.health_bar().texture_progress != null
			and not hud.get_script().get_script_method_list().any(
				func(m: Dictionary) -> bool: return m.name in ["_process", "_draw"]))
	get_tree().paused = true
	var souls_target := GameState.souls() + 50
	GameState.add_souls(50)
	await _wait_seconds(0.7)
	_check("oyun dururken de ruh sayacı hedefe varıyor",
		hud.shown_souls() == souls_target, "%d / %d" % [hud.shown_souls(), souls_target])
	get_tree().paused = false
	var max_before := hud.health_bar().max_value
	GameState.enter_shrine(&"hud")
	GameState.add_souls(GameState.upgrade_cost(StatId.MAX_HEALTH))
	GameState.upgrade_stat(StatId.MAX_HEALTH)
	GameState.exit_shrine(&"hud")
	await _step(2)
	_check("maks. can artınca barın üst sınırı ve metni güncelleniyor",
		hud.health_bar().max_value > max_before
			and " | ".join(hud.visible_texts()).contains("/ %d" % GameState.max_health()))
```

  - Zamanlayıcı kontrolü aynı kalıyor; HUD artık sinyalle doluyor.

- [ ] **Adım 2: Çalıştır, kaldığını gör**
  - Komut: `.\test.ps1 -Only world_test`
  - Beklenen: BASARISIZ. `hud.tscn` yok.

- [ ] **Adım 3: `hud.tscn`'yi ve `hud.gd`'yi yaz**
  - `scene_kit.py`'deki `Hud` henüz eski yolla kuruluyor (Control +
    script). `hud.gd` kendi çocuklarını `%`/yol ile bulduğu için eski
    kurulum çocuksuz kalır.
  - Bu görevde `scene_kit.ui()`'yi yalnızca Hud için sahne örneğine
    çevir, ardından `python tools/gen_map.py` ve
    `python tools/gen_sections.py` çalıştır.
  - Diğer menüler Görev 8'de.

- [ ] **Adım 4: Çalıştır, geçtiğini gör**
  - Komut: `.\test.ps1`
  - Beklenen: dört pakette `0 kaldı`.
  - Görüntü:
    `godot_console --path . scenes/levels/test_arena.tscn --write-movie <scratchpad>/hud.png --fixed-fps 30 --quit-after 40`.
    Bar sol üstte, sayaçlar sağ üstte olmalı.

- [ ] **Adım 5: Commit**
  - Kapsam: `hud.tscn`, `hud.gd`, testler, `scene_kit.py` ve üretilen
    sahneler.
  - Mesaj: `feat: HUD as a scene with TextureProgressBar and tween-driven counters`

---

### Görev 5: Tapınak menüsü

**Dosyalar:**
- Oluştur: `scenes/ui/upgrade_row.tscn` + `scripts/ui/upgrade_row.gd`
- Oluştur: `scenes/ui/shrine_menu.tscn` + `scripts/ui/shrine_menu.gd`
  (`class_name ShrineMenu extends MenuPanel`)
- Değiştir: `scripts/world/shrine.gd`
  - `interact()` → `UiEvents.shrine_menu_requested.emit(shrine_id, _room_path())`
  - `prompt_text()` → `"[E] Tapınak"`
- Test: `tests/rpg_test.gd` (yeni `_test_shrine_menu()`)

**Arayüzler:**
- `UpgradeRow`:
  - `var stat: StringName`
  - `func refresh() -> void`
  - `func button() -> Button`
  - `func label_text() -> String`
  - Düğme metni: `"Yükselt %d ◈"`, tavanda `"En üst"`.
  - `disabled = not GameState.can_upgrade(stat)`.
- `ShrineMenu`:
  - `func rows() -> Array[UpgradeRow]`
  - `func row_for(stat: StringName) -> UpgradeRow`
  - `func rest_button() -> Button`
  - `func shrine_id() -> StringName`
  - `UiEvents.shrine_menu_requested`'e `_ready`'de bağlanıyor ve
    kimliği/yolu saklayıp `open()` çağırıyor.
  - `souls_changed` ve `stats_changed` gelince satırları yeniliyor.
- **Dinlen:**
  1. `close()` (ağaç devam ediyor)
  2. `GameState.rest_at(_shrine_id, _scene_path)`

- [ ] **Adım 1: Kalan testi yaz**

```gdscript
func _test_shrine_menu() -> void:
	section("Tapınak menüsü")
	GameState.new_game()
	GameState.enter_shrine(&"test")
	var menu: ShrineMenu = load("res://scenes/ui/shrine_menu.tscn").instantiate()
	add_child(menu)
	await get_tree().process_frame
	UiEvents.shrine_menu_requested.emit(&"test", "res://scenes/levels/test_arena.tscn")
	await get_tree().process_frame
	var upgradable := GameState.STAT_TABLE.stats.filter(func(d) -> bool: return d.upgradable).size()
	_check("istekle açılıyor, oyunu durduruyor, her yükseltilebilir stat'a bir satır",
		menu.is_open() and get_tree().paused and menu.rows().size() == upgradable
			and menu.row_for(StatId.MAX_HEALTH) != null and menu.row_for(StatId.DAMAGE) != null)
	var row := menu.row_for(StatId.DAMAGE)
	_check("ruh yokken Yükselt düğmesi kapalı", row.button().disabled)
	GameState.add_souls(GameState.upgrade_cost(StatId.DAMAGE))
	await get_tree().process_frame
	_check("ruh yetince düğme açılıyor (sinyalle)", not row.button().disabled)
	var level := GameState.ledger.level(StatId.DAMAGE)
	row.button().pressed.emit()
	await get_tree().process_frame
	_check("tıklayınca ruh düşüyor, seviye artıyor, düğme yeniden kapalı",
		GameState.ledger.level(StatId.DAMAGE) == level + 1 and GameState.souls() == 0
			and row.button().disabled)
	# Tavan: seviyeyi tavana çek, satır "En üst" diyor.
	var def := GameState.STAT_TABLE.find(StatId.POTION_HEAL)
	GameState.ledger.stat_levels[StatId.POTION_HEAL] = def.max_level()
	GameState.add_souls(100000)
	await get_tree().process_frame
	var top := menu.row_for(StatId.POTION_HEAL)
	_check("tavandaki stat 'En üst' ve kapalı",
		top.button().text == "En üst" and top.button().disabled, top.button().text)
	menu.rest_button().pressed.emit()
	await get_tree().process_frame
	_check("Dinlen menüyü kapatıp oyunu devam ettiriyor ve kontrol noktasını yazıyor",
		not menu.is_open() and not get_tree().paused and GameState.checkpoint.shrine_id == &"test")
	await _wait_until_fader_idle()
	GameState.exit_shrine(&"test")
	menu.queue_free()
```

  - `_wait_until_fader_idle()` rpg_test'e eklenecek küçük bir yardımcı:
    `SceneFader.is_busy()` false olana kadar kareleri bekliyor (en çok
    120 kare).
  - `rest_at` sahne değiştirdiği için bu testi rpg_test'in en sonuna koy,
    ya da mevcut dinlenme testinin sahne değişimini nasıl ele aldığına bakıp
    aynısını yap. Sahne değişimi test ağacını bozuyorsa `scene_path` olarak
    test sahnesinin kendi yolunu ver.
  - Ayrıca yeni dünya testi (`world_test`): kampta tapınağa yürüyüp
    `interact` basınca `shrine_menu_requested` yayılıyor ve artık
    `rest_at` doğrudan çağrılmıyor (kontrol noktası değişmiyor).

- [ ] **Adım 2: Çalıştır, kaldığını gör**
  - Komut: `.\test.ps1 -Only rpg_test`
  - Beklenen: BASARISIZ. `shrine_menu.tscn` yok.

- [ ] **Adım 3: Satır sahnesini, menü sahnesini ve `shrine.gd`
  değişikliğini yaz**
  - Yerleşim spec'teki çizimdeki gibi. Kökte `MenuPanel`, içinde
    `Panel/Margin/Column`.
  - Satırlar `_on_open`'da `upgrade_row.tscn`'den bir kez çoğaltılıyor.

- [ ] **Adım 4: Çalıştır, geçtiğini gör**
  - Komut: `.\test.ps1`
  - Beklenen: dört pakette `0 kaldı`.

- [ ] **Adım 5: Commit**
  - Mesaj: `feat: shrine menu scene with rest and soul upgrades`

---

### Görev 6: Tüccar tezgâhı ve Dükkân menüsü

**Dosyalar:**
- Oluştur: `scenes/world/shop_counter.tscn` + `scripts/world/shop_counter.gd`
  (`class_name ShopCounter extends Interactable`)
- Değiştir: `scenes/world/shrine.tscn`
  - `ShopCounter` çocuğu `position = Vector2(120, 0)`.
- Oluştur: `scenes/ui/shop_row.tscn` + `scripts/ui/shop_row.gd`
- Oluştur: `scenes/ui/shop_menu.tscn` + `scripts/ui/shop_menu.gd`
  (`class_name ShopMenu extends MenuPanel`)
- Test: `tests/rpg_test.gd` (yeni `_test_shop_menu()`), `tests/world_test.gd`
  (tezgâh etkileşimi)

**Arayüzler:**
- `ShopCounter`:
  - `func stock() -> Array[StringName]`: üst düğümün `shop_stock`'u, yoksa
    boş.
  - `can_interact()`: stok boş değilse true.
  - `visible = not stock().is_empty()`.
  - Alana girince `GameState.enter_shop(shrine_id)`, çıkınca `exit_shop`.
    `shrine_id` üst tapınağın.
  - `interact()` → `UiEvents.shop_requested.emit(shrine_id, stock())`.
  - `prompt_text()` → `"[E] Dükkân"`.
- `ShopRow`:
  - `var item_id: StringName`
  - `var mode: StringName`: `&"buy"` ya da `&"sell"`.
  - `func refresh() -> void`
  - `func button() -> Button`
  - Al düğmesi: `"Al"`, `disabled = GameState.gold() < price`.
  - Sat düğmesi: `"Sat %d ●"`, `disabled = not GameState.can_sell(id)`.
- `ShopMenu`:
  - `func tab() -> StringName`
  - `func show_tab(t: StringName) -> void`
  - `func rows() -> Array[ShopRow]`
  - `func row_for(id: StringName) -> ShopRow`
  - `func details_text() -> String`
  - `UiEvents.shop_requested`'e bağlı.
  - `gold_changed` ve `inventory_changed` gelince yenileniyor.
  - Satılabilir liste: `ledger.inventory`'de
    `count > equipped_count` olan eşyalar.
  - Ayrıntı metni seçili eşyanın modifier'larını ve şunlardan birini
    içeriyor: `"yuva boş → takılır"` / `"yuva dolu → çantaya"`.

- [ ] **Adım 1: Kalan testleri yaz** (`_test_shop_menu`)

```gdscript
func _test_shop_menu() -> void:
	section("Dükkân menüsü")
	GameState.new_game()
	GameState.enter_shop(&"test")
	var menu: ShopMenu = load("res://scenes/ui/shop_menu.tscn").instantiate()
	add_child(menu)
	await get_tree().process_frame
	var stock: Array[StringName] = [&"demir_kilic", &"kan_yuzugu"]
	UiEvents.shop_requested.emit(&"test", stock)
	await get_tree().process_frame
	_check("istekle açılıyor, stoktaki her eşyaya bir satır",
		menu.is_open() and menu.tab() == &"buy" and menu.rows().size() == 2)
	var sword := menu.row_for(&"demir_kilic")
	_check("altın yetmezken Al kapalı", sword.button().disabled)
	var price := GameState.ITEM_CATALOG.find(&"demir_kilic").price
	GameState.add_gold(price)
	await get_tree().process_frame
	_check("altın yetince Al açık; ayrıntı boş yuvaya takılacağını söylüyor",
		not sword.button().disabled and menu.details_text().contains("takılır"))
	sword.button().pressed.emit()
	sword.button().pressed.emit()
	await get_tree().process_frame
	_check("tek eşyalık altınla iki dokunuş tek alım yapıyor, altın eksiye düşmüyor",
		GameState.item_count(&"demir_kilic") == 1 and GameState.gold() == 0)
	_check("alınan kılıç kuşanıldı",
		GameState.ledger.equipped_in(Ledger.SLOT_WEAPON) == &"demir_kilic")
	GameState.collect("test/shop_extra", 0, 0, &"demir_kilic")
	menu.show_tab(&"sell")
	await get_tree().process_frame
	var sell := menu.row_for(&"demir_kilic")
	sell.button().pressed.emit()
	await get_tree().process_frame
	_check("Sat sekmesi fazla kopyayı satıyor, kuşanılanı satmıyor",
		GameState.item_count(&"demir_kilic") == 1 and GameState.gold() == GameState.sell_price(&"demir_kilic")
			and (menu.row_for(&"demir_kilic") == null or menu.row_for(&"demir_kilic").button().disabled))
	menu.close()
	GameState.exit_shop(&"test")
	menu.queue_free()
```

  - Stokta `demir_kilic` ya da `kan_yuzugu` yoksa `ITEM_CATALOG`'tan aynı
    yuva türünden iki eşya seç.
  - `world_test`'e:
    - Kampta tezgâhın önüne yürüyüp `interact` → `shop_requested` stokla
      geliyor.
    - Boş stoklu tezgâh görünmüyor ve `can_interact()` false.
    - Dokunmatik etkileşim düğmesi tezgâh yakınında görünüyor.

- [ ] **Adım 2: Çalıştır, kaldığını gör**
  - Komut: `.\test.ps1 -Only rpg_test`
  - Beklenen: BASARISIZ. `shop_menu.tscn` yok.

- [ ] **Adım 3: Tezgâh, satır ve menü sahnelerini yaz; `shrine.tscn`'ye
  tezgâhı ekle**
  - Tezgâhın alanı 70×80, `collision_mask = 2`. Görsel: iki Polygon2D
    (tahta ve tente).

- [ ] **Adım 4: Çalıştır, geçtiğini gör**
  - Komut: `.\test.ps1`
  - Beklenen: dört pakette `0 kaldı`.

- [ ] **Adım 5: Commit**
  - Mesaj: `feat: merchant counter and shop menu scene with buy and sell`

---

### Görev 7: Envanter yalnızca kuşanma için

**Dosyalar:**
- Değiştir: `scripts/ui/inventory_menu.gd`
  - Çıkanlar: `Tab.SHOP` ve `Tab.SHRINE`, `_fill_shop`, `_fill_shrine`,
    `_shop_stock`, `sell_selected`, `sell_button`, Sat düğmesi.
  - Sekme düğmeleri tek sekmede gizli.
  - `MenuPanel.GROUP`'a katılıyor.
  - `open()` `get_tree().paused` iken açılmıyor.
- Değiştir: `scripts/ui/pause_menu.gd`
  - `inventory_menu` grubu kontrolü kalkıyor, yalnızca `modal_menu`.
- Test: `tests/rpg_test.gd` (`_test_inventory_menu`), `tests/world_test.gd`
  (dokunmatik testindeki Sat kontrolü, pause testi)

**Arayüzler:**
- `InventoryMenu`'nün kalan API'si: `is_open`, `open`, `close`,
  `tab_names`, `rows`, `row_index`, `select_row`, `activate`, `message`,
  `paper_doll`, `select_slot`, `slot_filter`, `stat_lines`, `close_button`.

- [ ] **Adım 1: Testleri güncelle (kalan hale getir)**
  - rpg_test: tapınakta ve tezgâhta da
    `menu.tab_names() == PackedStringArray(["Envanter"])`.
  - Satış ve Tapınak sekmesi kontrolleri siliniyor. Bunlar Görev 5–6'da
    menülere taşındı.
  - Yeni kontrol: bir `MenuPanel` açıkken `menu.open()` açmıyor.
  - world_test: dokunmatik testinde `sell_button()` kontrolü yerine
    "envanterde Sat düğmesi yok, Kapat kapatıyor".

- [ ] **Adım 2: Çalıştır, kaldığını gör**
  - Komut: `.\test.ps1 -Only rpg_test`
  - Beklenen: BASARISIZ. Sekmeler hâlâ üç.

- [ ] **Adım 3: `inventory_menu.gd`'yi sadeleştir, pause menüsünün eski
  grup kontrolünü kaldır**

- [ ] **Adım 4: Çalıştır, geçtiğini gör**
  - Komut: `.\test.ps1`
  - Beklenen: dört pakette `0 kaldı`.

- [ ] **Adım 5: Commit**
  - Mesaj: `refactor: inventory menu handles equipment only, shop and shrine moved out`

---

### Görev 8: Sahnelere yerleştirme, görüntü, belgeler, APK

**Dosyalar:**
- Değiştir: `tools/scene_kit.py`
  - `ui()` şunları ekliyor:
    - `ShrineMenu` (`scenes/ui/shrine_menu.tscn` örneği);
    - `ShopMenu` (`scenes/ui/shop_menu.tscn` örneği);
    - mevcut `InventoryMenu`, `PauseMenu`, `TouchControls`.
- Yeniden üret: `python tools/gen_map.py`, `python tools/gen_sections.py`
- Değiştir: `docs/mimari.md`, `docs/rpg-mimari.md`, `README.md`
  - Tuş listesi: E tapınak menüsü ve dükkân; I envanter.
- Değiştir: `scripts/ui/pause_menu.gd` `KEYS_TEXT`
  - `E / ↑  tapınak menüsü, dükkân, sandık aç`
  - `I / Tab  envanter`
- Test: `tests/world_test.gd` (yeni `_test_scene_wiring()`)

- [ ] **Adım 1: Kalan testi yaz**

```gdscript
func _test_scene_wiring() -> void:
	section("Sahnelerde arayüz")
	var paths: Array[String] = ["res://scenes/levels/test_arena.tscn"]
	for zone in 3:
		for idx in 4:
			paths.append("res://scenes/levels/zones/z%d_s%d.tscn" % [zone + 1, idx + 1])
	var missing := PackedStringArray()
	for path in paths:
		var root: Node = load(path).instantiate()
		for name in ["UI/Hud", "ShrineMenu", "ShopMenu", "InventoryMenu", "PauseMenu"]:
			if root.get_node_or_null(NodePath(name)) == null:
				missing.append("%s:%s" % [path.get_file(), name])
		root.free()
	_check("kamp ve 12 kısmın her birinde HUD, Tapınak, Dükkân, Envanter, Pause var",
		missing.is_empty(), ", ".join(missing))
```

  - Tezgâhın tuzak ve portal alanına girmediğini test et: rpg_test'teki
    `sections.json` kontrollerinin yanına ekle. Her tapınak için
    `x+120 ± 35` aralığı, aynı kısımdaki tuzakların ve portalların x
    aralığıyla kesişmiyor. Kesişirse `gen_sections.py`'de tapınak
    düzlüğünü genişlet ve Ruling yaz.
  - Kısım dosya adları `scenes/levels/zones/` içindeki gerçek adlarla
    doğrulanır (z1_s1 … z3_s4).

- [ ] **Adım 2: Çalıştır, kaldığını gör**
  - Komut: `.\test.ps1 -Only world_test`
  - Beklenen: BASARISIZ. `ShrineMenu` ve `ShopMenu` eksik.

- [ ] **Adım 3: `scene_kit.ui()`'yi güncelle, sahneleri yeniden üret,
  belgeleri güncelle**

- [ ] **Adım 4: Çalıştır, geçtiğini gör; görüntüleri al**
  - Komut: `.\test.ps1`
  - Beklenen: dört pakette `0 kaldı`.
  - Görüntü:
    - `tests/preview/` altına `shrine_menu_preview.tscn` ve
      `shop_menu_preview.tscn` ekle. Açılışta isteği yayıp menüyü
      açıyorlar.
    - Her biri ve kamp için
      `godot_console --path . <sahne> --write-movie <scratchpad>/<ad>.png --fixed-fps 30 --quit-after 40`.
    - Görüntülere bak: yerleşim spec'teki çizimle uyuşuyor, yazılar
      taşmıyor, 1152×648'de ve 812×375 telefon oranında okunuyor
      (`--resolution 812x375`).
  - APK: `cmd.exe /c ".\export_apk.cmd"`
    - Beklenen: `build/grimcore-debug.apk` yeni tarihli.

- [ ] **Adım 5: Commit**
  - Kapsam: üretici, üretilen sahneler, önizlemeler, belgeler.
  - Mesaj: `feat: place HUD, shrine and shop menus in every level scene`
