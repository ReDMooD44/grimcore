class_name ShrineMenu
extends MenuPanel

## Tapınak menüsü (scenes/ui/shrine_menu.tscn). Tapınakta E'ye basınca
## Shrine, UiEvents.shrine_menu_requested yayar; bu menü onu dinleyip açılır.
## Tapınağı tanımaz, tapınak da menüyü tanımaz.
##
## İçinde:
##   - Dinlen: menüyü kapatır (oyun devam eder), sonra GameState.rest_at.
##     Açılınca odak burada: E, ardından Enter eskisi kadar hızlı dinlendirir.
##   - Yükseltilebilir her stat için bir UpgradeRow (STAT_TABLE sırasıyla;
##     maksimum can ve hasar en üstte). Ruh harcanır; yetmiyorsa düğme
##     kapalı. Satırlar souls_changed / stats_changed ile yenilenir.

const ROW_SCENE := preload("res://scenes/ui/upgrade_row.tscn")

@onready var _rows_box: VBoxContainer = %Rows
@onready var _rest: Button = %RestButton
@onready var _close: Button = %CloseButton
@onready var _souls: Label = %Souls

var _shrine_id: StringName = &""
var _scene_path: String = ""
var _rows: Array[UpgradeRow] = []


func _ready() -> void:
	super()
	UiEvents.shrine_menu_requested.connect(_on_requested)
	GameState.souls_changed.connect(func(_v: int) -> void: _refresh())
	GameState.stats_changed.connect(_refresh)
	_rest.pressed.connect(_on_rest)
	_close.pressed.connect(close)
	for def in GameState.STAT_TABLE.stats:
		if not def.upgradable:
			continue
		var row: UpgradeRow = ROW_SCENE.instantiate()
		row.stat = StringName(def.id)
		_rows_box.add_child(row)
		_rows.append(row)


func rows() -> Array[UpgradeRow]:
	return _rows


func row_for(stat: StringName) -> UpgradeRow:
	for row in _rows:
		if row.stat == stat:
			return row
	return null


func rest_button() -> Button:
	return _rest


func shrine_id() -> StringName:
	return _shrine_id


func _on_requested(shrine_id: StringName, scene_path: String) -> void:
	_shrine_id = shrine_id
	_scene_path = scene_path
	open()


func _on_open() -> void:
	_refresh()
	_rest.grab_focus()


func _refresh() -> void:
	if not is_node_ready():
		return
	_souls.text = "◈ %d ruh" % GameState.souls()
	for row in _rows:
		row.refresh()


func _on_rest() -> void:
	close()
	GameState.rest_at(_shrine_id, _scene_path)
