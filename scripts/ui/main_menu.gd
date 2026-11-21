extends Control

## Açılış menüsü: Devam et, Yeni oyun, Çıkış.
##
## Devam et: oyunu yükler (açılışla aynı sonuç: can ve iksir dolu, geçici
## düşmanlar ve boss'lar yerinde) ve son tapınağın kısmına gider. Kayıt
## yoksa sönük. Yeni oyun: kayıt varsa önce onay ister; eski kaydı silmez,
## tarihli bir yedeğe taşır (SaveManager.backup_and_clear), hikayenin
## giriş kartlarını ve eğitim bölümünü açar; eğitim bitince kamp. Jenerik:
## yapımcılar ve lisanslar.

const INTRO_SCENE := "res://scenes/ui/intro.tscn"
const CREDITS_SCENE := "res://scenes/ui/credits.tscn"

var _main: VBoxContainer = null
var _confirm: VBoxContainer = null
var _continue: Button = null


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	get_tree().paused = false
	_build()
	_continue.disabled = not SaveManager.has_save()
	(_main.get_child(0) as Button).grab_focus() if not _continue.disabled \
		else (_main.get_child(1) as Button).grab_focus()


## Devam et'in gideceği sahne: kontrol noktasının kısmı.
func continue_target() -> String:
	return GameState.checkpoint.scene_path


func continue_game() -> void:
	GameState.load_game()
	SceneFader.change_scene(continue_target())


func new_game() -> void:
	if SaveManager.has_save() and not _confirm.visible:
		_main.visible = false
		_confirm.visible = true
		(_confirm.get_child(1) as Button).grab_focus()
		return
	SaveManager.backup_and_clear()
	GameState.load_game()
	SceneFader.change_scene(new_game_target())


## Yeni oyunun ilk sahnesi: giriş kartları (sonra eğitim, sonra kamp).
func new_game_target() -> String:
	return INTRO_SCENE


func _cancel_new_game() -> void:
	_confirm.visible = false
	_main.visible = true
	(_main.get_child(1) as Button).grab_focus()


func _build() -> void:
	var shade := ColorRect.new()
	shade.color = Color(0.07, 0.07, 0.11, 1)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var column := VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 22)
	center.add_child(column)
	var title := Label.new()
	title.text = "GRIMCORE"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override(&"font_size", 64)
	title.add_theme_color_override(&"font_color", Color(0.85, 0.8, 0.65))
	column.add_child(title)

	_main = _button_column(column, [["Devam et", continue_game], ["Yeni oyun", new_game],
		["Jenerik", func() -> void: SceneFader.change_scene(CREDITS_SCENE)],
		["Çıkış", func() -> void: get_tree().quit()]])
	_continue = _main.get_child(0) as Button

	_confirm = VBoxContainer.new()
	_confirm.add_theme_constant_override(&"separation", 12)
	column.add_child(_confirm)
	var warn := Label.new()
	warn.text = "Eski kayıt silinmeyecek, yedeğe taşınacak.\nYeni oyun başlasın mı?"
	warn.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	warn.add_theme_font_size_override(&"font_size", 20)
	_confirm.add_child(warn)
	for entry in [["Evet, yedekle ve başla", new_game], ["Vazgeç", _cancel_new_game]]:
		_confirm.add_child(_make_button(entry[0], entry[1]))
	_confirm.visible = false


func _button_column(parent: Node, entries: Array) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.add_theme_constant_override(&"separation", 12)
	parent.add_child(box)
	for entry in entries:
		box.add_child(_make_button(entry[0], entry[1]))
	return box


func _make_button(text: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(360, 70)
	button.add_theme_font_size_override(&"font_size", 26)
	button.pressed.connect(action)
	return button
