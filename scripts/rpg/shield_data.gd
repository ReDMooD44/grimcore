class_name ShieldData
extends Resource

## Kalkanın blok ayarları. Kalkan menzilli silahla aynı yuvada (yan el) ve
## aynı tuşta: menzilli silah yerine kalkan kuşanılınca C / U basılı
## tutulduğu sürece kalkan kalkıyor.
##
## Blok yalnızca önden gelen vuruşu karşılar. Arkadan gelen tam işler.
## Bloklanan vuruş oyuncuyu sersemletmez (Hurt durumu yok), yalnızca biraz
## geri iter; yanma ve zehir de aynı oranda azalır.

## Önden gelen vuruşun kesilen oranı (0..1).
@export_range(0.0, 1.0, 0.05) var block_reduction: float = 0.6
## Kalkanı kaldırdıktan sonraki bu kadar süre içinde gelen vuruş tamamen
## karşılanır ("tam zamanında blok"). Kalkanı önceden kaldırıp beklemek
## yerine uyarıyı okuyup tam zamanında kaldırmayı ödüllendiriyor.
@export_range(0.0, 0.5, 0.01) var perfect_window: float = 0.12
## Kalkan kalkıkken yürüme hızının çarpanı.
@export_range(0.0, 1.0, 0.05) var guard_speed: float = 0.35
## Bloklanan vuruşun savrulmasının çarpanı.
@export_range(0.0, 1.0, 0.05) var knockback_scale: float = 0.35
@export var color: Color = Color(0.6, 0.5, 0.35, 1.0)


func summary() -> String:
	return "önden %%%d blok, ilk %.2f sn tam blok" % [roundi(block_reduction * 100.0), perfect_window]
