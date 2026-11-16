class_name State
extends Node

## Tek bir durumun taban sınıfı.
##
## Durumlar BİRBİRİNİ TANIMAZ. Başka bir duruma geçmek isteyen bir durum
## sadece hedefin adını söyler; işin geri kalanını StateMachine yapar.
## Bu kural, yeni durum eklerken eski dosyalara dokunmamızı sağlar.

## Hedef durumun adı, StateMachine altındaki düğüm adıyla aynı olmalı.
## msg, yeni duruma taşınan veri (örnek: {"combo_index": 1}).
signal transition_requested(target_state: StringName, msg: Dictionary)

## Bu durumun bağlı olduğu makine. StateMachine durumu kaydederken atar.
var machine: StateMachine = null

## Makinenin girdi kuyruğu. Durumlar tuşları buradan okur, doğrudan
## Input'tan değil: böylece aynı durumları bir yapay zekâ da sürebilir.
var input_queue: InputQueue:
	get:
		return machine.input_queue if machine != null else null


## Duruma girildiğinde bir kez çalışır. Animasyonu başlatmak, sayacı
## kurmak, hıza ilk değerini vermek buraya ait.
func enter(_msg: Dictionary = {}) -> void:
	pass


## Durumdan çıkılırken bir kez çalışır. Açık bıraktığın her şeyi
## (sinyal bağlantısı, hitbox, bayrak) burada kapat.
func exit() -> void:
	pass


## Her fizik karesinde çalışır. Hareket ve geçiş kararları buraya ait.
func physics_update(_delta: float) -> void:
	pass
