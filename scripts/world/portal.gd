class_name Portal
extends Area2D

## Kısımlar arası geçit. Oyuncu içine yürüyünce ekran kararıyor, hedef
## sahne yükleniyor ve oyuncu hedef portalın önünde doğuyor. `E` gerekmiyor.
##
## Portal aynı zamanda bir doğma noktası (tapınak gibi): varış portalını
## GameState.place_player bu gruptan buluyor.
##
## Varış koruması: bu portaldan gelen oyuncu portalın içinde doğuyor. Bir
## kez dışarı çıkana kadar portal onu görmezden geliyor; yoksa geldiği
## yere geri fırlatılırdı.
##
## Geçiş hiçbir şey kaydetmiyor: ne Defter ne kontrol noktası.

## Kalıcı, tekil doğma noktası kimliği. Yayınlandıktan sonra değiştirme.
@export var portal_id: StringName = &""
@export_file("*.tscn") var target_scene: String = ""
## Hedef sahnedeki portalın portal_id'si.
@export var target_portal: StringName = &""
## Portalın üstünde yazan hedef adı.
@export var label: String = "":
	set(value):
		label = value
		_refresh()
## 0: her zaman açık. n: n. bölüm tamamlanınca (GameState.chapter() > n)
## açılır. Boss kısmının çıkışı bununla boss'u atlatmıyor.
@export var requires_chapter: int = 0:
	set(value):
		requires_chapter = value
		_refresh()

const OPEN_COLOR := Color(0.55, 0.85, 1.0, 0.85)
const CLOSED_COLOR := Color(0.35, 0.35, 0.4, 0.6)

var spawn_id: StringName:
	get:
		return portal_id

@onready var _visual: Polygon2D = $Visual
@onready var _label: Label = $Label


func _enter_tree() -> void:
	add_to_group(GameState.SPAWN_GROUP)


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	GameState.chapter_completed.connect(func(_c: int) -> void: _refresh())
	_refresh()


func _process(delta: float) -> void:
	if _visual != null and is_open():
		_visual.rotation += delta * 1.2


func is_open() -> bool:
	return requires_chapter == 0 or GameState.chapter() > requires_chapter


func _on_body_entered(body: Node2D) -> void:
	if not body is Player or not is_open() or GameState.is_traveling():
		return
	if portal_id != &"" and GameState.arrival_portal() == portal_id:
		return
	GameState.travel(target_scene, target_portal)


func _on_body_exited(body: Node2D) -> void:
	if body is Player and portal_id != &"" and GameState.arrival_portal() == portal_id:
		GameState.clear_arrival()


func _refresh() -> void:
	if not is_inside_tree() or _visual == null:
		return
	var open := is_open()
	_visual.color = OPEN_COLOR if open else CLOSED_COLOR
	_label.text = label if open else "%s (kapalı)" % label
