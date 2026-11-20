class_name BackdropTextures
extends RefCounted

## Paralaks katmanlarının yer tutucu dokuları, kodla. Her bölge ve katman
## için bir kez üretilip bellekte tutuluyor. Küçük çözünürlükte (sahnede
## büyütülüyor) ve yatayda dikişsiz: dalgalar dokunun genişliğine tam
## oturan tam sayı devirli.
##
##   far  512x256  uzak dağ silueti ve yıkık kuleler
##   mid  512x256  sütunlar (bazıları kırık) ve taban
##   fog  256x64   ortası yoğun, yanlara sönen sis şeridi

const FAR_SIZE := Vector2i(512, 256)
const MID_SIZE := Vector2i(512, 256)
const FOG_SIZE := Vector2i(256, 64)

static var _cache: Dictionary = {}


static func make(look: ZoneLook, layer: StringName) -> Texture2D:
	var key := "%s/%s" % [look.id, layer]
	if _cache.has(key):
		return _cache[key]
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(key)
	var image: Image
	match layer:
		&"far":
			image = _far(look.far_color, rng)
		&"mid":
			image = _mid(look.mid_color, rng)
		_:
			image = _fog(look.fog_color, rng)
	var texture := ImageTexture.create_from_image(image)
	_cache[key] = texture
	return texture


static func _far(color: Color, rng: RandomNumberGenerator) -> Image:
	var w := FAR_SIZE.x
	var h := FAR_SIZE.y
	var image := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var phases := [rng.randf() * TAU, rng.randf() * TAU, rng.randf() * TAU]
	for x in w:
		var u := float(x) / w
		var top := 80.0 + 30.0 * sin(TAU * u + phases[0]) + 16.0 * sin(TAU * 3.0 * u + phases[1]) \
			+ 7.0 * sin(TAU * 7.0 * u + phases[2])
		image.fill_rect(Rect2i(x, h - int(top), 1, int(top)), color)
	# Yıkık kuleler: dişli tepe, biri yarım.
	for i in 3:
		var tw := rng.randi_range(18, 30)
		var tx := clampi(int(w * (i + 0.25) / 3.0) + rng.randi_range(-20, 20), 10, w - tw - 10)
		var th := rng.randi_range(130, 175)
		image.fill_rect(Rect2i(tx, h - th, tw, th), color)
		for tooth in range(0, tw, 8):
			image.fill_rect(Rect2i(tx + tooth, h - th - 6, 4, 6), color)
	return image


static func _mid(color: Color, rng: RandomNumberGenerator) -> Image:
	var w := MID_SIZE.x
	var h := MID_SIZE.y
	var image := Image.create(w, h, false, Image.FORMAT_RGBA8)
	image.fill_rect(Rect2i(0, h - 14, w, 14), color)
	for i in 4:
		var pw := 30
		var px := i * 128 + 24 + rng.randi_range(0, 50)
		var ph := rng.randi_range(150, 225)
		var broken := rng.randf() < 0.4
		image.fill_rect(Rect2i(px, h - ph, pw, ph), color)
		image.fill_rect(Rect2i(px - 4, h - 26, pw + 8, 12), color)
		if broken:
			# Kırık tepe: sütunun üstünden basamak basamak oyulmuş.
			var bite := Color(0, 0, 0, 0)
			for step in 4:
				var depth := rng.randi_range(6, 22)
				image.fill_rect(Rect2i(px + step * 8, h - ph, 8, depth), bite)
		else:
			image.fill_rect(Rect2i(px - 6, h - ph - 10, pw + 12, 10), color)
	return image


static func _fog(color: Color, rng: RandomNumberGenerator) -> Image:
	var w := FOG_SIZE.x
	var h := FOG_SIZE.y
	var image := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var p1 := rng.randf() * TAU
	var p2 := rng.randf() * TAU
	for x in w:
		var u := float(x) / w
		var thickness := 0.55 + 0.25 * sin(TAU * 2.0 * u + p1) + 0.2 * sin(TAU * 5.0 * u + p2)
		for y in h:
			var band := sin(PI * float(y) / (h - 1))
			image.set_pixel(x, y, Color(color.r, color.g, color.b, color.a * band * band * thickness))
	return image
