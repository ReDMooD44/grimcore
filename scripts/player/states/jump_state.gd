extends PlayerState

## Yukarı doğru hareket. Hem yerden zıplama hem havadaki zıplama
## burada: ikisini ayrı durum yapmak aynı dosyayı neredeyse birebir
## kopyalamak olurdu. Fark yalnızca msg["air"] bayrağında.

## Zıplamayı kesmeyi bir kez yapalım; her karede çarpsak dikey hız
## birkaç karede sıfırlanır ve zıplama "yutulmuş" gibi olur.
var _cut: bool = false


func enter(msg: Dictionary = {}) -> void:
	var from_air := bool(msg.get("air", false))
	_cut = false
	player.velocity.y = player.jump_velocity

	if from_air:
		player.air_jumps_left -= 1
		player.anim.play(&"double_jump")
		# Havadaki zıplamada yönü değiştirmeye izin ver: kurtarma hamlesi.
		var dir := player.input_direction()
		if dir != 0:
			player.set_facing(dir)
	else:
		player.consume_coyote()
		player.anim.play(&"jump")


func physics_update(delta: float) -> void:
	if try_common_transitions():
		return

	player.apply_gravity(delta)

	if not _cut and not Input.is_action_pressed(&"jump") and player.velocity.y < 0.0:
		player.velocity.y *= player.jump_cut
		_cut = true

	player.apply_horizontal(delta, player.input_direction())

	if player.air_jumps_left > 0 and player.consume_jump():
		transition_requested.emit(&"Jump", {"air": true})
		return

	if player.velocity.y >= 0.0:
		transition_requested.emit(&"Fall", {})
