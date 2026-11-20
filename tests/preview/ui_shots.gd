extends TestKit

## Önizleme: kampı gerçek çizimle açıp HUD, oyun menüsü (Envanter, Ayarlar)
## ve Dükkân'ın ekran görüntüsünü alır (yalıtılmış kayıtla). Pencere açar:
##
##     godot --path . res://tests/preview/ui_shots.tscn -- <klasör>


func _ready() -> void:
	isolate_save()
	var args := OS.get_cmdline_user_args()
	var out_dir: String = args[0] if not args.is_empty() else OS.get_user_data_dir()
	GameState.collect("preview/kilic", 0, 0, &"demir_kilic")
	GameState.add_gold(500)
	var camp: Node = load("res://scenes/levels/test_arena.tscn").instantiate()
	add_child(camp)
	Atmosphere.apply(camp, ZoneLook.load_look("kamp"))
	await _frames(60)
	_save(out_dir + "/ui_hud.png")
	var menu := get_tree().get_first_node_in_group(MenuPanel.GROUP) as Node
	for node in get_tree().get_nodes_in_group(MenuPanel.GROUP):
		if node is GameMenu:
			menu = node
	(menu as GameMenu).open_tab(&"inventory")
	await _frames(20)
	_save(out_dir + "/ui_inventory.png")
	(menu as GameMenu).open_tab(&"settings")
	await _frames(20)
	_save(out_dir + "/ui_settings.png")
	(menu as GameMenu).close()
	await _frames(10)
	var stock: Array[StringName] = [&"kan_yuzugu", &"deri_yelek", &"av_yayi"]
	UiEvents.shop_requested.emit(&"arena_start", stock)
	await _frames(20)
	_save(out_dir + "/ui_shop.png")
	get_tree().quit(0)


func _save(path: String) -> void:
	get_viewport().get_texture().get_image().save_png(path)
	print("kaydedildi: ", path)


func _frames(count: int) -> void:
	for _i in count:
		await get_tree().process_frame
