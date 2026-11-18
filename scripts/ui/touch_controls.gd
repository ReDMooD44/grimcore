class_name TouchControls
extends CanvasLayer

## Telefon için ekran düğmeleri. Dokunuşları kendisi izliyor: her parmak
## (dokunuş numarası) altındaki düğmenin eylemini basar, parmak kalkınca
## bırakır; parmak bir düğmeden ötekine kayarsa basılan da değişir (oklar
## arasında kaydırmak). Eylem, gerçek bir InputEventAction olarak yayılıyor:
## oyuncu kodu klavyedekiyle aynı yoldan çalışıyor, pause ve envanter gibi
## olay dinleyenler de alıyor. Çoklu dokunuş: bir parmak hareket ederken
## öbürü saldırır.
##
## Yalnızca dokunmatik ekranda görünür; masaüstünde denemek için proje
## ayarı grimcore/force_touch_controls. Oyun duraklatılınca (envanter,
## pause, tapınak, dükkân) gizlenir ve basılı her şeyi bırakır: o ekranların
## kendi düğmeleri var.
##
## Yerleşim 1152×648 tabanında, yatay ekran:
##   sol el     hareket: joystick ya da iki yön tuşu (grimcore/touch_move_style)
##   sağ alt    Saldır (en büyük, köşede), Zıpla, Dash, Yan el, İksir: tek
##              başparmakla ulaşılan bir yay
##   sağ üst    Menü (II) köşede, Çanta yanında; İksir'den uzak
## Ayrı bir etkileşim düğmesi yok: sandık, tapınak ya da tezgâhın önünde
## Saldır etkileşime girer.

const SETTING := &"grimcore/force_touch_controls"
## "joystick" (varsayılan) ya da "dpad".
const MOVE_STYLE_SETTING := &"grimcore/touch_move_style"

## eylem, yazı, yarıçap, köşe, köşeden uzaklık. 2. adımdaki düzen
## düzenleyicisi bu konumları kayıtlı değerlerle ezecek.
const LAYOUT := [
	[&"attack", "Saldır", 70, &"br", Vector2(105, 105)],
	[&"jump", "Zıpla", 54, &"br", Vector2(250, 80)],
	[&"dash", "Dash", 48, &"br", Vector2(235, 205)],
	[&"shoot", "Yan el", 48, &"br", Vector2(100, 240)],
	[&"heal", "İksir", 40, &"br", Vector2(340, 175)],
	[&"pause", "II", 40, &"tr", Vector2(60, 140)],
	[&"inventory", "Çanta", 40, &"tr", Vector2(160, 140)],
]
## Yalnızca yön tuşu modunda.
const DPAD_LAYOUT := [
	[&"move_left", "", 62, &"bl", Vector2(95, 100)],
	[&"move_right", "", 62, &"bl", Vector2(240, 100)],
]

var _buttons: Dictionary = {}   # eylem -> TouchVisual
var _radius: Dictionary = {}    # eylem -> yarıçap
var _places: Dictionary = {}    # eylem -> [köşe, uzaklık]
var _fingers: Dictionary = {}   # dokunuş numarası -> eylem
var _joystick: TouchJoystick = null
## Joystick'in şu an bastığı yön eylemi (&"" yoksa).
var _stick_action: StringName = &""


func _ready() -> void:
	layer = 30
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_viewport().size_changed.connect(_layout)
	rebuild()
	refresh_visibility()


func visible_on_this_device() -> bool:
	return is_touch_device()


## Telefon mu: dokunmatik ekran var ya da grimcore/force_touch_controls açık.
## Klavye yazılarını gizleyen her yer bunu soruyor. Her çağrıda yeniden
## okunuyor (testler ayarı değiştiriyor).
static func is_touch_device() -> bool:
	return DisplayServer.is_touchscreen_available() or bool(ProjectSettings.get_setting(SETTING, false))


## &"joystick" ya da &"dpad"; ayar yoksa ya da tanınmıyorsa joystick.
func move_style() -> StringName:
	var style := StringName(str(ProjectSettings.get_setting(MOVE_STYLE_SETTING, "joystick")))
	return style if style == &"dpad" else &"joystick"


## Düğmeleri ayara göre yeniden kurar (hareket stili değişince).
func rebuild() -> void:
	_release_all()
	for visual in _buttons.values():
		remove_child(visual)
		visual.queue_free()
	_buttons.clear()
	_radius.clear()
	_places.clear()
	if _joystick != null:
		remove_child(_joystick)
		_joystick.queue_free()
		_joystick = null
	var entries: Array = LAYOUT.duplicate()
	if move_style() == &"dpad":
		entries.append_array(DPAD_LAYOUT)
	else:
		_joystick = TouchJoystick.new()
		_joystick.direction_changed.connect(_on_stick_direction)
		add_child(_joystick)
	for entry in entries:
		var visual := TouchVisual.new()
		visual.radius = entry[2]
		visual.text = entry[1]
		visual.shape = {&"move_left": &"left", &"move_right": &"right"}.get(entry[0], &"")
		add_child(visual)
		_buttons[entry[0]] = visual
		_radius[entry[0]] = float(entry[2])
		_places[entry[0]] = [entry[3], entry[4]]
	_layout()


