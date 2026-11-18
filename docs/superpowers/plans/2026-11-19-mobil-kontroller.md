# Mobil Kontroller ve Küçük Hatalar (1. adım) — Uygulama Planı

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Hedef:** Telefonda oynanacak bir kontrol düzeni kurmak:
- Sol el: joystick ya da yön tuşları.
- Sağ el: kendi kümesi.
- Saldır düğmesi gerektiğinde etkileşimi üstleniyor.

Aynı adımda şunlar düzeliyor: yazı tipinde olmayan karakterler, telefonda
çıkan klavye yazıları, dash ve dükkân satırı seçimi.

**Mimari:**
- `TouchControls` genişliyor.
  - Hareket stili bir proje ayarından okunuyor.
  - Joystick ayrı bir `TouchJoystick` düğümü.
  - Saldır düğmesinin hangi eylemi bastığı her karede yeniden hesaplanıyor.
  - Eylemler yine gerçek `InputEventAction` olarak yayılıyor.
- Etkileşim yazıları `Interactable.touch_label()` ve
  `TouchControls.is_touch_device()` ile cihaza göre oluşuyor.

**Teknoloji:** Godot 4.7.2 (GL Compatibility), GDScript, Python üreticileri.

**Spec:** `docs/superpowers/specs/2026-11-18-mobil-kontroller-design.md`

## Genel kısıtlar

- Durum makinesinde yalnızca `scripts/player/states/dash_state.gd`
  değişiyor; `player.gd`'de yalnızca dash süre alanları. Başka oyuncu,
  savaş ya da düşman koduna dokunulmuyor.
- Önce test yazılıp kaldığı görülüyor, sonra kod. Her görev ayrı commit.
  Commit mesajları İngilizce ve `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>` ile bitiyor.
- Testler `.\test.ps1` (dört paket); tek paket için `-Only <ad>`.
- Bölüm sahneleri `python tools/gen_map.py` ve
  `python tools/gen_sections.py` ile yeniden üretiliyor.
- Yeni yazı tipi dosyası yok. Arayüzde yalnızca
  `ThemeDB.fallback_font`'ta olan karakterler.
- Bilgisayarda klavye yazıları ve tuşlar bugünkü gibi kalıyor.
- `main`'e birleştirme ve push yok. Alt ajan yok.

## İnceleme odağı

1. **Joystick takılması.** Joystick parmağı kalkınca ya da menü açılınca
   (oyun durur, katman gizlenir) `move_left` / `move_right` basılı
   kalmamalı. Test Görev 5'te.
2. **Sürüklenen parmak.** Joystick parmağı sağ kümeye kadar sürüklenirse
   sağdaki düğmeye basmamalı; joystick parmağı joystick'te kalır. Test
   Görev 5'te.
3. **Saldır düğmesinin eylemi.** Saldır'a basılıyken etkileşim koşulu
   değişirse basılı eylem değişmemeli, parmak kalkınca doğru eylem
   bırakılmalı. Test Görev 6'da.
4. **Ölü düşman.** Ölmüş (`is_dead`) ve solmakta olan bir düşman "yakında
   düşman" sayılmamalı. Sandık açılmalı. Test Görev 6'da.
5. **Bilgisayar yazıları.** Bilgisayarda (dokunmatik yok)
   "[E] Tapınak" yazısı ve pause'taki "Tuşlar" kalmalı. Test Görev 3'te.

---

### Task 1: Dash tek uzunluk

**Dosyalar:**
- Değiştir: `scripts/player/player.gd`
  - `dash_short_duration` ve `dash_long_duration` siliniyor.
  - Yerine `@export var dash_duration: float = 0.10` geliyor.
- Değiştir: `scripts/player/states/dash_state.gd`
  - `_elapsed >= player.dash_duration` olunca bitiyor.
  - Basılı tutmanın etkisi yok; sınıf yorumu güncelleniyor.
- Test: `tests/world_test.gd`
  - `_test_dash_lengths` güncelleniyor.
  - `_test_touch_controls` içindeki "uzun dash" kontrolü güncelleniyor.

- [ ] **Adım 1: Kalan testi yaz**
  - `_test_dash_lengths` içindeki ilk üç kontrol şunlarla değişiyor:

```gdscript
	var short := await _dash_distance(2)
	var held := await _dash_distance(40)
	_check("bas-bırak dash ~62 piksel", absf(short - 62.0) <= 12.0, "%.0f piksel" % short)
	_check("basılı tutmak dash'i uzatmıyor (aynı mesafe)", absf(held - short) <= 6.0,
		"bas-bırak %.0f, basılı %.0f" % [short, held])
```

  - Dokunmatik testteki kontrol: "dash düğmesine basılı tutmak uzun dash
    veriyor" (`end - start > 140.0`) yerine
    "dash düğmesine basılı tutmak normal dash veriyor"
    (`absf(end - start - 62.0) <= 12.0`).
  - Tamponlanmış dash kontrolü değişmiyor.

