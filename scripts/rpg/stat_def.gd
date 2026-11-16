class_name StatDef
extends Resource

## Bir statın tanımı: taban değeri, tavanı ve tapınakta nasıl yükseldiği.
## Kayıt dosyasında bu değerler değil, yalnızca seviye durur; nihai değer
## her seferinde buradan hesaplanır. Böylece dengeyi değiştirdiğinde eski
## kayıtlar bozulmaz, yeni dengeyi kendiliğinden alır.

@export_enum("max_health", "damage", "crit_chance", "crit_multiplier", "lifesteal", "armor_pen", "attack_speed")
var id: String = "max_health"

## Hiç yükseltme ve eşya yokken değer.
@export var base: float = 0.0
## Sert tavan. Seviye ve eşyalar toplamı ne olursa olsun nihai değer
## bunu geçemez.
@export var cap: float = 1.0

@export_group("Tapınak yükseltmesi")
## False ise bu stat yalnızca eşyalarla yükselir.
@export var upgradable: bool = false
## Her seviyenin eklediği miktar.
@export var per_level: float = 0.0
## 0. seviyeden 1.'ye geçmenin ruh maliyeti.
@export var cost_base: int = 50
## Her seviyede maliyet bu oranla çarpılır.
@export var cost_growth: float = 1.35


func value_at(level: int) -> float:
	return base + per_level * level


## Bir sonraki seviyenin maliyeti.
func cost_for_next(level: int) -> int:
	return roundi(cost_base * pow(cost_growth, level))


## Tavana çarpmadan ulaşılabilecek en yüksek seviye. Bundan ötesini satmak,
## oyuncuya hiçbir şey vermeyen bir seviyeyi ruhla satmak olurdu.
func max_level() -> int:
	if not upgradable or per_level <= 0.0:
		return 0
	# Kayan nokta: (0.5 - 0.0) / 0.03 = 16.666… ama (3.0 - 1.0) / 0.08
	# = 24.999999 çıkabiliyor. Küçük bir pay ekleyip aşağı yuvarlıyoruz.
	return floori((cap - base) / per_level + 0.0001)
