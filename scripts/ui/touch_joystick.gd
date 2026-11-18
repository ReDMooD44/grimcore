class_name TouchJoystick
extends Node2D

## Yüzen joystick (sol el). Bölgeye (zone) ilk dokunan parmağı sahiplenir;
## taban dokunulan yerde belirir, topuz parmağı izler ama tabanın dışına
## çıkmaz. Yatay sapma yarıçapın DEAD_ZONE kadarını geçince yön -1 ya da 1,
## altında 0; dikey sapma yok sayılır. Yön değişince direction_changed
## yayılır, TouchControls de move_left / move_right eylemini basıp bırakır.
##
## Sahiplenilen parmak bölgeden ya da ekranın öbür ucuna kadar sürüklense
## de joystick'te kalır: sağdaki düğmelere basmaz. Parmak kalkınca taban
## boştaki yerine (home) döner.

signal direction_changed(direction: int)

const BASE_RADIUS := 90.0
const KNOB_RADIUS := 40.0
const DEAD_ZONE := 0.25

## Dokunuşun joystick açtığı alan (canvas koordinatı).
var zone: Rect2 = Rect2()
## Boştayken tabanın yeri.
var home: Vector2 = Vector2.ZERO:
	set(value):
		home = value
		if _index == -1:
			_base = value
			_knob = value
			queue_redraw()

var _index: int = -1
var _base: Vector2 = Vector2.ZERO
var _knob: Vector2 = Vector2.ZERO
var _dir: int = 0


## Bölgedeyse ve joystick boştaysa parmağı sahiplenir.
func press(index: int, at: Vector2) -> bool:
	if _index != -1 or not zone.has_point(at):
		return false
	_index = index
	_base = at
	_knob = at
	_set_direction(0)
	queue_redraw()
	return true


func drag(index: int, at: Vector2) -> void:
	if index != _index:
		return
	var offset := (at - _base).limit_length(BASE_RADIUS)
	_knob = _base + offset
	var dir := 0
	if absf(offset.x) >= BASE_RADIUS * DEAD_ZONE:
		dir = 1 if offset.x > 0.0 else -1
	_set_direction(dir)
	queue_redraw()


func release(index: int) -> void:
	if index != _index:
		return
	_index = -1
	_base = home
	_knob = home
	_set_direction(0)
	queue_redraw()


func release_all() -> void:
	if _index != -1:
		release(_index)


func owns(index: int) -> bool:
	return index == _index and _index != -1


func direction() -> int:
	return _dir


func _set_direction(dir: int) -> void:
	if dir == _dir:
		return
	_dir = dir
	direction_changed.emit(dir)


func _draw() -> void:
	var active := _index != -1
	draw_circle(_base, BASE_RADIUS, Color(1, 1, 1, 0.06 if active else 0.04))
	draw_arc(_base, BASE_RADIUS, 0.0, TAU, 48, Color(1, 1, 1, 0.35 if active else 0.18), 3.0)
	draw_circle(_knob, KNOB_RADIUS, Color(1, 1, 1, 0.45 if active else 0.15))
