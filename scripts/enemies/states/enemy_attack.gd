extends EnemyState

## Üç evreli saldırı. Süreler EnemyData'dan geliyor:
##
##     WINDUP    durur, vuruşu gösterir (gövde aydınlanır, pençe çıkar).
##               Oyuncunun kaçma ya da araya girme penceresi.
##     ACTIVE    hitbox açık, düşman öne atılır.
##     RECOVERY  hitbox kapalı, düşman savunmasız: karşı saldırı anı.
##
## Oyuncunun saldırısı zamanlamayı AnimationPlayer'dan alıyor; düşmanınki
## veriden. Sebep: henüz düşman animasyonu yok ve her tür için üç süreyi
## Inspector'da ayarlamak, her tür için bir animasyon kütüphanesi
## yazmaktan çok daha hızlı. Animasyonlar geldiğinde bu durum method
## track'lerine geçebilir; strike() ve set_telegraph() o zaman kanca olur.

enum Phase { WINDUP, ACTIVE, RECOVERY }

var phase: Phase = Phase.WINDUP
var _timer: float = 0.0


func enter(_msg: Dictionary = {}) -> void:
	phase = Phase.WINDUP
	_timer = enemy.data.windup
	enemy.face_player()
	enemy.velocity.x = 0.0
	enemy.set_telegraph(true)


func exit() -> void:
	enemy.hitbox.deactivate()
	enemy.set_telegraph(false)


func physics_update(delta: float) -> void:
	enemy.apply_gravity(delta)
	enemy.apply_friction(delta)

	_timer -= delta
	if _timer > 0.0:
		return

	match phase:
		Phase.WINDUP:
			phase = Phase.ACTIVE
			_timer = enemy.data.active
			enemy.set_telegraph(false)
			enemy.strike()
		Phase.ACTIVE:
			phase = Phase.RECOVERY
			_timer = enemy.data.recovery
			enemy.hitbox.deactivate()
		Phase.RECOVERY:
			transition_requested.emit(&"Chase", {})
