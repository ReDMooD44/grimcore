extends CanvasLayer

## GELİŞTİRME: şifreli hile konsolu (autoload DevConsole). Geliştirme
## sürecinde denemeyi kolaylaştırıyor; proje yayınlanmadan önce kaldırılacak:
## bu klasörü (scripts/dev/), project.godot'taki DevConsole satırını ve
## GameState'teki iki dev_ bayrağının kontrollerini silmek yeter.
##
## Açma: telefonda HUD'daki zamanlayıcıya TAP_WINDOW saniye içinde
## TAP_COUNT kez dokunmak (UiEvents.hud_timer_tapped), bilgisayarda ` ya
## da F12. Önce şifre soruluyor; kodda yalnızca şifrenin SHA-256 karması
## var. Doğru şifre o açılış boyunca hatırlanıyor.
##
## Açıkken oyun duruyor. Komutlar düğmeyle (telefon) ya da yazıyla:
##   god            ölümsüzlük aç/kapa
##   potions        sınırsız iksir aç/kapa
##   heal           tam can
##   souls N        N ruh ver
##   gold N         N altın ver
##   go 1-2 | kamp | egitim   o kısma git (başlangıç portalında doğ)
##   ileri / geri   kısımda SKIP piksel ileri/geri ışınlan (zemine iner)
##   boss           bu kısmın boss'unun önüne ışınlan
##
## Ruh ve altın kayda yazılıyor: hileyle alınan kalıcı.

const PASSWORD_HASH := "4739ee3bd29e4f415da8ba9298a087e0fdc9c61378420ba8fbbab298bd74c4df"
const TAP_COUNT := 5
const TAP_WINDOW := 2.0
const SECTIONS := ["kamp", "1-1", "1-2", "1-3", "1-4", "2-1", "2-2", "2-3", "2-4",
	"3-1", "3-2", "3-3", "3-4"]
const TUTORIAL := "res://scenes/levels/tutorial.tscn"
## ileri/geri ışınlanmanın adımı (piksel).
const SKIP := 1500.0

var _open: bool = false
var _unlocked: bool = false
var _taps: Array[float] = []
var _log_lines: PackedStringArray = []

var _root: Control
var _password_box: Control
var _password: LineEdit
var _password_note: Label
var _commands_box: Control
var _command: LineEdit
var _log: Label
var _god_button: Button
var _potions_button: Button
var _fps_layer: CanvasLayer = null
var _fps_label: Label = null
var _fps_timer: float = 0.0


func _enter_tree() -> void:
	add_to_group(MenuPanel.GROUP)


func _ready() -> void:
	layer = 90
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build()
	_root.visible = false
	UiEvents.hud_timer_tapped.connect(_on_timer_tapped)


func is_open() -> bool:
	return _open


func is_unlocked() -> bool:
	return _unlocked


## Şifre doğrulanmışsa komutları, değilse şifre kutusunu açar.
func open_prompt() -> void:
	if _open:
		return
	if get_tree().paused:
		# Oyun menüsünden açılıyorsa (Oyun başlığına 5 dokunuş) önce o kapansın.
		for node in get_tree().get_nodes_in_group(MenuPanel.GROUP):
			if node != self and node.has_method(&"is_open") and node.is_open():
				node.close()
		if get_tree().paused:
			return
	_open = true
	_root.visible = true
	get_tree().paused = true
	_show_stage()


func close() -> void:
	if not _open:
		return
	_open = false
	_root.visible = false
	_password.text = ""
	get_tree().paused = false


func submit_password(text: String) -> bool:
	if text.strip_edges().sha256_text() != PASSWORD_HASH:
		_password_note.text = "Yanlış şifre"
		_password.text = ""
		return false
	_unlocked = true
	_password.text = ""
	_password_note.text = ""
	_show_stage()
	return true


## Komutu çalıştırır, sonuç satırını kayda yazıp döndürür.
func run(command: String) -> String:
	var parts := command.strip_edges().to_lower().split(" ", false)
	var result := ""
	if not _unlocked:
		result = "Önce şifre"
	elif parts.is_empty():
		result = ""
	else:
		match parts[0]:
			"god":
				GameState.dev_invulnerable = not GameState.dev_invulnerable
				result = "Ölümsüzlük %s" % _on_off(GameState.dev_invulnerable)
			"potions":
				GameState.dev_infinite_potions = not GameState.dev_infinite_potions
				result = "Sınırsız iksir %s" % _on_off(GameState.dev_infinite_potions)
			"heal":
				GameState.heal_player(GameState.max_health())
				result = "Can doldu"
			"souls":
				var amount := _amount(parts)
				GameState.add_souls(amount)
				result = "+%d ruh" % amount
			"gold":
				var amount := _amount(parts)
				GameState.add_gold(amount)
				result = "+%d altın" % amount
			"go":
				result = _go(parts[1] if parts.size() > 1 else "")
			"ileri":
				result = _skip(SKIP)
			"geri":
				result = _skip(-SKIP)
			"boss":
				result = _to_boss()
			"fps":
				result = "FPS göstergesi %s" % _on_off(_toggle_fps())
			_:
				result = "Bilinmeyen komut: %s" % parts[0]
	if not result.is_empty():
		_log_lines.append(result)
		while _log_lines.size() > 6:
			_log_lines.remove_at(0)
		_log.text = "\n".join(_log_lines)
	_refresh_toggles()
	return result


