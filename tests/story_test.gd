extends TestKit

## Hikaye, eğitim bölümü, jenerik ve ikinci asset turu testi.
##
##     godot --headless --path . res://tests/story_test.tscn

const TUTORIAL_SCENE := "res://scenes/levels/tutorial.tscn"
const SINGLE_JUMP_REACH := 186.0


func _ready() -> void:
	isolate_save()
	print("")
	print("Grimcore hikaye ve eğitim testi")

	await _test_cards()
	_test_menu_flow()
	await _test_story_triggers()
	await _test_tutorial()
	_test_credits()
	await _test_props()
	await _test_sounds()

	finish()


func _step(frames: int = 1) -> void:
	for _i in frames:
		await get_tree().physics_frame


func _click(target: Control) -> void:
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	target._gui_input(click)


# ---------------------------------------------------------------------------
# Kartlar
# ---------------------------------------------------------------------------

func _test_cards() -> void:
	section("Hikaye kartları")
	var lines: Array[String] = ["bir", "iki", "üç"]
	var cards := StoryCards.new(lines)
	add_child(cards)
	var done := [false]
	cards.finished.connect(func() -> void: done[0] = true)
	await _step(2)
	_check("ilk kart görünüyor", cards.text() == "bir", cards.text())
	_click(cards)
	_check("yazı belirirken dokunmak kartı geçmiyor, yazıyı tamamlıyor", cards.text() == "bir", cards.text())
	_click(cards)
	_check("ikinci dokunuş sonraki karta geçiyor", cards.text() == "iki", cards.text())
	await get_tree().create_timer(StoryCards.FADE_IN + 0.1).timeout
	_click(cards)
	await get_tree().create_timer(StoryCards.FADE_IN + 0.1).timeout
	_click(cards)
	_check("son karttan sonra bitiyor", done[0], "kart %d '%s'" % [cards.index(), cards.text()])
	cards.queue_free()

	var skipped := StoryCards.new(lines)
	add_child(skipped)
	var skip_done := [false]
	skipped.finished.connect(func() -> void: skip_done[0] = true)
	await _step(1)
	(skipped.get_node(^"Skip") as Button).pressed.emit()
	_check("Atla bütün kartları geçiyor", skip_done[0] and skipped.index() == 0)
	skipped.queue_free()

	var intro: Control = load("res://scenes/ui/intro.tscn").instantiate()
	add_child(intro)
	await _step(1)
	_check("giriş sahnesi beş kartlık hikayeyi gösteriyor",
		intro.cards().lines() == StoryText.INTRO and StoryText.INTRO.size() == 5)
	var view := get_viewport().get_visible_rect().size
	var label := intro.cards().get_child(1) as Label
	_check("kart ekranı kaplıyor, yazı satıra sığıyor (tek sütuna sıkışmıyor)",
		intro.cards().size.is_equal_approx(view) and label.size.x > view.x * 0.6,
		"kart %s, yazı %s, ekran %s" % [intro.cards().size, label.size, view])
	intro.queue_free()


func _test_menu_flow() -> void:
	section("Yeni oyun akışı")
	var menu := Control.new()
	menu.set_script(load("res://scripts/ui/main_menu.gd"))
	_check("yeni oyun giriş kartlarıyla başlıyor", menu.new_game_target() == "res://scenes/ui/intro.tscn")
	menu.free()
	var intro_script: GDScript = load("res://scripts/story/intro.gd")
	_check("girişten sonra eğitim bölümü", intro_script.get_script_constant_map()["NEXT_SCENE"] == TUTORIAL_SCENE)
	_check("eğitim kampa çıkıyor", Tutorial.CAMP_SCENE == GameState.DEFAULT_SCENE)
	_check("giriş, eğitim ve kamp müziği Kor Ocağı",
		Music.track_for("res://scenes/ui/intro.tscn") == &"kor_ocagi"
			and Music.track_for(TUTORIAL_SCENE) == &"kor_ocagi")


