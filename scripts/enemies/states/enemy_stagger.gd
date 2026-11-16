extends EnemyState

## Vurulunca kısa süre sersemler: saldırısı kesilir (Attack'tan çıkarken
## hitbox kapanır), savrulur, sonra yeniden kovalar. Sersemlerken tekrar
## vurulursa süre baştan başlar; küçük düşmanı kombo içinde kilitlemek
## bilinçli olarak mümkün. Boss'larda hit_stun 0, bu duruma hiç girmiyorlar.

var _timer: float = 0.0


func enter(_msg: Dictionary = {}) -> void:
	_timer = enemy.data.hit_stun
	enemy.set_telegraph(false)


func physics_update(delta: float) -> void:
	enemy.apply_gravity(delta)
	enemy.apply_friction(delta)
	_timer -= delta
	if _timer <= 0.0:
		transition_requested.emit(&"Chase", {})
