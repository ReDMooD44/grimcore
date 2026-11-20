extends Node

## Atmosfer (autoload). Kısım ya da kamp sahnesi yüklenince sahneye bir
## "Atmosphere" düğümü ekler: karanlık ortam tonu (CanvasModulate), üç
## paralaks katmanı (uzak siluet, orta sütunlar, sis) ve kameraya bağlı
## tek ortam parçacığı yayıcısı. Görünüş ZoneLook'tan; sahne dosyalarına ve
## oyun koduna dokunmuyor. Ana menü ve test sahneleri atmosfersiz.
##
## FPS için: katmanlar açılışta bir kez üretilen küçük dokular, her karede
## çizim yok; parçacık sayısı ve sis kalite ayarına bağlı.

const ROOT_NAME := &"Atmosphere"
const MOTES_NAME := &"AmbientMotes"
## Kalite -> ortam parçacığı sayısı.
const MOTES := {"pil": 24, "dengeli": 40, "yuksek": 64}
## Katman: kaydırma oranı, dokunun büyütmesi, z sırası, tabanın dünyadaki y'si.
const PARALLAX := {
	&"far": {"scroll": 0.15, "scale": 2.0, "z": -100, "base": 160.0},
	&"mid": {"scroll": 0.4, "scale": 2.0, "z": -95, "base": 120.0},
	&"fog": {"scroll": 0.7, "scale": 4.0, "z": -90, "base": -40.0},
}

var _scene: Node = null
var _root: Node2D = null
var _look: ZoneLook = null
var _motes: GPUParticles2D = null


func _ready() -> void:
	Settings.changed.connect(func(key: String) -> void:
		if key == "quality" or key.is_empty():
			_apply_quality())


func _process(_delta: float) -> void:
	var scene := get_tree().current_scene
	if scene == _scene:
		return
	_scene = scene
	var look := ZoneLook.for_scene(scene.scene_file_path) if scene != null else null
	if look != null:
		apply(scene, look)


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
	var level := quality()
	var fog := _root.get_node_or_null(^"Parallax_fog") as CanvasItem
	if fog != null:
		fog.visible = level != "pil"
	if is_instance_valid(_motes):
		_motes.amount = MOTES.get(level, 40)


static func _camera(scene: Node) -> Camera2D:
	var player := scene.get_tree().get_first_node_in_group(&"player")
	if player != null and scene.is_ancestor_of(player):
		return player.get_node_or_null(^"Camera2D") as Camera2D
	return null


static func _parallax(zone_look: ZoneLook, layer: StringName) -> Parallax2D:
	var info: Dictionary = PARALLAX[layer]
	var texture := zone_look.texture_for(layer)
	var scale_by: float = info.scale
	var parallax := Parallax2D.new()
	parallax.name = "Parallax_%s" % layer
	parallax.scroll_scale = Vector2(info.scroll, info.scroll)
	parallax.z_index = info.z
	parallax.position = Vector2(0.0, info.base)
	parallax.repeat_size = Vector2(texture.get_width() * scale_by, 0.0)
	parallax.repeat_times = 3
	var sprite := Sprite2D.new()
	sprite.name = "Sprite"
	sprite.texture = texture
	sprite.centered = false
	sprite.scale = Vector2(scale_by, scale_by)
	sprite.position = Vector2(0.0, -texture.get_height() * scale_by)
	parallax.add_child(sprite)
	if layer != &"fog":
		# Siluetin altı dolu: kamera aşağı inince boşluk görünmesin.
		var below := ColorRect.new()
		below.color = zone_look.layer_color(layer)
		below.size = Vector2(texture.get_width() * scale_by, 2000.0)
		below.mouse_filter = Control.MOUSE_FILTER_IGNORE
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
