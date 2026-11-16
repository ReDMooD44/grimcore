class_name Hazard
extends Area2D

## Dokunanın canını yakan alan: diken, lav, zehir. Oyuncunun canını ve
## ölüm akışını denemek için.
##
## Hitbox gibi her karede çakışan hurtbox'ları tarar, ama vuruşu bir
## kez değil, repeat_delay aralıklarla tekrarlar.

@export var damage: int = 25
## Aynı hedefi yeniden yakmadan önce beklenen süre.
@export var repeat_delay: float = 0.8

var _cooldowns: Dictionary = {}  # hurtbox kimliği -> kalan süre


func _physics_process(delta: float) -> void:
	for id in _cooldowns.keys():
		_cooldowns[id] = float(_cooldowns[id]) - delta
		if _cooldowns[id] <= 0.0:
			_cooldowns.erase(id)

	for area in get_overlapping_areas():
		var hurtbox := area as Hurtbox
		if hurtbox == null:
			continue
		var id := hurtbox.get_instance_id()
		if _cooldowns.has(id):
			continue
		_cooldowns[id] = repeat_delay
		var packet := DamagePacket.new()
		packet.amount = damage
		packet.direction = 1 if hurtbox.global_position.x >= global_position.x else -1
		hurtbox.take_hit(packet)
