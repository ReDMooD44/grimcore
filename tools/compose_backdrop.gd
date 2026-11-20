extends SceneTree

## Modüler arka plan panellerini yan yana dizip döngülü bir paralaks
## şeridi yapar (oyuna girmeyen araç). Paneller kaynaktaki boş (saydam ya da
## beyaz) sütunlarla ayrılmış kabul ediliyor.
##   godot --headless --path . --script tools/compose_backdrop.gd -- <kaynak.png> <y0> <y1> <çıktı.png> [en_az_panel_genişliği]


func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var image := Image.load_from_file(a[0])
	image.convert(Image.FORMAT_RGBA8)
	var y0 := int(a[1])
	var y1 := int(a[2])
	var min_width := int(a[4]) if a.size() > 4 else 40
	var panels: Array[Rect2i] = []
	var start := -1
	for x in image.get_width() + 1:
		var empty := x == image.get_width() or _empty_column(image, x, y0, y1)
		if not empty and start < 0:
			start = x
		elif empty and start >= 0:
			if x - start >= min_width:
				panels.append(Rect2i(start, y0, x - start, y1 - y0))
			start = -1
	var width := 0
	for p in panels:
		width += p.size.x
	var out := Image.create(width, y1 - y0, false, Image.FORMAT_RGBA8)
	var at := 0
	for p in panels:
		out.blit_rect(image, p, Vector2i(at, 0))
		at += p.size.x
	out.save_png(a[3])
	print("dizildi: %s  %d panel  %dx%d" % [a[3], panels.size(), width, y1 - y0])
	quit(0)


static func _empty_column(image: Image, x: int, y0: int, y1: int) -> bool:
	for y in range(y0, y1, 2):
		var c := image.get_pixel(x, y)
		if c.a > 0.1 and not (c.r > 0.9 and c.g > 0.9 and c.b > 0.9):
			return false
	return true
