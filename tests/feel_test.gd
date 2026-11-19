extends TestKit

## Vuruş hissi testi: FeelEvents kanalı, dünya donması, kamera sarsıntısı,
## hasar sayıları, parçacıklar ve AudioManager. Kodla kurulan küçük dünya:
## zemin, oyuncu, her test için yeniden yaratılan düşman.
##
##     godot --headless --path . res://tests/feel_test.tscn

const PLAYER_SCENE := "res://scenes/player/player.tscn"
const ENEMY_SCENE := "res://scenes/enemies/enemy.tscn"
const GRUNT := "res://data/enemies/z1_kemik_asker.tres"
const ATTACK_1 := "res://resources/attacks/attack_1.tres"
const ATTACK_3 := "res://resources/attacks/attack_3.tres"

var _world: Node2D = null
var _player: Player = null
var _events: Array = []


func _ready() -> void:
	isolate_save()
	print("")
	print("Grimcore vuruş hissi testi")
	_build_world()
	_record_events()
	await _step(20)

	await _test_channel()
	await _test_hit_stop()

	finish()


# ---------------------------------------------------------------------------
# Kanal
# ---------------------------------------------------------------------------

func _test_channel() -> void:
	section("FeelEvents kanalı")
	var enemy := await _fresh_enemy(200.0)
	_events.clear()
	enemy.hurtbox.take_hit(_packet(7, false, ATTACK_1, _player))
	var hit := _last(&"enemy_hit")
	_check("düşmana vuruş enemy_hit yayıyor (düşen hasarla)",
		not hit.is_empty() and hit.args[1] == 7 and hit.args[2] == false and hit.args[4] == true,
		str(hit))
	_check("olay, düşmanın kendi işleyicisinden sonra (hasar hesaplanmış)",
		not hit.is_empty() and enemy.health == enemy.max_health - 7)
	await _step(12)
	_events.clear()
	enemy.hurtbox.take_hit(_packet(5, true, ATTACK_3, _player))
	hit = _last(&"enemy_hit")
	_check("kritik ve ağır vuruş işaretli", not hit.is_empty() and hit.args[2] == true and hit.args[3] == true,
		str(hit))
	await _step(12)

	_events.clear()
	_player.hurtbox.take_hit(_packet(4, false, null, enemy))
	var hurt := _last(&"player_hurt")
	_check("oyuncu hasar alınca player_hurt", not hurt.is_empty() and hurt.args[1] > 0, str(hurt))
	await _wait_until(func() -> bool: return not _player.is_invulnerable(), 200)

	_events.clear()
	enemy.hurtbox.take_hit(_packet(9999, false, ATTACK_1, _player))
	await _step(2)
	_check("düşman ölünce enemy_died", not _last(&"enemy_died").is_empty())
	await _step(12)

	_events.clear()
	var machine := _player.state_machine
	machine.transition_to(&"Dash")
	_check("Dash'e geçiş dash olayı", not _last(&"dash").is_empty())
	machine.transition_to(&"Jump")
	_check("Jump'a geçiş jumped olayı", not _last(&"jumped").is_empty())
	machine.transition_to(&"Fall")
	machine.transition_to(&"Idle")
	_check("Fall'dan Idle'a geçiş landed olayı", not _last(&"landed").is_empty())
	machine.transition_to(&"Attack")
	_check("Attack'e geçiş swing olayı", not _last(&"swing").is_empty())
	await _step(60)
	machine.transition_to(&"Idle")
	await _step(5)


# ---------------------------------------------------------------------------
# Vuruş donması
# ---------------------------------------------------------------------------

