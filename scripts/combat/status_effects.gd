class_name StatusEffects
extends Node

## Yanma ve zehir: vuruştan sonra süreyle işleyen ek hasar. Oyuncuda da
## düşmanda da aynı düğüm; hasarın nereye gideceğini sahibi biliyor
## (`ticked` sinyalini dinleyip kendi canından düşüyor).
##
## Kural basit ve üst üste biner: her yeni uygulama hasarı havuza ekler ve
## süreyi baştan başlatır. Havuz kalan tiklere eşit bölünür. Böylece
## sürekli vuran oyuncu yanmayı canlı tutar, vurmayı bırakınca söner.
##
##     yanma  2 sn, kısa ve sert
##     zehir  5 sn, uzun ve sinsi
##
## İkisi de zırhı yok sayar: zırhlı düşmana karşı kılıcın yanına bir yol.

signal ticked(kind: Kind, amount: int)
signal changed

enum Kind { BURN, POISON }

const DURATION := {Kind.BURN: 2.0, Kind.POISON: 5.0}
const TICK := 0.5
const NAMES := {Kind.BURN: "Yanma", Kind.POISON: "Zehir"}
const COLORS := {Kind.BURN: Color(3.0, 1.4, 0.4, 1.0), Kind.POISON: Color(0.9, 2.6, 0.6, 1.0)}

## tür -> kalan hasar
var _pool: Dictionary = {}
## tür -> kalan süre
var _time: Dictionary = {}
## tür -> bir sonraki tike kalan süre
var _next_tick: Dictionary = {}
## tür -> tam sayıya yuvarlanmayan artık
var _carry: Dictionary = {}


## total_damage kadar hasarı bu türün havuzuna ekler ve süreyi yeniler.
func apply(kind: Kind, total_damage: float) -> void:
	if total_damage <= 0.0:
		return
	var fresh := not _pool.has(kind)
	_pool[kind] = float(_pool.get(kind, 0.0)) + total_damage
	_time[kind] = DURATION[kind]
	if fresh:
		_next_tick[kind] = TICK
		_carry[kind] = 0.0
	changed.emit()


func is_active(kind: Kind) -> bool:
	return _pool.has(kind)


func remaining(kind: Kind) -> float:
	return float(_pool.get(kind, 0.0))


func clear() -> void:
	var had := not _pool.is_empty()
	_pool.clear()
	_time.clear()
	_next_tick.clear()
	_carry.clear()
	if had:
		changed.emit()


func _physics_process(delta: float) -> void:
	if _pool.is_empty():
		return
	for kind in _pool.keys():
		_time[kind] = float(_time[kind]) - delta
		_next_tick[kind] = float(_next_tick[kind]) - delta
		if _next_tick[kind] > 0.0:
			continue
		_next_tick[kind] = float(_next_tick[kind]) + TICK
		var ticks_left := maxi(ceili(maxf(float(_time[kind]), 0.0) / TICK), 0) + 1
		var share := float(_pool[kind]) / ticks_left
		var total := share + float(_carry[kind])
		var whole := floori(total)
		_carry[kind] = total - whole
		_pool[kind] = float(_pool[kind]) - share
		if whole > 0:
			ticked.emit(kind, whole)
		# Sahibi tikte öldüyse clear() çağırmış olabilir: bu tür artık yok.
		if not _pool.has(kind):
			continue
		if _time[kind] <= 0.0 or _pool[kind] <= 0.01:
			_pool.erase(kind)
			_time.erase(kind)
			_next_tick.erase(kind)
			_carry.erase(kind)
			changed.emit()
		# Sahibi tik sonucunda öldüyse ve bizi temizlediyse dur.
		if _pool.is_empty():
			return
