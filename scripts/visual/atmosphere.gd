extends Node

## Atmosfer (autoload). Kısım ya da kamp sahnesi yüklenince sahneye bir
## "Atmosphere" düğümü ekler: karanlık ortam tonu (CanvasModulate), üç
## paralaks katmanı (uzak siluet, orta sütunlar, sis) ve kameraya bağlı
## tek ortam parçacığı yayıcısı. Görünüş ZoneLook'tan; sahne dosyalarına ve
## oyun koduna dokunmuyor. Ana menü ve test sahneleri atmosfersiz.
##
## Işıklar: oyuncunun etrafında sıcak, tapınakta mavi (hafif titreşen),
## portalda mor PointLight2D. Ağaca sonradan girenler de node_added ile.
##
## FPS için: katmanlar açılışta bir kez üretilen küçük dokular, her karede
## çizim yok; parçacık sayısı ve sis kalite ayarına bağlı. GL
## Compatibility'de her ışık menzilindeki her şeyi yeniden çiziyor: gölge
## yok, bütün ışıklar tek bir 128 px doku, ve saniyede 5 kez kameranın
## gördüğü alan dışındaki ışıklar kapatılıyor. Pil tasarrufunda yalnızca
## oyuncunun ışığı.

const ROOT_NAME := &"Atmosphere"
const STONE_FILL := "res://art/tiles/stone_fill.png"
const STONE_TOP := "res://art/tiles/stone_top.png"
const TOP_NAME := &"StoneTop"
const LIGHT_NAME := &"AtmosLight"
const CULL_INTERVAL := 0.2
## Işık türü: dokunun büyütmesi (128 px x), parlaklık, sahibine göre konum.
const LIGHTS := {
	&"player": {"scale": 4.2, "energy": 0.85, "offset": Vector2(0.0, -40.0)},
	&"shrine": {"scale": 3.2, "energy": 1.1, "offset": Vector2(0.0, -60.0)},
	&"portal": {"scale": 2.8, "energy": 1.0, "offset": Vector2(0.0, -60.0)},
}
const MOTES_NAME := &"AmbientMotes"
## Kalite -> ortam parçacığı sayısı.
const MOTES := {"pil": 24, "dengeli": 40, "yuksek": 64}
## Katman: kaydırma oranı, dokunun büyütmesi, z sırası, tabanın dünyadaki y'si.
const PARALLAX := {
	&"far": {"scroll": 0.15, "scale": 2.0, "z": -100, "base": 30.0},
	&"mid": {"scroll": 0.4, "scale": 1.6, "z": -95, "base": 14.0},
	&"fog": {"scroll": 0.7, "scale": 4.0, "z": -90, "base": -40.0},
}

var _scene: Node = null
var _root: Node2D = null
var _look: ZoneLook = null
var _motes: GPUParticles2D = null
## {light, kind, base}; oyuncunun ışığı hiç kapanmaz.
var _lights: Array[Dictionary] = []
var _cull_timer: float = 0.0
var _clock: float = 0.0
static var _light_texture: Texture2D = null


func _ready() -> void:
	Settings.changed.connect(func(key: String) -> void:
		if key == "quality" or key.is_empty():
			_apply_quality())
	get_tree().node_added.connect(func(node: Node) -> void:
		if node is Player or node is Shrine or node is Portal:
			_attach_light.call_deferred(node))


func _process(delta: float) -> void:
	var scene := get_tree().current_scene
	if scene != _scene:
		_scene = scene
		var zone_look := ZoneLook.for_scene(scene.scene_file_path) if scene != null else null
		if zone_look != null:
			apply(scene, zone_look)
	if not is_instance_valid(_root):
		return
	_clock += delta
	_cull_timer -= delta
	if _cull_timer <= 0.0:
		_cull_timer = CULL_INTERVAL
		_cull()
	for entry in _lights:
		if entry.kind == &"shrine" and is_instance_valid(entry.light) and entry.light.enabled:
			entry.light.energy = entry.base + 0.12 * sin(_clock * 2.6 + entry.phase)


## Şu an açık ışık sayısı (konsoldaki fps satırı ve testler için).
func active_lights() -> int:
	var count := 0
	for entry in _lights:
		if is_instance_valid(entry.light) and entry.light.enabled:
			count += 1
	return count


func look() -> ZoneLook:
	return _look if is_instance_valid(_root) else null


func motes() -> GPUParticles2D:
	return _motes if is_instance_valid(_motes) else null


static func quality() -> String:
	return String(Settings.get_value("quality"))


