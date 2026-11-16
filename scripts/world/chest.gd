class_name Chest
extends Interactable

## Tek seferlik sandık. Açıldığı an bayrağı ve içeriği aynı yazmayla
## Defter'e geçer. Oyuncu ölse de, oyunu kapatsa da açık kalır; içinden
## çıkan eşya envanterden silinmez.

## Kalıcı, tekil kimlik: "oda/nesne" biçiminde ("arena/chest_floor").
## İki sandık aynı kimliği taşırsa birini açınca ikisi de açılır. Testler
## bunu yakalıyor, ama yayınlandıktan sonra kimliği değiştirmek de eski
## kayıtlarda sandığı yeniden kapatır.
@export var persist_id: String = ""
@export var souls: int = 0
@export var gold: int = 0
## Boş bırakılırsa eşya vermez.
@export var item_id: StringName = &""
## Geçici: envanter arayüzü olmadığı için eşya, uygun yuva boşsa
## kendiliğinden kuşanılıyor. Arayüz geldiğinde kapatılacak.
@export var equip_on_pickup: bool = true

@onready var _closed: CanvasItem = $Closed
@onready var _opened: CanvasItem = $Opened


func _ready() -> void:
	super()
	if persist_id.is_empty():
		push_error("Chest '%s': persist_id boş, sandık açılamaz." % name)
	_refresh_look()


func is_open() -> bool:
	return not persist_id.is_empty() and GameState.has_flag(persist_id)


func can_interact() -> bool:
	return not persist_id.is_empty() and not is_open()


func interact() -> void:
	if GameState.collect(persist_id, souls, gold, item_id) \
			and equip_on_pickup and item_id != &"":
		GameState.equip_if_free(item_id)
	_refresh_look()


func prompt_text() -> String:
	return "[E] Aç"


func _refresh_look() -> void:
	var open := is_open()
	_closed.visible = not open
	_opened.visible = open
