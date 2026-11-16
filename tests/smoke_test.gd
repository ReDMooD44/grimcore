extends Node

## Mekaniği oynamadan doğrulayan duman testi. Girişleri Input üzerinden
## taklit eder, fizik karelerini tek tek bekler ve sonucu yazdırır.
## Ekrana ihtiyaç duymaz, bu yüzden headless çalışır.
##
##     godot --headless --path . res://tests/smoke_test.tscn
##
## Hata varsa çıkış kodu 1 olur, böylece CI'ya da takılabilir.

const ARENA := "res://scenes/levels/test_arena.tscn"

var _player: Player = null
var _dummy: Dummy = null

var _checks: int = 0
var _fails: int = 0
## Kuklanın beyazlamasının tepe noktası. Her fizik karesinde örnekliyoruz,
## çünkü tween onu 0.09 saniyede geri alıyor.
var _max_flash: float = 0.0


func _ready() -> void:
	var arena: Node = load(ARENA).instantiate()
	add_child(arena)
	_player = arena.get_node(^"Player") as Player
	_dummy = arena.get_node(^"Dummy") as Dummy

	if _player == null or _dummy == null:
		push_error("duman testi: Player veya Dummy bulunamadı")
		get_tree().quit(1)
		return

	print("")
	print("Grimcore duman testi")
	print("")

	await _test_ground()
	await _test_run()
	await _test_double_jump()
	await _test_dash()
	await _test_combo()

	print("")
	print("%d kontrol, %d kaldı" % [_checks, _fails])
	await _step(1)
	get_tree().quit(1 if _fails > 0 else 0)


# ---------------------------------------------------------------------------
# Testler
# ---------------------------------------------------------------------------

func _test_ground() -> void:
	await _step(30)
	_check("yere iniyor ve Idle'a geçiyor",
		_player.is_on_floor() and _state() == &"Idle",
		"durum=%s" % _state())
	_check("havadaki zıplama hakkı yerde yenilendi",
		_player.air_jumps_left == _player.max_air_jumps,
		"kalan=%d" % _player.air_jumps_left)


func _test_run() -> void:
	Input.action_press(&"move_right")
	await _step(12)
	_check("sağa koşuyor",
		_state() == &"Run" and _player.velocity.x > 100.0,
		"durum=%s vx=%.0f" % [_state(), _player.velocity.x])
	_check("yön sağa döndü", _player.facing == 1, "facing=%d" % _player.facing)

	Input.action_release(&"move_right")
	await _step(40)
	_check("tuş bırakılınca Idle'a dönüyor", _state() == &"Idle", "durum=%s" % _state())


func _test_double_jump() -> void:
	var air_before := _player.air_jumps_left

	Input.action_press(&"jump")
	await _step(3)
	_check("zıplıyor",
		_state() == &"Jump" and _player.velocity.y < 0.0,
		"durum=%s vy=%.0f" % [_state(), _player.velocity.y])
	_check("yerden zıplamak hava hakkını harcamadı",
		_player.air_jumps_left == air_before,
		"kalan=%d" % _player.air_jumps_left)

	# Havada ikinci zıplama: çift zıplama.
	Input.action_release(&"jump")
	await _step(3)
	Input.action_press(&"jump")
	await _step(3)
	Input.action_release(&"jump")
	_check("çift zıplama hava hakkını harcadı",
		_player.air_jumps_left == air_before - 1,
		"kalan=%d" % _player.air_jumps_left)
	_check("çift zıplama tekrar yukarı itti",
		_player.velocity.y < 0.0,
		"vy=%.0f" % _player.velocity.y)

	# Çift zıplamada kılıç ortaya çıkıp dönüyordu, istenmedi.
	var sword := _player.visual.get_node(^"SwordPivot") as Node2D
	_check("çift zıplamada kılıç görünmüyor", not sword.visible)
	var dj := _player.anim.get_animation(&"double_jump")
	var spins := false
	for i in dj.get_track_count():
		if String(dj.track_get_path(i)).ends_with(":rotation"):
			spins = true
	_check("double_jump animasyonunda kılıç dönüşü yok", not spins)

	# Üçüncüsü olmamalı.
	await _step(6)
	var vy_before := _player.velocity.y
	Input.action_press(&"jump")
	await _step(2)
	Input.action_release(&"jump")
	_check("üçüncü zıplama yok",
		_player.velocity.y > vy_before,
		"vy %.0f -> %.0f (yerçekimiyle artmalı)" % [vy_before, _player.velocity.y])

	# Yere in.
	await _wait_until(func() -> bool: return _player.is_on_floor(), 180)
	_check("yere indi", _player.is_on_floor())


