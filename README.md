# Grimcore

Grimvalor / Swordigo tarzı bir aksiyon-platform oyununun **çekirdek
mekaniği**. RPG sistemi, envanter, düşman yapay zekâsı yok — sadece
hareketin ve kılıcın hissi.

- Akıcı koşma, zıplama, **çift zıplama**, **dash**
- Peş peşe **3 vuruşluk kılıç kombosu**; hitbox animasyonun doğru
  karesinde açılıp kapanıyor, vuruşla birlikte karakter öne kayıyor
- Vuruşu algılayan, beyazlayıp geriye savrulan bir **test kuklası**
- Hepsi spagetti değil, **durum makinesi** üzerinde

Godot 4.x (4.4+). Görseller yer tutucu renkli şekiller; mekaniği
hissetmek için yeterli, sanat beklemeden çalışır.

## Çalıştırma

Godot'da `project.godot`'ı aç ve F5'e bas. Ana sahne
`scenes/levels/test_arena.tscn`.

| Tuş | İş |
|---|---|
| `A` / `D` · `←` `→` | hareket |
| `Space` / `K` | zıpla — havada tekrar basınca çift zıplama |
| `Shift` / `L` | dash |
| `J` / `X` | saldır — peş peşe basınca 3'lü kombo |

Hitbox'ları görmek için editörde **Debug → Visible Collision Shapes**.
Kırmızı dikdörtgen kılıcın hasar penceresi, yeşil olan kuklanın
hurtbox'ı.

## Ayar yapmak

Kodu açmadan değiştirebileceğin şeyler:

| Ne | Nerede |
|---|---|
| Hız, zıplama yüksekliği, yerçekimi, coyote time, dash süresi | `scenes/player/player.tscn` → `Player` düğümü, Inspector |
| Vuruş başına hasar, savrulma, öne kayma, hitbox boyu | `resources/attacks/attack_1..3.tres` |
| **Hitbox ne zaman açılıp kapanıyor**, kombo penceresi, öne kaymanın anı | `resources/animations/player_anims.tres` → AnimationPlayer'da ilgili anahtarı kaydır |
| Kombo uzunluğu | `Player.attacks` dizisine bir `AttackData` daha ekle — kod değişmez |
| Üçlü zıplama | `Player.max_air_jumps` = 2 |

Saldırı zamanlaması **koda gömülü değil**. `attack_1` animasyonundaki
`anim_hitbox_on` anahtarını sürükleyince kılıç daha erken kesmeye
başlar; `anim_combo_window` anahtarları arasını açınca kombo daha
bağışlayıcı olur.

## Yapı

```
scripts/
  state_machine/     State + StateMachine  (oyuncuya özel hiçbir şey yok)
  player/
    player.gd        gövde, ortak hareket parçaları, giriş tamponları
    states/          idle, run, jump, fall, dash, attack
  combat/
    attack_data.gd   bir vuruşun sayıları (hasar, savrulma, hitbox boyu)
    hitbox.gd        hasar veren alan
    hurtbox.gd       hasar alan alan
  enemies/
    dummy.gd         test kuklası: hasar, hit flash, knockback
resources/
  attacks/           üç vuruşun .tres dosyaları
  animations/        oyuncu animasyonları + SALDIRI ZAMANLAMASI
scenes/
  player/ enemies/ levels/
```

Mimarinin neden böyle olduğu ve hangi tuzaklardan kaçındığı:
[docs/mimari.md](docs/mimari.md).

## Durum

Bu depo hiç Godot'da açılmadı — yazıldı, tutarlılığı kontrol edildi,
ama **oynanarak doğrulanmadı**. İlk açılışta beklenenler: Godot
dosyaları 4.x'e yükseltir, `.godot/` klasörünü ve `.uid` dosyalarını
üretir. Sayıların hiçbiri oynanarak ayarlanmadı; hepsi makul başlangıç
değerleri.
