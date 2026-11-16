class_name PlayerStats
extends RefCounted

## Nihai statlar: taban + tapınak seviyeleri + kuşanılmış eşyalar, her
## stat kendi tavanında kesilmiş halde.
##
##     nihai = min(taban + seviye × seviye_başı + Σ eşya değerleri, tavan)
##
## Toplama düz (additive): iki %5 can çalma yüzüğü %10 eder. Sonuç önbellekte
## tutulur ve yalnızca rebuild() ile, yani eşya kuşanınca ya da seviye
## atlanınca yeniden hesaplanır; her vuruşta değil.

var _table: StatTable
var _catalog: ItemCatalog
var _values: Dictionary = {}
var _uncapped: Dictionary = {}


func _init(table: StatTable, catalog: ItemCatalog) -> void:
	_table = table
	_catalog = catalog


func rebuild(ledger: Ledger) -> void:
	_values.clear()
	_uncapped.clear()

	for def in _table.stats:
		var stat := StringName(def.id)
		_uncapped[stat] = def.value_at(ledger.level(stat))

	for slot in Ledger.SLOTS:
		var item_id := ledger.equipped_in(slot)
		if item_id == &"":
			continue
		var item := _catalog.find(item_id)
		if item == null:
			push_warning("PlayerStats: kuşanılmış '%s' katalogda yok, yok sayıldı." % item_id)
			continue
		for mod in item.modifiers:
			var stat := StringName(mod.stat)
			if not _uncapped.has(stat):
				push_warning("PlayerStats: '%s' statı tabloda yok ('%s')." % [stat, item_id])
				continue
			_uncapped[stat] = float(_uncapped[stat]) + mod.value

	for def in _table.stats:
		var stat := StringName(def.id)
		_values[stat] = minf(float(_uncapped[stat]), def.cap)


func value(stat: StringName) -> float:
	return float(_values.get(stat, 0.0))


## Tavan uygulanmadan önceki değer. Arayüzde "tavana takıldın, bu yüzük
## sana bir şey vermiyor" demek için.
func uncapped(stat: StringName) -> float:
	return float(_uncapped.get(stat, 0.0))


func is_capped(stat: StringName) -> bool:
	return uncapped(stat) > value(stat)


func max_health() -> int:
	return maxi(roundi(value(StatId.MAX_HEALTH)), 1)
