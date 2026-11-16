extends PlayerState

## Üç vuruşluk kılıç kombosu. Üç ayrı durum değil, tek durum ve bir
## indeks: vuruşların arasındaki fark koddan değil, AttackData
## kaynaklarından ve animasyonlardan geliyor. Dördüncü bir vuruş
## eklemek, Player.attacks dizisine bir .tres daha koymak demek.
##
## Zamanlamanın hiçbiri burada değil. Hitbox'ın açılıp kapanması,
## öne kayma ve kombo penceresi AnimationPlayer'ın method track'leri
## tarafından Player üzerindeki anim_ kancaları çağrılarak yapılıyor.
## Bu durum yalnızca "sırada ne var" sorusuna bakar.
##
## Saldırı hızı: animasyonun speed_scale'i, yani vuruşun TAMAMI
## hızlanıyor (hitbox penceresi ve kombo penceresi dahil). Pencere gerçek
## zamanda daraldığı için bir sonraki vuruşa erken basmak girdi
## kuyruğunda bekliyor ve pencere açıldığı karede harcanıyor.

var _index: int = 0
## Kombo penceresi açıkken saldırı istendi mi?
var _queued: bool = false
## Animasyon bitti mi? Sinyalin içinden geçiş yapmak yerine bayrak
## bırakıp bir sonraki fizik karesinde geçiyoruz; böylece durum
## değişimi her zaman aynı yerde, öngörülebilir bir anda oluyor.
var _finished: bool = false


func enter(msg: Dictionary = {}) -> void:
	_index = clampi(int(msg.get("combo_index", 0)), 0, player.attacks.size() - 1)
	_queued = false
	_finished = false

	player.combo_window_open = false
	player.current_attack = player.attacks[_index]

	player.set_anim_speed(player.attack_speed_scale())
	player.anim.animation_finished.connect(_on_animation_finished)
	player.anim.play(player.current_attack.animation)


func exit() -> void:
	if player.anim.animation_finished.is_connected(_on_animation_finished):
		player.anim.animation_finished.disconnect(_on_animation_finished)
	player.hitbox.deactivate()
	player.combo_window_open = false
	player.set_anim_speed(1.0)


func physics_update(delta: float) -> void:
	var data := player.current_attack

	player.apply_gravity(delta, data.gravity_scale)
	player.apply_friction(delta, player.attack_friction)

	# Pencere açıkken istenen saldırı sıraya girer. Pencereden önce
	# basılmışsa girdi kuyruğunda bekliyordu, burada harcanıyor; pencere
	# kapandıktan sonra basılan ise sayılmıyor. Kombo böylece ritme bağlı.
	if player.combo_window_open and wants_attack():
		_queued = true

	# Dash saldırıyı iptal edebilir: oyuncunun kaçış hakkı her zaman var.
	if player.can_dash() and wants_dash():
		transition_requested.emit(&"Dash", {})
		return

	if _finished:
		_advance()


func _on_animation_finished(anim_name: StringName) -> void:
	if anim_name == player.current_attack.animation:
		_finished = true


func _advance() -> void:
	_finished = false

	if _queued and _index + 1 < player.attacks.size():
		transition_requested.emit(&"Attack", {"combo_index": _index + 1})
	elif player.is_on_floor():
		transition_requested.emit(&"Idle", {})
	else:
		transition_requested.emit(&"Fall", {})
