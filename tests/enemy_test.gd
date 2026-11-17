extends TestKit

## Düşman davranışının fizik testleri. Arenayı değil, kodla kurulan küçük
## bir dünyayı kullanıyor: iki zemin parçası (aralarında bir boşluk),
## oyuncu ve her test için yeniden yaratılan düşmanlar.
##
##     godot --headless --path . res://tests/enemy_test.tscn

const PLAYER_SCENE := "res://scenes/player/player.tscn"
const ENEMY_SCENE := "res://scenes/enemies/enemy.tscn"
const GRUNT := "res://data/enemies/z1_kemik_asker.tres"
const BOSS := "res://data/enemies/z1_mahzen_bekcisi.tres"
## Ana zeminin sağ kenarı; ötesinde 160 piksellik bir boşluk var.
const LEDGE_X := 400.0

var _world: Node2D = null
var _player: Player = null


func _ready() -> void:
	isolate_save()
	print("")
	print("Grimcore düşman testi")
	_build_world()
	await _step(20)

	await _test_ignores_far_player()
	await _test_chases()
	await _test_telegraph_and_hit()
	await _test_invulnerability()
	await _test_hits_do_not_interrupt()
	await _test_knockback_when_not_attacking()
	await _test_death_and_temporary_respawn()
	await _test_boss_persistence()
	await _test_ledge()
	await _test_bow()
	await _test_knives()
	await _test_crossbow_pierces()

	finish()


# ---------------------------------------------------------------------------
# Algı ve hareket
# ---------------------------------------------------------------------------

func _test_ignores_far_player() -> void:
	section("Algı")
	await _reset(-700.0)
	var enemy := _spawn(GRUNT, 0.0, "test/far")
	await _step(40)
	_check("uzaktaki oyuncuyu fark etmiyor, yerinden kıpırdamıyor",
		_enemy_state(enemy) == &"Idle" and absf(enemy.global_position.x) < 2.0,
		"durum=%s, x=%.1f" % [_enemy_state(enemy), enemy.global_position.x])


func _test_chases() -> void:
	await _reset(-200.0)
	var enemy := _spawn(GRUNT, 0.0, "test/chase")
	await _step(20)
	var state := _enemy_state(enemy)
	_check("menzile giren oyuncuya doğru yürüyor",
		(state == &"Chase" or state == &"Attack") and enemy.global_position.x < -5.0,
		"durum=%s, x=%.1f" % [state, enemy.global_position.x])


func _test_ledge() -> void:
	section("Uçurum")
	# Oyuncu boşluğun öbür yanında, aynı yükseklikte: düşman onu görüyor ama
	# ulaşamıyor.
	await _reset(620.0)
	var enemy := _spawn(GRUNT, 370.0, "test/ledge")
	await _step(120)
	_check("kovalarken uçurum kenarında duruyor, aşağı atlamıyor",
		is_instance_valid(enemy) and enemy.is_on_floor()
			and enemy.global_position.x <= LEDGE_X and absf(enemy.global_position.y) < 5.0,
		"x=%.1f, y=%.1f" % [enemy.global_position.x, enemy.global_position.y])
	_check("kenarda oyuncuyu kovalamayı sürdürüyor", _enemy_state(enemy) == &"Chase",
		"durum=%s" % _enemy_state(enemy))


# ---------------------------------------------------------------------------
# Saldırı ve oyuncunun hasar alması
# ---------------------------------------------------------------------------

func _test_telegraph_and_hit() -> void:
	section("Saldırı")
	await _reset(-40.0)
	var enemy := _spawn(GRUNT, 0.0, "test/hit")
	var data := enemy.data
	var hp_before := GameState.health()

	await _wait_until(func() -> bool: return _enemy_state(enemy) == &"Attack", 60)
	var telegraphed := enemy.telegraph.visible
	var start := Engine.get_physics_frames()
	var struck := await _wait_until(func() -> bool: return enemy.hitbox.monitoring, 120)
	var windup_frames := Engine.get_physics_frames() - start
	var expected := floori(data.windup * Engine.physics_ticks_per_second) - 1
	_check("vurmadan önce görünür bir uyarı veriyor ve uyarı süresi kadar bekliyor",
		telegraphed and struck and windup_frames >= expected,
		"%d kare bekledi, en az %d" % [windup_frames, expected])

	var hurt := await _wait_until(func() -> bool: return GameState.health() < hp_before, 30)
	_check("vuruş oyuncunun canını saldırının hasarı kadar düşürüyor",
		hurt and hp_before - GameState.health() == data.attack.damage,
		"düşen=%d, saldırı=%d" % [hp_before - GameState.health(), data.attack.damage])
	_check("vurulan oyuncu Hurt durumuna geçip vurandan uzağa savruluyor",
		_player_state() == &"Hurt" and _player.velocity.x < 0.0,
		"durum=%s, vx=%.0f" % [_player_state(), _player.velocity.x])
	_check("vurulan oyuncu dokunulmaz oluyor", _player.is_invulnerable())


