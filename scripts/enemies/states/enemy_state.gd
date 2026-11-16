class_name EnemyState
extends State

## Düşman durumlarının ortak tabanı: Enemy'ye kısa yol.

var enemy: Enemy = null


func _ready() -> void:
	enemy = owner as Enemy
	assert(enemy != null, "EnemyState bir Enemy sahnesinin içinde olmalı.")