# ---------------------------------------------------------------------------
# Bölge kartı, boss sözleri, son
# ---------------------------------------------------------------------------

func _test_story_triggers() -> void:
	section("Bölge ve boss metinleri")
	var zone := Node.new()
	zone.scene_file_path = "res://scenes/levels/zones/z2_s1.tscn"
	Story._on_scene(zone)
	var first := Story.banner_text()
	_check("bölgeye ilk girişte başlık şeridi", first.begins_with("Batık Kale"), first)
	Story._on_scene(null)
	Story._on_scene(zone)
	_check("ikinci girişte şerit yok (bayrak kalıcı)",
		Story.banner_text() == "" and GameState.has_flag("story/zone_z2"))
	zone.free()

	var boss := load("res://scenes/enemies/enemy.tscn").instantiate() as Enemy
	boss.data = load("res://data/enemies/z3_kul_lordu.tres") as EnemyData
	boss.spawn_id = "test/story_boss"
	add_child(boss)
	await _step(2)
	_check("son boss kayıtlı ve izleniyor",
		boss.data.is_boss and Story._bosses.any(func(entry: Array) -> bool: return entry[0] == boss))
	boss.defeated.emit(boss.data)
	var line := Story.banner_text()
	_check("boss düşünce sözü görünüyor", line.contains("Kül Lordu"), line)
	var line_box := Story._line.get_parent() as Control
	_check("başlıksız söz altyazı gibi en altta, ortada ve dokunmatik tuşların arasında",
		is_equal_approx(line_box.anchor_top, 1.0) and line_box.offset_top >= -100.0
			and line_box.anchor_left > 0.2 and line_box.anchor_right < 0.66,
		"çapa %.1f, üst %.0f, yatay %.2f–%.2f" % [line_box.anchor_top, line_box.offset_top,
			line_box.anchor_left, line_box.anchor_right])
	await get_tree().create_timer(Story.ENDING_DELAY + 0.3, true).timeout
	var cards := Story.cards()
	_check("son boss düşünce son kartları açılıyor, oyun duruyor",
		cards != null and get_tree().paused and cards.lines() == StoryText.ENDING)
	if cards != null:
		cards.finish()
	await _step(2)
	_check("son kartları bitince oyun devam ediyor", not get_tree().paused and Story.cards() == null)
	boss.defeated.emit(boss.data)
	await get_tree().create_timer(Story.ENDING_DELAY + 0.3, true).timeout
	_check("son bir kez gösteriliyor", Story.cards() == null)
	boss.queue_free()
	Story._on_scene(null)


# ---------------------------------------------------------------------------
# Eğitim bölümü
# ---------------------------------------------------------------------------

