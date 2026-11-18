class_name Enemy
extends CharacterBody2D

## Saldıran, ölebilen gerçek düşman. Bütün sayılar EnemyData'dan geliyor;
## bir Kemik Asker ile bir Kül Lordu aynı sahne, farklı .tres.
##
## Davranış, oyuncununkiyle aynı StateMachine altyapısında:
##     Idle     oyuncuyu fark edene kadar bekler
##     Chase    yaklaşır; uçurum kenarında durur
##     Attack   uyarı (windup) -> vuruş (active) -> toparlanma (recovery)
##     Dead     ödül, kayıt, solup kaybolma
##
## Vurulmak durumu değiştirmiyor: saldıran düşman saldırısını bitiriyor,
## saldırmayan yalnızca geri savruluyor (boss'lar hiç savrulmuyor).
##
## Gövde bu durumların ortak parçalarını sunuyor (yerçekimi, yön, oyuncuyu
## bulma); hangi durumda olduğunu bilmiyor. Hasar alma ve ölüm ise dışarıdan
## gelen olaylar, bu yüzden geçişi burası başlatıyor.
##
## Ölüm kaydı: sıradan düşman Oturum'a yazılır, dinlenince geri gelir. Boss
## dinlenince ve ölünce gelmez, oyun yeniden açılınca gelir.

signal health_changed(current: int, maximum: int)
## Canı bittiği an. DefeatReward bunu dinleyip ruhu ve altını geçiriyor.
signal defeated(data: EnemyData)

const GROUP := &"enemies"
const PLAYER_GROUP := &"player"
## Oyuncuyu fark etmek için dikeyde en fazla bu kadar uzakta olmalı.
## Yoksa üstteki platformda duran oyuncunun altında boşuna bekler.
const VERTICAL_SIGHT := 110.0
const PROJECTILE_SCENE := preload("res://scenes/combat/enemy_projectile.tscn")

## Türün sayıları.
@export var data: EnemyData
## Bu düşmanın odadaki tekil kimliği ("arena/kemik_asker"). Ölümü bu
## kimlikle kaydediliyor; boş bırakılırsa ölümü hiç hatırlanmaz.
@export var spawn_id: String = ""
@export var gravity: float = 1750.0
@export var friction: float = 1800.0
## Ölünce solup kaybolma süresi.
@export var fade_time: float = 0.45
## 0'dan büyükse düşman boştayken doğduğu yerin ± bu kadar içinde devriye
## gezer (Patrol). Oyuncuyu görünce kovalar, bırakınca alanına döner.
@export var patrol_range: float = 0.0

@onready var visual: Node2D = $Visual
@onready var body_polygon: Polygon2D = $Visual/Body
@onready var telegraph: CanvasItem = $Visual/Telegraph
@onready var hurtbox: Hurtbox = $Hurtbox
@onready var hitbox: Hitbox = $Hitbox
@onready var ledge_check: RayCast2D = $LedgeCheck
@onready var health_bar: Node2D = $HealthBar
@onready var state_machine: StateMachine = $StateMachine

var health: int = 0
var max_health: int = 0
## -1 sol, +1 sağ.
var facing: int = -1
var is_dead: bool = false

var status: StatusEffects = null
## Devriyenin merkezi: doğduğu yer.
var home_x: float = 0.0
## Devriye beklemeleri için; spawn_id'den tohumlanıyor, her açılışta aynı.
var patrol_rng := RandomNumberGenerator.new()

var _flash_tween: Tween = null


func _enter_tree() -> void:
	add_to_group(GROUP)


