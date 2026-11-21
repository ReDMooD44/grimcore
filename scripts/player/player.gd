class_name Player
extends CharacterBody2D

## Gövde ve ortak zemin. Burada HANGİ DURUMDA olduğumuzu bilmiyoruz;
## o bilgi yalnızca StateMachine'de durur. İlerleme verisini (can, ruh,
## eşya) de sahiplenmiyor: GameState'ten okuyor, GameState'e bildiriyor.
## Bu yüzden her odada yeniden oluşması bir şey kaybettirmiyor.
##
## Player'ın dört işi var:
##   1. Durumların kullandığı ortak hareket parçalarını sunmak
##      (yerçekimi, yatay ivme, sürtünme, yön).
##   2. Klavyeyi okuyup durum makinesinin girdi kuyruğuna itmek. Durumlar
##      tuşları kuyruktan okuyor, Input'tan değil.
##   3. AnimationPlayer'ın method track'lerinin çağırdığı kancaları
##      barındırmak (anim_ ile başlayanlar).
##   4. Vuruşları ve aldığı hasarı GameState'e iletmek.

@export_group("Yatay hareket")
@export var max_speed: float = 330.0
@export var acceleration: float = 3200.0
@export var ground_friction: float = 3400.0
@export var air_friction: float = 1000.0
## Saldırı sırasında daha ağır bir sürtünme: vuruş yerinde kalsın.
@export var attack_friction: float = 1600.0

@export_group("Zıplama")
## Yükseklik = jump_velocity² / (2 * gravity). Şu değerlerle ~77 piksel,
## çift zıplamayla ~154. Platformlar buna göre yerleştirildi.
@export var jump_velocity: float = -520.0
## 1 = çift zıplama. 2 yaparsan üç zıplama olur, kod değişmez.
@export var max_air_jumps: int = 1
## Yerçekimi ve zıplama hızı birlikte yükseltildi: zıplama yüksekliği
## korunuyor ama havada geçen süre kısalıyor.
@export var gravity: float = 1750.0
@export var max_fall_speed: float = 1050.0
## Tuş bırakıldığında dikey hız bununla çarpılır: değişken zıplama yüksekliği.
@export_range(0.0, 1.0, 0.05) var jump_cut: float = 0.45
## Kenardan düştükten sonra zıplama hakkının açık kaldığı süre.
@export_range(0.0, 0.3, 0.01) var coyote_time: float = 0.10

@export_group("Dash")
@export var dash_speed: float = 620.0
## Tek uzunluk (~62 piksel): basılı tutmak dash'i uzatmıyor.
@export var dash_duration: float = 0.10
@export var dash_cooldown: float = 0.6

@export_group("Saldırı")
## Kombo sırası. Dizinin uzunluğu kombo uzunluğudur: dördüncü bir
## AttackData eklersen 4'lü kombo olur, Attack durumu değişmez.
@export var attacks: Array[AttackData] = []
## Açıkken saldırı tuşunu basılı tutmak komboyu kendiliğinden sürdürür
## ve bittiğinde baştan başlatır.
@export var attack_hold_repeats: bool = true

@export_group("Menzilli")
## Atıştan sonra kontrolün kilitli kaldığı süre. Bekleme süresi ayrı:
## o, kuşanılmış silahın RangedData.cooldown'u.
@export_range(0.05, 0.5, 0.01) var shoot_recovery: float = 0.18

@export_group("İksir")
## İçerken savunmasız kalınan süre. Can girer girmez doluyor.
@export_range(0.1, 1.5, 0.05) var drink_time: float = 0.5

@export_group("Hasar alma")
## Vurulunca kontrolün elden çıktığı ve geri savrulduğu süre.
@export_range(0.0, 1.0, 0.01) var hurt_duration: float = 0.22
## Vurulduktan sonra yeni vuruşların işlemediği süre. Olmasaydı iki
## düşmanın art arda gelen vuruşları ya da dikenin her teması canı bir
## anda bitirirdi.
@export_range(0.0, 2.0, 0.05) var invulnerable_time: float = 0.7

