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
	await _test_camera_shake()
	await _test_damage_numbers()
	await _test_particles()
	await _test_audio()
	await _test_music()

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
	var started := Time.get_ticks_msec()
	var back := await _wait_until(func() -> bool: return is_equal_approx(Engine.time_scale, 1.0), 12)
	var real_ms := Time.get_ticks_msec() - started
	_check("0.07 sn sonra dünya yeniden akıyor", back, "time_scale %.2f" % Engine.time_scale)
	# Fizik karesi sayısı zaman ölçeğiyle azalsaydı donma gerçek zamanda
	# 20 kat uzardı (telefonda 1.4 sn).
	_check("donma gerçek zamanda da kısa (fizik kareleri yavaşlamıyor)", real_ms < 250, "%d ms" % real_ms)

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
# Kamera sarsıntısı ve hasar sayıları
# ---------------------------------------------------------------------------

func _shake() -> CameraShake:
	return GameFeel.get_node(^"CameraShake") as CameraShake


func _test_camera_shake() -> void:
	section("Kamera sarsıntısı")
	_check("güçler: hasar alma > kritik > hafif vuruş",
		CameraShake.HURT > CameraShake.CRIT and CameraShake.CRIT > CameraShake.LIGHT)
	var camera := get_viewport().get_camera_2d()
	_check("oyuncunun kamerası etkin", camera != null)
	if camera == null:
		return
	var enemy := await _fresh_enemy(200.0)
	enemy.hurtbox.take_hit(_packet(2, false, ATTACK_1, _player))
	var moved := await _wait_until(func() -> bool: return camera.offset != Vector2.ZERO, 10)
	_check("vuruşta kamera sarsılıyor", moved)
	var light_peak := _shake().strength()
	var still := await _wait_until(func() -> bool: return camera.offset == Vector2.ZERO, 120)
	_check("sarsıntı sönüp kamera yerine dönüyor", still, str(camera.offset))
	enemy.hurtbox.take_hit(_packet(2, true, ATTACK_1, _player))
	var crit_peak := _shake().strength()
	await _wait_until(func() -> bool: return camera.offset == Vector2.ZERO, 120)
	_player.hurtbox.take_hit(_packet(3, false, null, enemy))
	var hurt_peak := _shake().strength()
	_check("kritik hafiften, hasar alma kritikten belirgin",
		light_peak > 0.0 and crit_peak > light_peak and hurt_peak > crit_peak,
		"%.1f / %.1f / %.1f" % [light_peak, crit_peak, hurt_peak])
	await _wait_until(func() -> bool: return camera.offset == Vector2.ZERO, 120)
	await _wait_until(func() -> bool: return not _player.is_invulnerable(), 200)
	enemy.queue_free()
	await _step(5)


func _numbers() -> Array[DamageNumber]:
	var found: Array[DamageNumber] = []
	for node in GameFeel.overlay().get_children():
		if node is DamageNumber and not node.is_queued_for_deletion():
			found.append(node)
	return found


func _test_damage_numbers() -> void:
	section("Hasar sayıları")
	var enemy := await _fresh_enemy(200.0)
	for n in _numbers():
		n.free()
	enemy.hurtbox.take_hit(_packet(6, false, ATTACK_1, _player))
	var normal := _numbers()
	_check("vuruşta düşmanın üstünde hasar sayısı çıkıyor",
		normal.size() == 1 and normal[0].value_text() == "6"
		and normal[0].global_position.y < enemy.global_position.y - 20.0,
		str(normal.size()))
	await _step(12)
	enemy.hurtbox.take_hit(_packet(4, true, ATTACK_1, _player))
	var all := _numbers()
	var crit: DamageNumber = all[all.size() - 1] if all.size() == 2 else null
	_check("kritik sayı daha büyük ve altın renkli",
		crit != null and normal.size() == 1 and crit.font_size() > normal[0].font_size()
		and crit.color().r > 0.9 and crit.color().b < 0.4,
		"%s" % [crit.color() if crit != null else "yok"])
	var start_y := crit.global_position.y if crit != null else 0.0
	await _step(15)
	_check("sayı yukarı süzülüyor", crit != null and is_instance_valid(crit) and crit.global_position.y < start_y)
	var gone := await _wait_until(func() -> bool: return _numbers().is_empty(), 120)
	_check("sayılar sönüp siliniyor", gone)
	enemy.queue_free()
	await _step(5)


