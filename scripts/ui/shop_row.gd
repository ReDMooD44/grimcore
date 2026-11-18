class_name ShopRow
extends HBoxContainer

## Dükkân menüsünde bir eşya satırı (scenes/ui/shop_row.tscn): yuva,
## nadirlik renginde ad, fiyat, "sende N" ve düğme.
##
##   mode &"buy"   Al: GameState.buy_item. Altın yetmiyorsa kapalı.
##   mode &"sell"  Sat N ●: GameState.sell_item. Kuşanılmamış kopya
##                 yoksa kapalı.
##
## Durum her seferinde GameState'ten hesaplanıyor; menü gold_changed /
## inventory_changed gelince refresh() çağırıyor. Altın yetmezken ikinci
## dokunuş buy_item içinde reddedilir, satır bunu ayrıca korumuyor.

signal focused(item_id: StringName)

var item_id: StringName = &""
var mode: StringName = &"buy"

@onready var _slot: Label = %Slot
@onready var _name: Label = %ItemName
@onready var _price: Label = %Price
@onready var _owned: Label = %Owned
@onready var _button: Button = %ActionButton


func _ready() -> void:
	# Satırın herhangi bir yerine dokunmak eşyayı seçer (ayrıntı paneli);
	# parası yetmeyen eşyanın düğmesi kapalı olduğu için telefonda tek yol bu.
	mouse_filter = Control.MOUSE_FILTER_STOP
	gui_input.connect(_on_row_input)
	_button.pressed.connect(_on_pressed)
	_button.focus_entered.connect(func() -> void: focused.emit(item_id))
	_button.mouse_entered.connect(func() -> void: focused.emit(item_id))
	refresh()


func button() -> Button:
	return _button


func refresh() -> void:
	if not is_node_ready():
		return
	var item := GameState.ITEM_CATALOG.find(item_id)
	if item == null:
		return
	_slot.text = item.slot_name()
	_name.text = item.display_name
	_name.add_theme_color_override(&"font_color", item.rarity_color())
	var owned := GameState.item_count(item_id)
	var worn := GameState.equipped_count(item_id)
	_owned.text = "sende %d%s" % [owned, " · %d takılı" % worn if worn > 0 else ""] if owned > 0 else ""
	if mode == &"sell":
		var price := GameState.sell_price(item_id)
		_price.text = "%d altın" % price
		_button.text = "Sat %d" % price
		_button.disabled = not GameState.can_sell(item_id)
	else:
		_price.text = "%d altın" % item.price
		_button.text = "Al"
		_button.disabled = GameState.gold() < item.price or not GameState.is_at_shop()


func _on_pressed() -> void:
	if mode == &"sell":
		GameState.sell_item(item_id)
	else:
		GameState.buy_item(item_id)
	refresh()


func _on_row_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	var touch := event as InputEventScreenTouch
	if (click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT) 			or (touch != null and touch.pressed):
		focused.emit(item_id)