@export_group("Girdi kuyruğu")
## Basılan tuşun hatırlanma süreleri. Saldırınınki, en yüksek saldırı
## hızında daralan kombo penceresini kaçırmamak için 0.2 saniye.
@export_range(0.0, 0.5, 0.01) var attack_buffer_time: float = 0.20
@export_range(0.0, 0.3, 0.01) var jump_buffer_time: float = 0.12
@export_range(0.0, 0.3, 0.01) var dash_buffer_time: float = 0.10
@export_range(0.0, 0.3, 0.01) var shoot_buffer_time: float = 0.12
@export_range(0.0, 0.3, 0.01) var heal_buffer_time: float = 0.12

@export_group("Düşme")
## Çukura düşünce kaybedilen can (maksimum canın oranı). Ardından son
## sağlam zemine geri konulur.
@export_range(0.0, 1.0, 0.05) var fall_damage: float = 0.1

## Klavyeden okunup kuyruğa itilen eylemler.
const QUEUED_ACTIONS: Array[StringName] = [&"jump", &"attack", &"dash", &"shoot", &"heal"]
const PROJECTILE_SCENE: PackedScene = preload("res://scenes/combat/projectile.tscn")
## Güvenli konum için ayağın iki yanında da zemin aranan uzaklık.
const SAFE_MARGIN := 24.0

@onready var anim: AnimationPlayer = $AnimationPlayer
@onready var hitbox: Hitbox = $Hitbox
@onready var hurtbox: Hurtbox = $Hurtbox
@onready var visual: Node2D = $Visual
@onready var state_machine: StateMachine = $StateMachine

## -1 sol, +1 sağ.
var facing: int = 1
var air_jumps_left: int = 0
## AnimationPlayer açıp kapatır; Attack durumu okur.
var combo_window_open: bool = false
## Attack durumu ayarlar; hitbox ve lunge kancaları okur.
var current_attack: AttackData = null

var _coyote: float = 0.0
var _dash_cd: float = 0.0
var _hit_stop: float = 0.0
## AnimationPlayer'ın olması gereken hızı. Hit stop onu geçici olarak 0'a
## çekiyor ve bitince buraya döndürüyor. Eskiden 1.0'a döndürüyordu;
## saldırı hızı gelince her isabetli vuruş o hızı sessizce sıfırlardı.
var _anim_speed: float = 1.0
var _hurt_tween: Tween = null
var _invulnerable: float = 0.0
var _shoot_cd: float = 0.0
## Kalkan kalkıkken kalkış anından bu yana geçen süre; inikken -1.
var _guard_time: float = -1.0
var _shield_visual: Polygon2D = null
## Son sağlam zemin: çukura düşünce buraya dönülür.
var _safe_position: Vector2 = Vector2.ZERO
var _grounded_time: float = 0.0

## Yanma ve zehir. Tikler dokunulmazlığı delip geçer ve sersemletmez.
var status: StatusEffects = null
## Zehirli suyun içinde 1'den küçük: yatay hız bununla çarpılıyor, zıplama
## zayıflıyor. Suyu PoisonWater ayarlıyor. Dash etkilenmiyor (kaçış hakkı).
var water_slow: float = 1.0

## Bir vuruş kalkanla karşılandı. perfect: tam zamanında, hasarsız.
signal blocked(perfect: bool)


func _ready() -> void:
	air_jumps_left = max_air_jumps
	hitbox.hit_landed.connect(_on_hit_landed)
	hurtbox.hit_taken.connect(_on_hurt)
	status = StatusEffects.new()
	status.name = &"StatusEffects"
	add_child(status)
	status.ticked.connect(_on_status_tick)
	_build_shield_visual()
	_apply_camera_limits()

	var queue := state_machine.input_queue
	queue.set_window(&"attack", attack_buffer_time)
	queue.set_window(&"jump", jump_buffer_time)
	queue.set_window(&"dash", dash_buffer_time)
	queue.set_window(&"shoot", shoot_buffer_time)
	queue.set_window(&"heal", heal_buffer_time)

	# Durum makinesini burada başlatıyoruz, kendi _ready'sinde değil:
	# o sırada yukarıdaki @onready alanları henüz atanmamış olurdu.
	state_machine.start()
	# Bekleyen bir doğma noktası varsa (oyun yüklendi, dinlenildi, ölündü)
	# oraya yerleş.
	GameState.place_player(self)
	_safe_position = global_position