func _test_invulnerability() -> void:
	await _reset(-700.0)
	var hp := GameState.health()
	var first := _packet(10)
	var second := _packet(10)
	_player.hurtbox.take_hit(first)
	_player.hurtbox.take_hit(second)
	_check("dokunulmazlık süresinde ikinci vuruş işlemiyor",
		first.dealt == 10 and second.dealt == 0 and GameState.health() == hp - 10,
		"ilk=%d, ikinci=%d" % [first.dealt, second.dealt])

	await _wait_until(func() -> bool: return not _player.is_invulnerable(), 120)
	var third := _packet(10)
	_player.hurtbox.take_hit(third)
	_check("süre bitince yeniden hasar alıyor", third.dealt == 10)


# ---------------------------------------------------------------------------
# Vurulmak
# ---------------------------------------------------------------------------

## Vuruşlar düşmanın saldırısını kesmiyor: oyuncu bir düşmanı kombo içinde
## kilitleyip hiç karşılık görmeden öldüremesin.
func _test_hits_do_not_interrupt() -> void:
	section("Vurulmak")
	await _reset(-40.0)
	var enemy := _spawn(GRUNT, 0.0, "test/no_interrupt")
	await _wait_until(func() -> bool: return _enemy_state(enemy) == &"Attack", 60)
	var hp_before := GameState.health()

	var hit := _packet(1)
	hit.knockback = Vector2(200.0, -50.0)
	enemy.hurtbox.take_hit(hit)
	_check("saldırırken vurulan düşman saldırısını bırakmıyor ve savrulmuyor",
		_enemy_state(enemy) == &"Attack" and absf(enemy.velocity.x) < 1.0,
		"durum=%s, vx=%.0f" % [_enemy_state(enemy), enemy.velocity.x])
	var hurt := await _wait_until(func() -> bool: return GameState.health() < hp_before, 90)
	_check("vuruşa rağmen saldırısı isabet ediyor", hurt)


func _test_knockback_when_not_attacking() -> void:
	await _reset(-200.0)
	var enemy := _spawn(GRUNT, 0.0, "test/knockback")
	await _wait_until(func() -> bool: return _enemy_state(enemy) == &"Chase", 30)
	var hit := _packet(1)
	hit.knockback = Vector2(200.0, -50.0)
	enemy.hurtbox.take_hit(hit)
	_check("saldırmıyorken vurulan düşman geri savruluyor ama kovalamayı bırakmıyor",
		enemy.velocity.x > 100.0 and _enemy_state(enemy) == &"Chase",
		"durum=%s, vx=%.0f" % [_enemy_state(enemy), enemy.velocity.x])

	await _reset(-200.0)
	var boss := _spawn(BOSS, 0.0, "test/immovable")
	await _wait_until(func() -> bool: return _enemy_state(boss) == &"Chase", 30)
	var push := _packet(1)
	push.knockback = Vector2(300.0, -100.0)
	boss.hurtbox.take_hit(push)
	_check("boss vurulunca hiç savrulmuyor",
		boss.velocity.x <= 0.0, "vx=%.0f" % boss.velocity.x)


# ---------------------------------------------------------------------------
# Ölüm ve kayıt
# ---------------------------------------------------------------------------

