class_name LootTable
extends Resource

## Boss ganimetinin nadirliğe göre düşme şansı: eşya başına, kesiliş
## başına. Her ganimet eşyası kendi nadirliğinin şansıyla ayrı zar atar;
## bir kesilişte hiç eşya düşmeyebilir ya da birkaçı birden düşebilir.
##
## Oranlar araştırılan oyunların tablolarından derlendi (docs/denge.md).
## Kod sayı taşımıyor; değiştirmek için data/loot_table.tres.

## ItemData.Rarity (int) -> 0..1 arası şans.
@export var chances: Dictionary = {}


func chance(rarity: int) -> float:
	return float(chances.get(rarity, 0.0))


## Bu nadirlikteki bir eşya için tek zar.
func rolls(rarity: int, rng: RandomNumberGenerator) -> bool:
	return rng.randf() < chance(rarity)
