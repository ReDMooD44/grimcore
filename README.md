# Grimcore

Grimvalor / Swordigo tarzı bir aksiyon-platform oyununun çekirdeği:
hareketin ve kılıcın hissi, üzerine de Grimvalor'daki ilerleme sistemi.

- Akıcı koşma, zıplama, **çift zıplama**, **dash**
- Peş peşe **3 vuruşluk kılıç kombosu**. Hitbox animasyonun doğru karesinde
  açılıp kapanıyor. Karakter vururken öne atılmıyor, yerinde kalıyor.
- **Ruh ve altın**, tapınakta **stat yükseltme** (can, hasar, kritik, iksir)
  ve **dükkân**
- **32 eşya, beş nadirlik** (sıradan, nadir, özel, epik, efsanevi; menüde
  renkli): 1 silah + 1 zırh + 2 aksesuar + 1 yan el. Can çalma, zırh delme,
  saldırı hızı, zırh, **yakma, zehirleme, yanma ve zehir direnci**, ruh
  kazancı verebiliyorlar; değerler düz toplanıyor ve her statın bir tavanı
  var. **Envanter menüsünden** kuşanılıyor, tapınakta satılıyor. Efsaneviler
  satılmıyor: sandıktan ve boss'tan çıkıyor.
- **Yan el: menzilli silah ya da kalkan.** Menzilli silah (6 tane) ayrı tuşla
  ateş ediyor; kalkan (4 tane) aynı tuş basılı tutulunca kalkıyor, önden gelen
  vuruşu kesiyor, tam zamanında kaldırılırsa tamamen karşılıyor.
- **Yanma ve zehir**: vuruştan sonra süreyle işleyen, zırhı yok sayan ek
  hasar. Bazı düşmanlar da yakıyor ya da zehirliyor; bazıları dirençli.
- **İksirler**: tapınakta dinlenince doluyor (ölünce ve oyun açılınca da);
  boss öldürmek doldurmuyor. Sayısı ve gücü tapınakta yükseltiliyor.
- **İki katmanlı kayıt**: kalıcı olan anında yazılıyor, kontrol noktası
  tapınakta. Ölüm cezalı bir dinlenme.
- **Düşmanlar**: fark eden, kovalayan, uyarıp vuran, ölen. Vurulmak
  saldırılarını kesmiyor. Üç bölge için 6 tür ve 3 boss verisi; sıradan
  düşman dinlenince geri gelir; boss ölünce bölümü bitirir, dinlenince
  dönmez, oyun yeniden açılınca döner. **İlk kesiliş** büyük ödül ve bir
  eşya veriyor, sonrakiler küçük bir tekrar ödülü. Her kesilişte boss'un
  **ganimetinden** henüz sahip olunmayan bir eşya da düşüyor. Vurulan oyuncu savrulur ve
  kısa süre dokunulmaz olur.
- **Büyük harita**: kampın sağında üç bölge, 4 tapınak, çukurlar,
  platformlar, 6 sandık, 24 sıradan düşman ve 3 boss.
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
| `test.cmd` | üç test paketini ekransız çalıştırır |

Editörden oynamak için `project.godot`'ı aç ve F5. Ana sahne
`scenes/levels/test_arena.tscn`.

| Tuş | İş |
|---|---|
| `A` / `D` · `←` `→` | hareket |
| `Space` / `K` | zıpla; havada tekrar basınca çift zıplama |
| `Shift` / `L` | dash |
| `J` / `X` | saldır; peş peşe bas ya da basılı tut, 3'lü kombo |
| `C` / `U` | yan el: menzilli atış, ya da basılı tut: kalkan |
| `Q` / `H` | iksir iç |
| `E` / `↑` | tapınakta dinlen, sandık aç |
| `I` / `Tab` | envanter (tapınakta: dükkân ve yükseltme de) |

**Envanter menüsü** açıkken oyun duruyor. `↑` `↓` seç, `Enter` / `E`
kuşan-çıkar, `S` sat (yalnızca tapınakta, alış fiyatının yarısına), `Esc`
kapat. Tapınağın alanındayken `←` `→` ile **Dükkân** (satın al) ve **Tapınak**
(stat ve iksir yükselt) sekmelerine geçiliyor. Fare de çalışıyor.

