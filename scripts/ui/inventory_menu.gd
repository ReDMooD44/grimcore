class_name InventoryMenu
extends CanvasLayer

## Karakter menüsü: kuşanılanlar, çanta, statlar. Tapınaktayken Dükkân ve
## Tapınak (stat yükseltme) sekmeleri de açılıyor. Açıkken oyun duruyor.
##
##     I / Tab   aç, kapat          ← →      sekme
##     ↑ ↓       seç                Enter/E  kuşan-çıkar · satın al · yükselt
##     S         sat (tapınakta)    Esc      kapat
##
## Kuralların hiçbiri burada değil. "Yalnızca tapınakta satılır", "kuşanılmış
## son kopya satılmaz" gibi kararları GameState veriyor; menü yalnızca
## soruyor ve sonucu yazıyor. Fare de çalışıyor: satıra tıkla, çift tıkla.

enum Tab { INVENTORY, SHOP, SHRINE }

const TAB_NAMES := {Tab.INVENTORY: "Envanter", Tab.SHOP: "Dükkân", Tab.SHRINE: "Tapınak"}
## Ayrıntıda gösterilen, sıfır değilse yazılan ikincil statlar.
const EXTRA_STATS: Array[StringName] = [
	StatId.BURN_ON_HIT, StatId.POISON_ON_HIT, StatId.BURN_RESIST,
	StatId.POISON_RESIST, StatId.SOUL_GAIN,
]

var _tabs: Array[Tab] = [Tab.INVENTORY]
var _tab: Tab = Tab.INVENTORY
## Satırların arkasındaki kimlik: Envanter ve Dükkân'da eşya, Tapınak'ta stat.
var _rows: Array[StringName] = []
var _message: String = ""

var _title: Label
var _tab_bar: Label
var _list: ItemList
var _details: Label
var _gear: Label
var _status: Label
var _hint: Label


func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_build()


func _exit_tree() -> void:
	# Menü açıkken sahne değişirse oyun durdurulmuş kalmasın.
	if visible and is_inside_tree():
		get_tree().paused = false


# ---------------------------------------------------------------------------
# Açma, kapama, sekmeler
# ---------------------------------------------------------------------------

func is_open() -> bool:
	return visible


func open() -> void:
	if visible:
		return
	_tabs = [Tab.INVENTORY]
	if GameState.is_at_shrine():
		_tabs.append(Tab.SHOP)
		_tabs.append(Tab.SHRINE)
	_tab = Tab.INVENTORY
	_message = ""
	visible = true
	get_tree().paused = true
	_refresh()
	_list.grab_focus()


func close() -> void:
	if not visible:
		return
	visible = false
	get_tree().paused = false


func tab_names() -> PackedStringArray:
	var names := PackedStringArray()
	for tab in _tabs:
		names.append(TAB_NAMES[tab])
	return names


func current_tab() -> String:
	return TAB_NAMES[_tab]


func switch_tab(step: int) -> void:
	var index := wrapi(_tabs.find(_tab) + step, 0, _tabs.size())
	_tab = _tabs[index]
	_message = ""
	_refresh()
	_list.grab_focus()


func rows() -> Array[StringName]:
	return _rows


func row_index(id: StringName) -> int:
	return _rows.find(id)


func select_row(index: int) -> void:
	if index >= 0 and index < _list.item_count:
		_list.select(index)
		_refresh_details()


func message() -> String:
	return _message


func _input(event: InputEvent) -> void:
	if not visible:
		if event.is_action_pressed(&"inventory"):
			open()
			get_viewport().set_input_as_handled()
		return

	if event.is_action_pressed(&"inventory") or event.is_action_pressed(&"ui_cancel"):
		close()
		get_viewport().set_input_as_handled()
		return

	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	match key.physical_keycode:
		KEY_LEFT:
			switch_tab(-1)
		KEY_RIGHT:
			switch_tab(1)
		KEY_E:
			activate()
		KEY_S:
			sell_selected()
		_:
			return
	get_viewport().set_input_as_handled()


# ---------------------------------------------------------------------------
# Eylemler
# ---------------------------------------------------------------------------

