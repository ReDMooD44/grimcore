extends TestKit

## Önizleme: her bölgeden bir kısmı gerçek çizimle açıp atmosferin ekran
## görüntüsünü alır (yalıtılmış kayıtla). Ekransız değil, pencere açar:
##
##     godot --path . res://tests/preview/atmosphere_shots.tscn -- <klasör>

const SHOTS := [
	["res://scenes/levels/zones/z1_s1.tscn", "z1", 900.0],
	["res://scenes/levels/zones/z2_s1.tscn", "z2", 900.0],
	["res://scenes/levels/zones/z3_s1.tscn", "z3", 900.0],
	["res://scenes/levels/test_arena.tscn", "kamp", 0.0],
]


func _ready() -> void:
	isolate_save()
	var args := OS.get_cmdline_user_args()
	var out_dir: String = args[0] if not args.is_empty() else OS.get_user_data_dir()
	for shot in SHOTS:
		var scene: Node = load(shot[0]).instantiate()
		add_child(scene)
		await _frames(5)
		var player := scene.get_node_or_null(^"Player") as Node2D
		if player != null and shot[2] != 0.0:
			player.global_position = Vector2(shot[2], player.global_position.y)
		Atmosphere.apply(scene, ZoneLook.load_look(shot[1]))
		await _frames(90)
		var warm_fps := Engine.get_frames_per_second()
		await _frames(150)
		print("ısınırken fps %d" % warm_fps)
		var image := get_viewport().get_texture().get_image()
		image.save_png("%s/atmos_%s.png" % [out_dir, shot[1]])
		print("kaydedildi: %s  fps %d  ışık %d" % [shot[1], Engine.get_frames_per_second(), Atmosphere.active_lights()])
		scene.queue_free()
		await _frames(5)
	get_tree().quit(0)


func _frames(count: int) -> void:
	for _i in count:
		await get_tree().process_frame
