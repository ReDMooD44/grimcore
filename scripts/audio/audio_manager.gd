extends Node

## Merkezi ses (autoload AudioManager). `play(&"hit")` sesi SFX kanalında,
## 8 sesli bir havuzdan çalar. Aynı ses art arda robotik duyulmasın diye
## perde her seferinde 0.9–1.1 arasında rastgele; aynı ses 30 ms içinde
## ikinci kez çalmaz (çoklu isabet tek karede). Oyun duraklatılmışken de
## çalar (menü tıklaması).
##
## Ses dosyası: res://audio/sfx/<ad>.ogg ya da .wav; birden çok çeşit için
## <ad>_1.ogg, <ad>_2.ogg ... (her çalışta biri rastgele). Yoksa
## PlaceholderSounds kodla bir yer tutucu üretir; dosyayı koymak kodu
## değiştirmeden onun yerini alır.

signal played(sound: StringName)

const SOUNDS: Array[StringName] = [&"swing", &"hit", &"crit", &"hurt", &"dash", &"jump",
	&"land", &"death", &"click", &"block", &"perfect_block", &"shoot", &"drink", &"chest_open",
	&"rest", &"portal", &"arena_close", &"arena_open", &"trap", &"boss_roar", &"player_death",
	&"buy", &"upgrade"]
const DIR := "res://audio/sfx/"
const EXTENSIONS := ["ogg", "wav"]
const BUS := &"SFX"
const VOICES := 8
const PITCH_MIN := 0.9
const PITCH_MAX := 1.1
const REPEAT_MS := 30
const MAX_VARIANTS := 9

var _players: Array[AudioStreamPlayer] = []
var _next: int = 0
var _streams: Dictionary = {}
var _last_played: Dictionary = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in VOICES:
		var player := AudioStreamPlayer.new()
		player.name = "Voice%d" % i
		player.bus = BUS
		add_child(player)
		_players.append(player)


static func random_pitch() -> float:
	return randf_range(PITCH_MIN, PITCH_MAX)


## Sesin akışı: dosyası varsa çeşitlerinden biri (rastgele), yoksa yer
## tutucu. Çeşitler önbellekte tutulur.
func stream_for(sound: StringName) -> AudioStream:
	var variants := variants_for(sound)
	if variants.is_empty():
		return null
	return variants[randi() % variants.size()]


## Sesin bütün çeşitleri: <ad>.ogg ve <ad>_1..9.ogg (ya da .wav); hiçbiri
## yoksa tek bir yer tutucu.
func variants_for(sound: StringName) -> Array[AudioStream]:
	if _streams.has(sound):
		return _streams[sound]
	var found: Array[AudioStream] = []
	var names: Array[String] = [String(sound)]
	for i in range(1, MAX_VARIANTS + 1):
		names.append("%s_%d" % [sound, i])
	for base in names:
		for ext in EXTENSIONS:
			var path := "%s%s.%s" % [DIR, base, ext]
			if ResourceLoader.exists(path):
				found.append(load(path) as AudioStream)
				break
	if found.is_empty():
		var placeholder := PlaceholderSounds.make(sound)
		if placeholder != null:
			found.append(placeholder)
	_streams[sound] = found
	return found


## Sesi çalar ve çalan oyuncuyu döndürür; çalmadıysa (bilinmeyen ses, 30 ms
## kuralı) null.
func play(sound: StringName, volume_db: float = 0.0) -> AudioStreamPlayer:
	var now := Time.get_ticks_msec()
	if _last_played.has(sound) and now - int(_last_played[sound]) < REPEAT_MS:
		return null
	var stream := stream_for(sound)
	if stream == null:
		return null
	_last_played[sound] = now
	var player := _free_voice()
	player.stream = stream
	player.pitch_scale = random_pitch()
	player.volume_db = volume_db
	player.play()
	played.emit(sound)
	return player


func _free_voice() -> AudioStreamPlayer:
	for player in _players:
		if not player.playing:
			return player
	var player := _players[_next]
	_next = (_next + 1) % _players.size()
	return player