func _test_death_and_temporary_respawn() -> void:
	section("Ölüm ve kayıt")
	await _reset(-700.0)
	var souls_before := GameState.souls()
	var gold_before := GameState.gold()
	var enemy := _spawn(GRUNT, 0.0, "test/grunt")
	var data := enemy.data
	await _step(5)

	enemy.hurtbox.take_hit(_packet(99999))
	enemy.hurtbox.take_hit(_packet(99999))
	_check("öldürülen düşman ruhu ve altını bir kez veriyor",
		GameState.souls() == souls_before + data.souls and GameState.gold() == gold_before + data.gold,
		"ruh +%d, altın +%d" % [GameState.souls() - souls_before, GameState.gold() - gold_before])
	_check("geçici düşmanın ölümü Oturum'a yazılıyor, Defter'e değil",
		GameState.is_killed("test/grunt") and not GameState.has_flag("test/grunt"))
	# Zayıf referans: düşman silinince lambda'nın tuttuğu doğrudan referans
	# geçersiz olur ve Godot hata basar. weakref ise sessizce null döner.
	var ref: WeakRef = weakref(enemy)
	var gone := await _wait_until(func() -> bool: return ref.get_ref() == null, 90)
	_check("ölen düşman solup kayboluyor", gone)

	var again := _spawn(GRUNT, 0.0, "test/grunt")
	await _step(2)
	_check("dinlenmeden aynı düşman yeniden doğmuyor", not is_instance_valid(again))

	GameState.rest_at(&"test", "res://scenes/levels/test_arena.tscn")
	var back := _spawn(GRUNT, 0.0, "test/grunt")
	await _step(2)
	_check("dinlenince geri geliyor", is_instance_valid(back) and not back.is_dead)


## Boss: dinlenince ve ölünce geri gelmiyor, oyun yeniden açılınca geliyor.
## Ölümü bölümü ilerletiyor ama iksir doldurmuyor.
func _test_boss_persistence() -> void:
	await _reset(-700.0)
	var boss := _spawn(BOSS, 0.0, "test/boss")
	await _step(5)
	GameState.damage_player(60)
	GameState.drink_potion()
	var potions_before := GameState.potions()
	var chapter_before := GameState.chapter()
	var souls_before := GameState.souls()
	boss.hurtbox.take_hit(_packet(99999))
	_check("bölüm sonu boss'u ölünce bölüm ilerliyor ama iksir dolmuyor",
		GameState.chapter() == chapter_before + 1 and GameState.potions() == potions_before,
		"bölüm %d -> %d, iksir %d" % [chapter_before, GameState.chapter(), GameState.potions()])

	await get_tree().process_frame
	var on_disk := Ledger.from_dict(SaveManager.read(SaveManager.LEDGER))
	_check("boss'un ödülü ve bölüm diske anında yazıldı",
		on_disk.souls == GameState.souls() and GameState.souls() > souls_before
			and on_disk.chapter == GameState.chapter())

	GameState.rest_at(&"test", "res://scenes/levels/test_arena.tscn")
	var after_rest := _spawn(BOSS, 0.0, "test/boss")
	await _step(2)
	_check("dinlenince boss geri gelmiyor", not is_instance_valid(after_rest))

	GameState.damage_player(GameState.max_health())
	var after_death := _spawn(BOSS, 0.0, "test/boss")
	await _step(2)
	_check("ölünce boss geri gelmiyor", not is_instance_valid(after_death))

	GameState.load_game()
	var after_load := _spawn(BOSS, 0.0, "test/boss")
	await _step(2)
	_check("oyun yeniden açılınca boss geri geliyor",
		is_instance_valid(after_load) and not after_load.is_dead)


# ---------------------------------------------------------------------------
# Menzilli silahlar
# ---------------------------------------------------------------------------

func _test_bow() -> void:
	section("Menzilli")
	await _reset(-300.0)
	_equip_ranged(&"av_yayi")
	# 300 piksel uzakta: düşmanın fark etme mesafesinin (260) dışında.
	var enemy := _spawn(GRUNT, 0.0, "test/bow_target")
	await _step(5)
	var hp := enemy.health
	var spawned := _count_projectiles()

	await _wait_until(func() -> bool: return _player.can_shoot(), 120)
	await _tap(&"shoot")
	_check("atış tuşu bir ok çıkarıyor", spawned[0] == 1, "mermi=%d" % spawned[0])
	await _tap(&"shoot")
	_check("bekleme süresi dolmadan ikinci ok çıkmıyor", spawned[0] == 1, "mermi=%d" % spawned[0])

	var bow := GameState.ITEM_CATALOG.find(&"av_yayi").ranged
	var hit := await _wait_until(func() -> bool: return enemy.health < hp, 60)
	_check("ok uçup düşmana saldırının hasarı kadar vuruyor",
		hit and hp - enemy.health == bow.attack.damage,
		"düşen=%d, ok=%d" % [hp - enemy.health, bow.attack.damage])
	await _step(3)
	_check("isabet eden ok kayboluyor", _projectiles().is_empty())


