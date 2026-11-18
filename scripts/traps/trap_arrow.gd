class_name TrapArrow
extends Area2D

## Ok tuzağının oku. Düz gider; oyuncunun hurtbox'ına çarpınca vurup
## kaybolur, duvara ya da zemine çarpınca (dünya katmanı) kaybolur.
## Paketin kaynağı okun kendisi: kalkan önden geleni karşılıyor.

const WORLD_LAYER := 1
const PLAYER_HURTBOX_LAYER := 32

var damage: int = 12
var direction: int = 1
var speed: float = 520.0
var max_distance: float = 6000.0
var knockback: Vector2 = Vector2(180.0, -120.0)

var _travelled: float = 0.0


func _init() -> void:
	collision_layer = 0
	collision_mask = WORLD_LAYER | PLAYER_HURTBOX_LAYER
	monitorable = false


func _ready() -> void:
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(26.0, 4.0)
	shape.shape = rect
	add_child(shape)
	var visual := Polygon2D.new()
	visual.color = Color(0.85, 0.82, 0.7)
	visual.polygon = PackedVector2Array([Vector2(-13, -1.5), Vector2(8, -1.5), Vector2(13, 0),
		Vector2(8, 1.5), Vector2(-13, 1.5)])
	visual.scale.x = direction
	add_child(visual)
	area_entered.connect(_on_area_entered)
	body_entered.connect(func(_body: Node2D) -> void: queue_free())


func _physics_process(delta: float) -> void:
	var step := speed * delta
	position.x += step * direction
	_travelled += step
	if _travelled >= max_distance:
		queue_free()


func _on_area_entered(area: Area2D) -> void:
	var hurtbox := area as Hurtbox
	if hurtbox == null or is_queued_for_deletion():
		return
	var packet := DamagePacket.new()
	packet.amount = damage
	packet.source = self
	packet.direction = direction
	packet.knockback = Vector2(knockback.x * direction, knockback.y)
	hurtbox.take_hit(packet)
	queue_free()
