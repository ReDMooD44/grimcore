extends Node

## Tuzak ve oyuncu mermisi görselleri (autoload TrapSkins). Tuzaklar
## görünüşlerini kodla (çokgen) kuruyor; bu düğüm onlar kurulduktan sonra
## çokgeni gizleyip yerine sprite koyuyor. Tuzak kodu, hasar alanları ve
## zamanlama değişmiyor.
##
##   dikenler        kalkmış diken karesi şerit boyunca (stealthix, CC0)
##   ezici           perçinli metal blok (Industrial Traps, CC0)
##   sarkaç          çubuk ve hilal balta bıçağı (Industrial Traps, CC0)
##   ateş heykeli    yana yatırılmış ateş sütunu, alevin görünürlüğünü izler
##                   (Gothicvania Hell Beast, CC0)
##   tuzak oku, oyuncunun ok, arbalet oku, bıçak ve bombası
##                   (Idylwild's Aerial Arsenal, CC0)
##   ok atar         oyulmuş taş blok; uyarı parlaması bloğa geçiyor
##                   (Gothicvania Old Dark Castle, CC0)
##   zehirli su      dalgalanan yüzey çizgisi ve derinleşen yeşil (gölgelendirici)
##   dükkân tezgâhı  kukuletalı tüccar ve tahta tezgâh (OpenGameArt, CC0)
##   kukla           saman hedef kuklası (OpenGameArt, CC0); zırhlısı gri

const ART := "res://art/"
const SPIKE_SHEET := "res://art/traps/spike_trap.png"
const SPIKE_FRAME := 11
const CRUSHER := "res://art/traps/crusher_block.png"
const BLADE := "res://art/traps/axe_blade.png"
const ROD := "res://art/traps/pendulum_rod.png"
const FIRE := "res://art/traps/fire_pillar.png"
const LAUNCHER := "res://art/traps/launcher.png"
const STATUE := "res://art/traps/fire_statue.png"
## Heykel görselinde ağzın konumu (piksel) ve kısım üreticisinin nişi
## heykele göre nereye koyduğu (gen_sections.py: niş (sx-34, y-70), heykel
## (sx, y-20)).
const STATUE_MOUTH := Vector2(41.0, 38.0)
const NICHE_TO_STATUE := Vector2(34.0, 50.0)
const COUNTER := "res://art/world/shop_counter.png"
const DUMMY := "res://art/world/dummy.png"
const WATER_SHADER := "res://scripts/visual/poison_water.gdshader"
## Tezgâh ve kuklanın dünyadaki yüksekliği (piksel).
const COUNTER_HEIGHT := 70.0
const DUMMY_HEIGHT := 58.0
const ARMORED_TINT := Color(0.62, 0.68, 0.8)
## Oklar ve atılan silahlar çizimin 1x boyunda küçük kalıyordu.
const SHOT_SCALE := 1.6
## Ok atarın taşı karanlıkta kayboluyordu: büyük ve aydınlık.
const LAUNCHER_SCALE := 1.5
const LAUNCHER_GLOW := Color(1.7, 1.6, 1.45)
const MARK := &"_trap_skin"
## Silah (eşya kimliği) -> mermi görseli ve görselin kendi açısı.
const SHOTS := {
	&"av_yayi": ["arrow.png", PI * 0.25], &"firtina_yayi": ["arrow.png", PI * 0.25],
	&"zehirli_yay": ["arrow.png", PI * 0.25], &"agir_arbalet": ["bolt.png", PI * 0.25],
	&"firlatma_bicaklari": ["knife.png", 0.0], &"ates_bombasi": ["bomb.png", 0.0],
}

var _fires: Array = []   # [alev çokgeni, sprite]


func _ready() -> void:
	get_tree().node_added.connect(func(node: Node) -> void:
		if node is FireStatue or node is Crusher or node is PendulumBlade or node is TrapArrow \
				or node is Projectile or node.name.begins_with("Spikes") or node is ArrowLauncher \
				or node is PoisonWater or node is ShopCounter or node is Dummy:
			_attach.call_deferred(node))


func attach(node: Node) -> bool:
	return _attach(node)


func _physics_process(_delta: float) -> void:
	var alive: Array = []
	for pair in _fires:
		if is_instance_valid(pair[0]) and is_instance_valid(pair[1]):
			pair[1].visible = pair[0].visible
			alive.append(pair)
	_fires = alive


func _attach(node: Node) -> bool:
	if not is_instance_valid(node) or not node.is_inside_tree() or node.has_meta(MARK):
		return false
	var done := false
	if node is FireStatue:
		done = _fire_statue(node)
	elif node is Crusher:
		done = _crusher(node)
	elif node is PendulumBlade:
		done = _pendulum(node)
	elif node is TrapArrow:
		done = _shot(node, "arrow.png", PI * 0.25)
	elif node is Projectile:
		var id := _weapon_of(node)
		if SHOTS.has(id):
			done = _shot(node, SHOTS[id][0], SHOTS[id][1])
	elif node is ArrowLauncher:
		done = _launcher(node)
	elif node is PoisonWater:
		done = _water(node)
	elif node is ShopCounter:
		done = _counter(node)
	elif node is Dummy:
		done = _dummy(node)
	elif node is Area2D and node.has_node(^"Visual"):
		done = _spikes(node)
	if done:
		node.set_meta(MARK, true)
	return done


