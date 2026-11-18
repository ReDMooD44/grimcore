extends TestKit

## Mekaniği oynamadan doğrulayan duman testi. Girişleri Input üzerinden
## taklit eder, fizik karelerini tek tek bekler ve sonucu yazdırır.
## Ekrana ihtiyaç duymaz, bu yüzden headless çalışır.
##
##     godot --headless --path . res://tests/smoke_test.tscn
##
## Hata varsa çıkış kodu 1 olur, böylece CI'ya da takılabilir.

const ARENA := "res://scenes/levels/test_arena.tscn"

var _arena: Node = null
var _player: Player = null
var _dummy: Dummy = null
## Oyuncunun sahnedeki başlangıç konumu, hiçbir test onu oynatmadan önce.
var _spawn: Vector2 = Vector2.ZERO

## Kuklanın beyazlamasının tepe noktası. Her fizik karesinde örnekliyoruz,
## çünkü tween onu 0.09 saniyede geri alıyor.
var _max_flash: float = 0.0
## Oyuncunun ulaştığı en yüksek nokta (y küçüldükçe yukarı).
var _min_y: float = INF


func _ready() -> void:
	# Kayıttaki eşyalar ve seviyeler hasar sayılarını değiştirirdi; temiz
	# bir oyunla, ayrı bir kayıt klasöründe başlıyoruz.
	isolate_save()
	_arena = load(ARENA).instantiate()
	add_child(_arena)
	_player = _arena.get_node(^"Player") as Player
	_dummy = _arena.get_node(^"Dummy") as Dummy
	if _player != null:
		_spawn = _player.global_position
	# Bu test oyuncunun mekaniğini ölçüyor; arenadaki düşmanlar araya girip
	# vurmasın diye kaldırılıyor. Düşmanların kendi testi enemy_test.
	for enemy in get_tree().get_nodes_in_group(Enemy.GROUP):
		enemy.queue_free()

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
	await _test_jump_reach()
	await _test_dash()
	await _test_combo()
	await _test_attack_hold()
	await _test_fall_respawn()
	await _test_input_queue_chains_combo()
	await _test_lifesteal()
	await _test_attack_speed()
	await _test_hazard_death()
	await _test_potion()
	await _test_rest_at_shrine()

	await _step(1)
	finish()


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


## Platformlar çift zıplamanın erişiminde mi? Eskiden 150 ve 250 piksel
## yükseklikteydiler, erişim ise 126'ydı: üstteki kuklalara çıkmak
## imkânsızdı.
##
## Ölçerken tuşu BASILI TUTMAK şart. Bırakmak jump_cut'ı devreye sokup
## yükselişi %45'e kesiyor, o yüzden dokunarak zıplamak erişimin yarısını
## bile vermiyor.
func _test_jump_reach() -> void:
	await _wait_until(func() -> bool: return _player.is_on_floor(), 180)
	await _step(10)

	var floor_y := _player.global_position.y
	_min_y = floor_y

	Input.action_press(&"jump")
	await _step(3)
	await _wait_until(func() -> bool: return _player.velocity.y >= 0.0, 120)

	# Tepede bırak ve hemen tekrar bas. Dikey hız sıfıra yakın olduğu için
	# kesme de kayba yol açmıyor; ikinci zıplama tam yükseklikten başlıyor.
	Input.action_release(&"jump")
	await _step(1)
	Input.action_press(&"jump")
	await _step(3)
	await _wait_until(func() -> bool: return _player.velocity.y >= 0.0, 120)
	Input.action_release(&"jump")

	var reach := floor_y - _min_y
	var left := _arena.get_node(^"World/PlatformLeft") as Node2D
	var right := _arena.get_node(^"World/PlatformRight") as Node2D
	var need_left := floor_y - left.global_position.y
	var need_right := left.global_position.y - right.global_position.y
	_check("çift zıplama zeminden soldaki platforma yetiyor",
		reach > need_left,
		"erişim=%.0f piksel, gereken=%.0f" % [reach, need_left])
	_check("soldaki platformdan sağdakine de yetiyor",
		reach > need_right,
		"erişim=%.0f piksel, gereken=%.0f" % [reach, need_right])

	await _wait_until(func() -> bool: return _player.is_on_floor(), 180)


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
	var player_x := _player.global_position.x
	# Her hasar olayını ayrı ayrı sayıyoruz: çift hasar buradan yakalanır.
	# Vuruş anındaki konumu da not ediyoruz; aradaki farklar her vuruşun
	# kuklayı ne kadar ittiğini veriyor.
	var hit_count := [0]
	var push_x: Array[float] = []
	var on_hit := func(_c: int, _m: int) -> void:
		hit_count[0] += 1
		push_x.append(_dummy.global_position.x)
	_dummy.health_changed.connect(on_hit)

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
	# Vuruşta karakter öne atılmıyor ama ayağını yere basıp milimlik bir
	# adım atıyor: üç vuruşun toplamı 6–24 piksel, yönü baktığı taraf.
	var step := (_player.global_position.x - player_x) * float(_player.facing)
	_check("duran karakter her vuruşta milimlik bir adım atıyor, öne atılmıyor",
		step >= 6.0 and step <= 24.0,
		"üç vuruşta öne kayma=%.1f piksel" % step)

	# Eskiden ilk iki vuruşun savrulması o kadar zayıftı ki kukla yerinde
	# duruyor, sadece finiş onu itiyordu.
	_dummy.health_changed.disconnect(on_hit)
	var gaps := PackedStringArray()
	var every_hit_pushes := push_x.size() >= 2
	for i in range(1, push_x.size()):
		var moved := push_x[i] - push_x[i - 1]
		gaps.append("%.1f" % moved)
		if moved < 3.0:
			every_hit_pushes = false
	_check("her vuruş kuklayı itiyor, sadece finiş değil",
		every_hit_pushes,
		"vuruşlar arası kayma: %s piksel" % ", ".join(gaps))


