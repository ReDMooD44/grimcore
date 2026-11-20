extends Node

## Merkezi ses (autoload AudioManager). `play(&"hit")` sesi SFX kanalında,
## 8 sesli bir havuzdan çalar. Aynı ses art arda robotik duyulmasın diye
## perde her seferinde 0.9–1.1 arasında rastgele; aynı ses 30 ms içinde
## ikinci kez çalmaz (çoklu isabet tek karede). Oyun duraklatılmışken de
## çalar (menü tıklaması).
##
## Ses dosyası: res://audio/sfx/<ad>.ogg ya da .wav. Yoksa
## PlaceholderSounds kodla bir yer tutucu üretir; dosyayı koymak kodu
## değiştirmeden onun yerini alır.

signal played(sound: StringName)

const SOUNDS: Array[StringName] = [&"swing", &"hit", &"crit", &"hurt", &"dash", &"jump",
	&"land", &"death", &"click"]
const DIR := "res://audio/sfx/"
const EXTENSIONS := ["ogg", "wav"]
const BUS := &"SFX"
const VOICES := 8
const PITCH_MIN := 0.9
const PITCH_MAX := 1.1
const REPEAT_MS := 30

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


## Sesin akışı: dosya varsa o, yoksa yer tutucu. Önbellekte tutulur.
func stream_for(sound: StringName) -> AudioStream:
	if _streams.has(sound):
		return _streams[sound]
	var stream: AudioStream = null
	for ext in EXTENSIONS:
		var path := "%s%s.%s" % [DIR, sound, ext]
		if ResourceLoader.exists(path):
			stream = load(path) as AudioStream
			break
	if stream == null:
		stream = PlaceholderSounds.make(sound)
	_streams[sound] = stream
	return stream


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
