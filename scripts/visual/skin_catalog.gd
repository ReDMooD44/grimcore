class_name SkinCatalog
extends RefCounted

## Karakter görsellerinin kataloğu: hangi karakter hangi PNG'den, kaç kare,
## hangi hızda. Görseller art/ altında (lisansları CREDITS.md'de);
## yeniden dağıtımı yasak olanlar art/_ozel/ altında ve git'e girmiyor.
## Dosyası olmayan bir görünüş atlanır: karakter yer tutucu çokgeniyle kalır.
##
## Animasyon tanımı:
##   "file": "idle.png"     yatay şerit ya da ızgara (kare boyu "frame")
##   "dir": "idle"          ayrı kareler: <dir>/1.png, 2.png ...
##   "n": kare sayısı, "fps": hız, "loop": döngü
##   "cols": ızgaranın sütun sayısı (yoksa tek satır), "start": ilk kare
##   "frame": bu animasyona özel kare boyu (görünüşünkinden farklıysa)
##
## Görünüş: "base" klasör, "frame" kare boyu, "height" ekranda gövdenin
## boyu (piksel, body_scale 1 iken), "flip" kaynak sola bakıyorsa, "tint"
## renk tonu. Gövdenin ayakları, idle'ın ilk karesindeki dolu alanın alt
## ortasından bulunuyor; elle hizalama yok.

const ART := "res://art/"
const ENEMY_DEATH := {"file": "res://art/enemies/gothicvania/enemy_death.png", "n": 9, "fps": 16,
	"frame": Vector2i(81, 66)}

