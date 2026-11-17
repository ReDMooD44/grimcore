class_name StatDef
extends Resource

## Bir statın tanımı: taban değeri, tavanı ve tapınakta nasıl yükseldiği.
## Kayıt dosyasında bu değerler değil, yalnızca seviye durur; nihai değer
## her seferinde buradan hesaplanır. Böylece dengeyi değiştirdiğinde eski
## kayıtlar bozulmaz, yeni dengeyi kendiliğinden alır.

@export_enum("max_health", "damage", "crit_chance", "crit_multiplier", "lifesteal", "armor_pen", "attack_speed", "potion_count", "potion_heal", "armor", "burn_on_hit", "poison_on_hit", "burn_resist", "poison_resist", "soul_gain")
var id: String = "max_health"

## Hiç yükseltme ve eşya yokken değer.
@export var base: float = 0.0
## Sert tavan. Seviye ve eşyalar toplamı ne olursa olsun nihai değer
## bunu geçemez.
@export var cap: float = 1.0

@export_group("Tapınak yükseltmesi")
## False ise bu stat yalnızca eşyalarla yükselir.
@export var upgradable: bool = false
## Her seviyenin eklediği miktar. Bütün seviyeler eşit güç verir;
## katlanarak artan, fiyat.
@export var per_level: float = 0.0
## Elle ayarlanmış yükseltme tablosu: i. eleman, i. seviyeden i+1.'ye
## geçmenin ruh maliyeti; dizinin uzunluğu da seviye sayısı.
##
## Neden ayrı bir tablo: tablo yokken seviye sayısını tavan belirliyor.
## Ama tavan aynı zamanda eşyaların da tavanı. Hasarı 10 seviyede
## durdurmak için tavanı düşürseydik kılıçlar en üst seviyede bir şey
## vermezdi; tablo, yükseltme sınırını eşya tavanından ayırıyor.
##
## Boşsa maliyet cost_base × cost_growth^seviye formülüyle hesaplanır ve
## seviye sayısını yalnızca tavan sınırlar.
@export var level_costs: PackedInt32Array = PackedInt32Array()
## Tablo yokken: 0. seviyeden 1.'ye geçmenin ruh maliyeti.
@export var cost_base: int = 50
## Tablo yokken: her seviyede maliyet bu oranla çarpılır.
@export var cost_growth: float = 1.35


func value_at(level: int) -> float:
	return base + per_level * level


## Bir sonraki seviyenin maliyeti; tablonun sonundaysa -1.
func cost_for_next(level: int) -> int:
	if not level_costs.is_empty():
		return level_costs[level] if level >= 0 and level < level_costs.size() else -1
	return roundi(cost_base * pow(cost_growth, level))


## Satılabilecek en yüksek seviye. Tablo varsa onun uzunluğu, ama hiçbir
## zaman tavanı aşacak kadar değil: oyuncuya hiçbir şey vermeyen bir
## seviyeyi ruhla satmak olurdu.
func max_level() -> int:
	if not upgradable or per_level <= 0.0:
		return 0
	# Kayan nokta: (0.5 - 0.0) / 0.03 = 16.666… ama (3.0 - 1.0) / 0.08
	# = 24.999999 çıkabiliyor. Küçük bir pay ekleyip aşağı yuvarlıyoruz.
	var by_cap := floori((cap - base) / per_level + 0.0001)
	if level_costs.is_empty():
		return by_cap
	return mini(level_costs.size(), by_cap)
