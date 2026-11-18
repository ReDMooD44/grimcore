class_name Crusher
extends TimedTrap

## Tavandan aralıkla hızla inip yavaşça kalkan blok. Altında kalanı büyük
## hasarla vurup savurur. Uyarı: inmeden önce titrer ve toz düşer.
## Geçmek için zamanlama ya da dash. Katı değil: içine sıkışılmıyor.

## Bloğun inebileceği mesafe (düğümün konumundan aşağı).
@export var drop: float = 180.0
@export var block_size: Vector2 = Vector2(90.0, 40.0)

var _block: Node2D = null
var _dust: Polygon2D = null
var _area: TrapDamage = null


func _init() -> void:
	period = 3.0
	warn_time = 0.4
	active_time = 0.25
	damage = 25
	knockback = Vector2(260.0, -200.0)


func _build() -> void:
	_block = Node2D.new()
	add_child(_block)
	var visual := Polygon2D.new()
	visual.color = Color(0.32, 0.31, 0.34)
	var w := block_size.x * 0.5
	visual.polygon = PackedVector2Array([Vector2(-w, 0), Vector2(w, 0),
		Vector2(w, block_size.y), Vector2(-w, block_size.y)])
	_block.add_child(visual)
	var chain := Line2D.new()
	chain.width = 4.0
	chain.default_color = Color(0.25, 0.24, 0.26)
	chain.points = PackedVector2Array([Vector2(0, -400), Vector2(0, 0)])
	_block.add_child(chain)
	_dust = Polygon2D.new()
	_dust.color = Color(0.7, 0.68, 0.6, 0.6)
	_dust.polygon = PackedVector2Array([Vector2(-w, block_size.y), Vector2(w, block_size.y),
		Vector2(w * 0.6, block_size.y + 14), Vector2(-w * 0.6, block_size.y + 14)])
	_dust.visible = false
	_block.add_child(_dust)
	_area = _make_damage()
	_area.repeat_delay = active_time + 0.1
	_area.set_rect(block_size, Vector2(0.0, block_size.y * 0.5))
	_area.reparent(_block, false)
	_area.source = self


func _update(stage_name: StringName, p: float) -> void:
	match stage_name:
		&"idle":
			# Önce yavaşça kalkar, sonra yukarıda bekler.
			_block.position = Vector2(0.0, drop * clampf(1.0 - p / 0.4, 0.0, 1.0))
			_dust.visible = false
		&"warn":
			_block.position = Vector2(sin(p * 60.0) * 2.5, 0.0)
			_dust.visible = true
		&"active":
			_block.position = Vector2(0.0, drop * p * p)
			_dust.visible = false
			_area.strike()