func _test_dash() -> void:
	await _step(35)
	await _tap(&"dash")
	await _step(1)
	_check("dash durumuna geçti", _state() == &"Dash", "durum=%s" % _state())
	_check("dash hızı uygulandı",
		absf(_player.velocity.x) > _player.dash_speed * 0.8,
		"vx=%.0f (dash_speed=%.0f)" % [_player.velocity.x, _player.dash_speed])

	await _wait_until(func() -> bool: return _state() != &"Dash", 60)
	_check("dash kendi kendine bitti", _state() != &"Dash", "durum=%s" % _state())

	# Bekleme süresi dolmadan ikinci dash olmamalı.
	await _tap(&"dash")
	await _step(1)
	_check("bekleme süresi dolmadan ikinci dash yok",
		_state() != &"Dash",
		"durum=%s" % _state())
	await _step(40)


func _test_combo() -> void:
	# Kuklanın yanına ışınla: arena onları 320 piksel arayla koyuyor.
	_player.velocity = Vector2.ZERO
	_player.global_position = _dummy.global_position + Vector2(-40.0, 0.0)
	await _step(20)

	var hp_start := _dummy.health
	var dummy_x := _dummy.global_position.x
	# Her hasar olayını ayrı ayrı sayıyoruz: çift hasar buradan yakalanır.
	var hit_count := [0]
	_dummy.health_changed.connect(func(_c: int, _m: int) -> void: hit_count[0] += 1)

	var expected := 0
	for a in _player.attacks:
		expected += a.damage

	# 1. vuruş
	await _tap(&"attack")
	await _step(1)
	_check("saldırıya geçti", _state() == &"Attack", "durum=%s" % _state())
	_check("1. vuruş attack_1 animasyonunu oynatıyor",
		_player.current_attack.animation == &"attack_1",
		"anim=%s" % _player.current_attack.animation)

	# Kombo penceresi açılınca ikinci kez bas.
	var opened := await _wait_until(func() -> bool: return _player.combo_window_open, 60)
	_check("1. vuruşta kombo penceresi açıldı", opened)
	await _tap(&"attack")
	var linked_2 := await _wait_until(
		func() -> bool: return _player.current_attack.animation == &"attack_2", 60)
	_check("2. vuruşa bağlandı", linked_2,
		"anim=%s" % _player.current_attack.animation)

	# Üçüncüsü için aynısı.
	var opened_2 := await _wait_until(func() -> bool: return _player.combo_window_open, 60)
	_check("2. vuruşta kombo penceresi açıldı", opened_2)
	await _tap(&"attack")
	var linked_3 := await _wait_until(
		func() -> bool: return _player.current_attack.animation == &"attack_3", 60)
	_check("3. vuruşa bağlandı", linked_3,
		"anim=%s" % _player.current_attack.animation)

	# Kombo bitsin.
	await _wait_until(func() -> bool: return _state() != &"Attack", 120)
	_check("kombo bitince saldırıdan çıktı", _state() != &"Attack", "durum=%s" % _state())

	var dealt := hp_start - _dummy.health
	_check("üç vuruşun tamamı isabet etti",
		dealt == expected,
		"düşen can=%d, beklenen=%d" % [dealt, expected])
	_check("hiçbir vuruş iki kez saymadı",
		hit_count[0] == _player.attacks.size(),
		"hasar olayı=%d, vuruş=%d" % [hit_count[0], _player.attacks.size()])
	_check("hit flash tetiklendi",
		_max_flash > 1.5,
		"en yüksek modulate.r=%.2f" % _max_flash)
	_check("kukla geriye savruldu",
		_dummy.global_position.x - dummy_x > 5.0,
		"x kayması=%.1f piksel" % (_dummy.global_position.x - dummy_x))


# ---------------------------------------------------------------------------
# Yardımcılar
# ---------------------------------------------------------------------------

func _state() -> StringName:
	var current := _player.state_machine.current_state
	return current.name if current != null else &"<yok>"


func _step(frames: int = 1) -> void:
	for _i in frames:
		await get_tree().physics_frame
		_max_flash = maxf(_max_flash, _dummy.visual.modulate.r)


## Tuşa basıp birkaç kare sonra bırakır. İki kare, Player'ın
## is_action_just_pressed okumasını kaçırmamak için.
func _tap(action: StringName, hold_frames: int = 2) -> void:
	Input.action_press(action)
	await _step(hold_frames)
	Input.action_release(action)


func _wait_until(predicate: Callable, max_frames: int) -> bool:
	for _i in max_frames:
		if predicate.call():
			return true
		await _step(1)
	return predicate.call()


func _check(label: String, ok: bool, detail: String = "") -> void:
	_checks += 1
	var suffix := "  (%s)" % detail if detail != "" else ""
	if ok:
		print("  gecti   %s%s" % [label, suffix])
	else:
		_fails += 1
		print("  KALDI   %s%s" % [label, suffix])
