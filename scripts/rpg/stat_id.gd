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
## Gelen vuruşu keser: hasar × 100 / (100 + zırh). Düşmanlarınkiyle aynı formül.
const ARMOR := &"armor"
## Vuruşun bu oranı kadar ek hasar, 2 saniyede yanarak verilir. Zırhı yok sayar.
const BURN_ON_HIT := &"burn_on_hit"
## Vuruşun bu oranı kadar ek hasar, 5 saniyede zehirle verilir. Zırhı yok sayar.
const POISON_ON_HIT := &"poison_on_hit"
## Alınan yanma hasarını bu oranda azaltır.
const BURN_RESIST := &"burn_resist"
## Alınan zehir hasarını bu oranda azaltır.
const POISON_RESIST := &"poison_resist"
## Düşmanlardan kazanılan ruh bu oranda artar.
const SOUL_GAIN := &"soul_gain"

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
	ARMOR: "Zırh",
	BURN_ON_HIT: "Yakma",
	POISON_ON_HIT: "Zehirleme",
	BURN_RESIST: "Yanma direnci",
	POISON_RESIST: "Zehir direnci",
	SOUL_GAIN: "Ruh kazancı",
}


static func display_name(stat: StringName) -> String:
	return STAT_NAMES.get(stat, String(stat))


## Arayüzde stat değeri: can, iksir ve zırh tam sayı; hasar ve kritik
## çarpanı ×1.25; geri kalanı yüzde.
static func format_value(stat: StringName, value: float) -> String:
	match stat:
		MAX_HEALTH, POTION_COUNT, ARMOR:
			return "%d" % roundi(value)
		DAMAGE, CRIT_MULTIPLIER:
			return "×%.2f" % value
		_:
			return "%%%d" % roundi(value * 100.0)
