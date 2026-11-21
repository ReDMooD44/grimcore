extends Control

## Jenerik (scenes/ui/credits.tscn): ana menüden açılır. Kullanılan her
## paketin yapımcısı; CC-BY olanların (chierit, Frakassets) adı oyunun
## içinde geçmek zorunda. Ayrıntılı liste ve lisanslar CREDITS.md'de.

const MAIN_MENU := "res://scenes/ui/main_menu.tscn"
const TEXT := """GRIMCORE

Görseller
Ateş Şövalyesi: chierit (CC-BY 4.0)
Tapınak kristali: Frakassets (CC-BY 4.0)
Gothicvania serisi: Luis Zuno (ansimuz) (CC0)
Düşmanlar: LuizMelo (CC0)
Kemik Okçu: sonild (CC0)
Mahzen Bekçisi: Kronovi-
Kül Lordu: CreativeKind
Sandıklar: karsiori (CC0)
Tuzaklar: stealthix ve OpenGameArt (CC0)
Eşya ikonları: Henrique Lazarini (7Soul1) (CC0)
Mermiler: Idylwild (CC0)
Tüccar ve kukla: OpenGameArt (CC0)
Arayüz ve tuş ikonları: Kenney (CC0)

Yazı tipleri
Pixeloid: GGBotNet (OFL)
Vyaz Pixel: GGBotNet (CC0)

Müzik
MintoDog (CC0)
Cathedral in the Forest: OpenGameArt (CC0)

Ses efektleri
Kenney (CC0)
Deep Monster Roar: trazzz123 (CC0)

Tam liste: CREDITS.md

Oynadığın için teşekkürler."""


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var shade := ColorRect.new()
	shade.color = Color(0.05, 0.045, 0.07, 1)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 32)
	add_child(margin)
	var column := VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 12)
	margin.add_child(column)
	var scroll := ScrollContainer.new()
	scroll.name = &"Scroll"
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.scroll_deadzone = 12
	column.add_child(scroll)
	var label := Label.new()
	label.name = &"Text"
	label.text = TEXT
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override(&"font_size", 20)
	scroll.add_child(label)
	var back := Button.new()
	back.name = &"Back"
	back.text = "Geri"
	back.custom_minimum_size = Vector2(200, 64)
	back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	back.pressed.connect(close)
	column.add_child(back)
	back.grab_focus()


func text() -> String:
	return TEXT


func close() -> void:
	SceneFader.change_scene(MAIN_MENU)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"pause") or event.is_action_pressed(&"ui_cancel"):
		close()
		get_viewport().set_input_as_handled()
