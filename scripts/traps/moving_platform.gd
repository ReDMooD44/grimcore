class_name MovingPlatform
extends AnimatableBody2D

## Gidip gelen platform: başlangıç noktasıyla `travel` kadar ötesi arasında
## yumuşak bir salınım. Üstündeki oyuncuyu taşır (sync_to_physics).
## Üst yüzey düğümün konumunda.

@export var travel: Vector2 = Vector2(240.0, 0.0)
@export var period: float = 4.0
@export var phase: float = 0.0
@export var width: float = 140.0
@export var thickness: float = 20.0

var _origin: Vector2 = Vector2.ZERO
var _t: float = 0.0


func _ready() -> void:
	sync_to_physics = true
	_origin = position
	_t = phase
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(width, thickness)
	shape.shape = rect
	shape.position = Vector2(0.0, thickness * 0.5)
	add_child(shape)
	var visual := Polygon2D.new()
	visual.color = Color(0.42, 0.46, 0.5)
	var w := width * 0.5
	visual.polygon = PackedVector2Array([Vector2(-w, 0), Vector2(w, 0), Vector2(w, thickness),
		Vector2(-w, thickness)])
	add_child(visual)


func _physics_process(delta: float) -> void:
	_t += delta
	position = _origin + travel * (0.5 - 0.5 * cos(TAU * _t / period))
