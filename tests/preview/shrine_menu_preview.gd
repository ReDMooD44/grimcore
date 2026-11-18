extends Node

## Görsel kontrol için: kampı açar, yarım saniye sonra Tapınak menüsünü açar.
## godot --path . res://tests/preview/shrine_menu_preview.tscn --write-movie out.png
## Kayda bir şey yazmaz: menü yalnızca açılıyor.

const CAMP := "res://scenes/levels/test_arena.tscn"


func _ready() -> void:
	add_child(load(CAMP).instantiate())
	await get_tree().create_timer(0.5).timeout
	GameState.enter_shrine(&"arena_start")
	UiEvents.shrine_menu_requested.emit(&"arena_start", CAMP)
