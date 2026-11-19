class_name DamageNumber
extends Node2D

## Yukarı süzülüp sönen hasar sayısı (scenes/feel/damage_number.tscn).
## Kritik daha büyük ve altın renkli. Görünüş sahnedeki Label'da; burada
## yalnızca boyut, renk ve hareket.

const NORMAL_SIZE := 22
const CRIT_SIZE := 34
const NORMAL_COLOR := Color(1.0, 0.96, 0.9)
const CRIT_COLOR := Color(1.0, 0.78, 0.18)
const RISE := 56.0
const LIFE := 0.7

@onready var _label: Label = $Label


func setup(value: int, crit: bool) -> void:
	if not is_node_ready():
		await ready
	_label.text = str(value)
	_label.add_theme_font_size_override(&"font_size", CRIT_SIZE if crit else NORMAL_SIZE)
	_label.add_theme_color_override(&"font_color", CRIT_COLOR if crit else NORMAL_COLOR)
	_label.reset_size()
	_label.position = -_label.size * 0.5
	if crit:
		scale = Vector2(1.4, 1.4)
	var tween := create_tween().set_parallel()
	tween.tween_property(self, ^"position:y", position.y - RISE, LIFE) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	if crit:
		tween.tween_property(self, ^"scale", Vector2.ONE, 0.18)
	tween.tween_property(self, ^"modulate:a", 0.0, LIFE * 0.45).set_delay(LIFE * 0.55)
	tween.chain().tween_callback(queue_free)


func value_text() -> String:
	return _label.text


func font_size() -> int:
	return _label.get_theme_font_size(&"font_size")


func color() -> Color:
	return _label.get_theme_color(&"font_color")