func _physics_process(delta: float) -> void:
	_tick_timers(delta)
	_read_input(delta)

	# Vuruş donması: kimse hareket etmiyor, animasyon da duruyor.
	if _hit_stop > 0.0:
		return

	# Sıra önemli: önce durumlar hızı ayarlar, sonra gövde hareket eder.
	state_machine.physics_update(delta)
	move_and_slide()

	if is_on_floor():
		air_jumps_left = max_air_jumps
		_coyote = coyote_time
		_grounded_time += delta
		# Kısa bir süre sabit zeminde durduysak burası sağlam zemin. Düşen
		# ya da hareketli platform sayılmaz: düşünce oraya dönmek boşluğa
		# dönmek olurdu.
		if _grounded_time >= 0.25 and _on_stable_ground():
			_safe_position = global_position
	else:
		_grounded_time = 0.0


## Bastığımız gövde sabit mi: düşen platform, hareketli platform ya da
## unsafe_ground grubundaki bir şey değil. Dururken kaydırma çarpışması
## olmayabiliyor (zemine yapışma), bu yüzden ayağın altına kısa ışınlar:
## ortada ve iki yanda SAFE_MARGIN uzakta. Hepsi sabit zemine değmeli;
## biri boşa giderse kenardayız ve oraya geri doğan oyuncu hemen yine
## düşerdi.
func _on_stable_ground() -> bool:
	var space := get_world_2d().direct_space_state
	for dx in [-SAFE_MARGIN, 0.0, SAFE_MARGIN]:
		var query := PhysicsRayQueryParameters2D.create(global_position + Vector2(dx, -4.0),
			global_position + Vector2(dx, 10.0), collision_mask, [get_rid()])
		var hit := space.intersect_ray(query)
		if hit.is_empty():
			return false
		var body := hit.collider as Node
		while body != null and not (body is Window):
			if body is FallingPlatform or body is MovingPlatform or body.is_in_group(&"unsafe_ground"):
				return false
			body = body.get_parent()
	return true


func _tick_timers(delta: float) -> void:
	_coyote = maxf(_coyote - delta, 0.0)
	_dash_cd = maxf(_dash_cd - delta, 0.0)
	_shoot_cd = maxf(_shoot_cd - delta, 0.0)
	if _guard_time >= 0.0:
		_guard_time += delta

	if _hit_stop > 0.0:
		_hit_stop = maxf(_hit_stop - delta, 0.0)
		if _hit_stop == 0.0:
			anim.speed_scale = _anim_speed

	# Dokunulmazken yanıp sönme. Kök düğümün saydamlığıyla yapılıyor;
	# Visual'ın rengi hasar ve kritik parlamalarına ayrılmış.
	if _invulnerable > 0.0:
		_invulnerable = maxf(_invulnerable - delta, 0.0)
		modulate.a = 1.0 if _invulnerable == 0.0 or fmod(_invulnerable, 0.12) > 0.06 else 0.35


func _read_input(delta: float) -> void:
	var queue := state_machine.input_queue
	# Hit stop sırasında kuyruğun saati durur: donma anında basılan tuş
	# eskimeden donmanın bitmesini bekler.
	queue.paused = _hit_stop > 0.0
	queue.tick(delta)
	# Portal geçişi sırasında kontrol kilitli: hiçbir tuş okunmuyor.
	var locked := GameState.is_traveling()
	for action in QUEUED_ACTIONS:
		if not locked and Input.is_action_just_pressed(action):
			queue.press(action)
		queue.set_held(action, not locked and Input.is_action_pressed(action))