func refresh_visibility() -> void:
	var show := visible_on_this_device() and not get_tree().paused
	if visible and not show:
		_release_all()
	visible = show


func button_for(action: StringName) -> TouchVisual:
	return _buttons.get(action)


## Joystick modunda sol el joystick'i; yön tuşu modunda null.
func joystick() -> TouchJoystick:
	return _joystick


## Her düğmenin kapladığı kare (çakışma kontrolü için).
func button_rects() -> Array[Rect2]:
	var rects: Array[Rect2] = []
	for action in _buttons:
		var r: float = _radius[action]
		var center := (_buttons[action] as Node2D).position
		rects.append(Rect2(center - Vector2(r, r), Vector2(r, r) * 2.0))
	return rects


func _input(event: InputEvent) -> void:
	if not visible:
		return
	var touch := event as InputEventScreenTouch
	if touch != null:
		if touch.pressed:
			# Önce joystick: bölgesindeki ilk parmak onun.
			if _joystick != null and _joystick.press(touch.index, touch.position):
				return
			_press_finger(touch.index, _action_at(touch.position))
		elif _joystick != null and _joystick.owns(touch.index):
			_joystick.release(touch.index)
		else:
			_press_finger(touch.index, &"")
		return
	var drag := event as InputEventScreenDrag
	if drag != null and _joystick != null and _joystick.owns(drag.index):
		_joystick.drag(drag.index, drag.position)
		return
	if drag != null and _fingers.has(drag.index):
		var under := _action_at(drag.position)
		if under != _fingers[drag.index]:
			_press_finger(drag.index, under)


## Parmağın bastığı eylemi değiştirir: eskisini bırakır, yenisini basar.
func _press_finger(index: int, action: StringName) -> void:
	var old: StringName = _fingers.get(index, &"")
	if old == action:
		return
	if old != &"":
		_fingers.erase(index)
		if not _fingers.values().has(old):
			_send(old, false)
	if action != &"":
		var already := _fingers.values().has(action)
		_fingers[index] = action
		if not already:
			_send(action, true)


func _release_all() -> void:
	for index in _fingers.keys():
		_press_finger(index, &"")
	if _joystick != null:
		_joystick.release_all()


func _on_stick_direction(dir: int) -> void:
	var action: StringName = &""
	if dir < 0:
		action = &"move_left"
	elif dir > 0:
		action = &"move_right"
	if action == _stick_action:
		return
	if _stick_action != &"":
		_send(_stick_action, false)
	_stick_action = action
	if action != &"":
		_send(action, true)


func _send(action: StringName, pressed: bool) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = pressed
	Input.parse_input_event(event)
	var visual := _buttons.get(action) as TouchVisual
	if visual != null:
		visual.set_down(pressed)


func _action_at(at: Vector2) -> StringName:
	for action in _buttons:
		var visual := _buttons[action] as Node2D
		if visual.visible and visual.position.distance_to(at) <= _radius[action]:
			return action
	return &""


func _layout() -> void:
	var size := get_viewport().get_visible_rect().size
	if _joystick != null:
		# Sol %40, alt %65; boştayken taban sol altta.
		_joystick.zone = Rect2(0.0, size.y * 0.35, size.x * 0.4, size.y * 0.65)
		_joystick.home = Vector2(150.0, size.y - 150.0)
	for action in _buttons:
		var place: Array = _places[action]
		var offset: Vector2 = place[1]
		var at := Vector2.ZERO
		match place[0]:
			&"bl":
				at = Vector2(offset.x, size.y - offset.y)
			&"br":
				at = Vector2(size.x - offset.x, size.y - offset.y)
			&"tr":
				at = Vector2(size.x - offset.x, offset.y)
		(_buttons[action] as Node2D).position = at


func _process(_delta: float) -> void:
	refresh_visibility()


## Düğmenin görüntüsü: yarı saydam daire ve yazı (ya da çizilmiş üçgen);
## basılıyken parlar.
class TouchVisual extends Node2D:
	var radius: float = 60.0
	var text: String = "":
		set(value):
			if value != text:
				text = value
				queue_redraw()
	## &"left" / &"right": yazı yerine çizilmiş üçgen (yazı tipinde ok yok).
	var shape: StringName = &""
	var _down: bool = false

	func set_down(down: bool) -> void:
		_down = down
		queue_redraw()

	func _draw() -> void:
		draw_circle(Vector2.ZERO, radius, Color(1, 1, 1, 0.26 if _down else 0.10))
		draw_arc(Vector2.ZERO, radius, 0.0, TAU, 48, Color(1, 1, 1, 0.45), 3.0)
		if shape != &"":
			var r := radius * 0.4
			var dir := -1.0 if shape == &"left" else 1.0
			draw_colored_polygon(PackedVector2Array([Vector2(dir * r, 0.0),
				Vector2(-dir * r * 0.6, -r * 0.85), Vector2(-dir * r * 0.6, r * 0.85)]),
				Color(1, 1, 1, 0.85))
			return
		var font := ThemeDB.fallback_font
		var font_size := int(clampf(radius * 0.36, 15, 26))
		var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
		draw_string(font, Vector2(-width / 2.0, font_size * 0.35), text, HORIZONTAL_ALIGNMENT_LEFT,
			-1, font_size, Color(1, 1, 1, 0.85))
