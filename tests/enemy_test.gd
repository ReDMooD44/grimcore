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
	await _test_boss_rewards()
	await _test_ledge()
	await _test_bow()
	await _test_knives()
	await _test_crossbow_pierces()
	await _test_status_on_enemies()
	await _test_shield_block()
	await _test_armor_and_poison()
	await _test_patrol()
	await _test_patrol_on_platform()
	await _test_patrol_chase_and_return()
	await _test_ranged_keeps_distance()
	await _test_ranged_warns_then_shoots()
	await _test_ranged_shield()
	await _test_ranged_wall_blocks_sight()
	await _test_ranged_fireball_burns()

	finish()


# ---------------------------------------------------------------------------
# Menzilli
# ---------------------------------------------------------------------------

const ARCHER := "res://data/enemies/z1_kemik_okcu.tres"
const MAGE := "res://data/enemies/z3_kul_buyucusu.tres"


func _enemy_projectiles() -> Array[EnemyProjectile]:
	var found: Array[EnemyProjectile] = []
	for child in _world.get_children():
		if child is EnemyProjectile and not child.is_queued_for_deletion():
			found.append(child)
	return found


func _clear_enemy_projectiles() -> void:
	for p in _enemy_projectiles():
		p.queue_free()


func _test_ranged_keeps_distance() -> void:
	section("Menzilli")
	await _reset(-150.0)
	var archer := _spawn(ARCHER, 0.0, "test/archer_keep")
	await _step(120)
	var distance := absf(archer.global_position.x - _player.global_position.x)
	_check("menzilli düşman mesafe koruyor (yaklaşınca geri çekiliyor)", distance >= 240.0,
		"mesafe=%.0f" % distance)
	archer.queue_free()
	_clear_enemy_projectiles()
	await _step(2)


func _test_ranged_warns_then_shoots() -> void:
	await _reset(-350.0)
	var data := load(ARCHER) as EnemyData
	var archer := _spawn(ARCHER, 0.0, "test/archer_shoot")
	var warned_at := -1
	var shot_at := -1
	var hp := GameState.health()
	var hit := false
	for frame in 300:
		await _step(1)
		if warned_at < 0 and archer.telegraph.visible:
			warned_at = frame
		if shot_at < 0 and not _enemy_projectiles().is_empty():
			shot_at = frame
		if GameState.health() < hp:
			hit = true
			break
	_check("menzilli düşman uyarıdan sonra atıyor",
		warned_at >= 0 and shot_at > warned_at and (shot_at - warned_at) / 60.0 >= data.windup - 0.05,
		"uyarı=%d, atış=%d. kare (en az %.2f sn)" % [warned_at, shot_at, data.windup])
	_check("mermi oyuncuya hasarı kadar vuruyor", hit and hp - GameState.health() == data.attack.damage,
		"düşen=%d, hasar=%d" % [hp - GameState.health(), data.attack.damage])
	archer.queue_free()
	_clear_enemy_projectiles()
	await _step(2)


func _test_ranged_shield() -> void:
	await _reset(-350.0)
	_equip_ranged(&"tahta_kalkan")
	var shield := GameState.ITEM_CATALOG.find(&"tahta_kalkan").shield
	_player.set_facing(1)
	Input.action_press(&"shoot")
	await _step(20)
	var data := load(ARCHER) as EnemyData
	var archer := _spawn(ARCHER, 0.0, "test/archer_shield")
	var flags := [false]
	var on_block := func(_p: bool) -> void: flags[0] = true
	_player.blocked.connect(on_block)
	var hp := GameState.health()
	await _wait_until(func() -> bool: return flags[0] or GameState.health() < hp, 300)
	Input.action_release(&"shoot")
	_player.blocked.disconnect(on_block)
	var expected := roundi(data.attack.damage * (1.0 - shield.block_reduction))
	_check("kalkan menzilli mermiyi önden karşılıyor",
		flags[0] and hp - GameState.health() == expected,
		"bloklandı=%s, düşen=%d, beklenen=%d" % [flags[0], hp - GameState.health(), expected])
	archer.queue_free()
	_clear_enemy_projectiles()
	GameState.unequip(Ledger.SLOT_OFFHAND)
	await _step(2)


func _test_ranged_wall_blocks_sight() -> void:
	await _reset(-350.0)
	var wall := StaticBody2D.new()
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(30.0, 300.0)
	shape.shape = rect
	shape.position = Vector2(0.0, -150.0)
	wall.add_child(shape)
	wall.position = Vector2(-170.0, 0.0)
	_world.add_child(wall)
	var archer := _spawn(ARCHER, 0.0, "test/archer_wall")
	var shots := 0
	for i in 240:
		await _step(1)
		shots = maxi(shots, _enemy_projectiles().size())
	_check("araya duvar girince menzilli düşman atmıyor", shots == 0, "mermi=%d" % shots)
	archer.queue_free()
	wall.queue_free()
	await _step(2)


