class_name MenuPanel
extends CanvasLayer

## Tapınak ve Dükkân menülerinin ortak tabanı. Açılınca oyun ağacı durur
## (zaman, düşmanlar, tuzaklar); menü PROCESS_MODE_ALWAYS ile çalışmaya
## devam eder.
##
## Kurallar:
##   - Başka bir menü ya da pause açıkken (ağaç zaten durmuşken), portal
##     geçişinde ve karartma sürerken açılmaz. Aynı anda tek menü.
##   - Açıkken Esc (pause eylemi) menüyü kapatır ve olayı yutar; pause
##     menüsü açılmaz.
##   - Android geri tuşunu pause menüsü merkezden işler: önce modal_menu
##     grubunda açık bir menü arar ve onu kapatır. Bildirim bütün düğümlere
##     gittiği için menü bunu ayrıca dinlemez; yoksa menü kapanır kapanmaz
##     pause açılırdı.
##
## Alt sınıf görselini kendi sahnesinde kurar, içeriği _on_open'da doldurur
## ve odağı verir.

const GROUP := &"modal_menu"

signal opened
signal closed

var _open: bool = false


func _enter_tree() -> void:
	add_to_group(GROUP)


func _ready() -> void:
	layer = 55
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false


func is_open() -> bool:
	return _open


## Açıldıysa true.
func open() -> bool:
	if _open or not is_inside_tree():
		return false
	if get_tree().paused or GameState.is_traveling() or SceneFader.is_busy():
		return false
	_open = true
	visible = true
	get_tree().paused = true
	_apply_ui_scale()
	_on_open()
	opened.emit()
	return true


func close() -> void:
	if not _open:
		return
	_open = false
	visible = false
	get_tree().paused = false
	_on_close()
	closed.emit()


func _input(event: InputEvent) -> void:
	if _open and event.is_action_pressed(&"pause"):
		close()
		get_viewport().set_input_as_handled()


## Menü yazı boyutu (Settings.effective_ui_scale): katman ölçekleniyor ve
## kök Control'ler görünür alan / ölçek boyutuna getiriliyor; menü büyür
## ama ekrana sığar.
func _apply_ui_scale() -> void:
	var factor := Settings.effective_ui_scale()
	scale = Vector2(factor, factor)
	var view := get_viewport().get_visible_rect().size / factor
	for child in get_children():
		var control := child as Control
		if control == null:
			continue
		control.set_anchors_preset(Control.PRESET_TOP_LEFT)
		control.position = Vector2.ZERO
		control.size = view


## Alt sınıf: içeriği doldur, ilk etkin düğmeye odak ver.
func _on_open() -> void:
	pass


## Alt sınıf: kapanırken temizlik.
func _on_close() -> void:
	pass