static func _texture(path: String) -> Texture2D:
	return load(path) as Texture2D if ResourceLoader.exists(path) else null


func _spikes(node: Node2D) -> bool:
	var sheet := _texture(SPIKE_SHEET)
	var visual := node.get_node(^"Visual") as Polygon2D
	if sheet == null or visual == null:
		return false
	var atlas := AtlasTexture.new()
	atlas.atlas = sheet
	atlas.region = Rect2(SPIKE_FRAME * 32, 6, 32, 24)
	var left := INF
	var right := -INF
	for point in visual.polygon:
		left = minf(left, point.x)
		right = maxf(right, point.x)
	var x := left
	while x < right - 4.0:
		var sprite := Sprite2D.new()
		sprite.texture = atlas
		sprite.centered = false
		sprite.position = Vector2(x - 2.0, -22.0)
		node.add_child(sprite)
		x += 24.0
	visual.visible = false
	return true


func _crusher(node: Crusher) -> bool:
	var texture := _texture(CRUSHER)
	var block := _first_child_with_polygon(node)
	if texture == null or block == null:
		return false
	var polygon := block.get_child(0) as Polygon2D
	for child in block.get_children():
		if child is Polygon2D and child.color.a >= 0.99:
			polygon = child
	var sprite := Sprite2D.new()
	sprite.texture = texture
	sprite.centered = false
	sprite.position = Vector2(-node.block_size.x * 0.5, 0.0)
	sprite.scale = node.block_size / texture.get_size()
	block.add_child(sprite)
	block.move_child(sprite, 0)
	polygon.visible = false
	return true


func _pendulum(node: PendulumBlade) -> bool:
	var blade_texture := _texture(BLADE)
	var arm := _first_child_with_line(node)
	if blade_texture == null or arm == null:
		return false
	for child in arm.get_children():
		if child is Polygon2D:
			child.visible = false
		elif child is Line2D:
			var rod := _texture(ROD)
			if rod != null:
				(child as Line2D).texture = rod
				(child as Line2D).texture_mode = Line2D.LINE_TEXTURE_TILE
				(child as Line2D).width = 6.0
				(child as Line2D).default_color = Color.WHITE
	var blade := Sprite2D.new()
	blade.texture = blade_texture
	blade.position = Vector2(0.0, node.length - 2.0)
	blade.scale = Vector2(0.75, 0.75)
	arm.add_child(blade)
	return true


func _fire_statue(node: FireStatue) -> bool:
	var texture := _texture(FIRE)
	# Alev ve baş heykelin kendi alanları; görünürlüğe bakmak yanılıyordu
	# (giydirme anında heykel püskürtüyorsa alev de görünür).
	var flame := node.get(&"_flame") as Polygon2D
	if texture == null or flame == null:
		return false
	var frames := SpriteFrames.new()
	frames.set_animation_speed(&"default", 10.0)
	for i in 2:
		var atlas := AtlasTexture.new()
		atlas.atlas = texture
		atlas.region = Rect2(i * 74, 0, 74, 160)
		frames.add_frame(&"default", atlas)
	var sprite := AnimatedSprite2D.new()
	sprite.sprite_frames = frames
	sprite.centered = false
	# Sütun aşağıdan yukarı; yana yatırılınca dibi heykelin ağzında.
	sprite.offset = Vector2(-37.0, -160.0)
	sprite.rotation = PI * 0.5 * node.direction
	sprite.position = Vector2(12.0 * node.direction, 0.0)
	sprite.scale = Vector2(0.45, node.flame_length / 150.0)
	sprite.visible = flame.visible
	sprite.play()
	node.add_child(sprite)
	flame.self_modulate.a = 0.0
	_fires.append([flame, sprite])
	_statue_body(node)
	return true


## Heykelin gövdesi: kurukafalı taş sütun; ağzı alevin çıktığı yerde. Baş
## çokgeni saydamlaşıp kalıyor (uyarı parlaması modulate ile ona yazılıyor,
## sütuna da geçsin). Kısım üreticisinin arkaya koyduğu gri niş gizleniyor.
func _statue_body(node: FireStatue) -> void:
	var texture := _texture(STATUE)
	var head := node.get(&"_head") as Polygon2D
	if texture == null or head == null:
		return
	head.color = Color(0.0, 0.0, 0.0, 0.0)
	var sprite := Sprite2D.new()
	sprite.name = &"StatueBody"
	sprite.texture = texture
	sprite.centered = false
	sprite.flip_h = node.direction < 0
	var mouth := STATUE_MOUTH if node.direction >= 0 else Vector2(texture.get_width() - STATUE_MOUTH.x, STATUE_MOUTH.y)
	sprite.position = Vector2(4.0 * node.direction, 0.0) - mouth
	var zone_look := ZoneLook.for_scene(node.owner.scene_file_path if node.owner != null else "")
	if zone_look != null:
		sprite.self_modulate = zone_look.tile_tint
	head.add_child(sprite)
	var parent := node.get_parent()
	if parent == null:
		return
	for other in parent.get_children():
		if not (other is Polygon2D and String(other.name).begins_with("Niche")):
			continue
		if ((other as Node2D).position + NICHE_TO_STATUE).distance_to(node.position) < 4.0:
			(other as Polygon2D).visible = false


