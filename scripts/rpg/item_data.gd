class_name ItemData
extends Resource

## Bir eşyanın tanımı. Kayıt dosyası bu Resource'u değil, yalnızca id'sini
## tutar; id'den tanıma ItemCatalog götürür. Böylece .tres dosyasını
## taşımak ya da yeniden adlandırmak eski kayıtları bozmaz. id'yi
## değiştirmek ise bozar: yayınlandıktan sonra id'ye dokunma.

## Sıra kayıtlarda sayı olarak duruyor: yeni yuva hep sona eklenmeli.
## RANGED ve SHIELD aynı yuvaya (yan el) giriyor: ya menzilli silah ya kalkan.
enum Slot { WEAPON, ACCESSORY, RANGED, SHIELD, ARMOR }

## Nadirlik. Eşyanın kaç özellik taşıdığını ve kabaca fiyatını söyler;
## gücü yine değiştiricilerden geliyor, nadirlik yalnızca bir etiket.
enum Rarity { COMMON, RARE, SPECIAL, EPIC, LEGENDARY }

const RARITY_NAMES := {
	Rarity.COMMON: "Sıradan",
	Rarity.RARE: "Nadir",
	Rarity.SPECIAL: "Özel",
	Rarity.EPIC: "Epik",
	Rarity.LEGENDARY: "Efsanevi",
}
const RARITY_COLORS := {
	Rarity.COMMON: Color(0.80, 0.80, 0.80),
	Rarity.RARE: Color(0.45, 0.85, 0.45),
	Rarity.SPECIAL: Color(0.40, 0.65, 1.00),
	Rarity.EPIC: Color(0.78, 0.45, 1.00),
	Rarity.LEGENDARY: Color(1.00, 0.62, 0.20),
}
const SLOT_NAMES := {
	Slot.WEAPON: "Silah",
	Slot.ACCESSORY: "Aksesuar",
	Slot.RANGED: "Menzilli",
	Slot.SHIELD: "Kalkan",
	Slot.ARMOR: "Zırh",
}

## Sabit, tekil kimlik. Küçük harf, Türkçe karaktersiz: "kan_yuzugu".
@export var id: StringName = &""
@export var display_name: String = ""
@export var slot: Slot = Slot.ACCESSORY
@export var rarity: Rarity = Rarity.COMMON
## Tapınak dükkânındaki altın fiyatı. Satış bunun yarısı.
@export var price: int = 100
@export var modifiers: Array[StatModifier] = []
## Yalnızca menzilli silahlarda: atış ayarları.
@export var ranged: RangedData
## Yalnızca kalkanlarda: blok ayarları.
@export var shield: ShieldData
@export_multiline var description: String = ""


func rarity_name() -> String:
	return RARITY_NAMES[rarity]


func rarity_color() -> Color:
	return RARITY_COLORS[rarity]


func slot_name() -> String:
	return SLOT_NAMES[slot]


## Eşyanın taşıdığı özellik sayısı: değiştiriciler, atış ya da blok.
## Nadirlik arttıkça artmalı (rpg_test).
func trait_count() -> int:
	var count := modifiers.size() + (1 if ranged != null else 0) + (1 if shield != null else 0)
	if ranged != null and (ranged.attack.burn > 0.0 or ranged.attack.poison > 0.0):
		count += 1
	return count


## "Can çalma +%6, Hasar +0.25" gibi kısa bir özet.
func summary() -> String:
	var parts := PackedStringArray()
	if ranged != null:
		parts.append(ranged.summary())
	if shield != null:
		parts.append(shield.summary())
	for mod in modifiers:
		parts.append("%s %s" % [StatId.display_name(StringName(mod.stat)), _format(mod)])
	return ", ".join(parts)


static func _format(mod: StatModifier) -> String:
	match StringName(mod.stat):
		StatId.MAX_HEALTH, StatId.ARMOR:
			return "%+d" % roundi(mod.value)
		StatId.DAMAGE, StatId.CRIT_MULTIPLIER:
			return "%+.2f" % mod.value
		_:
			return ("+%%%d" if mod.value >= 0.0 else "−%%%d") % absi(roundi(mod.value * 100.0))
