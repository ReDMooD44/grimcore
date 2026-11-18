class_name InventoryMenu
extends CanvasLayer

## Karakter menüsü: kuşanılanlar, çanta, statlar. Yalnızca kuşanma için;
## satın alma ve satış Dükkân menüsünde (tezgâh), stat yükseltme Tapınak
## menüsünde. Açıkken oyun duruyor.
##
##     I / Tab   aç, kapat          ↑ ↓      seç
##     Enter/E   kuşan · çıkar      Esc      kapat
##
## Kuralların hiçbiri burada değil ("silah çıkarılmaz" gibi kararları
## GameState veriyor); menü yalnızca soruyor ve sonucu yazıyor. Fare de
## çalışıyor: satıra tıkla, çift tıkla. Başka bir menü (Tapınak, Dükkân,
## pause) açıkken açılmaz.
## Stat panelinde sıfır değilse yazılanlar (can, hasar, saldırı hızı hep var).
const PANEL_STATS: Array[StringName] = [
	StatId.CRIT_CHANCE, StatId.CRIT_MULTIPLIER, StatId.ARMOR, StatId.ARMOR_PEN,
	StatId.LIFESTEAL, StatId.BURN_ON_HIT, StatId.POISON_ON_HIT, StatId.BURN_RESIST,
	StatId.POISON_RESIST, StatId.SOUL_GAIN,
]
## Yuva -> o yuvaya giren eşya türleri.
const SLOT_FITS := {
	&"weapon": [ItemData.Slot.WEAPON], &"armor": [ItemData.Slot.ARMOR],
	&"accessory_1": [ItemData.Slot.ACCESSORY], &"accessory_2": [ItemData.Slot.ACCESSORY],
	&"ranged": [ItemData.Slot.RANGED, ItemData.Slot.SHIELD],
}

## Satırların arkasındaki eşya kimlikleri.
var _rows: Array[StringName] = []
var _message: String = ""

var _title: Label
var _list: ItemList
var _details: Label
var _gear: Label
var _doll: PaperDoll
## Siluette seçili yuva: liste yalnızca ona uyan eşyaları gösteriyor.
var _slot_filter: StringName = &""
var _status: Label
var _hint: Label
## Dokunmatik ekran için: her işin bir düğmesi.
var _close_button: Button


func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	# Android geri tuşu açık menüyü bu gruptan bulup kapatıyor (pause menüsü).
	add_to_group(MenuPanel.GROUP)
	_build()


func _exit_tree() -> void:
	# Menü açıkken sahne değişirse oyun durdurulmuş kalmasın.
	if visible and is_inside_tree():
		get_tree().paused = false


# ---------------------------------------------------------------------------
# Açma, kapama
# ---------------------------------------------------------------------------

func is_open() -> bool:
	return visible


func open() -> void:
	if visible or not is_inside_tree() or get_tree().paused:
		return
	_message = ""
	_slot_filter = &""
	visible = true
	get_tree().paused = true
	_refresh()
	_list.grab_focus()


func close() -> void:
	if not visible:
		return
	visible = false
	get_tree().paused = false


## Tek sekme; eski testlerle ve ileride eklenecek sekmelerle uyum için.
func tab_names() -> PackedStringArray:
	return PackedStringArray(["Envanter"])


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


func paper_doll() -> PaperDoll:
	return _doll


func slot_filter() -> StringName:
	return _slot_filter


## Siluette bir yuvaya dokunmak: liste o yuvaya uyanlara süzülür, seçmek
## o yuvaya kuşanır. Aynı yuvaya yeniden dokunmak süzmeyi kaldırır.
func select_slot(slot: StringName) -> void:
	_slot_filter = &"" if _slot_filter == slot else slot
	_message = ""
	_refresh()


## Stat panelinin satırları. Can, hasar ve saldırı hızı her zaman; gerisi
## sıfır değilse. En sonda yan elin bilgisi.
func stat_lines() -> PackedStringArray:
	var stats := GameState.stats
	var lines := PackedStringArray([
		"Can   %d / %d" % [GameState.health(), GameState.max_health()],
		"Hasar   %s" % _format_stat(StatId.DAMAGE, stats.value(StatId.DAMAGE)),
		"Saldırı hızı   +%s" % _format_stat(StatId.ATTACK_SPEED, stats.value(StatId.ATTACK_SPEED)),
	])
	for stat in PANEL_STATS:
		var value := stats.value(stat)
		if value > 0.0:
			lines.append("%s   %s" % [StatId.display_name(stat), _format_stat(stat, value)])
	lines.append("İksir   %d / %d  (%s)" % [GameState.potions(), GameState.max_potions(),
		_format_stat(StatId.POTION_HEAL, stats.value(StatId.POTION_HEAL))])
	var offhand := GameState.equipped_in(Ledger.SLOT_OFFHAND)
	if offhand != null and offhand.ranged != null:
		lines.append("Yan el   %s: saniyede %.1f hasar" % [offhand.display_name,
			offhand.ranged.effective_damage_per_second()])
	elif offhand != null and offhand.shield != null:
		lines.append("Yan el   %s: önden %%%d blok" % [offhand.display_name,
			roundi(offhand.shield.block_reduction * 100.0)])
	return lines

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
	if key.physical_keycode == KEY_E:
		activate()
		get_viewport().set_input_as_handled()