func _test_ranged_fireball_burns() -> void:
	await _reset(-350.0)
	_player.status.clear()
	var mage := _spawn(MAGE, 0.0, "test/mage")
	var hp := GameState.health()
	await _wait_until(func() -> bool: return GameState.health() < hp, 300)
	await _step(2)
	_check("Kül Büyücüsü'nün ateş topu yakıyor", _player.status.is_active(StatusEffects.Kind.BURN))
	mage.queue_free()
	_clear_enemy_projectiles()
	_player.status.clear()
	await _step(2)


# ---------------------------------------------------------------------------
# Devriye
# ---------------------------------------------------------------------------

func _spawn_patrol(x: float, y: float, patrol_range: float, spawn_id: String) -> Enemy:
	var enemy := load(ENEMY_SCENE).instantiate() as Enemy
	enemy.data = load(GRUNT) as EnemyData
	enemy.spawn_id = spawn_id
	enemy.patrol_range = patrol_range
	enemy.position = Vector2(x, y)
	_world.add_child(enemy)
	return enemy


func _test_patrol() -> void:
	section("Devriye")
	await _reset(-900.0)
	var enemy := _spawn_patrol(0.0, 0.0, 200.0, "test/patrol")
	await _step(5)
	var travelled := 0.0
	var last_x := enemy.global_position.x
	var max_offset := 0.0
	var top_speed := 0.0
	for i in 480:
		await _step(1)
		travelled += absf(enemy.global_position.x - last_x)
		last_x = enemy.global_position.x
		max_offset = maxf(max_offset, absf(enemy.global_position.x - enemy.home_x))
		top_speed = maxf(top_speed, absf(enemy.velocity.x))
		if i == 180:
			_check("devriye düşmanı oyuncu yokken hareket ediyor (3 sn'de 60+ piksel)",
				travelled >= 60.0, "yol=%.0f piksel" % travelled)
	_check("devriye alanının dışına çıkmıyor", max_offset <= 205.0,
		"en uzak=%.0f, alan=200" % max_offset)
	var expected := enemy.data.move_speed * 0.4
	_check("devriye hızı move_speed'in %40'ı", absf(top_speed - expected) <= expected * 0.1,
		"en yüksek=%.0f, beklenen=%.0f" % [top_speed, expected])
	enemy.queue_free()
	await _step(2)


func _test_patrol_on_platform() -> void:
	await _reset(-900.0)
	var body := StaticBody2D.new()
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(200.0, 20.0)
	shape.shape = rect
	shape.position = Vector2(0.0, 10.0)
	body.add_child(shape)
	body.position = Vector2(-300.0, -150.0)
	_world.add_child(body)
	var enemy := _spawn_patrol(-300.0, -151.0, 300.0, "test/patrol_platform")
	await _step(480)
	_check("devriye platformdan düşmüyor (alan platformdan geniş)",
		is_instance_valid(enemy) and absf(enemy.global_position.y + 150.0) < 5.0
			and absf(enemy.global_position.x + 300.0) <= 100.0,
		"konum=%s" % enemy.global_position)
	enemy.queue_free()
	body.queue_free()
	await _step(2)


func _test_patrol_chase_and_return() -> void:
	await _reset(-900.0)
	var enemy := _spawn_patrol(0.0, 0.0, 150.0, "test/patrol_chase")
	await _step(30)
	_player.global_position = Vector2(-180.0, 0.0)
	var chased := await _wait_until(func() -> bool: return _enemy_state(enemy) == &"Chase", 60)
	_check("devriye düşmanı oyuncuyu görünce kovalıyor", chased, "durum=%s" % _enemy_state(enemy))
	_player.global_position = Vector2(-950.0, 0.0)
	var back := await _wait_until(func() -> bool:
		return absf(enemy.global_position.x - enemy.home_x) <= 155.0 \
			and _enemy_state(enemy) == &"Patrol", 360)
	_check("oyuncu gidince alanına dönüp devriyeye devam ediyor", back,
		"x=%.0f, durum=%s" % [enemy.global_position.x, _enemy_state(enemy)])
	enemy.queue_free()
	await _step(2)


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
# Boss ödülü: ilk kesiliş büyük, sonrakiler küçük
# ---------------------------------------------------------------------------