Harita soldan sağa:
- **Kamp:** başlangıç tapınağı ve dükkânı, iki kukla (sağdaki zırhsız,
  soldaki platformdaki zırhlı; ölmüyorlar ama canları bitince ruh ve altın
  veriyorlar, yanma ve zehir onlarda da işliyor), iki sandık, diken.
- **1. Unutulmuş Mahzen:** Kemik Asker ve Mağara Sıçanı (zehirli), ortada
  yalnızca dinlenilen bir tapınak, sonda **Mahzen Bekçisi**.
- **2. Batık Kale:** girişte tapınak ve dükkân, Paslı Şövalye ve Batık Ruh,
  yüksekte efsanevi Fırtına Yayı'nın sandığı, sonda **Boğulmuş Kral**.
- **3. Kül Tapınağı:** girişte tapınak ve dükkân, Kül Muhafızı ve Alev Cini
  (yakıcı), yüksekte efsanevi Ejder Dişi'nin sandığı, sonda **Kül Lordu**.

Boss'lar savrulmaz; turuncu pençe çıkınca kaç (ya da kalkanı kaldır), vuruştan
sonra vur. Bölüm sonu boss'u ölünce bölüm tamamlanır; dinlenince dönmez,
oyunu yeniden açınca döner.

Çukura düşersen canının %10'unu kaybedip son sağlam zemine dönersin.

Hitbox'ları görmek için editörde **Debug → Visible Collision Shapes**.

## Kayıt

