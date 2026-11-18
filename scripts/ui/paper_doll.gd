class_name PaperDoll
extends Control

## Envanterdeki karakter silueti ve üstündeki beş yuva kutusu. Kutu,
## kuşanılan eşyanın nadirlik renginde çerçeveli ve içinde kısa adı yazıyor;
## boşsa yuvanın adı. Kutuya dokunmak (ya da tıklamak) slot_pressed yayar;
## envanter listeyi o yuvaya uyanlara süzer.

signal slot_pressed(slot: StringName)

const DOLL_SIZE := Vector2(270, 360)
## Yuva -> kutunun yeri. Silah karakterin sağ elinde (ekranın solu), yan el
## sol elinde, zırh gövdede, aksesuarlar boyunda ve belde.
const SLOT_LAYOUT := {
	&"weapon": Rect2(0, 170, 88, 62),
	&"ranged": Rect2(182, 170, 88, 62),
	&"armor": Rect2(91, 150, 88, 62),
	&"accessory_1": Rect2(182, 62, 88, 52),
	&"accessory_2": Rect2(182, 250, 88, 52),
}
const SLOT_LABELS := {
	&"weapon": "Silah", &"ranged": "Yan el", &"armor": "Zırh",
	&"accessory_1": "Aksesuar", &"accessory_2": "Aksesuar",
}
const BODY := Color(0.24, 0.26, 0.32, 1)

var _buttons: Dictionary = {}


func _ready() -> void:
	custom_minimum_size = DOLL_SIZE
	for slot in SLOT_LAYOUT:
		var rect: Rect2 = SLOT_LAYOUT[slot]
		var button := Button.new()
		button.position = rect.position
		button.size = rect.size
		button.clip_text = true
		button.add_theme_font_size_override(&"font_size", 13)
		button.pressed.connect(func() -> void: slot_pressed.emit(slot))
		add_child(button)
		_buttons[slot] = button
	refresh()


func slot_rect(slot: StringName) -> Rect2:
	return SLOT_LAYOUT.get(slot, Rect2())


func slot_text(slot: StringName) -> String:
	var button := _buttons.get(slot) as Button
	return button.text if button != null else ""


## Kuşanılanları kutulara yazar; selected yuva vurgulanır.
func refresh(selected: StringName = &"") -> void:
	for slot in _buttons:
		var button := _buttons[slot] as Button
		var item := GameState.equipped_in(slot)
		button.text = _short(item.display_name) if item != null else SLOT_LABELS[slot]
		var style := StyleBoxFlat.new()
		style.bg_color = Color(0.1, 0.11, 0.15, 0.92)
		style.set_border_width_all(3 if slot == selected else 2)
		style.border_color = item.rarity_color() if item != null else Color(0.4, 0.42, 0.5)
		if slot == selected:
			style.bg_color = Color(0.2, 0.22, 0.3, 0.95)
		for state in [&"normal", &"hover", &"pressed", &"focus"]:
			button.add_theme_stylebox_override(state, style)
		button.add_theme_color_override(&"font_color",
			Color(0.95, 0.95, 0.98) if item != null else Color(0.6, 0.62, 0.7))
	queue_redraw()


static func _short(name: String) -> String:
	return name if name.length() <= 13 else name.substr(0, 12) + "…"


func _draw() -> void:
	var cx := DOLL_SIZE.x / 2.0
	# Kafa, boyun, gövde, kollar, bacaklar: düz şekillerle bir siluet.
	draw_circle(Vector2(cx, 44), 30, BODY)
	draw_rect(Rect2(cx - 10, 72, 20, 16), BODY)
	draw_colored_polygon(PackedVector2Array([Vector2(cx - 48, 88), Vector2(cx + 48, 88),
		Vector2(cx + 38, 236), Vector2(cx - 38, 236)]), BODY)
	draw_colored_polygon(PackedVector2Array([Vector2(cx - 48, 92), Vector2(cx - 70, 100),
		Vector2(cx - 92, 196), Vector2(cx - 74, 202), Vector2(cx - 50, 130)]), BODY)
	draw_colored_polygon(PackedVector2Array([Vector2(cx + 48, 92), Vector2(cx + 70, 100),
		Vector2(cx + 92, 196), Vector2(cx + 74, 202), Vector2(cx + 50, 130)]), BODY)
	draw_colored_polygon(PackedVector2Array([Vector2(cx - 36, 236), Vector2(cx - 4, 236),
		Vector2(cx - 10, 352), Vector2(cx - 38, 352)]), BODY)
	draw_colored_polygon(PackedVector2Array([Vector2(cx + 4, 236), Vector2(cx + 36, 236),
		Vector2(cx + 38, 352), Vector2(cx + 10, 352)]), BODY)
