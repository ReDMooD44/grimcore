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

Godot 4.7.2 gerekiyor. Kurulu değilse:

```
winget install GodotEngine.GodotEngine --version 4.7.2
```

Taşınabilir olarak kurulur, `godot` ve `godot_console` komutlarını PATH'e
ekler, `winget uninstall GodotEngine.GodotEngine` ile tamamen kalkar.

| Komut | Ne yapar |
|---|---|
| `run.cmd` | oyunu doğrudan oynatır |
| `editor.cmd` | projeyi editörde açar |
| `test.cmd` | duman testini ekransız çalıştırır |

Editörden oynamak için `project.godot`'ı aç ve F5. Ana sahne
`scenes/levels/test_arena.tscn`.

## Test

`tests/smoke_test.tscn` girişleri `Input` üzerinden taklit edip mekaniği
ekransız doğruluyor: koşma, çift zıplamanın sayacı, üçüncü zıplamanın
engellenmesi, **çift zıplamanın platformlara yetmesi**, dash hızı ve
bekleme süresi, kombonun üç vuruşa bağlanması, toplam hasarın birebir
tutması, hiçbir vuruşun iki kez saymaması, **her vuruşun kuklayı itmesi**,
hit flash, **saldırı tuşunu basılı tutmanın komboyu sürdürmesi** ve
**haritadan düşenin geri doğması**.

```
test.cmd
```

Hata varsa çıkış kodu 1 olur, yani CI'ya olduğu gibi takılabilir.

| Tuş | İş |
|---|---|
| `A` / `D` · `←` `→` | hareket |
| `Space` / `K` | zıpla — havada tekrar basınca çift zıplama |
| `Shift` / `L` | dash |
| `J` / `X` | saldır — peş peşe bas ya da basılı tut, 3'lü kombo |

Haritadan düşersen başlangıç noktasına geri doğarsın; kuklalar da kendi
yerlerine döner.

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

Godot 4.7.2'de içe aktarıldı ve çalıştırıldı: hata ve uyarı yok. Duman
testindeki 36 kontrolün tamamı geçiyor, yani mekanik **ölçülerek**
doğrulanmış durumda — üç vuruşun toplam hasarı tam tuttu (80) ve üç
hasar olayı kaydedildi, yani çift sayma yok.

Sayılar iki tur oynandıktan sonra ayarlandı: hareket ve kombo
hızlandırıldı, knockback üç vuruşa dengeli dağıtıldı, zıplama
platformlara yetecek kadar yükseltildi. Daha fazla ayar gerekirse
yerleri yukarıdaki tabloda.
