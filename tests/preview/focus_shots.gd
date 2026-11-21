extends TestKit

## Önizleme: bir kısımda Kemik Okçu'nun ve ok atarın yanına yakın çekim
## (oyuncu yanında, ışığı düşsün; ölümsüz). Pencere açar:
##
##     godot --path . res://tests/preview/focus_shots.tscn -- <klasör> [z1_s1]

var _out: String = ""


func _ready() -> void:
	isolate_save()
	GameState.dev_invulnerable = true
	var args := OS.get_cmdline_user_args()
	_out = args[0] if not args.is_empty() else OS.get_user_data_dir()
	var id: String = args[1] if args.size() > 1 else "z1_s1"
	var scene: Node2D = load("res://scenes/levels/zones/%s.tscn" % id).instantiate()
	add_child(scene)
	await _frames(5)
	Atmosphere.apply(scene, ZoneLook.load_look(id.substr(0, 2)))
	var player := scene.get_node(^"Player") as Player
	var archer: Node2D = null
	for node in scene.find_children("*", "Enemy", true, false):
		var enemy := node as Enemy
		if enemy.data != null and enemy.data.resource_path.ends_with("kemik_okcu.tres"):
			archer = enemy
			break
	var launcher := scene.find_children("*", "ArrowLauncher", true, false)
	var targets := []
	if archer != null:
		targets.append(["archer", archer])
	if not launcher.is_empty():
		targets.append(["launcher", launcher[0]])
	var statue := scene.find_children("*", "FireStatue", true, false)
	if not statue.is_empty():
		targets.append(["statue", statue[0]])
	for target in targets:
		var at: Vector2 = (target[1] as Node2D).global_position
		player.global_position = at + Vector2(-260.0, -4.0)
		player.velocity = Vector2.ZERO
		(player.get_node(^"Camera2D") as Camera2D).reset_smoothing()
		for i in 3:
			await _frames(40)
			get_viewport().get_texture().get_image().save_png("%s/%s_%s_%d.png" % [_out, id, target[0], i])
	get_tree().quit(0)


func _frames(count: int) -> void:
	for _i in count:
		await get_tree().process_frame
