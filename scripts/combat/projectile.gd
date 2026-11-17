class_name Projectile
extends Area2D

## Menzilli silahın mermisi. Düz bir çizgide uçar; düşman hurtbox'ına
## değince vurur, duvara ya da zemine değince ya da menzili bitince yok olur.
##
## Hasar kılıçla aynı yoldan hesaplanıyor (CombatMath.make_packet): tapınakta
## alınan hasar, kritik ve zırh delme mermilere de işliyor.
##
## Hitbox'ın aksine burada area_entered kullanılıyor: mermi hareket ediyor ve
## hedefe her zaman dışarıdan giriyor, "zaten çakışırken açılma" sorunu yok.
## Yine de vurduklarını not ediyor; delen mermi aynı düşmanı iki kez vurmasın.

signal hit_landed(packet: DamagePacket, target: Node)

@onready var _shape: CollisionShape2D = $CollisionShape2D
@onready var _visual: Polygon2D = $Visual

var _attack: AttackData = null
var _stats: PlayerStats = null
var _rng: RandomNumberGenerator = null
var _direction: int = 1
var _velocity: Vector2 = Vector2.ZERO
var _range_left: float = 0.0
var _pierce_left: int = 0
var _hit: Array[int] = []


func _ready() -> void:
	area_entered.connect(_on_area_entered)
	body_entered.connect(_on_body_entered)


## Ağaca eklendikten sonra çağrılır. angle: yataydan sapma (radyan);
## yelpaze atışlarda her mermi farklı bir açıyla çıkıyor.
func launch(data: RangedData, direction: int, angle: float,
		stats: PlayerStats, rng: RandomNumberGenerator) -> void:
	_attack = data.attack
	_stats = stats
	_rng = rng
	_direction = direction
	_velocity = Vector2.RIGHT.rotated(angle) * data.projectile_speed
	_velocity.x *= direction
	rotation = _velocity.angle()
	_range_left = data.max_range
	_pierce_left = data.pierce

	var rect := RectangleShape2D.new()
	rect.size = data.size
	_shape.shape = rect
	var half := data.size / 2.0
	_visual.polygon = PackedVector2Array([
		Vector2(-half.x, -half.y), Vector2(half.x * 0.6, -half.y),
		Vector2(half.x, 0.0), Vector2(half.x * 0.6, half.y), Vector2(-half.x, half.y)])
	_visual.color = data.color


func _physics_process(delta: float) -> void:
	var step := _velocity * delta
	position += step
	_range_left -= step.length()
	if _range_left <= 0.0:
		queue_free()


func _on_area_entered(area: Area2D) -> void:
	var hurtbox := area as Hurtbox
	if hurtbox == null or _attack == null:
		return
	var id := hurtbox.get_instance_id()
	if _hit.has(id):
		return
	_hit.append(id)

	var packet := CombatMath.make_packet(_attack, _stats, _direction, _rng)
	hurtbox.take_hit(packet)
	hit_landed.emit(packet, hurtbox.owner)

	_pierce_left -= 1
	if _pierce_left < 0:
		queue_free()


func _on_body_entered(_body: Node2D) -> void:
	queue_free()
