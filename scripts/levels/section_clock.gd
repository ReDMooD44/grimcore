class_name SectionClock
extends Node

## Kısmın kökünde durur ve kısımdan çıkarken (sahne değişince ya da oyun
## kapanınca) godot.log'a bir satır yazar:
##
##     [Kısım] 1-2: 11:42, ölüm 1, öldürülen 17
##
## Süre tahminini gerçek oyunla karşılaştırmak için. Menü açıkken saat
## durmuyor: gerçek geçen süre.

@export var section_id: String = ""

var _started_ms: int = 0
var _deaths: int = 0
var _kills: int = 0


func _ready() -> void:
	_started_ms = Time.get_ticks_msec()
	GameState.player_died.connect(func(_lost: int) -> void: _deaths += 1)
	GameState.enemy_killed.connect(func(_id: String) -> void: _kills += 1)


func _exit_tree() -> void:
	if section_id.is_empty():
		return
	print(format_line(section_id, (Time.get_ticks_msec() - _started_ms) / 1000.0, _deaths, _kills))


static func format_line(id: String, seconds: float, deaths: int, kills: int) -> String:
	var total := floori(seconds)
	return "[Kısım] %s: %d:%02d, ölüm %d, öldürülen %d" % [id, total / 60, total % 60, deaths, kills]
