extends TestKit

## Karakter görselleri testi: katalog, oyuncu ve düşman görselleri,
## animasyon seçimi, mermiler, yazı tipi.
##
##     godot --headless --path . res://tests/skin_test.tscn

const PLAYER_SCENE := "res://scenes/player/player.tscn"
const ENEMY_SCENE := "res://scenes/enemies/enemy.tscn"
const ENEMY_DIR := "res://data/enemies/"
const PRIVATE := [&"executioner", &"nightborne"]

var _world: Node2D = null
var _player: Player = null


func _ready() -> void:
	isolate_save()
	print("")
	print("Grimcore karakter görselleri testi")
	_build_world()
	await _step(10)

	_test_catalog()
	await _test_player()
	await _test_enemies()
	await _test_projectile()
	await _test_props()
	await _test_traps()
	await _test_font()

	finish()


# ---------------------------------------------------------------------------
# Katalog
# ---------------------------------------------------------------------------

func _test_catalog() -> void:
	section("Katalog")
	var missing: Array = []
	var broken: Array = []
	for skin in SkinCatalog.SKINS:
		if not SkinCatalog.available(skin):
			if not skin in PRIVATE:
				missing.append(skin)
			continue
		var frames := SkinCatalog.frames(skin)
		for anim in SkinCatalog.info(skin).anims:
			if frames == null or frames.get_frame_count(anim) != int(SkinCatalog.info(skin).anims[anim].get("n", 1)):
				broken.append("%s/%s" % [skin, anim])
	_check("depodaki bütün görünüşlerin dosyaları yerinde", missing.is_empty(), str(missing))
	_check("her animasyonun kare sayısı tanımdaki kadar", broken.is_empty(), str(broken))
	var unmapped: Array = []
	for file in DirAccess.get_files_at(ENEMY_DIR):
		var id := file.get_basename()
		if id.begins_with("z") and not SkinCatalog.ENEMIES.has(StringName(id)):
			unmapped.append(id)
	_check("bölgelerdeki her düşmanın bir görünüşü var", unmapped.is_empty(), str(unmapped))
	var needs := [&"idle", &"walk", &"attack", &"death"]
	var lacking: Array = []
	for id in SkinCatalog.ENEMIES:
		var skin: StringName = SkinCatalog.ENEMIES[id]
		for anim in needs:
			if not SkinCatalog.info(skin).anims.has(anim):
				lacking.append("%s/%s" % [skin, anim])
	_check("düşman görünüşlerinde duruş, yürüme, saldırı ve ölüm var", lacking.is_empty(), str(lacking))
	_check("aynı görünüşün kareleri bir kez kuruluyor (paylaşılıyor)",
		SkinCatalog.frames(&"skeleton") == SkinCatalog.frames(&"skeleton"))
	var height := SkinCatalog.scale_for(&"player") * _idle_height(&"player")
	_check("oyuncunun gövdesi ekranda tanımlı boyda", absf(height - 54.0) < 1.0, "%.1f px" % height)


func _idle_height(skin: StringName) -> float:
	var texture := SkinCatalog.frames(skin).get_frame_texture(&"idle", 0)
	return float(texture.get_image().get_used_rect().size.y)


# ---------------------------------------------------------------------------
# Oyuncu
# ---------------------------------------------------------------------------

func _rig(node: Node) -> SkinRig:
	return node.get_node_or_null(^"Visual/Skin") as SkinRig


func _test_player() -> void:
	section("Oyuncu")
	var rig := _rig(_player)
	_check("oyuncuya Fire Knight görseli takılıyor", rig != null and rig.skin == &"player")
	if rig == null:
		return
	# Kılıcın ucu (atk1/atk2 karelerinden ölçüldü) ayağın ~93 px önünde, yere
	# yakın: vuruş kutusu oraya kadar uzansın.
	var hit_shape := _player.get_node(^"Hitbox/CollisionShape2D") as CollisionShape2D
	var hit_rect := (hit_shape.shape as RectangleShape2D).size
	var reach := hit_shape.position.x + hit_rect.x * 0.5
	var low := hit_shape.position.y + hit_rect.y * 0.5
	_check("kılıç vuruş alanı bıçağın ucuna kadar uzanıyor (≥ 90 px, yere yakın)",
		reach >= 90.0 and low >= -2.0, "uç %.0f px, alt kenar %.0f" % [reach, low])
	var body := _player.get_node(^"Visual/Body") as CanvasItem
	var blade := _player.get_node(^"Visual/SwordPivot/Blade") as CanvasItem
	_check("yer tutucu gövde ve kılıç gizli ama silinmemiş", not body.visible and not blade.visible)
	_check("duruşta idle", rig.current() == &"idle", String(rig.current()))
	var machine := _player.state_machine
	machine.transition_to(&"Attack")
	await _step(2)
	_check("saldırıda 1. vuruş animasyonu", rig.current() == &"attack_1", String(rig.current()))
	_check("vuruş görseli AnimationPlayer'daki süreye sığdırılmış", rig.speed_scale != 1.0, "%.2f" % rig.speed_scale)
	await _step(40)
	machine.transition_to(&"Dash")
	await _step(2)
	_check("dash'te yuvarlanma", rig.current() == &"dash", String(rig.current()))
	await _step(20)
	machine.transition_to(&"Hurt", {"knockback": Vector2(-100.0, -50.0)})
	await _step(2)
	_check("hasar alınca hurt", rig.current() == &"hurt", String(rig.current()))
	await _step(40)
	machine.transition_to(&"Idle")
	await _step(5)
	_player.set_facing(-1)
	await _step(2)
	_check("sola dönünce görsel de dönüyor (Visual üzerinden)", (_player.get_node(^"Visual") as Node2D).scale.x < 0.0)
	_player.set_facing(1)


