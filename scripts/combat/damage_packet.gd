class_name DamagePacket
extends RefCounted

## Tek bir isabetin bütün bilgisi. Her vuruşta yeniden oluşturulur.
##
## Neden ayrı bir paket: AttackData paylaşılan bir .tres. Stat çarpanını
## ya da kritik sonucunu onun üzerine yazsaydık bütün saldırılar etkilenir,
## editörde kaydedilince de dosyaya işlerdi. Paket, saldıranın o anki
## statlarıyla hesaplanmış, yalnızca bu isabete ait bir kopya.

## Zırhtan önceki hasar (stat çarpanı ve kritik uygulanmış).
var amount: int = 0
var is_crit: bool = false
## 0..1. Hedefin zırhının bu oranı yok sayılır.
var armor_pen: float = 0.0
## Saldıranın baktığı yöne çevrilmiş savrulma.
var knockback: Vector2 = Vector2.ZERO
## -1 sol, +1 sağ.
var direction: int = 1
## Saldıranın yaşayacağı vuruş donması (kritikte daha uzun).
var hit_stop: float = 0.0
## Hangi saldırıdan geldiği. Tuzak ya da çevre hasarında null.
var attack: AttackData = null
## Düşen hasarın bu oranı kadar ek hasar yanarak / zehirle gelir.
## Alıcı, zırhtan sonra düşen can üzerinden uygular.
var burn: float = 0.0
var poison: float = 0.0
## Vuruşu yapan düğüm (düşman, oyuncu). Tuzakta null.
var source: Node = null

## Alıcının doldurduğu sonuç: zırhtan sonra gerçekten düşen can.
## Hurtbox.take_hit eşzamanlı çalıştığı için Hitbox bunu hemen geri
## okuyabiliyor; can çalma bu sayı üzerinden hesaplanıyor.
var dealt: int = 0
