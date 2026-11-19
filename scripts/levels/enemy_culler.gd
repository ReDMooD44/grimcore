class_name EnemyCuller
extends Node

## Telefon performansı: oyuncuya yatayda RANGE pikselden uzak düşmanları
## uyutur (process_mode = DISABLED), yaklaşınca uyandırır. Düşman kodu bunu
## bilmiyor; uyuyan düşman olduğu yerde bekliyor.
##
## Boss'lar ve kilitli arena düşmanları ("/arena_" kimlikli) hiç uyutulmaz.
## Oyuncu: player atanmışsa o, değilse üst düğümün "Player" çocuğu.

const RANGE := 2200.0
const INTERVAL := 0.25

var player: Node2D = null
var _timer: float = 0.0


func _physics_process(delta: float) -> void:
	_timer -= delta
	if _timer > 0.0:
		return
	_timer = INTERVAL
	if player == null or not is_instance_valid(player):
		player = get_parent().get_node_or_null(^"Player") as Node2D if get_parent() != null else null
		if player == null:
			return
	var px := player.global_position.x
	for node in get_tree().get_nodes_in_group(Enemy.GROUP):
		var enemy := node as Enemy
		if enemy == null or enemy.is_dead or enemy.data == null or enemy.data.is_boss \
				or enemy.spawn_id.contains("/arena_"):
			continue
		var far := absf(enemy.global_position.x - px) > RANGE
		var mode := Node.PROCESS_MODE_DISABLED if far else Node.PROCESS_MODE_INHERIT
		if enemy.process_mode != mode:
			enemy.process_mode = mode
