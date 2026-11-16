class_name Hitbox
extends Area2D

## Hasar VEREN alan. Tek sahibi Attack durumudur; başka hiçbir yer
## açıp kapatmaz.
##
## area_entered sinyalini KULLANMIYORUZ. İki sebep var:
##   1. Hitbox, hedefle zaten çakışırken açılırsa o sinyal hiç gelmez.
##      Düşmana yapışıkken saldırınca vuruşun boşa gitmesi tam olarak
##      budur.
##   2. Aynı alan tek bir vuruş içinde birden fazla sinyal üretebilir;
##      3'lü komboda bu, çift hasar olarak geri döner.
## Yerine her karede tarayıp "daha vurmadıklarımı" vuruyoruz.

signal hit_landed(attack: AttackData, target: Node)

@onready var _shape: CollisionShape2D = $CollisionShape2D

var _attack: AttackData = null
var _facing: int = 1
## Bu vuruşta çarptığımız hurtbox'ların kimlikleri. Her activate'te
## temizlenir: aynı vuruş bir hedefe bir kez girer.
var _already_hit: Array[int] = []


func _ready() -> void:
	monitoring = false
	monitorable = false
	set_physics_process(false)
	# Şekil kaynağı sahne dosyasında paylaşılıyor olabilir. Kendi
	# kopyamızı almazsak bir vuruşun boyutu bütün Player örneklerini
	# değiştirir.
	if _shape.shape != null:
		_shape.shape = _shape.shape.duplicate()


func activate(attack: AttackData, facing: int) -> void:
	_attack = attack
	_facing = facing
	_already_hit.clear()

	var rect := _shape.shape as RectangleShape2D
	if rect != null:
		rect.size = attack.hitbox_size
	_shape.position = Vector2(attack.hitbox_offset.x * facing, attack.hitbox_offset.y)

	monitoring = true
	set_physics_process(true)


func deactivate() -> void:
	monitoring = false
	set_physics_process(false)
	_attack = null
	_already_hit.clear()


func _physics_process(_delta: float) -> void:
	if _attack == null:
		return

	for area in get_overlapping_areas():
		var hurtbox := area as Hurtbox
		if hurtbox == null:
			continue
		var id := hurtbox.get_instance_id()
		if _already_hit.has(id):
			continue
		_already_hit.append(id)
		hurtbox.take_hit(_attack, _facing)
		hit_landed.emit(_attack, hurtbox.owner)
