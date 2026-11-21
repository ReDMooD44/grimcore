class_name Tutorial
extends Node2D

## Eğitim bölümü (scenes/levels/tutorial.tscn). Yeni oyunda giriş
## kartlarından sonra açılır, sonu kampa çıkar. Düz bir koridor; her
## istasyonun üstünde bir tabela, yazı telefonda dokunmatik tuşları,
## bilgisayarda klavyeyi anlatır.
##
##   yürü  ›  basamak: zıpla  ›  yüksek çıkıntı: çift zıplama  ›
##   çukur: zıpla + dash  ›  kukla: kombo  ›  ok atar: üstünden zıpla  ›
##   iksir  ›  çıkış: kamp
##
## Geometri burada kuruluyor (sahne yalnızca oyuncu ve arayüz); taş dokusu
## ve atmosfer diğer kısımlardaki gibi Atmosphere'dan geliyor.
## "Eğitimi atla" düğmesi ve çıkış aynı yere gider.

const CAMP_SCENE := "res://scenes/levels/test_arena.tscn"
const DONE_FLAG := "tutorial/done"
const DUMMY_SCENE := preload("res://scenes/enemies/dummy.tscn")
const TRAINING_DUMMY := preload("res://data/enemies/training_dummy.tres")
const LAUNCHER_SCENE := preload("res://scenes/traps/arrow_launcher.tscn")
## Bütün zemin parçalarının dibi: duvarın alt kenarı havada görünmesin.
const GROUND_BOTTOM := 1400.0
const FLOOR_COLOR := Color(0.36, 0.33, 0.42)
## Bölgenin karanlık tonu (CanvasModulate) tabelayı da karartıyor; telafi.
const SIGN_GLOW := Color(1.45, 1.45, 1.45)

## Zemin parçaları: [sol x, sağ x, üst y].
const GROUND := [
	[-700.0, -400.0, -420.0],
	[-400.0, 1500.0, 0.0],
	[450.0, 650.0, -60.0],
	[900.0, 1100.0, -125.0],
	[1720.0, 4200.0, 0.0],
	[4200.0, 4500.0, -420.0],
]
const PIT := Vector2(1500.0, 1720.0)
const DUMMY_X := 2050.0
const LAUNCHER_X := 3050.0
const EXIT_X := 3950.0

## [x, klavye yazısı, telefon yazısı]
const SIGNS := [
	[-120.0, "A / D ya da ← →  ile yürü", "Sol çubukla yürü"],
	[420.0, "Boşluk ya da K  ile zıpla.\nBasılı tutarsan daha yükseğe.",
		"Zıpla tuşuyla basamağa çık.\nBasılı tutarsan daha yükseğe."],
	[860.0, "Havadayken bir daha zıpla: çift zıplama.\nİkisinde de tuşu basılı tut.",
		"Havadayken zıpla tuşuna bir daha bas:\nçift zıplama. İkisinde de basılı tut."],
	[1380.0, "Zıpla, havada Shift ya da L  ile dash at.\nDüşersen biraz can kaybedip geri dönersin.",
		"Zıpla, havada dash tuşuna bas.\nDüşersen biraz can kaybedip geri dönersin."],
	[1960.0, "J ya da X  ile saldır.\nArt arda bas: üç vuruşluk kombo.",
		"Kılıç tuşuna art arda bas:\nüç vuruşluk kombo."],
	[2820.0, "Ok atar parlayınca ok gelir:\nüstünden zıpla ya da dash ile geç.",
		"Ok atar parlayınca ok gelir:\nüstünden zıpla ya da dash ile geç."],
	[3380.0, "Canın azaldıysa Q ya da H  ile iksir iç.\nİksirler tapınakta dinlenince dolar.",
		"Canın azaldıysa iksir tuşuna bas.\nİksirler tapınakta dinlenince dolar."],
	[3880.0, "Kamp ›\nTapınakta dinlen, tezgâhtan donan,\nsonra portaldan aşağı in.",
		"Kamp ›\nTapınakta dinlen, tezgâhtan donan,\nsonra portaldan aşağı in."],
]

var _leaving: bool = false
## Sahne geçişi; testler gerçek geçiş yerine yakalamak için değiştiriyor.
var go_to: Callable = func(path: String) -> void: SceneFader.change_scene(path)


func _init() -> void:
	var world := Node2D.new()
	world.name = &"World"
	add_child(world)
	for part in GROUND:
		world.add_child(_ground(part[0], part[1], part[2]))
	world.add_child(_kill_zone())


