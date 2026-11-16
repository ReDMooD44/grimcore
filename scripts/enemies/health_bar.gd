extends ColorRect

## Kuklanın üstündeki can çubuğu. Oyun mantığının parçası değil,
## yalnızca "hasar gerçekten gidiyor mu" sorusunu gözle görmek için.

var _full_width: float = 0.0


func _ready() -> void:
	_full_width = size.x
	var dummy := owner as Dummy
	if dummy == null:
		push_warning("health_bar.gd bir Dummy sahnesinin içinde olmalı.")
		return
	# Dummy'nin _ready'si bizden sonra çalışıp ilk değeri yayınlıyor,
	# o yüzden burada ayrıca okumaya gerek yok.
	dummy.health_changed.connect(_on_health_changed)


func _on_health_changed(current: int, maximum: int) -> void:
	var ratio := 0.0 if maximum <= 0 else float(current) / float(maximum)
	var tween := create_tween()
	tween.tween_property(self, ^"size:x", _full_width * ratio, 0.12)
