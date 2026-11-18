extends Control

## Ekranda kalan tek gösterge katmanı: kırmızı can barı, iksir şişeleri,
## altın ve ruh sayaçları, kısım zamanlayıcısı ve 3 saniyelik olay satırı.
## Statlar ve kuşanılanlar envanterde (I). Tuş listesi pause menüsünde.
##
## Yalnızca GameState sinyallerini dinler; oyun mantığından bir şey bilmez.
##
## Canlılık:
##   can barı   hasar anında düşer; arkasındaki koyu iz HOLD kadar bekleyip
##              yavaşça yetişir. İyileşince bar yeşilimsi parlar.
##   sayaçlar   altın ve ruh hedefe COUNT_TIME içinde sayarak gider, simge
##              zıplar.
##   zamanlayıcı sahnedeki SectionClock'tan; kampta (saat yoksa) gizli.

const BAR_RECT := Rect2(24, 20, 300, 24)
const POTION_ORIGIN := Vector2(24, 56)
const RIGHT_MARGIN := 24.0
const HOLD := 0.4
const TRAIL_SPEED := 90.0
const COUNT_TIME := 0.5
const EVENT_TIME := 3.0
const FONT_SIZE := 18

const BAR_BACK := Color(0.12, 0.05, 0.06, 0.85)
const BAR_TRAIL := Color(0.45, 0.08, 0.08, 1)
const BAR_FILL := Color(0.86, 0.15, 0.15, 1)
const BAR_HEAL := Color(0.55, 0.95, 0.5, 1)
const GOLD_COLOR := Color(1.0, 0.82, 0.25, 1)
const SOUL_COLOR := Color(0.45, 0.75, 1.0, 1)
const TEXT_COLOR := Color(0.93, 0.94, 0.97, 1)

var _shown: float = 0.0
var _trail: float = 0.0
var _hold: float = 0.0
var _heal_flash: float = 0.0

var _gold_from: float = 0.0
var _gold_shown: float = 0.0
var _gold_t: float = 1.0
var _gold_pulse: float = 0.0
var _souls_from: float = 0.0
var _souls_shown: float = 0.0
var _souls_t: float = 1.0
var _souls_pulse: float = 0.0

var _event: String = ""
var _event_left: float = 0.0
var _timer: String = ""


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shown = GameState.health()
	_trail = _shown
	_gold_shown = GameState.gold()
	_gold_from = _gold_shown
	_souls_shown = GameState.souls()
	_souls_from = _souls_shown
	GameState.health_changed.connect(_on_health)
	GameState.gold_changed.connect(_on_gold)
	GameState.souls_changed.connect(_on_souls)
	GameState.potions_changed.connect(func(_a: int, _b: int) -> void: queue_redraw())
	GameState.event_logged.connect(_on_event)


# --- okunan değerler (çizim de bunları kullanıyor) ------------------------

func shown_health() -> float:
	return _shown


func trail_health() -> float:
	return _trail


func shown_gold() -> int:
	return roundi(_gold_shown)


func shown_souls() -> int:
	return roundi(_souls_shown)


## "m:ss"; kampta (kısım saati yokken) boş.
func timer_text() -> String:
	return _timer


func event_text() -> String:
	return _event if _event_left > 0.0 else ""


## Ekranda yazan bütün metinler.
func visible_texts() -> PackedStringArray:
	var texts := PackedStringArray([_health_text(), str(shown_gold()), str(shown_souls())])
	if not _timer.is_empty():
		texts.append(_timer)
	if not event_text().is_empty():
		texts.append(event_text())
	return texts


## Dokunmatik düğmelerin çakışma kontrolü için HUD'un kapladığı alanlar.
func occupied_rects() -> Array[Rect2]:
	var right := size.x - RIGHT_MARGIN
	return [
		Rect2(BAR_RECT.position, BAR_RECT.size + Vector2(0, 52)),
		Rect2(right - 220, 14, 220, 76),
	]


# --- sinyaller ---------------------------------------------------------------

func _on_health(current: int, _maximum: int) -> void:
	if current < _shown:
		_hold = HOLD
	elif current > _shown:
		_heal_flash = 0.3
		_trail = current
	_shown = current
	queue_redraw()


func _on_gold(value: int) -> void:
	_gold_from = _gold_shown
	_gold_t = 0.0
	_gold_pulse = 1.0
	_gold_target = value


func _on_souls(value: int) -> void:
	_souls_from = _souls_shown
	_souls_t = 0.0
	_souls_pulse = 1.0
	_souls_target = value


func _on_event(text: String) -> void:
	_event = text
	_event_left = EVENT_TIME


var _gold_target: int = 0
var _souls_target: int = 0