# ---------------------------------------------------------------------------
# Parçacıklar
# ---------------------------------------------------------------------------

func _bursts(kind: StringName) -> Array[ParticleBurst]:
	var found: Array[ParticleBurst] = []
	for node in GameFeel.overlay().get_children():
		if node is ParticleBurst and not node.is_queued_for_deletion() and node.kind == kind:
			found.append(node)
	return found


func _test_particles() -> void:
	section("Parçacıklar")
	var enemy := await _fresh_enemy(200.0)
	enemy.hurtbox.take_hit(_packet(2, false, ATTACK_1, _player))
	var sparks := _bursts(&"hit_spark")
	_check("vuruşta kıvılcım (tek atımlık GPUParticles2D)",
		sparks.size() == 1 and sparks[0] is GPUParticles2D and sparks[0].one_shot and sparks[0].emitting)
	FeelEvents.dash.emit(Vector2(10.0, 0.0), -1)
	var dash_dust := _bursts(&"dust")
	_check("dash'te toz, dash yönünün tersine savruluyor",
		dash_dust.size() == 1 and dash_dust[0].scale.x > 0.0)
	FeelEvents.landed.emit(Vector2(30.0, 0.0))
	_check("yere inişte toz", _bursts(&"dust").size() == 2)
	FeelEvents.enemy_died.emit(Vector2(200.0, 0.0))
	_check("düşman ölünce dağılma efekti", _bursts(&"death_burst").size() == 1)
	_check("her efekt ayrı sahne, dokusu sonradan sprite ile değiştirilebilir",
		ResourceLoader.exists("res://scenes/feel/hit_spark.tscn")
		and ResourceLoader.exists("res://scenes/feel/dust.tscn")
		and ResourceLoader.exists("res://scenes/feel/death_burst.tscn")
		and "texture" in sparks[0] if not sparks.is_empty() else false)
	var gone := await _wait_until(func() -> bool:
		return _bursts(&"hit_spark").is_empty() and _bursts(&"dust").is_empty() 			and _bursts(&"death_burst").is_empty(), 120)
	_check("ömrü bitince efektler siliniyor", gone)
	enemy.queue_free()
	await _step(5)


# ---------------------------------------------------------------------------
# Ses
# ---------------------------------------------------------------------------

