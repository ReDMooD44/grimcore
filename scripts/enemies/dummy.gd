class_name Dummy
extends CharacterBody2D

## Test kuklası. Yapay zekâsı yok, yürümez, saldırmaz. Tek işi vuruşu
## algılamak ve bunu görünür kılmak: zırhını uygular, beyaza patlar
## (kritikte altın rengine), ezilip geri açılır, geriye savrulur.
##
## Ölmüyor. Canı bitince `defeated` yayınlıyor (ödülü DefeatReward
## veriyor), kısa süre sonra canı dolup ayakta kalıyor. Böylece komboyu ve
## ekonomiyi yeniden denemek için sahneyi tekrar başlatman gerekmiyor.

signal health_changed(current: int, maximum: int)
## Canı sıfırlandığı an. DefeatReward bunu dinleyip ruhu ve altını
## Defter'e geçiriyor.
signal defeated(data: EnemyData)

## Can, zırh ve ödül. Boş bırakılırsa ödülsüz, zırhsız 160 canlık kukla.
@export var data: EnemyData
@export var gravity: float = 1750.0
## Savrulmanın sönme hızı. Düşürürsen daha uzağa kayar.
@export var knockback_friction: float = 2000.0

@export_group("Vuruş geri bildirimi")
## Beyazlamanın sönme süresi.
@export_range(0.01, 0.5, 0.01) var flash_duration: float = 0.09
## 1'in üzerindeki değerler beyaza kırpılır; "hit flash" bu demek.
@export var flash_color: Color = Color(5.0, 5.0, 5.0, 1.0)
## Kritik vuruşta beyaz yerine bu renk.
@export var crit_flash_color: Color = Color(5.0, 3.6, 0.8, 1.0)
## Vuruşta gövdenin ezilme miktarı.
@export var squash: Vector2 = Vector2(0.8, 1.2)
@export_range(0.05, 1.0, 0.05) var squash_recover: float = 0.35
## Can bitince dolmasını bekleyen süre.
@export_range(0.0, 3.0, 0.05) var respawn_delay: float = 0.5

@onready var visual: Node2D = $Visual
@onready var hurtbox: Hurtbox = $Hurtbox

var health: int = 0
var max_health: int = 0
var status: StatusEffects = null

var _flash_tween: Tween = null
var _squash_tween: Tween = null
var _refilling: bool = false


func _ready() -> void:
	if data == null:
		data = EnemyData.new()
	max_health = data.max_health
	health = max_health
	status = StatusEffects.new()
	status.name = &"StatusEffects"
	add_child(status)
	status.ticked.connect(_on_status_tick)
	hurtbox.hit_taken.connect(_on_hit_taken)
	health_changed.emit(health, max_health)


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y = minf(velocity.y + gravity * delta, 1200.0)
	velocity.x = move_toward(velocity.x, 0.0, knockback_friction * delta)
	move_and_slide()


func _on_hit_taken(packet: DamagePacket) -> void:
	# Gerçekten düşen can: zırhtan sonra, kalan canla sınırlı. Can çalma
	# bu sayıyı kullanıyor; kalan 5 cana 40 vurup 40 can çalmak olmasın.
	var dealt := mini(CombatMath.mitigate(packet.amount, data.armor, packet.armor_pen), health)
	packet.dealt = dealt
	health -= dealt
	health_changed.emit(health, max_health)

	# Savrulma yönü saldıranın baktığı yöne bağlı, kuklanın yerine değil.
	velocity = packet.knockback

	_flash(crit_flash_color if packet.is_crit else flash_color)
	_squash()

	if dealt > 0:
		status.apply(StatusEffects.Kind.BURN, dealt * packet.burn * (1.0 - data.burn_resist))
		status.apply(StatusEffects.Kind.POISON, dealt * packet.poison * (1.0 - data.poison_resist))
	_check_defeated()


## Yanma ve zehir kuklada da işliyor: kampta eşyayı denemek için.
func _on_status_tick(kind: StatusEffects.Kind, amount: int) -> void:
	if _refilling:
		return
	health = maxi(health - amount, 0)
	health_changed.emit(health, max_health)
	_flash(StatusEffects.COLORS[kind])
	_check_defeated()


func _check_defeated() -> void:
	if health == 0 and not _refilling:
		_refilling = true
		status.clear()
		defeated.emit(data)
		_refill()


func _flash(color: Color) -> void:
	if _flash_tween != null and _flash_tween.is_running():
		_flash_tween.kill()
	visual.modulate = color
	_flash_tween = create_tween()
	_flash_tween.tween_property(visual, ^"modulate", Color.WHITE, flash_duration)


func _squash() -> void:
	if _squash_tween != null and _squash_tween.is_running():
		_squash_tween.kill()
	visual.scale = squash
	_squash_tween = create_tween()
	_squash_tween.set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	_squash_tween.tween_property(visual, ^"scale", Vector2.ONE, squash_recover)


## Sahneye bağlı bir tween ile bekliyoruz, SceneTree zamanlayıcısıyla
## değil: kukla bu arada silinirse (ölüp oda yeniden yüklendi) tween de
## onunla gider. Zamanlayıcı ise silinmiş bir nesnede devam etmeye
## çalışıp hata basardı.
func _refill() -> void:
	create_tween().tween_callback(_finish_refill).set_delay(respawn_delay)


func _finish_refill() -> void:
	health = max_health
	health_changed.emit(health, max_health)
	_refilling = false
