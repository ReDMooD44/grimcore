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
	_check("üç katmanın dokusu kodla üretiliyor (PNG yokken)", ok and textures[0] is ImageTexture)
	_check("bir bölgenin dokuları hızlı üretiliyor", ms < 150.0, "%.0f ms" % ms)
	_check("dokular bellekte saklanıyor (ikinci istekte aynısı)", z3.texture_for(&"far") == textures[0])
	_check("bölgelerin uzak katmanları farklı renkte",
		ZoneLook.load_look("z1").far_color != ZoneLook.load_look("z3").far_color)
	var far_image := textures[0].get_image()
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
