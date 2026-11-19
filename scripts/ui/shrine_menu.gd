class_name ShrineMenu
extends MenuPanel

## Tapınak menüsü (scenes/ui/shrine_menu.tscn): ruhla stat yükseltme.
##
## Dinlenme menüde değil: tapınağa dokunmak hemen dinlendirir
## (GameState.rest_at), kısım yeniden yüklenir ve bu menü yeni sahnede
## kendiliğinden açılır. Bağ GameState.pending_shrine_menu bayrağı: menü
## sahneye girince ve dinlenme sinyalinde ona bakar; o an açılamıyorsa
## (karartma sürüyor, sahne yükleniyor, oyun durmuş) karartma bitince
## yeniden dener. Ölüm bayrağı siler, menü açılmaz.
##
## İçinde yükseltilebilir her stat için bir UpgradeRow (STAT_TABLE sırasıyla;
## maksimum can ve hasar en üstte) ve Kapat. Ruh yetmiyorsa düğme kapalı;
## satırlar souls_changed / stats_changed ile yenilenir.
## UiEvents.shrine_menu_requested de menüyü açar (test ve ileride başka
## kaynaklar için).

const ROW_SCENE := preload("res://scenes/ui/upgrade_row.tscn")

@onready var _rows_box: VBoxContainer = %Rows
@onready var _close: Button = %CloseButton
@onready var _souls: Label = %Souls

var _shrine_id: StringName = &""
var _rows: Array[UpgradeRow] = []


func _ready() -> void:
	super()
	UiEvents.shrine_menu_requested.connect(_on_requested)
	GameState.souls_changed.connect(func(_v: int) -> void: _refresh())
	GameState.stats_changed.connect(_refresh)
	# Ertelenmiş: rest_at sinyalden sonra sahne değişimini başlatıyor; o
	# zaman eski sahnedeki menü açılmasın, yenisi açsın.
	GameState.rested.connect(func(_id: StringName) -> void: _try_open_pending.call_deferred())
	SceneFader.fading_changed.connect(func(active: bool) -> void:
		if not active:
			_try_open_pending())
	_close.pressed.connect(close)
	for def in GameState.STAT_TABLE.stats:
		if not def.upgradable:
			continue
		var row: UpgradeRow = ROW_SCENE.instantiate()
		row.stat = StringName(def.id)
		_rows_box.add_child(row)
		_rows.append(row)
	_try_open_pending.call_deferred()


func rows() -> Array[UpgradeRow]:
	return _rows


func row_for(stat: StringName) -> UpgradeRow:
	for row in _rows:
		if row.stat == stat:
			return row
	return null


func shrine_id() -> StringName:
	return _shrine_id


## Dinlenmeden sonra bekleyen menü varsa ve şimdi açılabiliyorsa açar.
func _try_open_pending() -> void:
	if _open or not is_inside_tree() or GameState.pending_shrine_menu == &"":
		return
	if GameState.is_respawning() or GameState.is_traveling() or SceneFader.is_busy() \
			or get_tree().paused:
		return
	_shrine_id = GameState.take_pending_shrine_menu()
	open()


func _on_requested(shrine_id: StringName, _scene_path: String) -> void:
	_shrine_id = shrine_id
	open()


func _on_open() -> void:
	_refresh()
	for row in _rows:
		if not row.button().disabled:
			row.button().grab_focus()
			return
	_close.grab_focus()


func _refresh() -> void:
	if not is_node_ready():
		return
	_souls.text = "%d ruh" % GameState.souls()
	for row in _rows:
		row.refresh()