func _test_boss_rewards() -> void:
	section("Boss ödülü")
	await _reset(-700.0)
	var data := load(BOSS) as EnemyData
	var souls := GameState.souls()
	var gold := GameState.gold()
	var items := GameState.item_count(data.first_kill_item)
	for item_id in data.drops:
		GameState.ledger.inventory.erase(item_id)
	var boss := _spawn(BOSS, 0.0, "test/boss_reward")
	await _step(3)
	boss.hurtbox.take_hit(_packet(99999))
	_check("ilk kesiliş büyük ödülü ve eşyasını veriyor",
		GameState.souls() - souls == data.souls and GameState.gold() - gold == data.gold
			and GameState.item_count(data.first_kill_item) == items + 1,
		"+%d ruh, +%d altın, %s ×%d" % [GameState.souls() - souls, GameState.gold() - gold,
			data.first_kill_item, GameState.item_count(data.first_kill_item) - items])
	var first_loot := _total(data.drops)
	_check("ilk kesilişte özel eşya garanti, ganimet şansla",
		data.drops.size() >= 3 and first_loot >= 0 and first_loot <= data.drops.size(),
		"ganimetten düşen=%d" % first_loot)

	GameState.load_game()
	souls = GameState.souls()
	gold = GameState.gold()
	var again := _spawn(BOSS, 0.0, "test/boss_reward")
	await _step(3)
	_check("oyun yeniden açılınca boss yine orada", is_instance_valid(again) and not again.is_dead)
	again.hurtbox.take_hit(_packet(99999))
	_check("yeniden kesilince küçük tekrar ödülü geliyor",
		GameState.souls() - souls == data.repeat_souls and GameState.gold() - gold == data.repeat_gold
			and GameState.item_count(data.first_kill_item) >= items + 1,
		"+%d ruh, +%d altın (ilk: %d / %d)" % [GameState.souls() - souls, GameState.gold() - gold,
			data.souls, data.gold])

	# Tekrar kesilişte özel eşya da nadirliğinin şansıyla zar atıyor.
	var signature := GameState.ITEM_CATALOG.find(data.first_kill_item)
	var expected: float = GameState.LOOT_TABLE.chance(signature.rarity)
	GameState.rng.seed = 7
	var signature_drops := 0
	for i in 200:
		if GameState.roll_boss_loot(data, true).has(data.first_kill_item):
			signature_drops += 1
	var rate := signature_drops / 200.0
	_check("tekrar kesilişte özel eşya garanti değil, nadirliğinin şansıyla düşüyor",
		absf(rate - expected) <= 0.05, "oran=%.3f, beklenen=%.2f" % [rate, expected])

	# Sahip olunan eşya da yeniden düşebiliyor: fazlası satılır.
	for item_id in data.drops:
		GameState.ledger.inventory[item_id] = 1
	GameState.rng.seed = 11
	for i in 50:
		GameState.roll_boss_loot(data, false)
	var counts := PackedStringArray()
	var any_twice := false
	for item_id in data.drops:
		counts.append("%s×%d" % [item_id, GameState.item_count(item_id)])
		any_twice = any_twice or GameState.item_count(item_id) >= 2
	_check("sahip olunan eşya da düşüyor", any_twice, ", ".join(counts))
	await get_tree().process_frame
	var on_disk := Ledger.from_dict(SaveManager.read(SaveManager.LEDGER))
	_check("ilk kesiliş Defter'e yazıldı",
		on_disk.has_flag(GameState.FIRST_KILL_PREFIX + "test/boss_reward"))


func _total(item_ids: Array[StringName]) -> int:
	var total := 0
	for item_id in item_ids:
		total += GameState.item_count(item_id)
	return total


# ---------------------------------------------------------------------------
# Yanma, zehir, kalkan, zırh
# ---------------------------------------------------------------------------

func _test_status_on_enemies() -> void:
	section("Yanma ve zehir")
	await _reset(-700.0)
	var target := _spawn(GRUNT, 0.0, "test/burn")
	await _step(5)
	var burn := _packet(40)
	burn.burn = 0.5
	target.hurtbox.take_hit(burn)
	var after_hit := target.health
	_check("yanma vuruşla gelmiyor, sonra geliyor", after_hit == target.max_health - 40,
		"can=%d" % after_hit)
	await _step(150)
	_check("vuruşun %50'si 2 saniyede yanarak düşüyor (zırhı yok sayıyor)",
		after_hit - target.health == 20 and not target.status.is_active(StatusEffects.Kind.BURN),
		"yanma=%d" % (after_hit - target.health))

	var poison := _packet(40)
	poison.poison = 0.5
	var hp := target.health
	target.hurtbox.take_hit(poison)
	await _step(150)
	var halfway := hp - 40 - target.health
	await _step(180)
	var total := hp - 40 - target.health
	_check("zehir daha yavaş: 2.5 sn'de yarısı bile düşmüyor, 5 sn'de tamamı",
		halfway > 0 and halfway < 20 and total == 20,
		"2.5 sn: %d, 5.5 sn: %d" % [halfway, total])

	var imp := _spawn("res://data/enemies/z3_alev_cini.tres", 200.0, "test/burn_immune")
	await _step(5)
	var hot := _packet(40)
	hot.burn = 0.5
	imp.hurtbox.take_hit(hot)
	var imp_hp := imp.health
	await _step(150)
	_check("Alev Cini yanmaya bağışık", imp.health == imp_hp, "can %d -> %d" % [imp_hp, imp.health])


