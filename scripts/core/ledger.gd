class_name Ledger
extends Resource

## Defter: değiştiği an diske yazılan her şey.
##
## Kural basit: oyuncunun kazandığı ya da kalıcı olarak değiştirdiği her
## şey burada. Ölüm, oyunu kapatmak, çökme; hiçbiri bunları geri almaz.
## Tek istisna ölüm cezası (ruhların %30'u), o da buraya yazılarak uygulanır.
##
## Neden ruh ve altın da burada: biri anında, diğeri tapınakta yazılsaydı
## dükkândan eşya alıp oyunu kapatınca eşya kalır, altın geri gelirdi.
## Aynı yazmaya girdikleri için bu artık mümkün değil.
##
## Diske ResourceSaver ile değil, to_dict() üzerinden JSON olarak yazılır:
## .tres kayıt dosyası içinde betik taşıyabilir ve yüklenince çalıştırır,
## sınıf adı değişince de kırılır.

const SLOT_WEAPON := &"weapon"
const SLOT_ACCESSORY_1 := &"accessory_1"
const SLOT_ACCESSORY_2 := &"accessory_2"
## Yan el: menzilli silah YA DA kalkan. Kayıttaki adı eskiden yalnızca
## menzilli silah girdiği için "ranged"; eski kayıtlar bozulmasın diye
## değiştirilmedi.
const SLOT_OFFHAND := &"ranged"
const SLOT_RANGED := SLOT_OFFHAND
const SLOT_ARMOR := &"armor"
## Boş yuva aranırken bu sıra kullanılır. Yeni yuva eklemek eski kayıtları
## bozmaz: kayıtta olmayan yuva boş okunur.
const SLOTS: Array[StringName] = [SLOT_WEAPON, SLOT_ARMOR, SLOT_ACCESSORY_1, SLOT_ACCESSORY_2, SLOT_OFFHAND]
const ACCESSORY_SLOTS: Array[StringName] = [SLOT_ACCESSORY_1, SLOT_ACCESSORY_2]

var souls: int = 0
var gold: int = 0
## stat id -> tapınakta alınmış seviye
var stat_levels: Dictionary = {}
## eşya id -> adet
var inventory: Dictionary = {}
## yuva -> eşya id (&"" boş)
var equipped: Dictionary = {}
## kalıcı dünya bayrakları: persist_id -> true. Açılmış sandık, toplanmış
## eşya, kesilmiş boss. Yalnızca eklenir, hiç silinmez.
var flags: Dictionary = {}
## İçinde bulunulan bölüm. Bölüm sonu boss'u ölünce artar.
var chapter: int = 1


func _init() -> void:
	for slot in SLOTS:
		equipped[slot] = &""


func level(stat: StringName) -> int:
	return int(stat_levels.get(stat, 0))


func count(item_id: StringName) -> int:
	return int(inventory.get(item_id, 0))


func equipped_in(slot: StringName) -> StringName:
	return StringName(equipped.get(slot, &""))


func has_flag(flag_id: String) -> bool:
	return flags.has(flag_id)


func to_dict() -> Dictionary:
	var levels := {}
	for stat in stat_levels:
		levels[String(stat)] = int(stat_levels[stat])
	var items := {}
	for item_id in inventory:
		items[String(item_id)] = int(inventory[item_id])
	var gear := {}
	for slot in SLOTS:
		gear[String(slot)] = String(equipped_in(slot))
	var flag_list := PackedStringArray(flags.keys())
	flag_list.sort()
	return {
		"souls": souls,
		"gold": gold,
		"stat_levels": levels,
		"inventory": items,
		"equipped": gear,
		"flags": Array(flag_list),
		"chapter": chapter,
	}


## JSON bütün sayıları ondalık olarak geri veriyor (120 -> 120.0). Her
## alanı açıkça int'e çeviriyoruz; yoksa ruh sayısı yüklemeden sonra
## sessizce float olur ve eşitlik karşılaştırmaları tutmamaya başlar.
static func from_dict(data: Dictionary) -> Ledger:
	var ledger := Ledger.new()
	ledger.souls = maxi(int(data.get("souls", 0)), 0)
	ledger.gold = maxi(int(data.get("gold", 0)), 0)

	var levels := _as_dict(data.get("stat_levels"))
	for stat in levels:
		ledger.stat_levels[StringName(str(stat))] = maxi(int(levels[stat]), 0)

	var items := _as_dict(data.get("inventory"))
	for item_id in items:
		var amount := int(items[item_id])
		if amount > 0:
			ledger.inventory[StringName(str(item_id))] = amount

	var gear := _as_dict(data.get("equipped"))
	for slot in SLOTS:
		ledger.equipped[slot] = StringName(str(gear.get(String(slot), "")))

	ledger.chapter = maxi(int(data.get("chapter", 1)), 1)

	var flag_list = data.get("flags")
	if flag_list is Array:
		for flag_id in flag_list:
			ledger.flags[str(flag_id)] = true

	return ledger


static func _as_dict(value: Variant) -> Dictionary:
	return value if value is Dictionary else {}
