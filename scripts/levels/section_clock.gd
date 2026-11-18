class_name SectionClock
extends Node

## Kısmın kökünde durur. Kısımda geçen oyun süresini sayar (pause'da ve
## menüde durur) ve kısımdan çıkarken (sahne değişince ya da oyun
## kapanınca) godot.log'a bir satır yazar:
##
##     [Kısım] 1-2: 11:42, ölüm 1, öldürülen 17
##
## HUD'daki zamanlayıcı da bunu okuyor (grup section_clock).

const GROUP := &"section_clock"

@export var section_id: String = ""

var _elapsed: float = 0.0
var _deaths: int = 0
var _kills: int = 0


func _enter_tree() -> void:
	add_to_group(GROUP)


func _ready() -> void:
	GameState.player_died.connect(func(_lost: int) -> void: _deaths += 1)
	GameState.enemy_killed.connect(func(_id: String) -> void: _kills += 1)


func _process(delta: float) -> void:
	_elapsed += delta


## Kısımda geçen oyun süresi (saniye).
func elapsed() -> float:
	return _elapsed


func _exit_tree() -> void:
	if section_id.is_empty():
		return
	print(format_line(section_id, _elapsed, _deaths, _kills))


static func format_line(id: String, seconds: float, deaths: int, kills: int) -> String:
	var total := floori(seconds)
	return "[Kısım] %s: %d:%02d, ölüm %d, öldürülen %d" % [id, total / 60, total % 60, deaths, kills]
