extends Node

## Oyuncu ayarları (autoload Settings). Oyun kaydından ayrı bir dosyada
## (user://settings.json): yeni oyun ayarları silmez.
##
## Her değer set_value'da doğrulanıyor (tür, aralık, seçenek); dosyadan
## okunan bozuk ya da yanlış türdeki değer varsayılana dönüyor. Değişince
## hemen uygulanıyor (kare hızı, ses kanalları), dosyaya yazılıyor ve
## `changed` yayılıyor; dokunmatik düğmeler bunu dinleyip yeniden kuruluyor.
##
##   move_style       "joystick" | "dpad"
##   button_scale     0.8–1.5 (dokunmatik düğme boyutu)
##   button_opacity   0.3–1.0
##   layout           eylem -> [köşe, [x, y]] (tuş düzenleyicinin kaydı)
##   volume_*         0–100 (Master, Music, SFX kanalları)
##   quality          "pil" 30 FPS | "dengeli" 60 FPS | "yuksek" sınırsız + VSync
##   ui_scale         0 (otomatik: telefonda 1.25) | 1.0 | 1.25 | 1.5

const PATH := "user://settings.json"
const DEFAULTS := {
	"move_style": "joystick",
	"button_scale": 1.0,
	"button_opacity": 1.0,
	"layout": {},
	"volume_master": 80,
	"volume_music": 70,
	"volume_sfx": 80,
	"quality": "dengeli",
	"ui_scale": 0.0,
}
const BUSES := {"volume_master": &"Master", "volume_music": &"Music", "volume_sfx": &"SFX"}
const QUALITIES := ["pil", "dengeli", "yuksek"]
const UI_SCALES := [0.0, 1.0, 1.25, 1.5]

signal changed(key: String)

var path: String = PATH
var _values: Dictionary = {}


func _ready() -> void:
	_ensure_buses()
	load_file()


var move_style: String:
	get:
		return _values.get("move_style", DEFAULTS.move_style)
var button_scale: float:
	get:
		return float(_values.get("button_scale", DEFAULTS.button_scale))
var button_opacity: float:
	get:
		return float(_values.get("button_opacity", DEFAULTS.button_opacity))
var layout: Dictionary:
	get:
		return _values.get("layout", {})


func get_value(key: String) -> Variant:
	return _values.get(key, DEFAULTS.get(key))


func set_value(key: String, value: Variant) -> void:
	if not DEFAULTS.has(key):
		push_warning("Settings: bilinmeyen ayar '%s'" % key)
		return
	_values[key] = _clean(key, value)
	_apply(key)
	save_file()
	changed.emit(key)


func reset_layout() -> void:
	set_value("layout", {})


## Bütün ayarlar varsayılan (testler ve "varsayılana dön").
func reset_all() -> void:
	_values = DEFAULTS.duplicate(true)
	for key in DEFAULTS:
		_apply(key)
	save_file()
	changed.emit("")


## Başka bir dosya kullan (testler): o dosyayı okur.
func use_path(new_path: String) -> void:
	path = new_path
	load_file()


func load_file(from: String = "") -> void:
	var source := from if not from.is_empty() else path
	var data: Variant = {}
	if FileAccess.file_exists(source):
		var file := FileAccess.open(source, FileAccess.READ)
		if file != null:
			data = JSON.parse_string(file.get_as_text())
	if not data is Dictionary:
		data = {}
	_values = {}
	for key in DEFAULTS:
		_values[key] = _clean(key, data.get(key, DEFAULTS[key]))
		_apply(key)
	changed.emit("")


func save_file(to: String = "") -> void:
	var target := to if not to.is_empty() else path
	var file := FileAccess.open(target, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(_values, "\t"))


## Menülerin yazı ölçeği: otomatikte telefonda 1.25.
func effective_ui_scale() -> float:
	var value := float(get_value("ui_scale"))
	if value > 0.0:
		return value
	return 1.25 if TouchControls.is_touch_device() else 1.0


func _clean(key: String, value: Variant) -> Variant:
	var fallback: Variant = DEFAULTS[key]
	match key:
		"move_style":
			return value if value is String and value in ["joystick", "dpad"] else fallback
		"button_scale":
			return clampf(float(value), 0.8, 1.5) if value is float or value is int else fallback
		"button_opacity":
			return clampf(float(value), 0.3, 1.0) if value is float or value is int else fallback
		"layout":
			return _clean_layout(value)
		"volume_master", "volume_music", "volume_sfx":
			return clampi(int(value), 0, 100) if value is float or value is int else fallback
		"quality":
			return value if value is String and value in QUALITIES else fallback
		"ui_scale":
			if value is float or value is int:
				for option in UI_SCALES:
					if is_equal_approx(float(value), option):
						return option
			return fallback
	return fallback


## Düzen kaydı: eylem -> [köşe ("bl"/"br"/"tl"/"tr"), [x, y]]; bozuk kayıt atılır.
static func _clean_layout(value: Variant) -> Dictionary:
	var out := {}
	if not value is Dictionary:
		return out
	for action in value:
		var entry: Variant = value[action]
		if entry is Array and entry.size() == 2 and entry[0] in ["bl", "br", "tl", "tr"] \
				and entry[1] is Array and entry[1].size() == 2:
			out[String(action)] = [entry[0], [float(entry[1][0]), float(entry[1][1])]]
	return out


func _apply(key: String) -> void:
	match key:
		"quality":
			var quality: String = get_value("quality")
			Engine.max_fps = {"pil": 30, "dengeli": 60, "yuksek": 0}[quality]
			if DisplayServer.get_name() != "headless":
				DisplayServer.window_set_vsync_mode(
					DisplayServer.VSYNC_ENABLED if quality == "yuksek" else DisplayServer.VSYNC_ADAPTIVE)
		"volume_master", "volume_music", "volume_sfx":
			var bus := AudioServer.get_bus_index(BUSES[key])
			if bus < 0:
				return
			var volume := int(get_value(key))
			AudioServer.set_bus_mute(bus, volume == 0)
			AudioServer.set_bus_volume_db(bus, linear_to_db(maxf(volume / 100.0, 0.0001)))


## Music ve SFX kanalları yoksa ekler (sesler geldiğinde bu kanallara bağlanacak).
static func _ensure_buses() -> void:
	for name in [&"Music", &"SFX"]:
		if AudioServer.get_bus_index(name) < 0:
			AudioServer.add_bus()
			var index := AudioServer.bus_count - 1
			AudioServer.set_bus_name(index, name)
			AudioServer.set_bus_send(index, &"Master")
