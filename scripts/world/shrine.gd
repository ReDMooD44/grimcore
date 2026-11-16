class_name Shrine
extends Interactable

## Tapınak: dinlenme noktası, doğma noktası, stat yükseltme ve dükkân.
##
## Dinlenmek (E) kontrol noktasını yazar, canı doldurur ve odayı yeniden
## yükleyip geçici düşmanları geri getirir. Ölünce de en son dinlenilen
## tapınakta doğulur.
##
## Yükseltme ve dükkân kuralı ("yalnızca tapınakta") burada değil,
## GameState'te uygulanıyor; bu düğüm sadece oyuncunun içeride olduğunu
## bildiriyor.

const UPGRADES: Array[StringName] = [StatId.MAX_HEALTH, StatId.DAMAGE, StatId.CRIT_CHANCE]

## Kalıcı, tekil kimlik. Kontrol noktası bunu saklar: yayınlandıktan
## sonra değiştirme.
@export var shrine_id: StringName = &"arena_start"

@export_group("Geçici tapınak menüsü")
## Gerçek arayüz gelene kadar rakam tuşlarıyla yükseltme ve alışveriş:
## 1-3 stat yükselt, 4 ve sonrası dükkân, 0 aksesuarları çıkar.
@export var debug_menu: bool = true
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


func _ready() -> void:
	super()
	GameState.souls_changed.connect(_on_currency_changed)
	GameState.gold_changed.connect(_on_currency_changed)


func interact() -> void:
	GameState.rest_at(shrine_id, _room_path())


func prompt_text() -> String:
	var lines := PackedStringArray(["[E] Dinlen"])
	if not debug_menu:
		return lines[0]

	var upgrades := PackedStringArray()
	for i in UPGRADES.size():
		var stat := UPGRADES[i]
		var cost := GameState.upgrade_cost(stat)
		var price := "en üst" if cost < 0 else "%d ruh" % cost
		upgrades.append("%d %s (%s)" % [i + 1, StatId.display_name(stat), price])
	lines.append("   ".join(upgrades))

	var shop := PackedStringArray()
	for i in shop_stock.size():
		var item := GameState.ITEM_CATALOG.find(shop_stock[i])
		if item != null:
			shop.append("%d %s (%d altın)" % [UPGRADES.size() + 1 + i, item.display_name, item.price])
	if not shop.is_empty():
		lines.append("   ".join(shop))
	lines.append("0 Aksesuarları çıkar")
	return "\n".join(lines)


func _player_entered() -> void:
	GameState.enter_shrine(shrine_id)


func _player_exited() -> void:
	GameState.exit_shrine(shrine_id)


func _unhandled_input(event: InputEvent) -> void:
	if not debug_menu or not player_inside:
		return
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return

	var digit: int = key.keycode - KEY_0
	var shop_index := digit - UPGRADES.size() - 1
	if digit == 0:
		for slot in Ledger.ACCESSORY_SLOTS:
			GameState.unequip(slot)
	elif digit >= 1 and digit <= UPGRADES.size():
		GameState.upgrade_stat(UPGRADES[digit - 1])
	elif shop_index >= 0 and shop_index < shop_stock.size():
		var item_id := shop_stock[shop_index]
		# Envanter arayüzü yok: alınan eşya uygun yuva boşsa kuşanılıyor.
		if GameState.buy_item(item_id):
			GameState.equip_if_free(item_id)
	else:
		return
	get_viewport().set_input_as_handled()
	refresh_prompt()


func _on_currency_changed(_value: int) -> void:
	refresh_prompt()


## Bu tapınağın bulunduğu odanın sahnesi. Tapınak bir odaya yerleştirilmiş
## bir sahne olduğu için sahibi (owner) odanın kök düğümü.
func _room_path() -> String:
	if owner != null and not owner.scene_file_path.is_empty():
		return owner.scene_file_path
	return get_tree().current_scene.scene_file_path
