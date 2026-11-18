# RPG, envanter ve kayıt mimarisi

Çekirdek mekaniğin üzerine kurulan ilerleme sistemi: ruh ve altın, tapınakta
stat yükseltme, eşyalar ve iki katmanlı kayıt. Bu belge kararları ve
gerekçelerini anlatıyor; ne olduğunu kod söylüyor.

## Tasarım kuralları

1. **Ölüm cezalı bir dinlenmedir.** Ruhların %30'u silinir (aşağı yuvarlanır),
   son tapınakta doğulur, can ve iksirler dolar, geçici düşmanlar yeniden
   doğar.
   **Tapınakta dinlenmek** canı ve iksirleri doldurur, kontrol noktasını yazar.
   Boss öldürmek iksir doldurmaz. Çukura düşmek canın %10'una mal olur ve
   son sağlam zemine döndürür.
2. **İki para birimi.** Ruh tapınakta stat yükseltir, altın tapınağın yanındaki tezgâhta
   eşya alır.
3. **Eşyalar değiştirici taşır.** 1 silah + 1 zırh + 2 aksesuar + 1 yan el
   (menzilli silah **ya da** kalkan). Beş nadirlik var (sıradan, nadir, özel,
   epik, efsanevi); efsaneviler satılmaz, sandıktan ve boss'tan çıkar.
   Aynı stat düz toplanır (%5 + %5 = %10), her statın bir sert tavanı var.
   Silah çıkarılamaz, yalnızca değiştirilir. Fazla eşyalar tapınakta alış
   fiyatının yarısına satılır; kuşanılmış son kopya satılmaz.
4. **Kalıcı olan anında yazılır.** Ruh, altın, envanter, açılan sandıklar
   ve bölüm değiştiği an diske gider. Ölüm de oyunu kapatmak da bunları geri
   almaz.
5. **Oyunu kapatıp açmak kabul edilmiş bir kaçış yolu.** Ceza yok; son
   tapınakta doğulur. Açılış dinlenmekle aynı sonucu verir (can, iksir,
   geçici düşmanlar), üstüne **yenilen boss'lar da geri doğar**. Ama büyük
   ödülleri ve eşyaları yalnızca ilk kesilişte; sonrası küçük bir tekrar
   ödülü; ganimet her kesilişte nadirliğe göre şansla düşüyor. İlk kesiliş Defter'e bir bayrakla yazılıyor.
6. **Saldırı hızı bütün vuruşu hızlandırır.** Daralan kombo penceresini
   kaçırmamak için 0.2 saniyelik girdi kuyruğu var.

## Üç katman

Katmanlar verinin kime ait olduğuna göre değil, **ne zaman yazıldığına** göre
ayrılıyor:

| Katman | Sınıf | Ne zaman yazılır | Dosya |
|---|---|---|---|
| Defter | `Ledger` | değiştiği an | `user://saves/ledger.json` |
| Kontrol noktası | `Checkpoint` | tapınakta dinlenince | `user://saves/checkpoint.json` |
| Oturum | `Session` | hiç | — |

| Veri | Katman |
|---|---|
| Ruh, altın | Defter |
| Stat seviyeleri | Defter |
| Envanter, kuşanılanlar | Defter |
| Açılan sandık, toplanan eşya, boss'un ilk kesilişi (`boss/…`) | Defter (`flags`) |
| Bölüm | Defter |
| Kalan iksir | Oturum — dinlenince, ölünce ve açılışta dolar |
| Bu açılışta yenilen boss'lar | GameState — yalnızca oyun yeniden açılınca silinir |
| Son tapınak ve sahnesi | Kontrol noktası |
| Anlık can | Oturum — dinlenince zaten doluyor |
| Konum | hiçbiri — son tapınaktan türetiliyor |
| Bu döngüde öldürülen geçici düşmanlar | Oturum |

Kontrol noktasının neredeyse boş olması bilinçli. Geçici düşmanların yeniden
doğması da bundan kendiliğinden çıkıyor: öldürülenler listesi hiç diske
yazılmadığı için oyunu yüklemek dinlenmekle aynı sonucu veriyor.

### Ruh ve altın neden Defter'de

İlk taslakta para birimleri tapınakta yazılıyordu, eşyalar anında. Bu iki açık
doğuruyordu:

- **Sonsuz eşya:** dükkândan eşya al (eşya anında yazılır), oyunu kapat
  (altın yazılmamıştı) → aç: altın geri gelmiş, eşya duruyor. Tekrarla.
- **Kalıcı kayıp:** boss'u kes (bayrak anında yazılır), tapınağa varmadan çök
  → boss sonsuza kadar ölü, düşürdüğü ruh sonsuza kadar kayıp.