func _test_attack_hold() -> void:
	# Canı yükseltiyoruz: bu test kombonun kaç kez döndüğüne bakıyor,
	# kuklanın can dolum döngüsüne girmesi sayımı bozardı.
	_dummy.health = 100000
	_player.velocity = Vector2.ZERO
	_player.global_position = _dummy.global_position + Vector2(-40.0, 0.0)
	await _step(20)

	var hits := [0]
	var on_hit := func(_c: int, _m: int) -> void: hits[0] += 1
	_dummy.health_changed.connect(on_hit)

	# current_attack önceki testten attack_3 kalıyor, bu yüzden "animasyon
	# attack_3 oldu mu" diye beklemek ilk karede doğru döner ve hiçbir şey
	# ölçmez. Onun yerine basılı tutarken üç saniye boyunca hangi
	# animasyonları gördüğümüzü topluyoruz.
	var seen := {}
	var order := PackedStringArray()
	Input.action_press(&"attack")
	for _i in 180:
		await _step(1)
		if _state() == &"Attack":
			var anim := String(_player.current_attack.animation)
			seen[anim] = true
			if order.is_empty() or order[order.size() - 1] != anim:
				order.append(anim)
	Input.action_release(&"attack")
	_dummy.health_changed.disconnect(on_hit)

	var names := PackedStringArray(seen.keys())
	names.sort()
	_check("tuş basılı tutulunca üç vuruşun hepsi oynuyor",
		seen.has("attack_1") and seen.has("attack_2") and seen.has("attack_3"),
		"görülen: %s" % ", ".join(names))
	# Kombo üç vuruş; attack_3'ten sonra yeniden attack_1 görmek zincirin
	# bitip baştan başladığı anlamına geliyor. İsabet sayısına bakmıyoruz:
	# karakter öne atılmadığı için savrulan kukla ikinci turda menzilden
	# çıkabiliyor.
	var third := order.find("attack_3")
	_check("kombo bitince basılı tuş onu baştan başlatıyor",
		third >= 0 and order.find("attack_1", third) > third,
		"sıra: %s, hasar olayı=%d" % [" → ".join(order), hits[0]])

	await _wait_until(func() -> bool: return _state() != &"Attack", 120)


func _test_fall_respawn() -> void:
	_player.velocity = Vector2.ZERO
	var hp_before := GameState.health()
	var safe: Vector2 = _player._safe_position
	# Kampın zemini -900'de başlıyor; soluna ışınlayıp boşluğa bırakıyoruz.
	_player.global_position = Vector2(-1500.0, -200.0)
	await _step(15)
	_check("haritanın dışında düşmeye başladı",
		_player.global_position.y > -200.0 and _player.velocity.y > 0.0,
		"y=%.0f vy=%.0f" % [_player.global_position.y, _player.velocity.y])

	# Kill zone olmadan bu düşüş hiç bitmiyordu: ne ölüm ne geri dönüş.
	var back := await _wait_until(func() -> bool:
		return absf(_player.global_position.x - safe.x) < 5.0 \
			and _player.global_position.y < 50.0, 400)
	_check("düşen oyuncu son sağlam zemine geri döndü", back,
		"konum=(%.0f, %.0f), sağlam zemin=(%.0f, %.0f)" % [
			_player.global_position.x, _player.global_position.y,
			safe.x, safe.y])
	var loss := ceili(GameState.max_health() * _player.fall_damage)
	_check("düşmek canın %10'una mal oluyor",
		hp_before - GameState.health() == loss,
		"can %d -> %d, beklenen kayıp %d" % [hp_before, GameState.health(), loss])

	# İnişten sonra durum bir sonraki karede geçiyor, o yüzden hemen değil.
	await _wait_until(func() -> bool: return _player.is_on_floor(), 120)
	await _step(2)
	_check("geri doğduktan sonra yeniden kontrol edilebilir",
		_player.is_on_floor() and _state() != &"Fall",
		"durum=%s" % _state())


