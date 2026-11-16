class_name Hurtbox
extends Area2D

## Hasar ALAN alan. Kendisi hiçbir şey yapmaz, sadece haber verir;
## canı eksiltmek, savrulmak, yanıp sönmek sahibinin işi. Böylece aynı
## Hurtbox'ı kuklaya da, gerçek bir düşmana da, kırılabilir bir sandığa
## da takabiliyoruz.

signal hit_taken(attack: AttackData, from_direction: int)


## from_direction: saldıranın baktığı yön (-1 sol, +1 sağ). Savrulmanın
## yönünü bundan hesaplıyoruz, iki gövdenin yerinden değil; yoksa
## tam üstünde dururken savrulma yönü rastgele olur.
func take_hit(attack: AttackData, from_direction: int) -> void:
	hit_taken.emit(attack, from_direction)
