extends Node

## Diske yazmanın tek sorumlusu (Autoload: SaveManager). Neyin
## kaydedileceğini GameState bilir; burası nasıl kaydedileceğini.
##
## İki dosya var, çünkü yazılma sıklıkları farklı ve biri bozulursa
## diğerini yanında götürmemeli:
##     ledger.json      Defter: her değişiklikte
##     checkpoint.json  Kontrol noktası: yalnızca tapınakta
##
## Her dosyanın biçimi:
##     {"version": 1, "saved_at": <unix>, "data": {...}}
##
## Atomik yazma: önce .tmp'ye yazılır, eski dosya .bak olur, .tmp asıl
## dosyanın yerine geçer. Yazma sırasında oyun çökerse elimizde ya eski
## dosya ya da .bak kalır; yarım yazılmış bir kayıt hiçbir zaman okunmaz.
##
## Bilerek bir sınıf adı (class_name) yok: Autoload adıyla çakışırdı.

signal save_failed(file_name: String, error: Error)

## Biçim değiştiğinde artır ve _migrate'e bir adım ekle.
const VERSION := 1
const LEDGER := "ledger"
const CHECKPOINT := "checkpoint"

var save_dir: String = "user://saves"

## Oyundan yeni sürümle yazılmış dosyalar. Bunları okumuyoruz, ama okumamak
## yetmez: GameState boş bir kayıtla başlayıp ilk değişiklikte üzerine
## yazardı. Oyunun eski bir sürümünü açmak, yeni sürümdeki ilerlemeyi
## silmemeli; bu dosyalara yazma reddediliyor.
var _newer_version: Dictionary = {}


## Testler gerçek kayda dokunmasın diye kendi klasörlerini kullanır.
func use_directory(dir: String) -> void:
	save_dir = dir
	_newer_version.clear()


func path_of(file_name: String) -> String:
	return save_dir.path_join(file_name + ".json")


func has_save() -> bool:
	return FileAccess.file_exists(path_of(LEDGER)) \
		or FileAccess.file_exists(path_of(LEDGER) + ".bak")


func write(file_name: String, data: Dictionary) -> Error:
	if _newer_version.has(file_name):
		return _fail(file_name, ERR_UNAUTHORIZED)
	var dir := ProjectSettings.globalize_path(save_dir)
	var err := DirAccess.make_dir_recursive_absolute(dir)
	if err != OK:
		return _fail(file_name, err)

	var final_path := ProjectSettings.globalize_path(path_of(file_name))
	var tmp_path := final_path + ".tmp"
	var bak_path := final_path + ".bak"

	var payload := {
		"version": VERSION,
		"saved_at": int(Time.get_unix_time_from_system()),
		"data": data,
	}
	var file := FileAccess.open(tmp_path, FileAccess.WRITE)
	if file == null:
		return _fail(file_name, FileAccess.get_open_error())
	file.store_string(JSON.stringify(payload, "\t"))
	file.close()

	# Windows'ta hedef dosya varken yeniden adlandırma başarısız olabiliyor;
	# bu yüzden önce eski .bak'ı siliyor, sonra sırayla kaydırıyoruz.
	if FileAccess.file_exists(final_path):
		if FileAccess.file_exists(bak_path):
			DirAccess.remove_absolute(bak_path)
		err = DirAccess.rename_absolute(final_path, bak_path)
		if err != OK:
			return _fail(file_name, err)

	err = DirAccess.rename_absolute(tmp_path, final_path)
	if err != OK:
		return _fail(file_name, err)
	return OK


## Dosyanın data bölümünü döndürür. Asıl dosya yoksa ya da bozuksa .bak
## denenir; ikisi de olmazsa boş sözlük.
func read(file_name: String) -> Dictionary:
	var final_path := path_of(file_name)
	for candidate in [final_path, final_path + ".bak"]:
		var data = _read_file(file_name, candidate)
		if data is Dictionary:
			return data
		# Asıl dosya yeni sürümse eski .bak'a düşmüyoruz: onunla oynanan
		# hiçbir şey kaydedilemeyeceği için oyuncuyu yanıltırdı.
		if _newer_version.has(file_name):
			return {}
	return {}


## "Yeni oyun" için: kayıt klasörünü silmez, yanına tarihli bir yedeğe
## taşır (saves -> saves_yedek_2026-11-18_17-40) ve yedeğin yolunu döner.
## Kayıt yoksa hiçbir şey yapmaz, boş yedek açmaz ve "" döner.
func backup_and_clear() -> String:
	if not has_save() and not FileAccess.file_exists(path_of(CHECKPOINT)):
		return ""
	var source := ProjectSettings.globalize_path(save_dir)
	var now := Time.get_datetime_dict_from_system()
	var stamp := "%04d-%02d-%02d_%02d-%02d" % [now.year, now.month, now.day, now.hour, now.minute]
	var target := "%s_yedek_%s" % [source, stamp]
	var n := 2
	while DirAccess.dir_exists_absolute(target):
		target = "%s_yedek_%s_%d" % [source, stamp, n]
		n += 1
	var err := DirAccess.rename_absolute(source, target)
	if err != OK:
		push_error("SaveManager: kayıt yedeklenemedi (%s)." % error_string(err))
		return ""
	_newer_version.clear()
	return target


## Kaydı tamamen siler. Yeni sürüm kilidi de kalkar: oyuncu bilerek
## "Yeni Oyun" demiştir.
func delete_all() -> void:
	_newer_version.clear()
	for file_name in [LEDGER, CHECKPOINT]:
		var base := ProjectSettings.globalize_path(path_of(file_name))
		for path in [base, base + ".bak", base + ".tmp"]:
			if FileAccess.file_exists(path):
				DirAccess.remove_absolute(path)


func _read_file(file_name: String, path: String) -> Variant:
	if not FileAccess.file_exists(path):
		return null
	# JSON.parse_string bozuk dosyada motor seviyesinde ERROR basıyor;
	# yarım kalmış bir kayıt beklenen bir durum, uyarı yeterli.
	var json := JSON.new()
	var parsed = json.data if json.parse(FileAccess.get_file_as_string(path)) == OK else null
	if not parsed is Dictionary:
		push_warning("SaveManager: '%s' okunamadı, yedek deneniyor." % path)
		return null
	var data = parsed.get("data")
	if not data is Dictionary:
		push_warning("SaveManager: '%s' içinde veri yok." % path)
		return null
	var version := int(parsed.get("version", 0))
	# Daha yeni bir sürümün kaydını okumuyoruz: bilmediğimiz alanları
	# sessizce atıp geri yazmak, oyuncunun ilerlemesini silmek olurdu.
	if version > VERSION:
		push_warning("SaveManager: '%s' sürümü (%d) oyundan yeni (%d), okunmadı ve üzerine yazılmayacak."
			% [path, version, VERSION])
		_newer_version[file_name] = true
		return null
	return _migrate(data, version)


## Eski sürüm kaydı bugünkü biçime getirir. Şu an tek sürüm var. Biçim
## değiştiğinde VERSION'ı artırıp buraya adım adım dönüşüm eklenir:
##     if version < 2: data = _v1_to_v2(data)
func _migrate(data: Dictionary, _version: int) -> Dictionary:
	return data


func _fail(file_name: String, err: Error) -> Error:
	push_error("SaveManager: '%s' yazılamadı (%s)." % [file_name, error_string(err)])
	save_failed.emit(file_name, err)
	return err
