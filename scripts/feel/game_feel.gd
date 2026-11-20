extends Node

## Vuruş hissi dağıtıcısı (autoload GameFeel, scenes/feel/game_feel.tscn).
## Ağaca giren düğümleri izler ve ham sinyallerini FeelEvents olaylarına
## çevirir; efektler bu sahnenin çocukları ve yalnızca kanalı dinliyor.
##
##   Hurtbox.hit_taken      sahibi oyuncu  -> player_hurt
##                          başka biri     -> enemy_hit
##   Enemy.defeated                        -> enemy_died
##   oyuncunun state_changed  Attack -> swing, Dash -> dash, Jump -> jumped,
##                            Fall'dan Idle/Run -> landed
##   BaseButton.pressed                    -> ui_click
##
## Bağlantı bir kare ertelenerek kuruluyor: sahibinin kendi işleyicisi
## (canı düşüren, packet.dealt'ı dolduran) önce çalışsın.

const HOOKED := &"_feel_hooked"

## Hasar sayıları ve vuruş parçacıkları buraya ekleniyor: dünyayı izleyen
## (follow_viewport) bir CanvasLayer. Dünyanın karanlık tonundan
## (CanvasModulate) etkilenmiyorlar; HUD ile aynı katman numarasında ama
## ağaçta önce geldiği için altında çiziliyor. Sahne değişince temizlenir.
var _overlay: CanvasLayer = null
var _scene: Node = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().node_added.connect(_on_node_added)
	_overlay = CanvasLayer.new()
	_overlay.name = "WorldFx"
	_overlay.layer = 1
	_overlay.follow_viewport_enabled = true
	add_child(_overlay)


func overlay() -> CanvasLayer:
	return _overlay


func _process(_delta: float) -> void:
	var scene := get_tree().current_scene
	if scene != _scene:
		_scene = scene
		for child in _overlay.get_children():
			child.queue_free()


func _on_node_added(node: Node) -> void:
	if node is Hurtbox or node is Enemy or node is Player or node is BaseButton:
		_hook.call_deferred(node)


func _hook(node: Node) -> void:
	if not is_instance_valid(node) or not node.is_inside_tree() or node.has_meta(HOOKED):
		return
	node.set_meta(HOOKED, true)
	if node is Hurtbox:
		(node as Hurtbox).hit_taken.connect(_on_hit_taken.bind(node))
	elif node is Enemy:
		(node as Enemy).defeated.connect(_on_defeated.bind(node))
	elif node is Player:
		var player := node as Player
		player.state_machine.state_changed.connect(_on_player_state.bind(player))
	elif node is BaseButton:
		(node as BaseButton).pressed.connect(func() -> void: FeelEvents.ui_click.emit())


func _on_hit_taken(packet: DamagePacket, hurtbox: Hurtbox) -> void:
	if packet.dealt <= 0 or not is_instance_valid(hurtbox):
		return
	var at := hurtbox.global_position
	if hurtbox.owner is Player:
		FeelEvents.player_hurt.emit(at, packet.dealt)
		return
	var heavy := packet.attack != null and packet.attack.hit_stop >= HitStop.HEAVY_DATA
	FeelEvents.enemy_hit.emit(at, packet.dealt, packet.is_crit, heavy, packet.source is Player)


func _on_defeated(_data: EnemyData, enemy: Enemy) -> void:
	if is_instance_valid(enemy):
		FeelEvents.enemy_died.emit(enemy.global_position)


func _on_player_state(from: StringName, to: StringName, player: Player) -> void:
	if not is_instance_valid(player):
		return
	var at := player.global_position
	match to:
		&"Attack":
			FeelEvents.swing.emit(at)
		&"Dash":
			FeelEvents.dash.emit(at, player.facing)
		&"Jump":
			FeelEvents.jumped.emit(at)
		&"Idle", &"Run":
			if from == &"Fall":
				FeelEvents.landed.emit(at)
