class_name ZoneLook
extends Resource

## Bir bölgenin görünüşü (data/looks/<id>.tres): karanlık ortam tonu,
## paralaks katmanlarının renkleri, ışık renkleri ve ortam parçacıkları.
## Atmosphere sahne yüklenince buradan okuyor.
##
## Katman dokuları üç yerden, bu sırayla:
##   1. bu dosyada far_texture / mid_texture / fog_texture verilmişse o,
##   2. res://art/parallax/<id>_<katman>.png varsa o (PNG koymak yeterli),
##   3. yoksa BackdropTextures'ın kodla ürettiği yer tutucu.

const LAYERS: Array[StringName] = [&"far", &"mid", &"fog"]
const ART_DIR := "res://art/parallax/"
const LOOK_DIR := "res://data/looks/"
const TUTORIAL_SCENE := "res://scenes/levels/tutorial.tscn"
const CAMP_SCENE := "res://scenes/levels/test_arena.tscn"

@export var id: StringName = &""
## CanvasModulate: dünyanın ortam tonu (ışık almayan yer bu kadar parlak).
@export var tint: Color = Color(0.65, 0.65, 0.72)

@export_group("Paralaks")
@export var far_color: Color = Color(0.13, 0.14, 0.2)
@export var mid_color: Color = Color(0.09, 0.1, 0.14)
@export var fog_color: Color = Color(0.5, 0.55, 0.65, 0.22)
@export var far_texture: Texture2D
@export var mid_texture: Texture2D
@export var fog_texture: Texture2D

@export_group("Zemin")
## Taş dokusunun bu bölgedeki tonu (zemin, duvar, platform).
@export var tile_tint: Color = Color.WHITE

@export_group("Işıklar")
@export var player_light: Color = Color(1.0, 0.85, 0.62)
@export var shrine_light: Color = Color(0.56, 0.85, 1.0)
@export var portal_light: Color = Color(0.72, 0.5, 1.0)

@export_group("Ortam parçacıkları")
@export var mote_color: Color = Color(0.85, 0.82, 0.72, 0.5)
## Parçacıkların ortalama hızı (piksel/sn); eksi y yukarı.
@export var mote_velocity: Vector2 = Vector2(6.0, 4.0)


## Sahne yolundan görünüş: zones/zN_* -> zN, kamp -> kamp, diğerleri null.
static func for_scene(path: String) -> ZoneLook:
	if path.contains("/zones/z"):
		return load_look(path.get_file().substr(0, 2))
	if path == CAMP_SCENE:
		return load_look("kamp")
	# Eğitim bölümü kampın altında, mahzenin girişi.
	if path == TUTORIAL_SCENE:
		return load_look("z1")
	return null


static func load_look(look_id: String) -> ZoneLook:
	var path := "%s%s.tres" % [LOOK_DIR, look_id]
	return load(path) as ZoneLook if ResourceLoader.exists(path) else null


func texture_for(layer: StringName) -> Texture2D:
	var explicit: Texture2D = {&"far": far_texture, &"mid": mid_texture, &"fog": fog_texture}.get(layer)
	if explicit != null:
		return explicit
	var art := "%s%s_%s.png" % [ART_DIR, id, layer]
	if ResourceLoader.exists(art):
		return load(art) as Texture2D
	return BackdropTextures.make(self, layer)


func layer_color(layer: StringName) -> Color:
	return {&"far": far_color, &"mid": mid_color, &"fog": fog_color}.get(layer, Color.WHITE)