## Girdi kuyruğunun gerçekten işe yaradığını göstermenin dürüst yolu: aynı
## zamanlamayı bir kez kuyruksuz, bir kez kuyrukla denemek. Pencere
## açılmadan basılıp bırakılan saldırı kuyruksuz kaybolmalı, kuyrukla
## bir sonraki vuruşa bağlanmalı.
func _test_input_queue_chains_combo() -> void:
	var queue := _player.state_machine.input_queue
	var normal := queue.window(&"attack")

	queue.set_window(&"attack", 0.0)
	var without: Array = await _early_press_chains()
	queue.set_window(&"attack", normal)
	var with_queue: Array = await _early_press_chains()

	_check("ikinci basma gerçekten pencere açılmadan yapıldı",
		without[1] and with_queue[1])
	_check("kuyruk kapalıyken pencereden önce basılan saldırı kayboluyor",
		not without[0])
	_check("kuyrukla aynı basma bir sonraki vuruşa bağlanıyor",
		with_queue[0], "kuyruk=%.2f sn" % normal)


## Saldırıyı başlatır, kombo penceresi açılmadan bir kez daha basıp bırakır.
## [ikinci vuruşa bağlandı mı, basma pencere açılmadan mı bitti] döndürür.
func _early_press_chains() -> Array:
	await _reset_near_dummy()
	await _tap(&"attack")
	await _wait_until(func() -> bool: return _state() == &"Attack", 10)
	var closed_at_press := not _player.combo_window_open
	await _tap(&"attack", 1)
	var closed_at_release := not _player.combo_window_open
	var chained := await _wait_until(func() -> bool:
		return _player.current_attack != null \
			and _player.current_attack.animation == &"attack_2", 60)
	await _wait_until(func() -> bool: return _state() != &"Attack", 120)
	return [chained, closed_at_press and closed_at_release]


func _test_lifesteal() -> void:
	await _reset_near_dummy()
	GameState.collect("test/lifesteal_ring", 0, 0, &"kan_yuzugu")
	GameState.equip(&"kan_yuzugu", Ledger.SLOT_ACCESSORY_1)
	var rate := GameState.stats.value(StatId.LIFESTEAL)
	GameState.damage_player(50)
	var hp_before := GameState.health()

	var dealt := [0]
	var on_landed := func(packet: DamagePacket, _target: Node) -> void:
		dealt[0] += packet.dealt
	_player.hitbox.hit_landed.connect(on_landed)
	Input.action_press(&"attack")
	await _wait_until(func() -> bool:
		return _player.current_attack != null \
			and _player.current_attack.animation == &"attack_3", 120)
	Input.action_release(&"attack")
	await _wait_until(func() -> bool: return _state() != &"Attack", 120)
	_player.hitbox.hit_landed.disconnect(on_landed)

	var healed := GameState.health() - hp_before
	var expected := floori(dealt[0] * rate)
	_check("can çalma, zırhtan sonra düşen hasarın oranı kadar can veriyor",
		rate > 0.0 and dealt[0] > 0 and healed == expected,
		"düşen hasar=%d, oran=%%%d, iyileşme=%d, beklenen=%d" % [
			dealt[0], roundi(rate * 100.0), healed, expected])

	GameState.unequip(Ledger.SLOT_ACCESSORY_1)
	GameState.heal_player(GameState.max_health())


