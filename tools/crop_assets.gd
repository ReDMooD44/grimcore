extends SceneTree

## Büyük kaynak görsellerden parça kesip küçültür (oyuna girmeyen araç).
##   godot --headless --path . --script tools/crop_assets.gd -- <kaynak.png> <x> <y> <w> <h> <hedef_w> <hedef_h> <çıktı.png>


func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var image := Image.load_from_file(a[0])
	var part := image.get_region(Rect2i(int(a[1]), int(a[2]), int(a[3]), int(a[4])))
	part.resize(int(a[5]), int(a[6]), Image.INTERPOLATE_LANCZOS)
	part.save_png(a[7])
	print("kesildi: ", a[7], " ", part.get_size())
	quit(0)
