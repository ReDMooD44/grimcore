extends CanvasLayer

## Esc ile açılan pause: Devam, Tuşlar, Ana menü, Çıkış. Oyun ağacı durur
## (zaman, düşmanlar, tuzaklar, durum etkileri). Envanter, Tapınak ya da
## Dükkân açıkken Esc'i o menü yakalıyor; burası yalnızca yakalanmamış Esc'i alıyor
## (_unhandled_input). Portal geçişi, karartma ve ölüm/dinlenme yüklemesi
## sırasında açılmaz.

const MAIN_MENU := "res://scenes/ui/main_menu.tscn"
const KEYS_TEXT := """A / D  ·  sol/sağ ok     hareket
SPACE / K            zıpla  (havada tekrar: çift zıplama)
SHIFT / L             dash  (bas: kısa, basılı tut: uzun)
J / X                      saldır  (bas ya da basılı tut: 3'lü kombo)
C / U                      yan el: menzilli atış ya da kalkan (basılı tut)
Q / H                      iksir iç
E / yukarı ok         tapınak (dinlen, yükselt), dükkân, sandık aç
I / Tab                   envanter  (kuşan, çıkar)
Esc                        pause"""

var _panel: Control = null
var _buttons: VBoxContainer = null
var _keys: Label = null
var _keys_button: Button = null
var _open: bool = false


func _ready() -> void:
	layer = 60
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build()
	_panel.visible = false


func is_open() -> bool:
	return _open


func open() -> void:
	if _open or get_tree().paused or GameState.is_traveling() or SceneFader.is_busy():
		return
	_open = true
	_keys.visible = false
	_panel.visible = true
	get_tree().paused = true
	(_buttons.get_child(0) as Button).grab_focus()


func close() -> void:
	if not _open:
		return
	_open = false
	_panel.visible = false
	get_tree().paused = false


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed(&"pause"):
		return
	if _open:
		close()
	else:
		open()
	get_viewport().set_input_as_handled()


## Android geri tuşu: oyunu kapatmaz (quit_on_go_back kapalı). Açık bir
## menü (Tapınak, Dükkân) ya da envanter varsa onu kapatır, değilse
## pause'u açıp kapatır.
func _notification(what: int) -> void:
	if what != NOTIFICATION_WM_GO_BACK_REQUEST or not is_inside_tree():
		return
	# modal_menu grubu: Tapınak, Dükkân (MenuPanel) ve envanter. Hepsinde
	# is_open() ve close() var.
	for node in get_tree().get_nodes_in_group(MenuPanel.GROUP):
		if node.has_method(&"is_open") and node.is_open():
			node.close()
			return
	if _open:
		close()
	else:
		open()


func keys_button() -> Button:
	return _keys_button


func _on_keys() -> void:
	_keys.visible = not _keys.visible


func _on_main_menu() -> void:
	close()
	GameState.flush_now()
	get_tree().change_scene_to_file(MAIN_MENU)


func _on_quit() -> void:
	GameState.flush_now()
	get_tree().quit()


func _build() -> void:
	_panel = Control.new()
	_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_panel)
	var shade := ColorRect.new()
	shade.color = Color(0.03, 0.03, 0.06, 0.75)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_panel.add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_panel.add_child(center)
	var column := VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 14)
	center.add_child(column)
	var title := Label.new()
	title.text = "DURAKLATILDI"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override(&"font_size", 34)
	column.add_child(title)
	_buttons = VBoxContainer.new()
	_buttons.add_theme_constant_override(&"separation", 10)
	column.add_child(_buttons)
	for entry in [["Devam", close], ["Tuşlar", _on_keys], ["Ana menü", _on_main_menu], ["Çıkış", _on_quit]]:
		var button := Button.new()
		button.text = entry[0]
		button.custom_minimum_size = Vector2(320, 64)
		button.add_theme_font_size_override(&"font_size", 24)
		button.pressed.connect(entry[1])
		_buttons.add_child(button)
		if entry[0] == "Tuşlar":
			_keys_button = button
			# Telefonda klavye listesinin anlamı yok.
			button.visible = not TouchControls.is_touch_device()
	_keys = Label.new()
	_keys.text = KEYS_TEXT
	_keys.add_theme_font_size_override(&"font_size", 16)
	column.add_child(_keys)
