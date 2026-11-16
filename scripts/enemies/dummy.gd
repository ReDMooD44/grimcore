class_name Dummy
extends CharacterBody2D

## Test kuklası. Yapay zekâsı yok, yürümez, saldırmaz. Tek işi vuruşu
## algılamak ve bunu görünür kılmak: beyaza patlar, ezilip geri açılır,
## geriye savrulur.
##
## Ölmüyor. Canı bitince kısa bir süre sonra dolup ayakta kalıyor,
## böylece komboyu yeniden denemek için sahneyi tekrar başlatman
## gerekmiyor.

signal health_changed(current: int, maximum: int)
signal broke

## Üç vuruşluk kombo 80 hasar veriyor, yani iki kombo barı bitiriyor.
@export var max_health: int = 160
@export var gravity: float = 1750.0
## Savrulmanın sönme hızı. Düşürürsen daha uzağa kayar.
@export var knockback_friction: float = 2000.0

@export_group("Vuruş geri bildirimi")
## Beyazlamanın sönme süresi.
@export_range(0.01, 0.5, 0.01) var flash_duration: float = 0.09
## 1'in üzerindeki değerler beyaza kırpılır; "hit flash" bu demek.
@export var flash_color: Color = Color(5.0, 5.0, 5.0, 1.0)
## Vuruşta gövdenin ezilme miktarı.
@export var squash: Vector2 = Vector2(0.8, 1.2)
@export_range(0.05, 1.0, 0.05) var squash_recover: float = 0.35
## Can bitince dolmasını bekleyen süre.
@export_range(0.0, 3.0, 0.05) var respawn_delay: float = 0.5

@onready var visual: Node2D = $Visual
@onready var hurtbox: Hurtbox = $Hurtbox

var health: int = 0

var _flash_tween: Tween = null
var _squash_tween: Tween = null
var _refilling: bool = false


func _ready() -> void:
	health = max_health
	hurtbox.hit_taken.connect(_on_hit_taken)
	health_changed.emit(health, max_health)


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y = minf(velocity.y + gravity * delta, 1200.0)
	velocity.x = move_toward(velocity.x, 0.0, knockback_friction * delta)
	move_and_slide()


func _on_hit_taken(attack: AttackData, from_direction: int) -> void:
	health = maxi(health - attack.damage, 0)
	health_changed.emit(health, max_health)

	# Savrulma yönü saldıranın baktığı yöne bağlı, kuklanın yerine değil.
	velocity = Vector2(attack.knockback.x * from_direction, attack.knockback.y)

	_flash()
	_squash()

	if health == 0 and not _refilling:
		_refilling = true
		broke.emit()
		_refill()


func _flash() -> void:
	if _flash_tween != null and _flash_tween.is_running():
		_flash_tween.kill()
	visual.modulate = flash_color
	_flash_tween = create_tween()
	_flash_tween.tween_property(visual, ^"modulate", Color.WHITE, flash_duration)


func _squash() -> void:
	if _squash_tween != null and _squash_tween.is_running():
		_squash_tween.kill()
	visual.scale = squash
	_squash_tween = create_tween()
	_squash_tween.set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	_squash_tween.tween_property(visual, ^"scale", Vector2.ONE, squash_recover)


func _refill() -> void:
	var timer := get_tree().create_timer(respawn_delay)
	await timer.timeout
	if not is_inside_tree():
		return
	health = max_health
	health_changed.emit(health, max_health)
	_refilling = false
