class_name ParticleFx
extends Node

## FeelEvents olaylarında parçacık efektlerini GameFeel'in efekt katmanına
## ekler (karanlık tondan etkilenmez):
## vuruşta kıvılcım, dash ve yere inişte toz, düşman ölünce dağılma.
## Efektlerin görünüşü kendi sahnelerinde; burada yalnızca nereye ve ne
## zaman.

const HIT_SPARK := preload("res://scenes/feel/hit_spark.tscn")
const DUST := preload("res://scenes/feel/dust.tscn")
const DEATH_BURST := preload("res://scenes/feel/death_burst.tscn")
## İsabet ve ölüm noktası ayakta; efekt gövdenin ortasında çıksın.
const BODY := Vector2(0.0, -32.0)


func _ready() -> void:
	FeelEvents.enemy_hit.connect(func(at: Vector2, _dealt: int, _crit: bool, _heavy: bool, _by_player: bool) -> void:
		spawn(HIT_SPARK, at + BODY))
	FeelEvents.dash.connect(func(at: Vector2, dir: int) -> void:
		# Toz dash yönünün tersine savruluyor (sahnedeki yön +x).
		spawn(DUST, at, -1 if dir > 0 else 1))
	FeelEvents.landed.connect(func(at: Vector2) -> void: spawn(DUST, at))
	FeelEvents.enemy_died.connect(func(at: Vector2) -> void: spawn(DEATH_BURST, at + BODY))


func spawn(scene: PackedScene, at: Vector2, flip: int = 1) -> ParticleBurst:
	var host: Node = get_parent().overlay()
	var burst := scene.instantiate() as ParticleBurst
	burst.position = at
	burst.scale.x = float(flip)
	host.add_child(burst)
	return burst
