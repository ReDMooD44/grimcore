extends Control

## Ekranda kalan tek gösterge katmanı (scenes/ui/hud.tscn): sol üstte
## kırmızı can barı ve iksir şişeleri, sağ üstte ruh ve altın sayaçları ile
## kısım zamanlayıcısı, altta 3 saniyelik olay satırı. Statlar ve
## kuşanılanlar envanterde (I), tuş listesi pause menüsünde.
##
## Her karede hiçbir şey okumaz: _process ve _draw yok. Yalnızca sinyal
## dinler (GameState: can, altın, ruh, iksir, stat, olay; UiEvents: kısım
## saati) ve canlılığı Tween'le verir. Kök PROCESS_MODE_ALWAYS olduğu için
## tween'ler oyun dururken de (Tapınak menüsünde yükseltirken) çalışır.
##
## Canlılık:
##   can barı   hasar anında düşer; arkasındaki koyu iz HOLD kadar bekleyip
##              TRAIL_SPEED hızla yetişir. İyileşince bar yeşilimsi parlar.
##   sayaçlar   altın ve ruh hedefe COUNT_TIME içinde sayarak gider
##              (ease-out kübik), simge kısa bir zıplama yapar.
##   olay       EVENT_TIME görünür, EVENT_FADE içinde solar.

const HOLD := 0.4
const TRAIL_SPEED := 90.0
const COUNT_TIME := 0.5
const HEAL_FLASH := 0.3
const EVENT_TIME := 2.5
const EVENT_FADE := 0.5

const BAR_FILL := Color(0.86, 0.15, 0.15, 1)
const BAR_HEAL := Color(0.55, 0.95, 0.5, 1)

## Dolu ve boş iksir şişesi dokuları (sahnede).
@export var potion_full: Texture2D
@export var potion_empty: Texture2D

@onready var _health_bar: TextureProgressBar = %HealthBar
@onready var _trail_bar: TextureProgressBar = %TrailBar
@onready var _health_label: Label = %HealthText
@onready var _potions: HBoxContainer = %Potions
@onready var _gold_label: Label = %GoldLabel
@onready var _soul_label: Label = %SoulLabel
@onready var _gold_icon: TextureRect = %GoldIcon
@onready var _soul_icon: TextureRect = %SoulIcon
@onready var _timer_label: Label = %TimerLabel
@onready var _event_label: Label = %EventLabel

var _shown: float = 0.0
var _trail: float = 0.0
var _gold_shown: float = 0.0
var _souls_shown: float = 0.0
var _event: String = ""

var _trail_tween: Tween = null
var _flash_tween: Tween = null
var _gold_tween: Tween = null
var _souls_tween: Tween = null
var _event_tween: Tween = null


func _ready() -> void:
	_shown = GameState.health()
	_trail = _shown
	_set_max(GameState.max_health())
	_apply_health()
	_set_gold(GameState.gold())
	_set_souls(GameState.souls())
	_rebuild_potions()
	GameState.health_changed.connect(_on_health)
	GameState.gold_changed.connect(_on_gold)
	GameState.souls_changed.connect(_on_souls)
	GameState.potions_changed.connect(func(_a: int, _b: int) -> void: _rebuild_potions())
	GameState.stats_changed.connect(_on_stats)
	GameState.event_logged.connect(_on_event)
	UiEvents.section_time_changed.connect(_on_section_time)
	UiEvents.section_clock_stopped.connect(_on_section_stopped)
	_timer_label.gui_input.connect(_on_timer_input)


# --- okunan değerler ----------------------------------------------------------

func health_bar() -> TextureProgressBar:
	return _health_bar


func trail_bar() -> TextureProgressBar:
	return _trail_bar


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
	return _timer_label.text if _timer_label.visible else ""


func event_text() -> String:
	return _event


## Ekranda yazan bütün metinler.
func visible_texts() -> PackedStringArray:
	var texts := PackedStringArray([_health_label.text, _gold_label.text, _soul_label.text])
	if not timer_text().is_empty():
		texts.append(timer_text())
	if not _event.is_empty():
		texts.append(_event)
	return texts


