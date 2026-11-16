class_name ItemCatalog
extends Resource

## Oyundaki bütün eşyaların listesi (data/items/item_catalog.tres). Kayıt
## dosyası eşya id'si tutar; id'den eşyanın tanımına buradan gidilir.
##
## Yeni eşya: data/items altına bir .tres ekle, sonra bu listeye koy.
## Listede olmayan eşya oyunda yok sayılır.

@export var items: Array[ItemData] = []


func find(id: StringName) -> ItemData:
	if id == &"":
		return null
	for item in items:
		if item != null and item.id == id:
			return item
	return null


## Boş ya da tekrar eden id'leri listeler. İki eşyanın aynı id'yi
## taşıması, kayıttan yüklerken birinin sessizce diğerine dönüşmesi demek.
func validate() -> PackedStringArray:
	var problems := PackedStringArray()
	var seen := {}
	for item in items:
		if item == null:
			problems.append("katalogda boş giriş var")
			continue
		if item.id == &"":
			problems.append("'%s' eşyasının id'si boş" % item.display_name)
		elif seen.has(item.id):
			problems.append("'%s' id'si iki kez kullanılmış" % item.id)
		seen[item.id] = true
	return problems
