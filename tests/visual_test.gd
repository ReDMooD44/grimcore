extends TestKit

## Görsel altyapı testi: bölge görünüşleri (ZoneLook), kodla üretilen
## paralaks dokuları, Atmosphere katmanları, ışıklar ve kalite ayarı.
##
##     godot --headless --path . res://tests/visual_test.tscn

const PLAYER_SCENE := "res://scenes/player/player.tscn"
const SHRINE_SCENE := "res://scenes/world/shrine.tscn"
const PORTAL_SCENE := "res://scenes/world/portal.tscn"
const LOOKS := ["z1", "z2", "z3", "kamp"]

var _world: Node2D = null
var _player: Player = null


func _ready() -> void:
	isolate_save()
	print("")
	print("Grimcore görsel altyapı testi")
	await _step(5)

	_test_looks()
	_build_world()
	await _step(5)
	await _test_layers()
	await _test_lights()
	await _test_real_section()
	await _test_fx_overlay()
	await _test_fps()

	finish()


# ---------------------------------------------------------------------------
# Görünüşler ve dokular
# ---------------------------------------------------------------------------

func _test_looks() -> void:
	section("Bölge görünüşleri")
	var mapping := {
		"res://scenes/levels/zones/z1_s2.tscn": &"z1",
		"res://scenes/levels/zones/z2_s4.tscn": &"z2",
		"res://scenes/levels/zones/z3_s1.tscn": &"z3",
		"res://scenes/levels/test_arena.tscn": &"kamp",
	}
	var wrong: Array = []
	for path in mapping:
		var look := ZoneLook.for_scene(path)
		if look == null or look.id != mapping[path]:
			wrong.append(path)
	_check("sahne yolundan doğru görünüş seçiliyor", wrong.is_empty(), str(wrong))
	_check("ana menü ve test sahneleri atmosfersiz",
		ZoneLook.for_scene("res://scenes/ui/main_menu.tscn") == null and ZoneLook.for_scene("") == null)
	_check("her bölgenin ortam tonu kararmış ama okunur (0.4–0.85)",
		LOOKS.all(func(id: String) -> bool:
			var tint := ZoneLook.load_look(id).tint
			return tint.get_luminance() > 0.4 and tint.get_luminance() < 0.85))

	var started := Time.get_ticks_usec()
	var z3 := ZoneLook.load_look("z3")
	var textures: Array[Texture2D] = []
	for layer in ZoneLook.LAYERS:
		textures.append(z3.texture_for(layer))
	var ms := (Time.get_ticks_usec() - started) / 1000.0
	var ok := textures.all(func(t: Texture2D) -> bool: return t != null and t.get_width() >= 128 and t.get_height() >= 32)
	var bare := ZoneLook.new()
	bare.id = "png_yok"
	_check("PNG'si olan katman PNG'den, olmayan kodla üretiliyor",
		ok and textures[0].resource_path == "res://art/parallax/z3_far.png"
		and textures[1].resource_path == "res://art/parallax/z3_mid.png"
		and bare.texture_for(&"mid") is ImageTexture)
	_check("bir bölgenin dokuları hızlı üretiliyor", ms < 150.0, "%.0f ms" % ms)
	_check("dokular bellekte saklanıyor (ikinci istekte aynısı)", z3.texture_for(&"far") == textures[0])
	_check("bölgelerin uzak katmanları farklı renkte",
		ZoneLook.load_look("z1").far_color != ZoneLook.load_look("z3").far_color)
	var far_image := BackdropTextures.make(z3, &"far").get_image()
	_check("uzak katman yatayda dikişsiz (sol ve sağ kenar aynı yükseklikte)",
		_top_of(far_image, 0) == _top_of(far_image, far_image.get_width() - 1)
		or absi(_top_of(far_image, 0) - _top_of(far_image, far_image.get_width() - 1)) <= 3,
		"%d / %d" % [_top_of(far_image, 0), _top_of(far_image, far_image.get_width() - 1)])


## Sütundaki ilk opak pikselin satırı (siluetin tepesi).
static func _top_of(image: Image, x: int) -> int:
	for y in image.get_height():
		if image.get_pixel(x, y).a > 0.5:
			return y
	return image.get_height()


# ---------------------------------------------------------------------------
# Katmanlar
# ---------------------------------------------------------------------------

func _layer_root() -> Node2D:
	return _world.get_node_or_null(^"Atmosphere") as Node2D


func _parallaxes() -> Array[Parallax2D]:
	var found: Array[Parallax2D] = []
	for child in _layer_root().get_children():
		if child is Parallax2D:
			found.append(child)
	return found