## Seçili satırın ana eylemi: Envanter'de kuşan/çıkar, Dükkân'da satın al,
## Tapınak'ta yükselt. index verilmezse seçili satır.
func activate(index: int = -1) -> void:
	if index < 0:
		index = _selected()
	if index < 0 or index >= _rows.size():
		return
	var id := _rows[index]
	match _tab:
		Tab.INVENTORY:
			_message = _equip_or_unequip(id)
		Tab.SHOP:
			var item := GameState.ITEM_CATALOG.find(id)
			if GameState.buy_item(id):
				_message = "%s alındı. Envanter sekmesinden kuşanabilirsin." % item.display_name
			else:
				_message = "Altın yetmiyor: %d gerekiyor." % item.price
		Tab.SHRINE:
			var cost := GameState.upgrade_cost(id)
			if GameState.upgrade_stat(id):
				_message = "%s yükseltildi (%d ruh)." % [StatId.display_name(id), cost]
			elif cost < 0:
				_message = "%s en üst seviyede." % StatId.display_name(id)
			else:
				_message = "Ruh yetmiyor: %d gerekiyor." % cost
	_refresh()


## Envanter sekmesinde seçili eşyanın kuşanılmamış bir kopyasını satar.
func sell_selected() -> void:
	if _tab != Tab.INVENTORY:
		return
	var index := _selected()
	if index < 0 or index >= _rows.size():
		return
	var id := _rows[index]
	var item := GameState.ITEM_CATALOG.find(id)
	if not GameState.is_at_shrine():
		_message = "Satmak için bir tapınakta olmalısın."
	elif not GameState.can_sell(id):
		_message = "%s kuşanılı; satmak için önce çıkar." % item.display_name
	else:
		var price := GameState.sell_price(id)
		GameState.sell_item(id)
		_message = "%s satıldı: +%d altın." % [item.display_name, price]
	_refresh()


func _equip_or_unequip(id: StringName) -> String:
	var item := GameState.ITEM_CATALOG.find(id)
	var owned := GameState.item_count(id)
	var worn := GameState.equipped_count(id)

	# Takılmamış bir kopyası ve boş bir yuvası varsa kuşan.
	if worn < owned and GameState.has_free_slot_for(id):
		GameState.equip(id)
		return "%s kuşanıldı." % item.display_name

	match item.slot:
		ItemData.Slot.WEAPON:
			# Silah yuvası hiç boş kalmıyor: yalnızca değiştiriliyor.
			if worn > 0:
				return "Silah çıkarılmaz; başka bir silah seçerek değiştir."
			GameState.equip(id)
			return "%s kuşanıldı." % item.display_name
		ItemData.Slot.ACCESSORY:
			if worn > 0:
				GameState.unequip(GameState.slot_of(id))
				return "%s çıkarıldı." % item.display_name
			return "İki aksesuar yuvası da dolu; önce birini çıkar."
		_:
			# Zırh ve yan el (menzilli ya da kalkan): tek yuva, içindekinin
			# yerine geçer.
			if worn > 0:
				GameState.unequip(GameState.slot_of(id))
				return "%s çıkarıldı." % item.display_name
			var slot := Ledger.SLOT_ARMOR if item.slot == ItemData.Slot.ARMOR else Ledger.SLOT_OFFHAND
			var old := GameState.equipped_in(slot)
			GameState.equip(id, slot)
			return "%s kuşanıldı%s." % [item.display_name,
				" (%s çıkarıldı)" % old.display_name if old != null else ""]


# ---------------------------------------------------------------------------
# Görünüm
# ---------------------------------------------------------------------------

func _refresh() -> void:
	var keep := _selected()
	_rows.clear()
	_list.clear()
	match _tab:
		Tab.INVENTORY:
			_fill_inventory()
		Tab.SHOP:
			_fill_shop()
		Tab.SHRINE:
			_fill_shrine()
	if _list.item_count > 0:
		_list.select(clampi(keep, 0, _list.item_count - 1))

	_title.text = "Tapınak" if _tabs.size() > 1 else "Envanter"
	var parts := PackedStringArray()
	for tab in _tabs:
		parts.append("[ %s ]" % TAB_NAMES[tab] if tab == _tab else "  %s  " % TAB_NAMES[tab])
	_tab_bar.text = "   ".join(parts) + ("      ← → sekme" if _tabs.size() > 1 else "")
	_status.text = _message
	_hint.text = _hint_text()
	_refresh_details()
	_refresh_gear()


