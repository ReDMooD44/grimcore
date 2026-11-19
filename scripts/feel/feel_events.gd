extends Node

## Vuruş hissi olay kanalı (autoload FeelEvents). GameFeel ham oyun
## sinyallerini (Hurtbox.hit_taken, Enemy.defeated, oyuncunun durum
## geçişleri, düğme basışları) bu olaylara çeviriyor; efektler (donma,
## sarsıntı, sayılar, parçacıklar, sesler) yalnızca bunları dinliyor.
## Savaş, kayıt ve arayüz kodu bu kanaldan habersiz.

## Oyuncu olmayan bir şeye (düşman, kukla) can düşüren isabet. heavy:
## saldırının hit_stop verisi ağır (3. vuruş). by_player: vuran oyuncu.
signal enemy_hit(at: Vector2, dealt: int, crit: bool, heavy: bool, by_player: bool)
## Oyuncunun canı düştü (bloklanan ya da dokunulmazken gelen sayılmaz).
signal player_hurt(at: Vector2, dealt: int)
signal enemy_died(at: Vector2)
## Oyuncu bir saldırıya başladı (her kombo vuruşu).
signal swing(at: Vector2)
signal dash(at: Vector2, dir: int)
signal jumped(at: Vector2)
## Düşüşten yere indi.
signal landed(at: Vector2)
## Herhangi bir arayüz düğmesine basıldı.
signal ui_click
