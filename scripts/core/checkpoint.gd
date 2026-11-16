class_name Checkpoint
extends Resource

## Kontrol noktası: yalnızca tapınakta dinlenince diske yazılan veri.
##
## Neredeyse boş, ve bu bilinçli. Can dinlenince zaten dolduğu için
## saklamaya gerek yok; konum da son tapınaktan türetiliyor. Geriye
## "nerede doğacağım" sorusunun cevabı kalıyor.
##
## Sahne yolu saklanıyor çünkü henüz bir tapınak kataloğu yok. Tapınak
## sayısı artıp sahneler taşınmaya başladığında, eşyalardaki gibi bir
## kimlik -> sahne kataloğuna geçmek gerekecek.

var scene_path: String = ""
var shrine_id: StringName = &""


func is_valid() -> bool:
	return not scene_path.is_empty() and shrine_id != &""


func to_dict() -> Dictionary:
	return {"scene_path": scene_path, "shrine_id": String(shrine_id)}


static func from_dict(data: Dictionary) -> Checkpoint:
	var checkpoint := Checkpoint.new()
	checkpoint.scene_path = str(data.get("scene_path", ""))
	checkpoint.shrine_id = StringName(str(data.get("shrine_id", "")))
	return checkpoint
