class_name TouchControls
extends CanvasLayer

## Telefon için ekran düğmeleri. Dokunuşları kendisi izliyor: her parmak
## (dokunuş numarası) altındaki düğmenin eylemini basar, parmak kalkınca
## bırakır; parmak bir düğmeden ötekine kayarsa basılan da değişir (oklar
## arasında kaydırmak). Eylem, gerçek bir InputEventAction olarak yayılıyor:
## oyuncu kodu klavyedekiyle aynı yoldan çalışıyor (dash'in bas-bırak /
## basılı tut farkı da), pause ve envanter gibi olay dinleyenler de alıyor.
## Çoklu dokunuş: bir parmak okta, öbürü saldırıda.
##
## Yalnızca dokunmatik ekranda görünür; masaüstünde denemek için proje
## ayarı grimcore/force_touch_controls. Oyun duraklatılınca (envanter,
## pause) gizlenir: o ekranların kendi düğmeleri var. Etkileşim düğmesi
## yalnızca bir tapınak ya da sandığın alanındayken görünür.
##
## Yerleşim 1152×648 tabanında, yatay ekran: sol altta oklar, sağ altta
## Saldır (en büyük), Zıpla, Dash, Yan el; sağ üstte (HUD'un altında) İksir,
## Çanta, Pause; alt ortada Etkileşim.

const SETTING := &"grimcore/force_touch_controls"

## eylem, yazı, yarıçap, köşe, köşeden uzaklık
const LAYOUT := [
	[&"move_left", "", 70, &"bl", Vector2(100, 110)],
	[&"move_right", "", 70, &"bl", Vector2(260, 110)],
	[&"attack", "Saldır", 80, &"br", Vector2(120, 120)],
	[&"jump", "Zıpla", 62, &"br", Vector2(290, 90)],
	[&"dash", "Dash", 58, &"br", Vector2(130, 300)],
	[&"shoot", "Yan el", 58, &"br", Vector2(280, 250)],
	[&"heal", "İksir", 48, &"tr", Vector2(360, 150)],
	[&"inventory", "Çanta", 48, &"tr", Vector2(250, 150)],
	[&"pause", "II", 48, &"tr", Vector2(140, 150)],
	[&"interact", "E", 60, &"bc", Vector2(0, 110)],
]

var _buttons: Dictionary = {}   # eylem -> TouchVisual
var _radius: Dictionary = {}    # eylem -> yarıçap
var _fingers: Dictionary = {}   # dokunuş numarası -> eylem


func _ready() -> void:
	layer = 30
	process_mode = Node.PROCESS_MODE_ALWAYS
	for entry in LAYOUT:
		var visual := TouchVisual.new()
		visual.radius = entry[2]
		visual.text = entry[1]
		visual.shape = {&"move_left": &"left", &"move_right": &"right"}.get(entry[0], &"")
		add_child(visual)
		_buttons[entry[0]] = visual
		_radius[entry[0]] = float(entry[2])
	get_viewport().size_changed.connect(_layout)
	_layout()
	refresh_visibility()


func visible_on_this_device() -> bool:
	return is_touch_device()


## Telefon mu: dokunmatik ekran var ya da grimcore/force_touch_controls açık.
## Klavye yazılarını gizleyen her yer bunu soruyor. Her çağrıda yeniden
## okunuyor (testler ayarı değiştiriyor).
static func is_touch_device() -> bool:
	return DisplayServer.is_touchscreen_available() or bool(ProjectSettings.get_setting(SETTING, false))


func refresh_visibility() -> void:
	var show := visible_on_this_device() and not get_tree().paused
	if visible and not show:
		_release_all()
	visible = show


func button_for(action: StringName) -> Node2D:
	return _buttons.get(action)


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
			_press_finger(touch.index, _action_at(touch.position))
		else:
			_press_finger(touch.index, &"")
		return
	var drag := event as InputEventScreenDrag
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


func _send(action: StringName, pressed: bool) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = pressed
	Input.parse_input_event(event)
	(_buttons[action] as TouchVisual).set_down(pressed)


func _action_at(at: Vector2) -> StringName:
	for action in _buttons:
		var visual := _buttons[action] as Node2D
		if visual.visible and visual.position.distance_to(at) <= _radius[action]:
			return action
	return &""


func _layout() -> void:
	var size := get_viewport().get_visible_rect().size
	for entry in LAYOUT:
		var offset: Vector2 = entry[4]
		var at := Vector2.ZERO
		match entry[3]:
			&"bl":
				at = Vector2(offset.x, size.y - offset.y)
			&"br":
				at = Vector2(size.x - offset.x, size.y - offset.y)
			&"tr":
				at = Vector2(size.x - offset.x, offset.y)
			&"bc":
				at = Vector2(size.x / 2.0 + offset.x, size.y - offset.y)
		(_buttons[entry[0]] as Node2D).position = at


func _process(_delta: float) -> void:
	refresh_visibility()
	if not visible:
		return
	var near := false
	for node in get_tree().get_nodes_in_group(Interactable.GROUP):
		var spot := node as Interactable
		if spot != null and spot.player_inside and spot.can_interact():
			near = true
			break
	var interact := _buttons[&"interact"] as Node2D
	if interact.visible and not near:
		for index in _fingers.keys():
			if _fingers[index] == &"interact":
				_press_finger(index, &"")
	interact.visible = near


## Düğmenin görüntüsü: yarı saydam daire ve yazı; basılıyken parlar.
class TouchVisual extends Node2D:
	var radius: float = 60.0
	var text: String = ""
	## &"left" / &"right": yazı yerine çizilmiş üçgen (yazı tipinde ok yok).
	var shape: StringName = &""
	var _down: bool = false

	func set_down(down: bool) -> void:
		_down = down
		queue_redraw()

	func _draw() -> void:
		draw_circle(Vector2.ZERO, radius, Color(1, 1, 1, 0.28 if _down else 0.14))
		draw_arc(Vector2.ZERO, radius, 0.0, TAU, 48, Color(1, 1, 1, 0.55), 3.0)
		if shape != &"":
			var r := radius * 0.4
			var dir := -1.0 if shape == &"left" else 1.0
			draw_colored_polygon(PackedVector2Array([Vector2(dir * r, 0.0),
				Vector2(-dir * r * 0.6, -r * 0.85), Vector2(-dir * r * 0.6, r * 0.85)]),
				Color(1, 1, 1, 0.85))
			return
		var font := ThemeDB.fallback_font
		var font_size := int(clampf(radius * 0.36, 16, 28))
		var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
		draw_string(font, Vector2(-width / 2.0, font_size * 0.35), text, HORIZONTAL_ALIGNMENT_LEFT,
			-1, font_size, Color(1, 1, 1, 0.85))
