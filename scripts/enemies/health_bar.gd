extends ColorRect

## Kukla ya da düşmanın üstündeki can çubuğu. Sahibinin
## health_changed(current, maximum) sinyalini dinler; o sinyali yayınlayan
## her şeyle çalışıyor.

var _full_width: float = 0.0


func _ready() -> void:
	_full_width = size.x
	if owner == null or not owner.has_signal(&"health_changed"):
		push_warning("health_bar.gd: sahibinde health_changed sinyali yok.")
		return
	# Sahibin _ready'si bizden sonra çalışıp ilk değeri yayınlıyor, o
	# yüzden burada ayrıca okumaya gerek yok.
	owner.connect(&"health_changed", _on_health_changed)


func _on_health_changed(current: int, maximum: int) -> void:
	var ratio := 0.0 if maximum <= 0 else float(current) / float(maximum)
	var tween := create_tween()
	tween.tween_property(self, ^"size:x", _full_width * ratio, 0.12)
