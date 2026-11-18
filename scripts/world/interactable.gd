class_name Interactable
extends Area2D

## Oyuncu alanın içindeyken etkileşim tuşuyla (E / ↑) tetiklenen nesnelerin
## tabanı: tapınak, sandık; ileride kapı, kol, NPC.
##
## Alt sınıf şunları doldurur: can_interact(), interact(), touch_label()
## (tuşsuz kısa ad: "Aç", "Tapınak") ve gerekiyorsa _player_entered() /
## _player_exited(). Bilgi yazısı bilgisayarda "[E] " + ad, telefonda yalnızca
## ad; telefonda Saldır düğmesinin yazısı da bu ad oluyor. Kendi _ready'sini
## yazan alt sınıf super() çağırmalı.
##
## Alanın collision_mask'ı oyuncu gövdesinin katmanını (2) görmeli.

## Varsa "Prompt" adlı Label çocuğu, oyuncu yakındayken gösterilir.
@onready var _prompt: Label = get_node_or_null(^"Prompt") as Label

var player_inside: bool = false

## Bütün etkileşim alanları bu grupta: dokunmatik Etkileşim düğmesi
## yakında bir tane var mı diye bakıyor.
const GROUP := &"interactables"


func _ready() -> void:
	add_to_group(GROUP)
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	refresh_prompt()


func _physics_process(_delta: float) -> void:
	if player_inside and can_interact() and Input.is_action_just_pressed(&"interact"):
		interact()
		refresh_prompt()


func can_interact() -> bool:
	return true


func interact() -> void:
	pass


## Tuşsuz kısa ad: bilgi yazısı ve telefonda Saldır düğmesinin yazısı.
func touch_label() -> String:
	return "Etkileşim"


## Bilgi yazısının tuşsuz metni.
func prompt_text() -> String:
	return touch_label()


func prompt_label() -> Label:
	return _prompt


func _player_entered() -> void:
	pass


func _player_exited() -> void:
	pass


func refresh_prompt() -> void:
	if _prompt == null:
		return
	_prompt.visible = player_inside and can_interact()
	if _prompt.visible:
		_prompt.text = prompt_text() if TouchControls.is_touch_device() else "[E] " + prompt_text()


func _on_body_entered(body: Node2D) -> void:
	if body is Player:
		player_inside = true
		_player_entered()
		refresh_prompt()


func _on_body_exited(body: Node2D) -> void:
	if body is Player:
		player_inside = false
		_player_exited()
		refresh_prompt()
