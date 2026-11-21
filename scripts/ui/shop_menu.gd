class_name ShopMenu
extends MenuPanel

## Dükkan menüsü (scenes/ui/shop_menu.tscn). Tezgâhta E'ye basınca
## ShopCounter, UiEvents.shop_requested yayar; menü stokla açılır.
##
## İki sekme:
##   buy   tezgahın stoğu; Al altın yetmiyorsa kapalı. Alınan eşya yuvası
##         boşsa hemen kuşanılır (GameState.buy_item), doluysa çantaya.
##   sell  çantada kuşanılmamış kopyası olan eşyalar; alış fiyatının yarısı.
##
## Yanda seçili eşyanın ayrıntısı: stat değişiklikleri ve yuva durumu
## ("yuva boş → takılır" / "yuva dolu → çantaya"). Satırlar gold_changed
## ve inventory_changed ile yenilenir; satış listesi değişince satırlar
## bir sonraki boşta yeniden kurulur (basılan düğme kendi sinyalinin
## içinde silinmesin diye).

const ROW_SCENE := preload("res://scenes/ui/shop_row.tscn")
## Pencerenin en büyük boyutu ve görünür alanın kenarından bırakılan pay.
const MAX_SIZE := Vector2(880.0, 620.0)
const EDGE := 24.0
## Bundan dar görünür alanda satırlarda yuva sütunu gizleniyor (yuva
## ayrıntıda da yazıyor) ve ayrıntı kutusu daralıyor.
const COMPACT_WIDTH := 1060.0

@onready var _rows_box: VBoxContainer = %Rows
@onready var _details: Label = %Details
@onready var _gold: Label = %Gold
@onready var _buy_tab: Button = %BuyTab
@onready var _sell_tab: Button = %SellTab
@onready var _close: Button = %CloseButton
@onready var _empty: Label = %Empty

var _shrine_id: StringName = &""
var _stock: Array[StringName] = []
var _tab: StringName = &"buy"
var _rows: Array[ShopRow] = []
var _selected: StringName = &""
var _rebuild_queued: bool = false
var _compact: bool = false


func _ready() -> void:
	super()
	UiEvents.shop_requested.connect(_on_requested)
	GameState.gold_changed.connect(func(_v: int) -> void: _refresh())
	GameState.inventory_changed.connect(_on_inventory)
	_buy_tab.pressed.connect(show_tab.bind(&"buy"))
	_sell_tab.pressed.connect(show_tab.bind(&"sell"))
	_close.pressed.connect(close)


func tab() -> StringName:
	return _tab


func rows() -> Array[ShopRow]:
	return _rows


func row_for(id: StringName) -> ShopRow:
	for row in _rows:
		if row.item_id == id:
			return row
	return null


func details_text() -> String:
	return _details.text


func show_tab(which: StringName) -> void:
	_tab = which
	_buy_tab.button_pressed = which == &"buy"
	_sell_tab.button_pressed = which == &"sell"
	_build_rows()


func select(id: StringName) -> void:
	_selected = id
	_refresh_details()


func _on_requested(shrine_id: StringName, stock: Array[StringName]) -> void:
	_shrine_id = shrine_id
	_stock = stock.duplicate()
	open()


func _on_open() -> void:
	_fit_panel()
	show_tab(&"buy")
	_focus_first_enabled()


## İlk alınabilir satıra odak ve kaydırma. Bir kare bekliyor: satırlar
## yeni kuruldu, boyutları ancak yerleşimden sonra belli.
func _focus_first_enabled() -> void:
	await get_tree().process_frame
	if not _open:
		return
	for row in _rows:
		if not row.button().disabled:
			row.button().grab_focus()
			(%Scroll as ScrollContainer).ensure_control_visible(row)
			return
	_close.grab_focus()


## Pencere görünür alana (menü yazı boyutuna bölünmüş) göre boyutlanıyor.
## Liste ve ayrıntı kendi kaydırma kutularında: içerik ne kadar uzun olursa
## olsun pencere büyümüyor, ekrandan taşmıyor.
func _fit_panel() -> void:
	var view := get_viewport().get_visible_rect().size / maxf(scale.x, 0.01)
	var panel := $Center/Panel as Control
	panel.custom_minimum_size = Vector2(minf(MAX_SIZE.x, view.x - EDGE), minf(MAX_SIZE.y, view.y - EDGE))
	_compact = view.x < COMPACT_WIDTH
	(%Details.get_parent().get_parent() as Control).custom_minimum_size.x = 220.0 if _compact else 280.0
	_details.custom_minimum_size.x = 196.0 if _compact else 256.0
	# Taban (_apply_ui_scale) Center'ı eski en küçük boyutla kurmuş olabilir;
	# yeni sınırla yeniden görünür alana oturt.
	($Center as Control).size = view


func _on_close() -> void:
	_selected = &""


func _on_inventory() -> void:
	if not _open:
		return
	if _tab == &"sell" and not _rebuild_queued:
		_rebuild_queued = true
		_build_rows.call_deferred()
	else:
		_refresh()


func _ids() -> Array[StringName]:
	if _tab == &"buy":
		return _stock
	var sellable: Array[StringName] = []
	for id in GameState.ledger.inventory:
		var item_id := StringName(id)
		if GameState.ITEM_CATALOG.find(item_id) != null \
				and GameState.item_count(item_id) > GameState.equipped_count(item_id):
			sellable.append(item_id)
	sellable.sort()
	return sellable


func _build_rows() -> void:
	_rebuild_queued = false
	for row in _rows:
		_rows_box.remove_child(row)
		row.queue_free()
	_rows.clear()
	for id in _ids():
		if GameState.ITEM_CATALOG.find(id) == null:
			continue
		var row: ShopRow = ROW_SCENE.instantiate()
		row.item_id = id
		row.mode = _tab
		row.compact = _compact
		row.focused.connect(select)
		_rows_box.add_child(row)
		_rows.append(row)
	_empty.visible = _rows.is_empty()
	_empty.text = "Bu tezgahta satılık bir şey yok." if _tab == &"buy" \
		else "Satılacak fazla eşyan yok. Kuşanılmış eşyalar satılmaz."
	if row_for(_selected) == null:
		_selected = _rows[0].item_id if not _rows.is_empty() else &""
	_refresh()


func _refresh() -> void:
	if not is_node_ready():
		return
	_gold.text = "%d altın" % GameState.gold()
	for row in _rows:
		row.refresh()
	_refresh_details()


func _refresh_details() -> void:
	var item := GameState.ITEM_CATALOG.find(_selected) if _selected != &"" else null
	if item == null:
		_details.text = ""
		return
	var lines := PackedStringArray([item.display_name,
		"%s %s" % [item.rarity_name(), item.slot_name().to_lower()], ""])
	var summary := item.summary()
	lines.append(summary if not summary.is_empty() else "Stat etkisi yok.")
	if not item.description.is_empty():
		lines.append("")
		lines.append(item.description)
	lines.append("")
	if _tab == &"buy":
		lines.append("Fiyat: %d altın" % item.price)
		lines.append("Kuşanılınca: %s yuvası %s" % [item.slot_name(),
			"boş › takılır" if GameState.has_free_slot_for(_selected) else "dolu › çantaya"])
	else:
		lines.append("Satış: %d altın" % GameState.sell_price(_selected))
	_details.text = "\n".join(lines)