func _fill_inventory() -> void:
	for item in GameState.ITEM_CATALOG.items:
		var owned := GameState.item_count(item.id)
		if owned == 0:
			continue
		var worn := GameState.equipped_count(item.id)
		var tag := ""
		if worn > 0:
			tag = "   · takılı" if worn == owned else "   · %d takılı" % worn
		_add_row(item.id, "%s   %s ×%d%s" % [item.slot_name(), item.display_name, owned, tag],
			item.rarity_color())


func _fill_shop() -> void:
	for item_id in _shop_stock():
		var item := GameState.ITEM_CATALOG.find(item_id)
		if item == null:
			continue
		var owned := GameState.item_count(item_id)
		var have := "   · sende %d" % owned if owned > 0 else ""
		_add_row(item_id, "%s   %s   %d altın%s" % [item.slot_name(), item.display_name, item.price, have],
			item.rarity_color())


func _fill_shrine() -> void:
	for def in GameState.STAT_TABLE.stats:
		if not def.upgradable:
			continue
		var stat := StringName(def.id)
		var level := GameState.ledger.level(stat)
		var cost := GameState.upgrade_cost(stat)
		var now := _format_stat(stat, def.value_at(level))
		var line := "%s   Sv %d/%d   %s" % [StatId.display_name(stat), level, def.max_level(), now]
		if cost >= 0:
			line += " → %s   %d ruh" % [_format_stat(stat, def.value_at(level + 1)), cost]
		else:
			line += "   en üst"
		_add_row(stat, line)


func _add_row(id: StringName, text: String, color: Color = Color(0, 0, 0, 0)) -> void:
	_rows.append(id)
	var index := _list.add_item(text)
	if color.a > 0.0:
		_list.set_item_custom_fg_color(index, color)


func _refresh_details() -> void:
	var index := _selected()
	if index < 0 or index >= _rows.size():
		_details.text = {
			Tab.INVENTORY: "Çantan boş. Sandıklardan ve tapınak dükkânından eşya edinebilirsin.",
			Tab.SHOP: "Bu tapınakta satılık bir şey yok.",
			Tab.SHRINE: "",
		}[_tab]
		return
	var id := _rows[index]
	if _tab == Tab.SHRINE:
		var def := GameState.STAT_TABLE.find(id)
		var cost := GameState.upgrade_cost(id)
		_details.text = "%s\n\nŞu an: %s\n%s\n\nRuhun: %d" % [
			StatId.display_name(id),
			_format_stat(id, GameState.stats.value(id)),
			"Sonraki seviye: %d ruh" % cost if cost >= 0 else "En üst seviyede.",
			GameState.souls()]
		if def.id == "potion_count":
			_details.text += "\n\nYeni şişe dolu gelir."
		return

	var item := GameState.ITEM_CATALOG.find(id)
	var lines := PackedStringArray([item.display_name,
		"%s %s" % [item.rarity_name(), item.slot_name().to_lower()], "", item.summary()])
	if not item.description.is_empty():
		lines.append("")
		lines.append(item.description)
	lines.append("")
	if _tab == Tab.SHOP:
		lines.append("Fiyat: %d altın   ·   Altının: %d" % [item.price, GameState.gold()])
	else:
		lines.append("Satış: %d altın%s" % [GameState.sell_price(id),
			"" if GameState.is_at_shrine() else " (tapınakta)"])
	_details.text = "\n".join(lines)