func _test_attack_speed() -> void:
	var slow := await _measure_combo_cycle()

	GameState.collect("test/bracelet_1", 0, 0, &"cevik_bilezik")
	GameState.collect("test/bracelet_2", 0, 0, &"cevik_bilezik")
	GameState.equip(&"cevik_bilezik", Ledger.SLOT_ACCESSORY_1)
	GameState.equip(&"cevik_bilezik", Ledger.SLOT_ACCESSORY_2)
	var speed := _player.attack_speed_scale()
	var fast := await _measure_combo_cycle()

	_check("iki bilezik saldırı hızını tavana getiriyor",
		is_equal_approx(speed, 1.5), "×%.2f" % speed)
	_check("en yüksek hızda bir kombo turu kısalıyor",
		fast.frames > 0 and fast.frames < slow.frames * 0.85,
		"%d kare -> %d kare" % [slow.frames, fast.frames])
	# Pencereler hızla birlikte daralıyor; tavanın sebebi hitbox penceresinin
	# taramaya yetecek kadar karede açık kalması.
	_check("en yüksek hızda üç vuruşun üçü de isabet ediyor",
		fast.hits == 3, "isabet=%d" % fast.hits)
	# Hit stop eskiden animasyonu 1.0'a geri koyuyordu; her isabet saldırı
	# hızını sıfırlardı.
	_check("hit stop bitince animasyon saldırı hızına dönüyor, 1.0'a değil",
		fast.speeds == [1.5], "görülen hızlar: %s" % str(fast.speeds))
	_check("bilezik yokken saldırılar normal hızda",
		slow.speeds == [1.0], "görülen hızlar: %s" % str(slow.speeds))

	GameState.unequip(Ledger.SLOT_ACCESSORY_1)
	GameState.unequip(Ledger.SLOT_ACCESSORY_2)


## Saldırı tuşunu basılı tutup bir tam kombo turunu (1. vuruşun başından
## bir sonraki 1. vuruşun başına kadar) ölçer.
func _measure_combo_cycle() -> Dictionary:
	await _reset_near_dummy()
	var hits := [0]
	var on_hit := func(_c: int, _m: int) -> void: hits[0] += 1
	_dummy.health_changed.connect(on_hit)

	var speeds := {}
	var frames := -1
	var cycle_hits := -1
	var saw_third := false
	var start := Engine.get_physics_frames()
	Input.action_press(&"attack")
	for _i in 300:
		await _step(1)
		if _state() != &"Attack" or _player.current_attack == null:
			continue
		var anim_name := _player.current_attack.animation
		if anim_name == &"attack_3":
			saw_third = true
		elif saw_third and anim_name == &"attack_1":
			frames = Engine.get_physics_frames() - start
			cycle_hits = hits[0]
			break
		if _player._hit_stop <= 0.0:
			speeds[snappedf(_player.anim.speed_scale, 0.01)] = true
	Input.action_release(&"attack")
	await _wait_until(func() -> bool: return _state() != &"Attack", 120)
	_dummy.health_changed.disconnect(on_hit)

	var seen := speeds.keys()
	seen.sort()
	return {"frames": frames, "hits": cycle_hits, "speeds": seen}


func _test_hazard_death() -> void:
	await _wait_until(func() -> bool: return _state() != &"Attack", 120)
	GameState.add_souls(1000 - GameState.souls())
	var lost := [-1]
	var spawn := [&""]
	var on_died := func(amount: int) -> void: lost[0] = amount
	var on_respawn := func(_path: String, spawn_id: StringName) -> void: spawn[0] = spawn_id
	GameState.player_died.connect(on_died)
	GameState.respawn_requested.connect(on_respawn)

	var spikes := _arena.get_node(^"World/Spikes") as Node2D
	_player.velocity = Vector2.ZERO
	_player.global_position = spikes.global_position
	var died := await _wait_until(func() -> bool: return lost[0] >= 0, 400)
	# Testte sahne değişmiyor: oyuncu hâlâ dikenin üstünde, hemen çekiyoruz.
	_player.global_position = _spawn
	_player.velocity = Vector2.ZERO
	GameState.player_died.disconnect(on_died)
	GameState.respawn_requested.disconnect(on_respawn)

	_check("diken canı bitirip ölümü tetikliyor", died)
	_check("ölüm ruhların %30'unu siliyor",
		lost[0] == 300 and GameState.souls() == 700,
		"kaybedilen=%d, kalan=%d" % [lost[0], GameState.souls()])
	_check("ölünce can doluyor",
		GameState.health() == GameState.max_health(),
		"can=%d/%d" % [GameState.health(), GameState.max_health()])
	_check("ölünce son tapınakta doğma isteniyor",
		spawn[0] == GameState.checkpoint.shrine_id, "istenen=%s" % spawn[0])
	var on_disk := Ledger.from_dict(SaveManager.read(SaveManager.LEDGER))
	_check("ceza diske hemen yazıldı: ölüp oyunu kapatmak geri almıyor",
		on_disk.souls == 700, "diskteki ruh=%d" % on_disk.souls)


