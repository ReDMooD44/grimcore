class_name MapTab
extends VBoxContainer

## Oyun menüsünün Harita başlığı: seçili kısmın şeması. Ana yol parçaları
## soldan sağa (uzunluğa göre ölçekli) bir şerit; sapaklar şeridin üstünde
## (yukarı) ya da altında (aşağı). Gezilmemiş parçalar karanlık. Tapınaklar
## mavi, kilitli arenalar (temizlenmemişse) kırmızı, oyuncunun yeri beyaz
## nokta (yalnızca bulunduğu kısımda).
##
## Kısım seçici: bulunulan kısım ve en az bir parçası gezilmiş kısımlar.
## Kampta (keşif izleyicisi yok) "Kamp" yazıyor.

const SECTION_IDS := ["1-1", "1-2", "1-3", "1-4", "2-1", "2-2", "2-3", "2-4",
	"3-1", "3-2", "3-3", "3-4"]
const EXPLORED := Color(0.62, 0.64, 0.7)
const HIDDEN := Color(0.16, 0.17, 0.22)
const SHRINE := Color(0.56, 0.85, 1.0)
const ARENA := Color(0.86, 0.3, 0.28)
const PLAYER := Color(1, 1, 1)

var _picker: OptionButton
var _note: Label
var _canvas: Control
var _section: String = ""
var _pieces: Array = []
var _choices: Array[String] = []


func _ready() -> void:
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_theme_constant_override(&"separation", 10)
	var top := HBoxContainer.new()
	top.add_theme_constant_override(&"separation", 12)
	add_child(top)
	_picker = OptionButton.new()
	_picker.custom_minimum_size = Vector2(220, 56)
	_picker.add_theme_font_size_override(&"font_size", 18)
	_picker.item_selected.connect(func(i: int) -> void: show_section(_choices[i]))
	top.add_child(_picker)
	_note = Label.new()
	_note.add_theme_font_size_override(&"font_size", 16)
	_note.add_theme_color_override(&"font_color", Color(0.75, 0.78, 0.85))
	top.add_child(_note)
	_canvas = Control.new()
	_canvas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_canvas.custom_minimum_size = Vector2(0, 260)
	_canvas.draw.connect(_draw_map)
	add_child(_canvas)


## GameMenu başlığı gösterince: bulunulan kısım seçili, seçici güncel.
func shown() -> void:
	var here := _here()
	_choices.clear()
	_picker.clear()
	for id in SECTION_IDS:
		if id == here or _any_explored(id):
			_choices.append(id)
			_picker.add_item(id)
	if here.is_empty():
		_note.text = "Kamp: harita kısımlarda açılıyor."
		if _choices.is_empty():
			_section = ""
			_pieces = []
			_canvas.queue_redraw()
			return
		show_section(_choices[0])
		return
	_note.text = "Gezdiğin yerler açık; mavi tapınak, kırmızı kilitli arena."
	show_section(here)


func show_section(id: String) -> void:
	show_pieces(id, ExploreTracker.pieces_for(id))
	var index := _choices.find(id)
	if index >= 0 and _picker != null:
		_picker.select(index)


## Test ve show_section: bu kısmın parçalarıyla çiz.
func show_pieces(id: String, pieces: Array) -> void:
	_section = id
	_pieces = pieces
	if _canvas != null:
		_canvas.queue_redraw()


## [{index, branch, explored, branch_explored}] — testler ve çizim için.
func piece_states() -> Array:
	var out: Array = []
	for i in _pieces.size():
		var branch := String(_pieces[i].get("branch", ""))
		out.append({"index": i, "branch": branch,
			"explored": GameState.has_flag(ExploreTracker.flag_for(_section, i)),
			"branch_explored": branch != "" and GameState.has_flag(ExploreTracker.flag_for(_section, i, true))})
	return out


static func _any_explored(id: String) -> bool:
	for flag in GameState.ledger.flags:
		if String(flag).begins_with("harita/%s/" % id):
			return true
	return false


func _tracker() -> ExploreTracker:
	if not is_inside_tree():
		return null
	return get_tree().get_first_node_in_group(ExploreTracker.GROUP) as ExploreTracker


func _here() -> String:
	var tracker := _tracker()
	return tracker.section_id if tracker != null else ""


func _draw_map() -> void:
	if _pieces.is_empty():
		return
	var area := _canvas.size
	var left := float(_pieces[0].x0)
	var right := float(_pieces[_pieces.size() - 1].x1)
	var span := maxf(right - left, 1.0)
	var lane := area.y * 0.5
	var height := 26.0
	var states := piece_states()
	var font := ThemeDB.fallback_font
	for i in _pieces.size():
		var piece: Dictionary = _pieces[i]
		var x0 := (float(piece.x0) - left) / span * area.x
		var x1 := (float(piece.x1) - left) / span * area.x
		var color := EXPLORED if states[i].explored else HIDDEN
		_canvas.draw_rect(Rect2(x0, lane - height * 0.5, maxf(x1 - x0 - 1.0, 1.0), height), color)
		var name := String(piece.get("name", ""))
		if name == "tapinak_alani":
			_canvas.draw_circle(Vector2((x0 + x1) * 0.5, lane - height), 7.0, SHRINE)
		elif name == "kilitli_arena":
			_canvas.draw_rect(Rect2((x0 + x1) * 0.5 - 6.0, lane - height - 6.0, 12.0, 12.0), ARENA)
		var branch := String(piece.get("branch", ""))
		if branch != "":
			var bx0 := (float(piece.bx0) - left) / span * area.x
			var bx1 := (float(piece.bx1) - left) / span * area.x
			var by := lane - height * 2.4 if branch == "up" else lane + height * 1.4
			var bcolor := EXPLORED if states[i].branch_explored else HIDDEN
			_canvas.draw_rect(Rect2(bx0, by, maxf(bx1 - bx0, 4.0), height), bcolor)
	var tracker := _tracker()
	if tracker != null and tracker.section_id == _section:
		var at := tracker.current_point()
		if at != Vector2.INF:
			var px := (at.x - left) / span * area.x
			_canvas.draw_circle(Vector2(px, lane), 6.0, PLAYER)
	_canvas.draw_string(font, Vector2(0, area.y - 8.0), "Kısım %s" % _section,
		HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.85, 0.8, 0.65))
