class_name StatTable
extends Resource

## Oyundaki bütün statların tanımları (data/stat_table.tres). Tasarımcının
## verisi; oyun sırasında hiç değişmez ve asla kayda yazılmaz.

@export var stats: Array[StatDef] = []


func find(id: StringName) -> StatDef:
	for def in stats:
		if StringName(def.id) == id:
			return def
	return null