İkisi de aynı kökten geliyordu: birbiriyle ilişkili iki değişikliğin farklı
zamanlarda yazılması. Şimdi aynı yazmaya giriyorlar, ve `rpg_test`'te ikisi de
regresyon testi.

## Sınıflar

### Tanımlar — Custom Resource, `res://`, oyun sırasında asla değişmez

| Sınıf | Dosya | Ne |
|---|---|---|
| `StatDef`, `StatTable` | `data/stat_table.tres` | taban, tavan, seviye başı artış, maliyet eğrisi |
| `ItemData`, `StatModifier` | `data/items/*.tres` | yuva, fiyat, değiştiriciler |
| `ItemCatalog` | `data/items/item_catalog.tres` | id → eşya |
| `EnemyData` | `data/enemies/*.tres` | can, zırh, ruh ve altın ödülü |
| `AttackData` | `resources/attacks/*.tres` | vuruş başına hasar, savrulma (değişmedi) |

### Çalışma zamanı

| Sınıf | Ne |
|---|---|
| `Ledger`, `Checkpoint`, `Session` | üç katmanın verisi; `to_dict` / `from_dict` |
| `PlayerStats` | nihai statları hesaplar ve önbellekte tutar |
| `DamagePacket` | tek bir isabetin hesaplanmış hali |
| `CombatMath` | zırh, kritik ve paket formülleri (statik, yan etkisiz) |
| `InputQueue` | durum makinesinin girdi kuyruğu |

### Autoload'lar

- **`SaveManager`** diske yazmanın tek sorumlusu: JSON, sürüm alanı, atomik
  yazma, yedekten okuma.
- **`GameState`** her şeyin sahibi: üç katmanı tutar, kuralları uygular,
  sinyalleri yayınlar. Player, kuklalar, sandıklar veriyi sahiplenmez, buradan
  okur ve buraya bildirir.

İkisinin de `class_name`'i yok, çünkü Autoload adıyla çakışırdı.

## Kayıt dosyası

```json
{
  "version": 1,
  "saved_at": 1794870000,
  "data": {
    "souls": 700, "gold": 350,
    "stat_levels": { "max_health": 2 },
    "inventory": { "kan_yuzugu": 1 },
    "equipped": { "weapon": "demir_kilic", "armor": "", "accessory_1": "kan_yuzugu",
                  "accessory_2": "", "ranged": "tahta_kalkan" },
    "flags": ["arena/chest_floor"]
  }
}
```

- **Neden JSON, `ResourceSaver` değil:** `.tres` kayıt dosyası betik taşıyabilir
  ve yüklenince çalıştırır. Ayrıca sınıf adı ya da betik yolu değişince kayıt
  kırılır.
- **Yan elin anahtarı hâlâ `"ranged"`:** önceden yalnızca menzilli silah
  giriyordu. Kalkan gelince ad değiştirilmedi, eski kayıtlar bozulmasın diye
  (kodda `Ledger.SLOT_OFFHAND`). Zırh yuvası olmayan eski kayıt boş zırhla
  yükleniyor.
- **İlk açılışta Demir Kılıç:** kayıt hiç yoksa `load_game` başlangıç
  kılıcını verip kuşandırıyor. `new_game` vermiyor; testler çıplak elle
  başlıyor.
- **Eşyalar id ile, yol ile değil:** `.tres` dosyasını taşımak kaydı bozmaz.
  Yayınlandıktan sonra **id'yi değiştirmek** bozar.
- **JSON tam sayıları ondalığa çeviriyor:** `from_dict` her alanı açıkça
  `int`'e çeviriyor.
- **Atomik yazma:** `.tmp`'ye yaz → eskisini `.bak` yap → `.tmp`'yi yerine
  koy. Asıl dosya bozuksa `.bak` okunuyor.
- **Daha yeni sürümün kaydı** okunmuyor ve **üzerine yazılmıyor.** Oyunun eski
  bir sürümünü açmak, yeni sürümdeki ilerlemeyi silmemeli.
- **"Anında" = kare sonunda tek yazma.** Boss ölür, eşya düşürür, altın verir:
  aynı karede üç olay, diske tek yazma. Oyun kapanırken bekleyen yazma
  kaybolmasın diye `GameState` kapanışta da yazıyor.

Biçim değiştiğinde: `SaveManager.VERSION`'ı artır, `_migrate`'e bir adım ekle.

## Formüller

**Nihai stat**

```
nihai = min(taban + seviye × seviye_başı + Σ eşya değerleri, tavan)
```

**Hasar**

