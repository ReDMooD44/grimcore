class_name UpgradeRow
extends HBoxContainer

## Tapınak menüsünde bir yükseltme satırı (scenes/ui/upgrade_row.tscn):
## ad, seviye, şimdiki → sonraki değer ve "Yükselt N ruh" düğmesi.
##
## Düğmenin durumu her seferinde GameState'ten hesaplanıyor; satır kendi
## durumunu tutmuyor. Menü souls_changed / stats_changed gelince refresh()
## çağırıyor. Ruh yetmiyorsa ya da stat tavandaysa düğme kapalı.

signal upgraded(stat: StringName)

var stat: StringName = &""

@onready var _name: Label = %Name
@onready var _level: Label = %Level
@onready var _value: Label = %Value
@onready var _button: Button = %UpgradeButton


func _ready() -> void:
	_button.pressed.connect(_on_pressed)
	refresh()


func button() -> Button:
	return _button


func label_text() -> String:
	return "%s   %s   %s" % [_name.text, _level.text, _value.text]


func refresh() -> void:
	if stat == &"" or not is_node_ready():
		return
	var def := GameState.STAT_TABLE.find(stat)
	if def == null:
		return
	var level := GameState.ledger.level(stat)
	var cost := GameState.upgrade_cost(stat)
	_name.text = StatId.display_name(stat)
	_level.text = "Sv %d/%d" % [level, def.max_level()]
	var now := StatId.format_value(stat, def.value_at(level))
	if cost >= 0:
		_value.text = "%s › %s" % [now, StatId.format_value(stat, def.value_at(level + 1))]
		_button.text = "Yükselt %d ruh" % cost
	else:
		_value.text = now
		_button.text = "En üst"
	_button.disabled = not GameState.can_upgrade(stat)


func _on_pressed() -> void:
	if GameState.upgrade_stat(stat):
		upgraded.emit(stat)
