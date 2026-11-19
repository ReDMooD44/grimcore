extends CanvasLayer

## Her sahne değişimini karartır: portal, dinlenme, ölüm. Ekran kararıyor,
## sahne değişiyor, yeni sahne bir kare çizildikten sonra ekran açılıyor.
## Bitince GameState.end_travel() ile oyuncunun kilidi kalkıyor.
##
## Autoload (SceneFader). class_name yok: autoload adıyla çağrılıyor.

signal fading_changed(active: bool)

## Kararma ve açılmanın her birinin süresi.
@export var duration: float = 0.35

var _rect: ColorRect = null
var _busy: bool = false
## Karartma sürerken gelen son istek: bitince o çalışır (ölüm ya da dinlenme
## bir geçişin ortasına denk gelirse kaybolmasın).
var _queued: String = ""


func _ready() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	_rect = ColorRect.new()
	_rect.color = Color(0, 0, 0, 0)
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_rect)


func is_busy() -> bool:
	return _busy


func queued_scene() -> String:
	return _queued


func change_scene(path: String) -> void:
	if _busy:
		_queued = path
		return
	_busy = true
	fading_changed.emit(true)
	await _fade_to(1.0)
	get_tree().change_scene_to_file(path)
	# Yeni sahnenin _ready'leri ve ilk çizimi bitsin.
	await get_tree().process_frame
	await get_tree().process_frame
	await _fade_to(0.0)
	_busy = false
	fading_changed.emit(false)
	GameState.end_travel()
	if not _queued.is_empty():
		var next := _queued
		_queued = ""
		change_scene(next)


func _fade_to(alpha: float) -> void:
	var tween := create_tween()
	tween.tween_property(_rect, "color:a", alpha, duration)
	await tween.finished
