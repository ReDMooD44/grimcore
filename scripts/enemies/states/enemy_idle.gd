extends EnemyState

## Oyuncuyu fark edene kadar yerinde bekler. Devriye alanı varsa
## beklemez, devriyeye çıkar (kovalamayı bırakınca da buraya dönülüyor).


func enter(_msg: Dictionary = {}) -> void:
	enemy.set_telegraph(false)


func physics_update(delta: float) -> void:
	enemy.apply_gravity(delta)
	enemy.apply_friction(delta)
	if enemy.sees_player():
		transition_requested.emit(&"Chase", {})
	elif enemy.patrol_range > 0.0 and enemy.is_on_floor():
		transition_requested.emit(&"Patrol", {})
