class_name ArrowLauncher
extends TimedTrap

## Kısmın bir ucundaki fırlatıcı. Aralıkla, kısmı boydan boya geçen bir ok
## atar; ok duvara ya da zemine çarpınca kaybolur. Uyarı: atıştan önce
## fırlatıcı yanıp söner. Geçmek için zıplama ya da kalkan.

const ARROW_SCENE := preload("res://scenes/traps/trap_arrow.tscn")

## 1: sağa atar, -1: sola.
@export var direction: int = 1
@export var arrow_speed: float = 520.0
@export var max_distance: float = 6000.0

var _body: Polygon2D = null


func _init() -> void:
	period = 2.0
	warn_time = 0.6
	active_time = 0.1
	damage = 12


func _build() -> void:
	_body = Polygon2D.new()
	_body.color = Color(0.4, 0.36, 0.3)
	_body.polygon = PackedVector2Array([Vector2(-14, -12), Vector2(14, -12), Vector2(14, 12),
		Vector2(-14, 12)])
	add_child(_body)


func _update(stage_name: StringName, p: float) -> void:
	if stage_name == &"warn":
		_body.modulate = Color(2.4, 1.6, 0.8) if int(p * 6.0) % 2 == 0 else Color.WHITE
	else:
		_body.modulate = Color.WHITE


func _on_fire() -> void:
	var arrow := ARROW_SCENE.instantiate() as TrapArrow
	arrow.damage = damage
	arrow.direction = direction
	arrow.speed = arrow_speed
	arrow.max_distance = max_distance
	arrow.position = position + Vector2(24.0 * direction, 0.0)
	get_parent().add_child(arrow)
