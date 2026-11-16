class_name InputQueue
extends RefCounted

## Girdi kuyruğu: bir tuşa basıldığı anı hatırlar, durum makinesi onu
## kullanmaya hazır olduğunda harcar.
##
## Neden gerekli: saldırı hızı arttıkça kombo penceresi gerçek zamanda
## daralıyor. Oyuncu bir sonraki vuruşa pencere açılmadan biraz önce
## basarsa, basma bu kuyrukta bekliyor ve pencerenin açıldığı karede
## harcanıyor. Yani pencere daralsa bile oyuncunun tutturması gereken
## zamanlama daralmıyor.
##
## Gerçek klavyeye bağlı değil. Player tuşları buraya itiyor, ama bir
## düşman yapay zekâsı da aynı şekilde "sanal tuş" itip aynı durumları
## kullanabilir.
##
## Zamanı kendi saatiyle ölçüyor ve bu saat durdurulabiliyor: vuruş
## donması (hit stop) sırasında basılan tuş, donma bitene kadar eskimiyor.
## Durdurulmasaydı 0.2 saniyelik kuyruğun 0.09'u en ağır vuruşun
## donmasına giderdi.

## True iken saat ilerlemez, kuyruktaki basmalar eskimez.
var paused: bool = false

var _time: float = 0.0
var _windows: Dictionary = {}     # eylem -> hatırlanma süresi (sn)
var _pressed_at: Dictionary = {}  # eylem -> basıldığı an
var _held: Dictionary = {}        # eylem -> basılı mı


## Bir eylemin basıldıktan sonra ne kadar süre hatırlanacağı.
func set_window(action: StringName, seconds: float) -> void:
	_windows[action] = maxf(seconds, 0.0)


func window(action: StringName) -> float:
	return float(_windows.get(action, 0.0))


func tick(delta: float) -> void:
	if not paused:
		_time += delta


func press(action: StringName) -> void:
	_pressed_at[action] = _time


## Tuşun şu an basılı tutulup tutulmadığı. "Basılı tutunca kombo
## sürsün" davranışı ve değişken zıplama yüksekliği bunu okuyor.
func set_held(action: StringName, held: bool) -> void:
	_held[action] = held


func is_held(action: StringName) -> bool:
	return bool(_held.get(action, false))


## Kuyrukta taze bir basma var mı? Harcamaz.
func has(action: StringName) -> bool:
	if not _pressed_at.has(action):
		return false
	return _time - float(_pressed_at[action]) <= window(action)


## Taze bir basma varsa harcar ve true döner. Harcanmayan basma, penceresi
## dolunca kendiliğinden geçersiz olur.
func consume(action: StringName) -> bool:
	if not has(action):
		return false
	_pressed_at.erase(action)
	return true


## Boş bırakılırsa bütün kuyruk temizlenir.
func clear(action: StringName = &"") -> void:
	if action == &"":
		_pressed_at.clear()
	else:
		_pressed_at.erase(action)
