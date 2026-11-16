class_name Player
extends CharacterBody2D

## Gövde ve ortak zemin. Burada HANGİ DURUMDA olduğumuzu bilmiyoruz;
## o bilgi yalnızca StateMachine'de durur.
##
## Player'ın üç işi var:
##   1. Durumların kullandığı ortak hareket parçalarını sunmak
##      (yerçekimi, yatay ivme, sürtünme, yön).
##   2. Giriş tamponlarını tutmak. Akıcılık buradan geliyor: coyote time,
##      zıplama tamponu ve saldırı tamponu, oyuncunun "bir kare erken"
##      bastığı tuşları yok saymaz.
##   3. AnimationPlayer'ın method track'lerinin çağırdığı kancaları
##      barındırmak (anim_ ile başlayanlar).

@export_group("Yatay hareket")
@export var max_speed: float = 330.0
@export var acceleration: float = 3200.0
@export var ground_friction: float = 3400.0
@export var air_friction: float = 1000.0
## Saldırı sırasında daha ağır bir sürtünme: vuruş yerinde kalsın.
@export var attack_friction: float = 1600.0

@export_group("Zıplama")
## Yükseklik = jump_velocity² / (2 * gravity). Şu değerlerle ~77 piksel,
## çift zıplamayla ~154. Platformlar buna göre yerleştirildi.
@export var jump_velocity: float = -520.0
## 1 = çift zıplama. 2 yaparsan üç zıplama olur, kod değişmez.
@export var max_air_jumps: int = 1
## Yerçekimi ve zıplama hızı birlikte yükseltildi: zıplama yüksekliği
## neredeyse aynı kalıyor (~63 piksel) ama havada geçen süre kısalıyor.
## "Ağır" hissin asıl kaynağı yükseklik değil, bu süreydi.
@export var gravity: float = 1750.0
@export var max_fall_speed: float = 1050.0
## Tuş bırakıldığında dikey hız bununla çarpılır: değişken zıplama yüksekliği.
@export_range(0.0, 1.0, 0.05) var jump_cut: float = 0.45
## Kenardan düştükten sonra zıplama hakkının açık kaldığı süre.
@export_range(0.0, 0.3, 0.01) var coyote_time: float = 0.10
## Yere inmeden önce basılan zıplamanın hatırlanma süresi.
@export_range(0.0, 0.3, 0.01) var jump_buffer_time: float = 0.12

@export_group("Dash")
@export var dash_speed: float = 620.0
@export var dash_duration: float = 0.16
@export var dash_cooldown: float = 0.45
@export_range(0.0, 0.3, 0.01) var dash_buffer_time: float = 0.10

@export_group("Saldırı")
## Kombo sırası. Dizinin uzunluğu kombo uzunluğudur: dördüncü bir
## AttackData eklersen 4'lü kombo olur, Attack durumu değişmez.
@export var attacks: Array[AttackData] = []
## Kombo penceresinden hemen önce basılan saldırının hatırlanma süresi.
@export_range(0.0, 0.4, 0.01) var attack_buffer_time: float = 0.18
## Açıkken saldırı tuşunu basılı tutmak komboyu kendiliğinden sürdürür
## ve bittiğinde baştan başlatır. Kapatırsan her vuruş için ayrı basmak
## gerekir.
@export var attack_hold_repeats: bool = true

@onready var anim: AnimationPlayer = $AnimationPlayer
@onready var hitbox: Hitbox = $Hitbox
@onready var visual: Node2D = $Visual
@onready var state_machine: StateMachine = $StateMachine

## -1 sol, +1 sağ.
var facing: int = 1
var air_jumps_left: int = 0
## AnimationPlayer açıp kapatır; Attack durumu okur.
var combo_window_open: bool = false
## Attack durumu ayarlar; hitbox ve lunge kancaları okur.
var current_attack: AttackData = null

var _jump_buffer: float = 0.0
var _attack_buffer: float = 0.0
var _dash_buffer: float = 0.0
var _coyote: float = 0.0
var _dash_cd: float = 0.0
var _hit_stop: float = 0.0


func _ready() -> void:
	air_jumps_left = max_air_jumps
	hitbox.hit_landed.connect(_on_hit_landed)
	# Durum makinesini burada başlatıyoruz, kendi _ready'sinde değil:
	# o sırada yukarıdaki @onready alanları henüz atanmamış olurdu.
	state_machine.start()