# ---------------------------------------------------------------------------
# Durumların kullandığı ortak parçalar
# ---------------------------------------------------------------------------

## Yerde miyiz, ya da kenardan düşmemizin üzerinden az mı geçti?
func has_ground_jump() -> bool:
	return is_on_floor() or _coyote > 0.0


func consume_coyote() -> void:
	_coyote = 0.0


func can_dash() -> bool:
	return _dash_cd <= 0.0


func start_dash_cooldown() -> void:
	_dash_cd = dash_cooldown


## Kuşanılmış menzilli silahın ayarları; yan elde kalkan varsa ya da boşsa null.
func ranged_weapon() -> RangedData:
	var item := GameState.equipped_in(Ledger.SLOT_OFFHAND)
	return item.ranged if item != null else null


## Kuşanılmış kalkanın ayarları; yan elde menzilli silah varsa ya da boşsa null.
func shield() -> ShieldData:
	var item := GameState.equipped_in(Ledger.SLOT_OFFHAND)
	return item.shield if item != null else null


func is_guarding() -> bool:
	return _guard_time >= 0.0


func raise_shield() -> void:
	_guard_time = 0.0
	var data := shield()
	if data != null:
		_shield_visual.color = data.color
	_shield_visual.visible = true


func lower_shield() -> void:
	_guard_time = -1.0
	_shield_visual.visible = false


## Bu vuruşu kalkan karşılar mı? Kalkan kalkık, vuran bir düşman (tuzak
## değil) ve önümüzde.
func _blocks(packet: DamagePacket) -> bool:
	if not is_guarding() or shield() == null:
		return false
	var source := packet.source as Node2D
	if source == null:
		return false
	var side := signf(source.global_position.x - global_position.x)
	return side == 0.0 or int(side) == facing


func can_shoot() -> bool:
	return _shoot_cd <= 0.0 and ranged_weapon() != null


## Mermileri çıkarır ve bekleme süresini başlatır. Birden fazla mermi
## varsa yelpaze gibi eşit aralıklarla açılırlar.
func shoot() -> void:
	var data := ranged_weapon()
	if data == null:
		return
	_shoot_cd = data.cooldown
	var muzzle := global_position + Vector2(facing * 18.0, -24.0)
	for i in data.count:
		var t := 0.0 if data.count == 1 else float(i) / float(data.count - 1) - 0.5
		var projectile := PROJECTILE_SCENE.instantiate() as Projectile
		get_parent().add_child(projectile)
		projectile.global_position = muzzle
		projectile.launch(data, facing, deg_to_rad(data.spread_degrees) * t,
			GameState.stats, GameState.rng)
		projectile.hit_landed.connect(_on_projectile_hit)


## -1, 0 veya +1.
func input_direction() -> int:
	if GameState.is_traveling():
		return 0
	return int(signf(Input.get_axis(&"move_left", &"move_right")))


func apply_gravity(delta: float, scale: float = 1.0) -> void:
	velocity.y = minf(velocity.y + gravity * scale * delta, max_fall_speed)


func apply_horizontal(delta: float, dir: int, speed_scale: float = 1.0) -> void:
	if dir == 0:
		apply_friction(delta, ground_friction if is_on_floor() else air_friction)
		return
	set_facing(dir)
	velocity.x = move_toward(velocity.x, dir * max_speed * speed_scale * water_slow,
		acceleration * delta)


## Odanın kökündeki metadata/camera_limits (Rect2i) kamerayı odanın içinde
## tutar: kısmın dışı, boşluk görünmesin. Yoksa kamera sınırsız.
func _apply_camera_limits() -> void:
	var room := owner
	var camera := get_node_or_null(^"Camera2D") as Camera2D
	if room == null or camera == null or not room.has_meta(&"camera_limits"):
		return
	var limits: Rect2i = room.get_meta(&"camera_limits")
	camera.limit_left = limits.position.x
	camera.limit_top = limits.position.y
	camera.limit_right = limits.end.x
	camera.limit_bottom = limits.end.y


