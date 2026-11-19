class_name TestKit
extends Node

## Ekransız testlerin ortak parçaları: kontrol sayacı, sonuç satırı ve
## gerçek kayıt dosyalarına dokunmamak için yalıtım.

## Testlerin kayıt klasörü. Gerçek kayıt user://saves altında; testler
## buraya yazıp her başlangıçta siliyor.
const TEST_SAVE_DIR := "user://test_saves"

var _checks: int = 0
var _fails: int = 0


## Testi oyuncunun kaydından ayırır ve temiz bir oyunla başlatır. Ayrıca
## dinlenme ve ölümün sahneyi değiştirmesini kapatır; yoksa test sahnesi
## arenayla değiştirilip test yarıda kalırdı.
func isolate_save() -> void:
	GameState.auto_change_scene = false
	# Ayarlar da gerçek dosyaya değil test dosyasına; testler varsayılanla başlar.
	Settings.use_path("user://test_settings.json")
	Settings.reset_all()
	SaveManager.use_directory(TEST_SAVE_DIR)
	GameState.new_game()


func section(title: String) -> void:
	print("")
	print(title)


func _check(label: String, ok: bool, detail: String = "") -> void:
	_checks += 1
	var suffix := "  (%s)" % detail if detail != "" else ""
	if ok:
		print("  gecti   %s%s" % [label, suffix])
	else:
		_fails += 1
		print("  KALDI   %s%s" % [label, suffix])


## Sonucu yazdırır ve çıkar. Hata varsa çıkış kodu 1: CI'ya olduğu gibi takılır.
func finish() -> void:
	print("")
	print("%d kontrol, %d kaldı" % [_checks, _fails])
	get_tree().quit(1 if _fails > 0 else 0)