## Köşedeki FPS ve açık ışık sayısı (telefonda performans ölçmek için).
func _toggle_fps() -> bool:
	if _fps_layer == null:
		_fps_layer = CanvasLayer.new()
		_fps_layer.layer = 95
		_fps_label = Label.new()
		_fps_label.position = Vector2(get_viewport().get_visible_rect().size.x * 0.5 - 90.0, 6.0)
		_fps_label.add_theme_font_size_override(&"font_size", 20)
		_fps_label.add_theme_color_override(&"font_color", Color(0.6, 1.0, 0.6))
		_fps_label.add_theme_color_override(&"font_outline_color", Color.BLACK)
		_fps_label.add_theme_constant_override(&"outline_size", 5)
		_fps_layer.add_child(_fps_label)
		_fps_layer.visible = false
		add_child(_fps_layer)
	_fps_layer.visible = not _fps_layer.visible
	_fps_label.text = fps_text()
	return _fps_layer.visible


func fps_visible() -> bool:
	return _fps_layer != null and _fps_layer.visible


func fps_text() -> String:
	return "FPS %d  |  ışık %d" % [Engine.get_frames_per_second(), Atmosphere.active_lights()]


func _process(delta: float) -> void:
	if not fps_visible():
		return
	_fps_timer -= delta
	if _fps_timer <= 0.0:
		_fps_timer = 0.5
		_fps_label.text = fps_text()


func _go(target: String) -> String:
	var scene := ""
	var portal := &""
	if target == "kamp":
		scene = "res://scenes/levels/test_arena.tscn"
		portal = &"camp_east"
	elif target == "egitim":
		close()
		SceneFader.change_scene(TUTORIAL)
		return "Gidiliyor: eğitim"
	elif SECTIONS.has(target):
		var bits := target.split("-")
		scene = "res://scenes/levels/zones/z%s_s%s.tscn" % [bits[0], bits[1]]
		portal = StringName("z%s_s%s_west" % [bits[0], bits[1]])
	if scene.is_empty() or not ResourceLoader.exists(scene):
		return "Böyle bir kısım yok: %s" % target
	close()
	GameState.travel(scene, portal)
	return "Gidiliyor: %s" % target


## Oyuncuyu kısımda yatayda kaydırır; o x'teki en üst zemine indirir.
func _skip(dx: float) -> String:
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player == null:
		return "Oyuncu yok"
	var x := player.global_position.x + dx
	var query := PhysicsRayQueryParameters2D.create(Vector2(x, -6000.0), Vector2(x, 6000.0), 1)
	var hit := player.get_world_2d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return "Orada zemin yok"
	_place(player, (hit.position as Vector2) + Vector2(0.0, -2.0))
	return "Işınlandı: x %d" % int(x)


func _to_boss() -> String:
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player == null:
		return "Oyuncu yok"
	for node in get_tree().get_nodes_in_group(Enemy.GROUP):
		var enemy := node as Enemy
		if enemy != null and enemy.data != null and enemy.data.is_boss and not enemy.is_dead:
			_place(player, enemy.global_position + Vector2(-320.0, -2.0))
			return "Boss'un önüne ışınlandı"
	return "Bu kısımda boss yok (boss'lar 1-4, 2-4, 3-4'te)"


func _place(player: Player, at: Vector2) -> void:
	player.global_position = at
	player.velocity = Vector2.ZERO
	var camera := player.get_node_or_null(^"Camera2D") as Camera2D
	if camera != null:
		camera.reset_smoothing()


static func _amount(parts: PackedStringArray) -> int:
	return maxi(int(parts[1]), 0) if parts.size() > 1 else 1000


static func _on_off(value: bool) -> String:
	return "açık" if value else "kapalı"


func _on_timer_tapped() -> void:
	var now := Time.get_ticks_msec() / 1000.0
	_taps.append(now)
	while not _taps.is_empty() and now - _taps[0] > TAP_WINDOW:
		_taps.remove_at(0)
	if _taps.size() >= TAP_COUNT:
		_taps.clear()
		open_prompt()


func _input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key != null and key.pressed and not key.echo \
			and (key.physical_keycode == KEY_QUOTELEFT or key.physical_keycode == KEY_F12):
		if _open:
			close()
		else:
			open_prompt()
		get_viewport().set_input_as_handled()
		return
	if _open and event.is_action_pressed(&"pause"):
		close()
		get_viewport().set_input_as_handled()


