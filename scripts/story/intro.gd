extends Control

## Yeni oyunun girişi (scenes/ui/intro.tscn): hikaye kartları, sonra eğitim
## bölümü. Kartlar atlanabilir.

const NEXT_SCENE := "res://scenes/levels/tutorial.tscn"


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var cards := StoryCards.new(StoryText.INTRO)
	cards.finished.connect(func() -> void: SceneFader.change_scene(NEXT_SCENE))
	add_child(cards)


func cards() -> StoryCards:
	return get_child(0) as StoryCards