func _refresh_gear() -> void:
	var stats := GameState.stats
	var lines := PackedStringArray()
	lines.append("Silah: %s     Zırh: %s" % [_gear_name(Ledger.SLOT_WEAPON), _gear_name(Ledger.SLOT_ARMOR)])
	lines.append("Aksesuar: %s, %s" % [_gear_name(Ledger.SLOT_ACCESSORY_1), _gear_name(Ledger.SLOT_ACCESSORY_2)])
	lines.append("Yan el (menzilli ya da kalkan): %s" % _gear_name(Ledger.SLOT_OFFHAND))
	lines.append("")
	lines.append("Can %d/%d   İksir %d/%d (%s)   %d. bölüm" % [
		GameState.health(), GameState.max_health(), GameState.potions(), GameState.max_potions(),
		_format_stat(StatId.POTION_HEAL, stats.value(StatId.POTION_HEAL)), GameState.chapter()])
	lines.append("Ruh %d   Altın %d" % [GameState.souls(), GameState.gold()])
	lines.append("Hasar %s   Kritik %s ×%.2f   Can çalma %s   Zırh delme %s   Saldırı hızı +%s" % [
		_format_stat(StatId.DAMAGE, stats.value(StatId.DAMAGE)),
		_format_stat(StatId.CRIT_CHANCE, stats.value(StatId.CRIT_CHANCE)),
		stats.value(StatId.CRIT_MULTIPLIER),
		_format_stat(StatId.LIFESTEAL, stats.value(StatId.LIFESTEAL)),
		_format_stat(StatId.ARMOR_PEN, stats.value(StatId.ARMOR_PEN)),
		_format_stat(StatId.ATTACK_SPEED, stats.value(StatId.ATTACK_SPEED))])
	var extra := PackedStringArray(["Zırh %d" % roundi(stats.value(StatId.ARMOR))])
	for stat in EXTRA_STATS:
		if stats.value(stat) > 0.0:
			extra.append("%s %s" % [StatId.display_name(stat), _format_stat(stat, stats.value(stat))])
	lines.append("   ".join(extra))
	_gear.text = "\n".join(lines)


func _hint_text() -> String:
	match _tab:
		Tab.INVENTORY:
			var sell := "S sat" if GameState.is_at_shrine() else "satış tapınakta"
			return "↑↓ seç   Enter/E kuşan · çıkar   %s   I/Esc kapat" % sell
		Tab.SHOP:
			return "↑↓ seç   Enter/E satın al   ← → sekme   I/Esc kapat"
		_:
			return "↑↓ seç   Enter/E yükselt   ← → sekme   I/Esc kapat"


func _gear_name(slot: StringName) -> String:
	var item := GameState.equipped_in(slot)
	return item.display_name if item != null else "—"


func _selected() -> int:
	var picked := _list.get_selected_items()
	return picked[0] if not picked.is_empty() else -1


## İçinde durulan tapınağın dükkân stoku.
func _shop_stock() -> Array[StringName]:
	for node in get_tree().get_nodes_in_group(GameState.SPAWN_GROUP):
		if node.get(&"spawn_id") == GameState.current_shrine and &"shop_stock" in node:
			return node.shop_stock
	return []


static func _format_stat(stat: StringName, value: float) -> String:
	match stat:
		StatId.MAX_HEALTH, StatId.POTION_COUNT, StatId.ARMOR:
			return "%d" % roundi(value)
		StatId.DAMAGE, StatId.CRIT_MULTIPLIER:
			return "×%.2f" % value
		_:
			return "%%%d" % roundi(value * 100.0)


func _build() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0.0, 0.0, 0.0, 0.6)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

	var panel := PanelContainer.new()
	panel.anchor_left = 0.05
	panel.anchor_top = 0.07
	panel.anchor_right = 0.95
	panel.anchor_bottom = 0.93
	add_child(panel)

	var margin := MarginContainer.new()
	for edge in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + edge, 18)
	panel.add_child(margin)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 10)
	margin.add_child(root)

	_title = _label(22)
	root.add_child(_title)
	_tab_bar = _label(15)
	root.add_child(_tab_bar)

	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 18)
	root.add_child(body)

	_list = ItemList.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.size_flags_stretch_ratio = 1.15
	_list.add_theme_font_size_override("font_size", 15)
	_list.item_activated.connect(activate)
	_list.item_selected.connect(_on_item_selected)
	body.add_child(_list)

	var side := VBoxContainer.new()
	side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	side.add_theme_constant_override("separation", 14)
	body.add_child(side)
	_details = _label(15)
	_details.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_details.size_flags_vertical = Control.SIZE_EXPAND_FILL
	side.add_child(_details)
	_gear = _label(13)
	_gear.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	side.add_child(_gear)

	_status = _label(15)
	_status.add_theme_color_override("font_color", Color(1.0, 0.85, 0.5))
	root.add_child(_status)
	_hint = _label(13)
	_hint.add_theme_color_override("font_color", Color(0.7, 0.74, 0.82))
	root.add_child(_hint)


func _on_item_selected(_index: int) -> void:
	_refresh_details()


static func _label(font_size: int) -> Label:
	var label := Label.new()
	label.add_theme_font_size_override("font_size", font_size)
	return label