const SKINS := {
	&"player": {"base": "res://art/characters/fire_knight/", "frame": Vector2i(288, 128), "height": 54.0,
		"anims": {
			&"idle": {"dir": "idle", "n": 8, "fps": 10, "loop": true},
			&"run": {"dir": "run", "n": 8, "fps": 13, "loop": true},
			&"jump": {"dir": "jump_up", "n": 3, "fps": 12},
			&"double_jump": {"dir": "roll", "n": 8, "fps": 26},
			&"fall": {"dir": "jump_down", "n": 3, "fps": 10, "loop": true},
			&"dash": {"dir": "roll", "n": 8, "fps": 40},
			&"attack_1": {"dir": "atk1", "n": 11, "fps": 40},
			&"attack_2": {"dir": "atk2", "n": 19, "fps": 60},
			&"attack_3": {"dir": "atk3", "n": 28, "fps": 60},
			&"shoot": {"dir": "air_atk", "n": 8, "fps": 40},
			&"drink": {"dir": "idle", "n": 8, "fps": 6, "loop": true},
			&"hurt": {"dir": "take_hit", "n": 6, "fps": 18},
			&"block": {"dir": "defend", "n": 4, "fps": 18},
			&"death": {"dir": "death", "n": 13, "fps": 12},
		}},
	&"skeleton": {"base": "res://art/enemies/skeleton/", "frame": Vector2i(150, 150), "height": 56.0,
		"anims": {
			&"idle": {"file": "idle.png", "n": 4, "fps": 7, "loop": true},
			&"walk": {"file": "walk.png", "n": 4, "fps": 8, "loop": true},
			&"attack": {"file": "attack.png", "n": 8, "fps": 12},
			&"hurt": {"file": "take_hit.png", "n": 4, "fps": 14},
			&"death": {"file": "death.png", "n": 4, "fps": 8},
		}},
	&"skeleton_archer": {"base": "res://art/enemies/skeleton_archer/", "frame": Vector2i(80, 72), "height": 58.0,
		"flip": true,
		"anims": {
			&"idle": {"file": "idle.png", "n": 10, "fps": 8, "loop": true},
			&"walk": {"file": "walk.png", "n": 10, "fps": 12, "loop": true},
			&"attack": {"file": "attack.png", "n": 10, "fps": 14},
			&"death": {"file": "death.png", "n": 6, "fps": 8},
		}},
	&"rat": {"base": "res://art/enemies/rat/", "frame": Vector2i(70, 70), "height": 36.0,
		"anims": {
			&"idle": {"file": "idle.png", "n": 10, "fps": 10, "loop": true},
			&"walk": {"file": "run.png", "n": 8, "fps": 14, "loop": true},
			&"attack": {"file": "attack.png", "n": 12, "fps": 16},
			&"hurt": {"file": "hurt.png", "n": 3, "fps": 14},
			&"death": {"file": "death.png", "n": 6, "fps": 10},
		}},
	&"warrior": {"base": "res://art/enemies/medieval_warrior3/", "frame": Vector2i(135, 135), "height": 58.0,
		"tint": Color(0.95, 0.8, 0.66),
		"anims": {
			&"idle": {"file": "idle.png", "n": 10, "fps": 10, "loop": true},
			&"walk": {"file": "run.png", "n": 6, "fps": 10, "loop": true},
			&"attack": {"file": "attack1.png", "n": 4, "fps": 8},
			&"hurt": {"file": "hurt.png", "n": 3, "fps": 12},
			&"death": {"file": "death.png", "n": 9, "fps": 12},
		}},
	&"huntress": {"base": "res://art/enemies/huntress/", "frame": Vector2i(150, 150), "height": 54.0,
		"anims": {
			&"idle": {"file": "idle.png", "n": 8, "fps": 10, "loop": true},
			&"walk": {"file": "run.png", "n": 8, "fps": 12, "loop": true},
			&"attack": {"file": "attack1.png", "n": 5, "fps": 10},
			&"shoot": {"file": "attack3.png", "n": 7, "fps": 12},
			&"hurt": {"file": "hurt.png", "n": 3, "fps": 12},
			&"death": {"file": "death.png", "n": 8, "fps": 12},
		}},
	&"king": {"base": "res://art/enemies/medieval_king/", "frame": Vector2i(155, 155), "height": 56.0,
		"tint": Color(0.62, 0.92, 0.86),
		"anims": {
			&"idle": {"file": "idle.png", "n": 6, "fps": 8, "loop": true},
			&"walk": {"file": "run.png", "n": 8, "fps": 10, "loop": true},
			&"attack": {"file": "attack1.png", "n": 6, "fps": 10},
			&"hurt": {"file": "hurt.png", "n": 4, "fps": 12},
			&"death": {"file": "death.png", "n": 11, "fps": 12},
		}},
	&"ghoul": {"base": "res://art/enemies/gothicvania/", "frame": Vector2i(57, 60), "height": 54.0, "flip": true,
		"motion": "lunge",
		"anims": {
			&"idle": {"file": "burning_ghoul.png", "n": 16, "fps": 6, "loop": true},
			&"walk": {"file": "burning_ghoul.png", "n": 16, "fps": 14, "loop": true},
			&"attack": {"file": "burning_ghoul.png", "n": 16, "fps": 24},
			&"death": ENEMY_DEATH,
		}},
	&"skeleton_wizard": {"base": "res://art/enemies/gothicvania/", "frame": Vector2i(81, 66), "height": 54.0,
		"anims": {
			&"idle": {"file": "skeleton_wizard.png", "n": 5, "fps": 7, "loop": true},
			&"walk": {"file": "skeleton_wizard.png", "n": 5, "fps": 9, "loop": true},
			&"attack": {"file": "skeleton_wizard.png", "start": 5, "n": 10, "fps": 14},
			&"death": ENEMY_DEATH,
		}},
	&"ghost": {"base": "res://art/enemies/gothicvania/", "frame": Vector2i(64, 80), "height": 56.0,
		"tint": Color(0.75, 0.95, 1.0),
		"anims": {
			&"idle": {"file": "ghost_idle.png", "n": 7, "fps": 8, "loop": true},
			&"walk": {"file": "ghost_idle.png", "n": 7, "fps": 10, "loop": true},
			&"attack": {"file": "ghost_shriek.png", "n": 4, "fps": 8},
			&"death": {"file": "ghost_vanish.png", "n": 7, "fps": 12, "frame": Vector2i(64, 64)},
		}},
	&"fire_skull": {"base": "res://art/enemies/gothicvania/", "frame": Vector2i(96, 112), "height": 44.0, "flip": true,
		"motion": "pulse",
		"anims": {
			&"idle": {"file": "fire_skull.png", "n": 8, "fps": 10, "loop": true},
			&"walk": {"file": "fire_skull.png", "n": 8, "fps": 12, "loop": true},
			&"attack": {"file": "fire_skull.png", "n": 8, "fps": 18},
			&"death": ENEMY_DEATH,
		}},
	&"executioner": {"base": "res://art/_ozel/undead_executioner/", "frame": Vector2i(100, 100), "height": 58.0,
		"anims": {
			&"idle": {"file": "idle.png", "n": 4, "fps": 6, "loop": true, "cols": 5},
			&"walk": {"file": "idle.png", "n": 4, "fps": 8, "loop": true, "cols": 5},
			&"attack": {"file": "attacking.png", "n": 13, "fps": 14, "cols": 6},
			&"death": {"file": "death.png", "n": 20, "fps": 16, "cols": 10},
		}},
	&"nightborne": {"base": "res://art/_ozel/nightborne/", "frame": Vector2i(80, 80), "height": 50.0,
		"anims": {
			&"idle": {"file": "nightborne.png", "n": 9, "fps": 10, "loop": true, "cols": 23},
			&"walk": {"file": "nightborne.png", "start": 23, "n": 6, "fps": 10, "loop": true, "cols": 23},
			&"attack": {"file": "nightborne.png", "start": 46, "n": 12, "fps": 14, "cols": 23},
			&"hurt": {"file": "nightborne.png", "start": 69, "n": 5, "fps": 14, "cols": 23},
			&"death": {"file": "nightborne.png", "start": 92, "n": 23, "fps": 18, "cols": 23},
		}},
	# Dünya nesneleri: idle duruş; sandıkta open, portalda locked.
	&"chest_wood": {"base": "res://art/world/", "frame": Vector2i(48, 36), "height": 30.0, "prop": true,
		"anims": {
			&"idle": {"file": "chest_wood.png", "n": 1, "fps": 1},
			&"open": {"file": "chest_wood.png", "start": 1, "n": 4, "fps": 12},
		}},
	&"chest_gold": {"base": "res://art/world/", "frame": Vector2i(40, 25), "height": 26.0, "prop": true,
		"anims": {
			&"idle": {"file": "chest_gold.png", "n": 1, "fps": 1},
			&"open": {"file": "chest_gold.png", "start": 1, "n": 4, "fps": 12},
		}},
	&"portal": {"base": "res://art/world/", "frame": Vector2i(32, 32), "height": 112.0, "prop": true,
		"anims": {
			&"idle": {"file": "portal_rings.png", "start": 8, "n": 8, "fps": 10, "loop": true, "cols": 4},
			&"locked": {"file": "portal_rings.png", "start": 16, "n": 1, "fps": 1, "cols": 4},
		}},
	&"shrine": {"base": "res://art/world/", "frame": Vector2i(64, 64), "height": 46.0, "prop": true,
		"anims": {&"idle": {"file": "shrine_crystal.png", "n": 12, "fps": 10, "loop": true}}},
	# Mermiler
	&"fireball": {"base": "res://art/enemies/gothicvania/", "frame": Vector2i(26, 26), "height": 16.0, "projectile": true,
		"anims": {&"idle": {"file": "fireball.png", "n": 3, "fps": 12, "loop": true}}},
	&"bone_arrow": {"base": "res://art/projectiles/", "frame": Vector2i(18, 5), "height": 8.0, "projectile": true,
		"anims": {&"idle": {"file": "bone_arrow.png", "n": 1, "fps": 1, "loop": true}}},
	&"spear": {"base": "res://art/enemies/huntress/", "frame": Vector2i(60, 20), "height": 6.0, "projectile": true,
		"anims": {&"idle": {"file": "spear_move.png", "n": 4, "fps": 14, "loop": true}}},
}

