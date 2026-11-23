extends Node

## Hikaye anlatıcısı (autoload Story). Oyun kodunu değiştirmez; sahne
## değişimini, boss'ları ve ölümlerini dinleyip metni (StoryText) gösterir.
##
##   bölgeye ilk giriş      üstte başlık şeridi (oyun durmaz)
##   boss uyanınca          altta tek satır (oyun durmaz)
##   boss düşünce           altta tek satır
##   son boss düşünce       tam ekran son kartları (oyun durur)
##
## Her biri bir kez: kalıcı bayraklar story/... (Defter). Giriş kartları
## yeni oyunda ayrı sahnede (scenes/ui/intro.tscn).

const BANNER_LAYER := 50
const CARDS_LAYER := 70
const HOLD := 3.5
const FADE := 0.5
const ENDING_DELAY := 2.5
const POLL := 0.2
## Boss sözü (altyazı) kutusunun yatay sınırları (ekran oranı): sağ alttaki
## dokunmatik tuş kümesi (İksir ~0.67'den başlıyor) ve sol alttaki joystick
## dışında kalıyor.
const SUBTITLE_LEFT := 0.24
const SUBTITLE_RIGHT := 0.64

var _scene: Node = null
var _banner: CanvasLayer = null
var _title: Label = null
var _line: Label = null
var _queue: Array = []
var _showing: bool = false
var _tween: Tween = null
var _cards: StoryCards = null
## [boss, uyandı mı]
var _bosses: Array = []
var _poll_left: float = POLL


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_banner()
	get_tree().node_added.connect(func(node: Node) -> void:
		if node is Enemy:
			_watch_boss.call_deferred(node))


## Şu an görünen şerit metni (başlık ve satır); yoksa boş.
func banner_text() -> String:
	if not _showing:
		return ""
	return ("%s\n%s" % [_title.text, _line.text]).strip_edges()


func cards() -> StoryCards:
	return _cards if is_instance_valid(_cards) else null


## Şerit sıraya girer; öncekiler bitince görünür.
func show_banner(title: String, line: String) -> void:
	_queue.append([title, line])
	if not _showing:
		_next_banner()


## Tam ekran kartlar: oyun durur, bitince devam eder.
func play_cards(lines: Array[String]) -> StoryCards:
	if is_instance_valid(_cards):
		return _cards
	var layer := CanvasLayer.new()
	layer.layer = CARDS_LAYER
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(layer)
	_cards = StoryCards.new(lines)
	layer.add_child(_cards)
	var was_paused := get_tree().paused
	get_tree().paused = true
	_cards.finished.connect(func() -> void:
		get_tree().paused = was_paused
		layer.queue_free())
	return _cards


func _process(delta: float) -> void:
	var scene := get_tree().current_scene
	if scene != _scene:
		_scene = scene
		_on_scene(scene)
	_poll_left -= delta
	if _poll_left <= 0.0:
		_poll_left = POLL
		_poll_bosses()


func _on_scene(scene: Node) -> void:
	_queue.clear()
	_hide_banner()
	if scene == null or not scene.scene_file_path.contains("/zones/z"):
		return
	var zone := scene.scene_file_path.get_file().substr(0, 2)
	if StoryText.ZONES.has(zone) and _once("story/zone_" + zone):
		var entry: Array = StoryText.ZONES[zone]
		show_banner(entry[0], entry[1])


func _watch_boss(enemy: Enemy) -> void:
	if not is_instance_valid(enemy) or enemy.data == null:
		return
	var id := _boss_id(enemy)
	if not StoryText.BOSSES.has(id):
		return
	_bosses.append([enemy, false])
	enemy.defeated.connect(func(_data: EnemyData) -> void: _on_boss_defeated(id))


