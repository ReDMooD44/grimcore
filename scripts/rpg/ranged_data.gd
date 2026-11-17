class_name RangedData
extends Resource

## Menzilli bir silahın atış ayarları. Hasarı ve savrulması bir AttackData:
## böylece tapınaktaki hasar statı, kritik ve zırh delme mermilere de
## işliyor (kılıçla aynı CombatMath.make_packet yolu).
##
## Menzilli silah kılıcın yerine geçmiyor, yanına ekleniyor: ayrı bir yuva,
## ayrı bir tuş. Bilerek kılıçtan zayıf tutuluyor (rpg_test saniyedeki
## hasarı ölçüyor): uzaktan güvenli bir dürtme, asıl işi kombo yapıyor.

@export var attack: AttackData
@export var projectile_speed: float = 900.0
## Bir sonraki atışa kadar bekleme süresi. Mermi yok, sınır bu.
@export_range(0.1, 3.0, 0.05) var cooldown: float = 0.6
## Mermi bu kadar yol alınca kaybolur.
@export var max_range: float = 520.0
## Merminin içinden geçip vurmaya devam edebileceği düşman sayısı.
## 0: ilk düşmanda durur.
@export var pierce: int = 0
## Tek atışta çıkan mermi sayısı; birden fazlaysa yelpaze gibi açılır.
@export_range(1, 7) var count: int = 1
## Yelpazenin toplam açısı (derece).
@export_range(0.0, 60.0, 1.0) var spread_degrees: float = 0.0
@export var color: Color = Color(0.93, 0.86, 0.6, 1.0)
@export var size: Vector2 = Vector2(16.0, 4.0)


## Bütün mermiler isabet ederse saniyedeki taban hasar (statlardan önce).
func damage_per_second() -> float:
	if attack == null or cooldown <= 0.0:
		return 0.0
	return attack.damage * count / cooldown


## Yanma ve zehir dahil, hepsi isabet ederse saniyedeki taban hasar.
func effective_damage_per_second() -> float:
	return damage_per_second() * (1.0 + attack.burn + attack.poison)


func summary() -> String:
	var hits := "%d hasar" % attack.damage if count == 1 else "%d × %d hasar" % [count, attack.damage]
	var extra := ", %d düşmanı deler" % (pierce + 1) if pierce > 0 else ""
	if attack.burn > 0.0:
		extra += ", %%%d yanma" % roundi(attack.burn * 100.0)
	if attack.poison > 0.0:
		extra += ", %%%d zehir" % roundi(attack.poison * 100.0)
	return "%s%s, %.2f sn'de bir, %d piksel menzil" % [hits, extra, cooldown, roundi(max_range)]
