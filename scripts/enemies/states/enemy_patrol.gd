extends EnemyState

## Devriye: oyuncuyu görmeden de hareket. Doğduğu yerin ± patrol_range
## içinde yavaşça gidip gelir, uçlarda biraz bekler. Önü uçurumsa orayı
## uç sayar ve döner: platformdan düşmez. Alanın dışındaysa (kovalamadan
## dönüyorsa) önce alana yürür. Oyuncuyu görünce kovalar.

const SPEED_SCALE := 0.4
const WAIT_MIN := 0.6
const WAIT_MAX := 1.2

var _dir: int = 1
var _wait: float = 0.0


func enter(_msg: Dictionary = {}) -> void:
	enemy.set_telegraph(false)
	_wait = 0.0
	# Alanın dışındaysa merkeze doğru başla.
	var offset := enemy.global_position.x - enemy.home_x
	_dir = -1 if offset > 0.0 else 1


func physics_update(delta: float) -> void:
	enemy.apply_gravity(delta)
	if enemy.sees_player():
		transition_requested.emit(&"Chase", {})
		return

	if _wait > 0.0:
		_wait -= delta
		enemy.apply_friction(delta)
		return

	enemy.set_facing(_dir)
	var target := enemy.home_x + _dir * enemy.patrol_range
	var arrived := (_dir > 0 and enemy.global_position.x >= target) \
		or (_dir < 0 and enemy.global_position.x <= target)
	if arrived or enemy.ledge_ahead():
		_dir = -_dir
		_wait = enemy.patrol_rng.randf_range(WAIT_MIN, WAIT_MAX)
		enemy.velocity.x = 0.0
		return
	enemy.velocity.x = move_toward(enemy.velocity.x,
		_dir * enemy.data.move_speed * SPEED_SCALE, enemy.friction * delta)
