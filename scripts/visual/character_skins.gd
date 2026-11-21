extends Node

## Karakter görselleri (autoload CharacterSkins). Ağaca giren oyuncuya,
## düşmanlara ve düşman mermilerine SkinCatalog'daki görselini takar:
## Visual'ın içine bir SkinRig ekler, yer tutucu çokgenleri gizler (silmez;
## kod ve animasyonlar onlara yazmaya devam ediyor, gizliyken zararsız).
## Kalkan görünür kalıyor (oynanış işareti). Saldırı uyarısı (Telegraph,
## turuncu ok) saydam: kullanıcı istemedi, uyarıyı görselin saldırı
## hazırlığı veriyor. Düşman kodu onu aç/kapa yaptığı için gizlemek yetmez,
## modulate ile siliniyor.
##
## Görünüşün dosyası yoksa (ör. git'e girmeyen art/_ozel/) hiçbir şey
## değişmez, karakter çokgeniyle kalır.

## Gizlenmeyen çokgenler.
const KEEP := [&"Shield"]
const TELEGRAPH := &"Telegraph"


func _ready() -> void:
	get_tree().node_added.connect(func(node: Node) -> void:
		if node is Player or node is Enemy or node is EnemyProjectile or node is Chest or node is Portal or node is Shrine:
			_attach.call_deferred(node))


## Görseli takar; takıldıysa rig'i döndürür.
func attach(node: Node) -> SkinRig:
	return _attach(node)


func _attach(node: Node) -> SkinRig:
	if not is_instance_valid(node) or not node.is_inside_tree():
		return null
	if node is EnemyProjectile:
		return _attach_projectile(node)
	if node is Chest or node is Portal or node is Shrine:
		return _attach_prop(node)
	var visual := node.get_node_or_null(^"Visual") as Node2D
	if visual == null or visual.has_node(NodePath(SkinRig.NAME)):
		return null
	var skin := &"player"
	var kind := SkinRig.Kind.PLAYER
	var tint := Color.WHITE
	if node is Enemy:
		skin = SkinCatalog.enemy_skin((node as Enemy).data)
		kind = SkinRig.Kind.ENEMY
		tint = SkinCatalog.enemy_tint((node as Enemy).data)
	if skin == &"" or not SkinCatalog.available(skin):
		return null
	var rig := SkinRig.new()
	rig.setup(node, skin, kind, tint)
	visual.add_child(rig)
	visual.move_child(rig, 0)
	_hide_placeholders(visual)
	return rig


## Sandık, portal, tapınak. Tapınağın taş kaidesi (Base) kalıyor, kristal
## sprite onun üstünde.
func _attach_prop(node: Node2D) -> SkinRig:
	if node.has_node(NodePath(SkinRig.NAME)):
		return null
	var skin := &"shrine"
	var kind := SkinRig.Kind.LOOP
	if node is Chest:
		skin = &"chest_gold" if (node as Chest).item_id != &"" else &"chest_wood"
		kind = SkinRig.Kind.CHEST
	elif node is Portal:
		skin = &"portal"
		kind = SkinRig.Kind.PORTAL
	if not SkinCatalog.available(skin):
		return null
	var rig := SkinRig.new()
	rig.setup(node, skin, kind)
	node.add_child(rig)
	node.move_child(rig, 0)
	if node is Shrine:
		rig.position = Vector2(0.0, -10.0)
	for child in node.get_children():
		if child is Polygon2D:
			child.visible = false
		elif child.name == &"Visual" or child.name == &"Closed" or child.name == &"Opened":
			for part in child.get_children():
				if part is Polygon2D and part.name != &"Base":
					part.visible = false
	return rig


func _attach_projectile(projectile: EnemyProjectile) -> SkinRig:
	if projectile.has_node(NodePath(SkinRig.NAME)):
		return null
	var shooter := _nearest_enemy(projectile)
	var skin := SkinCatalog.projectile_skin(shooter.data if shooter != null else null)
	if skin == &"" or not SkinCatalog.available(skin):
		return null
	var rig := SkinRig.new()
	rig.setup(projectile, skin, SkinRig.Kind.PROJECTILE)
	# Mermide ayak yok: ortası (0, 0)'da.
	rig.centered = true
	rig.offset = Vector2.ZERO
	projectile.add_child(rig)
	for child in projectile.get_children():
		if child is Polygon2D:
			child.visible = false
	return rig


## Mermiyi atan: doğduğu yere en yakın düşman.
func _nearest_enemy(projectile: Node2D) -> Enemy:
	var best: Enemy = null
	var best_distance := 160.0
	for node in get_tree().get_nodes_in_group(Enemy.GROUP):
		var enemy := node as Enemy
		if enemy == null:
			continue
		var distance := enemy.global_position.distance_to(projectile.global_position)
		if distance < best_distance:
			best_distance = distance
			best = enemy
	return best


static func _hide_placeholders(node: Node) -> void:
	for child in node.get_children():
		if child is SkinRig or child.name in KEEP:
			continue
		if child.name == TELEGRAPH and child is CanvasItem:
			(child as CanvasItem).modulate.a = 0.0
			continue
		if child is Polygon2D:
			(child as Polygon2D).visible = false
		_hide_placeholders(child)
