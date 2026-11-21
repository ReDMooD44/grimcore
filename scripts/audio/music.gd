extends Node

## Müzik (autoload Music). Sahne değişince sahnenin parçasını Music
## kanalında döngüyle çalar; parça değişirken bir saniyede geçiş yapar.
## Aynı parça sürüyorsa baştan başlatmaz (kısımlar arası geçişte kesilmez).
##
##   ana menü, giriş, eğitim,   kor_ocagi.ogg
##   kamp
##   Unutulmuş Mahzen           mahzen.ogg
##   Batık Kale                 batik_kale.ogg
##   Kül Tapınağı               kul_tapinagi.ogg
##   boss kısımları (zN_s4)     boss.ogg
##   diğerleri                  sessiz
##
## Parçalar res://audio/music/ altında (MintoDog ve OpenGameArt, CC0;
## CREDITS.md).

const DIR := "res://audio/music/"
const MAIN_MENU := "res://scenes/ui/main_menu.tscn"
const TUTORIAL := "res://scenes/levels/tutorial.tscn"
const INTRO := "res://scenes/ui/intro.tscn"
const BUS := &"Music"
const FADE := 1.0
const SILENT_DB := -40.0

var _players: Array[AudioStreamPlayer] = []
var _active: int = 0
var _track: StringName = &""
var _scene: Node = null
var _tweens: Dictionary = {}   # oynatıcı -> sürmekte olan geçiş


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in 2:
		var player := AudioStreamPlayer.new()
		player.bus = BUS
		player.volume_db = SILENT_DB
		add_child(player)
		_players.append(player)


func _process(_delta: float) -> void:
	var scene := get_tree().current_scene
	if scene != _scene:
		_scene = scene
		play(track_for(scene.scene_file_path if scene != null else ""))


static func track_for(path: String) -> StringName:
	if path in [ZoneLook.CAMP_SCENE, MAIN_MENU, TUTORIAL, INTRO]:
		return &"kor_ocagi"
	if not path.contains("/zones/z"):
		return &""
	var file := path.get_file()
	if file.substr(3, 2) == "s4":
		return &"boss"
	return {"z1": &"mahzen", "z2": &"batik_kale", "z3": &"kul_tapinagi"}.get(file.substr(0, 2), &"")


func current() -> StringName:
	return _track


func player() -> AudioStreamPlayer:
	return _players[_active]


## Parçaya geçer (&"" sessizlik).
func play(track: StringName) -> void:
	if track == _track:
		return
	_track = track
	var old := _players[_active]
	_fade(old, SILENT_DB, true)
	if track == &"":
		return
	var path := "%s%s.ogg" % [DIR, track]
	if not ResourceLoader.exists(path):
		return
	_active = 1 - _active
	var fresh := _players[_active]
	var stream := load(path) as AudioStream
	if stream is AudioStreamOggVorbis:
		(stream as AudioStreamOggVorbis).loop = true
	fresh.stream = stream
	fresh.volume_db = SILENT_DB
	fresh.play()
	_fade(fresh, 0.0, false)


func _fade(target: AudioStreamPlayer, volume: float, stop_after: bool) -> void:
	# Önceki geçiş (ör. bu oynatıcıyı susturup durduracak olan) yeni parçayı
	# kesmesin.
	var running: Tween = _tweens.get(target)
	if running != null and running.is_valid():
		running.kill()
	var tween := create_tween()
	_tweens[target] = tween
	tween.tween_property(target, ^"volume_db", volume, FADE)
	if stop_after:
		tween.tween_callback(target.stop)