func _test_audio() -> void:
	section("AudioManager")
	var heard: Array[StringName] = []
	AudioManager.played.connect(func(sound: StringName) -> void: heard.append(sound))

	var missing: Array = []
	for sound in AudioManager.SOUNDS:
		var placeholder := PlaceholderSounds.make(sound)
		if placeholder == null or placeholder.data.size() < 200:
			missing.append(sound)
	_check("dosya yokken her ses için kodla üretilmiş yer tutucu var", missing.is_empty(), str(missing))
	var from_files: Array = []
	for sound in AudioManager.SOUNDS:
		var variants := AudioManager.variants_for(sound)
		# Kodla üretilen yer tutucunun dosya yolu yok; .wav dosyası da sayılır.
		if variants.is_empty() or variants[0].resource_path.is_empty():
			from_files.append(sound)
	_check("ses dosyaları (audio/sfx) yer tutucunun önüne geçiyor", from_files.is_empty(), str(from_files))
	_check("çeşidi olan ses her çalışta çeşitlerinden birini seçiyor",
		AudioManager.variants_for(&"hit").size() >= 3, str(AudioManager.variants_for(&"hit").size()))

	var pitches := {}
	var in_range := true
	for _i in 200:
		var pitch := AudioManager.random_pitch()
		in_range = in_range and pitch >= 0.9 and pitch <= 1.1
		pitches[snappedf(pitch, 0.001)] = true
	_check("perde 0.9–1.1 arasında ve her seferinde farklı", in_range and pitches.size() > 20,
		"%d farklı" % pitches.size())

	await _step(4)
	var player := AudioManager.play(&"hit")
	_check("ses SFX kanalında, perdesi aralıkta çalıyor",
		player != null and player.bus == &"SFX" and player.pitch_scale >= 0.9 and player.pitch_scale <= 1.1)
	_check("aynı ses 30 ms içinde ikinci kez çalmıyor", AudioManager.play(&"hit") == null)
	await _step(4)

	get_tree().paused = true
	var in_pause := AudioManager.play(&"click")
	var runs := in_pause != null and in_pause.can_process()
	get_tree().paused = false
	_check("oyun duraklatılmışken de çalıyor (menü)", runs)
	await _step(4)

	var button := Button.new()
	get_tree().current_scene.add_child(button)
	await _step(2)
	heard.clear()
	button.pressed.emit()
	_check("arayüz düğmesine basınca tıklama sesi", heard.has(&"click"), str(heard))
	button.queue_free()

	var enemy := await _fresh_enemy(200.0)
	heard.clear()
	enemy.hurtbox.take_hit(_packet(2, false, ATTACK_1, _player))
	await _step(4)
	enemy.hurtbox.take_hit(_packet(2, true, ATTACK_1, _player))
	_check("vuruşta darbe, kritikte kritik sesi", heard.has(&"hit") and heard.has(&"crit"), str(heard))
	await _step(4)
	heard.clear()
	FeelEvents.swing.emit(Vector2.ZERO)
	FeelEvents.dash.emit(Vector2.ZERO, 1)
	FeelEvents.jumped.emit(Vector2.ZERO)
	FeelEvents.landed.emit(Vector2.ZERO)
	FeelEvents.enemy_died.emit(Vector2.ZERO)
	FeelEvents.player_hurt.emit(Vector2.ZERO, 3)
	var wanted := [&"swing", &"dash", &"jump", &"land", &"death", &"hurt"]
	var all_heard := wanted.all(func(sound: StringName) -> bool: return heard.has(sound))
	_check("savurma, dash, zıplama, iniş, ölüm ve hasar alma sesleri", all_heard, str(heard))
	enemy.queue_free()
	await _step(5)


# ---------------------------------------------------------------------------
# Müzik
# ---------------------------------------------------------------------------

func _test_music() -> void:
	section("Müzik")
	var expect := {
		"res://scenes/levels/test_arena.tscn": &"kor_ocagi",
		"res://scenes/levels/tutorial.tscn": &"kor_ocagi",
		"res://scenes/levels/zones/z1_s2.tscn": &"mahzen",
		"res://scenes/levels/zones/z2_s1.tscn": &"batik_kale",
		"res://scenes/levels/zones/z3_s3.tscn": &"kul_tapinagi",
		"res://scenes/levels/zones/z2_s4.tscn": &"boss",
		"res://scenes/ui/main_menu.tscn": &"kor_ocagi",
		"res://scenes/ui/credits.tscn": &"",
	}
	var wrong: Array = []
	for path in expect:
		if Music.track_for(path) != expect[path]:
			wrong.append(path)
	_check("her yerin parçası doğru (boss kısımlarında boss, kamp ve ana menüde Kor Ocağı)", wrong.is_empty(), str(wrong))
	Music.play(&"mahzen")
	var first := Music.player()
	_check("parça Music kanalında döngüyle çalıyor",
		first.playing and first.bus == &"Music" and first.stream is AudioStreamOggVorbis
		and (first.stream as AudioStreamOggVorbis).loop)
	Music.play(&"mahzen")
	_check("aynı parça baştan başlamıyor", Music.player() == first)
	Music.play(&"boss")
	await _step(80)
	_check("yeni parçaya yumuşak geçiş, eskisi susuyor",
		Music.player() != first and Music.player().playing and not first.playing
		and Music.player().volume_db > -1.0,
		"yeni %s çalıyor=%s ses=%.1f, eski çalıyor=%s" % [Music.player() != first, Music.player().playing,
			Music.player().volume_db, first.playing])
	Music.play(&"")
	await _step(80)
	_check("sessizliğe geçince çalan kalmıyor", not Music.player().playing)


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