func _process(delta: float) -> void:
	# İz: beklemeden sonra bara yetişir.
	if _hold > 0.0:
		_hold -= delta
	elif _trail > _shown:
		_trail = maxf(_trail - TRAIL_SPEED * delta, _shown)
	_heal_flash = maxf(_heal_flash - delta, 0.0)

	if _gold_t < 1.0:
		_gold_t = minf(_gold_t + delta / COUNT_TIME, 1.0)
		_gold_shown = lerpf(_gold_from, _gold_target, _ease(_gold_t))
	if _souls_t < 1.0:
		_souls_t = minf(_souls_t + delta / COUNT_TIME, 1.0)
		_souls_shown = lerpf(_souls_from, _souls_target, _ease(_souls_t))
	_gold_pulse = maxf(_gold_pulse - delta * 3.0, 0.0)
	_souls_pulse = maxf(_souls_pulse - delta * 3.0, 0.0)

	if _event_left > 0.0:
		_event_left -= delta

	var clock := get_tree().get_first_node_in_group(SectionClock.GROUP) as SectionClock
	if clock != null and not clock.is_queued_for_deletion():
		var total := floori(clock.elapsed())
		_timer = "%d:%02d" % [total / 60, total % 60]
	else:
		_timer = ""
	queue_redraw()


func _ease(t: float) -> float:
	return 1.0 - pow(1.0 - t, 3.0)


func _health_text() -> String:
	return "%d / %d" % [roundi(_shown), GameState.max_health()]


# --- çizim -------------------------------------------------------------------

func _draw() -> void:
	var font := get_theme_default_font()
	var max_hp := maxf(GameState.max_health(), 1.0)
	# Can barı
	draw_rect(BAR_RECT.grow(2), Color(0, 0, 0, 0.6))
	draw_rect(BAR_RECT, BAR_BACK)
	var trail_w := BAR_RECT.size.x * clampf(_trail / max_hp, 0.0, 1.0)
	var fill_w := BAR_RECT.size.x * clampf(_shown / max_hp, 0.0, 1.0)
	draw_rect(Rect2(BAR_RECT.position, Vector2(trail_w, BAR_RECT.size.y)), BAR_TRAIL)
	var fill := BAR_FILL.lerp(BAR_HEAL, _heal_flash / 0.3) if _heal_flash > 0.0 else BAR_FILL
	draw_rect(Rect2(BAR_RECT.position, Vector2(fill_w, BAR_RECT.size.y)), fill)
	draw_string(font, BAR_RECT.position + Vector2(8, 18), _health_text(),
		HORIZONTAL_ALIGNMENT_LEFT, -1, 16, TEXT_COLOR)

	# İksir şişeleri
	for i in GameState.max_potions():
		var at := POTION_ORIGIN + Vector2(i * 26, 0)
		var full := i < GameState.potions()
		_draw_bottle(at, full)

	# Altın ve ruh (sağ üst)
	var right := size.x - RIGHT_MARGIN
	_draw_counter(Vector2(right, 34), str(shown_gold()), GOLD_COLOR, _gold_pulse, true, font)
	_draw_counter(Vector2(right - 120, 34), str(shown_souls()), SOUL_COLOR, _souls_pulse, false, font)
	if not _timer.is_empty():
		draw_string(font, Vector2(right - 160, 74), _timer, HORIZONTAL_ALIGNMENT_RIGHT, 160,
			FONT_SIZE, Color(0.85, 0.85, 0.9, 0.9))

	# Olay satırı (alt orta)
	if _event_left > 0.0:
		var alpha := clampf(_event_left / 0.5, 0.0, 1.0)
		draw_string(font, Vector2(0, size.y - 120), _event, HORIZONTAL_ALIGNMENT_CENTER, size.x,
			20, Color(1, 0.95, 0.8, alpha))


func _draw_bottle(at: Vector2, full: bool) -> void:
	var body := PackedVector2Array([at + Vector2(4, 6), at + Vector2(14, 6), at + Vector2(18, 14),
		at + Vector2(18, 24), at + Vector2(0, 24), at + Vector2(0, 14)])
	draw_colored_polygon(body, Color(0.85, 0.2, 0.25, 0.95) if full else Color(0.2, 0.2, 0.24, 0.7))
	draw_rect(Rect2(at + Vector2(6, 0), Vector2(6, 6)), Color(0.6, 0.5, 0.4, 0.9))


func _draw_counter(anchor: Vector2, text: String, color: Color, pulse: float, coin: bool,
		font: Font) -> void:
	var text_w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x
	var icon_center := anchor + Vector2(-text_w - 18, -6)
	var radius := 9.0 * (1.0 + 0.35 * pulse)
	if coin:
		draw_circle(icon_center, radius, color)
		draw_circle(icon_center, radius * 0.55, color.darkened(0.3))
	else:
		var r := radius
		draw_colored_polygon(PackedVector2Array([icon_center + Vector2(0, -r * 1.4),
			icon_center + Vector2(r, 0), icon_center + Vector2(0, r), icon_center + Vector2(-r, 0)]), color)
	draw_string(font, anchor + Vector2(-text_w, 0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE,
		TEXT_COLOR)
