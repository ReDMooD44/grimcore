class_name Shrine
extends Interactable

## Tapınak: dinlenme noktası, doğma noktası, dükkân ve stat yükseltme.
##
## E, Tapınak menüsünü açar: tapınak UiEvents.shrine_menu_requested yayar,
## menü (scenes/ui/shrine_menu.tscn) dinler; ikisi birbirini tanımaz.
## Menüdeki Dinlen kontrol noktasını yazar, canı ve iksirleri doldurur,
## odayı yeniden yükleyip geçici düşmanları geri getirir. Yenilen boss'lar
## geri gelmez (oyun yeniden açılana kadar). Ölünce de en son dinlenilen
## tapınakta doğulur.
##
## Yükseltme menüde; "yalnızca tapınakta" kuralı GameState'te uygulanıyor,
## bu düğüm yalnızca oyuncunun içeride olduğunu bildiriyor. Dükkân yandaki
## tezgâhta (ShopCounter); stoğu shop_stock.

## Kalıcı, tekil kimlik. Kontrol noktası bunu saklar: yayınlandıktan
## sonra değiştirme.
@export var shrine_id: StringName = &"arena_start"
## Bu tapınağın dükkânında satılan eşyaların id'leri.
@export var shop_stock: Array[StringName] = []

## Doğma noktası kimliği, GameState.place_player bunu arıyor.
var spawn_id: StringName:
	get:
		return shrine_id


func _enter_tree() -> void:
	# _ready yerine burada: Player tapınaktan önce hazır olup doğma
	# noktasını aradığında tapınak grupta olmalı.
	add_to_group(GameState.SPAWN_GROUP)


func interact() -> void:
	UiEvents.shrine_menu_requested.emit(shrine_id, _room_path())


func prompt_text() -> String:
	return "[E] Tapınak"


func _player_entered() -> void:
	GameState.enter_shrine(shrine_id)


func _player_exited() -> void:
	GameState.exit_shrine(shrine_id)


## Bu tapınağın bulunduğu odanın sahnesi. Tapınak bir odaya yerleştirilmiş
## bir sahne olduğu için sahibi (owner) odanın kök düğümü.
func _room_path() -> String:
	if owner != null and not owner.scene_file_path.is_empty():
		return owner.scene_file_path
	return get_tree().current_scene.scene_file_path
