class_name StateMachine
extends Node

## Çocuk düğümlerini durum olarak toplar ve aralarındaki geçişte tek
## yetkili olur.
##
## Kendi _physics_process'i YOK: sahibi (burada Player) physics_update
## çağırır. Böylece "durumlar hızı ayarlar, sonra gövde hareket eder"
## sırası gözle görünür olur ve karışamaz.

## Durum değiştiğinde haber verir; hata ayıklamak, ses veya efekt
## bağlamak için.
signal state_changed(from: StringName, to: StringName)

## Boş bırakılırsa ilk çocuk düğüm başlangıç durumu olur.
@export var initial_state: State

var current_state: State = null

## Bu makinenin girdi kuyruğu. Sahibi (Player ya da bir yapay zekâ)
## basmaları buraya iter, durumlar buradan harcar.
var input_queue: InputQueue = InputQueue.new()

var _states: Dictionary = {}


func _ready() -> void:
	for child in get_children():
		var state := child as State
		if state == null:
			push_warning("StateMachine: '%s' bir State değil, atlandı." % child.name)
			continue
		_states[StringName(child.name)] = state
		state.machine = self
		state.transition_requested.connect(_on_transition_requested)

	if initial_state == null and get_child_count() > 0:
		initial_state = get_child(0) as State

	if initial_state == null:
		push_error("StateMachine: hiç durum bulunamadı.")


## Başlangıç durumuna girer. _ready içinde YAPMIYORUZ: çocukların _ready'si
## ebeveynden önce çalışır, yani ilk enter() sırasında Player'ın @onready
## alanları (anim, hitbox) henüz atanmamış olurdu. Bu yüzden başlatma
## yetkisi Player._ready'de.
func start() -> void:
	if initial_state == null:
		return
	current_state = initial_state
	current_state.enter({})


func physics_update(delta: float) -> void:
	if current_state != null:
		current_state.physics_update(delta)


func transition_to(target: StringName, msg: Dictionary = {}) -> void:
	if not _states.has(target):
		push_error("StateMachine: '%s' adında bir durum yok." % target)
		return

	var from: StringName = current_state.name if current_state != null else &""
	if current_state != null:
		current_state.exit()

	current_state = _states[target]
	current_state.enter(msg)
	state_changed.emit(from, target)


func _on_transition_requested(target: StringName, msg: Dictionary) -> void:
	transition_to(target, msg)