# ---------------------------------------------------------------------------
# Düşmanlar
# ---------------------------------------------------------------------------

func _spawn(id: String, x: float) -> Enemy:
	var enemy := load(ENEMY_SCENE).instantiate() as Enemy
	enemy.data = load(ENEMY_DIR + id + ".tres") as EnemyData
	enemy.spawn_id = "test/skin_%s_%d" % [id, Time.get_ticks_usec()]
	enemy.position = Vector2(x, 0.0)
	_world.add_child(enemy)
	return enemy


func _test_enemies() -> void:
	section("Düşmanlar")
	await _test_attack_motion()
	var asker := _spawn("z1_kemik_asker", 230.0)
	var okcu := _spawn("z1_kemik_okcu", 1200.0)
	await _step(3)
	var rig := _rig(asker)
	_check("Kemik Asker'e iskelet görseli", rig != null and rig.skin == &"skeleton")
	if rig == null:
		return
	asker.set_telegraph(true)
	_check("gövde ve göz gizli, turuncu saldırı uyarısı açılsa da görünmüyor",
		not (asker.get_node(^"Visual/Body") as CanvasItem).visible
		and not (asker.get_node(^"Visual/Eye") as CanvasItem).visible
		and is_zero_approx(asker.telegraph.modulate.a))
	asker.set_telegraph(false)
	_check("Kemik Okçu'nun kendi okçu iskelet görseli var (kılıçlı iskelet değil)",
		_rig(okcu) != null and _rig(okcu).skin == &"skeleton_archer"
		and _rig(okcu).sprite_frames.has_animation(&"attack"))
	asker.state_machine.transition_to(&"Chase")
	await _step(2)
	_check("kovalarken yürüme", rig.current() == &"walk", String(rig.current()))
	asker.state_machine.transition_to(&"Attack")
	await _step(2)
	_check("saldırıda saldırı animasyonu", rig.current() == &"attack", String(rig.current()))
	asker.state_machine.transition_to(&"Dead")
	await _step(2)
	_check("ölünce ölüm animasyonu", rig.current() == &"death", String(rig.current()))
	okcu.queue_free()

	var boss := _spawn("z1_mahzen_bekcisi", 1500.0)
	await _step(3)
	if SkinCatalog.available(&"executioner"):
		_check("özel klasördeki boss görseli (dosya bu bilgisayarda varken) takılıyor",
			_rig(boss) != null and _rig(boss).skin == &"executioner")
	else:
		_check("özel görsel yokken boss yer tutucusuyla kalıyor",
			_rig(boss) == null and (boss.get_node(^"Visual/Body") as CanvasItem).visible)
	boss.queue_free()

	var plain := load(ENEMY_SCENE).instantiate() as Enemy
	plain.data = (load(ENEMY_DIR + "z1_kemik_asker.tres") as EnemyData).duplicate()
	plain.spawn_id = "test/skin_plain"
	plain.position = Vector2(1800.0, 0.0)
	_world.add_child(plain)
	await _step(3)
	_check("görünüşü olmayan düşman çokgeniyle kalıyor",
		_rig(plain) == null and (plain.get_node(^"Visual/Body") as CanvasItem).visible)
	plain.queue_free()
	await _step(3)


