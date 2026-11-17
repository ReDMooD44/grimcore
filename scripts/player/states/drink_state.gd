extends PlayerState

## İksir içmek. Can girer girmez doluyor, ama içme süresince saldıramaz,
## atılamaz, zıplayamazsın. Bedeli bu savunmasız an: düşmanın dibinde içmek
## bir risk, kenara çekilip içmek bir karar olmalı.
##
## Bu sırada vurulursan Hurt durumuna geçiliyor; iksir zaten içilmiş oluyor.

var _timer: float = 0.0


func enter(_msg: Dictionary = {}) -> void:
	_timer = player.drink_time
	GameState.drink_potion()
	player.flash_heal()
	player.anim.play(&"drink")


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