func _ready() -> void:
	if data == null:
		push_error("Enemy '%s': data boş." % name)
		data = EnemyData.new()

	# Daha önce öldüyse hiç doğmuyor. Durum makinesi başlamadan çıkıyoruz.
	if _already_dead():
		queue_free()
		return

	max_health = data.max_health
	health = max_health
	home_x = global_position.x
	patrol_rng.seed = hash(spawn_id)
	_apply_look()
	status = StatusEffects.new()
	status.name = &"StatusEffects"
	add_child(status)
	status.ticked.connect(_on_status_tick)
	hurtbox.hit_taken.connect(_on_hit_taken)
	state_machine.start()
	health_changed.emit(health, max_health)


func _physics_process(delta: float) -> void:
	state_machine.physics_update(delta)
	move_and_slide()


# ---------------------------------------------------------------------------
# Durumların kullandığı ortak parçalar
# ---------------------------------------------------------------------------

func player() -> Node2D:
	return get_tree().get_first_node_in_group(PLAYER_GROUP) as Node2D


## Oyuncu algı menzilinde mi? range_scale, kovalamayı bırakma mesafesini
## fark etme mesafesinden biraz uzun tutmak için: eşikte gidip gelmesin.
func sees_player(range_scale: float = 1.0) -> bool:
	var target := player()
	if target == null:
		return false
	var offset := target.global_position - global_position
	return absf(offset.x) <= data.aggro_range * range_scale \
		and absf(offset.y) <= VERTICAL_SIGHT * data.body_scale


func in_attack_range() -> bool:
	var target := player()
	if target == null:
		return false
	var offset := target.global_position - global_position
	return absf(offset.x) <= data.attack_range and absf(offset.y) <= 60.0 * data.body_scale


func face_player() -> void:
	var target := player()
	if target != null:
		set_facing(1 if target.global_position.x >= global_position.x else -1)


func set_facing(dir: int) -> void:
	if dir == 0:
		return
	facing = dir
	visual.scale.x = absf(visual.scale.x) * dir
	ledge_check.position.x = absf(ledge_check.position.x) * dir


## Önümüz uçurum mu? Kovalarken kenardan düşmemek için.
func ledge_ahead() -> bool:
	ledge_check.force_raycast_update()
	return is_on_floor() and not ledge_check.is_colliding()


func apply_gravity(delta: float) -> void:
	velocity.y = minf(velocity.y + gravity * delta, 1200.0)


func apply_friction(delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, friction * delta)


## Saldırının uyarı anı: gövde aydınlanır, pençe görünür. Oyuncunun
## okuması gereken tek işaret bu, o yüzden belirgin olmalı.
func set_telegraph(on: bool) -> void:
	telegraph.visible = on
	body_polygon.color = data.color.lightened(0.35) if on else data.color


## Vuruş anı: hitbox açılır, düşman öne atılır.
func strike() -> void:
	if data.attack == null:
		push_warning("Enemy '%s': saldırısı (attack) tanımlı değil." % name)
		return
	hitbox.activate(data.attack, facing)
	velocity.x = facing * data.attack.lunge_speed


## Göz hizasından oyuncunun gövdesine dünya katmanında engel yok mu?
## Menzilli düşman duvarın arkasındakine atmasın.
func has_line_of_sight() -> bool:
	var target := player()
	if target == null:
		return false
	var query := PhysicsRayQueryParameters2D.create(_eye(), target.global_position + Vector2(0.0, -20.0), 1)
	query.exclude = [get_rid()]
	return get_world_2d().direct_space_state.intersect_ray(query).is_empty()


## Menzilli atış: göz hizasından oyuncuya doğru bir mermi.
func shoot_projectile() -> void:
	var target := player()
	if target == null:
		return
	var projectile := PROJECTILE_SCENE.instantiate() as EnemyProjectile
	var start := _eye() + Vector2(facing * 18.0, 0.0)
	projectile.launch(target.global_position + Vector2(0.0, -20.0) - start, data)
	projectile.position = start
	get_parent().add_child(projectile)


func _eye() -> Vector2:
	return global_position + Vector2(0.0, -22.0 * data.body_scale)


# ---------------------------------------------------------------------------
# Hasar ve ölüm
# ---------------------------------------------------------------------------

