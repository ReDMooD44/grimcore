extends PlayerState

## Menzilli atış: mermiyi çıkarır, sonra kısa süre kilitler. Havada da
## atılabiliyor; yerçekimi işlemeye devam ediyor. Bekleme süresini Player
## sayıyor, bu durum değil: atış durumundan çıkınca da süre işliyor.

var _timer: float = 0.0


func enter(_msg: Dictionary = {}) -> void:
	_timer = player.shoot_recovery
	player.shoot()
	player.anim.play(&"shoot")


func physics_update(delta: float) -> void:
	player.apply_gravity(delta)
	player.apply_friction(delta,
		player.ground_friction if player.is_on_floor() else player.air_friction)
	_timer -= delta
	if _timer > 0.0:
		return
	if player.is_on_floor():
		transition_requested.emit(grounded_state(), {})
	else:
		transition_requested.emit(&"Fall", {})
