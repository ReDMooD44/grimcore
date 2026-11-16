extends PlayerState

## Yerde duruyor. Kalan sürtünmeyi tüketir ve girişi bekler.


func enter(_msg: Dictionary = {}) -> void:
	player.anim.play(&"idle")


func physics_update(delta: float) -> void:
	if try_common_transitions():
		return

	player.apply_gravity(delta)
	player.apply_friction(delta, player.ground_friction)

	if not player.is_on_floor():
		transition_requested.emit(&"Fall", {})
		return

	if player.consume_jump():
		transition_requested.emit(&"Jump", {})
		return

	if player.input_direction() != 0:
		transition_requested.emit(&"Run", {})