func _ready() -> void:
	var world := $World as Node2D
	var touch := TouchControls.is_touch_device()
	for i in SIGNS.size():
		var sign := _sign(SIGNS[i][0], SIGNS[i][2] if touch else SIGNS[i][1])
		sign.name = "Sign%d" % (i + 1)
		world.add_child(sign)
	var dummy := DUMMY_SCENE.instantiate() as Dummy
	dummy.data = TRAINING_DUMMY
	dummy.position = Vector2(DUMMY_X, 0.0)
	world.add_child(dummy)
	var launcher := LAUNCHER_SCENE.instantiate() as ArrowLauncher
	launcher.direction = -1
	launcher.damage = 8
	# Ok ekranın dışından gelmesin: oyuncu ok atarı görünce menzile girer.
	launcher.max_distance = 480.0
	launcher.position = Vector2(LAUNCHER_X, -20.0)
	world.add_child(launcher)
	world.add_child(_exit())
	_build_skip()


## Eğitimden kampa (çıkış ya da Atla). Bir kez.
func leave() -> void:
	if _leaving:
		return
	_leaving = true
	GameState.set_flag(DONE_FLAG)
	go_to.call(CAMP_SCENE)


func is_leaving() -> bool:
	return _leaving


static func _ground(left: float, right: float, top: float) -> StaticBody2D:
	var body := StaticBody2D.new()
	body.name = &"Ground"
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(right - left, GROUND_BOTTOM - top)
	shape.shape = rect
	shape.position = Vector2((left + right) * 0.5, (top + GROUND_BOTTOM) * 0.5)
	body.add_child(shape)
	var visual := Polygon2D.new()
	visual.name = &"Visual"
	visual.color = FLOOR_COLOR
	visual.polygon = PackedVector2Array([Vector2(left, top), Vector2(right, top),
		Vector2(right, GROUND_BOTTOM), Vector2(left, GROUND_BOTTOM)])
	body.add_child(visual)
	return body


static func _kill_zone() -> Area2D:
	var zone := Area2D.new()
	zone.name = &"KillZone"
	zone.set_script(load("res://scripts/levels/respawn_zone.gd"))
	zone.collision_layer = 0
	zone.collision_mask = 2
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(PIT.y - PIT.x + 400.0, 200.0)
	shape.shape = rect
	shape.position = Vector2((PIT.x + PIT.y) * 0.5, 500.0)
	zone.add_child(shape)
	return zone


static func _sign(x: float, text: String) -> Label:
	var label := Label.new()
	label.name = &"Sign"
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size = Vector2(400.0, 110.0)
	label.position = Vector2(x - 200.0, -215.0)
	label.add_theme_font_size_override(&"font_size", 22)
	label.add_theme_color_override(&"font_color", Color(1.0, 0.94, 0.78))
	label.modulate = SIGN_GLOW
	label.add_theme_color_override(&"font_outline_color", Color(0, 0, 0, 0.85))
	label.add_theme_constant_override(&"outline_size", 4)
	return label


func _exit() -> Area2D:
	var exit := Area2D.new()
	exit.name = &"Exit"
	exit.collision_layer = 0
	exit.collision_mask = 2
	exit.position = Vector2(EXIT_X, 0.0)
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(60.0, 120.0)
	shape.shape = rect
	shape.position = Vector2(0.0, -60.0)
	exit.add_child(shape)
	if SkinCatalog.available(&"portal"):
		var ring := AnimatedSprite2D.new()
		ring.sprite_frames = SkinCatalog.frames(&"portal")
		ring.centered = false
		ring.offset = SkinCatalog.anchor(&"portal", &"idle")
		var size := SkinCatalog.scale_for(&"portal")
		ring.scale = Vector2(size, size)
		ring.play(&"idle")
		exit.add_child(ring)
	exit.body_entered.connect(func(body: Node2D) -> void:
		if body is Player:
			leave())
	return exit


func _build_skip() -> void:
	var layer := CanvasLayer.new()
	layer.name = &"SkipLayer"
	layer.layer = 20
	add_child(layer)
	var skip := Button.new()
	skip.name = &"Skip"
	skip.text = "Eğitimi atla"
	skip.custom_minimum_size = Vector2(200, 56)
	skip.set_anchors_preset(Control.PRESET_CENTER_TOP)
	skip.position = Vector2(-100.0, 16.0)
	skip.focus_mode = Control.FOCUS_NONE
	skip.pressed.connect(leave)
	layer.add_child(skip)
