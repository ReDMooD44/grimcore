class_name GameMenu
extends MenuPanel

## Tek oyun menüsü (scenes/ui/game_menu.tscn): pause ile envanter burada
## birleşti. Üstte yana kaydırılan başlıklar: Envanter, Harita, Ayarlar,
## Oyun. Açıkken oyun duruyor (MenuPanel).
##
##   Esc / Menü düğmesi / geri tuşu   son açılan başlıkla aç (ilk sefer Oyun)
##   I / Tab                           Envanter'de aç
##   ‹ › düğmeleri, ← →, başlık çubuğunda yana kaydırma   başlık değiştir
##   Esc / geri tuşu / Kapat           kapat
##
## Android geri tuşunu merkezden bu menü işliyor: modal_menu grubunda açık
## başka bir menü (Tapınak, Dükkân, konsol) varsa onu kapatıyor, değilse bu
## menüyü açıp kapatıyor.

const TABS: Array[StringName] = [&"inventory", &"map", &"settings", &"game"]
const TAB_TITLES := {&"inventory": "Envanter", &"map": "Harita", &"settings": "Ayarlar", &"game": "Oyun"}
const SWIPE := 120.0

var _current: StringName = &"game"
var _tabs: Dictionary = {}          # başlık -> Control
var _tab_buttons: Dictionary = {}   # başlık -> Button
var _root: Control = null
var _bar: Control = null
var _close_button: Button = null
var _swipe_index: int = -1
var _swipe_from: float = 0.0


func _ready() -> void:
	super()
	layer = 50
	_build()


func current_tab() -> StringName:
	return _current


func tab_names() -> PackedStringArray:
	var names := PackedStringArray()
	for tab in TABS:
		names.append(TAB_TITLES[tab])
	return names


func inventory() -> InventoryTab:
	return _tabs[&"inventory"]


func map_tab() -> Control:
	return _tabs[&"map"]


func settings_tab() -> Control:
	return _tabs[&"settings"]


func game_tab() -> GameTab:
	return _tabs[&"game"]


func close_button() -> Button:
	return _close_button


func content_root() -> Control:
	return _root


## Menüyü bu başlıkla açar; açıksa yalnızca başlığı değiştirir. Açılamazsa
## (başka menü açık, geçiş, karartma) false.
func open_tab(tab: StringName) -> bool:
	if not TABS.has(tab):
		return false
	if _open:
		_show(tab)
		return true
	_current = tab
	return open()


func next_tab(step: int) -> void:
	var index := wrapi(TABS.find(_current) + step, 0, TABS.size())
	_show(TABS[index])


func _on_open() -> void:
	_show(_current)


func _show(tab: StringName) -> void:
	_current = tab
	for key in _tabs:
		(_tabs[key] as Control).visible = key == tab
		(_tab_buttons[key] as Button).button_pressed = key == tab
	var control: Control = _tabs[tab]
	if control.has_method(&"shown"):
		control.shown()


func _input(event: InputEvent) -> void:
	if not _open:
		if event.is_action_pressed(&"pause") or event.is_action_pressed(&"inventory"):
			var tab := &"inventory" if event.is_action_pressed(&"inventory") else _current
			if open_tab(tab):
				get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed(&"pause") or event.is_action_pressed(&"ui_cancel") \
			or event.is_action_pressed(&"inventory"):
		close()
		get_viewport().set_input_as_handled()
		return
	var key := event as InputEventKey
	if key != null and key.pressed and not key.echo and _arrows_switch_tabs():
		if key.physical_keycode == KEY_LEFT:
			next_tab(-1)
			get_viewport().set_input_as_handled()
		elif key.physical_keycode == KEY_RIGHT:
			next_tab(1)
			get_viewport().set_input_as_handled()
		return
	_swipe_input(event)


## Kaydırıcı ya da seçim kutusu odaktayken oklar onları değiştiriyor.
func _arrows_switch_tabs() -> bool:
	var focus := _root.get_viewport().gui_get_focus_owner()
	return not (focus is Range or focus is OptionButton)


## Başlık çubuğunda yana kaydırma başlık değiştiriyor.
func _swipe_input(event: InputEvent) -> void:
	var touch := event as InputEventScreenTouch
	if touch != null:
		var local := touch.position / scale
		if touch.pressed and _bar.get_global_rect().has_point(local):
			_swipe_index = touch.index
			_swipe_from = local.x
		elif not touch.pressed and touch.index == _swipe_index:
			var dx := local.x - _swipe_from
			_swipe_index = -1
			if absf(dx) >= SWIPE:
				next_tab(-1 if dx > 0.0 else 1)


func _notification(what: int) -> void:
	if what != NOTIFICATION_WM_GO_BACK_REQUEST or not is_inside_tree():
		return
	for node in get_tree().get_nodes_in_group(MenuPanel.GROUP):
		if node != self and node.has_method(&"is_open") and node.is_open():
			node.close()
			return
	if _open:
		close()
	else:
		open_tab(_current)


func _build() -> void:
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_root)
	var shade := ColorRect.new()
	shade.color = Color(0.03, 0.03, 0.06, 0.8)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(shade)
	var panel := PanelContainer.new()
	panel.anchor_left = 0.03
	panel.anchor_top = 0.04
	panel.anchor_right = 0.97
	panel.anchor_bottom = 0.96
	_root.add_child(panel)
	var margin := MarginContainer.new()
	for edge in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + edge, 14)
	panel.add_child(margin)
	var column := VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 10)
	margin.add_child(column)

	var bar := HBoxContainer.new()
	bar.add_theme_constant_override(&"separation", 8)
	column.add_child(bar)
	_bar = bar
	bar.add_child(_bar_button("‹", func() -> void: next_tab(-1), 64))
	for tab in TABS:
		var button := _bar_button(TAB_TITLES[tab], func() -> void: _show(tab), 160)
		button.toggle_mode = true
		bar.add_child(button)
		_tab_buttons[tab] = button
	bar.add_child(_bar_button("›", func() -> void: next_tab(1), 64))
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.add_child(spacer)
	_close_button = _bar_button("Kapat", close, 140)
	bar.add_child(_close_button)

	var content := MarginContainer.new()
	content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(content)
	var inventory_tab := InventoryTab.new()
	var map := _placeholder("Harita")
	var settings := _placeholder("Ayarlar")
	var game := GameTab.new()
	game.resume_requested.connect(close)
	for entry in [[&"inventory", inventory_tab], [&"map", map], [&"settings", settings], [&"game", game]]:
		(entry[1] as Control).visible = false
		content.add_child(entry[1])
		_tabs[entry[0]] = entry[1]


func _placeholder(title: String) -> Control:
	var box := VBoxContainer.new()
	box.name = title
	return box


static func _bar_button(text: String, action: Callable, width: float) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(width, 60)
	button.add_theme_font_size_override(&"font_size", 20)
	button.focus_mode = Control.FOCUS_NONE
	button.pressed.connect(action)
	return button
