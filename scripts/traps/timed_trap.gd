class_name TimedTrap
extends Node2D

## Belli aralıkla çalışan tuzakların ortak döngüsü:
##
##     bekleme  ->  uyarı (warn_time)  ->  etkin (active_time)  ->  bekleme ...
##
## Bir döngü `period` saniye. `phase` döngünün nereden başlayacağı: yan yana
## heykeller sırayla yansın diye. Görmeden ölmek yok: her etkin evreden önce
## bir uyarı var (warned sinyali, alt sınıfın görsel işareti).
##
## Alt sınıflar _on_warn, _on_fire, _on_stop ve _update(stage, progress)
## kancalarını doldurur.

signal warned
signal fired
signal stopped

@export var damage: int = 12
@export var period: float = 2.4
@export var warn_time: float = 0.5
@export var active_time: float = 0.9
@export var phase: float = 0.0
@export_range(0.0, 2.0, 0.05) var burn: float = 0.0
@export var knockback: Vector2 = Vector2(220.0, -160.0)

var _t: float = 0.0
var _stage: StringName = &"idle"


func _ready() -> void:
	_t = fposmod(phase, period)
	# Boş başlıyor: ilk fizik karesi başlangıç evresine "geçiş" sayılır ve
	# sinyalini yayar. Uyarının ortasından başlayan tuzak da uyarısını verir.
	_stage = &""
	_build()


func stage() -> StringName:
	return _stage


func _physics_process(delta: float) -> void:
	_t = fposmod(_t + delta, period)
	var next := _stage_at(_t)
	if next != _stage:
		_stage = next
		match next:
			&"warn":
				warned.emit()
				_on_warn()
			&"active":
				fired.emit()
				_on_fire()
			&"idle":
				stopped.emit()
				_on_stop()
	_update(_stage, _progress(_t))


func _idle_length() -> float:
	return maxf(period - warn_time - active_time, 0.0)


func _stage_at(t: float) -> StringName:
	var idle := _idle_length()
	if t < idle:
		return &"idle"
	if t < idle + warn_time:
		return &"warn"
	return &"active"


## Bulunulan evrenin ne kadarı geçti (0..1).
func _progress(t: float) -> float:
	var idle := _idle_length()
	match _stage:
		&"idle":
			return t / idle if idle > 0.0 else 1.0
		&"warn":
			return (t - idle) / warn_time if warn_time > 0.0 else 1.0
	return (t - idle - warn_time) / active_time if active_time > 0.0 else 1.0


func _make_damage() -> TrapDamage:
	var area := TrapDamage.new()
	area.damage = damage
	area.burn = burn
	area.knockback = knockback
	area.source = self
	add_child(area)
	return area


# Alt sınıfların kancaları.
func _build() -> void:
	pass


func _on_warn() -> void:
	pass


func _on_fire() -> void:
	pass


func _on_stop() -> void:
	pass


func _update(_stage_name: StringName, _p: float) -> void:
	pass
