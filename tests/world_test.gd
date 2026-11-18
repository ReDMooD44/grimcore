extends TestKit

## Dünya testi: portallar, karartma, tapınak dizini, kısım saati ve
## tuzaklar. Ekransız, kendi küçük dünyasını kodla kuruyor; sahne
## değişimi kapalı (isolate_save), portal yalnızca yolculuk ister.

const PLAYER_SCENE := "res://scenes/player/player.tscn"
const PORTAL_SCENE := "res://scenes/world/portal.tscn"
const SELF_SCENE := "res://tests/world_test.tscn"
const ENEMY_SCENE := "res://scenes/enemies/enemy.tscn"
const GRUNT := "res://data/enemies/z1_kemik_asker.tres"

var _world: Node2D = null
var _player: Player = null
var _travels: Array = []


func _ready() -> void:
	isolate_save()
	print("")
	print("Grimcore dünya testi")
	_build_world()
	GameState.travel_requested.connect(func(path: String, portal: StringName) -> void:
		_travels.append([path, portal]))
	await _step(20)

	await _test_portal_walk_in()
	await _test_arrival_guard()
	await _test_travel_locks_player()
	await _test_travel_writes_nothing()
	await _test_kills_survive_travel()
	await _test_boss_exit_locked()
	_test_old_checkpoint_redirect()
	_test_section_clock_line()

	finish()


# ---------------------------------------------------------------------------
# Portal
# ---------------------------------------------------------------------------

func _test_portal_walk_in() -> void:
	section("Portal")
	var portal := _add_portal(&"t_out", &"t_in", 300.0)
	await _place(150.0)
	_travels.clear()
	Input.action_press(&"move_right")
	var asked := await _wait_until(func() -> bool: return not _travels.is_empty(), 90)
	Input.action_release(&"move_right")
	_check("portal içine yürüyünce yolculuk isteniyor",
		asked and _travels[0][0] == SELF_SCENE and _travels[0][1] == &"t_in",
		"istek=%s" % [_travels])
	GameState.end_travel()
	portal.queue_free()
	await _step(2)


func _test_arrival_guard() -> void:
	var arrival := _add_portal(&"t_in", &"t_out", -300.0)
	await _step(2)
	# Başka bir sahnedeki portaldan geliyormuşuz gibi: bekleyen doğma
	# noktası ve varış portalı t_in.
	GameState.travel(SELF_SCENE, &"t_in")
	GameState.place_player(_player)
	GameState.end_travel()
	_player.velocity = Vector2.ZERO
	_travels.clear()
	await _step(30)
	_check("varış portalında doğan oyuncu portalın önünde",
		absf(_player.global_position.x - arrival.global_position.x) < 2.0,
		"oyuncu x=%.1f, portal x=%.1f" % [_player.global_position.x, arrival.global_position.x])
	_check("varış portalında doğan oyuncu geri fırlatılmıyor", _travels.is_empty(),
		"istek=%s" % [_travels])

	Input.action_press(&"move_left")
	await _step(40)
	Input.action_release(&"move_left")
	await _step(10)
	_travels.clear()
	Input.action_press(&"move_right")
	var asked := await _wait_until(func() -> bool: return not _travels.is_empty(), 90)
	Input.action_release(&"move_right")
	_check("dışarı çıkıp yeniden girince portal tetikleniyor", asked, "istek=%s" % [_travels])
	GameState.end_travel()
	arrival.queue_free()
	await _step(2)


func _test_travel_locks_player() -> void:
	await _place(0.0)
	GameState.travel(SELF_SCENE, &"nowhere")
	Input.action_press(&"move_right")
	await _step(10)
	var vx := _player.velocity.x
	Input.action_release(&"move_right")
	_check("portal geçerken oyuncu dokunulmaz ve kontrolü kilitli",
		_player.is_invulnerable() and absf(vx) < 1.0,
		"dokunulmaz=%s, vx=%.1f" % [_player.is_invulnerable(), vx])
	var hp := GameState.health()
	var packet := DamagePacket.new()
	packet.amount = 30
	_player.hurtbox.take_hit(packet)
	_check("geçiş sırasında vuruş can götürmüyor", GameState.health() == hp,
		"can %d -> %d" % [hp, GameState.health()])
	GameState.end_travel()
	_check("geçiş bitince kilit kalkıyor", not GameState.is_traveling())
	await _step(2)


