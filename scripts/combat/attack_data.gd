class_name AttackData
extends Resource

## Bir vuruşun "ne kadar"ı. "Ne zaman"ı burada DEĞİL: hitbox'ın açılıp
## kapandığı an, öne kayma ve kombo penceresi AnimationPlayer'daki
## method track'lerinde duruyor
## (bkz. resources/animations/player_anims.tres).
##
## Böylece animasyonu değiştirince zamanlama onunla birlikte kayar;
## hasar ve savrulma gibi sayılar ise burada, Inspector'da kalır.

## AnimationPlayer'da çalıştırılacak animasyonun adı.
@export var animation: StringName = &"attack_1"

@export_group("Hasar")
## Hurtbox'a ulaşan hasar.
@export var damage: int = 10
## Vuruş anındaki kısa donma. Darbeyi "tok" yapan şey bu.
@export_range(0.0, 0.25, 0.005) var hit_stop: float = 0.045
## Hedefe uygulanan savrulma. x saldıranın baktığı yöne göre çevrilir.
@export var knockback: Vector2 = Vector2(240.0, -80.0)
## Vuruşun düşen hasarının bu oranı kadar ek hasar yanarak verilir
## (StatusEffects). Oyuncunun eşyalardan gelen Yakma statı buna eklenir.
@export_range(0.0, 2.0, 0.05) var burn: float = 0.0
## Aynısı, zehir: daha uzun sürede, daha yavaş.
@export_range(0.0, 2.0, 0.05) var poison: float = 0.0

@export_group("Saldıranın hareketi")
## Vuruşla birlikte öne kayma hızı (anim_lunge kancası uygular).
@export var lunge_speed: float = 240.0
## Saldırı sırasında yerçekimi çarpanı. Küçük değer havada asılı
## kalmayı verir.
@export_range(0.0, 1.0, 0.05) var gravity_scale: float = 0.25

@export_group("Hitbox biçimi")
## Hitbox'ın gövdeye göre yeri. x bakılan yöne göre çevrilir.
@export var hitbox_offset: Vector2 = Vector2(28.0, -22.0)
## Hitbox dikdörtgeninin boyu. Son vuruşu büyüterek daha ağır
## gösterebilirsin.
@export var hitbox_size: Vector2 = Vector2(46.0, 34.0)
