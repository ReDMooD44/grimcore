class_name ParticleBurst
extends GPUParticles2D

## Tek atımlık parçacık efekti (scenes/feel/ altındaki hit_spark, dust,
## death_burst). Şimdilik dokusuz: her parçacık düz bir kare, rengi ve
## boyu sahnedeki ParticleProcessMaterial'da. Sprite'a geçmek için
## sahnede `texture` alanına bir doku vermek yeterli.
##
## Ağaca girince bir kez atar, ömrü bitince kendini siler.

## Efektin adı (testler ve hata ayıklama için).
@export var kind: StringName = &""


func _ready() -> void:
	one_shot = true
	emitting = true
	var timer := get_tree().create_timer(lifetime + 0.25, false)
	timer.timeout.connect(queue_free)
