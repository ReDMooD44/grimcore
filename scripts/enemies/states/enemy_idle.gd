extends EnemyState

## Oyuncuyu fark edene kadar yerinde bekler.


func enter(_msg: Dictionary = {}) -> void:
	enemy.set_telegraph(false)


func physics_update(delta: float) -> void:
	enemy.apply_gravity(delta)
	enemy.apply_friction(delta)
	if enemy.sees_player():
		transition_requested.emit(&"Chase", {})
