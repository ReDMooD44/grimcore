extends PlayerState

## Kalkan kalkık. Yan elde kalkan varken atış tuşu (C / U) basılı
## tutulduğu sürece. Yavaş yürünür, yön dönülmez: kalkan baktığın tarafı
## korur. Önden gelen vuruşun bir kısmı (kalkanın block_reduction'ı), ilk
## anlarda (perfect_window) tamamı kesilir; sonucu Player._on_hurt
## hesaplıyor, bu durum yalnızca kalkanın kalkık olduğunu bildiriyor.
##
## Saldırı, dash ve zıplama kalkanı indirip hemen başlar.


func enter(_msg: Dictionary = {}) -> void:
	player.raise_shield()
	player.anim.play(&"idle")


func exit() -> void:
	player.lower_shield()


func physics_update(delta: float) -> void:
	if player.can_dash() and wants_dash():
		transition_requested.emit(&"Dash", {})
		return
	if not player.attacks.is_empty() and input_queue.consume(&"attack"):
		transition_requested.emit(&"Attack", {"combo_index": 0})
		return
	if player.has_ground_jump() and wants_jump():
		transition_requested.emit(&"Jump", {})
		return

	var data := player.shield()
	if data == null or not input_queue.is_held(&"shoot") or not player.is_on_floor():
		transition_requested.emit(grounded_state() if player.is_on_floor() else &"Fall", {})
		return

	player.apply_gravity(delta)
	var dir := player.input_direction()
	player.velocity.x = move_toward(player.velocity.x,
		dir * player.max_speed * data.guard_speed,
		(player.acceleration if dir != 0 else player.ground_friction) * delta)