func _physics_process(delta: float) -> void:
	_tick_timers(delta)

	# Vuruş donması: kimse hareket etmiyor, animasyon da duruyor.
	if _hit_stop > 0.0:
		return

	# Sıra önemli: önce durumlar hızı ayarlar, sonra gövde hareket eder.
	state_machine.physics_update(delta)
	move_and_slide()

	if is_on_floor():
		air_jumps_left = max_air_jumps
		_coyote = coyote_time


# ---------------------------------------------------------------------------
# Giriş tamponları
# ---------------------------------------------------------------------------

func _tick_timers(delta: float) -> void:
	_jump_buffer = maxf(_jump_buffer - delta, 0.0)
	_attack_buffer = maxf(_attack_buffer - delta, 0.0)
	_dash_buffer = maxf(_dash_buffer - delta, 0.0)
	_coyote = maxf(_coyote - delta, 0.0)
	_dash_cd = maxf(_dash_cd - delta, 0.0)

	if _hit_stop > 0.0:
		_hit_stop = maxf(_hit_stop - delta, 0.0)
		if _hit_stop == 0.0:
			anim.speed_scale = 1.0

	if Input.is_action_just_pressed(&"jump"):
		_jump_buffer = jump_buffer_time
	if Input.is_action_just_pressed(&"attack"):
		_attack_buffer = attack_buffer_time
	if Input.is_action_just_pressed(&"dash"):
		_dash_buffer = dash_buffer_time


## Tampondaki zıplamayı harcar. Harcanmazsa tamponda bekler; bu yüzden
## havada basılan zıplama yere inince tetiklenir.
func consume_jump() -> bool:
	if _jump_buffer <= 0.0:
		return false
	_jump_buffer = 0.0
	return true


## Tampondaki basma harcanır. Tuş basılı tutuluyorsa tampon olmadan da
## sayılır: tek yerde durduğu için bu hem komboyu sürdürmeye hem de
## kombo bitince baştan başlatmaya yetiyor.
func consume_attack() -> bool:
	if _attack_buffer > 0.0:
		_attack_buffer = 0.0
		return true
	return attack_hold_repeats and Input.is_action_pressed(&"attack")


func consume_dash() -> bool:
	if _dash_buffer <= 0.0:
		return false
	_dash_buffer = 0.0
	return true


## Yerde miyiz, ya da kenardan düşmemizin üzerinden az mı geçti?
func has_ground_jump() -> bool:
	return is_on_floor() or _coyote > 0.0


func consume_coyote() -> void:
	_coyote = 0.0


func can_dash() -> bool:
	return _dash_cd <= 0.0


func start_dash_cooldown() -> void:
	_dash_cd = dash_cooldown


# ---------------------------------------------------------------------------
# Durumların kullandığı ortak hareket parçaları
# ---------------------------------------------------------------------------

## -1, 0 veya +1.
func input_direction() -> int:
	return int(signf(Input.get_axis(&"move_left", &"move_right")))


func apply_gravity(delta: float, scale: float = 1.0) -> void:
	velocity.y = minf(velocity.y + gravity * scale * delta, max_fall_speed)


func apply_horizontal(delta: float, dir: int, speed_scale: float = 1.0) -> void:
	if dir == 0:
		apply_friction(delta, ground_friction if is_on_floor() else air_friction)
		return
	set_facing(dir)
	velocity.x = move_toward(velocity.x, dir * max_speed * speed_scale, acceleration * delta)


func apply_friction(delta: float, amount: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, amount * delta)


func set_facing(dir: int) -> void:
	if dir == 0 or dir == facing:
		return
	facing = dir
	visual.scale.x = absf(visual.scale.x) * dir


func start_hit_stop(duration: float) -> void:
	if duration <= 0.0:
		return
	_hit_stop = maxf(_hit_stop, duration)
	anim.speed_scale = 0.0


# ---------------------------------------------------------------------------
# AnimationPlayer method track kancaları
#
# Zamanlamanın tamamı resources/animations/player_anims.tres içinde.
# Bir vuruşu erkene almak için kodu değil, animasyondaki anahtarı kaydır.
# ---------------------------------------------------------------------------

func anim_hitbox_on() -> void:
	if current_attack != null:
		hitbox.activate(current_attack, facing)


func anim_hitbox_off() -> void:
	hitbox.deactivate()


## Kombo penceresini açar/kapatır. Pencere açıkken basılan saldırı
## bir sonraki vuruşa bağlanır; kapandıktan sonra basılan yok sayılır.
func anim_combo_window(open: bool) -> void:
	combo_window_open = open


func anim_lunge() -> void:
	if current_attack != null:
		velocity.x = facing * current_attack.lunge_speed


func _on_hit_landed(attack: AttackData, _target: Node) -> void:
	start_hit_stop(attack.hit_stop)
