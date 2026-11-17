class_name DefeatReward
extends Node

## Düşman yenildiği an ruhu ve altını Defter'e geçirir.
##
## Düşmanın kendisi GameState'i tanımıyor; yalnızca `defeated(data)`
## sinyalini yayınlıyor. Bu küçük düğüm aradaki köprü. Böylece aynı kukla
## sahnesi ödülsüz bir antrenman hedefi olarak da kullanılabilir: düğümü
## çıkarman yeter.


func _ready() -> void:
	if owner == null or not owner.has_signal(&"defeated"):
		push_warning("DefeatReward: sahibinde 'defeated' sinyali yok, ödül verilmeyecek.")
		return
	owner.connect(&"defeated", _on_defeated)


func _on_defeated(data: EnemyData) -> void:
	if data == null:
		return
	var spawn_id = owner.get(&"spawn_id")
	GameState.reward_defeat(data, str(spawn_id) if spawn_id != null else "")
