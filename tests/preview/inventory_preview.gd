extends Node

## Görsel kontrol için: kampı açar, yarım saniye sonra envanteri açar.
## godot --path . res://tests/preview/inventory_preview.tscn --write-movie out.png


func _ready() -> void:
	var camp: Node = load("res://scenes/levels/test_arena.tscn").instantiate()
	add_child(camp)
	await get_tree().create_timer(0.5).timeout
	(camp.get_node(^"GameMenu") as GameMenu).open_tab(&"inventory")
