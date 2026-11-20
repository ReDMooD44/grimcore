class_name SkinRig
extends AnimatedSprite2D

## Karakterin görseli: Visual düğümünün içine takılan AnimatedSprite2D.
## Oyun koduna dokunmuyor; her karede sahibinin durumuna bakıp animasyonu
## seçiyor. Sola dönme (Visual.scale.x), hasar parlaması ve ölümde solma
## (Visual.modulate) Visual üzerinden olduğu için kendiliğinden geçerli.
##
##   oyuncu   AnimationPlayer'daki animasyon (idle, run, attack_1 ...) aynı
##            adla; Hurt ve Block durumları, can bitince death. Saldırı ve
##            dash gibi tek seferlik animasyonlar AnimationPlayer'dakiyle
##            aynı sürede oynatılıyor.
##   düşman   Idle -> idle, Patrol/Chase/Keep -> walk, Attack/Shoot -> attack
##            (uyarı + vuruş + toparlanma süresine yayılmış), Dead -> death,
##            can düşünce kısa hurt.
##   mermi    tek döngü.
##   sandık   kapalıyken idle; açılınca open bir kez (yüklenirken açıksa son
##            karede).
##   portal   açıkken idle (dönen halka), kapalıyken locked (karanlık kemer).

enum Kind { PLAYER, ENEMY, PROJECTILE, CHEST, PORTAL, LOOP }

const NAME := &"Skin"
const HURT_TIME := 0.22

var kind: Kind = Kind.PLAYER
var skin: StringName = &""
var _owner: Node = null
var _current: StringName = &""
var _last_position: float = -1.0
var _hurt_left: float = 0.0


func setup(owner_node: Node, skin_id: StringName, rig_kind: Kind, tint: Color = Color.WHITE) -> void:
	_owner = owner_node
	skin = skin_id
	kind = rig_kind
	name = NAME
	centered = false
	sprite_frames = SkinCatalog.frames(skin_id)
	flip_h = bool(SkinCatalog.info(skin_id).get("flip", false))
	self_modulate = Color(SkinCatalog.info(skin_id).get("tint", Color.WHITE)) * tint
	var size := SkinCatalog.scale_for(skin_id)
	scale = Vector2(size, size)
	if kind == Kind.ENEMY:
		(owner_node as Enemy).health_changed.connect(_on_health_changed)
	if kind == Kind.CHEST and owner_node.is_open():
		_physics_process(0.0)
		return
	_show(&"idle", true)


func current() -> StringName:
	return _current


## Fizik karesinde: durum orada değişiyor, görsel aynı karede izlesin.
func _physics_process(delta: float) -> void:
	if not is_instance_valid(_owner) or sprite_frames == null:
		return
	match kind:
		Kind.PLAYER:
			_update_player()
		Kind.ENEMY:
			_hurt_left = maxf(_hurt_left - delta, 0.0)
			_update_enemy()
		Kind.CHEST:
			var opened: bool = _owner.is_open()
			if opened and _current != &"open":
				var already := _current == &""
				_show(&"open")
				if already:
					frame = sprite_frames.get_frame_count(&"open") - 1
					stop()
		Kind.PORTAL:
			_show(&"idle" if _owner.is_open() else &"locked")


func _update_player() -> void:
	var player := _owner as Player
	var state: StringName = player.state_machine.current_state.name if player.state_machine.current_state else &""
	if GameState.health() <= 0:
		_show(&"death")
		return
	if state == &"Hurt":
		_show(&"hurt")
		return
	if state == &"Block":
		_show(&"block")
		return
	var anim := player.anim
	var name_now := StringName(anim.current_animation)
	if name_now == &"" or not sprite_frames.has_animation(name_now):
		return
	var position_now := anim.current_animation_position
	# Aynı animasyon baştan başladıysa (art arda iki 1. vuruş) görseli de başlat.
	var restarted := name_now == _current and position_now + 0.001 < _last_position \
		and not sprite_frames.get_animation_loop(name_now)
	_last_position = position_now
	if name_now != _current or restarted:
		_show(name_now, restarted)
		_fit(anim.current_animation_length / maxf(absf(anim.speed_scale), 0.01))


func _update_enemy() -> void:
	var enemy := _owner as Enemy
	var state: StringName = enemy.state_machine.current_state.name if enemy.state_machine.current_state else &""
	if enemy.is_dead:
		state = &"Dead"
	match state:
		&"Dead":
			_show(&"death")
		&"Attack", &"Shoot":
			if _current != &"attack" and _current != &"shoot":
				var anim := &"shoot" if state == &"Shoot" and sprite_frames.has_animation(&"shoot") else &"attack"
				_show(anim)
				_fit(enemy.data.windup + enemy.data.active + enemy.data.recovery)
		_:
			if _hurt_left > 0.0 and sprite_frames.has_animation(&"hurt"):
				_show(&"hurt")
			else:
				_show(&"walk" if state in [&"Patrol", &"Chase", &"Keep"] else &"idle")


## Animasyonu (varsa) oynatır; zaten oynuyorsa yalnızca restart'ta baştan.
func _show(anim: StringName, restart: bool = false) -> void:
	if not sprite_frames.has_animation(anim):
		anim = &"idle"
	if anim == _current and not restart:
		return
	_current = anim
	speed_scale = 1.0
	offset = SkinCatalog.anchor(skin, anim)
	play(anim)
	frame = 0


## Tek seferlik animasyonu verilen süreye sığdırır.
func _fit(seconds: float) -> void:
	if seconds <= 0.0 or sprite_frames.get_animation_loop(_current):
		return
	var natural := sprite_frames.get_frame_count(_current) / maxf(sprite_frames.get_animation_speed(_current), 0.01)
	speed_scale = clampf(natural / seconds, 0.25, 6.0)


func _on_health_changed(current_health: int, _maximum: int) -> void:
	if current_health > 0 and _current != &"attack" and _current != &"shoot":
		_hurt_left = HURT_TIME