func _test_shield_block() -> void:
	section("Kalkan")
	await _reset(-700.0)
	_equip_ranged(&"tahta_kalkan")
	var shield := GameState.ITEM_CATALOG.find(&"tahta_kalkan").shield
	_check("kalkan yan ele giriyor, menzilli silahın yerine",
		GameState.ledger.equipped_in(Ledger.SLOT_OFFHAND) == &"tahta_kalkan"
			and _player.shield() != null and _player.ranged_weapon() == null)
	Input.action_press(&"shoot")
	await _step(3)
	_check("atış tuşu basılıyken kalkan kalkıyor", _player_state() == &"Block" and _player.is_guarding(),
		"durum=%s" % _player_state())

	# Tam zamanında blok: kalkan yeni kalkmışken gelen vuruş hasarsız.
	var source := _spawn(GRUNT, 300.0, "test/shield_source")
	await _step(1)
	Input.action_release(&"shoot")
	await _step(3)
	Input.action_press(&"shoot")
	await _step(2)
	var hp := GameState.health()
	var perfect := _packet(30)
	perfect.source = source
	_player.hurtbox.take_hit(perfect)
	_check("kalkan kalkar kalkmaz gelen vuruş tamamen karşılanıyor",
		GameState.health() == hp and _player_state() == &"Block", "can %d -> %d" % [hp, GameState.health()])
	source.queue_free()

	# Gerçek düşman, önden, tam zamanından sonra: yarısı kesiliyor.
	await _step(12)
	var flags := [false, false]
	var on_block := func(was_perfect: bool) -> void:
		flags[0] = true
		flags[1] = was_perfect
	_player.blocked.connect(on_block)
	hp = GameState.health()
	_spawn(GRUNT, -640.0, "test/shield_front")
	await _wait_until(func() -> bool: return flags[0], 180)
	var damage: int = (load(GRUNT) as EnemyData).attack.damage
	var expected := roundi(damage * (1.0 - shield.block_reduction))
	_check("önden gelen düşman vuruşunun yarısı kesiliyor, oyuncu sersemlemiyor",
		flags[0] and not flags[1] and hp - GameState.health() == expected and _player_state() == &"Block",
		"düşen %d (beklenen %d), durum=%s" % [hp - GameState.health(), expected, _player_state()])
	_player.blocked.disconnect(on_block)
	Input.action_release(&"shoot")

	# Arkadan: kalkan işe yaramıyor.
	await _reset(-700.0)
	_player.set_facing(1)
	Input.action_press(&"shoot")
	await _step(12)
	hp = GameState.health()
	_spawn(GRUNT, -760.0, "test/shield_back")
	await _wait_until(func() -> bool: return GameState.health() < hp, 180)
	_check("arkadan gelen vuruş kalkanı geçiyor",
		hp - GameState.health() == damage and _player_state() == &"Hurt",
		"düşen %d, durum=%s" % [hp - GameState.health(), _player_state()])
	Input.action_release(&"shoot")


func _test_armor_and_poison() -> void:
	section("Zırh ve dirençler")
	await _reset(-700.0)
	_equip_ranged(&"deri_yelek")
	var hp := GameState.health()
	_player.hurtbox.take_hit(_packet(30))
	var expected := CombatMath.mitigate(30, 15.0, 0.0)
	_check("zırh gelen vuruşu kesiyor (15 zırh: 30 -> %d)" % expected,
		hp - GameState.health() == expected, "düşen=%d" % (hp - GameState.health()))
	GameState.unequip(Ledger.SLOT_ARMOR)

	await _reset(-700.0)
	hp = GameState.health()
	var poison := _packet(20)
	poison.poison = 0.5
	_player.hurtbox.take_hit(poison)
	await _step(340)
	_check("zehir dokunulmazlığı geçip 5 sn'de vuruşun yarısı kadar can götürüyor",
		hp - GameState.health() == 30, "toplam düşen=%d" % (hp - GameState.health()))

	_equip_ranged(&"panzehir_muskasi")
	await _reset(-700.0)
	hp = GameState.health()
	poison = _packet(20)
	poison.poison = 0.5
	_player.hurtbox.take_hit(poison)
	await _step(340)
	_check("Panzehir Muskası zehrin %35'ini süzüyor (10 -> 6)",
		hp - GameState.health() == 26, "toplam düşen=%d" % (hp - GameState.health()))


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
