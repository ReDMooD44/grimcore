extends TestKit

## Dünya testi: portallar, karartma, tapınak dizini, kısım saati ve
## tuzaklar. Ekransız, kendi küçük dünyasını kodla kuruyor; sahne
## değişimi kapalı (isolate_save), portal yalnızca yolculuk ister.

const PLAYER_SCENE := "res://scenes/player/player.tscn"
const PORTAL_SCENE := "res://scenes/world/portal.tscn"
const SELF_SCENE := "res://tests/world_test.tscn"
const ENEMY_SCENE := "res://scenes/enemies/enemy.tscn"
const GRUNT := "res://data/enemies/z1_kemik_asker.tres"
const FIRE_SCENE := "res://scenes/traps/fire_statue.tscn"
const LAUNCHER_SCENE := "res://scenes/traps/arrow_launcher.tscn"
const CRUSHER_SCENE := "res://scenes/traps/crusher.tscn"
const PENDULUM_SCENE := "res://scenes/traps/pendulum_blade.tscn"
const WATER_SCENE := "res://scenes/traps/poison_water.tscn"
const FALLING_SCENE := "res://scenes/traps/falling_platform.tscn"
const MOVING_SCENE := "res://scenes/traps/moving_platform.tscn"

var _world: Node2D = null
var _player: Player = null
var _travels: Array = []


func _ready() -> void:
	isolate_save()
	print("")
	print("Grimcore dünya testi")
	_build_world()
	GameState.travel_requested.connect(func(path: String, portal: StringName) -> void:
		_travels.append([path, portal]))
	await _step(20)

	await _test_portal_walk_in()
	await _test_arrival_guard()
	await _test_travel_locks_player()
	await _test_travel_writes_nothing()
	await _test_kills_survive_travel()
	await _test_boss_exit_locked()
	_test_old_checkpoint_redirect()
	_test_section_clock_line()

	await _test_fire_statue()
	await _test_arrow_crosses_section()
	await _test_shield_blocks_arrow()
	await _test_crusher()
	await _test_pendulum()
	_test_trap_damage_by_zone()

	await _test_poison_water()
	await _test_antidote_in_water()
	await _test_falling_platform()
	await _test_safe_ground_ignores_falling_platform()
	await _test_safe_ground_skips_edges()
	await _test_arena_gate()
	await _test_arena_portal()
	await _test_small_fixes()
	await _test_platform_does_not_respawn_inside_player()
	await _test_moving_platform()

	await _test_shield_does_not_stop_blade()
	await _test_dash_lengths()

	await _test_pause_menu()
	await _test_game_menu()
	await _test_menu_panel()
	await _test_ui_events()
	await _test_shop_counter()
	_test_scene_wiring()
	_test_map_geometry()
	await _test_font_glyphs()
	await _test_touch_texts()
	await _test_hud()
	await _test_touch_controls()
	await _test_joystick()
	await _test_dev_console()
	await _test_settings()
	await _test_layout_editor()
	await _test_settings_tab()
	await _test_map()

	finish()


# ---------------------------------------------------------------------------
# Arayüz: olay kanalı
# ---------------------------------------------------------------------------

## Kamp ve 12 kısım: arayüz sahneleri yerinde, her tapınağın tezgâhı
## tuzak, portal ve sandıkla çakışmıyor.
func _test_scene_wiring() -> void:
	section("Sahnelerde arayüz")
	var paths: Array[String] = ["res://scenes/levels/test_arena.tscn"]
	for zone in 3:
		for idx in 4:
			paths.append("res://scenes/levels/zones/z%d_s%d.tscn" % [zone + 1, idx + 1])
	var missing := PackedStringArray()
	var clashes := PackedStringArray()
	var counters := 0
	var bad_stock := PackedStringArray()
	for path in paths:
		var root: Node = load(path).instantiate()
		for node_path in ["UI/Hud", "ShrineMenu", "ShopMenu", "GameMenu", "TouchControls"]:
			if root.get_node_or_null(NodePath(node_path)) == null:
				missing.append("%s:%s" % [path.get_file(), node_path])
		var blockers: Array[Node2D] = []
		var shrines: Array[Shrine] = []
		_collect_wiring(root, blockers, shrines)
		for shrine in shrines:
			var counter := shrine.get_node_or_null(^"ShopCounter") as Node2D
			if counter == null:
				missing.append("%s:%s/ShopCounter" % [path.get_file(), shrine.name])
				continue
			counters += 1
			var stock: Array[StringName] = shrine.shop_stock
			var stock_ok := stock.size() >= 3
			# Kamp ve bölge başı dükkânları bugünkü stoğunu koruyor (spec).
			var named := shrine.shrine_id in [&"arena_start", &"batik_kale", &"kul_tapinagi"]
			for item_id in stock:
				var item := GameState.ITEM_CATALOG.find(item_id)
				stock_ok = stock_ok and item != null and (named or item.rarity < ItemData.Rarity.EPIC)
			if not stock_ok:
				bad_stock.append("%s(%d)" % [shrine.shrine_id, stock.size()])
			var cx := _x_in(counter, root)
			for blocker in blockers:
				if absf(_x_in(blocker, root) - cx) < 35.0 + 40.0:
					clashes.append("%s:%s~%s" % [path.get_file(), shrine.name, blocker.name])
		root.free()
	_check("kamp ve 12 kısmın her birinde HUD, Tapınak, Dükkân, oyun menüsü, dokunmatik var",
		missing.is_empty(), ", ".join(missing))
	_check("her tapınakta pazar: en az 3 eşya, hepsi katalogda, epik ve efsanevi yok",
		bad_stock.is_empty(), ", ".join(bad_stock))
	_check("37 tapınağın 37 tezgâhı var, hiçbiri tuzak, portal ya da sandıkla çakışmıyor",
		counters == 37 and clashes.is_empty(), "tezgâh=%d, çakışma=%s" % [counters, ", ".join(clashes)])


func _collect_wiring(node: Node, blockers: Array[Node2D], shrines: Array[Shrine]) -> void:
	if node is Shrine:
		shrines.append(node)
	elif node is Node2D and (node.scene_file_path.begins_with("res://scenes/traps/")
			or node.scene_file_path == "res://scenes/world/portal.tscn"
			or node.scene_file_path == "res://scenes/world/chest.tscn"):
		blockers.append(node)
	for child in node.get_children():
		_collect_wiring(child, blockers, shrines)


## Haritanın geometrisi: zehirli su üstünde durulan zeminlere taşmıyor.
func _test_map_geometry() -> void:
	section("Harita geometrisi")
	var wet := PackedStringArray()
	var idle := PackedStringArray()
	var platform_enemies := 0
	for zone in 3:
		for idx in 4:
			var path := "res://scenes/levels/zones/z%d_s%d.tscn" % [zone + 1, idx + 1]
			var root: Node = load(path).instantiate()
			var waters: Array[Rect2] = []
			var floors: Array[Dictionary] = []
			_collect_geometry(root, root, waters, floors)
			for water in waters:
				for floor in floors:
					var top: float = floor.top
					var x0: float = floor.x0 + 1.0
					var x1: float = floor.x1 - 1.0
					if x1 > water.position.x and x0 < water.end.x 							and top > water.position.y and top < water.end.y:
						wet.append("%s:%s@x%.0f" % [path.get_file(), floor.name, floor.x0])
			for enemy in _enemies_in(root):
				var ex := _x_in(enemy, root)
				var ey := _y_in(enemy, root)
				for floor in floors:
					if not String(floor.name).begins_with("Platform"):
						continue
					if absf(ey - float(floor.top)) <= 2.0 and absf(ex - float(floor.cx)) <= float(floor.w) * 0.5:
						platform_enemies += 1
						var limit := float(floor.w) * 0.5 - 20.0
						if enemy.patrol_range <= 0.0 or enemy.patrol_range > limit:
							idle.append("%s:%s(%.0f/%.0f)" % [path.get_file(), enemy.spawn_id,
								enemy.patrol_range, limit])
			root.free()
	_check("hiçbir zehirli su, üstünde durulan bir zeminin üst kenarıyla kesişmiyor",
		wet.is_empty(), ", ".join(wet))
	_check("platform üstündeki her düşman o platformda devriye geziyor",
		platform_enemies > 0 and idle.is_empty(), "%d düşman; %s" % [platform_enemies, ", ".join(idle)])


func _enemies_in(node: Node) -> Array[Enemy]:
	var out: Array[Enemy] = []
	if node is Enemy:
		out.append(node)
	for child in node.get_children():
		out.append_array(_enemies_in(child))
	return out


## Zehirli su dikdörtgenleri ve katı gövdelerin (Floor/Platform) üst kenarları.
func _collect_geometry(node: Node, root: Node, waters: Array[Rect2], floors: Array[Dictionary]) -> void:
	if node is PoisonWater:
		var water := node as PoisonWater
		var at := Vector2(_x_in(water, root), _y_in(water, root))
		waters.append(Rect2(at.x - water.size.x * 0.5, at.y, water.size.x, water.size.y))
	elif node is StaticBody2D and (String(node.name).begins_with("Floor")
			or String(node.name).begins_with("Platform")):
		for child in node.get_children():
			var shape := child as CollisionShape2D
			if shape != null and shape.shape is RectangleShape2D:
				var size: Vector2 = (shape.shape as RectangleShape2D).size
				var cx := _x_in(node, root) + shape.position.x
				floors.append({"name": String(node.name),
					"top": _y_in(node, root) + shape.position.y - size.y * 0.5,
					"x0": cx - size.x * 0.5, "x1": cx + size.x * 0.5, "cx": cx, "w": size.x})
	for child in node.get_children():
		_collect_geometry(child, root, waters, floors)


func _y_in(node: Node, root: Node) -> float:
	var y := 0.0
	var current := node
	while current != null and current != root:
		if current is Node2D:
			y += (current as Node2D).position.y
		current = current.get_parent()
	return y


## Ağaca eklenmemiş sahnede düğümün kök düğüme göre x'i.
func _x_in(node: Node, root: Node) -> float:
	var x := 0.0
	var current := node
	while current != null and current != root:
		if current is Node2D:
			x += (current as Node2D).position.x
		current = current.get_parent()
	return x


