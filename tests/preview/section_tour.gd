extends TestKit

## Önizleme: 12 kısmı baştan sona kamerayla gezer (her kısımdan eşit
## aralıklı SHOTS görüntü, geniş açı) ve boss kısımlarında oyuncuyu
## ölümsüz yapıp boss'un karşısına koyar, dövüşü birkaç karede çeker.
## Pencere açar:
##
##     godot --path . res://tests/preview/section_tour.tscn -- <klasör> [z1_s1 ...]

const ZONES_DIR := "res://scenes/levels/zones/"
const SHOTS := 6
const ZOOM := 0.5
const BOSS_FRAMES := 6

var _out: String = ""


func _ready() -> void:
	isolate_save()
	GameState.dev_invulnerable = true
	var args := OS.get_cmdline_user_args()
	_out = args[0] if not args.is_empty() else OS.get_user_data_dir()
	var only: Array = args.slice(1)
	for zone in ["z1", "z2", "z3"]:
		for part in ["s1", "s2", "s3", "s4"]:
			var id: String = "%s_%s" % [zone, part]
			if only.is_empty() or only.has(id):
				await _tour(id)
	get_tree().quit(0)


func _tour(id: String) -> void:
	var scene: Node2D = load(ZONES_DIR + id + ".tscn").instantiate()
	add_child(scene)
	await _frames(5)
	Atmosphere.apply(scene, ZoneLook.load_look(id.substr(0, 2)))
	var player := scene.get_node(^"Player") as Player
	var bounds := _bounds(scene)
	var camera := Camera2D.new()
	camera.zoom = Vector2(ZOOM, ZOOM)
	scene.add_child(camera)
	camera.make_current()
	for i in SHOTS:
		var x := lerpf(bounds.position.x + 600.0, bounds.end.x - 600.0, float(i) / float(SHOTS - 1))
		var floor_y := _floor_at(scene, x)
		# Oyuncu ve ışığı kameranın baktığı yerde olsun (karanlıkta görünmez kalmasın).
		player.global_position = Vector2(x, floor_y - 2.0)
		player.velocity = Vector2.ZERO
		camera.global_position = Vector2(x, floor_y - 260.0)
		camera.reset_smoothing()
		await _frames(25)
		_save("%s_%d" % [id, i])
	if id.ends_with("s4"):
		await _boss(scene, player, camera, id)
	scene.queue_free()
	await _frames(5)


func _boss(scene: Node, player: Player, camera: Camera2D, id: String) -> void:
	var boss: Enemy = null
	for node in scene.find_children("*", "Enemy", true, false):
		var enemy := node as Enemy
		if enemy.data != null and enemy.data.is_boss:
			boss = enemy
	if boss == null:
		print("boss yok: ", id)
		return
	camera.zoom = Vector2(1.0, 1.0)
	player.global_position = boss.global_position + Vector2(-220.0, -4.0)
	player.velocity = Vector2.ZERO
	for i in BOSS_FRAMES:
		camera.global_position = (player.global_position + boss.global_position) * 0.5 + Vector2(0.0, -120.0)
		camera.reset_smoothing()
		await _frames(30)
		_save("%s_boss_%d" % [id, i])
	print("%s boss=%s durum=%s can=%d" % [id, boss.data.resource_path.get_file(),
		boss.state_machine.current_state.name if boss.state_machine.current_state else &"-", boss.health])


## Sahnedeki zemin gövdelerinin kapladığı alan.
static func _bounds(scene: Node) -> Rect2:
	var rect := Rect2()
	var first := true
	for node in scene.find_children("*", "CollisionShape2D", true, false):
		var shape := node as CollisionShape2D
		if not (shape.get_parent() is StaticBody2D) or not (shape.shape is RectangleShape2D):
			continue
		var size: Vector2 = (shape.shape as RectangleShape2D).size
		var part := Rect2(shape.global_position - size * 0.5, size)
		rect = part if first else rect.merge(part)
		first = false
	return rect


## x'teki en üst zeminin yüksekliği (aşağı ışın); bulunamazsa 0.
func _floor_at(scene: Node2D, x: float) -> float:
	var query := PhysicsRayQueryParameters2D.create(Vector2(x, -4000.0), Vector2(x, 4000.0), 1)
	var hit := scene.get_world_2d().direct_space_state.intersect_ray(query)
	return (hit.position as Vector2).y if not hit.is_empty() else 0.0


func _save(name: String) -> void:
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_out, name])


func _frames(count: int) -> void:
	for _i in count:
		await get_tree().process_frame
