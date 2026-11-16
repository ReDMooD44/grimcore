extends PlayerState

## Vurulunca: kısa süre kontrol elden çıkar, oyuncu geri savrulur ve
## vurana döner. Yarıda kalan saldırı kesilir (Attack'tan çıkarken hitbox
## kapanıyor). Ardından gelen dokunulmazlık süresi Player'da sayılıyor,
## bu durumdan bağımsız: savrulma bitse de yanıp sönme bir süre sürer.
##
## Bu sürede basılan tuşlar girdi kuyruğunda bekliyor; savrulma biter
## bitmez dash'e basılmış olması mesela kaybolmuyor.

var _timer: float = 0.0


func enter(msg: Dictionary = {}) -> void:
	_timer = player.hurt_duration
	player.combo_window_open = false
	var knockback: Vector2 = msg.get("knockback", Vector2.ZERO)
	player.velocity = knockback
	# Savrulduğu yöne değil, vurana bakar.
	if knockback.x != 0.0:
		player.set_facing(-int(signf(knockback.x)))
	player.anim.play(&"fall")


func physics_update(delta: float) -> void:
	player.apply_gravity(delta)
	player.apply_friction(delta, player.air_friction)
	_timer -= delta
	if _timer > 0.0:
		return
	if player.is_on_floor():
		transition_requested.emit(grounded_state(), {})
	else:
		transition_requested.emit(&"Fall", {})
