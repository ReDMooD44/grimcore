class_name CameraShake
extends Node

## Kamera sarsıntısı: etkin Camera2D'nin offset'ine sönen rastgele sapma.
## Hafif vuruşta az, kritikte ve hasar almada belirgin. Kameranın kendisine
## (sınırlar, yumuşatma) dokunmuyor; yalnızca offset.

const LIGHT := 3.0
const HEAVY := 4.5
const CRIT := 7.0
const HURT := 9.0
const LIGHT_TIME := 0.12
const CRIT_TIME := 0.2
const HURT_TIME := 0.25

var _strength: float = 0.0
var _time: float = 0.0
var _left: float = 0.0
var _camera: Camera2D = null


func _ready() -> void:
	FeelEvents.enemy_hit.connect(_on_enemy_hit)
	FeelEvents.player_hurt.connect(func(_at: Vector2, _dealt: int) -> void: add(HURT, HURT_TIME))


## Şu anki en büyük sapma (piksel); sönerken azalır.
func strength() -> float:
	return _strength * (_left / _time) if _left > 0.0 and _time > 0.0 else 0.0


func add(power: float, time: float) -> void:
	if power >= strength():
		_strength = power
		_time = time
		_left = time


func _on_enemy_hit(_at: Vector2, _dealt: int, crit: bool, heavy: bool, by_player: bool) -> void:
	if not by_player:
		return
	if crit:
		add(CRIT, CRIT_TIME)
	else:
		add(HEAVY if heavy else LIGHT, LIGHT_TIME)


func _process(delta: float) -> void:
	var camera := get_viewport().get_camera_2d()
	if camera != _camera:
		_reset(_camera)
		_camera = camera
	if _camera == null:
		return
	if _left <= 0.0:
		if _camera.offset != Vector2.ZERO:
			_camera.offset = Vector2.ZERO
		return
	var power := strength()
	_left = maxf(_left - delta, 0.0)
	_camera.offset = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * power if _left > 0.0 else Vector2.ZERO


## Türsüz: sahne değişince eski kamera silinmiş olabilir; silinmiş nesneyi
## Camera2D türlü bir parametreye vermek hata veriyor.
static func _reset(camera: Variant) -> void:
	if is_instance_valid(camera):
		(camera as Camera2D).offset = Vector2.ZERO