## Katmanları bu sahneye kurar (önceki kurulum varsa kaldırılır).
func apply(scene: Node, zone_look: ZoneLook) -> Node2D:
	var old := scene.get_node_or_null(NodePath(ROOT_NAME))
	if old != null:
		scene.remove_child(old)
		old.queue_free()
	if is_instance_valid(_motes):
		_motes.get_parent().remove_child(_motes)
		_motes.queue_free()
	_look = zone_look
	_root = Node2D.new()
	_root.name = ROOT_NAME
	var tint := CanvasModulate.new()
	tint.color = zone_look.tint
	_root.add_child(tint)
	for layer in ZoneLook.LAYERS:
		_root.add_child(_parallax(zone_look, layer))
	scene.add_child(_root)
	scene.move_child(_root, 0)
	skin_ground(scene, zone_look)
	_lights.clear()
	for node in _owners(scene):
		_attach_light(node)
	_motes = _build_motes(zone_look)
	var camera := _camera(scene)
	if camera != null:
		camera.add_child(_motes)
	else:
		_root.add_child(_motes)
	_apply_quality()
	return _root


func _apply_quality() -> void:
	if not is_instance_valid(_root):
		return
	_cull()
	var level := quality()
	var fog := _root.get_node_or_null(^"Parallax_fog") as CanvasItem
	if fog != null:
		fog.visible = level != "pil"
	if is_instance_valid(_motes):
		_motes.amount = MOTES.get(level, 40)


## Zemin, duvar ve platformların çokgenlerine tekrarlanan taş dokusu ve
## bölgenin tonu; üstü açık olanların üst kenarına yüzey şeridi. Çokgen ve
## çarpışma değişmiyor (doku dünya koordinatında, kendiliğinden tekrar).
## Döşenen çokgen sayısını döndürür.
static func skin_ground(scene: Node, zone_look: ZoneLook) -> int:
	if not ResourceLoader.exists(STONE_FILL):
		return 0
	var fill := load(STONE_FILL) as Texture2D
	var top := load(STONE_TOP) as Texture2D if ResourceLoader.exists(STONE_TOP) else null
	var count := 0
	var stack: Array[Node] = [scene]
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		stack.append_array(node.get_children())
		var polygon := node as Polygon2D
		if polygon == null or polygon.texture != null or polygon.polygon.size() < 4:
			continue
		var body := polygon.get_parent()
		if not (body is StaticBody2D or body is AnimatableBody2D):
			continue
		polygon.texture = fill
		polygon.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		# Gövde koyu, üst yüzey parlak: zemin okunur, ama ekranı kaplamaz.
		polygon.color = zone_look.tile_tint.darkened(0.4)
		count += 1
		if top != null:
			_add_top(polygon, top, zone_look.tile_tint)
	return count


static func _add_top(polygon: Polygon2D, top: Texture2D, tint: Color) -> void:
	var rect := Rect2(polygon.polygon[0], Vector2.ZERO)
	for point in polygon.polygon:
		rect = rect.expand(point)
	if rect.size.x < 24.0:
		return
	var strip := Polygon2D.new()
	strip.name = TOP_NAME
	var height := minf(float(top.get_height()), maxf(rect.size.y, 8.0))
	strip.polygon = PackedVector2Array([Vector2(rect.position.x, 0.0), Vector2(rect.end.x, 0.0),
		Vector2(rect.end.x, height), Vector2(rect.position.x, height)])
	strip.position = Vector2(0.0, rect.position.y - 4.0)
	strip.texture = top
	strip.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	strip.color = tint
	polygon.add_child(strip)


## Işık alacak düğümler: oyuncu, tapınaklar, portallar.
static func _owners(scene: Node) -> Array[Node]:
	var found: Array[Node] = []
	var stack: Array[Node] = [scene]
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		if node is Player or node is Shrine or node is Portal:
			found.append(node)
		stack.append_array(node.get_children())
	return found


func _attach_light(node: Node) -> void:
	if not is_instance_valid(node) or not is_instance_valid(_root) or _look == null:
		return
	if not _root.get_parent().is_ancestor_of(node):
		return
	var kind := &"player" if node is Player else (&"shrine" if node is Shrine else &"portal")
	var info: Dictionary = LIGHTS[kind]
	# Katmanlar yeniden kurulduysa ışık yerinde: yeniden kaydet, rengini güncelle.
	var light := node.get_node_or_null(NodePath(LIGHT_NAME)) as PointLight2D
	for entry in _lights:
		if entry.light == light and light != null:
			return
	var fresh := light == null
	if fresh:
		light = PointLight2D.new()
	light.name = LIGHT_NAME
	light.texture = light_texture()
	light.texture_scale = info.scale
	light.energy = info.energy
	light.position = info.offset
	light.shadow_enabled = false
	light.color = {&"player": _look.player_light, &"shrine": _look.shrine_light,
		&"portal": _look.portal_light}[kind]
	if fresh:
		node.add_child(light)
	_lights.append({"light": light, "kind": kind, "base": info.energy, "phase": randf() * TAU})
	_cull()


