class_name FireStatue
extends TimedTrap

## Duvara gömülü bir baş; aralıkla yatay bir alev dili püskürtür. Alev açık
## kaldıkça yakar ve yanma bırakır. Uyarı: püskürtmeden önce ağız parlar.
## Geçmek için zamanlama, dash ya da kalkan.

## 1: sağa püskürtür, -1: sola.
@export var direction: int = 1
@export var flame_length: float = 140.0

var _head: Polygon2D = null
var _flame: Polygon2D = null
var _area: TrapDamage = null


func _init() -> void:
	period = 2.4
	warn_time = 0.5
	active_time = 0.9
	burn = 0.5


func _build() -> void:
	_head = Polygon2D.new()
	_head.color = Color(0.45, 0.42, 0.38)
	_head.polygon = PackedVector2Array([Vector2(-14, -22), Vector2(10 * direction, -18),
		Vector2(16 * direction, 0), Vector2(10 * direction, 18), Vector2(-14, 22)])
	add_child(_head)
	_flame = Polygon2D.new()
	_flame.color = Color(1.0, 0.55, 0.15, 0.9)
	var tip := flame_length * direction
	_flame.polygon = PackedVector2Array([Vector2(14 * direction, -8), Vector2(tip * 0.6, -18),
		Vector2(tip, 0), Vector2(tip * 0.6, 18), Vector2(14 * direction, 8)])
	_flame.visible = false
	add_child(_flame)
	_area = _make_damage()
	_area.repeat_delay = active_time + 0.05
	_area.set_rect(Vector2(flame_length, 32.0), Vector2(flame_length * 0.5 * direction, 0.0))


func _on_warn() -> void:
	_head.modulate = Color(2.2, 1.3, 0.6)


func _on_fire() -> void:
	_flame.visible = true


func _on_stop() -> void:
	_flame.visible = false
	_head.modulate = Color.WHITE


func _update(stage_name: StringName, p: float) -> void:
	if stage_name == &"warn":
		# Uyarı boyunca giderek parlayan ağız.
		_head.modulate = Color.WHITE.lerp(Color(2.6, 1.4, 0.5), p)
	elif stage_name == &"active":
		_flame.scale = Vector2(1.0, 0.85 + 0.15 * sin(p * 40.0))
		_area.strike()
