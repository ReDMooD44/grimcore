class_name FallingPlatform
extends AnimatableBody2D

## Üstüne basılınca titreyip düşen platform; bir süre sonra yerine gelir.
## Uyarısı titreme. Geri gelirken oyuncu eski yerindeyse (gövdesi
## platformun alanındaysa) bekler: oyuncunun içine doğmaz.
##
## Üst yüzey düğümün konumunda.

const PLAYER_BODY_LAYER := 2

@export var width: float = 120.0
@export var thickness: float = 20.0
@export var shake_time: float = 0.5
@export var respawn_time: float = 3.0

var _state: StringName = &"solid"
var _timer: float = 0.0
var _shape: CollisionShape2D = null
var _visual: Polygon2D = null
var _space: Area2D = null


func _ready() -> void:
	_shape = CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(width, thickness)
	_shape.shape = rect
	_shape.position = Vector2(0.0, thickness * 0.5)
	add_child(_shape)
	_visual = Polygon2D.new()
	_visual.color = Color(0.5, 0.42, 0.32)
	var w := width * 0.5
	_visual.polygon = PackedVector2Array([Vector2(-w, 0), Vector2(w, 0), Vector2(w - 6, thickness),
		Vector2(-w + 6, thickness)])
	add_child(_visual)
	var sensor := _make_area(Vector2(width - 8.0, 8.0), Vector2(0.0, -4.0))
	sensor.body_entered.connect(_on_stepped)
	_space = _make_area(Vector2(width, thickness), Vector2(0.0, thickness * 0.5))


func state() -> StringName:
	return _state


func _make_area(size: Vector2, offset: Vector2) -> Area2D:
	var area := Area2D.new()
	area.collision_layer = 0
	area.collision_mask = PLAYER_BODY_LAYER
	area.monitorable = false
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = size
	shape.shape = rect
	shape.position = offset
	area.add_child(shape)
	add_child(area)
	return area


func _on_stepped(body: Node2D) -> void:
	if _state == &"solid" and body is Player:
		_state = &"shaking"
		_timer = shake_time


func _physics_process(delta: float) -> void:
	match _state:
		&"shaking":
			_timer -= delta
			_visual.position = Vector2(sin(_timer * 70.0) * 2.0, 0.0)
			if _timer <= 0.0:
				_fall()
		&"fallen":
			_timer -= delta
			_visual.position.y += 240.0 * delta
			_visual.modulate.a = maxf(_visual.modulate.a - delta * 2.0, 0.0)
			if _timer <= 0.0 and _space.get_overlapping_bodies().is_empty():
				_restore()


func _fall() -> void:
	_state = &"fallen"
	_timer = respawn_time
	_shape.set_deferred(&"disabled", true)


func _restore() -> void:
	_state = &"solid"
	_shape.set_deferred(&"disabled", false)
	_visual.position = Vector2.ZERO
	_visual.modulate.a = 1.0