func _test_layers() -> void:
	section("Atmosfer katmanları")
	_check("test sahnesine kendiliğinden atmosfer eklenmiyor",
		get_tree().current_scene.find_child("Atmosphere", true, false) == null)
	var look := ZoneLook.load_look("z1")
	Atmosphere.apply(_world, look)
	await _step(2)
	var root := _layer_root()
	_check("sahneye Atmosphere düğümü ekleniyor", root != null)
	if root == null:
		return
	var modulate := root.find_children("*", "CanvasModulate", false, false)
	_check("karanlık ortam tonu (CanvasModulate) bölgenin renginde",
		modulate.size() == 1 and (modulate[0] as CanvasModulate).color == look.tint)
	var layers := _parallaxes()
	var behind := layers.all(func(p: Parallax2D) -> bool: return p.z_index < 0)
	_check("üç paralaks katmanı dünyanın arkasında", layers.size() == 3 and behind, str(layers.size()))
	var textured := layers.size() == 3
	for i in layers.size():
		var sprite := layers[i].get_node_or_null(^"Sprite") as Sprite2D
		textured = textured and sprite != null and sprite.texture == look.texture_for(ZoneLook.LAYERS[i])
	_check("katmanların dokusu görünüşten (PNG ya da yer tutucu)", textured)
	var unlit := layers.all(func(p: Parallax2D) -> bool:
		return (p.get_node(^"Sprite") as Sprite2D).light_mask == 0)
	_check("arka plan ışık almıyor (ışıklar onu yeniden çizmiyor)", unlit)
	_check("uzak katman yakından yavaş kayıyor",
		layers.size() == 3 and layers[0].scroll_scale.x < layers[1].scroll_scale.x
		and layers[1].scroll_scale.x < layers[2].scroll_scale.x)
	var motes := Atmosphere.motes()
	var camera := _player.get_node(^"Camera2D")
	_check("ortam parçacıkları kameraya bağlı tek yayıcı, dünyada süzülüyor",
		motes != null and motes.get_parent() == camera and not motes.local_coords
		and motes.visibility_rect.size.x >= 1600.0)
	_check("dengeli kalitede 40 parçacık", motes != null and motes.amount == 40, str(motes.amount if motes else -1))

	Atmosphere.apply(_world, look)
	await _step(2)
	var count := 0
	for child in _world.get_children():
		if child.name.begins_with("Atmosphere"):
			count += 1
	var ground := 0
	for node in _world.find_children("*", "Polygon2D", true, false):
		if (node as Polygon2D).texture != null and node.name != Atmosphere.TOP_NAME:
			ground += 1
	_check("zemin çokgenine taş dokusu ve üst yüzey şeridi", ground >= 1, str(ground))
	_check("ikinci kez uygulamak katmanları çoğaltmıyor", count == 1 and Atmosphere.motes() != null
		and camera.get_children().filter(func(c: Node) -> bool: return c is GPUParticles2D).size() == 1)

	Settings.set_value("quality", "pil")
	await _step(2)
	var fog := _parallaxes()[2]
	_check("pil tasarrufunda sis yok, 24 parçacık", not fog.visible and Atmosphere.motes().amount == 24)
	Settings.set_value("quality", "yuksek")
	await _step(2)
	_check("yüksek kalitede sis var, 64 parçacık", _parallaxes()[2].visible and Atmosphere.motes().amount == 64)
	Settings.set_value("quality", "dengeli")
	await _step(2)


# ---------------------------------------------------------------------------
# Işıklar
# ---------------------------------------------------------------------------

static func _light_of(node: Node) -> PointLight2D:
	return node.get_node_or_null(NodePath(Atmosphere.LIGHT_NAME)) as PointLight2D


func _place(scene_path: String, x: float) -> Node2D:
	var node := load(scene_path).instantiate() as Node2D
	node.position = Vector2(x, 0.0)
	_world.add_child(node)
	return node


