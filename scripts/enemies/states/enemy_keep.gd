extends EnemyState

## Menzilli düşmanın mesafe koruması. Oyuncuyla preferred_min ile
## preferred_max arasında durmaya çalışır: yakınsa geri çekilir (arkası
## uçurumsa durur), uzaksa yaklaşır. Aradayken ve oyuncuyu görüş ışınında
## görüyorsa atışa geçer. Oyuncuyu kaybedince boşa döner.

const GIVE_UP_SCALE := 1.5

## Atıştan sonraki bekleme (Shoot'un recovery'si) bitmeden yeniden atmaz.
var _cooldown: float = 0.0


func enter(msg: Dictionary = {}) -> void:
	enemy.set_telegraph(false)
	_cooldown = float(msg.get("cooldown", 0.0))


func physics_update(delta: float) -> void:
	enemy.apply_gravity(delta)
	_cooldown = maxf(_cooldown - delta, 0.0)

	if not enemy.sees_player(GIVE_UP_SCALE):
		transition_requested.emit(&"Idle", {})
		return

	var target := enemy.player()
	var offset := target.global_position.x - enemy.global_position.x
	var distance := absf(offset)
	var toward := 1 if offset >= 0.0 else -1
	var speed := enemy.data.move_speed

	# Geri çekilemiyorsa (arkası uçurum) olduğu yerden atar.
	var cornered := false
	if distance < enemy.data.preferred_min:
		# Geri çekil: kenar ışını gidilen yöne baksın.
		enemy.set_facing(-toward)
		if enemy.ledge_ahead():
			cornered = true
			enemy.apply_friction(delta)
		else:
			enemy.velocity.x = move_toward(enemy.velocity.x, -toward * speed, enemy.friction * delta)
		enemy.set_facing(toward)
	elif distance > enemy.data.preferred_max:
		enemy.set_facing(toward)
		if enemy.ledge_ahead():
			enemy.apply_friction(delta)
		else:
			enemy.velocity.x = move_toward(enemy.velocity.x, toward * speed, enemy.friction * delta)
	else:
		enemy.set_facing(toward)
		enemy.apply_friction(delta)

	var in_band := distance >= enemy.data.preferred_min and distance <= enemy.data.preferred_max
	if _cooldown <= 0.0 and (in_band or cornered) and enemy.has_line_of_sight():
		transition_requested.emit(&"Shoot", {})
