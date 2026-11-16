extends PlayerState

## Atılma. Süresi boyunca yerçekimi ve yatay kontrol kapalı: dash bir
## taahhüt, yarısında fikir değiştirilemez. Grimvalor'daki atılmanın
## keskin hissi buradan geliyor.

var _timer: float = 0.0


func enter(_msg: Dictionary = {}) -> void:
	_timer = player.dash_duration
	player.start_dash_cooldown()

	# Saldırının ortasından dash'e geçilmiş olabilir: kılıcı kapat,
	# yoksa hitbox açık kalır ve dash boyunca hasar verir.
	player.hitbox.deactivate()
	player.combo_window_open = false

	var dir := player.input_direction()
	if dir == 0:
		dir = player.facing
	player.set_facing(dir)

	player.velocity = Vector2(dir * player.dash_speed, 0.0)
	player.anim.play(&"dash")


func physics_update(delta: float) -> void:
	_timer -= delta
	if _timer > 0.0:
		return

	if player.is_on_floor():
		transition_requested.emit(grounded_state(), {})
	else:
		transition_requested.emit(&"Fall", {})
