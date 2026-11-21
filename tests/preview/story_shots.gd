extends TestKit

## Önizleme: giriş kartı, eğitim bölümünün istasyonları, ana menü, jenerik
## ve kamp (tezgâh, kukla) ekran görüntüleri. Pencere açar:
##
##     godot --path . res://tests/preview/story_shots.tscn -- <klasör>

const TUTORIAL := "res://scenes/levels/tutorial.tscn"
const STATIONS := [["start", -120.0], ["jump", 560.0], ["pit", 1420.0], ["dummy", 2000.0], ["launcher", 2900.0],
	["exit", 3850.0]]

var _out: String = ""


func _ready() -> void:
	isolate_save()
	var args := OS.get_cmdline_user_args()
	_out = args[0] if not args.is_empty() else OS.get_user_data_dir()

	var intro: Control = load("res://scenes/ui/intro.tscn").instantiate()
	add_child(intro)
	await _frames(60)
	_save("intro")
	intro.queue_free()

	var tutorial := load(TUTORIAL).instantiate() as Tutorial
	tutorial.go_to = func(_path: String) -> void: pass
	add_child(tutorial)
	Atmosphere.apply(tutorial, ZoneLook.load_look("z1"))
	var player := tutorial.get_node(^"Player") as Player
	for station in STATIONS:
		player.global_position = Vector2(station[1], -4.0)
		player.velocity = Vector2.ZERO
		(player.get_node(^"Camera2D") as Camera2D).reset_smoothing()
		await _frames(50)
		_save("tutorial_" + station[0])
	tutorial.queue_free()
	await _frames(5)

	var menu: Control = load("res://scenes/ui/main_menu.tscn").instantiate()
	add_child(menu)
	await _frames(20)
	_save("main_menu")
	menu.queue_free()

	var credits: Control = load("res://scenes/ui/credits.tscn").instantiate()
	add_child(credits)
	await _frames(20)
	_save("credits")
	credits.queue_free()

	var camp: Node = load("res://scenes/levels/test_arena.tscn").instantiate()
	add_child(camp)
	await _frames(5)
	Atmosphere.apply(camp, ZoneLook.load_look("kamp"))
	var camp_player := camp.get_node(^"Player") as Node2D
	camp_player.global_position = Vector2(60.0, -4.0)
	await _frames(60)
	_save("camp")
	Story.show_banner("Unutulmuş Mahzen", "Ölüler burada uyumaz.")
	await _frames(40)
	_save("banner")
	get_tree().quit(0)


func _save(name: String) -> void:
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_out, name])


func _frames(count: int) -> void:
	for _i in count:
		await get_tree().process_frame
