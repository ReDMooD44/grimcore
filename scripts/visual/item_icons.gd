class_name ItemIcons
extends RefCounted

## Eşya ikonları: res://art/items/<eşya kimliği>.png (32x32 civarı). Dosya
## yoksa null; arayüz ikonsuz devam eder. Yeni ikon koymak dosyayı bu adla
## bırakmak (kaynaklar CREDITS.md'de).

const DIR := "res://art/items/"

static var _cache: Dictionary = {}


static func icon_for(item_id: StringName) -> Texture2D:
	if _cache.has(item_id):
		return _cache[item_id]
	var path := "%s%s.png" % [DIR, item_id]
	var texture: Texture2D = load(path) as Texture2D if ResourceLoader.exists(path) else null
	_cache[item_id] = texture
	return texture