func _shot(node: Node2D, file: String, own_angle: float) -> bool:
	var texture := _texture(ART + "projectiles/" + file)
	if texture == null:
		return false
	for child in node.get_children():
		if child is Polygon2D:
			child.visible = false
	var sprite := Sprite2D.new()
	sprite.texture = texture
	sprite.rotation = own_angle
	sprite.scale = Vector2(SHOT_SCALE, SHOT_SCALE)
	node.add_child(sprite)
	return true


## Gövde çokgeni saydamlaşıyor ama kalıyor: uyarı parlaması (modulate) onun
## çocuğu olan bloğa da geçsin.
func _launcher(node: ArrowLauncher) -> bool:
	var texture := _texture(LAUNCHER)
	var body: Polygon2D = null
	for child in node.get_children():
		if child is Polygon2D:
			body = child
	if texture == null or body == null:
		return false
	body.color = Color(0.0, 0.0, 0.0, 0.0)
	var sprite := Sprite2D.new()
	sprite.texture = texture
	sprite.flip_h = node.direction < 0
	sprite.scale = Vector2(LAUNCHER_SCALE, LAUNCHER_SCALE)
	# Taş zeminle aynı: bölgenin zemin tonunu alıyor (kızıl Kül Tapınağı'nda
	# mor kalmasın).
	var zone_look := ZoneLook.for_scene(node.owner.scene_file_path if node.owner != null else "")
	var tint := zone_look.tile_tint if zone_look != null else Color.WHITE
	sprite.self_modulate = LAUNCHER_GLOW * tint
	body.add_child(sprite)
	return true


func _water(node: PoisonWater) -> bool:
	if not ResourceLoader.exists(WATER_SHADER):
		return false
	var surface: Polygon2D = null
	for child in node.get_children():
		if child is Polygon2D and (child as Polygon2D).polygon.size() == 4 and surface == null:
			surface = child
		elif child is Polygon2D:
			(child as Polygon2D).color = Color(0.7, 1.0, 0.45, 0.8)
	if surface == null:
		return false
	var material := ShaderMaterial.new()
	material.shader = load(WATER_SHADER)
	material.set_shader_parameter(&"depth", node.size.y)
	surface.material = material
	surface.color = Color.WHITE
	return true


func _counter(node: ShopCounter) -> bool:
	var texture := _texture(COUNTER)
	var visual := node.get_node_or_null(^"Visual") as Node2D
	if texture == null or visual == null:
		return false
	for child in visual.get_children():
		if child is Polygon2D:
			child.visible = false
	var sprite := Sprite2D.new()
	sprite.texture = texture
	sprite.centered = false
	var size := COUNTER_HEIGHT / texture.get_height()
	sprite.scale = Vector2(size, size)
	sprite.position = Vector2(-texture.get_width() * size * 0.5, -COUNTER_HEIGHT)
	visual.add_child(sprite)
	return true


## Sprite Visual'ın içinde: vuruş parlaması ve ezilme kendiliğinden geçerli.
func _dummy(node: Dummy) -> bool:
	var texture := _texture(DUMMY)
	var visual := node.get_node_or_null(^"Visual") as Node2D
	if texture == null or visual == null:
		return false
	for child in visual.get_children():
		if child is Polygon2D:
			child.visible = false
	var sprite := Sprite2D.new()
	sprite.texture = texture
	sprite.centered = false
	var size := DUMMY_HEIGHT / texture.get_height()
	sprite.scale = Vector2(size, size)
	sprite.position = Vector2(-texture.get_width() * size * 0.5, -DUMMY_HEIGHT)
	if node.data != null and node.data.armor > 0.0:
		sprite.self_modulate = ARMORED_TINT
	visual.add_child(sprite)
	return true


static func _weapon_of(projectile: Projectile) -> StringName:
	var attack: AttackData = projectile.get(&"_attack")
	if attack == null:
		return &""
	return StringName(attack.resource_path.get_slice("::", 0).get_file().get_basename())


static func _first_child_with_polygon(node: Node) -> Node2D:
	for child in node.get_children():
		if child is Node2D and not child is Polygon2D:
			for part in child.get_children():
				if part is Polygon2D:
					return child
	return null


static func _first_child_with_line(node: Node) -> Node2D:
	for child in node.get_children():
		if child is Node2D:
			for part in child.get_children():
				if part is Line2D:
					return child
	return null