func _poll_bosses() -> void:
	var alive: Array = []
	for entry in _bosses:
		if not is_instance_valid(entry[0]):
			continue
		var enemy: Enemy = entry[0]
		if not enemy.is_inside_tree():
			continue
		if not entry[1] and _awake(enemy):
			entry[1] = true
			var id := _boss_id(enemy)
			if _once("story/boss_%s_seen" % id):
				show_banner("", StoryText.BOSSES[id][0])
		alive.append(entry)
	_bosses = alive


func _on_boss_defeated(id: StringName) -> void:
	if _once("story/boss_%s_down" % id):
		show_banner("", StoryText.BOSSES[id][1])
	if id == StoryText.FINAL_BOSS and _once("story/ending"):
		get_tree().create_timer(ENDING_DELAY, false).timeout.connect(func() -> void:
			play_cards(StoryText.ENDING))


static func _boss_id(enemy: Enemy) -> StringName:
	return StringName(enemy.data.resource_path.get_file().get_basename())


static func _awake(enemy: Enemy) -> bool:
	if not enemy.can_process() or enemy.state_machine.current_state == null:
		return false
	return enemy.state_machine.current_state.name in [&"Chase", &"Attack", &"Shoot", &"Keep"]


## Bayrak ilk kez kuruluyorsa true.
static func _once(flag: String) -> bool:
	if GameState.has_flag(flag):
		return false
	GameState.set_flag(flag)
	return true


func _build_banner() -> void:
	_banner = CanvasLayer.new()
	_banner.layer = BANNER_LAYER
	_banner.visible = false
	add_child(_banner)
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_TOP_WIDE)
	box.offset_top = 96.0
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override(&"separation", 6)
	_banner.add_child(box)
	_title = Label.new()
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.add_theme_font_size_override(&"font_size", 40)
	_title.add_theme_color_override(&"font_color", Color(1.0, 0.82, 0.4))
	_title.add_theme_color_override(&"font_outline_color", Color(0, 0, 0, 0.9))
	_title.add_theme_constant_override(&"outline_size", 6)
	box.add_child(_title)
	_line = Label.new()
	_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_line.add_theme_font_size_override(&"font_size", 22)
	_line.add_theme_color_override(&"font_color", Color(0.92, 0.88, 0.8))
	_line.add_theme_color_override(&"font_outline_color", Color(0, 0, 0, 0.9))
	_line.add_theme_constant_override(&"outline_size", 5)
	box.add_child(_line)


func _next_banner() -> void:
	if _queue.is_empty():
		_hide_banner()
		return
	var entry: Array = _queue.pop_front()
	_showing = true
	_title.text = entry[0]
	_title.visible = not String(entry[0]).is_empty()
	# Başlık üstte; başlıksız söz (boss) altyazı gibi altta, sahnedeki
	# tabelalarla ve boss başlığıyla çakışmasın.
	var box_place := _title.get_parent() as Control
	if _title.visible:
		box_place.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
		box_place.offset_top = 96.0
	else:
		# Ekranın en altında, ortada ve dar: karakterlerin hizasında kalıp
		# dövüşü kapatmasın, köşelerdeki dokunmatik tuşlara da değmesin.
		box_place.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		box_place.anchor_left = SUBTITLE_LEFT
		box_place.anchor_right = SUBTITLE_RIGHT
		box_place.offset_left = 0.0
		box_place.offset_right = 0.0
		box_place.offset_top = -96.0
		box_place.offset_bottom = -24.0
	_line.text = entry[1]
	_banner.visible = true
	var box := _title.get_parent() as Control
	box.modulate.a = 0.0
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(box, ^"modulate:a", 1.0, FADE)
	_tween.tween_interval(HOLD)
	_tween.tween_property(box, ^"modulate:a", 0.0, FADE)
	_tween.tween_callback(_next_banner)


func _hide_banner() -> void:
	if _tween != null and _tween.is_valid() and _tween.is_running():
		_tween.kill()
	_tween = null
	_showing = false
	if _banner != null:
		_banner.visible = false
