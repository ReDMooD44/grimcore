class_name CombatMath
extends RefCounted

## Savaş formüllerinin tek yeri. Hepsi statik ve yan etkisiz, bu yüzden
## sahne açmadan test edilebiliyorlar.

## Zırh formülü: hasar × 100 / (100 + etkin zırh).
## 100 zırh hasarı yarıya indirir, 300 zırh dörtte birine. Zırh hasarı
## hiçbir zaman sıfırlamaz; artışı da giderek azalan bir etki yapar.
const ARMOR_SCALE := 100.0
## Kritik vuruşta saldıranın vuruş donması bu kadar uzar: kritik
## gözle görülsün diye değil, elde hissedilsin diye.
const CRIT_HIT_STOP := 1.6


## Saldırının ve saldıranın statlarından bir isabet paketi kurar. stats
## null ise (düşman, tuzak) çarpan ve kritik yoktur.
static func make_packet(attack: AttackData, stats: PlayerStats, direction: int,
		rng: RandomNumberGenerator) -> DamagePacket:
	var packet := DamagePacket.new()
	packet.attack = attack
	packet.direction = direction
	packet.knockback = Vector2(attack.knockback.x * direction, attack.knockback.y)
	packet.hit_stop = attack.hit_stop
	packet.burn = attack.burn
	packet.poison = attack.poison

	var raw := float(attack.damage)
	if stats != null:
		raw *= stats.value(StatId.DAMAGE)
		packet.armor_pen = stats.value(StatId.ARMOR_PEN)
		packet.burn += stats.value(StatId.BURN_ON_HIT)
		packet.poison += stats.value(StatId.POISON_ON_HIT)
		packet.is_crit = roll_crit(stats.value(StatId.CRIT_CHANCE), rng)
		if packet.is_crit:
			raw *= stats.value(StatId.CRIT_MULTIPLIER)
			packet.hit_stop *= CRIT_HIT_STOP

	packet.amount = maxi(roundi(raw), 0)
	return packet


static func roll_crit(chance: float, rng: RandomNumberGenerator) -> bool:
	if chance <= 0.0:
		return false
	if chance >= 1.0:
		return true
	var roll := rng.randf() if rng != null else randf()
	return roll < chance


## Zırhtan sonraki hasar. Sıfırdan büyük bir vuruş en az 1 can götürür:
## ne kadar zırh olursa olsun vurmak bir şey yapmalı.
static func mitigate(amount: int, armor: float, armor_pen: float) -> int:
	if amount <= 0:
		return 0
	var effective := maxf(armor, 0.0) * (1.0 - clampf(armor_pen, 0.0, 1.0))
	return maxi(roundi(amount * ARMOR_SCALE / (ARMOR_SCALE + effective)), 1)