## Zıplamanın dikey hızı. Suyun içinde zayıf.
func jump_strength() -> float:
	return jump_velocity * (1.0 if water_slow >= 1.0 else 0.75)


func apply_friction(delta: float, amount: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, amount * delta)


func set_facing(dir: int) -> void:
	if dir == 0 or dir == facing:
		return
	facing = dir
	visual.scale.x = absf(visual.scale.x) * dir


## Saldırı animasyonlarının hız çarpanı: 1 + saldırı hızı statı. Bütün
## vuruş hızlanıyor; hitbox ve kombo penceresi animasyon anahtarı olduğu
## için onlar da kendiliğinden ölçekleniyor.
func attack_speed_scale() -> float:
	return 1.0 + GameState.stats.value(StatId.ATTACK_SPEED)


## Animasyonun olması gereken hızını ayarlar. Hit stop sürüyorsa hemen
## uygulanmaz, donma bitince bu hıza dönülür.
func set_anim_speed(speed: float) -> void:
	_anim_speed = speed
	if _hit_stop <= 0.0:
		anim.speed_scale = speed


func start_hit_stop(duration: float) -> void:
	if duration <= 0.0:
		return
	_hit_stop = maxf(_hit_stop, duration)
	anim.speed_scale = 0.0


# ---------------------------------------------------------------------------
# AnimationPlayer method track kancaları
#
# Zamanlamanın tamamı resources/animations/player_anims.tres içinde.
# Bir vuruşu erkene almak için kodu değil, animasyondaki anahtarı kaydır.
# ---------------------------------------------------------------------------

func anim_hitbox_on() -> void:
	if current_attack != null:
		hitbox.activate(current_attack, facing, GameState.stats, GameState.rng)


func anim_hitbox_off() -> void:
	hitbox.deactivate()


## Kombo penceresini açar/kapatır. Pencere açıkken istenen saldırı bir
## sonraki vuruşa bağlanır; kapandıktan sonra basılan yok sayılır.
func anim_combo_window(open: bool) -> void:
	combo_window_open = open


## Vuruş anı. Oyuncunun vuruşlarında lunge_speed küçük (120–150): karakter
## öne atılmıyor, attack_friction ile birkaç pikselde duran milimlik bir
## adım atıyor (üç vuruşta ~13 px). Koşudan kalan kaymayı da kesiyor.
func anim_lunge() -> void:
	if current_attack != null:
		velocity.x = facing * current_attack.lunge_speed


# ---------------------------------------------------------------------------
# Vuruş ve hasar
# ---------------------------------------------------------------------------

## Vuruş donmasını artık GameFeel'in HitStop'u yapıyor (bütün dünya,
## Engine.time_scale); oyuncunun kendi donması burada başlatılmıyor.
func _on_hit_landed(packet: DamagePacket, _target: Node) -> void:
	GameState.apply_lifesteal(packet.dealt)


## Vuruş sonrası kısa dokunulmazlık ya da portal geçişi.
func is_invulnerable() -> bool:
	return _invulnerable > 0.0 or GameState.is_traveling()


## Mermi isabetleri de can çalmaya sayılıyor. Hit stop yok: atış uzaktan,
## oyuncunun elinde bir darbe hissi olmamalı.
func _on_projectile_hit(packet: DamagePacket, _target: Node) -> void:
	GameState.apply_lifesteal(packet.dealt)


## Gelen vuruş: önce zırh, sonra kalkan, en son yanma ve zehir.
func _on_hurt(packet: DamagePacket) -> void:
	if is_invulnerable():
		packet.dealt = 0
		return
	var amount := CombatMath.mitigate(packet.amount, GameState.stats.value(StatId.ARMOR), 0.0)
	var guarded := _blocks(packet)
	var perfect := false
	if guarded:
		var data := shield()
		perfect = _guard_time <= data.perfect_window
		amount = 0 if perfect else roundi(amount * (1.0 - data.block_reduction))
	packet.dealt = GameState.damage_player(amount) if amount > 0 else 0
	if GameState.health() <= 0:
		return
	_apply_status(packet, float(amount))

	if guarded:
		# Bloklanan vuruş sersemletmez; yalnızca biraz geri iter.
		velocity.x = packet.knockback.x * shield().knockback_scale
		_flash_block(perfect)
		blocked.emit(perfect)
		return
	if packet.dealt <= 0:
		return
	_invulnerable = invulnerable_time
	_flash_hurt()
	# Vuruş canı bitirdiyse GameState ölümü çoktan başlattı; oda yeniden
	# yüklenecek, savrulmanın anlamı yok.
	if GameState.health() > 0:
		state_machine.transition_to(&"Hurt", {"knockback": packet.knockback})


