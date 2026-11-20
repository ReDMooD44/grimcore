extends TestKit

## Önizleme: oyuncuyu ve bütün düşmanları yan yana, gerçek çizimle dizip
## ekran görüntüsü alır (yalıtılmış kayıtla). Pencere açar:
##
##     godot --path . res://tests/preview/skin_shots.tscn -- <klasör>

const ROWS := [
	["z1_kemik_asker", "z1_kemik_okcu", "z1_magara_sicani", "z1_mahzen_bekcisi", "z2_pasli_sovalye", "z2_batik_ruh"],
	["z2_zipkinci", "z2_bogulmus_kral", "z3_kul_muhafizi", "z3_alev_cini", "z3_kul_buyucusu", "z3_kul_lordu"],
]


func _ready() -> void:
	isolate_save()
	var args := OS.get_cmdline_user_args()
	var out_dir: String = args[0] if not args.is_empty() else OS.get_user_data_dir()
	var world := Node2D.new()
	add_child(world)
	_floor(world, 0.0)
	_floor(world, 260.0)
	var player := load("res://scenes/player/player.tscn").instantiate() as Player
	player.position = Vector2(-5000.0, 0.0)
	world.add_child(player)
	(player.get_node(^"Camera2D") as Camera2D).enabled = false
	var camera := Camera2D.new()
	camera.position = Vector2(520.0, 90.0)
	camera.zoom = Vector2(1.0, 1.0)
	world.add_child(camera)
	camera.make_current()
	for row in ROWS.size():
		for i in ROWS[row].size():
			var enemy := load("res://scenes/enemies/enemy.tscn").instantiate() as Enemy
			enemy.data = load("res://data/enemies/%s.tres" % ROWS[row][i]) as EnemyData
			enemy.spawn_id = "preview/%s" % ROWS[row][i]
			enemy.position = Vector2(80.0 + i * 180.0, row * 260.0)
			world.add_child(enemy)
	await _frames(40)
	_save(out_dir + "/skins_enemies.png")
	# Oyuncu: duruş, saldırı, dash
	player.position = Vector2(500.0, -120.0)
	camera.position = Vector2(500.0, -160.0)
	camera.zoom = Vector2(2.5, 2.5)
	for child in world.get_children():
		if child is Enemy:
			child.queue_free()
	_floor(world, -120.0)
	await _frames(30)
	_save(out_dir + "/skins_player_idle.png")
	player.state_machine.transition_to(&"Attack")
	await _frames(8)
	_save(out_dir + "/skins_player_attack.png")
	get_tree().quit(0)


func _floor(world: Node2D, y: float) -> void:
	var body := StaticBody2D.new()
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(12000.0, 30.0)
	shape.shape = rect
	shape.position = Vector2(0.0, y + 15.0)
	body.add_child(shape)
	var visual := Polygon2D.new()
	visual.color = Color(0.3, 0.3, 0.36)
	visual.polygon = PackedVector2Array([Vector2(-6000, y), Vector2(6000, y), Vector2(6000, y + 30), Vector2(-6000, y + 30)])
	body.add_child(visual)
	world.add_child(body)


func _save(path: String) -> void:
	get_viewport().get_texture().get_image().save_png(path)
	print("kaydedildi: ", path)


func _frames(count: int) -> void:
	for _i in count:
		await get_tree().process_frame
