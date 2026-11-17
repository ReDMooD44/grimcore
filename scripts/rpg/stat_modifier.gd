class_name StatModifier
extends Resource

## Bir eşyanın bir stata eklediği miktar. Bütün değiştiriciler düz
## toplanır (iki %5 can çalma = %10); çarpımsal birleşme bilinçli olarak
## yok. Toplam, statın tavanında kesilir.
##
## Yüzde statlar oran olarak yazılır: %5 can çalma = 0.05, saldırı hızına
## +%20 = 0.2.

@export_enum("max_health", "damage", "crit_chance", "crit_multiplier", "lifesteal", "armor_pen", "attack_speed", "potion_count", "potion_heal", "armor", "burn_on_hit", "poison_on_hit", "burn_resist", "poison_resist", "soul_gain")
var stat: String = "damage"

@export var value: float = 0.0
