class_name StoryCards
extends Control

## Tam ekran hikaye kartları: karanlık zemin, ortada tek kart yazısı.
## Dokunmak, tıklamak ya da bir tuşa basmak sonraki karta geçer; Atla hepsini
## geçer. Kartlar bitince `finished`. Oyun dururken de çalışır.

signal finished

## Bir kartın yazısı bu kadar sürede yavaşça belirir; bu sürede gelen
## dokunuş kartı geçmez, yazıyı tamamlar (yanlışlıkla atlanmasın).
const FADE_IN := 0.6

var _lines: Array[String] = []
var _index: int = -1
var _label: Label = null
var _hint: Label = null
var _fade: Tween = null
var _done: bool = false


func _init(lines: Array[String] = []) -> void:
	_lines = lines


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	# Önceden boyutu olmayan düğümlerde yalnızca çapa yetmiyor: kenar
	# boşlukları da sıfırlanmalı, yoksa kart 0 genişlikte kalıyor.
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var shade := ColorRect.new()
	shade.color = Color(0.03, 0.025, 0.04, 1.0)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)
	_label = Label.new()
	_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 80)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label.add_theme_font_size_override(&"font_size", 30)
	_label.add_theme_color_override(&"font_color", Color(0.9, 0.84, 0.7))
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_label)
	_hint = Label.new()
	_hint.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_hint.offset_top = -90.0
	_hint.offset_bottom = -50.0
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.add_theme_font_size_override(&"font_size", 22)
	_hint.add_theme_color_override(&"font_color", Color(0.82, 0.76, 0.66))
	_hint.text = "dokun" if TouchControls.is_touch_device() else "devam için bir tuşa bas"
	_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_hint)
	var skip := Button.new()
	skip.name = &"Skip"
	skip.text = "Atla"
	skip.custom_minimum_size = Vector2(140, 64)
	skip.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	skip.offset_left = -164.0
	skip.offset_right = -24.0
	skip.offset_top = 24.0
	skip.offset_bottom = 88.0
	skip.pressed.connect(finish)
	add_child(skip)
	next()


func lines() -> Array[String]:
	return _lines


func index() -> int:
	return _index


func text() -> String:
	return _label.text if _label != null else ""


## Sonraki kart; son karttan sonra biter.
func next() -> void:
	if _done:
		return
	_index += 1
	if _index >= _lines.size():
		finish()
		return
	_label.text = _lines[_index]
	_label.modulate.a = 0.0
	_fade = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_fade.tween_property(_label, ^"modulate:a", 1.0, FADE_IN)


func finish() -> void:
	if _done:
		return
	_done = true
	finished.emit()


func _gui_input(event: InputEvent) -> void:
	if _pressed(event):
		_advance()
		accept_event()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		_advance()
		get_viewport().set_input_as_handled()


func _advance() -> void:
	if _fade != null and _fade.is_running():
		_fade.kill()
		_label.modulate.a = 1.0
		return
	next()


## Dokunuş fareye çevriliyor (emulate_mouse_from_touch açık); ikisini birden
## saymak bir dokunuşta iki kart geçirirdi.
static func _pressed(event: InputEvent) -> bool:
	return event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT
