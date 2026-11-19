class_name HitStop
extends Node

## Vuruş donması: oyuncunun isabetinde bütün dünya (Engine.time_scale)
## kısa süre donar. Kritik 0.07, ağır vuruş (3. kombo) 0.06, diğerleri
## 0.04 saniye. Düşmanın vuruşu dondurmaz; oyun duraklatılmışken başlamaz.
##
## Süre fizik karesi başına sabit adımla sayılıyor (yavaşlatılmış delta
## değil): telefonda gerçek zamana denk, testte belirlenimci.

const NORMAL := 0.04
const HEAVY := 0.06
const CRIT := 0.07
## Saldırı verisinde hit_stop bu kadar ya da fazlaysa vuruş ağır sayılır.
const HEAVY_DATA := 0.06
## Donarken zaman ölçeği. 0 değil: delta'ya bölen kod sıfıra bölmesin.
const FROZEN_SCALE := 0.05

var _remaining: float = 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	FeelEvents.enemy_hit.connect(_on_enemy_hit)


static func duration(crit: bool, heavy: bool) -> float:
	if crit:
		return CRIT
	return HEAVY if heavy else NORMAL


static func duration_for(packet: DamagePacket) -> float:
	return duration(packet.is_crit, packet.attack != null and packet.attack.hit_stop >= HEAVY_DATA)


func is_active() -> bool:
	return _remaining > 0.0


func start(seconds: float) -> void:
	if seconds <= 0.0 or get_tree().paused:
		return
	_remaining = maxf(_remaining, seconds)
	Engine.time_scale = FROZEN_SCALE


func _on_enemy_hit(_at: Vector2, _dealt: int, crit: bool, heavy: bool, by_player: bool) -> void:
	if by_player:
		start(duration(crit, heavy))


func _physics_process(_delta: float) -> void:
	if _remaining <= 0.0:
		return
	_remaining -= 1.0 / Engine.physics_ticks_per_second
	if _remaining <= 0.0:
		_remaining = 0.0
		Engine.time_scale = 1.0