func _test_hit_stop() -> void:
	section("Vuruş donması")
	var normal := HitStop.duration_for(_packet(5, false, ATTACK_1, _player))
	var heavy := HitStop.duration_for(_packet(5, false, ATTACK_3, _player))
	var crit := HitStop.duration_for(_packet(5, true, ATTACK_1, _player))
	_check("süreler: normal 0.04, 3. vuruş 0.06, kritik 0.07",
		is_equal_approx(normal, 0.04) and is_equal_approx(heavy, 0.06) and is_equal_approx(crit, 0.07),
		"%.3f / %.3f / %.3f" % [normal, heavy, crit])

	var enemy := await _fresh_enemy(200.0)
	enemy.hurtbox.take_hit(_packet(3, true, ATTACK_1, _player))
	_check("oyuncunun vuruşu bütün dünyayı donduruyor", Engine.time_scale < 0.5,
		"time_scale %.2f" % Engine.time_scale)
	_check("oyuncunun kendi donması yok (çifte donma olmasın)", _player._hit_stop == 0.0)
	var back := await _wait_until(func() -> bool: return is_equal_approx(Engine.time_scale, 1.0), 12)
	_check("0.07 sn sonra dünya yeniden akıyor", back, "time_scale %.2f" % Engine.time_scale)

	await _step(12)
	_player.hurtbox.take_hit(_packet(3, false, null, enemy))
	_check("düşmanın vuruşu dünyayı dondurmuyor", is_equal_approx(Engine.time_scale, 1.0))
	await _wait_until(func() -> bool: return not _player.is_invulnerable(), 200)

	get_tree().paused = true
	enemy.hurtbox.take_hit(_packet(1, false, ATTACK_1, _player))
	var paused_ok := is_equal_approx(Engine.time_scale, 1.0)
	get_tree().paused = false
	_check("oyun duraklatılmışken donma başlamıyor", paused_ok)
	enemy.queue_free()
	await _step(12)


# ---------------------------------------------------------------------------
# Yardımcılar
# ---------------------------------------------------------------------------

func _build_world() -> void:
	_world = Node2D.new()
	add_child(_world)
	var body := StaticBody2D.new()
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(4000.0, 40.0)
	shape.shape = rect
	shape.position = Vector2(0.0, 20.0)
	body.add_child(shape)
	_world.add_child(body)
	_player = load(PLAYER_SCENE).instantiate() as Player
	_player.position = Vector2(0.0, 0.0)
	_world.add_child(_player)


func _record_events() -> void:
	FeelEvents.enemy_hit.connect(func(at: Vector2, dealt: int, crit: bool, heavy: bool, by_player: bool) -> void:
		_note(&"enemy_hit", [at, dealt, crit, heavy, by_player]))
	FeelEvents.player_hurt.connect(func(at: Vector2, dealt: int) -> void: _note(&"player_hurt", [at, dealt]))
	FeelEvents.enemy_died.connect(func(at: Vector2) -> void: _note(&"enemy_died", [at]))
	FeelEvents.swing.connect(func(at: Vector2) -> void: _note(&"swing", [at]))
	FeelEvents.dash.connect(func(at: Vector2, dir: int) -> void: _note(&"dash", [at, dir]))
	FeelEvents.jumped.connect(func(at: Vector2) -> void: _note(&"jumped", [at]))
	FeelEvents.landed.connect(func(at: Vector2) -> void: _note(&"landed", [at]))
	FeelEvents.ui_click.connect(func() -> void: _note(&"ui_click", []))


func _note(name: StringName, args: Array) -> void:
	_events.append({"name": name, "args": args})


func _last(name: StringName) -> Dictionary:
	for i in range(_events.size() - 1, -1, -1):
		if _events[i].name == name:
			return _events[i]
	return {}


func _fresh_enemy(x: float) -> Enemy:
	for node in get_tree().get_nodes_in_group(Enemy.GROUP):
		node.queue_free()
	var enemy := load(ENEMY_SCENE).instantiate() as Enemy
	enemy.data = load(GRUNT) as EnemyData
	enemy.spawn_id = "test/feel_%d" % Time.get_ticks_usec()
	enemy.position = Vector2(x, 0.0)
	_world.add_child(enemy)
	await _step(3)
	return enemy


func _packet(amount: int, crit: bool, attack_path: Variant, source: Node) -> DamagePacket:
	var packet := DamagePacket.new()
	packet.amount = amount
	packet.is_crit = crit
	packet.attack = load(attack_path) as AttackData if attack_path != null else null
	packet.hit_stop = packet.attack.hit_stop if packet.attack != null else 0.0
	packet.source = source
	packet.direction = 1
	return packet


func _step(frames: int = 1) -> void:
	for _i in frames:
		await get_tree().physics_frame


func _wait_until(predicate: Callable, max_frames: int) -> bool:
	for _i in max_frames:
		if predicate.call():
			return true
		await get_tree().physics_frame
	return predicate.call()