## Ekranın (biraz genişletilmiş) dışındaki ışıkları kapatır; pil
## tasarrufunda oyuncununki dışında hepsi kapalı.
func _cull() -> void:
	var viewport := get_viewport()
	var view := viewport.get_canvas_transform().affine_inverse() * viewport.get_visible_rect()
	var others := quality() != "pil"
	var alive: Array[Dictionary] = []
	for entry in _lights:
		if not is_instance_valid(entry.light):
			continue
		var light: PointLight2D = entry.light
		alive.append(entry)
		if entry.kind == &"player":
			light.enabled = true
			continue
		var reach := 64.0 * light.texture_scale
		light.enabled = others and view.grow(reach).has_point(light.global_position)
	_lights = alive


## Bütün ışıkların paylaştığı 128 px yumuşak daire.
static func light_texture() -> Texture2D:
	if _light_texture == null:
		var gradient := Gradient.new()
		gradient.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
		gradient.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.35), Color(1, 1, 1, 0)])
		var texture := GradientTexture2D.new()
		texture.gradient = gradient
		texture.width = 128
		texture.height = 128
		texture.fill = GradientTexture2D.FILL_RADIAL
		texture.fill_from = Vector2(0.5, 0.5)
		texture.fill_to = Vector2(1.0, 0.5)
		_light_texture = texture
	return _light_texture


static func _camera(scene: Node) -> Camera2D:
	var player := scene.get_tree().get_first_node_in_group(&"player")
	if player != null and scene.is_ancestor_of(player):
		return player.get_node_or_null(^"Camera2D") as Camera2D
	return null


static func _parallax(zone_look: ZoneLook, layer: StringName) -> Parallax2D:
	var info: Dictionary = PARALLAX[layer]
	var texture := zone_look.texture_for(layer)
	var scale_by: float = info.scale
	if layer == &"far":
		# Kısa bir arka plan görseli de ekranın tepesine kadar uzansın.
		scale_by = maxf(scale_by, 420.0 / maxf(float(texture.get_height()), 1.0))
	var parallax := Parallax2D.new()
	parallax.name = "Parallax_%s" % layer
	# Yalnızca yatayda paralaks; dikeyde dünyayla birlikte (taban hep zeminin
	# altında kalsın). Parallax2D position'ı kendisi yazıyor: kaydırma
	# scroll_offset ile.
	parallax.scroll_scale = Vector2(info.scroll, 1.0)
	parallax.z_index = info.z
	parallax.scroll_offset = Vector2(0.0, info.base)
	parallax.repeat_size = Vector2(texture.get_width() * scale_by, 0.0)
	parallax.repeat_times = 3
	var sprite := Sprite2D.new()
	sprite.name = "Sprite"
	sprite.texture = texture
	sprite.centered = false
	sprite.scale = Vector2(scale_by, scale_by)
	sprite.position = Vector2(0.0, -texture.get_height() * scale_by)
	# Arka plan ışık almıyor: uzak dağı oyuncunun feneri aydınlatmasın, ve
	# her ışık bu büyük dokuları yeniden çizmesin (GL Compatibility'de ucuz).
	sprite.light_mask = 0
	parallax.add_child(sprite)
	if layer != &"fog":
		# Siluetin altı dolu: kamera aşağı inince boşluk görünmesin.
		var below := ColorRect.new()
		below.color = zone_look.layer_color(layer)
		below.size = Vector2(texture.get_width() * scale_by, 2000.0)
		below.mouse_filter = Control.MOUSE_FILTER_IGNORE
		below.light_mask = 0
		parallax.add_child(below)
	return parallax


static func _build_motes(zone_look: ZoneLook) -> GPUParticles2D:
	var motes := GPUParticles2D.new()
	motes.name = MOTES_NAME
	motes.local_coords = false
	motes.lifetime = 8.0
	motes.preprocess = 8.0
	motes.z_index = -5
	motes.visibility_rect = Rect2(-1000.0, -700.0, 2000.0, 1400.0)
	var material := ParticleProcessMaterial.new()
	material.particle_flag_disable_z = true
	material.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	material.emission_box_extents = Vector3(760.0, 440.0, 1.0)
	var velocity := zone_look.mote_velocity
	material.direction = Vector3(velocity.x, velocity.y, 0.0).normalized()
	material.spread = 55.0
	material.initial_velocity_min = velocity.length() * 0.5
	material.initial_velocity_max = velocity.length() * 1.5
	material.gravity = Vector3.ZERO
	material.scale_min = 1.5
	material.scale_max = 3.5
	material.color = zone_look.mote_color
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.2, 0.8, 1.0])
	gradient.colors = PackedColorArray([Color(1, 1, 1, 0), Color.WHITE, Color.WHITE, Color(1, 1, 1, 0)])
	var ramp := GradientTexture1D.new()
	ramp.gradient = gradient
	material.color_ramp = ramp
	motes.process_material = material
	return motes
