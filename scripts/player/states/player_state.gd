class_name PlayerState
extends State

## Oyuncu durumlarının ortak tabanı. Üç iş yapar: Player'a kısa yol
## verir, girdi kuyruğunu oyuncunun diliyle okur (wants_jump gibi), ve
## her durumda tekrar eden iki geçişi (dash, saldırı) tek yerde toplar.

var player: Player = null


func _ready() -> void:
	player = owner as Player
	assert(player != null, "PlayerState bir Player sahnesinin içinde olmalı.")


# ---------------------------------------------------------------------------
# Girdi kuyruğu
#
# Önce hakkımız var mı diye bakıp sonra harcıyoruz (örnek: has_ground_jump()
# and wants_jump()). Tersi olsa, hakkın olmadığı anda basılan tuş harcanıp
# boşa giderdi; şimdi ise kuyrukta bekleyip hak doğduğu an kullanılıyor.
# ---------------------------------------------------------------------------

func wants_jump() -> bool:
	return input_queue.consume(&"jump")


func wants_dash() -> bool:
	return input_queue.consume(&"dash")


## Kuyrukta bir saldırı basması varsa ya da (Player.attack_hold_repeats
## açıkken) tuş basılı tutuluyorsa true.
func wants_attack() -> bool:
	if input_queue.consume(&"attack"):
		return true
	return player.attack_hold_repeats and input_queue.is_held(&"attack")


## Dash veya saldırı girişi varsa geçişi yapar ve true döner. Durumlar
## bunu physics_update'in ilk satırında çağırıp, true ise kendi
## işlerini atlar.
func try_common_transitions() -> bool:
	if player.can_dash() and wants_dash():
		transition_requested.emit(&"Dash", {})
		return true
	if not player.attacks.is_empty() and wants_attack():
		transition_requested.emit(&"Attack", {"combo_index": 0})
		return true
	return false


## Yere basmış haldeyken gidilecek durum: duruyorsak Idle, yürüyorsak Run.
func grounded_state() -> StringName:
	return &"Idle" if player.input_direction() == 0 else &"Run"
