class_name SoundCues
extends Node

## FeelEvents ve oyun sinyallerini AudioManager seslerine çevirir. Oyun
## kodu değişmiyor: yalnızca dinleniyor. Sinyali olmayan durumlar (sandık
## açıldı, arena kapandı, boss uyandı) izlenen düğümlerde saniyede birkaç
## kez yoklanıyor.
##
##   block / perfect_block   oyuncu kalkanla karşıladı
##   shoot                   oyuncu mermisi ağaca girdi
##   drink                   iksir sayısı azaldı
##   rest                    tapınakta dinlenildi
##   portal                  portal yolculuğu başladı
##   player_death            oyuncu öldü
##   buy / upgrade           tezgâhta altın, tapınakta ruh harcandı
##   chest_open              sandık açıldı
##   arena_close / _open     arena duvarları kapandı / açıldı
##   trap                    tuzak tetiklendi (oyuncuya yakınsa)
##   boss_roar               boss ilk kez harekete geçti

## Tuzak sesi bu uzaklıktan ötede çalmıyor (her tuzak durmadan tıkırdamasın).
const TRAP_HEARING := 520.0
const POLL := 0.2

var _potions: int = -1
var _gold: int = -1
var _souls: int = -1
## Yoklanan düğümler: [düğüm, son durum].
var _chests: Array = []
var _gates: Array = []
var _bosses: Array = []
var _poll_left: float = POLL


func _ready() -> void:
	FeelEvents.enemy_hit.connect(func(_at: Vector2, _dealt: int, crit: bool, _heavy: bool, _by_player: bool) -> void:
		AudioManager.play(&"crit" if crit else &"hit"))
	FeelEvents.player_hurt.connect(func(_at: Vector2, _dealt: int) -> void: AudioManager.play(&"hurt"))
	FeelEvents.enemy_died.connect(func(_at: Vector2) -> void: AudioManager.play(&"death"))
	FeelEvents.swing.connect(func(_at: Vector2) -> void: AudioManager.play(&"swing", -3.0))
	FeelEvents.dash.connect(func(_at: Vector2, _dir: int) -> void: AudioManager.play(&"dash"))
	FeelEvents.jumped.connect(func(_at: Vector2) -> void: AudioManager.play(&"jump", -4.0))
	FeelEvents.landed.connect(func(_at: Vector2) -> void: AudioManager.play(&"land", -4.0))
	FeelEvents.ui_click.connect(func() -> void: AudioManager.play(&"click", -6.0))

	GameState.rested.connect(func(_id: StringName) -> void: AudioManager.play(&"rest"))
	GameState.travel_requested.connect(func(_path: String, _id: StringName) -> void: AudioManager.play(&"portal"))
	GameState.player_died.connect(func(_lost: int) -> void: AudioManager.play(&"player_death"))
	GameState.potions_changed.connect(_on_potions)
	GameState.gold_changed.connect(_on_gold)
	GameState.souls_changed.connect(_on_souls)
	get_tree().node_added.connect(_on_node_added)


func _on_node_added(node: Node) -> void:
	if node is Player:
		(node as Player).blocked.connect(func(perfect: bool) -> void:
			AudioManager.play(&"perfect_block" if perfect else &"block"))
	elif node is Projectile:
		AudioManager.play(&"shoot", -3.0)
	elif node is TimedTrap:
		(node as TimedTrap).fired.connect(_on_trap_fired.bind(node))
	elif node is Chest:
		_watch.call_deferred(_chests, node)
	elif node is ArenaGate:
		_watch.call_deferred(_gates, node)
	elif node is Enemy:
		_watch_boss.call_deferred(node)


func _watch(list: Array, node: Node) -> void:
	if is_instance_valid(node) and node.is_inside_tree():
		list.append([node, _state_of(node)])


func _watch_boss(enemy: Enemy) -> void:
	if is_instance_valid(enemy) and enemy.data != null and enemy.data.is_boss:
		_bosses.append([enemy, false])


func _physics_process(delta: float) -> void:
	_poll_left -= delta
	if _poll_left > 0.0:
		return
	_poll_left = POLL
	_chests = _poll(_chests, func(was: bool, now: bool) -> void:
		if now and not was:
			AudioManager.play(&"chest_open"))
	_gates = _poll(_gates, func(was: bool, now: bool) -> void:
		if now != was:
			AudioManager.play(&"arena_close" if now else &"arena_open"))
	_bosses = _poll(_bosses, func(was: bool, now: bool) -> void:
		if now and not was:
			AudioManager.play(&"boss_roar", 2.0))


## Değişeni bildirir, ağaçtan çıkanları listeden atar.
func _poll(list: Array, changed: Callable) -> Array:
	var alive: Array = []
	for entry in list:
		if not is_instance_valid(entry[0]):
			continue
		var node: Node = entry[0]
		if not node.is_inside_tree():
			continue
		var now: bool = _boss_awake(node) if node is Enemy else _state_of(node)
		# Boss bir kez uyandıysa öyle kalır: her kovalamaya dönüşte kükremesin.
		if node is Enemy and entry[1]:
			now = true
		if now != entry[1]:
			changed.call(entry[1], now)
			entry[1] = now
		alive.append(entry)
	return alive


static func _state_of(node: Node) -> bool:
	if node is Chest:
		return (node as Chest).is_open()
	if node is ArenaGate:
		return (node as ArenaGate).is_closed()
	return false


## Boss uyandı: kovalıyor ya da saldırıyor.
static func _boss_awake(enemy: Enemy) -> bool:
	if not enemy.can_process() or enemy.state_machine.current_state == null:
		return false
	return enemy.state_machine.current_state.name in [&"Chase", &"Attack", &"Shoot", &"Keep"]


func _on_trap_fired(trap: Node2D) -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Node2D
	if player != null and is_instance_valid(trap) \
			and player.global_position.distance_to(trap.global_position) <= TRAP_HEARING:
		AudioManager.play(&"trap", -6.0)


func _on_potions(current: int, _maximum: int) -> void:
	if _potions >= 0 and current < _potions:
		AudioManager.play(&"drink")
	_potions = current


func _on_gold(gold: int) -> void:
	if _gold >= 0 and gold != _gold and GameState.is_at_shop():
		AudioManager.play(&"buy")
	_gold = gold


func _on_souls(souls: int) -> void:
	if _souls >= 0 and souls < _souls and GameState.current_shrine != &"":
		AudioManager.play(&"upgrade")
	_souls = souls
