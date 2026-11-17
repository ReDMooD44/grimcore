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

## Hasar paketi alıcıdan döndükten sonra yayınlanır: packet.dealt artık
## zırhtan sonra gerçekten düşen canı taşıyor.
signal hit_landed(packet: DamagePacket, target: Node)

@onready var _shape: CollisionShape2D = $CollisionShape2D

var _attack: AttackData = null
var _facing: int = 1
var _stats: PlayerStats = null
var _rng: RandomNumberGenerator = null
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


## stats null ise (statı olmayan bir saldıran) çarpan ve kritik yok.
func activate(attack: AttackData, facing: int, stats: PlayerStats = null,
		rng: RandomNumberGenerator = null) -> void:
	_attack = attack
	_facing = facing
	_stats = stats
	_rng = rng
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
		# Kritik zarı her hedef için ayrı atılır.
		var packet := CombatMath.make_packet(_attack, _stats, _facing, _rng)
		packet.source = owner
		hurtbox.take_hit(packet)
		hit_landed.emit(packet, hurtbox.owner)
