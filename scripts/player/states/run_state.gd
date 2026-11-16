extends PlayerState

## Yerde koşuyor. Idle'dan tek farkı yatay ivmeyi uygulaması.


func enter(_msg: Dictionary = {}) -> void:
	player.anim.play(&"run")


func physics_update(delta: float) -> void:
	if try_common_transitions():
		return

	var dir := player.input_direction()
	player.apply_gravity(delta)
	player.apply_horizontal(delta, dir)

	if not player.is_on_floor():
		transition_requested.emit(&"Fall", {})
		return

	if player.consume_jump():
		transition_requested.emit(&"Jump", {})
		return

	# Tuş bırakıldı ve hız neredeyse sıfır: artık koşmuyoruz. Hızın
	# sönmesini beklemek, yön değiştirirken Idle'a takılmayı önler.
	if dir == 0 and absf(player.velocity.x) < 10.0:
		transition_requested.emit(&"Idle", {})