func _test_knives() -> void:
	await _reset(-300.0)
	_equip_ranged(&"firlatma_bicaklari")
	var spawned := _count_projectiles()
	await _wait_until(func() -> bool: return _player.can_shoot(), 120)
	await _tap(&"shoot")
	var angles := {}
	for projectile in _projectiles():
		angles[snappedf(projectile.rotation, 0.01)] = true
	var knives := GameState.ITEM_CATALOG.find(&"firlatma_bicaklari").ranged
	_check("bıçaklar tek atışta yelpaze gibi farklı açılarla çıkıyor",
		spawned[0] == knives.count and angles.size() == knives.count,
		"mermi=%d, açı=%d" % [spawned[0], angles.size()])
	# Menzilleri kısa; uçup kaybolsunlar.
	await _wait_until(func() -> bool: return _projectiles().is_empty(), 120)


func _test_crossbow_pierces() -> void:
	await _reset(-300.0)
	_equip_ranged(&"agir_arbalet")
	var front := _spawn(GRUNT, 0.0, "test/pierce_front")
	var back := _spawn(GRUNT, 60.0, "test/pierce_back")
	await _step(5)
	var front_hp := front.health
	var back_hp := back.health
	await _wait_until(func() -> bool: return _player.can_shoot(), 120)
	await _tap(&"shoot")
	await _wait_until(func() -> bool: return back.health < back_hp, 60)
	_check("arbalet cıvatası öndeki düşmanı delip arkadakini de vuruyor",
		front.health < front_hp and back.health < back_hp,
		"ön %d -> %d, arka %d -> %d" % [front_hp, front.health, back_hp, back.health])


# ---------------------------------------------------------------------------
# Yardımcılar
# ---------------------------------------------------------------------------

func _equip_ranged(item_id: StringName) -> void:
	GameState.collect("test/own_%s" % item_id, 0, 0, item_id)
	GameState.equip(item_id)
	_player.set_facing(1)


func _projectiles() -> Array[Projectile]:
	var found: Array[Projectile] = []
	for child in _world.get_children():
		if child is Projectile and not child.is_queued_for_deletion():
			found.append(child)
	return found


## Bundan sonra dünyaya eklenen mermileri sayar. Dizinin ilk elemanı sayaç.
func _count_projectiles() -> Array:
	var counter := [0]
	_world.child_entered_tree.connect(func(node: Node) -> void:
		if node is Projectile:
			counter[0] += 1)
	return counter


func _tap(action: StringName) -> void:
	Input.action_press(action)
	await _step(2)
	Input.action_release(action)


func _build_world() -> void:
	_world = Node2D.new()
	add_child(_world)
	_add_floor(-1000.0, LEDGE_X)
	_add_floor(LEDGE_X + 160.0, 1000.0)
	_player = load(PLAYER_SCENE).instantiate() as Player
	_player.position = Vector2(-700.0, 0.0)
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


func _spawn(data_path: String, x: float, spawn_id: String) -> Enemy:
	var enemy := load(ENEMY_SCENE).instantiate() as Enemy
	enemy.data = load(data_path) as EnemyData
	enemy.spawn_id = spawn_id
	enemy.position = Vector2(x, 0.0)
	_world.add_child(enemy)
	return enemy


## Düşmanları kaldırır, oyuncunun canını doldurur, dokunulmazlığın bitmesini
## bekler ve oyuncuyu verilen yere koyar.
func _reset(player_x: float) -> void:
	for enemy in get_tree().get_nodes_in_group(Enemy.GROUP):
		enemy.queue_free()
	await _step(2)
	await _wait_until(func() -> bool: return not _player.is_invulnerable(), 120)
	GameState.heal_player(GameState.max_health())
	_player.velocity = Vector2.ZERO
	_player.global_position = Vector2(player_x, 0.0)
	await _step(10)


func _packet(amount: int) -> DamagePacket:
	var packet := DamagePacket.new()
	packet.amount = amount
	return packet


func _enemy_state(enemy: Enemy) -> StringName:
	if not is_instance_valid(enemy) or enemy.state_machine.current_state == null:
		return &"<yok>"
	return enemy.state_machine.current_state.name


func _player_state() -> StringName:
	var current := _player.state_machine.current_state
	return current.name if current != null else &"<yok>"


func _step(frames: int = 1) -> void:
	for _i in frames:
		await get_tree().physics_frame


func _wait_until(predicate: Callable, max_frames: int) -> bool:
	for _i in max_frames:
		if predicate.call():
			return true
		await _step(1)
	return predicate.call()
