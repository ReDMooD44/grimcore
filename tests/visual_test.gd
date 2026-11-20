extends TestKit

## Görsel altyapı testi: bölge görünüşleri (ZoneLook), kodla üretilen
## paralaks dokuları, Atmosphere katmanları, ışıklar ve kalite ayarı.
##
##     godot --headless --path . res://tests/visual_test.tscn

const PLAYER_SCENE := "res://scenes/player/player.tscn"
const SHRINE_SCENE := "res://scenes/world/shrine.tscn"
const PORTAL_SCENE := "res://scenes/world/portal.tscn"
const LOOKS := ["z1", "z2", "z3", "kamp"]


func _ready() -> void:
	isolate_save()
	print("")
	print("Grimcore görsel altyapı testi")
	await _step(5)

	_test_looks()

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
# Yardımcılar
# ---------------------------------------------------------------------------

func _step(frames: int = 1) -> void:
	for _i in frames:
		await get_tree().physics_frame


func _wait_until(predicate: Callable, max_frames: int) -> bool:
	for _i in max_frames:
		if predicate.call():
			return true
		await get_tree().physics_frame
	return predicate.call()