func _on_hit_taken(packet: DamagePacket) -> void:
	if is_dead:
		packet.dealt = 0
		return

	var dealt := mini(CombatMath.mitigate(packet.amount, data.armor, packet.armor_pen), health)
	packet.dealt = dealt
	health -= dealt
	health_changed.emit(health, max_health)
	_flash(Color(5.0, 3.6, 0.8, 1.0) if packet.is_crit else Color(5.0, 5.0, 5.0, 1.0))

	if health == 0:
		state_machine.transition_to(&"Dead")
		return
	apply_status(packet)
	# Vuruş düşmanın ne yaptığını kesmiyor. Saldırıyorsa saldırısını bitirir;
	# saldırmıyorsa yalnızca geri savrulur ve kovalamaya devam eder.
	if not is_attacking() and data.knockback_scale > 0.0:
		velocity = packet.knockback * data.knockback_scale


## Vuruşun yanma ve zehrini işletir: düşen canın packet.burn / poison katı,
## düşmanın direnci kadar azaltılmış.
func apply_status(packet: DamagePacket) -> void:
	if packet.dealt <= 0:
		return
	status.apply(StatusEffects.Kind.BURN, packet.dealt * packet.burn * (1.0 - data.burn_resist))
	status.apply(StatusEffects.Kind.POISON, packet.dealt * packet.poison * (1.0 - data.poison_resist))


func _on_status_tick(kind: StatusEffects.Kind, amount: int) -> void:
	if is_dead:
		return
	health = maxi(health - amount, 0)
	health_changed.emit(health, max_health)
	_flash(StatusEffects.COLORS[kind])
	if health == 0:
		status.clear()
		state_machine.transition_to(&"Dead")


func is_attacking() -> bool:
	var current := state_machine.current_state
	return current != null and current.name == &"Attack"


## Dead durumu çağırır. Ödül, kayıt ve solup kaybolma.
func die() -> void:
	is_dead = true
	status.clear()
	hitbox.deactivate()
	hurtbox.set_deferred(&"monitorable", false)
	set_telegraph(false)
	health_bar.visible = false

	defeated.emit(data)
	if spawn_id.is_empty():
		push_warning("Enemy '%s': spawn_id boş, ölümü kaydedilmedi." % name)
	elif data.is_boss:
		GameState.defeat_boss(spawn_id)
	else:
		GameState.register_kill(spawn_id)
	if data.completes_chapter > 0:
		GameState.complete_chapter(data.completes_chapter)

	var tween := create_tween()
	tween.tween_property(visual, ^"modulate:a", 0.0, fade_time)
	tween.tween_callback(queue_free)


func _already_dead() -> bool:
	if spawn_id.is_empty():
		return false
	if data.is_boss:
		return GameState.is_boss_defeated(spawn_id)
	return GameState.is_killed(spawn_id)


func _flash(color: Color) -> void:
	if _flash_tween != null and _flash_tween.is_running():
		_flash_tween.kill()
	visual.modulate = color
	_flash_tween = create_tween()
	_flash_tween.tween_property(visual, ^"modulate", Color.WHITE, 0.09)


## Türün rengini ve boyunu uygular. Çarpışma şekilleri sahnede paylaşılan
## kaynaklar; kopyalamadan büyütseydik bütün düşmanlar büyürdü.
func _apply_look() -> void:
	body_polygon.color = data.color
	visual.scale = Vector2.ONE * data.body_scale
	for shape_owner in [$CollisionShape2D, $Hurtbox/CollisionShape2D]:
		var shape_node := shape_owner as CollisionShape2D
		var rect := shape_node.shape.duplicate() as RectangleShape2D
		rect.size *= data.body_scale
		shape_node.shape = rect
		shape_node.position *= data.body_scale
	ledge_check.position.x *= data.body_scale
	health_bar.position.y *= data.body_scale
	set_facing(facing)
