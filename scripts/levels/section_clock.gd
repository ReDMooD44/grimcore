class_name SectionClock
extends Node

## Kısmın kökünde durur. Kısımda geçen oyun süresini sayar (pause'da ve
## menüde durur) ve kısımdan çıkarken (sahne değişince ya da oyun
## kapanınca) godot.log'a bir satır yazar:
##
##     [Kısım] 1-2: 11:42, ölüm 1, öldürülen 17
##
## HUD'daki zamanlayıcı saati aramıyor: saat geçen tam saniyeyi
## UiEvents.section_time_changed ile duyuruyor, kalkınca section_clock_stopped.

const GROUP := &"section_clock"

@export var section_id: String = ""

var _elapsed: float = 0.0
var _deaths: int = 0
var _kills: int = 0
var _last_second: int = -1


func _enter_tree() -> void:
	add_to_group(GROUP)


func _ready() -> void:
	GameState.player_died.connect(func(_lost: int) -> void: _deaths += 1)
	GameState.enemy_killed.connect(func(_id: String) -> void: _kills += 1)
	# Ertelenmiş: saat sahnede HUD'dan önce hazır oluyor; HUD aynı karede
	# bağlandıktan sonra ilk "0:00"ı alsın.
	_announce.call_deferred()


func _process(delta: float) -> void:
	_elapsed += delta
	_announce()


func _announce() -> void:
	var second := floori(_elapsed)
	if second != _last_second:
		_last_second = second
		UiEvents.section_time_changed.emit(second)


## Kısımda geçen oyun süresi (saniye).
func elapsed() -> float:
	return _elapsed


func _exit_tree() -> void:
	UiEvents.section_clock_stopped.emit()
	if section_id.is_empty():
		return
	print(format_line(section_id, _elapsed, _deaths, _kills))


static func format_line(id: String, seconds: float, deaths: int, kills: int) -> String:
	var total := floori(seconds)
	return "[Kısım] %s: %d:%02d, ölüm %d, öldürülen %d" % [id, total / 60, total % 60, deaths, kills]
