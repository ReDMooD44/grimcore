class_name PendulumBlade
extends Node2D

## Tavana asılı, sarkaç gibi sallanan bıçak. Sürekli görünür bir yay
## çiziyor: uyarısı kendisi. Geçmek için zamanlama.
##
## Açı = genlik × cos(2π (t + phase) / period): başlangıçta en geniş açıda.

@export var damage: int = 18
@export var period: float = 2.2
@export var amplitude_deg: float = 70.0
@export var length: float = 170.0
@export var phase: float = 0.0
@export var knockback: Vector2 = Vector2(240.0, -180.0)

var _t: float = 0.0
var _arm: Node2D = null
var _area: TrapDamage = null


func _ready() -> void:
	_t = phase
	var anchor := Polygon2D.new()
	anchor.color = Color(0.3, 0.29, 0.3)
	anchor.polygon = PackedVector2Array([Vector2(-10, -6), Vector2(10, -6), Vector2(10, 6),
		Vector2(-10, 6)])
	add_child(anchor)
	_arm = Node2D.new()
	add_child(_arm)
	var rod := Line2D.new()
	rod.width = 3.0
	rod.default_color = Color(0.35, 0.34, 0.36)
	rod.points = PackedVector2Array([Vector2.ZERO, Vector2(0, length - 14)])
	_arm.add_child(rod)
	var blade := Polygon2D.new()
	blade.color = Color(0.78, 0.8, 0.85)
	blade.polygon = PackedVector2Array([Vector2(-26, length - 14), Vector2(26, length - 14),
		Vector2(18, length + 4), Vector2(0, length + 10), Vector2(-18, length + 4)])
	_arm.add_child(blade)
	_area = TrapDamage.new()
	_area.damage = damage
	_area.knockback = knockback
	_area.source = self
	# Sallanan bıçak kalkanı geçer: kalkanla durulmaz, zamanlamayla geçilir.
	_area.blockable = false
	_area.set_rect(Vector2(40.0, 22.0), Vector2(0.0, length))
	_arm.add_child(_area)
	_apply_angle()


func _physics_process(delta: float) -> void:
	_t += delta
	_apply_angle()
	_area.strike()


func _apply_angle() -> void:
	_arm.rotation = deg_to_rad(amplitude_deg) * cos(TAU * _t / period)
