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
##   sol el     hareket: joystick ya da iki yön tuşu (Settings.move_style)
##   sağ alt    Saldır (en büyük, köşede), Zıpla, Dash, Yan el, İksir: tek
##              başparmakla ulaşılan bir yay
##   sağ üst    Menü (II) köşede, Çanta yanında; İksir'den uzak
## Ayrı bir etkileşim düğmesi yok: sandık, tapınak ya da tezgâhın önünde
## Saldır etkileşime girer.

const SETTING := &"grimcore/force_touch_controls"
## Bu kadar yakında (etkileşim noktasına yatay / dikey) canlı bir düşman
## varsa Saldır etkileşime girmez, vurur.
const ENEMY_NEAR := Vector2(320, 200)
const ATTACK_LABEL := "Saldır"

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
	# Ayarlar (hareket stili, boyut, saydamlık, düzen) değişince yeniden kur.
	Settings.changed.connect(func(key: String) -> void:
		if key in ["", "move_style", "button_scale", "button_opacity", "layout"]:
			rebuild())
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
	return &"dpad" if Settings.move_style == "dpad" else &"joystick"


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
	var scale := Settings.button_scale
	var saved: Dictionary = Settings.layout
	for entry in entries:
		var visual := TouchVisual.new()
		visual.radius = float(entry[2]) * scale
		visual.opacity = Settings.button_opacity
		visual.text = entry[1]
		visual.shape = {&"move_left": &"left", &"move_right": &"right"}.get(entry[0], &"")
		add_child(visual)
		_buttons[entry[0]] = visual
		_radius[entry[0]] = float(entry[2]) * scale
		var place: Variant = saved.get(String(entry[0]))
		if place != null:
			_places[entry[0]] = [StringName(place[0]), Vector2(place[1][0], place[1][1])]
		else:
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
		var held: StringName = _fingers[drag.index]
		# Saldır düğmesinin içinde titreyen parmak, bastığı eylemi (saldırı ya
		# da etkileşim) tutar: sandık açılınca eylem saldırıya dönmesin.
		if (held == &"attack" or held == &"interact") and _button_at(drag.position) == &"attack":
			return
		var under := _action_at(drag.position)
		if under != held:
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
	# Etkileşimi Saldır düğmesi basıyor: parlayan da o.
	var visual := _buttons.get(&"attack" if action == &"interact" else action) as TouchVisual
	if visual != null:
		visual.set_down(pressed)


func _action_at(at: Vector2) -> StringName:
	var action := _button_at(at)
	# Saldır düğmesi basıldığı an etkileşime de dönüşebilir; parmak kalkana
	# kadar bu eylemi tutar.
	return attack_action() if action == &"attack" else action


## Noktanın altındaki düğmenin kendi eylemi (Saldır için hep &"attack").
func _button_at(at: Vector2) -> StringName:
	for action in _buttons:
		var visual := _buttons[action] as Node2D
		if visual.visible and visual.position.distance_to(at) <= _radius[action]:
			return action
	return &""


## Saldır'a şimdi basılırsa yayılacak eylem: sandık, tapınak ya da tezgâhın
## önünde ve yakında canlı düşman yokken &"interact", yoksa &"attack".
func attack_action() -> StringName:
	return &"interact" if _interact_spot() != null else &"attack"


## Saldır'ın etkileşime gireceği nesne; yoksa null.
func _interact_spot() -> Interactable:
	if not is_inside_tree():
		return null
	for node in get_tree().get_nodes_in_group(Interactable.GROUP):
		var spot := node as Interactable
		if spot != null and spot.player_inside and spot.can_interact():
			return null if _enemy_near(spot.global_position) else spot
	return null


func _enemy_near(at: Vector2) -> bool:
	for node in get_tree().get_nodes_in_group(Enemy.GROUP):
		var enemy := node as Enemy
		if enemy == null or enemy.is_dead or enemy.is_queued_for_deletion():
			continue
		var d := enemy.global_position - at
		if absf(d.x) < ENEMY_NEAR.x and absf(d.y) < ENEMY_NEAR.y:
			return true
	return false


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
			&"tl":
				at = offset
		(_buttons[action] as Node2D).position = at


func _process(_delta: float) -> void:
	refresh_visibility()
	if not visible:
		return
	var attack := _buttons.get(&"attack") as TouchVisual
	if attack != null:
		var spot := _interact_spot()
		attack.text = spot.touch_label() if spot != null else ATTACK_LABEL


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
	## Ayarlardaki saydamlık çarpanı.
	var opacity: float = 1.0
	var _down: bool = false

	func set_down(down: bool) -> void:
		_down = down
		queue_redraw()

	func _draw() -> void:
		draw_circle(Vector2.ZERO, radius, Color(1, 1, 1, (0.26 if _down else 0.10) * opacity))
		draw_arc(Vector2.ZERO, radius, 0.0, TAU, 48, Color(1, 1, 1, 0.45 * opacity), 3.0)
		if shape != &"":
			var r := radius * 0.4
			var dir := -1.0 if shape == &"left" else 1.0
			draw_colored_polygon(PackedVector2Array([Vector2(dir * r, 0.0),
				Vector2(-dir * r * 0.6, -r * 0.85), Vector2(-dir * r * 0.6, r * 0.85)]),
				Color(1, 1, 1, 0.85 * opacity))
			return
		var font := ThemeDB.fallback_font
		var font_size := int(clampf(radius * 0.36, 15, 26))
		var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
		draw_string(font, Vector2(-width / 2.0, font_size * 0.35), text, HORIZONTAL_ALIGNMENT_LEFT,
			-1, font_size, Color(1, 1, 1, 0.85 * opacity))
