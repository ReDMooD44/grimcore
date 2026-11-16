# Grimcore

Grimvalor / Swordigo tarzı bir aksiyon-platform oyununun çekirdeği:
hareketin ve kılıcın hissi, üzerine de Grimvalor'daki ilerleme sistemi.

- Akıcı koşma, zıplama, **çift zıplama**, **dash**
- Peş peşe **3 vuruşluk kılıç kombosu**. Hitbox animasyonun doğru karesinde
  açılıp kapanıyor, vuruşla birlikte karakter öne kayıyor.
- **Ruh ve altın**, tapınakta **stat yükseltme** (can, hasar, kritik) ve
  **dükkân**
- **Eşyalar**: 1 silah + 2 aksesuar. Can çalma, zırh delme, saldırı hızı
  verebiliyorlar; değerler düz toplanıyor ve her statın bir tavanı var.
- **İki katmanlı kayıt**: kalıcı olan anında yazılıyor, kontrol noktası
  tapınakta. Ölüm cezalı bir dinlenme.
- Hepsi spagetti değil, **girdi kuyruklu bir durum makinesi** üzerinde.

Godot 4.x (4.4+). Görseller yer tutucu renkli şekiller.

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
| `test.cmd` | iki test paketini ekransız çalıştırır |

Editörden oynamak için `project.godot`'ı aç ve F5. Ana sahne
`scenes/levels/test_arena.tscn`.

| Tuş | İş |
|---|---|
| `A` / `D` · `←` `→` | hareket |
| `Space` / `K` | zıpla; havada tekrar basınca çift zıplama |
| `Shift` / `L` | dash |
| `J` / `X` | saldır; peş peşe bas ya da basılı tut, 3'lü kombo |
| `E` / `↑` | tapınakta dinlen, sandık aç |

**Tapınakta** (arena başlangıcı), arayüz gelene kadar rakam tuşları:
`1` Can, `2` Hasar, `3` Kritik yükselt (ruh); `4`–`8` dükkândan eşya al
(altın: Vampir Yüzüğü, Rüzgar Yüzüğü, Keskinlik Tılsımı, Gümüş Pala,
Kemikkıran); `0` aksesuarları çıkar. Alınan eşya, uygun yuva boşsa kendiliğinden
kuşanılıyor.

Arenada: iki kukla (sağdaki zırhsız, soldaki platformdaki zırhlı; zırh delme
orada anlam kazanıyor), biri yerde biri yüksek platformda iki sandık, ve
ölümü denemek için sağ uçta diken. Kuklalar ölmüyor ama canları bitince ruh
ve altın veriyor. Haritadan düşersen başlangıç noktasına geri doğarsın.

Hitbox'ları görmek için editörde **Debug → Visible Collision Shapes**.

## Kayıt

Kayıt `%APPDATA%\Godot\app_userdata\Grimcore\saves\` altında, iki JSON
dosyası:

| Dosya | Ne zaman yazılır | İçinde |
|---|---|---|
| `ledger.json` | değiştiği an | ruh, altın, stat seviyeleri, envanter, kuşanılanlar, açılan sandıklar |
| `checkpoint.json` | tapınakta dinlenince | son tapınak |

Sıfırdan başlamak için o klasörü sil. Testler gerçek kayda dokunmuyor,
kendi `test_saves\` klasörlerini kullanıyorlar.

## Test

```
test.cmd
```

İki paket var, ikisi de girişleri taklit edip ekransız çalışıyor:

- **`tests/smoke_test.tscn`** (50 kontrol): hareket, kombo, isabet, savrulma,
  düşüp geri doğma; **girdi kuyruğunun** pencereden önce basılan saldırıyı
  bağlaması (kuyruk kapalıyken bağlamadığı da kontrol ediliyor), can çalma,
  en yüksek saldırı hızında üç vuruşun da isabet etmesi, hit stop'un saldırı
  hızını sıfırlamaması, dikende ölüp %30 ruh kaybetmek.
- **`tests/rpg_test.tscn`** (74 kontrol): içerik ve denge (10 seviyelik
  tablolar, eşyaların tavan altında kalması, kılıç ve aksesuar sıralaması),
  yükseltme maliyetleri ve tavanlar,
  düz toplama, kuşanma kuralları, dükkân ve sandık yazmalarının atomikliği,
  **"satın al, oyunu kapat, altın geri gelmesin"**, ölüm ve dinlenme, bozuk
  ya da yeni sürüm kayıt dosyası, zırh ve kritik formülleri, sahnedeki
  kalıcı kimliklerin tekilliği.

Hata varsa çıkış kodu 1 olur, yani CI'ya olduğu gibi takılabilir.
`rpg_test`'in çıktısındaki birkaç WARNING/ERROR satırı kasıtlı: test, kayıt
dosyasını bilerek bozuyor ve yeni sürüm bir kaydın üzerine yazmayı deniyor.

## Ayar yapmak

Kodu açmadan değiştirebileceğin şeyler:

| Ne | Nerede |
|---|---|
| Hız, zıplama, yerçekimi, dash, girdi kuyruğu süreleri | `scenes/player/player.tscn` → `Player`, Inspector |
| Vuruş başına hasar, savrulma, öne kayma, hitbox boyu | `resources/attacks/attack_1..3.tres` |
| **Hitbox ne zaman açılıp kapanıyor**, kombo penceresi | `resources/animations/player_anims.tres` → AnimationPlayer'da anahtarı kaydır |
| Statların tabanı, tavanı, yükseltme maliyeti | `data/stat_table.tres` |
| Eşyalar ve fiyatları | `data/items/*.tres`; yeni eşyayı `item_catalog.tres`'e de ekle |
| Düşmanın canı, zırhı, ödülü | `data/enemies/*.tres` |
| Sandık içeriği, dükkân stoku | arenada `Chest` ve `Shrine` düğümleri, Inspector |

## Yapı

```
scripts/
  core/
    game_state.gd     Autoload: üç katmanın sahibi, bütün kurallar
    save_manager.gd   Autoload: JSON, atomik yazma, sürüm
    ledger.gd         Defter: anında yazılan her şey
    checkpoint.gd     Kontrol noktası: tapınakta yazılan
    session.gd        Oturum: hiç yazılmayan
  rpg/                stat ve eşya tanımları, PlayerStats
  combat/             hitbox, hurtbox, hasar paketi, formüller, düşman verisi
  state_machine/      State, StateMachine, InputQueue (oyuncuya özel bir şey yok)
  player/             gövde ve durumlar
  world/              tapınak, sandık
  enemies/ levels/ ui/
data/                 stat tablosu, eşyalar, düşmanlar (.tres)
resources/            vuruşlar ve animasyonlar
scenes/               player, enemies, world, levels
tests/                iki test paketi ve ortak TestKit
```

Neden böyle:
- Hareket ve savaş çekirdeği: [docs/mimari.md](docs/mimari.md)
- RPG, envanter ve kayıt: [docs/rpg-mimari.md](docs/rpg-mimari.md)
- Yükseltme tablosu, eşyalar ve fiyatlar: [docs/denge.md](docs/denge.md)

## Durum

Godot 4.7.2'de içe aktarılıyor ve çalışıyor, hata yok. İki test paketinin
124 kontrolü geçiyor.

Henüz olmayanlar: tapınak ve dükkân **arayüzü** (şimdilik rakam tuşları),
**oda geçişleri**, ölebilen gerçek bir düşman, oyuncunun hasar alınca
savrulması. Ayrıntısı [docs/rpg-mimari.md](docs/rpg-mimari.md) sonunda.