## Vuruşun yanma ve zehri, oyuncunun dirençleri kadar azaltılmış.
func _apply_status(packet: DamagePacket, dealt: float) -> void:
	if dealt <= 0.0:
		return
	var stats := GameState.stats
	status.apply(StatusEffects.Kind.BURN,
		dealt * packet.burn * (1.0 - stats.value(StatId.BURN_RESIST)))
	status.apply(StatusEffects.Kind.POISON,
		dealt * packet.poison * (1.0 - stats.value(StatId.POISON_RESIST)))


## Vuruşsuz zehir (zehirli su): zehir direnci kadar azaltılıp havuza eklenir.
func take_poison(total: float) -> void:
	status.apply(StatusEffects.Kind.POISON,
		total * (1.0 - GameState.stats.value(StatId.POISON_RESIST)))


## Yanma ve zehir tiki: dokunulmazlığı yok sayar, sersemletmez. Portal
## geçişinde işlemez: geçişin ortasında ölmek, karartma meşgulken ölüm
## sahnesini kaybettirirdi.
func _on_status_tick(kind: StatusEffects.Kind, amount: int) -> void:
	if GameState.is_traveling():
		return
	GameState.damage_player(amount)
	if _hurt_tween != null and _hurt_tween.is_running():
		return
	visual.modulate = StatusEffects.COLORS[kind]
	_hurt_tween = create_tween()
	_hurt_tween.tween_property(visual, ^"modulate", Color.WHITE, 0.15)


## Çukura düştük (RespawnZone çağırır): biraz can kaybedip son sağlam
## zemine dönülür. Can biterse ölüm akışı başlar.
func fell_out() -> void:
	velocity = Vector2.ZERO
	GameState.damage_player(ceili(GameState.max_health() * fall_damage))
	if GameState.health() <= 0:
		return
	global_position = _safe_position
	_invulnerable = invulnerable_time
	state_machine.transition_to(&"Fall")
	var camera := get_node_or_null(^"Camera2D") as Camera2D
	if camera != null:
		camera.reset_smoothing()


func _flash_block(perfect: bool) -> void:
	_shield_visual.modulate = Color(4.0, 4.0, 4.0, 1.0) if perfect else Color(2.0, 2.0, 2.0, 1.0)
	create_tween().tween_property(_shield_visual, ^"modulate", Color.WHITE, 0.18)


func _build_shield_visual() -> void:
	_shield_visual = Polygon2D.new()
	_shield_visual.name = &"Shield"
	_shield_visual.polygon = PackedVector2Array([
		Vector2(12, -44), Vector2(22, -40), Vector2(22, -10), Vector2(12, -4)])
	_shield_visual.visible = false
	visual.add_child(_shield_visual)


func flash_heal() -> void:
	if _hurt_tween != null and _hurt_tween.is_running():
		_hurt_tween.kill()
	visual.modulate = Color(0.6, 3.0, 0.8, 1.0)
	_hurt_tween = create_tween()
	_hurt_tween.tween_property(visual, ^"modulate", Color.WHITE, 0.3)


func _flash_hurt() -> void:
	if _hurt_tween != null and _hurt_tween.is_running():
		_hurt_tween.kill()
	visual.modulate = Color(3.0, 0.6, 0.6, 1.0)
	_hurt_tween = create_tween()
	_hurt_tween.tween_property(visual, ^"modulate", Color.WHITE, 0.15)
