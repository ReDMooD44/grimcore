extends EnemyState

## Oyuncuya yaklaşır. Saldırı menziline girince saldırır, çok uzaklaşınca
## bırakır. Önü uçurumsa kenarda durur: düşman oyuncuyu kovalarken
## kendini aşağı atmamalı.

## Kovalamayı bırakma mesafesi, fark etme mesafesinin bu katı. Eşit
## olsaydı oyuncu tam sınırda dururken düşman her karede bir başlayıp bir
## bırakırdı.
const GIVE_UP_SCALE := 1.5


func physics_update(delta: float) -> void:
	enemy.apply_gravity(delta)

	if not enemy.sees_player(GIVE_UP_SCALE):
		transition_requested.emit(&"Idle", {})
		return

	# Menzilli düşman kovalamaz: mesafe korur ve atar.
	if enemy.data.ranged:
		transition_requested.emit(&"Keep", {})
		return

	enemy.face_player()
	if enemy.in_attack_range():
		transition_requested.emit(&"Attack", {})
		return

	if enemy.ledge_ahead():
		enemy.apply_friction(delta)
	else:
		enemy.velocity.x = move_toward(enemy.velocity.x,
			enemy.facing * enemy.data.move_speed, enemy.friction * delta)