func _test_potion() -> void:
	await _wait_until(func() -> bool:
		return _player.is_on_floor() and not _player.is_invulnerable() \
			and (_state() == &"Idle" or _state() == &"Run"), 120)
	var full := GameState.potions()
	await _tap(&"heal")
	_check("can doluyken iksir tuşu bir şey yapmıyor",
		GameState.potions() == full and _state() != &"Drink",
		"iksir=%d, durum=%s" % [GameState.potions(), _state()])

	GameState.damage_player(60)
	var hp := GameState.health()
	var heal := GameState.potion_heal_amount()
	await _tap(&"heal")
	_check("iksir içiliyor: can artıyor, bir şişe gidiyor",
		GameState.health() == hp + heal and GameState.potions() == full - 1,
		"can %d -> %d (+%d beklenen), iksir %d" % [hp, GameState.health(), heal, GameState.potions()])
	_check("içerken savunmasız: saldıramaz, atılamaz", _state() == &"Drink", "durum=%s" % _state())
	var done := await _wait_until(func() -> bool: return _state() != &"Drink", 60)
	_check("içme bitince kontrol geri geliyor", done, "durum=%s" % _state())


## Gerçek tapınağa yürüyüp E'ye basmak: kodu doğrudan çağırmak değil,
## oyuncunun yaptığını yapmak. Can azken ve iksir harcanmışken dinlenince
## ikisi de dolmalı.
func _test_rest_at_shrine() -> void:
	await _wait_until(func() -> bool: return _state() != &"Drink", 60)
	GameState.damage_player(40)
	await _wait_until(func() -> bool: return not _player.is_invulnerable() and _state() != &"Hurt", 120)
	GameState.drink_potion()
	var shrine := _arena.get_node(^"World/Shrine") as Shrine
	_player.velocity = Vector2.ZERO
	_player.global_position = shrine.global_position + Vector2(200.0, -10.0)
	await _step(10)
	_player.global_position = shrine.global_position + Vector2(0.0, -10.0)
	var inside := await _wait_until(func() -> bool: return shrine.player_inside, 30)
	var hp := GameState.health()
	var potions := GameState.potions()
	var rested := [false]
	var on_rest := func(_id: StringName) -> void: rested[0] = true
	GameState.rested.connect(on_rest)
	var menu := _arena.get_node(^"ShrineMenu") as ShrineMenu
	await _tap(&"interact")
	_check("tapınakta E'ye basınca Tapınak menüsü açılıyor, hemen dinlenilmiyor",
		inside and menu.is_open() and not rested[0],
		"içeride=%s, menü=%s, dinlendi=%s" % [inside, menu.is_open(), rested[0]])
	menu.rest_button().pressed.emit()
	await _step(2)
	GameState.rested.disconnect(on_rest)
	_check("menüde Dinlen'e basınca dinleniliyor, oyun devam ediyor",
		rested[0] and not menu.is_open() and not get_tree().paused,
		"dinlendi=%s, menü=%s" % [rested[0], menu.is_open()])
	_check("can azken dinlenince can doluyor",
		hp < GameState.max_health() and GameState.health() == GameState.max_health(),
		"can %d -> %d/%d" % [hp, GameState.health(), GameState.max_health()])
	_check("dinlenince iksirler doluyor",
		potions < GameState.max_potions() and GameState.potions() == GameState.max_potions(),
		"iksir %d -> %d/%d" % [potions, GameState.potions(), GameState.max_potions()])


# ---------------------------------------------------------------------------
# Yardımcılar
# ---------------------------------------------------------------------------

## Kuklayı arenadaki yerine, oyuncuyu da onun 40 piksel soluna koyar.
## Kuklanın canını bol tutuyoruz: dolma döngüsüne girip sayımı bozmasın.
## Önceki testlerin savrulmaları kuklayı dikenlere kadar itmesin diye her
## seferinde yerine geri alıyoruz.
func _reset_near_dummy() -> void:
	await _wait_until(func() -> bool:
		return _state() != &"Attack" and _state() != &"Dash", 120)
	_dummy.velocity = Vector2.ZERO
	_dummy.global_position = Vector2(200.0, 0.0)
	_dummy.health = 100000
	_player.velocity = Vector2.ZERO
	_player.set_facing(1)
	_player.current_attack = null
	_player.global_position = _dummy.global_position + Vector2(-40.0, 0.0)
	await _step(20)

func _state() -> StringName:
	var current := _player.state_machine.current_state
	return current.name if current != null else &"<yok>"


func _step(frames: int = 1) -> void:
	for _i in frames:
		await get_tree().physics_frame
		_max_flash = maxf(_max_flash, _dummy.visual.modulate.r)
		_min_y = minf(_min_y, _player.global_position.y)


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
