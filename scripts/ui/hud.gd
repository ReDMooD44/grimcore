extends Label

## Köşedeki durum satırları. Yalnızca GameState sinyallerini dinler;
## oyun mantığından hiçbir şey bilmez. Ayrıntılı görünüm envanter menüsünde (I).
##
## Ölünce ve dinlenince oda yeniden yüklendiği için HUD da yeniden
## oluşuyor; son olayı GameState.last_event'ten okuyarak kaybetmiyor.


func _ready() -> void:
	GameState.souls_changed.connect(_on_int)
	GameState.gold_changed.connect(_on_int)
	GameState.health_changed.connect(_on_two_ints)
	GameState.potions_changed.connect(_on_two_ints)
	GameState.stats_changed.connect(_refresh)
	GameState.inventory_changed.connect(_refresh)
	GameState.event_logged.connect(_on_text)
	_refresh()


func _refresh() -> void:
	var lines := PackedStringArray()
	lines.append("Can %d/%d     İksir %d/%d     Ruh %d     Altın %d" % [
		GameState.health(), GameState.max_health(), GameState.potions(), GameState.max_potions(),
		GameState.souls(), GameState.gold()])
	lines.append("%d. bölüm     Silah: %s     Zırh: %s     Yan el: %s" % [
		GameState.chapter(), _item_name(Ledger.SLOT_WEAPON), _item_name(Ledger.SLOT_ARMOR),
		_item_name(Ledger.SLOT_OFFHAND)])
	lines.append("Aksesuar: %s, %s" % [
		_item_name(Ledger.SLOT_ACCESSORY_1), _item_name(Ledger.SLOT_ACCESSORY_2)])
	if not GameState.last_event.is_empty():
		lines.append(GameState.last_event)
	text = "\n".join(lines)


func _item_name(slot: StringName) -> String:
	var item := GameState.equipped_in(slot)
	return item.display_name if item != null else "—"


func _on_int(_value: int) -> void:
	_refresh()


func _on_two_ints(_a: int, _b: int) -> void:
	_refresh()


func _on_text(_text: String) -> void:
	_refresh()
