class_name SettingsTab
extends ScrollContainer

## Oyun menüsünün Ayarlar başlığı. Her denetim Settings.set_value çağırıyor;
## başlık gösterilince değerler Settings'ten okunuyor.
##
##   Kontroller   hareket (joystick / yön tuşları), tuş boyutu, tuş
##                saydamlığı, Düzeni düzenle, varsayılan düzen
##   Ses          ana, müzik, efekt
##   Kalite       pil tasarrufu (30 FPS) / dengeli (60) / yüksek (sınırsız)
##   Menü yazısı  otomatik / normal / büyük / çok büyük

const STYLES := ["joystick", "dpad"]
const QUALITY_KEYS := ["pil", "dengeli", "yuksek"]
const UI_SCALE_VALUES := [0.0, 1.0, 1.25, 1.5]

var _style: OptionButton
var _scale: HSlider
var _opacity: HSlider
var _volumes: Dictionary = {}
var _quality: OptionButton
var _ui_scale: OptionButton
var _edit: Button
var _reset: Button
var _syncing: bool = false


func _ready() -> void:
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override(&"separation", 10)
	add_child(column)

	column.add_child(_heading("Kontroller"))
	_style = _option(["Joystick", "Yön tuşları"], func(i: int) -> void: _store("move_style", STYLES[i]))
	column.add_child(_row("Hareket", _style))
	_scale = _slider(0.8, 1.5, 0.1, func(v: float) -> void: _store("button_scale", v))
	column.add_child(_row("Tuş boyutu", _scale))
	_opacity = _slider(0.3, 1.0, 0.1, func(v: float) -> void: _store("button_opacity", v))
	column.add_child(_row("Tuş saydamlığı", _opacity))
	var layout_line := HBoxContainer.new()
	layout_line.add_theme_constant_override(&"separation", 12)
	_edit = _button("Düzeni düzenle", _on_edit_layout)
	_reset = _button("Varsayılan düzen", func() -> void: Settings.reset_layout())
	layout_line.add_child(_edit)
	layout_line.add_child(_reset)
	column.add_child(layout_line)

	column.add_child(_heading("Ses"))
	for entry in [["volume_master", "Ana ses"], ["volume_music", "Müzik"], ["volume_sfx", "Efektler"]]:
		var key: String = entry[0]
		var slider := _slider(0.0, 100.0, 5.0, func(v: float) -> void: _store(key, int(v)))
		_volumes[key] = slider
		column.add_child(_row(entry[1], slider))

	column.add_child(_heading("Görüntü"))
	_quality = _option(["Pil tasarrufu (30 FPS)", "Dengeli (60 FPS)", "Yüksek"],
		func(i: int) -> void: _store("quality", QUALITY_KEYS[i]))
	column.add_child(_row("Kalite", _quality))
	_ui_scale = _option(["Otomatik", "Normal", "Büyük", "Çok büyük"],
		func(i: int) -> void: _store("ui_scale", UI_SCALE_VALUES[i]))
	column.add_child(_row("Menü yazısı", _ui_scale))
	Settings.changed.connect(func(_k: String) -> void: shown())
	shown()


## Değerleri Settings'ten okur (başlık gösterilince ve ayar değişince).
func shown() -> void:
	if not is_node_ready():
		return
	_syncing = true
	_style.select(maxi(STYLES.find(Settings.move_style), 0))
	_scale.value = Settings.button_scale
	_opacity.value = Settings.button_opacity
	for key in _volumes:
		(_volumes[key] as HSlider).value = float(Settings.get_value(key))
	_quality.select(maxi(QUALITY_KEYS.find(String(Settings.get_value("quality"))), 0))
	var ui := float(Settings.get_value("ui_scale"))
	var ui_index := 0
	for i in UI_SCALE_VALUES.size():
		if is_equal_approx(ui, UI_SCALE_VALUES[i]):
			ui_index = i
	_ui_scale.select(ui_index)
	_syncing = false


func move_style_option() -> OptionButton:
	return _style


func button_scale_slider() -> HSlider:
	return _scale


func volume_slider(key: String) -> HSlider:
	return _volumes[key]


func quality_option() -> OptionButton:
	return _quality


func ui_scale_option() -> OptionButton:
	return _ui_scale


func edit_layout_button() -> Button:
	return _edit


func _store(key: String, value: Variant) -> void:
	if not _syncing:
		Settings.set_value(key, value)


## Menüyü kapatıp dokunmatik tuş düzenleyicisini açar.
func _on_edit_layout() -> void:
	var touch := get_tree().get_first_node_in_group(&"touch_controls") as TouchControls
	if touch == null:
		return
	var menu := _menu()
	if menu != null:
		menu.close()
	touch.begin_edit()


func _menu() -> MenuPanel:
	var node: Node = self
	while node != null and not node is MenuPanel:
		node = node.get_parent()
	return node as MenuPanel


static func _heading(text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override(&"font_size", 22)
	label.add_theme_color_override(&"font_color", Color(0.85, 0.8, 0.65))
	return label


static func _row(title: String, control: Control) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 16)
	var label := Label.new()
	label.text = title
	label.custom_minimum_size = Vector2(220, 0)
	label.add_theme_font_size_override(&"font_size", 18)
	row.add_child(label)
	control.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(control)
	return row


static func _slider(low: float, high: float, step: float, on_change: Callable) -> HSlider:
	var slider := HSlider.new()
	slider.min_value = low
	slider.max_value = high
	slider.step = step
	slider.custom_minimum_size = Vector2(300, 48)
	slider.value_changed.connect(on_change)
	return slider


static func _option(items: Array, on_select: Callable) -> OptionButton:
	var option := OptionButton.new()
	for item in items:
		option.add_item(item)
	option.custom_minimum_size = Vector2(300, 56)
	option.add_theme_font_size_override(&"font_size", 18)
	option.item_selected.connect(on_select)
	return option


static func _button(text: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(240, 60)
	button.add_theme_font_size_override(&"font_size", 18)
	button.pressed.connect(action)
	return button
