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
## Dar ekranda yuva sütunu gizli.
var compact: bool = false

@onready var _slot: Label = %Slot
@onready var _name: Label = %ItemName
var _icon: TextureRect = null
@onready var _price: Label = %Price
@onready var _owned: Label = %Owned
@onready var _button: Button = %ActionButton


func _ready() -> void:
	# Satırın herhangi bir yerine dokunmak eşyayı seçer (ayrıntı paneli);
	# parası yetmeyen eşyanın düğmesi kapalı olduğu için telefonda tek yol bu.
	# PASS: dokunuş satırda ve düğmede kalmıyor, listeye (ScrollContainer)
	# de ulaşıyor; parmakla sürükleyince liste kayıyor. Kaydırma başlayınca
	# Godot düğmenin basılışını iptal ediyor, sürüklerken satın alınmıyor.
	mouse_filter = Control.MOUSE_FILTER_PASS
	gui_input.connect(_on_row_input)
	_button.mouse_filter = Control.MOUSE_FILTER_PASS
	_slot.visible = not compact
	_button.pressed.connect(_on_pressed)
	_button.focus_entered.connect(func() -> void: focused.emit(item_id))
	_icon = TextureRect.new()
	_icon.custom_minimum_size = Vector2(36, 36)
	_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_name.get_parent().add_child(_icon)
	_name.get_parent().move_child(_icon, _name.get_index())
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
	if _icon != null:
		_icon.texture = ItemIcons.icon_for(item_id)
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