func _test_lights() -> void:
	section("Işıklar")
	var look := ZoneLook.load_look("z1")
	var near_shrine := _place(SHRINE_SCENE, 300.0)
	var near_portal := _place(PORTAL_SCENE, -320.0)
	var far_shrine := _place(SHRINE_SCENE, 5200.0)
	Atmosphere.apply(_world, look)
	await _step(20)
	var own := _light_of(_player)
	_check("oyuncunun etrafında yumuşak ışık, gölgesiz",
		own != null and own.enabled and not own.shadow_enabled and own.color == look.player_light)
	var shrine_light := _light_of(near_shrine)
	var portal_light := _light_of(near_portal)
	_check("tapınakta ve portalda kendi renginde ışık",
		shrine_light != null and portal_light != null
		and shrine_light.color.is_equal_approx(look.shrine_light) and portal_light.color == look.portal_light)
	_check("bütün ışıklar tek bir küçük dokuyu paylaşıyor",
		own != null and shrine_light != null and own.texture == shrine_light.texture
		and own.texture.get_width() <= 128)
	_check("ekrandaki ışıklar açık", shrine_light != null and shrine_light.enabled and portal_light.enabled)
	_check("ekran dışındaki ışık kapalı", _light_of(far_shrine) != null and not _light_of(far_shrine).enabled)
	_player.global_position = Vector2(5100.0, 0.0)
	var swapped := await _wait_until(func() -> bool:
		return _light_of(far_shrine).enabled and not shrine_light.enabled, 60)
	_check("oyuncu ilerleyince yeni ışık açılıyor, geride kalan kapanıyor", swapped)
	_player.global_position = Vector2(0.0, 0.0)
	await _step(20)
	var energies := {}
	for _i in 8:
		energies[snappedf(shrine_light.energy, 0.001)] = true
		await _step(3)
	_check("tapınak ışığı hafifçe titreşiyor", energies.size() > 2, str(energies.size()))

	Settings.set_value("quality", "pil")
	await _step(15)
	_check("pil tasarrufunda yalnızca oyuncunun ışığı", Atmosphere.active_lights() == 1 and own.enabled,
		str(Atmosphere.active_lights()))
	Settings.set_value("quality", "dengeli")
	await _step(15)
	_check("dengeliye dönünce ekrandaki ışıklar geri geliyor", shrine_light.enabled)
	for node in [near_shrine, near_portal, far_shrine]:
		node.queue_free()
	await _step(5)


func _test_real_section() -> void:
	section("Gerçek kısım")
	var scene: Node = load("res://scenes/levels/zones/z1_s1.tscn").instantiate()
	add_child(scene)
	await _step(5)
	Atmosphere.apply(scene, ZoneLook.load_look("z1"))
	await _step(20)
	var lights: Array[Node] = scene.find_children("*", "PointLight2D", true, false)
	_check("1-1'de tapınaklara, portallara ve oyuncuya ışık bağlanıyor", lights.size() >= 6, str(lights.size()))
	_check("aynı anda en fazla 4 ışık açık", Atmosphere.active_lights() <= 4, str(Atmosphere.active_lights()))
	scene.queue_free()
	await _step(5)


# ---------------------------------------------------------------------------
# Efekt katmanı ve fps
# ---------------------------------------------------------------------------

func _test_fx_overlay() -> void:
	section("Efekt katmanı")
	var overlay: CanvasLayer = GameFeel.overlay()
	_check("efekt katmanı dünyayı izliyor, HUD'un altında",
		overlay != null and overlay.follow_viewport_enabled and overlay.layer <= 1)
	FeelEvents.enemy_hit.emit(Vector2(100.0, 0.0), 12, true, false, false)
	await _step(1)
	var numbers := overlay.get_children().filter(func(n: Node) -> bool: return n is DamageNumber)
	var sparks := overlay.get_children().filter(func(n: Node) -> bool: return n is ParticleBurst)
	_check("hasar sayıları ve kıvılcımlar karanlık tondan etkilenmiyor (efekt katmanında)",
		numbers.size() >= 1 and sparks.size() >= 1, "%d / %d" % [numbers.size(), sparks.size()])
	_check("sayı dünyadaki isabet noktasının üstünde",
		not numbers.is_empty() and absf((numbers[0] as Node2D).position.x - 100.0) < 20.0)
	await _step(60)


func _test_fps() -> void:
	section("FPS göstergesi")
	var console: Node = get_node(^"/root/DevConsole")
	console.submit_password("1123")
	console.run("fps")
	await _step(40)
	_check("konsolda fps komutu köşede FPS ve açık ışık sayısını gösteriyor",
		console.fps_visible() and console.fps_text().begins_with("FPS ") and console.fps_text().contains("ışık"),
		console.fps_text())
	console.run("fps")
	_check("ikinci fps komutu göstergeyi kapatıyor", not console.fps_visible())
	console.close()


# ---------------------------------------------------------------------------
# Yardımcılar
# ---------------------------------------------------------------------------

func _build_world() -> void:
	_world = Node2D.new()
	add_child(_world)
	var body := StaticBody2D.new()
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(6000.0, 40.0)
	shape.shape = rect
	shape.position = Vector2(0.0, 20.0)
	body.add_child(shape)
	var visual := Polygon2D.new()
	visual.name = "Visual"
	visual.polygon = PackedVector2Array([Vector2(-3000, 0), Vector2(3000, 0), Vector2(3000, 40), Vector2(-3000, 40)])
	body.add_child(visual)
	_world.add_child(body)
	_player = load(PLAYER_SCENE).instantiate() as Player
	_world.add_child(_player)


func _step(frames: int = 1) -> void:
	for _i in frames:
		await get_tree().physics_frame


func _wait_until(predicate: Callable, max_frames: int) -> bool:
	for _i in max_frames:
		if predicate.call():
			return true
		await get_tree().physics_frame
	return predicate.call()