func _test_projectile() -> void:
	section("Mermiler")
	var mage := _spawn("z3_kul_buyucusu", 400.0)
	await _step(3)
	mage.shoot_projectile()
	await _step(3)
	var shot: EnemyProjectile = null
	for child in _world.get_children():
		if child is EnemyProjectile:
			shot = child
	var rig := shot.get_node_or_null(NodePath(SkinRig.NAME)) as SkinRig if shot != null else null
	_check("Kül Büyücüsü'nün mermisi ateş topu görseli", rig != null and rig.skin == &"fireball")
	var polygon_hidden := shot != null and shot.get_children().all(func(c: Node) -> bool:
		return not (c is Polygon2D) or not (c as Polygon2D).visible)
	_check("merminin çokgeni gizli", polygon_hidden)
	mage.queue_free()
	if shot != null:
		shot.queue_free()
	await _step(3)


# ---------------------------------------------------------------------------
# Dünya nesneleri
# ---------------------------------------------------------------------------

func _place(path: String, x: float) -> Node2D:
	var node := load(path).instantiate() as Node2D
	node.position = Vector2(x, 0.0)
	return node


func _test_props() -> void:
	section("Dünya nesneleri")
	var chest := _place("res://scenes/world/chest.tscn", 600.0) as Chest
	chest.persist_id = "test/skin_chest"
	var gold_chest := _place("res://scenes/world/chest.tscn", 700.0) as Chest
	gold_chest.persist_id = "test/skin_chest_item"
	gold_chest.item_id = &"kan_yuzugu"
	var portal := _place("res://scenes/world/portal.tscn", 800.0)
	var shrine := _place("res://scenes/world/shrine.tscn", 1000.0)
	for node in [chest, gold_chest, portal, shrine]:
		_world.add_child(node)
	await _step(3)
	var chest_rig := chest.get_node_or_null(NodePath(SkinRig.NAME)) as SkinRig
	_check("sandıkta ahşap sandık görseli, kapalıyken idle",
		chest_rig != null and chest_rig.skin == &"chest_wood" and chest_rig.current() == &"idle")
	_check("eşyalı sandık altın", gold_chest.get_node_or_null(NodePath(SkinRig.NAME)) != null
		and (gold_chest.get_node(NodePath(SkinRig.NAME)) as SkinRig).skin == &"chest_gold")
	_check("sandığın çokgenleri gizli (açılınca da geri gelmiyor)",
		not (chest.get_node(^"Closed/Box") as CanvasItem).visible and not (chest.get_node(^"Opened/Box") as CanvasItem).visible)
	GameState.collect("test/skin_chest", 0, 0, &"")
	chest._refresh_look()
	await _step(2)
	_check("açılınca açılma animasyonu", chest_rig != null and chest_rig.current() == &"open")
	_check("açık sandığın çokgenleri yine gizli", not (chest.get_node(^"Opened/Box") as CanvasItem).visible)
	var portal_rig := portal.get_node_or_null(NodePath(SkinRig.NAME)) as SkinRig
	_check("açık portalda dönen halka", portal_rig != null and portal_rig.current() == &"idle")
	var shrine_rig := shrine.get_node_or_null(NodePath(SkinRig.NAME)) as SkinRig
	_check("tapınakta kristal, taş kaide kalıyor",
		shrine_rig != null and shrine_rig.skin == &"shrine" and (shrine.get_node(^"Visual/Base") as CanvasItem).visible
		and not (shrine.get_node(^"Visual/Crystal") as CanvasItem).visible)
	for node in [chest, gold_chest, portal, shrine]:
		node.queue_free()
	await _step(3)


# ---------------------------------------------------------------------------
# Tuzaklar
# ---------------------------------------------------------------------------

## Saldırı karesi olmayan Kül Muhafızı ve Alev Cini saldırıyı hareketle
## gösteriyor; bitince yerine dönüyor.
func _test_attack_motion() -> void:
	for id in ["z3_kul_muhafizi", "z3_alev_cini"]:
		var enemy := _spawn(id, 2600.0)
		await _step(3)
		var rig := _rig(enemy)
		enemy.state_machine.transition_to(&"Attack")
		await _step(int((enemy.data.windup * 0.8) * Engine.physics_ticks_per_second))
		var moved := rig != null and rig.in_motion() and (absf(rig.position.x) > 1.0
			or rig.scale.x > SkinCatalog.scale_for(rig.skin) * 1.05)
		await _step(int((enemy.data.windup + enemy.data.active + enemy.data.recovery + 0.3) * Engine.physics_ticks_per_second))
		_check("%s saldırırken hareket ediyor, sonra yerine dönüyor" % id,
			moved and rig != null and not rig.in_motion() and is_zero_approx(rig.position.x),
			"kayma %.1f" % (rig.position.x if rig else -1.0))
		enemy.queue_free()
		await _step(2)


func _sprites_in(node: Node) -> int:
	var count := 0
	for child in node.get_children():
		if child is Sprite2D or child is AnimatedSprite2D:
			count += 1
		count += _sprites_in(child)
	return count