```
ham     = AttackData.damage × hasar_statı × (kritikse kritik_çarpanı)
düşen   = ham × 100 / (100 + zırh × (1 − zırh_delme))      en az 1
düşen   = min(düşen, hedefin_kalan_canı)
```

Kritik zarı her hedef için ayrı atılıyor. Kritikte vuruş donması ×1.6.

**Can çalma**: `düşen × oran`. Tam sayıya yuvarlanmayan artık bir sonraki
vuruşa taşınıyor; yoksa %6 ile 18 hasar her seferinde 1.08 değil 1 verirdi.

**Ölüm cezası**: `floor(ruh × 0.30)`.

**Oyuncuya gelen vuruş**: önce zırh (aynı formül, delme yok), sonra kalkan
(önden ve kalkık ise `× (1 − blok)`, ilk anlarda 0), en son yanma ve zehir
(kalan hasar × oran × (1 − direnç)).

**Yanma ve zehir** (`StatusEffects`): `düşen × oran` kadar hasar havuza
eklenir, süre yenilenir (yanma 2 sn, zehir 5 sn), havuz 0.5 sn'lik tiklere
eşit bölünür. Zırhı yok sayar, dokunulmazlığı delip geçer, sersemletmez.

### Statlar

| Stat | Taban | Tavan | Tapınakta |
|---|---|---|---|
| Can | 100 | 400 | 10 seviye, +20 |
| Hasar | ×1.00 | ×3.00 | 10 seviye, +0.07 |
| Kritik şansı | %0 | %50 | 10 seviye, +%2 |
| Kritik çarpanı | ×1.75 | ×3.00 | — |
| Can çalma | %0 | %25 | — |
| Zırh delme | %0 | %60 | — |
| Saldırı hızı | +%0 | +%50 | — |
| Zırh | 0 | 200 | — |
| Yakma, Zehirleme | %0 | %100 | — |
| Yanma ve zehir direnci | %0 | %75 | — |
| Ruh kazancı | %0 | %50 | — |

Tapınak tabloları, fiyatlar ve eşyalar: [denge.md](denge.md). Yükseltme
sınırı (`StatDef.level_costs`) ile statın tavanı ayrı: tapınak hiçbir statı
tavana taşımıyor, aradaki boşluk eşyaların.

**Saldırı hızının tavanı bir sınır değil, bir garanti.** Hızlandıkça hitbox
penceresi gerçek zamanda daralıyor; hitbox'ın çakışma taraması açıldıktan bir
fizik karesi sonra başlıyor. %50'de en kısa pencere ~3 kare açık kalıyor ve
duman testi bu hızda üç vuruşun üçünün de isabet ettiğini doğruluyor. Tavanı
yükseltirsen önce o testi çalıştır.

## Durum makinesi ve girdi kuyruğu

Durumlar tuşları artık doğrudan `Input`'tan değil, makinenin
`input_queue`'sundan okuyor (`wants_jump()`, `wants_attack()`, `wants_dash()`).
`Player` klavyeyi okuyup kuyruğa itiyor. Bir düşman yapay zekâsı aynı kuyruğa
"sanal tuş" iterek aynı durumları sürebilir.

- **Saldırı 0.2 s**, zıplama 0.12 s, dash 0.10 s hatırlanıyor.
- **Önce hak, sonra harcama:** `has_ground_jump() and wants_jump()`. Hakkın
  yokken basılan tuş harcanmıyor, kuyrukta bekliyor.
- **Hit stop kuyruğun saatini durduruyor.** Durdurmasaydı 0.2 saniyenin 0.09'u
  en ağır vuruşun donmasına giderdi.
- **Basılı tutma ayrı izleniyor** (`is_held`): kombo tekrarı ve değişken zıplama
  yüksekliği bunu kullanıyor.

Saldırı hızı `AnimationPlayer.speed_scale` ile uygulanıyor. Hit stop hızı
eskiden 1.0'a geri koyuyordu, yani her isabet saldırı hızını sıfırlardı. Şimdi
`Player._anim_speed`'e dönüyor. Duman testinde bunu yakalayan bir kontrol var;
hatayı geri koyunca test düşüyor.

## Bilinen eksikler

- **Sandıktan çıkan eşya hâlâ kendiliğinden kuşanılıyor** (uygun yuva
  boşsa, `Chest.equip_on_pickup`). Envanter menüsü geldiği için kapatılabilir.
- **Oda geçişi yok.** Kontrol noktası sahne yolunu saklıyor; birden fazla oda
  olunca giriş noktaları ve bir sahne yöneticisi gerekecek. Tapınaklar
  çoğalınca sahne yolu yerine bir tapınak kataloğuna geçilmeli.
- **Tek kayıt yuvası.** `SaveManager.use_directory` birden fazla yuvaya hazır.