## Dokunmatik düğmelerin çakışma kontrolü için HUD'un kapladığı alanlar.
func occupied_rects() -> Array[Rect2]:
	return [(%TopLeft as Control).get_global_rect(), (%TopRight as Control).get_global_rect()]


# --- sinyaller ---------------------------------------------------------------

func _on_health(current: int, maximum: int) -> void:
	_set_max(maximum)
	if current < _shown:
		_shown = current
		_kill(_trail_tween)
		_trail_tween = create_tween()
		_trail_tween.tween_interval(HOLD)
		_trail_tween.tween_method(_set_trail, _trail, float(current),
			maxf(_trail - current, 0.0) / TRAIL_SPEED)
	elif current > _shown:
		_shown = current
		_kill(_trail_tween)
		_set_trail(current)
		_kill(_flash_tween)
		_flash_tween = create_tween()
		_health_bar.tint_progress = BAR_HEAL
		_flash_tween.tween_property(_health_bar, ^"tint_progress", BAR_FILL, HEAL_FLASH)
	_apply_health()


func _on_stats() -> void:
	_set_max(GameState.max_health())
	_apply_health()
	_rebuild_potions()


func _on_gold(value: int) -> void:
	_kill(_gold_tween)
	_gold_tween = _count(_set_gold, _gold_shown, value)
	_pulse(_gold_icon)


func _on_souls(value: int) -> void:
	_kill(_souls_tween)
	_souls_tween = _count(_set_souls, _souls_shown, value)
	_pulse(_soul_icon)


func _on_event(text: String) -> void:
	_event = text
	_event_label.text = text
	_event_label.visible = true
	_event_label.modulate.a = 1.0
	_kill(_event_tween)
	_event_tween = create_tween()
	_event_tween.tween_interval(EVENT_TIME)
	_event_tween.tween_property(_event_label, ^"modulate:a", 0.0, EVENT_FADE)
	_event_tween.tween_callback(_clear_event)


func _on_section_time(seconds: int) -> void:
	_timer_label.text = "%d:%02d" % [seconds / 60, seconds % 60]
	_timer_label.visible = true


## Zamanlayıcıya dokunma (geliştirici konsolu dinliyor; HUD onu tanımıyor).
func _on_timer_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	var touch := event as InputEventScreenTouch
	if (click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT) 			or (touch != null and touch.pressed):
		UiEvents.hud_timer_tapped.emit()


func _on_section_stopped() -> void:
	_timer_label.visible = false
	_timer_label.text = ""


# --- yardımcılar ---------------------------------------------------------------

func _set_max(maximum: int) -> void:
	var top := maxf(float(maximum), 1.0)
	_health_bar.max_value = top
	_trail_bar.max_value = top


func _apply_health() -> void:
	_health_bar.value = _shown
	_trail_bar.value = _trail
	_health_label.text = "%d / %d" % [roundi(_shown), GameState.max_health()]


func _set_trail(value: float) -> void:
	_trail = value
	_trail_bar.value = value


func _set_gold(value: float) -> void:
	_gold_shown = value
	_gold_label.text = str(roundi(value))


func _set_souls(value: float) -> void:
	_souls_shown = value
	_soul_label.text = str(roundi(value))


func _count(setter: Callable, from: float, to: int) -> Tween:
	var tween := create_tween()
	tween.tween_method(setter, from, float(to), COUNT_TIME) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	return tween


func _pulse(icon: Control) -> void:
	icon.scale = Vector2.ONE * 1.35
	create_tween().tween_property(icon, ^"scale", Vector2.ONE, 0.33)


func _clear_event() -> void:
	_event = ""
	_event_label.visible = false


func _rebuild_potions() -> void:
	var total := GameState.max_potions()
	while _potions.get_child_count() < total:
		var bottle := TextureRect.new()
		bottle.custom_minimum_size = Vector2(18, 24)
		bottle.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		bottle.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		bottle.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_potions.add_child(bottle)
	while _potions.get_child_count() > total:
		var extra := _potions.get_child(_potions.get_child_count() - 1)
		_potions.remove_child(extra)
		extra.queue_free()
	for i in total:
		(_potions.get_child(i) as TextureRect).texture = \
			potion_full if i < GameState.potions() else potion_empty


static func _kill(tween: Tween) -> void:
	if tween != null and tween.is_valid():
		tween.kill()
