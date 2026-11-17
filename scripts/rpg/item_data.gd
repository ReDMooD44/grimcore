class_name ItemData
extends Resource

## Bir eşyanın tanımı. Kayıt dosyası bu Resource'u değil, yalnızca id'sini
## tutar; id'den tanıma ItemCatalog götürür. Böylece .tres dosyasını
## taşımak ya da yeniden adlandırmak eski kayıtları bozmaz. id'yi
## değiştirmek ise bozar: yayınlandıktan sonra id'ye dokunma.

## Sıra kayıtlarda sayı olarak duruyor: yeni yuva hep sona eklenmeli.
enum Slot { WEAPON, ACCESSORY, RANGED }

## Sabit, tekil kimlik. Küçük harf, Türkçe karaktersiz: "kan_yuzugu".
@export var id: StringName = &""
@export var display_name: String = ""
@export var slot: Slot = Slot.ACCESSORY
## Tapınak dükkânındaki altın fiyatı.
@export var price: int = 100
@export var modifiers: Array[StatModifier] = []
## Yalnızca menzilli silahlarda: atış ayarları.
@export var ranged: RangedData
@export_multiline var description: String = ""


## "Can çalma +%6, Hasar +0.25" gibi kısa bir özet.
func summary() -> String:
	var parts := PackedStringArray()
	if ranged != null:
		parts.append(ranged.summary())
	for mod in modifiers:
		parts.append("%s %s" % [StatId.display_name(StringName(mod.stat)), _format(mod)])
	return ", ".join(parts)


static func _format(mod: StatModifier) -> String:
	match StringName(mod.stat):
		StatId.MAX_HEALTH:
			return "+%d" % roundi(mod.value)
		StatId.DAMAGE, StatId.CRIT_MULTIPLIER:
			return "+%.2f" % mod.value
		_:
			return "+%%%d" % roundi(mod.value * 100.0)