- [ ] **Adım 2: Çalıştır, kaldığını gör**
  - Komut: `.\test.ps1 -Only world_test`
  - Beklenen: "basılı tutmak dash'i uzatmıyor" KALDI (basılı ~174).

- [ ] **Adım 3: `player.gd` ve `dash_state.gd`'yi değiştir**
  - Başka bir yerde `dash_short_duration` / `dash_long_duration` geçiyorsa
    (`grep -rn` ile bak) `dash_duration`'a çevir.

- [ ] **Adım 4: Çalıştır, geçtiğini gör**
  - Komut: `.\test.ps1`
  - Beklenen: dört pakette `0 kaldı`.

- [ ] **Adım 5: Commit** — `feat: dash has a single length again, holding no longer extends it`

---

### Task 2: Yazı tipinde olmayan karakterler

**Dosyalar:**
- Test: `tests/world_test.gd`, yeni `_test_font_glyphs()` (`_test_scene_wiring`'den sonra çağrılıyor).
- Değiştir:
  - `scripts/ui/shop_menu.gd`, `scripts/ui/shop_row.gd`,
    `scripts/ui/shrine_menu.gd`, `scripts/ui/upgrade_row.gd`
  - `scenes/ui/shop_menu.tscn`, `scenes/ui/shrine_menu.tscn`
  - `scripts/ui/inventory_menu.gd`, `scripts/ui/pause_menu.gd`
  - `scripts/ui/touch_controls.gd`
  - `scripts/rpg/item_data.gd` (eksi işareti `−`, yazı tipinde yoksa `-`)
  - `scripts/ui/paper_doll.gd` (`…` yazı tipinde yoksa `...`)
  - `tools/gen_map.py`, `tools/gen_sections.py` (portal yazıları)
  - `tools/scene_kit.py` (kullanılmayan `HINTS` sabiti siliniyor)
- Yeniden üret: kamp ve 12 kısım.

**Arayüzler:**
- Üretir:
  - `TouchVisual.shape: StringName`: `&""` yazı, `&"left"` / `&"right"`
    çizilmiş üçgen.
  - Test yardımcısı `_missing_glyphs(text: String) -> String`: yazı tipinde
    olmayan karakterleri birleştirip döndürür.

**Değişim tablosu (spec):**

| Bugün | Yerine |
|---|---|
| ● | `altın` |
| ◈ | `ruh` |
| → | `›` (sol portal yazısında `‹`) |
| ↑ ↓ ← → (ipucu) | kelime |
| ◀ ▶ | `shape` ile çizilmiş üçgen |

- [ ] **Adım 1: Kalan testi yaz**

```gdscript
## Arayüzde ve dünyadaki yazılarda yazı tipinde olmayan karakter yok
## (web'de ve telefonda boş kutu olarak çıkıyorlar).
func _test_font_glyphs() -> void:
	section("Yazı tipi")
	var bad := PackedStringArray()
	var texts: Array[String] = []
	# Arayüz sahneleri, içerikleri dolu olarak
	var shop: ShopMenu = load("res://scenes/ui/shop_menu.tscn").instantiate()
	var shrine: ShrineMenu = load("res://scenes/ui/shrine_menu.tscn").instantiate()
	var inventory := InventoryMenu.new()
	var pause := CanvasLayer.new()
	pause.set_script(load("res://scripts/ui/pause_menu.gd"))
	var touch := CanvasLayer.new()
	touch.set_script(load("res://scripts/ui/touch_controls.gd"))
	var hud: Control = load("res://scenes/ui/hud.tscn").instantiate()
	for node in [shop, shrine, inventory, pause, touch, hud]:
		add_child(node)
	await _step(2)
	GameState.enter_shop(&"glyph")
	GameState.enter_shrine(&"glyph")
	var stock: Array[StringName] = []
	for item in GameState.ITEM_CATALOG.items:
		stock.append(item.id)
		GameState.collect("test/glyph_%s" % item.id, 0, 0, item.id)
	UiEvents.shop_requested.emit(&"glyph", stock)
	await _step(2)
	for item in GameState.ITEM_CATALOG.items:
		shop.select(item.id)
		texts.append(shop.details_text())
		texts.append(item.summary())
	shop.show_tab(&"sell")
	await _step(2)
	shop.close()
	UiEvents.shrine_menu_requested.emit(&"glyph", SELF_SCENE)
	await _step(2)
	_collect_texts(shrine, texts)
	shrine.close()
	_collect_texts(shop, texts)
	inventory.open()
	_collect_texts(inventory, texts)
	texts.append_array(inventory.stat_lines())
	inventory.close()
	texts.append(pause.KEYS_TEXT)
	_collect_texts(pause, texts)
	_collect_texts(hud, texts)
	for visual in touch.get_children():
		if &"text" in visual:
			texts.append(visual.text)
	# Dünya: portal ve kısım yazıları, etkileşim yazıları
	for path in ["res://scenes/levels/test_arena.tscn", "res://scenes/levels/zones/z1_s1.tscn",
			"res://scenes/levels/zones/z1_s4.tscn", "res://scenes/levels/zones/z3_s4.tscn"]:
		var root: Node = load(path).instantiate()
		_collect_texts(root, texts)
		root.free()
	for scene in ["res://scenes/world/chest.tscn", "res://scenes/world/shrine.tscn",
			"res://scenes/world/shop_counter.tscn"]:
		var spot: Interactable = load(scene).instantiate()
		texts.append(spot.prompt_text())
		spot.free()
	for text in texts:
		var missing := _missing_glyphs(text)
		if not missing.is_empty():
			bad.append("'%s' ← %s" % [text.substr(0, 40), missing])
	_check("arayüz ve dünya yazılarında yazı tipinde olmayan karakter yok",
		bad.is_empty(), " | ".join(bad))
	GameState.exit_shop(&"glyph")
	GameState.exit_shrine(&"glyph")
	get_tree().paused = false
	for node in [shop, shrine, inventory, pause, touch, hud]:
		node.queue_free()
	await _step(2)


func _collect_texts(node: Node, out: Array[String]) -> void:
	if node is Label or node is Button:
		out.append(node.text)
	for child in node.get_children():
		_collect_texts(child, out)


func _missing_glyphs(text: String) -> String:
	var font := ThemeDB.fallback_font
	var missing := ""
	for i in text.length():
		var code := text.unicode_at(i)
		if code > 32 and code != 10 and not font.has_char(code) and not missing.contains(text[i]):
			missing += text[i]
	return missing
```

  - `GameState.new_game()` çağrısı testin başında. Testin kendi kaydı izole
    (`isolate_save`).

- [ ] **Adım 2: Çalıştır, kaldığını gör**
  - Komut: `.\test.ps1 -Only world_test`
  - Beklenen: KALDI, ayrıntıda ● ◈ → ↑ ◀ ▶ gibi karakterler.

- [ ] **Adım 3: Tablodaki değişiklikleri yap, sahneleri yeniden üret**
  - Para birimi metinleri:
    - Fiyat `"%d altın"`, satış düğmesi `"Sat %d altın"`.
    - Yükseltme düğmesi `"Yükselt %d ruh"`.
    - Başlıklar `"%d altın"` / `"%d ruh"`.
  - Değer oku: `"%s › %s"`.
  - Ayrıntı: `"yuva boş › takılır"` / `"yuva dolu › çantaya"`.
    `ShopMenu` testleri `contains("takılır")` / `contains("çantaya")` ile
    bakıyor, değişmiyor.
  - Envanter ipucu (Görev 3'te telefon için ayrıca değişecek):
    `"yukarı/aşağı seç   Enter/E kuşan · çıkar   siluette yuvaya dokun: süz   I/Esc kapat"`.
  - Pause `KEYS_TEXT`:
    - `"A / D  ·  sol/sağ ok"`
    - `"E / yukarı ok"`
  - Dokunmatik oklar `shape` ile çiziliyor:
    - Üçgen, yarıçapın %40'ı.
    - Yazısı boş.

- [ ] **Adım 4: Çalıştır, geçtiğini gör** — `.\test.ps1` → dört pakette `0 kaldı`.

- [ ] **Adım 5: Commit** — `fix: no UI text uses glyphs missing from the built-in font`

---

### Task 3: Telefonda klavye yazısı yok

**Dosyalar:**
- Değiştir: `scripts/ui/touch_controls.gd`
  - `static func is_touch_device() -> bool` ekleniyor:
    `DisplayServer.is_touchscreen_available()` ya da
    `grimcore/force_touch_controls`.
  - `visible_on_this_device()` bunu çağırıyor.
- Değiştir: `scripts/world/interactable.gd`
  - `func touch_label() -> String` ekleniyor (varsayılan `"Etkileşim"`).
  - `prompt_text()` varsayılanı `touch_label()`.
  - `refresh_prompt()`: dokunmatikte `prompt_text()`, değilse
    `"[E] " + prompt_text()`.
- Değiştir: `scripts/world/chest.gd`, `shrine.gd`, `shop_counter.gd`
  - `touch_label()` sırasıyla `"Aç"`, `"Tapınak"`, `"Dükkân"`.
  - `prompt_text()` override'ları siliniyor.
- Değiştir: `scenes/world/chest.tscn`, `scenes/world/shrine.tscn`
  - Prompt etiketlerinin varsayılan metni tuşsuz.
- Değiştir: `scripts/ui/inventory_menu.gd`
  - `_hint_text()` dokunmatikte:
    `"Eşyaya dokun: kuşan · çıkar    Siluette yuvaya dokun: süz"`.
  - Değilse Görev 2'deki satır.
- Değiştir: `scripts/ui/pause_menu.gd`
  - "Tuşlar" düğmesi dokunmatikte gizli.
  - Erişim için `func keys_button() -> Button` ekleniyor.
- Test: `tests/world_test.gd`, yeni `_test_touch_texts()`.

**Arayüzler:**
- Üretir:
  - `TouchControls.is_touch_device() -> bool` (static).
  - `Interactable.touch_label() -> String`.
  - `Interactable.prompt_label() -> Label`: test için, `_prompt`'u döndürür.
  - `PauseMenu.keys_button() -> Button`.
  - `InventoryMenu.hint_text() -> String`: `_hint_text`'in herkese açık
    sarmalayıcısı.

- [ ] **Adım 1: Kalan testi yaz**

```gdscript
func _test_touch_texts() -> void:
	section("Telefon yazıları")
	await _place(0.0)
	var shrine := load("res://scenes/world/shrine.tscn").instantiate() as Shrine
	shrine.shrine_id = &"yazi_test"
	shrine.position = Vector2(0.0, 0.0)
	_world.add_child(shrine)
	await _step(5)
	ProjectSettings.set_setting(&"grimcore/force_touch_controls", false)
	shrine.refresh_prompt()
	var desktop := shrine.prompt_label().text
	ProjectSettings.set_setting(&"grimcore/force_touch_controls", true)
	shrine.refresh_prompt()
	var phone := shrine.prompt_label().text
	_check("tapınak yazısı bilgisayarda '[E] Tapınak', telefonda 'Tapınak'",
		desktop == "[E] Tapınak" and phone == "Tapınak", "'%s' / '%s'" % [desktop, phone])
	var inventory := InventoryMenu.new()
	add_child(inventory)
	await _step(1)
	var hint := inventory.hint_text()
	_check("envanter ipucu telefonda tuşsuz",
		not hint.contains("Enter") and not hint.contains("Esc") and hint.contains("dokun"), hint)
	var pause := CanvasLayer.new()
	pause.set_script(load("res://scripts/ui/pause_menu.gd"))
	add_child(pause)
	await _step(1)
	_check("pause'ta Tuşlar telefonda gizli", not pause.keys_button().visible)
	ProjectSettings.set_setting(&"grimcore/force_touch_controls", false)
	var pause_desktop := CanvasLayer.new()
	pause_desktop.set_script(load("res://scripts/ui/pause_menu.gd"))
	add_child(pause_desktop)
	await _step(1)
	_check("bilgisayarda Tuşlar görünüyor", pause_desktop.keys_button().visible)
	for node in [shrine, inventory, pause, pause_desktop]:
		node.queue_free()
	await _step(2)
```

  - Telefon tespiti testte `force_touch_controls` ile yapılıyor.
    `is_touch_device()` her çağrıda ayarı yeniden okuyor; önbelleğe
    alınmıyor.

- [ ] **Adım 2: Çalıştır, kaldığını gör**
  - Komut: `.\test.ps1 -Only world_test`
  - Beklenen: `prompt_label` / `hint_text` / `keys_button` tanımsız
    (SCRIPT ERROR).

- [ ] **Adım 3: Değişiklikleri yap**
  - `_test_font_glyphs` dünya nesnelerinin `prompt_text()`'ini zaten
    okuyor; tuşsuz metin onu da geçirir.
  - Mevcut testlerde `"[E]"` beklentisi varsa (`grep -rn "\[E\]" tests`)
    güncelle.

- [ ] **Adım 4: Çalıştır, geçtiğini gör** — `.\test.ps1` → `0 kaldı`.

- [ ] **Adım 5: Commit** — `feat: no keyboard hints on touch devices`

---

### Task 4: Sağ el kümesi, sağ üst ve yön tuşu modu

**Dosyalar:**
- Değiştir: `scripts/ui/touch_controls.gd`
- Test: `tests/world_test.gd` (`_test_touch_controls` başı ve
  `TOUCH_ACTIONS`)

**Arayüzler:**
- Üretir:
  - `const MOVE_STYLE_SETTING := &"grimcore/touch_move_style"`
  - `func move_style() -> StringName`: `&"joystick"` ya da `&"dpad"`;
    ayar yoksa ya da tanınmıyorsa `&"joystick"`.
  - `func rebuild() -> void`: düğmeleri ayara göre yeniden kurar. Test ve
    2. adımdaki Ayarlar için.
  - `button_for(action) -> TouchVisual`: yoksa null. Dpad modunda
    `move_left` / `move_right` var, joystick modunda yok. `interact` hiç yok.
- `project.godot`: `[grimcore]` altına
  `touch_move_style="joystick"` ve bir açıklama satırı.
- `LAYOUT` (köşeden uzaklık, 1152×648 tabanı):

| Eylem | Yazı | Yarıçap | Köşe | Uzaklık |
|---|---|---|---|---|
| attack | Saldır | 70 | br | (105, 105) |
| jump | Zıpla | 54 | br | (250, 80) |
| dash | Dash | 48 | br | (235, 205) |
| shoot | Yan el | 48 | br | (100, 240) |
| heal | İksir | 40 | br | (340, 175) |
| pause | II | 40 | tr | (60, 120) |
| inventory | Çanta | 40 | tr | (160, 120) |
| move_left (dpad) | — | 62 | bl | (95, 100) |
| move_right (dpad) | — | 62 | bl | (240, 100) |

- Saydamlık: dolgu 0.10 (basılı 0.26), kenar 0.45.

- [ ] **Adım 1: Kalan testi yaz**
  - `TOUCH_ACTIONS`'tan `&"interact"` çıkıyor.
  - Testin başında
    `ProjectSettings.set_setting(TouchControls.MOVE_STYLE_SETTING, "dpad")`
    ve `touch.rebuild()`. Mevcut ok ve sürükleme testleri yön tuşu modunda
    çalışmaya devam ediyor.
  - Çakışma kontrolünde en küçük çap `≥ 80`.
  - Yeni kontroller:

```gdscript
	_check("ayrı etkileşim düğmesi yok", touch.button_for(&"interact") == null)
	var heal_at: Vector2 = touch.button_for(&"heal").position
	var gap := minf(heal_at.distance_to(touch.button_for(&"pause").position),
		heal_at.distance_to(touch.button_for(&"inventory").position))
	_check("İksir sağ el kümesinde, Menü ve Çanta'dan en az 150 px uzak", gap >= 150.0,
		"%.0f px" % gap)
	var view := get_viewport().get_visible_rect().size
	var right_ok := true
	for action in [&"attack", &"jump", &"dash", &"shoot", &"heal"]:
		var at: Vector2 = touch.button_for(action).position
		right_ok = right_ok and at.x > view.x * 0.6 and at.y > view.y * 0.45
	_check("Saldır, Zıpla, Dash, Yan el, İksir sağ altta", right_ok)
	ProjectSettings.set_setting(TouchControls.MOVE_STYLE_SETTING, "joystick")
	touch.rebuild()
	_check("joystick modunda ok düğmeleri yok",
		touch.button_for(&"move_left") == null and touch.button_for(&"move_right") == null)
	ProjectSettings.set_setting(TouchControls.MOVE_STYLE_SETTING, "dpad")
	touch.rebuild()
```

  - Etkileşim düğmesinin görünürlüğünü test eden mevcut kontrol
    ("etkileşim düğmesi yalnızca sandık ya da tapınak yakınında görünüyor")
    Görev 6'ya kadar çıkarılıyor. Görev 6, Saldır düğmesinin yazısıyla
    yerine yenisini koyuyor.

- [ ] **Adım 2: Çalıştır, kaldığını gör**
  - Komut: `.\test.ps1 -Only world_test`
  - Beklenen: `MOVE_STYLE_SETTING` / `rebuild` tanımsız.

- [ ] **Adım 3: `touch_controls.gd`'yi yeniden düzenle**
  - Düğmeler `rebuild()` ile `LAYOUT`'tan kuruluyor; dpad girdileri
    yalnızca dpad modunda.
  - `_release_all` rebuild'den önce çağrılıyor.
  - Etkileşim düğmesi ve `_process` içindeki etkileşim görünürlüğü
    kalkıyor.
  - Sınıf yorumu yeni düzeni anlatıyor.

- [ ] **Adım 4: Çalıştır, geçtiğini gör** — `.\test.ps1` → `0 kaldı`.

- [ ] **Adım 5: Commit** — `feat: right-hand touch cluster, spaced menu buttons, dpad as an option`

---

### Task 5: Yüzen joystick

**Dosyalar:**
- Oluştur: `scripts/ui/touch_joystick.gd` (`class_name TouchJoystick extends Node2D`)
- Değiştir: `scripts/ui/touch_controls.gd`
  - Joystick modunda bir `TouchJoystick` çocuğu kuruluyor.
  - Dokunuşlar önce joystick'e soruluyor.
- Test: `tests/world_test.gd`, yeni `_test_joystick()` (`_test_touch_controls`'dan sonra)

**Arayüzler:**
- `TouchJoystick`:
  - `const BASE_RADIUS := 90.0`
  - `const KNOB_RADIUS := 40.0`
  - `const DEAD_ZONE := 0.25`
  - `var zone: Rect2`: `TouchControls` her yerleşimde atıyor; görünür
    alanın sol %40'ı, alt %65'i.
  - `var home: Vector2`: boştayken tabanın yeri; sol alttan (150, 150).
  - `func press(index: int, at: Vector2) -> bool`: bölgedeyse ve boşsa
    parmağı sahiplenir.
  - `func drag(index: int, at: Vector2) -> void`
  - `func release(index: int) -> void`
  - `func owns(index: int) -> bool`
  - `func direction() -> int`: -1, 0 ya da 1.
  - `signal direction_changed(direction: int)`
- `TouchControls`:
  - `func joystick() -> TouchJoystick`: dpad modunda null.
  - `direction_changed` geldiğinde eski yön bırakılıyor, yeni yön basılıyor
    (`_send`).
  - `_release_all` joystick'i de bırakıyor.
  - Görünürlük kapanınca (oyun durdu) joystick bırakılıyor.

- [ ] **Adım 1: Kalan testi yaz**

```gdscript
func _test_joystick() -> void:
	section("Joystick")
	ProjectSettings.set_setting(&"grimcore/force_touch_controls", true)
	ProjectSettings.set_setting(TouchControls.MOVE_STYLE_SETTING, "joystick")
	var touch := CanvasLayer.new()
	touch.set_script(load("res://scripts/ui/touch_controls.gd"))
	add_child(touch)
	await _step(2)
	var stick: TouchJoystick = touch.joystick()
	var view := get_viewport().get_visible_rect().size
	var at := Vector2(view.x * 0.2, view.y * 0.7)
	_touch(3, at, true)
	await _step(1)
	_drag(3, at + Vector2(60, 0))
	await _step(1)
	_check("joystick sağa sürüklenince sağa yürüyor",
		Input.is_action_pressed(&"move_right") and not Input.is_action_pressed(&"move_left"))
	_drag(3, at + Vector2(10, 0))
	await _step(1)
	_check("ölü bölgeye dönünce bırakılıyor", not Input.is_action_pressed(&"move_right"))
	_drag(3, at + Vector2(-70, 0))
	await _step(1)
	_check("sola geçince sol basılı, sağ bırakılmış",
		Input.is_action_pressed(&"move_left") and not Input.is_action_pressed(&"move_right"))
	_drag(3, at + Vector2(0, -80))
	await _step(1)
	_check("dikey sapma bir şey basmıyor",
		not Input.is_action_pressed(&"move_left") and not Input.is_action_pressed(&"move_right"))
	_drag(3, Vector2(view.x - 105, view.y - 105))
	await _step(1)
	_check("joystick parmağı Saldır'a kayınca saldırmıyor, sağa yürüyor",
		not Input.is_action_pressed(&"attack") and Input.is_action_pressed(&"move_right"))
	_touch(3, Vector2(view.x - 105, view.y - 105), false)
	await _step(1)
	_check("parmak kalkınca hepsi bırakılıyor",
		not Input.is_action_pressed(&"move_left") and not Input.is_action_pressed(&"move_right"))
	_touch(4, Vector2(view.x * 0.5, view.y * 0.2), true)
	await _step(1)
	_check("bölge dışındaki dokunuş joystick açmıyor", stick.direction() == 0 and not stick.owns(4))
	_touch(4, Vector2(view.x * 0.5, view.y * 0.2), false)
	# Menü açılırken basılı joystick bırakılıyor.
	_touch(5, at, true)
	_drag(5, at + Vector2(70, 0))
	await _step(1)
	get_tree().paused = true
	await get_tree().process_frame
	await get_tree().process_frame
	_check("oyun durunca joystick bırakılıyor", not Input.is_action_pressed(&"move_right"))
	get_tree().paused = false
	_touch(5, at, false)
	ProjectSettings.set_setting(TouchControls.MOVE_STYLE_SETTING, "dpad")
	ProjectSettings.set_setting(&"grimcore/force_touch_controls", false)
	touch.queue_free()
	await _step(2)


func _drag(index: int, at: Vector2) -> void:
	var event := InputEventScreenDrag.new()
	event.index = index
	event.position = get_viewport().get_final_transform() * at
	Input.parse_input_event(event)
```

- [ ] **Adım 2: Çalıştır, kaldığını gör**
  - Komut: `.\test.ps1 -Only world_test`
  - Beklenen: `TouchJoystick` tanımsız.

- [ ] **Adım 3: `touch_joystick.gd`'yi yaz, `TouchControls`'a bağla**
  - Görünüm:
    - Taban: yarı saydam halka (çizgi 0.35).
    - Topuz: dolu daire (0.30); basılıyken 0.45.
    - Boşta taban `home`'da, saydamlığı yarı.
  - `_input` sırası:
    - `ScreenTouch` pressed: önce `joystick.press()`; sahiplenmediyse
      düğmeler.
    - `ScreenDrag`: joystick'in parmağıysa `drag()`; değilse bugünkü düğme
      kaydırma mantığı.
    - Released: joystick'in parmağıysa `release()`.

- [ ] **Adım 4: Çalıştır, geçtiğini gör** — `.\test.ps1` → `0 kaldı`.

- [ ] **Adım 5: Commit** — `feat: floating touch joystick for movement`

---

### Task 6: Saldır düğmesi etkileşimi üstleniyor

**Dosyalar:**
- Değiştir: `scripts/ui/touch_controls.gd`
- Test: `tests/world_test.gd`, `_test_touch_controls` içinde sandık bölümü yeniden yazılıyor.

**Arayüzler:**
- `TouchControls`:
  - `func attack_action() -> StringName`: şu an Saldır'a basılırsa
    yayılacak eylem, `&"attack"` ya da `&"interact"`.
  - `const ENEMY_NEAR := Vector2(320, 200)`
  - Saldır'ın yazısı: `attack_action() == &"interact"` iken etkileşimdeki
    nesnenin `touch_label()`'ı, değilse `"Saldır"`.
  - Basılan parmak eylemini (`_fingers[index]`) kalkana kadar tutuyor.
    `_action_at` Saldır düğmesi için `attack_action()` döndürüyor; yeniden
    hesaplama yalnızca yeni basışta oluyor.
- Etkileşim koşulu:
  - Oyuncu `can_interact()` olan bir `Interactable`'ın içinde (`player_inside`).
  - `Enemy.GROUP`'ta `not is_dead` olan ve oyuncuya
    `absf(dx) < 320 and absf(dy) < 200` mesafede düşman yok.

- [ ] **Adım 1: Kalan testi yaz**
  - Bugünkü "etkileşim düğmesi yalnızca sandık ya da tapınak yakınında"
    bölümünün yerine:

```gdscript
	var attack_button: TouchVisual = touch.button_for(&"attack")
	await _place(0.0)
	await _step(5)
	var far_label := attack_button.text
	var chest := load("res://scenes/world/chest.tscn").instantiate() as Chest
	chest.persist_id = "test/touch_chest"
	chest.position = _player.global_position
	_world.add_child(chest)
	await _step(5)
	_check("sandığın önünde Saldır 'Aç' oluyor, uzakta 'Saldır'",
		far_label == "Saldır" and attack_button.text == "Aç" and touch.attack_action() == &"interact",
		"'%s' / '%s'" % [far_label, attack_button.text])
	_touch(0, attack_button.global_position, true)
	await _step(2)
	var attacked := _player.state_machine.current_state.name == &"Attack"
	_touch(0, attack_button.global_position, false)
	await _step(2)
	_check("Saldır'a dokunmak sandığı açıyor, vurmuyor",
		GameState.has_flag("test/touch_chest") and not attacked)
	var foe := _spawn_enemy_near(_player.global_position + Vector2(150, 0))
	await _step(3)
	_check("düşman yakınken Saldır vuruyor", touch.attack_action() == &"attack"
		and attack_button.text == "Saldır")
	foe.die()
	await _step(2)
	_check("ölü düşman yakında sayılmıyor", touch.attack_action() == &"interact" or not chest.can_interact())
	chest.queue_free()
```

  - `_spawn_enemy_near(at: Vector2) -> Enemy`: world_test'te bir düşman
    kurulumu varsa onu kullan. Yoksa `scenes/enemies/enemy.tscn`'yi
    `z1_kemik_asker` verisiyle kur, `spawn_id = "test/near"`.
  - Açılmış sandık `can_interact()` false döndürdüğü için son kontrol
    ikisini de kabul ediyor.
  - Ölü düşman kontrolü için açılmamış ikinci bir sandık kullanmak daha
    keskin: yeni bir `test/touch_chest_2` sandığı aynı yere koy, düşmanı
    `die()` ile öldür, `attack_action() == &"interact"` bekle.
  - Basılı tutulan eylemin değişmemesi: Saldır'a sandıkta bas (interact),
    basılıyken düşmanı yaklaştır. `Input.is_action_pressed(&"attack")`
    false kalmalı. Bırakınca `interact` bırakılmış olmalı.

- [ ] **Adım 2: Çalıştır, kaldığını gör**
  - Komut: `.\test.ps1 -Only world_test`
  - Beklenen: `attack_action` tanımsız.

- [ ] **Adım 3: `touch_controls.gd`'ye ekle**
  - `_process`'te her kare Saldır'ın yazısı güncelleniyor; `TouchVisual`
    yeniden çiziliyor.

- [ ] **Adım 4: Çalıştır, geçtiğini gör** — `.\test.ps1` → `0 kaldı`.

- [ ] **Adım 5: Commit** — `feat: attack button interacts with chests, shrines and shops when no enemy is near`

---

### Task 7: Dükkânda satıra dokununca seçim

**Dosyalar:**
- Değiştir: `scripts/ui/shop_row.gd`
  - `gui_input`'ta sol fare tıklaması ya da dokunuş basılıyken
    `focused.emit(item_id)`.
  - `mouse_filter = STOP` (satır kökü).
- Test: `tests/rpg_test.gd`, `_test_shop_menu` sonuna.

- [ ] **Adım 1: Kalan testi yaz**

```gdscript
	# (menü kapanmadan önce, satın al sekmesinde)
	menu.show_tab(&"buy")
	await get_tree().process_frame
	var ring := menu.row_for(&"kan_yuzugu")
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	ring.gui_input.emit(click)
	await get_tree().process_frame
	_check("parası yetmeyen eşyanın satırına dokununca ayrıntısı görünüyor",
		menu.details_text().begins_with(GameState.ITEM_CATALOG.find(&"kan_yuzugu").display_name),
		menu.details_text())
```

  - `gui_input.emit` sinyali tetikliyor, `_gui_input` sanal fonksiyonunu
    değil. Bu yüzden satır `gui_input.connect(_on_row_input)` ile dinliyor.

- [ ] **Adım 2: Çalıştır, kaldığını gör**
  - Komut: `.\test.ps1 -Only rpg_test`
  - Beklenen: KALDI (ayrıntı başka eşyada).

- [ ] **Adım 3: `shop_row.gd`'ye ekle**

- [ ] **Adım 4: Çalıştır, geçtiğini gör** — `.\test.ps1` → `0 kaldı`.

- [ ] **Adım 5: Commit** — `fix: tapping a shop row shows that item's details`

---

### Task 8: Web ve APK, telefon görünümünde deneme, belgeler

**Dosyalar:**
- Değiştir: `README.md`
  - Telefon kontrolleri bölümü.
  - Dash tablo satırı.
  - Test sayıları.
- Değiştir: `docs/mimari.md`: dokunmatik kontroller paragrafı.

- [ ] **Adım 1: Dışa aktar**
  - `cmd.exe /c ".\export_web.cmd"` ve `cmd.exe /c ".\export_apk.cmd"`.
  - Beklenen: çıkış 0, `build/web/index.html` ve
    `build/grimcore-debug.apk` yeni tarihli.

- [ ] **Adım 2: Tarayıcıda telefon görünümünde dene**
  - Ortam: `grimcore-web` sunucusu, sekme 740×360 (dokunmatik emülasyon),
    JS ile `TouchEvent`.
  - Denenecekler:
    - Yeni oyun.
    - Joystick ile sağa ve sola yürüme; parmak kalkınca duruyor mu.
    - Zıplarken yürüme.
    - Sandığın önünde Saldır'ın "Aç" olması ve sandığı açması.
    - Tapınakta "Tapınak", tezgâhta "Dükkân".
    - Dükkânda satıra dokunma.
    - İksir.
    - Menü (II) ve Çanta.
    - 1-1'e geçiş, kısa bir koşu.
  - Her biri için bir ekran görüntüsü.
  - Ok, para ya da ruh yerine boş kutu var mı diye bak.
  - Konsolda hata var mı diye bak.

- [ ] **Adım 3: Belgeleri güncelle** — `.\test.ps1` → `0 kaldı`.

- [ ] **Adım 4: Commit** — `docs: mobile controls in README and architecture notes`
