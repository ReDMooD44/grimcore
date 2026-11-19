class_name ArenaGate
extends Node2D

## Kilitli arena (Grimvalor gibi). Oyuncu alanın ortasına girince, içeride
## canlı düşman varsa iki yanda tavana kadar uzanan duvarlar kapanır;
## düşmanların hepsi ölünce açılır ve arena Defter'e temizlendi diye yazılır
## (`arena/<arena_id>`, anında). Temizlenmiş arena bir daha hiç kapanmaz:
## dinlenince düşmanları geri gelse de duvarları açık (kısmın çıkışı bir kez
## açıldıysa açık kalmalı). Kapalıyken ölmek duvarları açar; bayrak yazılmaz.
##
## Düşmanlar sahnenin kökünde, öbürleri gibi duruyor; arena onları spawn
## kimlikleriyle (enemy_ids) buluyor. Çoktan öldürülmüş (sahneden kalkmış)
## olanlar ölü sayılır.
##
## Temizlenmemiş arenanın düşmanları duvarlar kapanana kadar uyuyor (işlenmiyor,
## vurulamıyor): yoksa kenardakiler oyuncuyu dışarıdan görüp arenanın dışına
## koşuyor, orada ölüyor ve arena hiç kapanmadan temizlenmiş sayılıyordu.
## Tetik alanı arenanın duvarlar arası tamamı.
##
## Düğümün konumu zeminin ortası; duvarlar ±width/2'de.

const PLAYER_BODY_LAYER := 2
const WORLD_LAYER := 1
const WALL_COLOR := Color(0.55, 0.22, 0.2, 0.9)

@export var arena_id: String = ""
@export var enemy_ids: PackedStringArray = []
@export var width: float = 900.0
@export var wall_height: float = 1400.0

signal cleared

var _closed: bool = false
var _walls: Array[StaticBody2D] = []
var _enemies: Array[Enemy] = []


func _ready() -> void:
	for side in [-1.0, 1.0]:
		var wall := StaticBody2D.new()
		wall.collision_layer = WORLD_LAYER
		wall.collision_mask = 0
		wall.position = Vector2(side * width * 0.5, 0.0)
		var shape := CollisionShape2D.new()
		var rect := RectangleShape2D.new()
		rect.size = Vector2(40.0, wall_height)
		shape.shape = rect
		shape.position = Vector2(0.0, -wall_height * 0.5)
		shape.disabled = true
		wall.add_child(shape)
		var visual := Polygon2D.new()
		visual.color = WALL_COLOR
		visual.polygon = PackedVector2Array([Vector2(-20, -wall_height), Vector2(20, -wall_height),
			Vector2(20, 0), Vector2(-20, 0)])
		wall.add_child(visual)
		wall.visible = false
		add_child(wall)
		_walls.append(wall)
	var trigger := Area2D.new()
	trigger.collision_layer = 0
	trigger.collision_mask = PLAYER_BODY_LAYER
	trigger.monitorable = false
	var area := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = Vector2(maxf(width - 60.0, 80.0), 600.0)
	area.shape = box
	area.position = Vector2(0.0, -300.0)
	trigger.add_child(area)
	trigger.body_entered.connect(_on_body_entered)
	add_child(trigger)
	GameState.player_died.connect(func(_lost: int) -> void:
		_open_walls()
		_sleep_enemies())
	_find_enemies.call_deferred()


func is_closed() -> bool:
	return _closed


## Temizlenmiş mi: bayrak var ya da kayıt bu kısmın ilerisinde.
func is_cleared() -> bool:
	if GameState.has_flag("arena/" + arena_id):
		return true
	return GameState.section_unlocked_by_progress(arena_id.get_slice("/", 0))


func _find_enemies() -> void:
	_enemies.clear()
	if not is_inside_tree():
		return
	for node in get_tree().get_nodes_in_group(Enemy.GROUP):
		var enemy := node as Enemy
		if enemy != null and enemy.spawn_id in enemy_ids:
			_enemies.append(enemy)
			enemy.defeated.connect(func(_data: EnemyData) -> void: _on_enemy_defeated())
	_sleep_enemies()


## Temizlenmemiş ve açık arenada düşmanlar uyur; kapanınca uyanır.
func _sleep_enemies() -> void:
	var asleep := not _closed and not is_cleared()
	for enemy in _enemies:
		if is_instance_valid(enemy) and not enemy.is_dead:
			enemy.process_mode = Node.PROCESS_MODE_DISABLED if asleep else Node.PROCESS_MODE_INHERIT


func _alive() -> int:
	var count := 0
	for enemy in _enemies:
		if is_instance_valid(enemy) and enemy.is_inside_tree() and not enemy.is_dead:
			count += 1
	return count


func _on_body_entered(body: Node2D) -> void:
	if not body is Player or _closed or is_cleared():
		return
	if _enemies.is_empty():
		_find_enemies()
	if _alive() > 0:
		_set_walls(true)


func _on_enemy_defeated() -> void:
	if _alive() > 0:
		return
	if not GameState.has_flag("arena/" + arena_id):
		GameState.set_flag("arena/" + arena_id)
	_open_walls()
	cleared.emit()


func _open_walls() -> void:
	if _closed:
		_set_walls(false)


func _set_walls(closed: bool) -> void:
	_closed = closed
	for wall in _walls:
		wall.visible = closed
		(wall.get_child(0) as CollisionShape2D).set_deferred(&"disabled", not closed)
	if closed:
		_sleep_enemies()