func _test_tutorial() -> void:
	section("Eğitim bölümü")
	var tutorial := load(TUTORIAL_SCENE).instantiate() as Tutorial
	var went := [""]
	tutorial.go_to = func(path: String) -> void: went[0] = path
	add_child(tutorial)
	await _step(10)
	var player := tutorial.get_node(^"Player") as Player
	var signs := tutorial.find_children("Sign*", "Label", true, false)
	_check("oyuncu, arayüz ve her istasyonun tabelası var",
		player != null and tutorial.has_node(^"UI/Hud") and tutorial.has_node(^"GameMenu")
			and tutorial.has_node(^"TouchControls") and signs.size() == Tutorial.SIGNS.size(),
		"tabela %d" % signs.size())
	_check("oyuncu zeminde başlıyor", player.is_on_floor(), str(player.global_position))
	var keyboard: bool = signs.any(func(sign: Label) -> bool: return sign.text.contains("Boşluk"))
	_check("bilgisayarda tabelalar tuş adlarını yazıyor", keyboard)
	_check("kukla, ok atar ve çıkış var",
		not tutorial.find_children("*", "Dummy", true, false).is_empty()
			and not tutorial.find_children("*", "ArrowLauncher", true, false).is_empty()
			and tutorial.has_node(^"World/Exit"))
	var pit := Tutorial.PIT.y - Tutorial.PIT.x
	_check("çukur tek zıplamayla geçilmiyor", pit > SINGLE_JUMP_REACH, "%.0f piksel" % pit)
	var bottoms := {}
	for node in tutorial.find_children("Visual", "Polygon2D", true, false):
		if node.get_parent() is StaticBody2D:
			bottoms[(node as Polygon2D).polygon[2].y] = true
	var launcher := tutorial.find_children("*", "ArrowLauncher", true, false)[0] as ArrowLauncher
	_check("zemin ve duvarların dibi aynı (duvar havada durmuyor), ok ekran dışından gelmiyor",
		bottoms.keys() == [Tutorial.GROUND_BOTTOM] and launcher.max_distance <= 500.0,
		"dipler %s, menzil %.0f" % [bottoms.keys(), launcher.max_distance])

	# Zıpla + havada dash ile çukuru geçmek.
	player.global_position = Vector2(Tutorial.PIT.x - 160.0, -2.0)
	player.velocity = Vector2.ZERO
	await _step(6)
	Input.action_press(&"move_right")
	var reached := false
	for _i in 120:
		await _step(1)
		if player.global_position.x >= Tutorial.PIT.x - 14.0:
			reached = true
			break
	Input.action_press(&"jump")
	await _step(14)
	Input.action_release(&"jump")
	Input.action_press(&"dash")
	await _step(2)
	Input.action_release(&"dash")
	var landed := false
	for _i in 120:
		await _step(1)
		if player.is_on_floor():
			landed = true
			break
	Input.action_release(&"move_right")
	_check("koşup zıplayıp havada dash atınca çukurun öbür yanına iniliyor",
		reached and landed and player.global_position.x > Tutorial.PIT.y and absf(player.global_position.y) < 2.0,
		"konum %s" % player.global_position)

	tutorial.leave()
	tutorial.leave()
	_check("çıkış kampa gidiyor ve eğitim bitti bayrağı kalıcı",
		went[0] == GameState.DEFAULT_SCENE and GameState.has_flag(Tutorial.DONE_FLAG))
	tutorial.queue_free()
	await _step(2)


func _test_credits() -> void:
	section("Jenerik")
	var credits: Control = load("res://scenes/ui/credits.tscn").instantiate()
	add_child(credits)
	var text: String = credits.text()
	_check("CC-BY yapımcıları (chierit, Frakassets) jenerikte", text.contains("chierit") and text.contains("Frakassets"))
	_check("jenerik kaydırılabilir bir kutuda, Geri düğmesi var",
		credits.find_child("Scroll", true, false) is ScrollContainer and credits.find_child("Back", true, false) is Button)
	credits.queue_free()


# ---------------------------------------------------------------------------
# İkinci asset turu
# ---------------------------------------------------------------------------