func _test_travel_writes_nothing() -> void:
	GameState.add_souls(50)
	await get_tree().process_frame
	var ledger_before := SaveManager.read(SaveManager.LEDGER)
	var checkpoint_before := SaveManager.read(SaveManager.CHECKPOINT)
	var memory_before := GameState.checkpoint.to_dict()
	GameState.travel(SELF_SCENE, &"t_in")
	await get_tree().process_frame
	GameState.end_travel()
	_check("geçiş kontrol noktası ve Defter yazmıyor",
		SaveManager.read(SaveManager.LEDGER) == ledger_before
			and SaveManager.read(SaveManager.CHECKPOINT) == checkpoint_before
			and GameState.checkpoint.to_dict() == memory_before)


func _test_kills_survive_travel() -> void:
	await _place(-600.0)
	var enemy := load(ENEMY_SCENE).instantiate() as Enemy
	enemy.data = load(GRUNT) as EnemyData
	enemy.spawn_id = "test/portal_kill"
	enemy.position = Vector2(600.0, 0.0)
	_world.add_child(enemy)
	await _step(3)
	var packet := DamagePacket.new()
	packet.amount = 99999
	enemy.hurtbox.take_hit(packet)
	GameState.travel(SELF_SCENE, &"t_in")
	GameState.end_travel()
	var again := load(ENEMY_SCENE).instantiate() as Enemy
	again.data = load(GRUNT) as EnemyData
	again.spawn_id = "test/portal_kill"
	again.position = Vector2(600.0, 0.0)
	_world.add_child(again)
	await _step(3)
	_check("öldürülen geçici düşman kısımlar arası geri gelmiyor",
		GameState.is_killed("test/portal_kill") and not is_instance_valid(again))


func _test_boss_exit_locked() -> void:
	var exit := _add_portal(&"t_boss_exit", &"t_in", 900.0)
	exit.requires_chapter = 1
	await _place(750.0)
	_travels.clear()
	var was_open := exit.is_open()
	Input.action_press(&"move_right")
	await _step(60)
	Input.action_release(&"move_right")
	_check("bölüm tamamlanmadan boss çıkış portalı kapalı",
		GameState.chapter() == 1 and not was_open and _travels.is_empty(),
		"bölüm=%d, açık=%s, istek=%s" % [GameState.chapter(), was_open, _travels])
	GameState.complete_chapter(1)
	_check("bölüm tamamlanınca açılıyor", exit.is_open(), "bölüm=%d" % GameState.chapter())
	exit.queue_free()
	await _step(2)


func _test_old_checkpoint_redirect() -> void:
	SaveManager.write(SaveManager.CHECKPOINT,
		{"scene_path": "res://scenes/levels/artik_yok.tscn", "shrine_id": "batik_kale"})
	GameState.load_game()
	var expected: String = GameState.SHRINE_INDEX.scenes.get(&"batik_kale", "")
	_check("eski kontrol noktası doğru sahneye yönleniyor",
		expected != "" and GameState.checkpoint.scene_path == expected,
		"yol=%s, dizin=%s" % [GameState.checkpoint.scene_path, expected])


func _test_section_clock_line() -> void:
	section("Kısım saati")
	var line := SectionClock.format_line("1-2", 702.4, 1, 17)
	_check("kısım saati log satırı biçimi", line == "[Kısım] 1-2: 11:42, ölüm 1, öldürülen 17", line)


# ---------------------------------------------------------------------------
# Yardımcılar
# ---------------------------------------------------------------------------

func _build_world() -> void:
	_world = Node2D.new()
	add_child(_world)
	_add_floor(-2000.0, 2000.0)
	_player = load(PLAYER_SCENE).instantiate() as Player
	_player.position = Vector2(0.0, 0.0)
	_world.add_child(_player)


func _add_floor(left: float, right: float) -> void:
	var body := StaticBody2D.new()
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(right - left, 40.0)
	shape.shape = rect
	shape.position = Vector2((left + right) / 2.0, 20.0)
	body.add_child(shape)
	_world.add_child(body)


func _add_portal(id: StringName, target: StringName, x: float) -> Portal:
	var portal := load(PORTAL_SCENE).instantiate() as Portal
	portal.portal_id = id
	portal.target_scene = SELF_SCENE
	portal.target_portal = target
	portal.label = "Test"
	portal.position = Vector2(x, 0.0)
	_world.add_child(portal)
	return portal


func _place(x: float) -> void:
	await _wait_until(func() -> bool: return not _player.is_invulnerable(), 120)
	GameState.heal_player(GameState.max_health())
	_player.velocity = Vector2.ZERO
	_player.global_position = Vector2(x, 0.0)
	await _step(10)


func _step(frames: int = 1) -> void:
	for _i in frames:
		await get_tree().physics_frame


func _wait_until(predicate: Callable, max_frames: int) -> bool:
	for _i in max_frames:
		if predicate.call():
			return true
		await _step(1)
	return predicate.call()
