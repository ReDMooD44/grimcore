class_name ShrineIndex
extends Resource

## Tapınak kimliği -> tapınağın bulunduğu sahne. Kısımlara bölünmeden önceki
## kayıtların kontrol noktası tapınağı eski sahnede gösteriyor; yüklemede
## tapınağın gerçek sahnesi buradan bulunuyor. tools/gen_sections.py yazar.

## StringName shrine_id -> String scene path
@export var scenes: Dictionary = {}
