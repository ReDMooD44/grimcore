class_name PoisonWater
extends Area2D

## Çukurun dibindeki zehirli su. İçindeyken oyuncu yavaşlıyor, zıplaması
## zayıflıyor ve her yarım saniyede zehir birikiyor (zehir direnci süzer).
## Boğulma yok: çıkılabilir. Uyarısı görünür rengi ve kabarcıklar.
##
## Yüzey düğümün konumunda; su `size.y` kadar aşağı, `size.x` kadar yana
## (ortalı) uzanıyor.

const PLAYER_BODY_LAYER := 2
const TICK := 0.5

@export var size: Vector2 = Vector2(300.0, 80.0)
## Her yarım saniyede biriken zehir (dirençten önce).
@export var poison_per_tick: float = 3.0
## İçerideki oyuncunun hız çarpanı.
@export_range(0.1, 1.0, 0.05) var slow: float = 0.5

var _inside: Array[Player] = []
var _tick: float = TICK
var _bubbles: Array[Polygon2D] = []
var _t: float = 0.0


func _ready() -> void:
	collision_layer = 0
	collision_mask = PLAYER_BODY_LAYER
	monitorable = false
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = size
	shape.shape = rect
	shape.position = Vector2(0.0, size.y * 0.5)
	add_child(shape)
	var visual := Polygon2D.new()
	visual.color = Color(0.25, 0.65, 0.2, 0.6)
	var w := size.x * 0.5
	visual.polygon = PackedVector2Array([Vector2(-w, 0), Vector2(w, 0), Vector2(w, size.y),
		Vector2(-w, size.y)])
	add_child(visual)
	for i in 5:
		var bubble := Polygon2D.new()
		bubble.color = Color(0.6, 0.95, 0.4, 0.7)
		bubble.polygon = PackedVector2Array([Vector2(-3, 0), Vector2(0, -3), Vector2(3, 0), Vector2(0, 3)])
		bubble.position = Vector2(-w + size.x * (i + 0.5) / 5.0, 2.0)
		add_child(bubble)
		_bubbles.append(bubble)
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


func _physics_process(delta: float) -> void:
	_t += delta
	for i in _bubbles.size():
		_bubbles[i].position.y = 2.0 - absf(sin(_t * 2.0 + i * 1.3)) * 6.0
	if _inside.is_empty():
		return
	_tick -= delta
	if _tick > 0.0:
		return
	_tick += TICK
	for player in _inside:
		if is_instance_valid(player):
			player.take_poison(poison_per_tick)


func _on_body_entered(body: Node2D) -> void:
	var player := body as Player
	if player == null or _inside.has(player):
		return
	_inside.append(player)
	player.water_slow = slow
	if _inside.size() == 1:
		_tick = TICK


func _on_body_exited(body: Node2D) -> void:
	var player := body as Player
	if player == null:
		return
	_inside.erase(player)
	player.water_slow = 1.0


func _exit_tree() -> void:
	for player in _inside:
		if is_instance_valid(player):
			player.water_slow = 1.0
	_inside.clear()
