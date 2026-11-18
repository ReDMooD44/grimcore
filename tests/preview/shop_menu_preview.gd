extends Node

## Görsel kontrol için: kampı açar, yarım saniye sonra kamp tezgâhının
## Dükkân menüsünü açar.
## godot --path . res://tests/preview/shop_menu_preview.tscn --write-movie out.png
## Kayda bir şey yazmaz: menü yalnızca açılıyor.


func _ready() -> void:
	var camp: Node = load("res://scenes/levels/test_arena.tscn").instantiate()
	add_child(camp)
	await get_tree().create_timer(0.5).timeout
	var shrine := camp.get_node(^"World/Shrine") as Shrine
	GameState.enter_shop(shrine.shrine_id)
	UiEvents.shop_requested.emit(shrine.shrine_id, shrine.shop_stock)