## Arayüzde ve dünyadaki yazılarda yazı tipinde olmayan karakter yok
## (web'de ve telefonda boş kutu olarak çıkıyorlar).
func _test_font_glyphs() -> void:
	section("Yazı tipi")
	GameState.new_game()
	var bad := PackedStringArray()
	var texts: Array[String] = []
	var shop: ShopMenu = load("res://scenes/ui/shop_menu.tscn").instantiate()
	var shrine: ShrineMenu = load("res://scenes/ui/shrine_menu.tscn").instantiate()
	var game: GameMenu = load("res://scenes/ui/game_menu.tscn").instantiate()
	var touch := CanvasLayer.new()
	touch.set_script(load("res://scripts/ui/touch_controls.gd"))
	var hud: Control = load("res://scenes/ui/hud.tscn").instantiate()
	for node in [shop, shrine, game, touch, hud]:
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
	_collect_texts(shop, texts)
	shop.show_tab(&"sell")
	await _step(2)
	_collect_texts(shop, texts)
	shop.close()
	UiEvents.shrine_menu_requested.emit(&"glyph", SELF_SCENE)
	await _step(2)
	_collect_texts(shrine, texts)
	shrine.close()
	for tab in GameMenu.TABS:
		game.open_tab(tab)
		await _step(1)
		_collect_texts(game, texts)
		game.close()
	texts.append_array(game.inventory().stat_lines())
	texts.append(GameTab.KEYS_TEXT)
	_collect_texts(hud, texts)
	for visual in touch.get_children():
		if &"text" in visual:
			texts.append(visual.text)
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
			bad.append("'%s' <- %s" % [text.substr(0, 40).replace("
", " "), missing])
	_check("arayüz ve dünya yazılarında yazı tipinde olmayan karakter yok",
		bad.is_empty(), " | ".join(bad))
	GameState.exit_shop(&"glyph")
	GameState.exit_shrine(&"glyph")
	get_tree().paused = false
	for node in [shop, shrine, game, touch, hud]:
		node.queue_free()
	await _step(2)


func _collect_texts(node: Node, out: Array[String]) -> void:
	if node is Label or node is Button:
		out.append(node.text)
	elif node is Portal:
		out.append(node.label)
	for child in node.get_children():
		_collect_texts(child, out)


func _missing_glyphs(text: String) -> String:
	# Arayüzün gerçekten kullandığı yazı tipi (proje ayarındaki).
	var probe := Label.new()
	var font := probe.get_theme_default_font()
	probe.free()
	var missing := ""
	for i in text.length():
		var code := text.unicode_at(i)
		if code > 32 and not font.has_char(code) and not missing.contains(text[i]):
			missing += text[i]
	return missing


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
	var phone_menu := _game_menu()
	await _step(1)
	var hint := phone_menu.inventory().hint_text()
	_check("envanter ipucu telefonda tuşsuz",
		not hint.contains("Enter") and not hint.contains("Esc") and hint.contains("dokun"), hint)
	_check("oyun başlığında Tuşlar telefonda gizli", not phone_menu.game_tab().keys_button().visible)
	ProjectSettings.set_setting(&"grimcore/force_touch_controls", false)
	var desktop_menu := _game_menu()
	await _step(1)
	_check("bilgisayarda Tuşlar görünüyor", desktop_menu.game_tab().keys_button().visible)
	for node in [shrine, phone_menu, desktop_menu]:
		node.queue_free()
	GameState.exit_shrine(&"yazi_test")
	GameState.exit_shop(&"yazi_test")
	await _step(2)


func _test_shop_counter() -> void:
	section("Tüccar tezgâhı")
	await _place(0.0)
	var shrine := load("res://scenes/world/shrine.tscn").instantiate() as Shrine
	shrine.shrine_id = &"tezgah_test"
	shrine.shop_stock = [&"demir_kilic", &"kan_yuzugu"]
	shrine.position = Vector2(400.0, 0.0)
	_world.add_child(shrine)
	var empty := load("res://scenes/world/shrine.tscn").instantiate() as Shrine
	empty.shrine_id = &"bos_tezgah"
	empty.position = Vector2(-600.0, 0.0)
	_world.add_child(empty)
	await _step(2)
	var counter := shrine.get_node(^"ShopCounter") as ShopCounter
	var empty_counter := empty.get_node(^"ShopCounter") as ShopCounter
	_check("tezgâh tapınağın 120 px sağında, stoğu tapınaktan",
		is_equal_approx(counter.position.x, 120.0) and counter.stock() == shrine.shop_stock)
	_check("boş stoklu tezgâh görünmüyor, etkileşime girmiyor",
		not empty_counter.visible and not empty_counter.can_interact())
	var got := []
	var on_shop := func(id: StringName, stock: Array[StringName]) -> void: got.append([id, stock])
	UiEvents.shop_requested.connect(on_shop)
	_player.global_position = counter.global_position + Vector2(0.0, -10.0)
	await _wait_until(func() -> bool: return counter.player_inside, 30)
	_check("tezgâhın önünde dükkândayız", GameState.is_at_shop())
	Input.action_press(&"interact")
	await _step(2)
	Input.action_release(&"interact")
	await _step(1)
	UiEvents.shop_requested.disconnect(on_shop)
	_check("tezgâhta E dükkân isteğini stokla yayıyor",
		got.size() == 1 and got[0][0] == &"tezgah_test" and got[0][1] == shrine.shop_stock, str(got))
	await _place(0.0)
	_check("tezgâhtan uzaklaşınca dükkân kapanıyor", not GameState.is_at_shop())
	shrine.queue_free()
	empty.queue_free()
	await _step(2)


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
		got.size() >= 3 and got[0] == 0 and got.has(1) and got.has(2) and got.size() <= 4,
		str(got))
	clock.queue_free()
	await _step(2)
	_check("saat kalkınca durdu sinyali geliyor", stopped[0])
	UiEvents.section_time_changed.disconnect(on_time)
	UiEvents.section_clock_stopped.disconnect(on_stop)


# ---------------------------------------------------------------------------
# Oyun hissi: bıçak ve dash
# ---------------------------------------------------------------------------

func _test_shield_does_not_stop_blade() -> void:
	section("Oyun hissi")
	await _place(0.0)
	GameState.collect("test/own_tahta_kalkan_2", 0, 0, &"tahta_kalkan")
	GameState.equip(&"tahta_kalkan")
	_player.set_facing(1)
	Input.action_press(&"shoot")
	await _step(20)
	var blade := load(PENDULUM_SCENE).instantiate() as PendulumBlade
	blade.damage = 18
	blade.position = Vector2(0.0, -200.0)
	_world.add_child(blade)
	var hp := GameState.health()
	var state := [&""]
	var hit := await _wait_until(func() -> bool:
		if GameState.health() < hp:
			state[0] = _player.state_machine.current_state.name
			return true
		return false, 120)
	Input.action_release(&"shoot")
	_check("kalkan sallanan bıçağı engellemiyor: tam hasar ve sersemleme",
		hit and hp - GameState.health() == 18 and state[0] == &"Hurt",
		"düşen=%d, durum=%s" % [hp - GameState.health(), state[0]])
	blade.queue_free()
	GameState.unequip(Ledger.SLOT_OFFHAND)
	await _step(2)


func _test_hud() -> void:
	section("HUD")
	await _place(0.0)
	var layer := CanvasLayer.new()
	add_child(layer)
	var hud: Control = load("res://scenes/ui/hud.tscn").instantiate()
	layer.add_child(hud)
	await _step(5)
	_check("HUD bir sahne; can barı dokulu TextureProgressBar, _process/_draw yok",
		hud.health_bar() is TextureProgressBar and hud.health_bar().texture_progress != null
			and hud.trail_bar() is TextureProgressBar
			and not hud.get_script().get_script_method_list().any(
				func(m: Dictionary) -> bool: return m.name in ["_process", "_draw"]))

	# Can barı: hasar anında düşüyor, arkadaki iz 0.4 sn sonra yetişiyor.
	GameState.heal_player(GameState.max_health())
	await _step(70)
	GameState.damage_player(30)
	await get_tree().process_frame
	var shown: float = hud.shown_health()
	await _wait_seconds(0.25)
	var trail_early: float = hud.trail_health()
	await _wait_seconds(1.2)
	var trail_late: float = hud.trail_health()
	_check("hasar alınca bar hemen düşüyor, iz 0.4 sn sonra yetişiyor",
		is_equal_approx(shown, GameState.health()) and trail_early > shown + 20.0
			and is_equal_approx(trail_late, GameState.health()),
		"bar=%.0f, iz 0.25 sn=%.0f, 1.45 sn=%.0f, can=%d" % [shown, trail_early, trail_late, GameState.health()])

	# Altın sayacı sayarak hedefe gidiyor.
	var gold_before := GameState.gold()
	GameState.add_gold(100)
	await _wait_seconds(0.1)
	var mid: int = hud.shown_gold()
	await _wait_seconds(0.6)
	_check("altın sayacı sayarak 0.5 sn içinde hedefe varıyor",
		mid > gold_before and mid < GameState.gold() and hud.shown_gold() == GameState.gold(),
		"%d → (0.1 sn) %d → %d, hedef %d" % [gold_before, mid, hud.shown_gold(), GameState.gold()])

	_check("kampta (kısım saati yokken) zamanlayıcı gizli", hud.timer_text() == "",
		"'%s'" % hud.timer_text())
	var clock := SectionClock.new()
	clock.section_id = "hud"
	_world.add_child(clock)
	await _wait_seconds(1.1)
	var regex := RegEx.create_from_string("^\\d+:\\d\\d$")
	_check("kısımda zamanlayıcı mm:ss biçiminde sayıyor",
		regex.search(hud.timer_text()) != null and hud.timer_text() != "0:00", hud.timer_text())
	clock.queue_free()

	GameState.event_logged.emit("Deneme olayı")
	await get_tree().process_frame
	var seen: String = hud.event_text()
	await _wait_seconds(3.3)
	_check("olay satırı görünüp 3 sn sonra kayboluyor",
		seen == "Deneme olayı" and hud.event_text() == "", "'%s' → '%s'" % [seen, hud.event_text()])

	# Oyun dururken (menü açıkken) sayaç yine hedefe varıyor.
	get_tree().paused = true
	var souls_target := GameState.souls() + 50
	GameState.add_souls(50)
	await _wait_seconds(0.7)
	_check("oyun dururken de ruh sayacı hedefe varıyor",
		hud.shown_souls() == souls_target, "%d / %d" % [hud.shown_souls(), souls_target])
	get_tree().paused = false

	var max_before: float = hud.health_bar().max_value
	GameState.enter_shrine(&"hud")
	GameState.add_souls(GameState.upgrade_cost(StatId.MAX_HEALTH))
	GameState.upgrade_stat(StatId.MAX_HEALTH)
	GameState.exit_shrine(&"hud")
	await _step(2)
	_check("maks. can artınca barın üst sınırı ve metni güncelleniyor",
		hud.health_bar().max_value > max_before
			and " | ".join(hud.visible_texts()).contains("/ %d" % GameState.max_health()),
		"üst sınır %.0f -> %.0f, %s" % [max_before, hud.health_bar().max_value, " | ".join(hud.visible_texts())])

	var texts := " | ".join(hud.visible_texts())
	_check("HUD'da tuş listesi ve eşya satırı yok",
		not texts.contains("Silah") and not texts.contains("zıpla") and not texts.contains("Aksesuar"),
		texts)
	var camp: Node = load("res://scenes/levels/test_arena.tscn").instantiate()
	_check("kampta ekranda tuş listesi düğümü yok", camp.get_node_or_null(^"UI/Hints") == null)
	camp.free()
	layer.queue_free()
	await _step(2)


const TOUCH_ACTIONS := [&"move_left", &"move_right", &"attack", &"jump", &"dash", &"shoot",
	&"heal", &"pause"]


## at görüntü (canvas) koordinatında; dokunuş olayı pencere koordinatında
## gelir, Godot onu ölçekleyip görüntüye çevirir. Telefonda da böyle.
func _touch(index: int, at: Vector2, pressed: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = index
	event.position = get_viewport().get_final_transform() * at
	event.pressed = pressed
	Input.parse_input_event(event)


func _test_touch_controls() -> void:
	section("Dokunmatik")
	ProjectSettings.set_setting(&"grimcore/force_touch_controls", false)
	var touch := CanvasLayer.new()
	touch.set_script(load("res://scripts/ui/touch_controls.gd"))
	add_child(touch)
	await _step(2)
	_check("masaüstünde dokunmatik düğmeler gizli", not touch.visible_on_this_device() and not touch.visible)
	ProjectSettings.set_setting(&"grimcore/force_touch_controls", true)
	touch.refresh_visibility()
	_check("zorla ayarıyla görünüyor", touch.visible_on_this_device() and touch.visible)
	# Ok ve sürükleme testleri yön tuşu modunda; joystick ayrı testte.
	Settings.set_value("move_style", "dpad")
	touch.rebuild()

	var missing := PackedStringArray()
	for action in TOUCH_ACTIONS:
		if touch.button_for(action) == null:
			missing.append(String(action))
	_check("her oyun eyleminin bir dokunmatik düğmesi var", missing.is_empty(), ", ".join(missing))

	# Çakışma: düğmeler birbiriyle ve HUD ile kesişmiyor, en küçüğü 96 px.
	var hud: Control = load("res://scenes/ui/hud.tscn").instantiate()
	var hud_layer := CanvasLayer.new()
	add_child(hud_layer)
	hud_layer.add_child(hud)
	await _step(2)
	var rects: Array[Rect2] = touch.button_rects()
	var overlaps := PackedStringArray()
	var smallest := INF
	for i in rects.size():
		smallest = minf(smallest, minf(rects[i].size.x, rects[i].size.y))
		for j in range(i + 1, rects.size()):
			if rects[i].intersects(rects[j]):
				overlaps.append("%d-%d" % [i, j])
		for hud_rect in hud.occupied_rects():
			if rects[i].intersects(hud_rect):
				overlaps.append("%d-HUD" % i)
	_check("düğmeler HUD ile ve birbiriyle çakışmıyor, en küçüğü ≥ 80 px",
		overlaps.is_empty() and smallest >= 80.0, "çakışma=%s, en küçük=%.0f" % [overlaps, smallest])
	hud_layer.queue_free()

	_check("ayrı etkileşim düğmesi yok", touch.button_for(&"interact") == null)
	var heal_at: Vector2 = touch.button_for(&"heal").position
	var gap := heal_at.distance_to(touch.button_for(&"pause").position)
	_check("İksir sağ el kümesinde, Menü'den en az 150 px uzak", gap >= 150.0, "%.0f px" % gap)
	_check("Çanta düğmesi yok, sağ üstteki düğme 'Menü'",
		touch.button_for(&"inventory") == null and touch.button_for(&"pause").text == "Menü")
	var view := get_viewport().get_visible_rect().size
	var right_ok := true
	var spots := PackedStringArray()
	for action in [&"attack", &"jump", &"dash", &"shoot", &"heal"]:
		var at: Vector2 = touch.button_for(action).position
		spots.append("%s(%.0f,%.0f)" % [action, at.x, at.y])
		right_ok = right_ok and at.x > view.x * 0.6 and at.y > view.y * 0.45
	_check("Saldır, Zıpla, Dash, Yan el, İksir sağ altta", right_ok, " ".join(spots))
	Settings.set_value("move_style", "joystick")
	touch.rebuild()
	_check("joystick modunda ok düğmeleri yok",
		touch.button_for(&"move_left") == null and touch.button_for(&"move_right") == null)
	Settings.set_value("move_style", "dpad")
	touch.rebuild()

	await _place(0.0)
	var jump_at: Vector2 = touch.button_for(&"jump").global_position
	_touch(0, jump_at, true)
	var jumped := await _wait_until(func() -> bool: return _player.velocity.y < -100.0, 10)
	_touch(0, jump_at, false)
	_check("zıpla düğmesine dokunmak oyuncuyu zıplatıyor", jumped, "vy=%.0f" % _player.velocity.y)
	await _step(60)

	await _place(-800.0)
	await _wait_until(func() -> bool: return _player.can_dash(), 120)
	_player.set_facing(1)
	var dash_at: Vector2 = touch.button_for(&"dash").global_position
	_touch(0, dash_at, true)
	await _wait_until(func() -> bool: return _player.state_machine.current_state.name == &"Dash", 10)
	var start := _player.global_position.x
	var end := start
	while _player.state_machine.current_state.name == &"Dash":
		end = _player.global_position.x
		await _step(1)
	_touch(0, dash_at, false)
	_check("dash düğmesine basılı tutmak normal dash veriyor", absf(end - start - 62.0) <= 12.0,
		"%.0f piksel" % (end - start))
	await _step(30)

	var left_at: Vector2 = touch.button_for(&"move_left").global_position
	var attack_at: Vector2 = touch.button_for(&"attack").global_position
	_touch(0, left_at, true)
	_touch(1, attack_at, true)
	await _step(2)
	var both := Input.is_action_pressed(&"move_left") and Input.is_action_pressed(&"attack")
	_touch(0, left_at, false)
	_touch(1, attack_at, false)
	await _step(2)
	_check("iki parmak aynı anda: ok ve saldırı birlikte basılı", both)

	# Saldır düğmesi etkileşimi üstleniyor: sandığın önünde, düşman yokken.
	var attack_button: TouchControls.TouchVisual = touch.button_for(&"attack")
	await _place(0.0)
	await _step(5)
	var far_label := attack_button.text
	var chest := _touch_chest("test/touch_chest")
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
		GameState.has_flag("test/touch_chest") and not attacked, "saldırdı=%s" % attacked)
	chest.queue_free()

	# Basılıyken düşman yaklaşsa da parmak ilk eylemini tutuyor.
	var chest_2 := _touch_chest("test/touch_chest_2")
	await _step(5)
	var mode_before: StringName = touch.attack_action()
	_touch(0, attack_button.global_position, true)
	var pressed_first := await _wait_until(func() -> bool: return Input.is_action_pressed(&"interact"), 10)
	var foe := load(ENEMY_SCENE).instantiate() as Enemy
	foe.data = load("res://data/enemies/z1_kemik_asker.tres") as EnemyData
	foe.spawn_id = "test/touch_foe"
	foe.position = _player.global_position + Vector2(150.0, 0.0)
	_world.add_child(foe)
	await _step(3)
	var kept := Input.is_action_pressed(&"interact") and not Input.is_action_pressed(&"attack")
	var mode_after: StringName = touch.attack_action()
	_touch(0, attack_button.global_position, false)
	var let_go := await _wait_until(func() -> bool: return not Input.is_action_pressed(&"interact"), 10)
	_check("basılı parmak düşman yaklaşsa da etkileşimi tutuyor, kalkınca bırakıyor",
		pressed_first and kept and let_go,
		"basmadan önce=%s, ilk kare interact=%s, tuttu=%s, sonra=%s, bırakınca interact=%s, sandık içeride=%s" % [
			mode_before, pressed_first, kept, mode_after, Input.is_action_pressed(&"interact"),
			chest_2.player_inside])
	chest_2.queue_free()

	# Titreyen parmak: sandık açıldıktan sonra düğmenin içinde küçük
	# sürüklemeler etkileşimi saldırıya çevirmiyor.
	foe.position = _player.global_position + Vector2(2000.0, 0.0)
	var chest_j := _touch_chest("test/touch_chest_jitter")
	await _step(5)
	var button_at: Vector2 = attack_button.global_position
	_touch(0, button_at, true)
	await _wait_until(func() -> bool: return chest_j.is_open(), 10)
	for i in 4:
		_drag(0, button_at + Vector2(3.0 * (i % 2), 2.0))
		await _step(1)
	var swung := Input.is_action_pressed(&"attack") or _player.state_machine.current_state.name == &"Attack"
	_touch(0, button_at, false)
	await _step(2)
	_check("titreyen parmak sandığı açtıktan sonra saldırıya dönmüyor", not swung)
	chest_j.queue_free()
	foe.position = _player.global_position + Vector2(150.0, 0.0)
	await _step(2)

	var chest_3 := _touch_chest("test/touch_chest_3")
	await _step(5)
	_check("düşman yakınken Saldır vuruyor", touch.attack_action() == &"attack"
		and attack_button.text == "Saldır", "'%s'" % attack_button.text)
	foe.die()
	await _step(3)
	_check("ölü düşman yakında sayılmıyor, Saldır yeniden 'Aç'",
		touch.attack_action() == &"interact" and attack_button.text == "Aç", "'%s'" % attack_button.text)
	chest_3.queue_free()
	foe.queue_free()
	await _step(3)

	var menu := _game_menu()
	await get_tree().process_frame
	menu.open_tab(&"inventory")
	var no_sell: bool = not menu.inventory().has_method("sell_button")
	menu.close_button().pressed.emit()
	_check("envanterde Sat düğmesi yok (satış Dükkân'da), Kapat kapatıyor",
		no_sell and not menu.is_open())
	get_tree().paused = false
	menu.queue_free()
	ProjectSettings.set_setting(&"grimcore/force_touch_controls", false)
	touch.queue_free()
	await _step(2)


func _touch_chest(persist_id: String) -> Chest:
	var chest := load("res://scenes/world/chest.tscn").instantiate() as Chest
	chest.persist_id = persist_id
	chest.position = _player.global_position
	_world.add_child(chest)
	return chest


func _test_joystick() -> void:
	section("Joystick")
	ProjectSettings.set_setting(&"grimcore/force_touch_controls", true)
	Settings.set_value("move_style", "joystick")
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
	_check("joystick sağa sürüklenince sağa yürüyor", await _wait_until(func() -> bool:
		return Input.is_action_pressed(&"move_right") and not Input.is_action_pressed(&"move_left"), 10))
	_drag(3, at + Vector2(10, 0))
	_check("ölü bölgeye dönünce bırakılıyor", await _wait_until(func() -> bool:
		return not Input.is_action_pressed(&"move_right"), 10))
	_drag(3, at + Vector2(-70, 0))
	_check("sola geçince sol basılı, sağ bırakılmış", await _wait_until(func() -> bool:
		return Input.is_action_pressed(&"move_left") and not Input.is_action_pressed(&"move_right"), 10))
	_drag(3, at + Vector2(0, -80))
	_check("dikey sapma bir şey basmıyor", await _wait_until(func() -> bool:
		return not Input.is_action_pressed(&"move_left") and not Input.is_action_pressed(&"move_right"), 10))
	var attack_at := Vector2(view.x - 105, view.y - 105)
	_drag(3, attack_at)
	_check("joystick parmağı Saldır'a kayınca saldırmıyor, sağa yürüyor", await _wait_until(func() -> bool:
		return not Input.is_action_pressed(&"attack") and Input.is_action_pressed(&"move_right"), 10))
	_touch(3, attack_at, false)
	_check("parmak kalkınca hepsi bırakılıyor", await _wait_until(func() -> bool:
		return not Input.is_action_pressed(&"move_left") and not Input.is_action_pressed(&"move_right"), 10))
	var outside := Vector2(view.x * 0.5, view.y * 0.2)
	_touch(4, outside, true)
	await _step(1)
	_check("bölge dışındaki dokunuş joystick açmıyor", stick.direction() == 0 and not stick.owns(4))
	_touch(4, outside, false)
	# Menü açılırken basılı joystick bırakılıyor.
	_touch(5, at, true)
	_drag(5, at + Vector2(70, 0))
	await _step(1)
	var held := Input.is_action_pressed(&"move_right")
	get_tree().paused = true
	await get_tree().process_frame
	await get_tree().process_frame
	_check("oyun durunca basılı joystick bırakılıyor",
		held and not Input.is_action_pressed(&"move_right"))
	get_tree().paused = false
	_touch(5, at, false)
	await _step(1)
	Settings.set_value("move_style", "dpad")
	ProjectSettings.set_setting(&"grimcore/force_touch_controls", false)
	touch.queue_free()
	await _step(2)


func _test_dev_console() -> void:
	section("Geliştirici konsolu")
	await _place(0.0)
	var console: Node = get_node(^"/root/DevConsole")
	for i in 4:
		UiEvents.hud_timer_tapped.emit()
	await get_tree().process_frame
	_check("zamanlayıcıya 4 dokunuş konsolu açmıyor", not console.is_open())
	await _wait_seconds(2.2)
	for i in 5:
		UiEvents.hud_timer_tapped.emit()
	await get_tree().process_frame
	_check("2 sn içinde 5 dokunuş şifre kutusunu açıyor, oyun duruyor",
		console.is_open() and get_tree().paused)
	_check("yanlış şifre kabul edilmiyor", not console.submit_password("0000"))
	_check("doğru şifre kabul ediliyor", console.submit_password("1123"))
	var hp := GameState.health()
	console.run("god")
	GameState.damage_player(10)
	_check("ölümsüzlükte hasar canı düşürmüyor", GameState.health() == hp,
		"%d -> %d" % [hp, GameState.health()])
	console.run("god")
	var souls := GameState.souls()
	console.run("souls 1000")
	_check("souls 1000 ruhu 1000 artırıyor", GameState.souls() == souls + 1000)
	var gold := GameState.gold()
	console.run("gold 1000")
	_check("gold 1000 altını 1000 artırıyor", GameState.gold() == gold + 1000)
	console.run("potions")
	GameState.damage_player(20)
	var potions := GameState.potions()
	GameState.drink_potion()
	_check("sınırsız iksirde sayı azalmıyor", GameState.potions() == potions and potions > 0,
		"%d -> %d" % [potions, GameState.potions()])
	console.run("potions")
	console.run("heal")
	_check("heal canı dolduruyor", GameState.health() == GameState.max_health())
	var places := console.find_child("Places", true, false) as GridContainer
	_check("ışınlanma düğmeleri: kamp, eğitim ve 12 kısım",
		places != null and places.get_child_count() == 14, str(places.get_child_count() if places else -1))
	var x_before := _player.global_position.x
	var skipped: String = console.run("ileri")
	_check("ileri komutu oyuncuyu 1500 piksel ileriye ya da zemin yoksa yerinde bırakıyor",
		(skipped.begins_with("Işınlandı") and absf(_player.global_position.x - x_before - 1500.0) < 1.0)
			or (skipped == "Orada zemin yok" and is_equal_approx(_player.global_position.x, x_before)),
		"%s (x %.0f -> %.0f)" % [skipped, x_before, _player.global_position.x])
	if skipped.begins_with("Işınlandı"):
		console.run("geri")
	var no_boss: String = console.run("boss")
	_check("boss'suz kısımda boss komutu açıklama yazıyor", no_boss.contains("boss yok"), no_boss)
	await get_tree().process_frame
	var scroll := console.find_child("CommandsScroll", true, false) as Control
	var root_panel := scroll.get_parent().get_parent().get_parent() as Control
	_check("konsol paneli ekrana sığıyor",
		root_panel.size.y <= get_viewport().get_visible_rect().size.y,
		"panel %.0f, ekran %.0f" % [root_panel.size.y, get_viewport().get_visible_rect().size.y])
	var unknown: String = console.run("uç")
	_check("bilinmeyen komut hata yazıyor", unknown.begins_with("Bilinmeyen komut"), unknown)
	console.close()
	_check("kapanınca oyun devam ediyor", not get_tree().paused and not console.is_open())
	for i in 5:
		UiEvents.hud_timer_tapped.emit()
	await get_tree().process_frame
	_check("doğru şifreden sonra yeniden açılış şifre sormuyor",
		console.is_open() and console.is_unlocked())
	console.close()
	GameState.dev_invulnerable = false
	GameState.dev_infinite_potions = false


func _test_settings() -> void:
	section("Ayarlar")
	Settings.set_value("button_scale", 1.3)
	Settings.set_value("quality", "pil")
	Settings.set_value("volume_sfx", 0)
	Settings.save_file()
	Settings.load_file()
	_check("ayarlar diske yazılıp geri okunuyor",
		is_equal_approx(float(Settings.get_value("button_scale")), 1.3)
			and Settings.get_value("quality") == "pil" and int(Settings.get_value("volume_sfx")) == 0)
	_check("kalite 'pil' 30 FPS", Engine.max_fps == 30, "max_fps=%d" % Engine.max_fps)
	var sfx := AudioServer.get_bus_index(&"SFX")
	_check("efekt sesi 0 iken SFX kanalı sessiz", sfx >= 0 and AudioServer.is_bus_mute(sfx))
	Settings.set_value("button_scale", 9.0)
	_check("sınır dışı tuş boyutu kırpılıyor", is_equal_approx(float(Settings.get_value("button_scale")), 1.5))
	var file := FileAccess.open(Settings.path, FileAccess.WRITE)
	file.store_string("{bozuk json")
	file.close()
	Settings.load_file()
	_check("bozuk ayar dosyası varsayılanlara dönüyor",
		Settings.get_value("quality") == "dengeli" and is_equal_approx(float(Settings.get_value("button_scale")), 1.0))
	file = FileAccess.open(Settings.path, FileAccess.WRITE)
	file.store_string(JSON.stringify({"button_scale": "abc", "move_style": "uçan", "volume_music": 40}))
	file.close()
	Settings.load_file()
	_check("yanlış türdeki alanlar varsayılan, doğrular okunuyor",
		is_equal_approx(float(Settings.get_value("button_scale")), 1.0)
			and Settings.get_value("move_style") == "joystick" and int(Settings.get_value("volume_music")) == 40)
	ProjectSettings.set_setting(&"grimcore/force_touch_controls", true)
	var touch := CanvasLayer.new()
	touch.set_script(load("res://scripts/ui/touch_controls.gd"))
	add_child(touch)
	await _step(2)
	Settings.set_value("button_scale", 1.3)
	await _step(1)
	_check("tuş boyutu ayarı Saldır'ın yarıçapını ölçekliyor",
		is_equal_approx(touch.button_for(&"attack").radius, 70.0 * 1.3), "%.1f" % touch.button_for(&"attack").radius)
	Settings.set_value("move_style", "dpad")
	await _step(1)
	_check("hareket ayarı yön tuşu olunca oklar geliyor", touch.button_for(&"move_left") != null)
	Settings.reset_all()
	await _step(1)
	_check("varsayılanlara dönülüyor", touch.button_for(&"move_left") == null
		and is_equal_approx(touch.button_for(&"attack").radius, 70.0) and Engine.max_fps == 60)
	ProjectSettings.set_setting(&"grimcore/force_touch_controls", false)
	touch.queue_free()
	await _step(2)


func _test_layout_editor() -> void:
	section("Tuş düzenleyici")
	ProjectSettings.set_setting(&"grimcore/force_touch_controls", true)
	Settings.reset_all()
	var touch := CanvasLayer.new()
	touch.set_script(load("res://scripts/ui/touch_controls.gd"))
	add_child(touch)
	await _step(2)
	var view := get_viewport().get_visible_rect().size
	var attack: Vector2 = touch.button_for(&"attack").position
	var jump: Vector2 = touch.button_for(&"jump").position
	touch.begin_edit()
	await _step(1)
	_check("düzenleme kipi oyunu durduruyor, düğmeler görünür",
		touch.is_editing() and get_tree().paused and touch.visible)
	var target := attack + Vector2(-150.0, -330.0)
	_touch(6, attack, true)
	await get_tree().process_frame
	_drag(6, attack + Vector2(-75.0, -165.0))
	_drag(6, target)
	await get_tree().process_frame
	_touch(6, target, false)
	await get_tree().process_frame
	_check("sürüklenen Saldır yeni yerinde, eylem basılmadı",
		touch.button_for(&"attack").position.distance_to(target) < 1.0
			and not Input.is_action_pressed(&"attack"))
	_touch(7, jump, true)
	await get_tree().process_frame
	_drag(7, target)
	await get_tree().process_frame
	_touch(7, target, false)
	await get_tree().process_frame
	_check("başka düğmenin üstüne bırakılan Zıpla eski yerine dönüyor",
		touch.button_for(&"jump").position.distance_to(jump) < 1.0)
	var off := Vector2(-40.0, view.y * 0.5)
	_touch(7, jump, true)
	await get_tree().process_frame
	_drag(7, off)
	await get_tree().process_frame
	_touch(7, off, false)
	await get_tree().process_frame
	_check("ekran dışına bırakılan düğme eski yerine dönüyor",
		touch.button_for(&"jump").position.distance_to(jump) < 1.0)
	touch.end_edit(true)
	await _step(1)
	touch.rebuild()
	_check("kaydedilen yer yeniden kurulumda da duruyor, oyun devam ediyor",
		touch.button_for(&"attack").position.distance_to(target) < 1.0 and not get_tree().paused
			and not touch.is_editing())
	touch.reset_layout()
	await _step(1)
	_check("varsayılan düzen geri geliyor", touch.button_for(&"attack").position.distance_to(attack) < 1.0)
	Settings.reset_all()
	ProjectSettings.set_setting(&"grimcore/force_touch_controls", false)
	touch.queue_free()
	await _step(2)


func _test_settings_tab() -> void:
	section("Ayarlar başlığı")
	Settings.reset_all()
	ProjectSettings.set_setting(&"grimcore/force_touch_controls", true)
	var touch := CanvasLayer.new()
	touch.set_script(load("res://scripts/ui/touch_controls.gd"))
	add_child(touch)
	var menu := _game_menu()
	await _step(2)
	menu.open_tab(&"settings")
	await _step(1)
	var tab: SettingsTab = menu.settings_tab()
	_check("Ayarlar başlığı açılıyor", menu.current_tab() == &"settings" and tab.is_visible_in_tree())
	var style := tab.move_style_option()
	style.select(1)
	style.item_selected.emit(1)
	await _step(1)
	_check("hareket 'Yön tuşları' seçilince ayar dpad, oklar geliyor",
		Settings.move_style == "dpad" and touch.button_for(&"move_left") != null)
	var sfx := tab.volume_slider("volume_sfx")
	sfx.value = 0.0
	await _step(1)
	_check("efekt sesi kaydırıcısı 0 olunca SFX kanalı sessiz",
		int(Settings.get_value("volume_sfx")) == 0 and AudioServer.is_bus_mute(AudioServer.get_bus_index(&"SFX")))
	var size_slider := tab.button_scale_slider()
	size_slider.value = 1.2
	await _step(1)
	_check("tuş boyutu kaydırıcısı ayarı değiştiriyor", is_equal_approx(Settings.button_scale, 1.2))
	var quality := tab.quality_option()
	quality.select(0)
	quality.item_selected.emit(0)
	_check("kalite 'Pil tasarrufu' 30 FPS", Engine.max_fps == 30)
	tab.edit_layout_button().pressed.emit()
	await _step(1)
	_check("'Düzeni düzenle' menüyü kapatıp tuş düzenleyiciyi açıyor",
		not menu.is_open() and touch.is_editing())
	touch.end_edit(false)
	Settings.reset_all()
	ProjectSettings.set_setting(&"grimcore/force_touch_controls", false)
	menu.queue_free()
	touch.queue_free()
	get_tree().paused = false
	await _step(2)


func _test_map() -> void:
	section("Harita")
	for flag in ["harita/test-map/0", "harita/test-map/1", "harita/test-map/1s"]:
		GameState.ledger.flags.erase(flag)
	var pieces: Array = [
		{"name": "tapinak_alani", "x0": -2000, "x1": 500, "y": 0, "branch": "", "bx0": 0, "bx1": 0, "by0": 0, "by1": 0},
		{"name": "yukari_sapak", "x0": 500, "x1": 1500, "y": 0, "branch": "up",
			"bx0": 600, "bx1": 1400, "by0": -420, "by1": -80},
	]
	await _place(1000.0)
	var tracker := ExploreTracker.new()
	tracker.section_id = "test-map"
	tracker.set_pieces(pieces)
	tracker.player = _player
	add_child(tracker)
	await _wait_seconds(0.4)
	_check("girilen parça haritada açılıyor (kalıcı bayrak), sapak girilmeden kapalı",
		GameState.has_flag("harita/test-map/1") and not GameState.has_flag("harita/test-map/0")
			and not GameState.has_flag("harita/test-map/1s") and tracker.current_piece() == 1)
	tracker.player = null
	tracker.test_point = Vector2(1000.0, -300.0)
	await _wait_seconds(0.4)
	_check("sapağın içine girilince sapak açılıyor", GameState.has_flag("harita/test-map/1s"))
	var map := MapTab.new()
	add_child(map)
	map.show_pieces("test-map", pieces)
	var states: Array = map.piece_states()
	_check("harita açılan parçayı açık, gezilmeyeni kapalı çiziyor",
		states.size() == 2 and not states[0].explored and states[1].explored and states[1].branch_explored,
		str(states))
	map.queue_free()
	tracker.queue_free()
	GameState.new_game()
	var fresh := MapTab.new()
	add_child(fresh)
	fresh.show_pieces("test-map", pieces)
	_check("yeni oyunda harita kapalı", not fresh.piece_states()[1].explored)
	var real := MapTab.new()
	add_child(real)
	real.show_section("1-1")
	_check("gerçek kısmın parçaları sections.json'dan geliyor", real.piece_states().size() > 10,
		"%d parça" % real.piece_states().size())
	fresh.queue_free()
	real.queue_free()
	await _place(0.0)


func _drag(index: int, at: Vector2) -> void:
	var event := InputEventScreenDrag.new()
	event.index = index
	event.position = get_viewport().get_final_transform() * at
	Input.parse_input_event(event)


func _wait_seconds(seconds: float) -> void:
	var end := Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < end:
		await get_tree().process_frame


func _press_pause() -> void:
	var event := InputEventAction.new()
	event.action = &"pause"
	event.pressed = true
	Input.parse_input_event(event)
	await get_tree().process_frame
	var release := InputEventAction.new()
	release.action = &"pause"
	release.pressed = false
	Input.parse_input_event(release)
	await get_tree().process_frame



## Gerçek Escape tuşu (basma ve bırakma): hem ui_cancel hem pause eylemi.
func _press_esc() -> void:
	var esc := InputEventKey.new()
	esc.physical_keycode = KEY_ESCAPE
	esc.keycode = KEY_ESCAPE
	esc.pressed = true
	Input.parse_input_event(esc)
	await get_tree().process_frame
	var esc_up := esc.duplicate() as InputEventKey
	esc_up.pressed = false
	Input.parse_input_event(esc_up)
	await get_tree().process_frame


func _game_menu() -> GameMenu:
	var menu: GameMenu = load("res://scenes/ui/game_menu.tscn").instantiate()
	add_child(menu)
	return menu


func _test_game_menu() -> void:
	section("Oyun menüsü")
	var menu := _game_menu()
	await _step(2)
	var inventory_key := InputEventAction.new()
	inventory_key.action = &"inventory"
	inventory_key.pressed = true
	Input.parse_input_event(inventory_key)
	await get_tree().process_frame
	var release := InputEventAction.new()
	release.action = &"inventory"
	Input.parse_input_event(release)
	await get_tree().process_frame
	_check("I menüyü Envanter başlığında açıyor", menu.is_open() and menu.current_tab() == &"inventory",
		"açık=%s, başlık=%s" % [menu.is_open(), menu.current_tab()])
	var seen := PackedStringArray()
	for i in 4:
		menu.next_tab(1)
		seen.append(String(menu.current_tab()))
	_check("başlıklar sırayla dönüyor", seen == PackedStringArray(["map", "settings", "game", "inventory"]),
		", ".join(seen))
	menu.close()
	var shrine: ShrineMenu = load("res://scenes/ui/shrine_menu.tscn").instantiate()
	add_child(shrine)
	await get_tree().process_frame
	UiEvents.shrine_menu_requested.emit(&"menu_test", SELF_SCENE)
	await get_tree().process_frame
	_check("Tapınak menüsü açıkken oyun menüsü açılmıyor", shrine.is_open() and not menu.open_tab(&"game"))
	menu.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	_check("geri tuşu açık Tapınak menüsünü kapatıyor", not shrine.is_open() and not menu.is_open())
	shrine.queue_free()
	Settings.set_value("ui_scale", 1.25)
	menu.open_tab(&"game")
	var view := get_viewport().get_visible_rect().size
	var content := menu.content_root()
	_check("menü yazı boyutu 1.25: menü ölçekleniyor ve ekrana sığıyor",
		is_equal_approx(menu.scale.x, 1.25) and content.size.distance_to(view / 1.25) < 1.0,
		"ölçek=%.2f, içerik=%s, görünür/1.25=%s" % [menu.scale.x, content.size, view / 1.25])
	menu.close()
	Settings.set_value("ui_scale", 0.0)
	menu.open_tab(&"game")
	var console: Node = get_node(^"/root/DevConsole")
	for i in 5:
		menu.game_tab().tap_title()
	await get_tree().process_frame
	_check("Oyun başlığına 5 dokunuş geliştirici konsolunu açıyor", console.is_open() and not menu.is_open())
	console.close()
	get_tree().paused = false
	menu.queue_free()
	await _step(2)


func _test_menu_panel() -> void:
	section("Menü tabanı")
	var pause := _game_menu()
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
		not panel.is_open() and not pause.is_open() and not get_tree().paused,
		"menü=%s, pause=%s, durdu=%s" % [panel.is_open(), pause.is_open(), get_tree().paused])
	panel.open()
	pause.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	_check("geri tuşu açık menüyü kapatıyor, pause açmıyor",
		not panel.is_open() and not pause.is_open() and not get_tree().paused)
	GameState.travel(SELF_SCENE, &"nowhere")
	_check("portal geçişinde açılmıyor", not panel.open())
	GameState.end_travel()
	panel.close()
	second.queue_free()
	panel.queue_free()
	pause.queue_free()
	get_tree().paused = false
	await _step(2)


func _test_pause_menu() -> void:
	section("Menü")
	await _place(0.0)
	var clock := SectionClock.new()
	clock.section_id = "test"
	_world.add_child(clock)
	var pause := _game_menu()
	await _step(10)

	await _press_pause()
	_check("Esc menüyü Oyun başlığında açıyor, oyun duruyor",
		pause.is_open() and get_tree().paused and pause.current_tab() == &"game",
		"açık=%s, duraklatıldı=%s, başlık=%s" % [pause.is_open(), get_tree().paused, pause.current_tab()])
	var before: float = clock.elapsed()
	for i in 30:
		await get_tree().process_frame
	_check("pause'da kısım saati ilerlemiyor", is_equal_approx(clock.elapsed(), before),
		"%.3f -> %.3f" % [before, clock.elapsed()])
	await _press_pause()
	_check("Esc pause'u kapatıyor", not pause.is_open() and not get_tree().paused)
	for i in 30:
		await get_tree().process_frame
	_check("pause kapanınca saat yeniden sayıyor", clock.elapsed() > before + 0.2,
		"%.3f -> %.3f" % [before, clock.elapsed()])

	pause.open_tab(&"inventory")
	await get_tree().process_frame
	# Gerçek Esc tuşu: hem ui_cancel hem pause. Menüyü kapatıyor.
	await _press_esc()
	_check("Envanter başlığında Esc menüyü kapatıyor, yeniden açmıyor",
		not pause.is_open() and not get_tree().paused, "açık=%s" % pause.is_open())
	get_tree().paused = false

	GameState.travel(SELF_SCENE, &"nowhere")
	await _press_pause()
	_check("portal geçişi sırasında pause açılmıyor", not pause.is_open())
	GameState.end_travel()
	get_tree().paused = false

	# Android geri tuşu oyunu kapatmıyor, pause'u açıp kapatıyor.
	_check("Android geri tuşu oyunu kapatmıyor",
		not bool(ProjectSettings.get_setting("application/config/quit_on_go_back", true)))
	pause.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	var opened_by_back: bool = pause.is_open()
	pause.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	_check("geri tuşu pause'u açıp kapatıyor", opened_by_back and not pause.is_open())
	get_tree().paused = false

	pause.queue_free()
	clock.queue_free()
	await _step(2)


## Dash'in yalnızca Dash durumundayken aldığı yol (sonraki kayma hariç).
func _dash_distance(hold_frames: int) -> float:
	await _place(-800.0)
	await _wait_until(func() -> bool: return _player.can_dash(), 120)
	_player.set_facing(1)
	Input.action_press(&"dash")
	var entered := await _wait_until(func() -> bool:
		return _player.state_machine.current_state.name == &"Dash", 10)
	# Dash durumuna girildiği kareden çıkılan kareye kadar.
	var start := _player.global_position.x
	var end := start
	var held := 1
	while _player.state_machine.current_state.name == &"Dash" and held < 120:
		if held >= hold_frames:
			Input.action_release(&"dash")
		end = _player.global_position.x
		await _step(1)
		held += 1
	Input.action_release(&"dash")
	var distance := end - start
	await _step(30)
	return distance if entered else 0.0


func _test_dash_lengths() -> void:
	var short := await _dash_distance(2)
	var held := await _dash_distance(40)
	_check("bas-bırak dash ~62 piksel", absf(short - 62.0) <= 12.0, "%.0f piksel" % short)
	_check("basılı tutmak dash'i uzatmıyor (aynı mesafe)", absf(held - short) <= 6.0,
		"bas-bırak %.0f, basılı %.0f" % [short, held])

	# Tamponlanmış: saldırının ortasında dash'e bir kare basılıp bırakılıyor;
	# dash başladığında tuş artık basılı değil.
	await _place(-800.0)
	await _wait_until(func() -> bool: return _player.can_dash(), 120)
	_player.set_facing(1)
	Input.action_press(&"attack")
	await _step(2)
	Input.action_release(&"attack")
	await _step(2)
	Input.action_press(&"dash")
	await _step(1)
	Input.action_release(&"dash")
	await _wait_until(func() -> bool: return _player.state_machine.current_state.name == &"Dash", 20)
	var start := _player.global_position.x
	var end := start
	while _player.state_machine.current_state.name == &"Dash":
		end = _player.global_position.x
		await _step(1)
	var buffered := end - start
	_check("tamponlanmış bas-bırak kısa dash", buffered > 20.0 and buffered <= 74.0,
		"%.0f piksel" % buffered)
	await _step(30)


# ---------------------------------------------------------------------------
# Portal
# ---------------------------------------------------------------------------

func _test_portal_walk_in() -> void:
	section("Portal")
	var portal := _add_portal(&"t_out", &"t_in", 300.0)
	await _place(150.0)
	_travels.clear()
	Input.action_press(&"move_right")
	var asked := await _wait_until(func() -> bool: return not _travels.is_empty(), 90)
	Input.action_release(&"move_right")
	_check("portal içine yürüyünce yolculuk isteniyor",
		asked and _travels[0][0] == SELF_SCENE and _travels[0][1] == &"t_in",
		"istek=%s" % [_travels])
	GameState.end_travel()
	portal.queue_free()
	await _step(2)


func _test_arrival_guard() -> void:
	var arrival := _add_portal(&"t_in", &"t_out", -300.0)
	await _step(2)
	# Başka bir sahnedeki portaldan geliyormuşuz gibi: bekleyen doğma
	# noktası ve varış portalı t_in.
	GameState.travel(SELF_SCENE, &"t_in")
	GameState.place_player(_player)
	GameState.end_travel()
	_player.velocity = Vector2.ZERO
	_travels.clear()
	await _step(30)
	_check("varış portalında doğan oyuncu portalın önünde",
		absf(_player.global_position.x - arrival.global_position.x) < 2.0,
		"oyuncu x=%.1f, portal x=%.1f" % [_player.global_position.x, arrival.global_position.x])
	_check("varış portalında doğan oyuncu geri fırlatılmıyor", _travels.is_empty(),
		"istek=%s" % [_travels])

	Input.action_press(&"move_left")
	await _step(40)
	Input.action_release(&"move_left")
	await _step(10)
	_travels.clear()
	Input.action_press(&"move_right")
	var asked := await _wait_until(func() -> bool: return not _travels.is_empty(), 90)
	Input.action_release(&"move_right")
	_check("dışarı çıkıp yeniden girince portal tetikleniyor", asked, "istek=%s" % [_travels])
	GameState.end_travel()
	arrival.queue_free()
	await _step(2)


func _test_travel_locks_player() -> void:
	await _place(0.0)
	GameState.travel(SELF_SCENE, &"nowhere")
	Input.action_press(&"move_right")
	await _step(10)
	var vx := _player.velocity.x
	Input.action_release(&"move_right")
	_check("portal geçerken oyuncu dokunulmaz ve kontrolü kilitli",
		_player.is_invulnerable() and absf(vx) < 1.0,
		"dokunulmaz=%s, vx=%.1f" % [_player.is_invulnerable(), vx])
	var hp := GameState.health()
	var packet := DamagePacket.new()
	packet.amount = 30
	_player.hurtbox.take_hit(packet)
	_check("geçiş sırasında vuruş can götürmüyor", GameState.health() == hp,
		"can %d -> %d" % [hp, GameState.health()])
	# Zehir tiki dokunulmazlığı delip geçiyor; geçişte öldürürse ölüm sahnesi
	# karartma meşgulken kaybolur.
	_player.status.apply(StatusEffects.Kind.POISON, 40.0)
	await _step(40)
	_check("geçiş sırasında yanma ve zehir tiki can götürmüyor", GameState.health() == hp,
		"can %d -> %d" % [hp, GameState.health()])
	_player.status.clear()
	GameState.end_travel()
	_check("geçiş bitince kilit kalkıyor", not GameState.is_traveling())
	await _step(2)


func _test_travel_writes_nothing() -> void:
	GameState.add_souls(50)
	await get_tree().process_frame
	var ledger_before := SaveManager.read(SaveManager.LEDGER)
	var checkpoint_before := SaveManager.read(SaveManager.CHECKPOINT)
	var memory_before := GameState.checkpoint.to_dict()
	GameState.travel(SELF_SCENE, &"t_in")
	await get_tree().process_frame
	GameState.end_travel()
	_check("geçiş kontrol noktası ve Defter yazmıyor",
		SaveManager.read(SaveManager.LEDGER) == ledger_before
			and SaveManager.read(SaveManager.CHECKPOINT) == checkpoint_before
			and GameState.checkpoint.to_dict() == memory_before)


func _test_kills_survive_travel() -> void:
	await _place(-600.0)
	var enemy := load(ENEMY_SCENE).instantiate() as Enemy
	enemy.data = load(GRUNT) as EnemyData
	enemy.spawn_id = "test/portal_kill"
	enemy.position = Vector2(600.0, 0.0)
	_world.add_child(enemy)
	await _step(3)
	var packet := DamagePacket.new()
	packet.amount = 99999
	enemy.hurtbox.take_hit(packet)
	GameState.travel(SELF_SCENE, &"t_in")
	GameState.end_travel()
	var again := load(ENEMY_SCENE).instantiate() as Enemy
	again.data = load(GRUNT) as EnemyData
	again.spawn_id = "test/portal_kill"
	again.position = Vector2(600.0, 0.0)
	_world.add_child(again)
	await _step(3)
	_check("öldürülen geçici düşman kısımlar arası geri gelmiyor",
		GameState.is_killed("test/portal_kill") and not is_instance_valid(again))


func _test_boss_exit_locked() -> void:
	var exit := _add_portal(&"t_boss_exit", &"t_in", 900.0)
	exit.requires_chapter = 1
	await _place(750.0)
	_travels.clear()
	var was_open := exit.is_open()
	Input.action_press(&"move_right")
	await _step(60)
	Input.action_release(&"move_right")
	_check("bölüm tamamlanmadan boss çıkış portalı kapalı",
		GameState.chapter() == 1 and not was_open and _travels.is_empty(),
		"bölüm=%d, açık=%s, istek=%s" % [GameState.chapter(), was_open, _travels])
	GameState.complete_chapter(1)
	_check("bölüm tamamlanınca açılıyor", exit.is_open(), "bölüm=%d" % GameState.chapter())
	exit.queue_free()
	await _step(2)


func _test_old_checkpoint_redirect() -> void:
	SaveManager.write(SaveManager.CHECKPOINT,
		{"scene_path": "res://scenes/levels/artik_yok.tscn", "shrine_id": "batik_kale"})
	GameState.load_game()
	var expected: String = GameState.SHRINE_INDEX.scenes.get(&"batik_kale", "")
	_check("eski kontrol noktası doğru sahneye yönleniyor",
		expected != "" and GameState.checkpoint.scene_path == expected,
		"yol=%s, dizin=%s" % [GameState.checkpoint.scene_path, expected])


func _test_section_clock_line() -> void:
	section("Kısım saati")
	var line := SectionClock.format_line("1-2", 702.4, 1, 17)
	_check("kısım saati log satırı biçimi", line == "[Kısım] 1-2: 11:42, ölüm 1, öldürülen 17", line)


# ---------------------------------------------------------------------------
# Zamanlı tuzaklar
# ---------------------------------------------------------------------------

func _test_fire_statue() -> void:
	section("Tuzaklar")
	await _place(80.0)
	var statue := load(FIRE_SCENE).instantiate() as FireStatue
	statue.damage = 15
	statue.direction = 1
	statue.position = Vector2(0.0, -20.0)
	_world.add_child(statue)
	var result := await _watch_first_hit(statue, 300)
	_check("ateş heykeli uyarı süresi kadar bekleyip yakıyor",
		result.warned >= 0 and result.hit >= 0
			and (result.hit - result.warned) / 60.0 >= statue.warn_time - 0.02
			and result.dropped == statue.damage
			and _player.status.is_active(StatusEffects.Kind.BURN),
		"uyarı→vuruş %.2f sn (en az %.2f), düşen=%d, yanma=%s" % [
			(result.hit - result.warned) / 60.0, statue.warn_time, result.dropped,
			_player.status.is_active(StatusEffects.Kind.BURN)])
	statue.queue_free()
	_player.status.clear()


func _test_arrow_crosses_section() -> void:
	await _place(0.0)
	var launcher := _add_launcher(-1200.0, 13)
	var result := await _watch_first_hit(launcher, 400)
	_check("ok uyarıdan sonra atılıyor ve 1200 pikseli boydan boya geçip vuruyor",
		result.warned >= 0 and result.hit > result.warned and result.dropped == 13,
		"uyarı=%d. kare, vuruş=%d. kare, düşen=%d" % [result.warned, result.hit, result.dropped])
	launcher.queue_free()
	_clear_arrows()
	await _step(2)


func _test_shield_blocks_arrow() -> void:
	await _place(0.0)
	GameState.collect("test/own_tahta_kalkan", 0, 0, &"tahta_kalkan")
	GameState.equip(&"tahta_kalkan")
	_player.set_facing(-1)
	Input.action_press(&"shoot")
	await _step(20)
	var shield := GameState.ITEM_CATALOG.find(&"tahta_kalkan").shield
	var launcher := _add_launcher(-1200.0, 20)
	var flags := [false]
	_player.blocked.connect(func(_perfect: bool) -> void: flags[0] = true)
	var hp := GameState.health()
	await _wait_until(func() -> bool: return flags[0] or GameState.health() < hp, 400)
	Input.action_release(&"shoot")
	var expected := roundi(20 * (1.0 - shield.block_reduction))
	_check("kalkan önden gelen oku karşılıyor",
		flags[0] and hp - GameState.health() == expected,
		"bloklandı=%s, düşen=%d, beklenen=%d" % [flags[0], hp - GameState.health(), expected])
	launcher.queue_free()
	_clear_arrows()
	GameState.unequip(Ledger.SLOT_OFFHAND)
	await _step(2)


func _test_crusher() -> void:
	await _place(0.0)
	var crusher := load(CRUSHER_SCENE).instantiate() as Crusher
	crusher.damage = 25
	crusher.position = Vector2(0.0, -220.0)
	_world.add_child(crusher)
	var result := await _watch_first_hit(crusher, 400)
	_check("ezen tavan uyarıdan sonra iniyor, altındakini vurup savuruyor",
		result.warned >= 0 and (result.hit - result.warned) / 60.0 >= crusher.warn_time - 0.02
			and result.dropped == 25 and result.state == &"Hurt",
		"uyarı→vuruş %.2f sn, düşen=%d, durum=%s" % [
			(result.hit - result.warned) / 60.0, result.dropped, result.state])
	crusher.queue_free()
	await _step(2)


func _test_pendulum() -> void:
	await _place(0.0)
	var blade := load(PENDULUM_SCENE).instantiate() as PendulumBlade
	blade.damage = 18
	blade.position = Vector2(0.0, -200.0)
	_world.add_child(blade)
	# Bıçak kenardan (en geniş açıdan) başlıyor; ortaya gelince vurur.
	var hp := GameState.health()
	var hit_frame := -1
	for frame in 120:
		await _step(1)
		if GameState.health() < hp:
			hit_frame = frame + 1
			break
	var quarter := blade.period / 4.0
	_check("sallanan bıçak salınımın ortasında vuruyor, kenarında vurmuyor",
		hit_frame > 0 and hit_frame / 60.0 >= quarter - 0.25 and hit_frame / 60.0 <= quarter + 0.2,
		"ilk vuruş %.2f sn, çeyrek periyot %.2f sn" % [hit_frame / 60.0, quarter])
	blade.queue_free()
	await _step(2)


func _test_trap_damage_by_zone() -> void:
	var damages: Array[int] = []
	for i in 3:
		damages.append((load("res://data/zones/zone_%d.tres" % (i + 1)) as ZoneProfile).trap_damage)
	_check("tuzak hasarı bölgeyle artıyor",
		damages[0] > 0 and damages[0] < damages[1] and damages[1] < damages[2], str(damages))


# ---------------------------------------------------------------------------
# Ortam tuzakları
# ---------------------------------------------------------------------------

func _test_poison_water() -> void:
	section("Ortam")
	await _place(-200.0)
	var water := _add_water(0.0)
	Input.action_press(&"move_right")
	await _wait_until(func() -> bool: return _player.global_position.x > -20.0, 120)
	var top_speed := 0.0
	for i in 40:
		await _step(1)
		top_speed = maxf(top_speed, absf(_player.velocity.x))
	Input.action_release(&"move_right")
	_player.velocity = Vector2.ZERO
	await _step(100)
	var poisoned := _player.status.is_active(StatusEffects.Kind.POISON)
	_check("zehirli su yavaşlatıyor ve zehirliyor",
		top_speed <= _player.max_speed * 0.5 + 1.0 and poisoned,
		"en yüksek hız=%.0f (sınır %.0f), zehir=%s" % [top_speed, _player.max_speed * 0.5, poisoned])
	_player.global_position = Vector2(-600.0, 0.0)
	await _step(3)
	Input.action_press(&"move_left")
	await _step(40)
	var outside := absf(_player.velocity.x)
	Input.action_release(&"move_left")
	_check("sudan çıkınca hız normale dönüyor", outside > _player.max_speed * 0.9,
		"hız=%.0f" % outside)
	water.queue_free()
	_player.status.clear()
	await _step(2)


func _test_antidote_in_water() -> void:
	var lost_plain := await _water_loss_in(3.0)
	GameState.collect("test/own_panzehir", 0, 0, &"panzehir_muskasi")
	GameState.equip(&"panzehir_muskasi")
	var lost_resist := await _water_loss_in(3.0)
	GameState.unequip(Ledger.SLOT_ACCESSORY_1)
	_check("Panzehir Muskası sudaki zehri de süzüyor",
		lost_plain > 0 and lost_resist < lost_plain,
		"muskasız %d, muskalı %d" % [lost_plain, lost_resist])


func _test_falling_platform() -> void:
	await _place(-600.0)
	var platform := _add_falling(400.0, -100.0)
	_player.global_position = Vector2(400.0, -101.0)
	var shook := await _wait_until(func() -> bool: return platform.state() == &"shaking", 60)
	var start := Time.get_ticks_msec()
	await _wait_until(func() -> bool: return platform.state() == &"fallen", 120)
	var fallen_at := Time.get_ticks_msec()
	var shake_secs := (fallen_at - start) / 1000.0
	var fell_through := await _wait_until(func() -> bool: return _player.global_position.y > -5.0, 90)
	start = fallen_at
	await _wait_until(func() -> bool: return platform.state() == &"solid", 400)
	var back_secs := (Time.get_ticks_msec() - start) / 1000.0
	_check("düşen platform basınca titreyip düşüyor, sonra geri geliyor",
		shook and fell_through and absf(shake_secs - platform.shake_time) < 0.15
			and absf(back_secs - platform.respawn_time) < 0.3,
		"titreme %.2f sn, oyuncu düştü=%s, geri gelme %.2f sn" % [shake_secs, fell_through, back_secs])
	platform.queue_free()
	await _step(2)


## Düşen platformda durmak güvenli konum sayılmıyor: düşünce boşluğa değil
## son sabit zemine dönülüyor.
func _test_safe_ground_ignores_falling_platform() -> void:
	await _place(-600.0)
	await _step(30)
	var ground_safe: Vector2 = _player._safe_position
	var platform := _add_falling(400.0, -100.0)
	_player.global_position = Vector2(400.0, -101.0)
	await _step(24)
	var on_platform: Vector2 = _player._safe_position
	_check("düşen platformda durmak güvenli konumu değiştirmiyor (sabit zeminde kalıyor)",
		on_platform.distance_to(ground_safe) < 1.0,
		"zemin %s, platformdayken %s" % [ground_safe, on_platform])
	platform.queue_free()
	await _place(0.0)


## Kenarda (ayağın ortası boşlukta) durmak güvenli konum sayılmıyor:
## oraya geri doğan oyuncu hemen yine düşüyordu. Düşen platformun ucu da
## sayılmıyor.
func _test_safe_ground_skips_edges() -> void:
	await _place(-600.0)
	var ledge := StaticBody2D.new()
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(200.0, 20.0)
	shape.shape = rect
	shape.position = Vector2(0.0, 10.0)
	ledge.add_child(shape)
	ledge.position = Vector2(1000.0, -100.0)
	_world.add_child(ledge)
	_player.velocity = Vector2.ZERO
	_player.global_position = Vector2(1000.0, -101.0)
	await _step(30)
	var middle: Vector2 = _player._safe_position
	_player.velocity = Vector2.ZERO
	_player.global_position = Vector2(1102.0, -101.0)
	await _step(30)
	var at_edge: Vector2 = _player._safe_position
	_check("çıkıntının ortası güvenli, ucu değil",
		absf(middle.x - 1000.0) < 2.0 and at_edge.distance_to(middle) < 1.0,
		"orta %s, uçtayken %s" % [middle, at_edge])
	ledge.queue_free()

	await _place(-600.0)
	await _step(30)
	var ground_safe: Vector2 = _player._safe_position
	var platform := _add_falling(400.0, -100.0)
	_player.velocity = Vector2.ZERO
	_player.global_position = Vector2(462.0, -101.0)
	await _step(24)
	_check("düşen platformun ucunda durmak güvenli konumu değiştirmiyor",
		_player._safe_position.distance_to(ground_safe) < 1.0,
		"zemin %s, uçtayken %s" % [ground_safe, _player._safe_position])
	platform.queue_free()
	await _place(0.0)


func _arena_enemy(spawn_id: String, x: float) -> Enemy:
	var enemy := load(ENEMY_SCENE).instantiate() as Enemy
	enemy.data = load("res://data/enemies/z1_kemik_asker.tres") as EnemyData
	enemy.spawn_id = spawn_id
	enemy.position = Vector2(x, 0.0)
	_world.add_child(enemy)
	return enemy


func _arena(arena_id: String, x: float, ids: PackedStringArray) -> ArenaGate:
	var gate := load("res://scenes/world/arena_gate.tscn").instantiate() as ArenaGate
	gate.arena_id = arena_id
	gate.enemy_ids = ids
	gate.position = Vector2(x, 0.0)
	_world.add_child(gate)
	return gate


func _test_arena_gate() -> void:
	section("Kilitli arena")
	GameState.ledger.flags.erase("arena/test/arena_1")
	await _place(-600.0)
	var a := _arena_enemy("test/arena_e1", 1900.0)
	var b := _arena_enemy("test/arena_e2", 2100.0)
	var gate := _arena("test/arena_1", 2000.0, PackedStringArray(["test/arena_e1", "test/arena_e2"]))
	await _step(3)
	_check("girmeden arena açık", not gate.is_closed())
	_player.global_position = Vector2(2000.0, -2.0)
	var closed := await _wait_until(func() -> bool: return gate.is_closed(), 30)
	_check("içeride düşman varken giren oyuncu için duvarlar kapanıyor", closed)
	a.die()
	await _step(2)
	_check("bir düşman kalınca hâlâ kapalı", gate.is_closed())
	b.die()
	await _step(2)
	_check("hepsi ölünce duvarlar açılıyor ve kalıcı bayrak yazılıyor",
		not gate.is_closed() and GameState.has_flag("arena/test/arena_1"))
	gate.queue_free()
	a.queue_free()
	b.queue_free()
	await _place(-600.0)
	var c := _arena_enemy("test/arena_e3", 1900.0)
	var again := _arena("test/arena_1", 2000.0, PackedStringArray(["test/arena_e3"]))
	await _step(3)
	_player.global_position = Vector2(2000.0, -2.0)
	await _step(15)
	_check("temizlenmiş arena düşmanı geri gelse de bir daha kapanmıyor", not again.is_closed())
	again.queue_free()
	c.queue_free()
	GameState.ledger.flags.erase("arena/test/arena_2")
	await _place(-600.0)
	var d := _arena_enemy("test/arena_e4", 1900.0)
	var fresh := _arena("test/arena_2", 2000.0, PackedStringArray(["test/arena_e4"]))
	await _step(3)
	_player.global_position = Vector2(2000.0, -2.0)
	await _wait_until(func() -> bool: return fresh.is_closed(), 30)
	GameState.player_died.emit(0)
	await _step(2)
	_check("kapalı arenada ölmek duvarları açıyor (içeride kilitli kalınmıyor)",
		not fresh.is_closed() and not GameState.has_flag("arena/test/arena_2"))
	fresh.queue_free()
	d.queue_free()
	# Arena 1550..2450; düşman kenarda, oyuncu dışarıda algı menzilinde.
	GameState.ledger.flags.erase("arena/test/arena_3")
	await _place(1380.0)
	var e := _arena_enemy("test/arena_e5", 1620.0)
	var lure := _arena("test/arena_3", 2000.0, PackedStringArray(["test/arena_e5"]))
	await _step(60)
	_check("arena düşmanı dışarıdaki oyuncuyu kovalamıyor (dışarı çekilemiyor)",
		e.global_position.x > 1560.0 and not lure.is_closed(), "x %.0f" % e.global_position.x)
	_player.global_position = Vector2(1600.0, -2.0)
	var edge := await _wait_until(func() -> bool: return lure.is_closed(), 30)
	_check("arenanın kenarından girince duvarlar kapanıyor", edge)
	await _step(30)
	_check("duvarlar kapanınca arena düşmanı uyanıp saldırıyor",
		e.state_machine.current_state.name in [&"Chase", &"Attack"],
		"x %.0f, durum %s" % [e.global_position.x, e.state_machine.current_state.name])
	lure.queue_free()
	e.queue_free()
	await _place(0.0)


func _test_arena_portal() -> void:
	section("Kısım çıkışı")
	for flag in ["arena/test/a1", "arena/test/a2", "portal/test"]:
		GameState.ledger.flags.erase(flag)
	var portal := load("res://scenes/world/portal.tscn").instantiate() as Portal
	portal.label = "Çıkış"
	portal.section_id = "test"
	portal.requires_arenas = PackedStringArray(["test/a1", "test/a2"])
	portal.position = Vector2(-3000.0, 0.0)
	_world.add_child(portal)
	await _step(2)
	var label := (portal.get_node(^"Label") as Label).text
	_check("arenalar temizlenmeden portal kapalı ve sayıyı gösteriyor",
		not portal.is_open() and label.contains("0/2"), label)
	GameState.set_flag("arena/test/a1")
	await _step(1)
	label = (portal.get_node(^"Label") as Label).text
	_check("bir arena temizlenince sayı 1/2", not portal.is_open() and label.contains("1/2"), label)
	GameState.set_flag("arena/test/a2")
	await _step(1)
	_check("ikisi temizlenince portal açılıyor ve açıldığı kalıcı yazılıyor",
		portal.is_open() and GameState.has_flag("portal/test"))
	portal.queue_free()
	GameState.ledger.flags.erase("arena/test/a1")
	GameState.ledger.flags.erase("arena/test/a2")
	var later := load("res://scenes/world/portal.tscn").instantiate() as Portal
	later.section_id = "test"
	later.requires_arenas = PackedStringArray(["test/a1", "test/a2"])
	later.position = Vector2(-3000.0, 0.0)
	_world.add_child(later)
	await _step(2)
	_check("bir kez açılmış portal bir daha kapanmıyor (arena bayrakları olmasa da)", later.is_open())
	later.queue_free()
	var saved := GameState.checkpoint.scene_path
	GameState.checkpoint.scene_path = "res://scenes/levels/zones/z1_s3.tscn"
	_check("eski kayıt: kontrol noktasından önceki kısımlar açık sayılıyor",
		GameState.section_unlocked_by_progress("z1_s1") and GameState.section_unlocked_by_progress("z1_s2")
			and not GameState.section_unlocked_by_progress("z1_s3")
			and not GameState.section_unlocked_by_progress("z2_s1"))
	GameState.checkpoint.scene_path = saved
	await _step(2)


func _test_small_fixes() -> void:
	section("Küçük düzeltmeler")
	await _place(-700.0)
	var dummy: Node2D = load("res://scenes/enemies/dummy.tscn").instantiate()
	dummy.position = Vector2(-600.0, 0.0)
	_world.add_child(dummy)
	await _step(5)
	Input.action_press(&"move_right")
	await _step(50)
	Input.action_release(&"move_right")
	_check("oyuncu kuklanın içinden geçebiliyor", _player.global_position.x > -520.0,
		"x=%.0f" % _player.global_position.x)
	dummy.queue_free()

	SceneFader._busy = true
	SceneFader.change_scene("res://scenes/levels/test_arena.tscn")
	var queued: String = SceneFader.queued_scene()
	SceneFader._queued = ""
	SceneFader._busy = false
	_check("karartma sürerken istenen sahne geçişi kaybolmuyor, sıraya giriyor",
		queued == "res://scenes/levels/test_arena.tscn", "'%s'" % queued)

	await _place(0.0)
	var far := load(ENEMY_SCENE).instantiate() as Enemy
	far.data = load("res://data/enemies/z1_kemik_asker.tres") as EnemyData
	far.spawn_id = "test/far"
	far.position = Vector2(3200.0, 0.0)
	_world.add_child(far)
	var culler := EnemyCuller.new()
	culler.player = _player
	add_child(culler)
	await _wait_seconds(0.4)
	var slept := far.process_mode == Node.PROCESS_MODE_DISABLED
	_player.global_position = Vector2(2900.0, -2.0)
	await _wait_seconds(0.4)
	_check("uzaktaki düşman uyutuluyor, oyuncu yaklaşınca uyanıyor",
		slept and far.process_mode == Node.PROCESS_MODE_INHERIT)
	culler.queue_free()
	far.queue_free()
	await _place(0.0)


func _test_platform_does_not_respawn_inside_player() -> void:
	await _place(-600.0)
	# Alçak platform: düştükten sonra yerde duran oyuncunun gövdesi onun
	# eski yerine giriyor.
	var platform := _add_falling(800.0, -30.0)
	_player.global_position = Vector2(800.0, -31.0)
	await _wait_until(func() -> bool: return platform.state() == &"fallen", 120)
	await _step(int((platform.respawn_time + 0.5) * 60.0))
	var still_fallen := platform.state() == &"fallen"
	_player.global_position = Vector2(500.0, 0.0)
	var back := await _wait_until(func() -> bool: return platform.state() == &"solid", 60)
	_check("geri gelen platform oyuncuyu içine almıyor",
		still_fallen and back, "oyuncu altındayken düşük kaldı=%s, çekilince geldi=%s" % [still_fallen, back])
	platform.queue_free()
	await _step(2)


func _test_moving_platform() -> void:
	await _place(-1500.0)
	var platform := load(MOVING_SCENE).instantiate() as MovingPlatform
	platform.travel = Vector2(300.0, 0.0)
	platform.period = 3.0
	platform.position = Vector2(-1000.0, -100.0)
	_world.add_child(platform)
	await _step(2)
	_player.global_position = Vector2(-1000.0, -101.0)
	await _step(6)
	var start_x := _player.global_position.x
	await _step(90)
	var moved := _player.global_position.x - start_x
	_check("hareketli platform üstündeki oyuncuyu taşıyor",
		moved >= platform.travel.x * 0.8, "girdisiz yer değiştirme=%.0f piksel" % moved)
	platform.queue_free()
	await _step(2)


func _add_water(x: float) -> PoisonWater:
	var water := load(WATER_SCENE).instantiate() as PoisonWater
	# Yüzey düğümün konumunda, su aşağı uzanıyor: zeminde duran oyuncu
	# yüzeyin 40 piksel altında, suyun içinde.
	water.size = Vector2(500.0, 60.0)
	water.position = Vector2(x, -40.0)
	_world.add_child(water)
	return water


## Oyuncuyu suyun içinde seconds kadar bekletip kaybettiği canı döner.
func _water_loss_in(seconds: float) -> int:
	await _place(-200.0)
	_player.status.clear()
	var water := _add_water(-200.0)
	await _step(2)
	var hp := GameState.health()
	await _step(int(seconds * 60.0))
	water.queue_free()
	await _step(2)
	_player.status.clear()
	return hp - GameState.health()


func _add_falling(x: float, y: float) -> FallingPlatform:
	var platform := load(FALLING_SCENE).instantiate() as FallingPlatform
	platform.position = Vector2(x, y)
	_world.add_child(platform)
	return platform


## Tuzağın uyarı karesini ve oyuncunun ilk hasar aldığı kareyi döner.
func _watch_first_hit(trap: Node, max_frames: int) -> Dictionary:
	var result := {"warned": -1, "hit": -1, "dropped": 0, "state": &""}
	var frame := [0]
	trap.warned.connect(func() -> void:
		if result.warned < 0:
			result.warned = frame[0])
	var hp := GameState.health()
	for _i in max_frames:
		await _step(1)
		frame[0] += 1
		if GameState.health() < hp:
			result.hit = frame[0]
			result.dropped = hp - GameState.health()
			result.state = _player.state_machine.current_state.name
			break
	return result


## Silinen fırlatıcının uçuştaki okları sahnede kalıyor; sonraki teste
## çarpmasınlar.
func _clear_arrows() -> void:
	for child in _world.get_children():
		if child is TrapArrow:
			child.queue_free()


func _add_launcher(x: float, damage: int) -> ArrowLauncher:
	var launcher := load(LAUNCHER_SCENE).instantiate() as ArrowLauncher
	launcher.damage = damage
	launcher.direction = 1
	# Hemen uyarıya girsin: döngü uyarının başından başlıyor.
	launcher.phase = launcher.period - launcher.warn_time - launcher.active_time
	launcher.position = Vector2(x, -20.0)
	_world.add_child(launcher)
	return launcher


# ---------------------------------------------------------------------------
# Yardımcılar
# ---------------------------------------------------------------------------

func _build_world() -> void:
	_world = Node2D.new()
	add_child(_world)
	_add_floor(-2000.0, 2000.0)
	_player = load(PLAYER_SCENE).instantiate() as Player
	_player.position = Vector2(0.0, 0.0)
	_world.add_child(_player)


func _add_floor(left: float, right: float) -> void:
	var body := StaticBody2D.new()
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(right - left, 40.0)
	shape.shape = rect
	shape.position = Vector2((left + right) / 2.0, 20.0)
	body.add_child(shape)
	_world.add_child(body)


func _add_portal(id: StringName, target: StringName, x: float) -> Portal:
	var portal := load(PORTAL_SCENE).instantiate() as Portal
	portal.portal_id = id
	portal.target_scene = SELF_SCENE
	portal.target_portal = target
	portal.label = "Test"
	portal.position = Vector2(x, 0.0)
	_world.add_child(portal)
	return portal


func _place(x: float) -> void:
	await _wait_until(func() -> bool: return not _player.is_invulnerable(), 120)
	GameState.heal_player(GameState.max_health())
	_player.velocity = Vector2.ZERO
	_player.global_position = Vector2(x, 0.0)
	await _step(10)


func _step(frames: int = 1) -> void:
	for _i in frames:
		await get_tree().physics_frame


func _wait_until(predicate: Callable, max_frames: int) -> bool:
	for _i in max_frames:
		if predicate.call():
			return true
		await _step(1)
	return predicate.call()
