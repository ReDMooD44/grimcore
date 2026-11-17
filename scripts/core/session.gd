class_name Session
extends RefCounted

## Oturum: hiç kaydedilmeyen, bellekte yaşayan durum. Dinlenince, ölünce
## ve oyun yüklenince sıfırlanır.
##
## Geçici düşmanların yeniden doğması bu katmandan kendiliğinden çıkıyor:
## öldürülenler listesi hiç diske yazılmadığı için oyunu yeniden açmak,
## dinlenmekle aynı sonucu veriyor.

## Anlık can. Dinlenince ve ölünce maksimuma döner.
var health: int = 0
## Kalan iksir. Dinlenince, ölünce ve oyun açılınca maksimuma döner.
var potions: int = 0
## Bu döngüde öldürülen geçici düşmanların spawn kimlikleri.
var killed: Dictionary = {}
## Can çalmanın tam sayıya yuvarlanmayan artığı. Taşınmasaydı %6 can
## çalmayla 18 hasarlık vuruş her seferinde 1.08 değil 1 can verir, aradaki
## fark hiç birikmezdi.
var lifesteal_carry: float = 0.0