func _test_props() -> void:
	section("Tezgâh, kukla, zehirli su, ok atar")
	var shrine := load("res://scenes/world/shrine.tscn").instantiate() as Shrine
	shrine.shop_stock = [&"demir_kilic"] as Array[StringName]
	add_child(shrine)
	var launcher := load("res://scenes/traps/arrow_launcher.tscn").instantiate() as ArrowLauncher
	launcher.direction = -1
	add_child(launcher)
	var water := load("res://scenes/traps/poison_water.tscn").instantiate() as PoisonWater
	add_child(water)
	var dummy := load("res://scenes/enemies/dummy.tscn").instantiate() as Dummy
	dummy.data = load("res://data/enemies/armored_dummy.tres") as EnemyData
	add_child(dummy)
	await _step(3)
	var counter := shrine.find_children("*", "ShopCounter", true, false)[0] as ShopCounter
	var counter_sprite := _sprite_with(counter, "shop_counter.png")
	_check("tezgâhta tüccar görseli, çokgenler gizli",
		counter_sprite != null and _visible_polygons(counter.get_node(^"Visual")) == 0)
	var dummy_sprite := _sprite_with(dummy, "dummy.png")
	_check("kukla görseli Visual'ın içinde (vuruş parlaması geçerli), zırhlısı gri",
		dummy_sprite != null and dummy_sprite.get_parent() == dummy.visual
			and dummy_sprite.self_modulate == TrapSkins.ARMORED_TINT)
	var launcher_sprite := _sprite_with(launcher, "launcher.png")
	_check("ok atarda büyük ve aydınlık taş gövde, sola bakıyor",
		launcher_sprite != null and launcher_sprite.flip_h
			and launcher_sprite.scale.x >= TrapSkins.LAUNCHER_SCALE - 0.01)
	var arrow := load("res://scenes/traps/trap_arrow.tscn").instantiate() as TrapArrow
	add_child(arrow)
	await _step(2)
	var arrow_sprite := _sprite_with(arrow, "arrow.png")
	_check("tuzak oku büyütülmüş", arrow_sprite != null and arrow_sprite.scale.x >= TrapSkins.SHOT_SCALE - 0.01)
	arrow.queue_free()
	var shaded := water.get_children().any(func(child: Node) -> bool:
		return child is Polygon2D and (child as Polygon2D).material is ShaderMaterial)
	_check("zehirli su gölgelendiriciyle çiziliyor", shaded)
	var archer := load("res://data/enemies/z1_kemik_okcu.tres") as EnemyData
	_check("Kemik Okçu kemik ok atıyor", SkinCatalog.projectile_skin(archer) == &"bone_arrow"
		and SkinCatalog.available(&"bone_arrow"))
	for node in [shrine, launcher, water, dummy]:
		node.queue_free()
	var theme := load(ProjectSettings.get_setting("gui/theme/custom")) as Theme
	_check("menü teması dokulu düğme ve panel veriyor",
		theme != null and theme.get_stylebox(&"normal", &"Button") is StyleBoxTexture
			and theme.get_stylebox(&"panel", &"PanelContainer") is StyleBoxTexture)
	await _step(2)


func _test_sounds() -> void:
	section("Yeni sesler")
	var heard: Array[StringName] = []
	AudioManager.played.connect(func(sound: StringName) -> void: heard.append(sound))
	GameState.rested.emit(&"test")
	GameState.travel_requested.emit("res://x.tscn", &"")
	GameState.player_died.emit(0)
	var player := load("res://scenes/player/player.tscn").instantiate() as Player
	add_child(player)
	await _step(1)
	player.blocked.emit(true)
	player.blocked.emit(false)
	var expected := [&"rest", &"portal", &"player_death", &"perfect_block", &"block"]
	_check("dinlenme, portal, ölüm ve kalkan sesleri çalıyor",
		expected.all(func(sound: StringName) -> bool: return heard.has(sound)), str(heard))
	var with_files := [&"block", &"drink", &"chest_open", &"boss_roar", &"buy", &"upgrade"].all(
		func(sound: StringName) -> bool:
			var variants := AudioManager.variants_for(sound)
			return not variants.is_empty() and not variants[0].resource_path.is_empty())
	_check("yeni seslerin dosyaları var (yer tutucu değil)", with_files)
	player.queue_free()
	await _step(1)


static func _sprite_with(root: Node, file: String) -> Sprite2D:
	for node in root.find_children("*", "Sprite2D", true, false):
		var sprite := node as Sprite2D
		if sprite.texture != null and sprite.texture.resource_path.ends_with(file):
			return sprite
	return null


static func _visible_polygons(root: Node) -> int:
	var count := 0
	for child in root.get_children():
		if child is Polygon2D and (child as Polygon2D).visible:
			count += 1
	return count
