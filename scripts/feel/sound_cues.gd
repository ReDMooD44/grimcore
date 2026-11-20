class_name SoundCues
extends Node

## FeelEvents olaylarını AudioManager seslerine çevirir.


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
