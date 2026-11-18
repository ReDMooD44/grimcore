class_name TrapDamage
extends Area2D

## Tuzakların hasar alanı. Yalnızca oyuncunun hurtbox'ını tarar (katman 6);
## düşmanlara vurmaz. strike() her çağrıldığında içerideki hurtbox'lara
## vurur; aynı hurtbox'a repeat_delay dolmadan ikinci kez vurmaz.
##
## Paketin kaynağı tuzağın kendisi (source): kalkan önden gelen ateşi ve
## oku karşılayabiliyor.

const PLAYER_HURTBOX_LAYER := 32

var damage: int = 10
var burn: float = 0.0
var poison: float = 0.0
## x: vurulanı kaynaktan uzağa iten hız, y: yukarı.
var knockback: Vector2 = Vector2(220.0, -160.0)
var repeat_delay: float = 0.8
var source: Node2D = null
## false: kalkan bu tuzağı karşılayamaz (paket kaynaksız gider). Savrulma
## yönü yine tuzağın konumundan.
var blockable: bool = true

var _cooldowns: Dictionary = {}


func _init() -> void:
	collision_layer = 0
	collision_mask = PLAYER_HURTBOX_LAYER
	monitorable = false


func set_rect(size: Vector2, offset: Vector2 = Vector2.ZERO) -> void:
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = size
	shape.shape = rect
	shape.position = offset
	add_child(shape)


func _physics_process(delta: float) -> void:
	for id in _cooldowns.keys():
		_cooldowns[id] = float(_cooldowns[id]) - delta
		if _cooldowns[id] <= 0.0:
			_cooldowns.erase(id)


func strike() -> void:
	for area in get_overlapping_areas():
		var hurtbox := area as Hurtbox
		if hurtbox == null:
			continue
		var id := hurtbox.get_instance_id()
		if _cooldowns.has(id):
			continue
		_cooldowns[id] = repeat_delay
		var origin := source if source != null else self as Node2D
		var packet := DamagePacket.new()
		packet.amount = damage
		packet.burn = burn
		packet.poison = poison
		packet.source = origin if blockable else null
		packet.direction = 1 if hurtbox.global_position.x >= origin.global_position.x else -1
		packet.knockback = Vector2(knockback.x * packet.direction, knockback.y)
		hurtbox.take_hit(packet)
