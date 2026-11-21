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
## Vuruş kıvılcımının üstüne oynayan çizim (Gothicvania Magic Pack 9, CC0):
## 32x32'lik 8 kare yan yana. Dosya yoksa yalnızca parçacıklar.
const SPARK_SHEET := "res://art/fx/spark.png"
const SPARK_FRAME := 32
const SPARK_FPS := 30.0

var _spark_frames: SpriteFrames = null


func _ready() -> void:
	FeelEvents.enemy_hit.connect(func(at: Vector2, _dealt: int, _crit: bool, _heavy: bool, _by_player: bool) -> void:
		_add_spark(spawn(HIT_SPARK, at + BODY)))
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


func _add_spark(burst: ParticleBurst) -> void:
	if _spark_frames == null:
		if not ResourceLoader.exists(SPARK_SHEET):
			return
		var sheet := load(SPARK_SHEET) as Texture2D
		_spark_frames = SpriteFrames.new()
		_spark_frames.set_animation_loop(&"default", false)
		_spark_frames.set_animation_speed(&"default", SPARK_FPS)
		for i in sheet.get_width() / SPARK_FRAME:
			var atlas := AtlasTexture.new()
			atlas.atlas = sheet
			atlas.region = Rect2(i * SPARK_FRAME, 0, SPARK_FRAME, SPARK_FRAME)
			_spark_frames.add_frame(&"default", atlas)
	var sprite := AnimatedSprite2D.new()
	sprite.name = &"Spark"
	sprite.sprite_frames = _spark_frames
	sprite.rotation = randf() * TAU
	sprite.animation_finished.connect(sprite.queue_free)
	burst.add_child(sprite)
	sprite.play()
