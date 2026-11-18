class_name EnemyProjectile
extends Area2D

## Menzilli düşmanın mermisi: ok, zıpkın, ateş topu. Düz gider; oyuncunun
## hurtbox'ına çarpınca vurup kaybolur, duvara ya da zemine çarpınca ya
## da max_distance'ı aşınca kaybolur. Paketin kaynağı merminin kendisi:
## kalkan önden geleni karşılıyor.

const WORLD_LAYER := 1
const PLAYER_HURTBOX_LAYER := 32

var damage: int = 10
var burn: float = 0.0
var speed: float = 480.0
var max_distance: float = 700.0
var color: Color = Color(0.9, 0.85, 0.7, 1.0)
var knockback: Vector2 = Vector2(160.0, -100.0)

var _direction: Vector2 = Vector2.RIGHT
var _travelled: float = 0.0


func _init() -> void:
	collision_layer = 0
	collision_mask = WORLD_LAYER | PLAYER_HURTBOX_LAYER
	monitorable = false


## Atıştan önce, sahneye eklemeden çağrılır.
func launch(direction: Vector2, data: EnemyData) -> void:
	_direction = direction.normalized() if direction != Vector2.ZERO else Vector2.RIGHT
	damage = data.attack.damage if data.attack != null else damage
	burn = data.projectile_burn
	speed = data.projectile_speed
	color = data.projectile_color
	rotation = _direction.angle()


func _ready() -> void:
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(22.0, 6.0)
	shape.shape = rect
	add_child(shape)
	var visual := Polygon2D.new()
	visual.color = color
	visual.polygon = PackedVector2Array([Vector2(-11, -3), Vector2(6, -3), Vector2(12, 0),
		Vector2(6, 3), Vector2(-11, 3)])
	add_child(visual)
	area_entered.connect(_on_area_entered)
	body_entered.connect(func(_body: Node2D) -> void: queue_free())


func _physics_process(delta: float) -> void:
	var step := speed * delta
	position += _direction * step
	_travelled += step
	if _travelled >= max_distance:
		queue_free()


func _on_area_entered(area: Area2D) -> void:
	var hurtbox := area as Hurtbox
	if hurtbox == null or is_queued_for_deletion():
		return
	var packet := DamagePacket.new()
	packet.amount = damage
	packet.burn = burn
	packet.source = self
	packet.direction = 1 if _direction.x >= 0.0 else -1
	packet.knockback = Vector2(knockback.x * packet.direction, knockback.y)
	hurtbox.take_hit(packet)
	queue_free()
