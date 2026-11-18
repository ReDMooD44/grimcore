class_name ShopCounter
extends Interactable

## Tapınağın yanındaki tüccar tezgâhı (scenes/world/shop_counter.tscn,
## shrine.tscn'nin çocuğu). Stoğu üst tapınağın shop_stock'u; stok boşsa
## tezgâh görünmez ve etkileşime girmez.
##
## Önünde durulunca GameState.enter_shop: alım ve satım yalnızca buradan.
## E'ye basınca UiEvents.shop_requested yayar; Dükkân menüsü dinler.

func _ready() -> void:
	super()
	visible = not stock().is_empty()


## Üst tapınağın kimliği (kontrol noktasıyla aynı).
func shrine_id() -> StringName:
	var shrine := get_parent() as Shrine
	return shrine.shrine_id if shrine != null else &""


func stock() -> Array[StringName]:
	var shrine := get_parent() as Shrine
	return shrine.shop_stock if shrine != null else ([] as Array[StringName])


func can_interact() -> bool:
	return not stock().is_empty()


func interact() -> void:
	UiEvents.shop_requested.emit(shrine_id(), stock())


func prompt_text() -> String:
	return "[E] Dükkân"


func _player_entered() -> void:
	if can_interact():
		GameState.enter_shop(shrine_id())


func _player_exited() -> void:
	GameState.exit_shop(shrine_id())
