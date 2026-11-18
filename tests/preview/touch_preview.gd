extends Node

## Görsel kontrol için: dokunmatik düğmeleri zorla açıp 1-1'i açar.
## godot --path . res://tests/preview/touch_preview.tscn --write-movie out.png


func _ready() -> void:
	ProjectSettings.set_setting(&"grimcore/force_touch_controls", true)
	add_child(load("res://scenes/levels/zones/z1_s1.tscn").instantiate())
