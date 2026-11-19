class_name DamageNumbers
extends Node

## Oyuncu olmayan bir şeye düşen her isabette, isabetin biraz üstünde bir
## DamageNumber çıkarır. Sayılar o anki sahneye ekleniyor: sahne değişince
## onlar da gidiyor.

const SCENE := preload("res://scenes/feel/damage_number.tscn")
## Sayının isabet noktasının (ayak) ne kadar üstünde başladığı.
const ABOVE := 64.0


func _ready() -> void:
	FeelEvents.enemy_hit.connect(_on_enemy_hit)


func _on_enemy_hit(at: Vector2, dealt: int, crit: bool, _heavy: bool, _by_player: bool) -> void:
	var scene := get_tree().current_scene
	if scene == null:
		return
	var number := SCENE.instantiate() as DamageNumber
	number.position = at + Vector2(randf_range(-14.0, 14.0), -ABOVE)
	scene.add_child(number)
	number.setup(dealt, crit)
