extends PlayerState

## Aşağı doğru hareket. Coyote time ve çift zıplama hakkı burada
## değerlendirilir.


func enter(_msg: Dictionary = {}) -> void:
	player.anim.play(&"fall")


func physics_update(delta: float) -> void:
	if try_common_transitions():
		return

	player.apply_gravity(delta)
	player.apply_horizontal(delta, player.input_direction())

	# Önce hak, sonra tampon. Hiçbiri yoksa tampon dolu kalır ve
	# yere inince zıplama kendiliğinden tetiklenir.
	if player.has_ground_jump() and player.consume_jump():
		transition_requested.emit(&"Jump", {})
		return

	if player.air_jumps_left > 0 and player.consume_jump():
		transition_requested.emit(&"Jump", {"air": true})
		return

	if player.is_on_floor():
		transition_requested.emit(grounded_state(), {})
