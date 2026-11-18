extends EnemyState

## Menzilli atış: durur, uyarır (windup boyunca gövde parlar), mermiyi
## oyuncuya doğru atar, sonra Keep'e döner; bir sonraki atış recovery
## kadar sonra. Uyarı sırasında görüş kesilirse atmadan döner.

var _timer: float = 0.0


func enter(_msg: Dictionary = {}) -> void:
	_timer = enemy.data.windup
	enemy.face_player()
	enemy.velocity.x = 0.0
	enemy.set_telegraph(true)


func exit() -> void:
	enemy.set_telegraph(false)


func physics_update(delta: float) -> void:
	enemy.apply_gravity(delta)
	enemy.apply_friction(delta)
	_timer -= delta
	if _timer > 0.0:
		return
	if enemy.has_line_of_sight():
		enemy.shoot_projectile()
	transition_requested.emit(&"Keep", {"cooldown": enemy.data.recovery})
