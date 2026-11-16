class_name Hurtbox
extends Area2D

## Hasar ALAN alan. Kendisi hiçbir şey yapmaz, sadece haber verir;
## zırhı uygulamak, canı eksiltmek, savrulmak sahibinin işi. Böylece aynı
## Hurtbox'ı oyuncuya da, kuklaya da, kırılabilir bir sandığa da
## takabiliyoruz.
##
## Sahibi, sinyal işleyicisinde packet.dealt'ı doldurmalı: gerçekten
## düşen can. Sinyal eşzamanlı olduğu için saldıran taraf take_hit
## döndüğü an bu sayıyı okuyabiliyor (can çalma için).

signal hit_taken(packet: DamagePacket)


func take_hit(packet: DamagePacket) -> void:
	hit_taken.emit(packet)