# ---------------------------------------------------------------------------
# Eylemler
# ---------------------------------------------------------------------------

## Seçili satırın eylemi: kuşan ya da çıkar. index verilmezse seçili satır.
func activate(index: int = -1) -> void:
	if index < 0:
		index = _selected()
	if index < 0 or index >= _rows.size():
		return
	var id := _rows[index]
	_message = _equip_into(id, _slot_filter) if _slot_filter != &"" else _equip_or_unequip(id)
	_refresh()


## Siluette seçili yuvaya kuşan; o yuvadaysa çıkar (silah çıkarılmaz).
func _equip_into(id: StringName, slot: StringName) -> String:
	var item := GameState.ITEM_CATALOG.find(id)
	if GameState.ledger.equipped_in(slot) == id:
		if slot == Ledger.SLOT_WEAPON:
			return "Silah çıkarılmaz; başka bir silah seçerek değiştir."
		GameState.unequip(slot)
		return "%s çıkarıldı." % item.display_name
	if GameState.equip(id, slot):
		return "%s kuşanıldı." % item.display_name
	return "%s'nın boşta kopyası yok." % item.display_name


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
	_fill_inventory()
	if _list.item_count > 0:
		_list.select(clampi(keep, 0, _list.item_count - 1))

	_title.text = "Envanter"
	_status.text = _message
	_hint.text = _hint_text()
	_refresh_details()
	_refresh_gear()
	_doll.refresh(_slot_filter)


func _fill_inventory() -> void:
	for item in GameState.ITEM_CATALOG.items:
		var owned := GameState.item_count(item.id)
		if owned == 0:
			continue
		if _slot_filter != &"" and not (SLOT_FITS[_slot_filter] as Array).has(item.slot):
			continue
		var worn := GameState.equipped_count(item.id)
		var tag := ""
		if worn > 0:
			tag = "   · takılı" if worn == owned else "   · %d takılı" % worn
		_add_row(item.id, "%s   %s ×%d%s" % [item.slot_name(), item.display_name, owned, tag],
			item.rarity_color())


func _add_row(id: StringName, text: String, color: Color = Color(0, 0, 0, 0)) -> void:
	_rows.append(id)
	var index := _list.add_item(text)
	if color.a > 0.0:
		_list.set_item_custom_fg_color(index, color)


func _refresh_details() -> void:
	var index := _selected()
	if index < 0 or index >= _rows.size():
		_details.text = "Çantan boş. Sandıklardan ve tapınakların yanındaki tezgâhtan eşya edinebilirsin."
		return
	var item := GameState.ITEM_CATALOG.find(_rows[index])
	var lines := PackedStringArray([item.display_name,
		"%s %s" % [item.rarity_name(), item.slot_name().to_lower()], "", item.summary()])
	if not item.description.is_empty():
		lines.append("")
		lines.append(item.description)
	lines.append("")
	lines.append("Satış: tezgâhta %d altın" % GameState.sell_price(item.id))
	_details.text = "
".join(lines)


func _refresh_gear() -> void:
	_gear.text = "\n".join(stat_lines())


## Alt satırdaki ipucu: telefonda tuşsuz.
func hint_text() -> String:
	return _hint_text()


func _hint_text() -> String:
	if TouchControls.is_touch_device():
		return "Eşyaya dokun: kuşan · çıkar    Siluette yuvaya dokun: süz"
	return "yukarı/aşağı seç   Enter/E kuşan · çıkar   siluette yuvaya dokun: süz   I/Esc kapat"


func _gear_name(slot: StringName) -> String:
	var item := GameState.equipped_in(slot)
	return item.display_name if item != null else "—"


func _selected() -> int:
	var picked := _list.get_selected_items()
	return picked[0] if not picked.is_empty() else -1


static func _format_stat(stat: StringName, value: float) -> String:
	return StatId.format_value(stat, value)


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

	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 18)
	root.add_child(body)

	_doll = PaperDoll.new()
	_doll.slot_pressed.connect(select_slot)
	body.add_child(_doll)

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
	var stats_title := _label(15)
	stats_title.text = "Statlar"
	stats_title.add_theme_color_override("font_color", Color(0.85, 0.8, 0.65))
	side.add_child(stats_title)
	_gear = _label(14)
	_gear.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	side.add_child(_gear)

	_status = _label(15)
	_status.add_theme_color_override("font_color", Color(1.0, 0.85, 0.5))
	root.add_child(_status)
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 12)
	root.add_child(bar)
	_hint = _label(13)
	_hint.add_theme_color_override("font_color", Color(0.7, 0.74, 0.82))
	_hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.add_child(_hint)
	# Dokunmatik ekran için düğmeler: kuşan/çıkar, kapat.
	bar.add_child(_bar_button("Seç", func() -> void: activate()))
	_close_button = _bar_button("Kapat", close)
	bar.add_child(_close_button)


func close_button() -> Button:
	return _close_button


static func _bar_button(text: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(110, 48)
	button.add_theme_font_size_override("font_size", 16)
	button.focus_mode = Control.FOCUS_NONE
	button.pressed.connect(action)
	return button


func _on_item_selected(_index: int) -> void:
	_refresh_details()


static func _label(font_size: int) -> Label:
	var label := Label.new()
	label.add_theme_font_size_override("font_size", font_size)
	return label