Kayıt `%APPDATA%\Godot\app_userdata\Grimcore\saves\` altında, iki JSON
dosyası. Can ve iksirler kayda yazılmıyor: tapınakta dinlenince, ölünce ve oyun
açılınca doluyorlar.

| Dosya | Ne zaman yazılır | İçinde |
|---|---|---|
| `ledger.json` | değiştiği an | ruh, altın, stat seviyeleri, envanter, kuşanılanlar, açılan sandıklar, boss'ların ilk kesilişi, bölüm |
| `checkpoint.json` | tapınakta dinlenince | son tapınak |

Sıfırdan başlamak için o klasörü sil. Testler gerçek kayda dokunmuyor,
kendi `test_saves\` klasörlerini kullanıyorlar.

## Test

```
test.cmd
```

Üç paket var, hepsi ekransız çalışıyor. Çalıştırıcı (`test.ps1`) her paket
için bir zaman aşımı tutuyor ve çıktıda "N kontrol, 0 kaldı" satırını şart
koşuyor: derlenemeyen bir test dosyası takılmak yerine "kaldı" sayılıyor.

- **`tests/smoke_test.tscn`** (59 kontrol): hareket, kombo, isabet, savrulma, vururken öne atılmamak,
  çukura düşüp canın %10'unu kaybederek son sağlam zemine dönmek; **girdi kuyruğunun** pencereden önce basılan saldırıyı
  bağlaması (kuyruk kapalıyken bağlamadığı da kontrol ediliyor), can çalma,
  en yüksek saldırı hızında üç vuruşun da isabet etmesi, hit stop'un saldırı
  hızını sıfırlamaması, dikende ölüp %30 ruh kaybetmek, iksir içmek,
  gerçek tapınakta `E` ile dinlenip can ve iksirin dolması.
- **`tests/enemy_test.tscn`** (49 kontrol): fark etme, kovalama, uyarı
  süresinin gerçekten beklenmesi, vuruşun hasarı, oyuncunun savrulması ve
  dokunulmazlığı, **vuruşun düşmanın saldırısını kesmemesi**, boss'un
  savrulmaması, ölüm ödülü, geçici düşmanın dinlenince / boss'un hiç geri
  gelmemesi, boss'un dinlenince dönmeyip açılışta dönmesi, ölümünün iksir
  doldurmaması, uçurum kenarında
  durmak; **ok, bıçak yelpazesi ve delen arbalet cıvatası**; **boss'un ilk
  ve tekrar ödülü, ganimeti** (her kesilişte sahip olunmayan bir eşya, hepsi
  alınınca düşmüyor); düşmanda **yanma ve zehir**, Alev Cini'nin bağışıklığı;
  **kalkan** (tam zamanında blok, gerçek düşmana karşı önden yarı blok,
  arkadan blok yok); oyuncuda **zırh, zehir ve zehir direnci**.
- **`tests/rpg_test.tscn`** (153 kontrol): **eşya kataloğu** (her yuvada
  seçenek, nadirlik kuralları, fiyat sırası, efsanevilerin satılmaması, her
  eşyanın elde edilebilmesi), **harita** (çukurlar ve basamaklar geçilebilir),
  yan elde kalkan ya da menzilli, zırh yuvası, eski kaydın yüklenmesi, ilk
  açılışta Demir Kılıç, **envanter menüsü** (kuşanma,
  silahın çıkarılmaması, satış kuralları, tapınak sekmeleri), **iksirler ve
  bölümler** (dinlenme, ölüm ve açılışın doldurması, boss'un doldurmaması), satış,
  menzilli yuva, menzilli silahların kılıca göre gücü, **bölge dengesi** (her düşmanın
  kendi bölgesinin hedeflerini tutması, bölgeden bölgeye büyüme, gelir),
  içerik ve denge (10 seviyelik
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
| Vuruş başına hasar, savrulma, hitbox boyu (oyuncuda öne kayma 0) | `resources/attacks/attack_1..3.tres` |
| **Hitbox ne zaman açılıp kapanıyor**, kombo penceresi | `resources/animations/player_anims.tres` → AnimationPlayer'da anahtarı kaydır |
| Statların tabanı, tavanı, yükseltme maliyeti | `data/stat_table.tres` |
| Eşyalar ve fiyatları | `data/items/*.tres`; yeni eşyayı `item_catalog.tres`'e de ekle |
| Düşmanın canı, zırhı, saldırısı, uyarı süresi, hızı, ödülü | `data/enemies/*.tres` |
| Bölgelerin denge varsayımları | `data/zones/zone_*.tres` |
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
  rpg/                stat, eşya ve menzilli silah tanımları, PlayerStats, ZoneProfile
  combat/             hitbox, hurtbox, mermi, hasar paketi, formüller, düşman verisi
  state_machine/      State, StateMachine, InputQueue (oyuncuya özel bir şey yok)
  player/             gövde ve durumlar (Hurt, Shoot, Drink dahil)
  enemies/            Enemy ve durumları, kukla
  world/              tapınak, sandık
  ui/                 HUD, envanter menüsü
  levels/
data/                 stat tablosu, eşyalar, düşmanlar, bölgeler (.tres)
resources/            vuruşlar ve animasyonlar
scenes/               player, enemies, world, levels
tests/                üç test paketi ve ortak TestKit
```

Neden böyle:
- Hareket ve savaş çekirdeği: [docs/mimari.md](docs/mimari.md)
- RPG, envanter ve kayıt: [docs/rpg-mimari.md](docs/rpg-mimari.md)
- Yükseltme tablosu, eşyalar, fiyatlar, bölgeler: [docs/denge.md](docs/denge.md)
- Düşmanlar: [docs/dusmanlar.md](docs/dusmanlar.md)

## Durum

Godot 4.7.2'de içe aktarılıyor ve çalışıyor, hata yok. Üç test paketinin
261 kontrolü geçiyor.

Henüz olmayanlar: **oda geçişleri** (üç bölge tek, uzun bir sahnede),
boss'a özel saldırı desenleri, menzilli düşmanlar, kalkan için ayrı bir
animasyon (şimdilik kolda bir dikdörtgen).
Ayrıntısı [docs/rpg-mimari.md](docs/rpg-mimari.md) ve
[docs/dusmanlar.md](docs/dusmanlar.md) sonunda.

## Veri üreticileri

Eşyalar, düşmanlar ve harita tablo halinde `tools/` altındaki Python
betiklerinde: `python tools/gen_items.py .` gibi, proje kökünü vererek
çalıştırılıyor ve `.tres` / `.tscn` dosyalarını baştan yazıyor. Üretilen
dosyaları editörde elle düzenlemek de serbest; ama betiği yeniden
çalıştırmak elle yapılanı ezer.