## Düşman verisinin dosya adı -> görünüş.
const ENEMIES := {
	&"z1_kemik_asker": &"skeleton",
	&"z1_kemik_okcu": &"skeleton_archer",
	&"z1_magara_sicani": &"rat",
	&"z1_mahzen_bekcisi": &"executioner",
	&"z2_pasli_sovalye": &"warrior",
	&"z2_batik_ruh": &"ghost",
	&"z2_zipkinci": &"huntress",
	&"z2_bogulmus_kral": &"king",
	&"z3_kul_muhafizi": &"ghoul",
	&"z3_alev_cini": &"fire_skull",
	&"z3_kul_buyucusu": &"skeleton_wizard",
	&"z3_kul_lordu": &"nightborne",
}
## Aynı görünüşü paylaşan düşmanı ayırmak için ek ton.
const ENEMY_TINTS := {}
## Atan düşman -> mermi görünüşü (yoksa mermi çokgen kalır).
const PROJECTILES := {&"z3_kul_buyucusu": &"fireball", &"z2_zipkinci": &"spear",
	&"z1_kemik_okcu": &"bone_arrow"}

static var _frames: Dictionary = {}
static var _anchors: Dictionary = {}
static var _scales: Dictionary = {}


static func enemy_skin(data: EnemyData) -> StringName:
	if data == null:
		return &""
	return ENEMIES.get(StringName(data.resource_path.get_file().get_basename()), &"")


static func enemy_tint(data: EnemyData) -> Color:
	if data == null:
		return Color.WHITE
	return ENEMY_TINTS.get(StringName(data.resource_path.get_file().get_basename()), Color.WHITE)