func _test_traps() -> void:
	section("Tuzaklar")
	var spikes := _place("res://scenes/world/spikes.tscn", 1400.0)
	var crusher := _place("res://scenes/traps/crusher.tscn", 1600.0)
	var pendulum := _place("res://scenes/traps/pendulum_blade.tscn", 1800.0)
	var statue := _place("res://scenes/traps/fire_statue.tscn", 2000.0)
	# Kısım üreticisinin heykelin arkasına koyduğu gri niş.
	var niche := Polygon2D.new()
	niche.name = &"Niche"
	niche.polygon = PackedVector2Array([Vector2(0, 0), Vector2(24, 0), Vector2(24, 70), Vector2(0, 70)])
	for node in [spikes, crusher, pendulum, statue]:
		_world.add_child(node)
	niche.position = statue.position - TrapSkins.NICHE_TO_STATUE
	_world.add_child(niche)
	await _step(3)
	_check("dikenlerde diken karesi, çokgen gizli",
		_sprites_in(spikes) >= 3 and not (spikes.get_node(^"Visual") as CanvasItem).visible, str(_sprites_in(spikes)))
	_check("ezicide metal blok, sarkaçta balta bıçağı, heykelde ateş ve kurukafalı taş gövde",
		_sprites_in(crusher) == 1 and _sprites_in(pendulum) == 1 and _sprites_in(statue) == 2
			and statue.find_child("StatueBody", true, false) is Sprite2D,
		"%d / %d / %d" % [_sprites_in(crusher), _sprites_in(pendulum), _sprites_in(statue)])
	var fire: AnimatedSprite2D = null
	for child in statue.get_children():
		if child is AnimatedSprite2D:
			fire = child
	var seen_on := false
	var seen_off := false
	for _i in 240:
		await _step(1)
		if fire != null:
			seen_on = seen_on or fire.visible
			seen_off = seen_off or not fire.visible
	_check("ateş yalnızca heykel püskürtürken görünüyor", seen_on and seen_off)
	_check("heykelin arkasındaki gri niş gizli", not niche.visible)
	# Giydirme anında püskürten heykel de giydiriliyor.
	var firing := _place("res://scenes/traps/fire_statue.tscn", 2300.0)
	_world.add_child(firing)
	(firing.get(&"_flame") as CanvasItem).visible = true
	await _step(3)
	_check("püskürtürken ağaca giren heykel de giydiriliyor",
		firing.find_child("StatueBody", true, false) is Sprite2D and _sprites_in(firing) == 2)
	firing.queue_free()
	niche.queue_free()
	for node in [spikes, crusher, pendulum, statue]:
		node.queue_free()
	await _step(3)


# ---------------------------------------------------------------------------
# Yazı tipi
# ---------------------------------------------------------------------------

func _test_font() -> void:
	section("Yazı tipi")
	var probe := Label.new()
	var font := probe.get_theme_default_font()
	probe.free()
	_check("arayüzün yazı tipi Pixeloid Sans", font != null and font.resource_path.contains("PixeloidSans"),
		font.resource_path if font != null else "yok")
	var missing := ""
	for ch in "çğıİöşüÇĞÖŞÜ0123456789%/:+-.,!?()":
		if font == null or not font.has_char(ch.unicode_at(0)):
			missing += ch
	_check("Türkçe harflerin ve işaretlerin hepsi yazı tipinde", missing.is_empty(), missing)
	var heading := Label.new()
	heading.text = "DÜKKAN"
	var body := Label.new()
	body.text = "Kan Yüzüğü"
	add_child(heading)
	add_child(body)
	await _step(2)
	_check("büyük harfli başlık süslü yazı tipinde, gövde yazısı okunaklıda",
		heading.get_theme_font(&"font") == FontRoles.HEADING_FONT and body.get_theme_font(&"font") != FontRoles.HEADING_FONT)
	var vyaz_missing := ""
	for ch in "ÇĞİÖŞÜ":
		if not FontRoles.HEADING_FONT.has_char(ch.unicode_at(0)):
			vyaz_missing += ch
	_check("başlık yazı tipinde büyük Türkçe harfler var", vyaz_missing.is_empty(), vyaz_missing)
	heading.queue_free()
	body.queue_free()


# ---------------------------------------------------------------------------
# Yardımcılar
# ---------------------------------------------------------------------------

func _build_world() -> void:
	_world = Node2D.new()
	add_child(_world)
	var body := StaticBody2D.new()
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(6000.0, 40.0)
	shape.shape = rect
	shape.position = Vector2(0.0, 20.0)
	body.add_child(shape)
	_world.add_child(body)
	_player = load(PLAYER_SCENE).instantiate() as Player
	_world.add_child(_player)


func _step(frames: int = 1) -> void:
	for _i in frames:
		await get_tree().physics_frame
