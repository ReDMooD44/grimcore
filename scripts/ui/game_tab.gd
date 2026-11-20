class_name GameTab
extends VBoxContainer

## Oyun menüsünün Oyun başlığı: Devam, Tuşlar (yalnızca bilgisayarda), Ana
## menü, Çıkış. Başlık yazısına dokunmak UiEvents.hud_timer_tapped yayar
## (geliştirici konsolu 5 dokunuşta açılıyor; kampta zamanlayıcı yok).

const MAIN_MENU := "res://scenes/ui/main_menu.tscn"
const KEYS_TEXT := """A / D  ·  sol/sağ ok     hareket
SPACE / K            zıpla  (havada tekrar: çift zıplama)
SHIFT / L             dash
J / X                      saldır  (bas ya da basılı tut: 3'lü kombo)
C / U                      yan el: menzilli atış ya da kalkan (basılı tut)
Q / H                      iksir iç
E / yukarı ok         tapınak (dinlen, yükselt), dükkan, sandık aç
I / Tab                   envanter
Esc                        menü  (‹ › ile başlık)"""

signal resume_requested

var _keys: Label = null
var _keys_button: Button = null
var _title: Label = null


func _ready() -> void:
	alignment = BoxContainer.ALIGNMENT_CENTER
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_theme_constant_override(&"separation", 12)
	_title = Label.new()
	_title.text = "GRIMCORE"
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.add_theme_font_size_override(&"font_size", 34)
	_title.add_theme_color_override(&"font_color", Color(0.85, 0.8, 0.65))
	_title.mouse_filter = Control.MOUSE_FILTER_STOP
	_title.gui_input.connect(_on_title_input)
	add_child(_title)
	var buttons := VBoxContainer.new()
	buttons.add_theme_constant_override(&"separation", 10)
	buttons.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	add_child(buttons)
	for entry in [["Devam", func() -> void: resume_requested.emit()], ["Tuşlar", _on_keys],
			["Ana menü", _on_main_menu], ["Çıkış", _on_quit]]:
		var button := Button.new()
		button.text = entry[0]
		button.custom_minimum_size = Vector2(320, 64)
		button.add_theme_font_size_override(&"font_size", 24)
		button.pressed.connect(entry[1])
		buttons.add_child(button)
		if entry[0] == "Tuşlar":
			_keys_button = button
			# Telefonda klavye listesinin anlamı yok.
			button.visible = not TouchControls.is_touch_device()
	_keys = Label.new()
	_keys.text = KEYS_TEXT
	_keys.visible = false
	_keys.add_theme_font_size_override(&"font_size", 16)
	_keys.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	add_child(_keys)


func shown() -> void:
	_keys.visible = false
	var first := get_child(1).get_child(0) as Button
	first.grab_focus()


func keys_button() -> Button:
	return _keys_button


## Başlık yazısına dokunma (testler de çağırıyor).
func tap_title() -> void:
	UiEvents.hud_timer_tapped.emit()


func _on_title_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	var touch := event as InputEventScreenTouch
	if (click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT) \
			or (touch != null and touch.pressed):
		tap_title()


func _on_keys() -> void:
	_keys.visible = not _keys.visible


func _on_main_menu() -> void:
	resume_requested.emit()
	GameState.flush_now()
	get_tree().change_scene_to_file(MAIN_MENU)


func _on_quit() -> void:
	GameState.flush_now()
	get_tree().quit()
