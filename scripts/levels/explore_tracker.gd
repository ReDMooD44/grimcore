class_name ExploreTracker
extends Node

## Haritanın keşif kaydı (her kısım sahnesinde bir tane). Saniyede dört kez
## oyuncunun hangi parçada olduğuna bakar; ilk girişte Defter'e
## `harita/<kısım>/<parça no>` yazar (anında, kalıcı). Sapaklar, oyuncu
## sapağın dikdörtgenine girince `harita/<kısım>/<no>s` ile açılır.
##
## Parçalar sections.json'dan (üretici yazıyor); testler set_pieces ile verir.

const SECTIONS_JSON := "res://data/world/sections.json"
const GROUP := &"explore_tracker"
const INTERVAL := 0.25

@export var section_id: String = ""

## Oyuncu: atanmışsa o, değilse üst düğümün "Player" çocuğu.
var player: Node2D = null
## Test için: oyuncu yerine bu nokta (Vector2.INF değilse).
var test_point: Vector2 = Vector2.INF

var _pieces: Array = []
var _timer: float = 0.0
var _current: int = -1


func _enter_tree() -> void:
	add_to_group(GROUP)


func _ready() -> void:
	if _pieces.is_empty():
		_pieces = pieces_for(section_id)


func set_pieces(pieces: Array) -> void:
	_pieces = pieces


func pieces() -> Array:
	return _pieces


func current_piece() -> int:
	return _current


## Bulunulan nokta (haritadaki oyuncu işareti için).
func current_point() -> Vector2:
	return _point()


static func pieces_for(id: String) -> Array:
	if not FileAccess.file_exists(SECTIONS_JSON):
		return []
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(SECTIONS_JSON))
	if not data is Dictionary:
		return []
	for info in data.get("sections", []):
		if String(info.get("id", "")) == id:
			return info.get("pieces", [])
	return []


static func flag_for(id: String, index: int, branch: bool = false) -> String:
	return "harita/%s/%d%s" % [id, index, "s" if branch else ""]


func _physics_process(delta: float) -> void:
	_timer -= delta
	if _timer > 0.0:
		return
	_timer = INTERVAL
	var at := _point()
	if at == Vector2.INF:
		return
	for i in _pieces.size():
		var piece: Dictionary = _pieces[i]
		if at.x >= float(piece.x0) and at.x < float(piece.x1):
			_current = i
			_mark(flag_for(section_id, i))
		if String(piece.get("branch", "")) != "" and at.x >= float(piece.bx0) \
				and at.x <= float(piece.bx1) and at.y >= float(piece.by0) and at.y <= float(piece.by1):
			_mark(flag_for(section_id, i, true))


func _point() -> Vector2:
	if test_point != Vector2.INF:
		return test_point
	if player == null or not is_instance_valid(player):
		player = get_parent().get_node_or_null(^"Player") as Node2D if get_parent() != null else null
	return player.global_position if player != null else Vector2.INF


static func _mark(flag: String) -> void:
	if not GameState.has_flag(flag):
		GameState.set_flag(flag)
