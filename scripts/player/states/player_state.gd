class_name PlayerState
extends State

## Oyuncu durumlarının ortak tabanı. İki iş yapar: Player'a kısa yol
## verir ve her durumda tekrar eden iki geçişi (dash, saldırı) tek
## yerde toplar. Bu olmasa aynı dört satır altı dosyaya kopyalanırdı.

var player: Player = null


func _ready() -> void:
	player = owner as Player
	assert(player != null, "PlayerState bir Player sahnesinin içinde olmalı.")


## Dash veya saldırı girişi varsa geçişi yapar ve true döner. Durumlar
## bunu physics_update'in ilk satırında çağırıp, true ise kendi
## işlerini atlar.
##
## Dikkat: önce hakkımız var mı diye bakıyoruz, sonra tamponu harcıyoruz.
## Tersi olsa, bekleme süresi dolmamışken basılan dash tuşu boşa giderdi.
func try_common_transitions() -> bool:
	if player.can_dash() and player.consume_dash():
		transition_requested.emit(&"Dash", {})
		return true
	if not player.attacks.is_empty() and player.consume_attack():
		transition_requested.emit(&"Attack", {"combo_index": 0})
		return true
	return false


## Yere basmış haldeyken gidilecek durum: duruyorsak Idle, yürüyorsak Run.
func grounded_state() -> StringName:
	return &"Idle" if player.input_direction() == 0 else &"Run"
