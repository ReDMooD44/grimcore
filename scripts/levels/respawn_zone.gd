class_name RespawnZone
extends Area2D

## Haritanın altındaki yakalama alanı. Buraya düşen gövdeyi başladığı
## yere geri koyar.
##
## Bu olmadan kenardan düşen oyuncu sonsuza kadar iniyor: ne ölüyor ne
## geri dönebiliyor, oyun da donmadığı için hata gibi bile görünmüyor.
## Sadece bitmeyen bir düşüş.
##
## Ayar gerektirmiyor: sahne açılırken gövdelerin yerlerini not ediyor,
## böylece kukla da kendi platformuna döner, oyuncunun yerine değil.

## Geri doğan gövdelerin adını yazdır. Hata ayıklarken işe yarıyor.
@export var log_respawns: bool = false

var _home: Dictionary = {}


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	# Not almayı karenin sonuna erteliyoruz. Bizim _ready'miz Player'ınkinden
	# önce çalışıyor, Player ise _ready'sinde son tapınağa ışınlanıyor;
	# hemen not alsaydık oyuncuyu tapınağa değil, sahnedeki ilk yerine
	# geri koyardık.
	_record_homes.call_deferred()


func _record_homes() -> void:
	for body in _collect_bodies(get_tree().current_scene):
		_home[body.get_instance_id()] = body.global_position


func _collect_bodies(root: Node) -> Array[CharacterBody2D]:
	var found: Array[CharacterBody2D] = []
	if root == null:
		return found
	for child in root.get_children():
		var body := child as CharacterBody2D
		if body != null:
			found.append(body)
		found.append_array(_collect_bodies(child))
	return found


func _on_body_entered(node: Node2D) -> void:
	var body := node as CharacterBody2D
	if body == null:
		return

	# Oyuncu kendi işini biliyor: biraz can kaybedip son sağlam zemine döner.
	if body.has_method(&"fell_out"):
		body.call(&"fell_out")
		return

	var id := body.get_instance_id()
	if not _home.has(id):
		push_warning("RespawnZone: '%s' için başlangıç yeri yok." % body.name)
		return

	body.global_position = _home[id]
	body.velocity = Vector2.ZERO

	# Kamera yumuşatması ışınlanmayı uzun bir kaydırmayla takip ediyor;
	# geri doğarken onu sıfırlıyoruz, yoksa birkaç saniye haritada
	# süzülüyormuş gibi görünüyor.
	for child in body.get_children():
		var camera := child as Camera2D
		if camera != null:
			camera.reset_smoothing()

	if log_respawns:
		print("RespawnZone: %s geri doğdu" % body.name)
