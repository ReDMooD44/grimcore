extends PlayerState

## Atılma. Süresi boyunca yerçekimi ve yatay kontrol kapalı: dash bir
## taahhüt, yarısında fikir değiştirilemez. Grimvalor'daki atılmanın
## keskin hissi buradan geliyor.
##
## Tek boy: her dash dash_duration sürer; tuşu basılı tutmak uzatmaz
## (bas-bırak ile basılı tutma aynı mesafeyi verir).

var _elapsed: float = 0.0


func enter(_msg: Dictionary = {}) -> void:
	_elapsed = 0.0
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
	_elapsed += delta
	if _elapsed < player.dash_duration:
		return

	if player.is_on_floor():
		transition_requested.emit(grounded_state(), {})
	else:
		transition_requested.emit(&"Fall", {})