func _show_stage() -> void:
	_password_box.visible = not _unlocked
	_commands_box.visible = _unlocked
	# Şifre ekranında boş kaydırma kutusu yer kaplamasın.
	(_commands_box.get_parent() as Control).visible = _unlocked
	_refresh_toggles()
	if _unlocked:
		_command.grab_focus()
	else:
		_password.grab_focus()


func _refresh_toggles() -> void:
	if _god_button == null:
		return
	_god_button.text = "Ölümsüz: %s" % _on_off(GameState.dev_invulnerable)
	_potions_button.text = "Sınırsız iksir: %s" % _on_off(GameState.dev_infinite_potions)


# --- görünüm (tek dosya kalsın diye kodla) -------------------------------------

func _build() -> void:
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_root)
	var shade := ColorRect.new()
	shade.color = Color(0.02, 0.02, 0.04, 0.8)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(760, 0)
	center.add_child(panel)
	var margin := MarginContainer.new()
	for edge in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + edge, 18)
	panel.add_child(margin)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	margin.add_child(column)
	var title := _label("GELİŞTİRİCİ KONSOLU", 24)
	title.add_theme_color_override("font_color", Color(1.0, 0.6, 0.3))
	column.add_child(title)

	# Şifre aşaması
	_password_box = VBoxContainer.new()
	column.add_child(_password_box)
	_password_box.add_child(_label("Şifre", 18))
	var row := HBoxContainer.new()
	_password_box.add_child(row)
	_password = LineEdit.new()
	_password.secret = true
	_password.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_NUMBER
	_password.custom_minimum_size = Vector2(300, 64)
	_password.add_theme_font_size_override("font_size", 24)
	_password.text_submitted.connect(func(text: String) -> void: submit_password(text))
	row.add_child(_password)
	row.add_child(_button("Gir", func() -> void: submit_password(_password.text)))
	_password_note = _label("", 16)
	_password_note.add_theme_color_override("font_color", Color(1.0, 0.5, 0.5))
	_password_box.add_child(_password_note)

	# Komut aşaması
	_commands_box = VBoxContainer.new()
	_commands_box.add_theme_constant_override("separation", 8)
	_commands_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# Telefonda panel ekrana sığsın: komutlar kayan bir kutuda.
	var scroll := ScrollContainer.new()
	scroll.name = &"CommandsScroll"
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.scroll_deadzone = 12
	scroll.custom_minimum_size = Vector2(0, minf(460.0, get_viewport().get_visible_rect().size.y - 190.0))
	scroll.add_child(_commands_box)
	column.add_child(scroll)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	_commands_box.add_child(grid)
	_god_button = _button("Ölümsüz", func() -> void: run("god"))
	grid.add_child(_god_button)
	_potions_button = _button("Sınırsız iksir", func() -> void: run("potions"))
	grid.add_child(_potions_button)
	grid.add_child(_button("Tam can", func() -> void: run("heal")))
	grid.add_child(_button("+1000 ruh", func() -> void: run("souls 1000")))
	grid.add_child(_button("+1000 altın", func() -> void: run("gold 1000")))
	grid.add_child(_button("FPS", func() -> void: run("fps")))
	_commands_box.add_child(_label("Işınlan", 16))
	var places := GridContainer.new()
	places.name = &"Places"
	places.columns = 7
	places.add_theme_constant_override("h_separation", 6)
	places.add_theme_constant_override("v_separation", 6)
	_commands_box.add_child(places)
	for target in ["kamp", "egitim"] + SECTIONS.slice(1):
		var label: String = {"kamp": "Kamp", "egitim": "Eğitim"}.get(target, target)
		var go := _button(label, func() -> void: run("go %s" % target))
		go.custom_minimum_size = Vector2(96, 52)
		places.add_child(go)
	var moves := HBoxContainer.new()
	moves.add_theme_constant_override("separation", 8)
	_commands_box.add_child(moves)
	moves.add_child(_button("◀ %d px" % int(SKIP), func() -> void: run("geri")))
	moves.add_child(_button("%d px ▶" % int(SKIP), func() -> void: run("ileri")))
	moves.add_child(_button("Boss'a git", func() -> void: run("boss")))
	_command = LineEdit.new()
	_command.placeholder_text = "komut: god, potions, heal, souls 500, gold 500, go 2-1, ileri, boss, fps"
	_command.custom_minimum_size = Vector2(0, 56)
	_command.text_submitted.connect(func(text: String) -> void:
		run(text)
		_command.text = "")
	_commands_box.add_child(_command)
	_log = _label("", 15)
	_log.custom_minimum_size = Vector2(0, 70)
	_commands_box.add_child(_log)

	var footer := HBoxContainer.new()
	footer.alignment = BoxContainer.ALIGNMENT_END
	column.add_child(footer)
	footer.add_child(_button("Kapat", close))


static func _button(text: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(200, 64)
	button.add_theme_font_size_override("font_size", 18)
	button.pressed.connect(action)
	return button


static func _label(text: String, size: int) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", size)
	return label
