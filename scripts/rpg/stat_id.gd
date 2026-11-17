class_name StatId
extends RefCounted

## Stat kimlikleri tek yerde. Kodda "lifesteal" yerine "life_steal" yazıp
## sessizce sıfır okumak yerine, StatId.LIFESTEAL yazınca yazım hatası
## derleme anında yakalanıyor.
##
## Inspector'daki açılır listeler (StatDef.id, StatModifier.stat) bu
## listeyle aynı olmalı. Yeni bir stat eklerken üç yer: buradaki sabit,
## STAT_NAMES ve o iki @export_enum.

const MAX_HEALTH := &"max_health"
const DAMAGE := &"damage"
const CRIT_CHANCE := &"crit_chance"
const CRIT_MULTIPLIER := &"crit_multiplier"
const LIFESTEAL := &"lifesteal"
const ARMOR_PEN := &"armor_pen"
const ATTACK_SPEED := &"attack_speed"
## Bölüm başına iksir sayısı.
const POTION_COUNT := &"potion_count"
## Bir iksirin iyileştirdiği oran (maksimum canın yüzdesi).
const POTION_HEAL := &"potion_heal"

## Ekranda gösterilecek adlar.
const STAT_NAMES := {
	MAX_HEALTH: "Can",
	DAMAGE: "Hasar",
	CRIT_CHANCE: "Kritik şansı",
	CRIT_MULTIPLIER: "Kritik çarpanı",
	LIFESTEAL: "Can çalma",
	ARMOR_PEN: "Zırh delme",
	ATTACK_SPEED: "Saldırı hızı",
	POTION_COUNT: "İksir sayısı",
	POTION_HEAL: "İksir gücü",
}


static func display_name(stat: StringName) -> String:
	return STAT_NAMES.get(stat, String(stat))
