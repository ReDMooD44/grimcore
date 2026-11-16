extends EnemyState

## Son durum: ödülü verir, ölümü kaydeder, solup kaybolur. Buradan çıkış yok.


func enter(_msg: Dictionary = {}) -> void:
	enemy.die()


func physics_update(delta: float) -> void:
	enemy.apply_gravity(delta)
	enemy.apply_friction(delta)