static func projectile_skin(data: EnemyData) -> StringName:
	if data == null:
		return &""
	return PROJECTILES.get(StringName(data.resource_path.get_file().get_basename()), &"")


## Görünüşün dosyaları yerinde mi (idle'ın ilk karesi).
static func available(skin: StringName) -> bool:
	if not SKINS.has(skin):
		return false
	return ResourceLoader.exists(_first_path(skin, SKINS[skin].anims[&"idle"]))


static func info(skin: StringName) -> Dictionary:
	return SKINS.get(skin, {})


## Görünüşün SpriteFrames'i (bir kez kurulur, bütün kopyalar paylaşır).
static func frames(skin: StringName) -> SpriteFrames:
	if _frames.has(skin):
		return _frames[skin]
	if not available(skin):
		return null
	var sprite_frames := SpriteFrames.new()
	sprite_frames.remove_animation(&"default")
	var anims: Dictionary = SKINS[skin].anims
	for anim in anims:
		var spec: Dictionary = anims[anim]
		sprite_frames.add_animation(anim)
		sprite_frames.set_animation_speed(anim, float(spec.get("fps", 10)))
		sprite_frames.set_animation_loop(anim, bool(spec.get("loop", false)))
		for texture in _textures(skin, spec):
			sprite_frames.add_frame(anim, texture)
	_frames[skin] = sprite_frames
	return sprite_frames


## Animasyonun karesi için kaydırma: dolu alanın alt ortası (0, 0)'a gelsin.
static func anchor(skin: StringName, anim: StringName) -> Vector2:
	var key := "%s/%s" % [skin, anim]
	if _anchors.has(key):
		return _anchors[key]
	var spec: Dictionary = SKINS[skin].anims.get(anim, SKINS[skin].anims[&"idle"])
	var own_frame: bool = spec.has("frame") or anim == &"idle"
	if not own_frame:
		return anchor(skin, &"idle")
	var used := _used_rect(skin, spec)
	var result := Vector2(-(used.position.x + used.size.x * 0.5), -(used.position.y + used.size.y))
	_anchors[key] = result
	return result


## Ekrandaki ölçek: idle'daki gövde "height" piksel olsun.
static func scale_for(skin: StringName) -> float:
	if _scales.has(skin):
		return _scales[skin]
	var used := _used_rect(skin, SKINS[skin].anims[&"idle"])
	var result := float(SKINS[skin].get("height", 50.0)) / maxf(float(used.size.y), 1.0)
	_scales[skin] = result
	return result


static func _first_path(skin: StringName, spec: Dictionary) -> String:
	var base: String = SKINS[skin].base
	if spec.has("dir"):
		return "%s%s/1.png" % [base, spec.dir]
	var file: String = spec.file
	return file if file.begins_with("res://") else base + file


static func _textures(skin: StringName, spec: Dictionary) -> Array[Texture2D]:
	var out: Array[Texture2D] = []
	var base: String = SKINS[skin].base
	var count: int = spec.get("n", 1)
	if spec.has("dir"):
		for i in count:
			var path := "%s%s/%d.png" % [base, spec.dir, i + 1]
			if ResourceLoader.exists(path):
				out.append(load(path) as Texture2D)
		return out
	var sheet := load(_first_path(skin, spec)) as Texture2D
	if sheet == null:
		return out
	var frame: Vector2i = spec.get("frame", SKINS[skin].frame)
	var cols: int = spec.get("cols", maxi(sheet.get_width() / frame.x, 1))
	var start: int = spec.get("start", 0)
	for i in count:
		var index := start + i
		var atlas := AtlasTexture.new()
		atlas.atlas = sheet
		atlas.region = Rect2(Vector2((index % cols) * frame.x, (index / cols) * frame.y), Vector2(frame))
		out.append(atlas)
	return out


## Animasyonun ilk karesinde dolu (saydam olmayan) alan, kare koordinatında.
static func _used_rect(skin: StringName, spec: Dictionary) -> Rect2i:
	var textures := _textures(skin, spec)
	if textures.is_empty():
		return Rect2i(0, 0, 1, 1)
	var image := textures[0].get_image()
	if image == null or image.is_empty():
		var size := textures[0].get_size()
		return Rect2i(0, 0, int(size.x), int(size.y))
	if image.is_compressed():
		image.decompress()
	var used := image.get_used_rect()
	return used if used.size != Vector2i.ZERO else Rect2i(Vector2i.ZERO, image.get_size())
