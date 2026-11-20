extends Node

## Yazı tipi rolleri (autoload FontRoles). Genel yazı tipi proje ayarında
## (PixeloidSans, okunaklı). Tamamı büyük harfle yazılmış başlıklar
## (DÜKKAN, GRIMCORE ...) süslü başlık yazı tipini (Vyaz Pixel) alıyor.
## Arayüz koduna dokunmuyor: ağaca giren Label ve Button'lara bakıyor.

const HEADING_FONT := preload("res://art/fonts/VyazPixel.ttf")
const MIN_LENGTH := 4


func _ready() -> void:
	get_tree().node_added.connect(func(node: Node) -> void:
		if node is Label or node is Button:
			_style.call_deferred(node))


static func is_heading(text: String) -> bool:
	var letters := 0
	for ch in text:
		if ch.to_upper() != ch.to_lower():
			letters += 1
	return letters >= MIN_LENGTH and text == text.to_upper()


func _style(node: Control) -> void:
	if not is_instance_valid(node):
		return
	var text: String = node.text
	if is_heading(text) and not node.has_theme_font_override(&"font"):
		node.add_theme_font_override(&"font", HEADING_FONT)
