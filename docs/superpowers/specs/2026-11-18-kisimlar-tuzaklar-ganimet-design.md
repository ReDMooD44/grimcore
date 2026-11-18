# Kısımlar, tuzaklar ve nadirliğe göre ganimet (1. aşama)

Tarih: 2026-11-18
Durum: onay bekliyor

## Niyet

Oyuncu oyunu uzun süre oynasın. Uzun vadeli hedef: günde bir saat
oynayan biri oyunu bir haftada bitirsin (~7 saat). Bu iki aşamada
geliyor:

- **1. aşama (bu belge):** sistemler ve mevcut üç bölgenin kısımlara
  bölünmesi. Kabaca 2–2.5 saatlik oyun.
- **2. aşama (sonra):** grafikler, karakter, düşman ve silah çizimleri
  bittikten sonra yeni bölgeler, düşman türleri ve boss'larla 7 saate
  tamamlamak. Ekonominin 7 saate göre yeniden ayarı da o aşamada.

Son oyunda üç bölge ~10 dakikada bitti ve harita "zıpla zıpla git" tek
uzun bir yol gibi hissettirdi. Bu aşamanın amacı bunu kırmak: bölgeler
**kısımlara** bölünüyor, kısımlar arası **portal ve kararan ekranla**
geçiliyor. Her kısım parkur, tuzak ve düşman yoğunluğuyla **10–15
dakika** sürüyor.

## Hedefler

1. **Boss ganimeti nadirliğe göre şansla düşer.** "Sahip olmadığın
   eşyayı garanti ver" kuralı kalkıyor. Aynı eşya yeniden düşebilir.
   Fazlası satılabilir.
2. **Bölgeler kısımlara bölünür.** Kısımlar ayrı sahneler. Kısım sonunda
   bir portal var. İçinden geçince ekran kararıyor, sonraki kısım yükleniyor
   ve ekran açılıyor. Geri dönmek de mümkün.
3. **Kısım süresi:** ortalama 10–15 dakika. 6–20 dakika arası kabul
   edilir. Kısımlar kendi içinde orantılı olmalı: boss kısmı daha kısa,
   ara kısımlar daha uzun.
4. **Yeni tuzaklar:** duvardan ateş püskürten heykel, kısmı boydan boya
   geçen oklar, zehirli su, uçurumlar. Bunlara ek olarak: düşen
   platform, sallanan bıçak, ezen tavan, hareketli platform.
5. **Daha fazla düşman ve parkur.**

## Hedef olmayanlar

- 7 saatlik içerik, yeni bölgeler, yeni düşman türleri, yeni boss'lar.
  Bunlar 2. aşamada.
- Grafik ve çizimler. Tuzaklar da şimdiki gibi düz şekil ve renkle
  çiziliyor.
- Her oyunda değişen rastgele harita. Harita sabit.
- Ekonominin 7 saate göre yeniden ayarı.

## Kaçınılacaklar (çalışsa bile başarısızlık sayılır)

- Kısımların birbirinin kopyası gibi görünmesi. Parça kütüphanesi
  çeşitli olmalı. Aynı parça bir kısımda arka arkaya iki kez gelmemeli.
- Görmeden ölmek. Her tuzağın bir uyarısı olmalı: ateşten önce parlama,
  ok atılmadan önce yanıp sönme, ezen tavandan önce titreme.
- Oyuncunun eski kaydının bozulması. Sandık, boss ve tapınak kimlikleri
  korunuyor.
- Yalnızca "zıpla zıpla git": her kısımda zıplama dışında bir şey
  isteyen engeller olmalı (zamanlama, kalkan, dash).

## Kısıtlar

- Godot 4.7.2, GDScript. Temiz durum makinesi korunuyor; durumlar
  birbirine başvurmuyor.
- Kayıt katmanları değişmiyor:
  - Defter anında yazılır.
  - Kontrol noktası yalnızca tapınakta yazılır.
  - Oturum hiç kaydedilmez.
- Kısımlar arası geçiş **kontrol noktası yazmaz**. Ölünce son tapınağa
  dönülür. O tapınak başka bir sahnedeyse o sahne yüklenir; kontrol
  noktası zaten sahne yolunu saklıyor.
- Geçici düşmanların öldüğü Oturum'da tutuluyor. Kısımlar arasında gidip
  gelmek düşmanları geri getirmez; yalnızca dinlenmek getirir. Bu,
  mevcut kuralla aynı.
- Oyuncunun hareketi değişmiyor:
  - Koşma hızı 330.
  - Zıplama hızı -520.
  - Yerçekimi 1750.
  - Çift zıplama ve dash var.
  - Geçilebilirlik testleri bu değerlerden hesaplanıyor.
- Testler ekransız çalışıyor ve `test.ps1` her paketin "N kontrol, 0
  kaldı" satırını şart koşuyor.

## Yaklaşımlar

| | Yaklaşım | Artısı | Eksisi |
|---|---|---|---|
| **A (seçildi)** | **Parça kütüphanesi**: el yapımı küçük parçalar. Bir üretici betik, her kısım için bir tablodan bu parçaları sabit sırayla birleştiriyor. | 12 kısmı (2. aşamada 30'dan fazlasını) hızlı üretir. Ayar değişikliği tek tabloda. Testler geçilebilirliği ve süreyi hesaplayabilir. | Parçalar tekrar edebilir. Çözüm: parça çeşidi ve parça başına ayarlar (genişlik, düşman sayısı, tuzak hızı). |
| B | Her kısmı elle tasarlamak | Her kısım özgün | 30'dan fazla kısım için çok yavaş. Ayar değişikliğinde hepsine dokunmak gerekiyor. |
| C | Her oyunda rastgele üretilen harita | Sonsuz çeşit | Kalıcı sandık ve boss kayıtlarına ve Grimvalor tarzına ters. Elendi. |

Kullanıcı A'yı ve iki aşamalı planı seçti.

## Tasarım

### 1. Ganimet: nadirliğe göre şans

Oranlar araştırılan oyunlardan derlendi. Tek bir evrensel tablo yok, her
oyun kendi oranını kullanıyor:

- Miden Quest sandık tablosu: %39 sıradan, %30 sıradışı, %25 nadir,
  %5 ultra nadir, %1 efsanevi.
- Dark and Darker hazine tablolarında epik ~%20, efsanevi ~%8–9.
- Grim Dawn'da bir boss'a özgü eşyanın listelenen şansı ~%25.

Bizim beş nadirliğimize uyarlanmış hali, **eşya başına, kesiliş başına**
şöyle:

| Nadirlik | Düşme şansı |
|---|---|
| Sıradan | %40 |
| Nadir | %30 |
| Özel | %20 |
| Epik | %8 |
| Efsanevi | %2 |

Kurallar:

- Oranlar bir veri kaynağında duruyor: `data/loot_table.tres`, yani
  nadirlik başına bir şans. Kod sayı taşımıyor.
- **İlk kesiliş:** boss'un özel eşyası (`first_kill_item`) garanti
  düşüyor. Bu değişmiyor.
- **Her kesilişte, ilki de dahil,** ganimet listesindeki her eşya kendi
  nadirliğinin şansıyla **ayrı ayrı** zar atıyor. Bir kesilişte hiç eşya
  düşmeyebilir, ya da birden fazla düşebilir.
- **Tekrar kesilişlerde** boss'un özel eşyası da ganimet gibi kendi
  nadirliğinin şansıyla zar atıyor: Bekçinin Kalkanı %8, efsaneviler %2.
- Sahip olunan eşya da düşebilir.
- Zarlar `GameState.rng`'den atılıyor. Testler bu rng'yi tohumlayabiliyor.
- Düşenler olay satırında listeleniyor: "Ganimet: Zincir Zırh, Demir
  Kalkan".

Bunun boss başına beklenen sonucu:

| Boss | Ganimet nadirliği | Kesiliş başına beklenen eşya |
|---|---|---|
| Mahzen Bekçisi | 3 nadir eşya | ~0.9 |
| Boğulmuş Kral | 3 özel eşya | ~0.6 |
| Kül Lordu | 3 epik eşya | ~0.24 |

Kül Lordu'nun epik ganimeti bilerek zor. Uzun oyun hedefiyle örtüşüyor.

### 2. Kısımlar ve portallar

**Yapı.** Her bölge dört kısım. Kamp ayrı bir sahne olarak kalıyor ve
merkez görevi görüyor.

```
Kamp (test_arena.tscn: tapınak + dükkân + kuklalar)
  └─ portal → 1-1

1. Unutulmuş Mahzen
  1-1  parkur + düşman
  1-2  tuzak ağırlıklı
  1-3  [tapınak: mahzen_derinlik] + düşman
  1-4  kısa yol + Mahzen Bekçisi'nin odası

2. Batık Kale
  2-1  [tapınak + dükkân: batik_kale] + düşman
  2-2  tuzak ağırlıklı
  2-3  [tapınak: batik_derinlik (yeni)] + düşman
  2-4  kısa yol + Boğulmuş Kral'ın odası

3. Kül Tapınağı
  3-1  [tapınak + dükkân: kul_tapinagi] + düşman
  3-2  tuzak ağırlıklı
  3-3  [tapınak: kul_derinlik (yeni)] + düşman
  3-4  kısa yol + Kül Lordu'nun odası
```

- Her kısım ayrı bir sahne: `scenes/levels/zones/z<n>_s<m>.tscn`.
- Kısım 4'ün sonu bir sonraki bölgenin 1. kısmına portal açıyor.
- Kül Lordu'nun kısmı oyunun sonu. Orada portal yok, ya da kampa dönen
  bir portal var. Bu kurucunun kararı.
- **Boss kısmının çıkış portalı, o bölgenin bölümü tamamlanana kadar
  kapalı:** `ledger.chapter > bölge sırası` olmalı. Kapalıyken sönük
  görünüyor ve tetiklenmiyor. Boss atlanamıyor. Kesildikten sonra, boss
  oyunun yeniden açılmasıyla geri gelse de, portal açık kalıyor.
- Bir kısmın giriş portalı, yani önceki kısma dönüş, her zaman açık.

**Portal düğümü** (`scripts/world/portal.gd`, `scenes/world/portal.tscn`):

- Bir `Area2D`.
- Ayarları:
  - `portal_id`: doğma noktası kimliği.
  - `target_scene`: hedef sahnenin yolu.
  - `target_portal`: hedef sahnedeki portalın kimliği.
- `SPAWN_GROUP` grubuna giriyor ve `spawn_id` olarak `portal_id`'yi
  veriyor. Tapınakla aynı desen.
- **Oyuncu içine yürüyünce tetikleniyor, `E` gerekmiyor.** Bunun bir
  istisnası var: oyuncu bir portaldan bu sahneye yeni geldiyse, o
  portaldan bir kez dışarı çıkana kadar o portal tetiklenmiyor. Yoksa
  geldiği yere geri fırlatılırdı.
- Görünüş:
  - Dönen, parlayan bir oval.
  - Bölgenin renginde.
  - Üstünde hedefin adı yazıyor ("Batık Kale" ya da "1-3").
- Tetiklenince:
  1. Oyuncunun kontrolü kilitleniyor. Hasar almıyor.
  2. Ekran 0.35 saniyede kararıyor.
  3. `GameState` bekleyen doğma noktasını `target_portal` yapıyor.
  4. Hedef sahne yükleniyor.
  5. Oyuncu `place_player` ile o portalın önüne yerleşiyor.
  6. Ekran 0.35 saniyede açılıyor.
- Portaldan geçmek Defter'e ya da kontrol noktasına bir şey yazmıyor.

**Karartma** (`scripts/core/scene_fader.gd`, autoload `SceneFader`):

- Bir `CanvasLayer` ve üstünde siyah bir `ColorRect`.
- `fade_to(scene_path)` önce karartıyor, sonra sahneyi değiştiriyor.
  Yeni sahne hazır olunca kendiliğinden açılıyor.
- Ölüm ve dinlenmedeki sahne yeniden yüklemesi de bundan geçiyor. Bu,
  `GameState.auto_change_scene` yolu. Böylece her sahne değişimi aynı
  görünüyor.
- Testlerde `auto_change_scene` kapalı. Fader hiçbir şey yapmıyor ya da
  süresi 0.

**Ses ve kamera:**

- Her kısmın sol ve sağ ucunda duvar var. Kamera sınırları kısmın
  genişliğine göre ayarlanıyor; kamera kısmın dışını göstermiyor.
- Ses yok; ses henüz oyunda değil.

**Eski kaydın taşınması:**

- Mevcut kontrol noktası `test_arena.tscn`'yi ve bir tapınak kimliğini
  gösteriyor olabilir: `mahzen_derinlik`, `batik_kale` ya da
  `kul_tapinagi`. Bu tapınaklar artık başka sahnelerde.
- Yükleme sırasında tapınak, kontrol noktasındaki sahnede değilse
  `data/world/shrine_index.tres` tablosuna bakılıyor. Tablo "tapınak →
  sahne" eşlemesi ve üretici betik tarafından yazılıyor. Doğru sahne
  oradan bulunup yükleniyor.
- Sandık `persist_id`'leri korunuyor: `z1/chest_ledge`, `z2/chest_floor`,
  `z2/chest_high`, `z3/chest_high`, `arena/chest_floor`, `arena/chest_high`.
  Sandıklar kendi bölgelerinin kısımlarına dağılıyor.
- Boss `spawn_id`'leri korunuyor: `arena/mahzen_bekcisi`,
  `arena/bogulmus_kral`, `arena/kul_lordu`.
- Böylece kullanıcının açtığı sandıklar ve kestiği boss'lar yeni haritada
  da açık ve kesilmiş görünüyor.

### 3. Tuzaklar

Ortak kurallar:

- Tuzaklar hasarı mevcut `Hitbox` ve `DamagePacket` yolundan veriyor.
  Zırh, dokunulmazlık kareleri, kalkan ve yanma/zehir oyuncuda olduğu gibi
  işliyor.
- `packet.source` tuzağın kendisi. Böylece kalkan önden gelen ok ve ateşi
  karşılayabiliyor. Diken ve zehirli su kaynaksız; bunlar bloklanamıyor.
- Hasar sayısı tuzakta değil, bölgede: `ZoneProfile.trap_damage`. Aynı
  tuzak 3. bölgede daha çok vuruyor.
- Her tuzağın bir **uyarısı** var.
- Tuzaklar düşmana vurmuyor. Bu kurucunun kararı; istenirse açılabilir.

| Tuzak | Davranış | Uyarı | Nasıl geçilir |
|---|---|---|---|
| **Ateş heykeli** | Duvara gömülü bir baş. Belirli aralıkla yatay bir alev dili püskürtüyor (~140 piksel). Alev açık kaldığı sürece yakıyor ve yanma bırakıyor. Faz kaydırma ayarı var; birden fazla heykel sırayla yanabiliyor. | Püskürtmeden 0.5 sn önce ağız parlıyor. | Zamanlama, dash ya da kalkan |
| **Ok tuzağı** | Kısmın bir ucundaki fırlatıcı, belli aralıkla kısmı **boydan boya** geçen bir ok atıyor. Ok duvara ya da zemine çarpınca kayboluyor. Yüksekliği sabit; zıplanarak ya da alttan geçiliyor. | Atıştan 0.6 sn önce fırlatıcı yanıp sönüyor. | Zıplama, kalkan |
| **Zehirli su** | Çukurun dibinde yeşil bir sıvı. İçindeyken hareket %50 yavaşlıyor, zıplama zayıflıyor ve her 0.5 sn zehir birikiyor. Boğulma yok; çıkılabilir. | Görünür renk, yüzeyde kabarcık. | Üstünden atlamak ya da hızla çıkmak |
| **Uçurum** | Mevcut çukur: düşünce canın %10'u gidiyor, son sağlam zemine dönülüyor. Bazı uçurumların dibinde **diken** var: düşünce ek olarak diken hasarı. | Yok; görünür bir boşluk. | Zıplama, dash |
| **Düşen platform** | Üstüne basınca 0.5 sn titreyip düşüyor, 3 sn sonra yerine geliyor. | Titreme | Hızlı geçmek |
| **Sallanan bıçak** | Tavana asılı, sarkaç gibi sallanan bir bıçak. | Sürekli görünür bir yay çiziyor. | Zamanlama |
| **Ezen tavan** | Belli aralıkla hızla inip yavaşça kalkan bir blok. Altında kalınca büyük hasar ve savrulma. | İnmeden 0.4 sn önce titriyor ve toz düşüyor. | Zamanlama, dash |
| **Hareketli platform** | Yatay ya da dikey gidip gelen bir platform. Oyuncu üstünde taşınıyor. | Yok | Parkur |

### 4. Parça kütüphanesi ve üretici

- Yeni betik `tools/gen_sections.py`. `gen_map.py`'nin bölge kısmının
  yerini alıyor; kampı hâlâ `gen_map.py` üretiyor.
- **Parça**, bir Python fonksiyonu. Aldığı bilgiler:
  - başlangıç x ve zemin yüksekliği;
  - bölge (renk, düşman türleri, tuzak hasarı);
  - parçanın kendi ayarları.
- Bir parça dört şey döndürüyor:
  - eklenecek düğümler;
  - genişliği;
  - çıkış zemin yüksekliği;
  - süre tahmini için sayılar: yürünen yol, düşman sayısı, tuzak
    sayısı, parkur zorluğu.

Başlangıç kütüphanesi (en az 14 parça):

| Parça | İçerik |
|---|---|
| `duz_yol` | düz zemin ve 2–4 düşman |
| `cukur_atlama` | bir ya da birkaç çukur, aralarında kısa zeminler |
| `basamaklar` | yükselen ya da alçalan basamaklar |
| `platform_kulesi` | üst üste platformlar, çift zıplama gerektiriyor; tepede düşman ya da sandık |
| `dusen_platformlar` | çukurun üstünde düşen platform dizisi |
| `hareketli_gecit` | hareketli platformla geçilen geniş boşluk |
| `ates_koridoru` | duvarda sırayla yanan 2–4 ateş heykeli |
| `ok_yolu` | uçtan uca ok atılan uzun bir yol, arada düşmanlar |
| `zehir_havuzu` | zehirli su dolu çukur ve üstünde platformlar |
| `bicak_salonu` | sallanan bıçaklar |
| `ezici_tunel` | alçak tavanlı tünelde ezen tavanlar |
| `dikenli_ucurum` | dibinde diken olan uçurum |
| `dusman_arenasi` | geniş düz alan ve 5–8 düşman; iki tür karışık |
| `pusu` | dar yer, iki yandan gelen düşmanlar |
| `boss_odasi` | kapalı geniş oda; boss ve giriş |
| `tapinak_alani` | güvenli düz alan, tapınak ve (varsa) dükkân |
| `portal_alani` | kısmın ucu, portal |

- **Kısım tablosu**, her kısım için sıralı bir parça listesi ve parça
  ayarları. Örnek:
  `1-2: portal_alani, ok_yolu, cukur_atlama, ates_koridoru, dusman_arenasi, dusen_platformlar, ...`
- Aynı parça arka arkaya gelmiyor. Bunu test doğruluyor.
- **Zorluk bölgeyle artıyor:** daha çok düşman, daha sık tuzak, daha dar
  zamanlama, daha geniş çukur. Çukurlar yine de en geniş zıplama sınırını
  aşmıyor.
- Üretici her kısım sahnesini ve tapınak dizinini yazıyor. Sahneler sabit;
  betik yeniden çalıştırılmadıkça değişmiyor.
- Düşmanların `spawn_id`'leri parçadan türetiliyor, örneğin
  `z1_s2/arena_3`. Her düşman benzersiz bir kimlik alıyor.

### 5. Kısım süresi: tahmin ve ölçüm

**Tahmin (testte).** Her kısmın beklenen süresi parçaların sayılarından
hesaplanıyor. Sabitler tek yerde duruyor, böylece kullanıcının oyun
ölçümüyle ayarlanabiliyor.

```
süre = yürünen yol / 330
     + düşman başına savaş süresi (bölgenin beklenen oyuncusuyla kaç kombo, kombo başına ~1.3 sn, yaklaşma ve kaçınma payı)
     + tuzak başına bekleme (aralığın yarısı)
     + parkur başına deneme payı
     + boss süresi (kombo sayısı ve kaçınma payı)
```

- Test, 1–3. kısımlar için tahminin **9–16 dakika**, boss kısmı için
  **6–12 dakika** arasında olduğunu kontrol ediyor.
- Tahmin bir ölçüm değil. Sabitlerin doğruluğu oyunda ölçülerek
  ayarlanacak.

**Ölçüm (oyunda).**

- Her kısımdan çıkarken `godot.log`'a bir satır yazılıyor:
  `[Kısım] 1-2: 11:42, ölüm 1, öldürülen 17`.
- Kullanıcı oynadıktan sonra bu satırlar okunup tahmin sabitleri
  gerçek sürelere göre düzeltilecek.
- Ölçüm, kısma girildiğinden kısımdan çıkılana kadar geçen gerçek süre.
  Menü açıkken süre durmuyor. Bu kurucunun kararı.

### 6. Ekonomi (1. aşama için geçici)

- Düşman sayısı kısım başına ~12–20'ye, bölge başına ~45–60'a çıkıyor.
  Bu bugünkü ~8'in yaklaşık 6 katı.
- **Bölge gelir hedefleri değişmiyor.** Kullanıcı altının artmasını
  istemedi.
  - Ruh 800 / 2000 / 3700.
  - Altın 600 / 1200 / 1000.
- Düşman başına ruh ve altın, yeni düşman sayısıyla aynı hedeflere
  ulaşacak şekilde **düşürülüyor**. Altın en az 1.
- Tapınak, dükkân ve ganimet değişmiyor. Eşyanın büyük kısmı yine boss
  ganimetinden ve sandıklardan geliyor.
- Gerekçe: oyun uzuyor ama statlar bütün haritada aynı hızda dolsun. İlk
  iki bölgede tavana çıkmasın. 2. aşamada ekonomi zaten yeniden
  ayarlanacak.
- Mevcut ekonomi testleri ("ruh tapınağın %70–100'ü", "altın dükkânların
  %35–60'ı") aynen geçerli kalıyor.

### 7. Testler

Yeni ve değişen kontroller:

**Ganimet:**
- İlk kesilişte özel eşya garanti düşüyor.
- Tohumlanmış rng ile 10 000 zarda her nadirliğin düşme oranı tabloya
  ±%1 yakın.
- Sahip olunan eşya da düşebiliyor.

**Portal:**
- İçine yürüyünce hedef sahne yükleniyor ve oyuncu hedef portalın önünde.
- Gelinen portal hemen geri fırlatmıyor.
- Geçiş kontrol noktası yazmıyor.
- Öldürülen geçici düşman, kısımlar arasında gidip gelince geri gelmiyor.

**Tuzaklar** (her tür için en az bir kontrol):
- Uyarı süresi gerçekten bekleniyor.
- Hasar bölgenin `trap_damage` değeri kadar.
- Ateş yakıyor.
- Kalkan önden gelen oku karşılıyor.
- Zehirli su yavaşlatıyor ve zehirliyor.
- Düşen platform düşüyor ve geri geliyor.
- Ezen tavan savuruyor.

**Haritalar:**
- Her kısım geçilebilir. Bu, mevcut çukur ve basamak hesabının hareketli
  ve düşen platformlar dahil hali.
- Her kısmın iki ucunda doğru hedefe giden portal var.
- Bütün portal hedefleri gerçek bir sahne ve portal gösteriyor.
- Kısım süresi tahmini hedef aralıkta.
- Aynı parça arka arkaya gelmiyor.
- Tapınak dizini doğru: her tapınak kimliği tek bir sahnede.
- Eski kayıttaki tapınak kimlikleri doğru sahneye yönleniyor.

**Kayıt:**
- Eski haritanın sandık ve boss kimlikleri yeni haritada var.

**Mevcut testlerin taşınması:**
- `rpg_test`'teki harita, dükkân ve eşya kaynağı yardımcıları
  (`_test_map`, `_all_shop_items`, `_item_sources`) yalnızca kamp
  sahnesini değil, kampı ve bütün kısım sahnelerini tarıyor.
- `smoke_test` ve `enemy_test` kampın düğüm adlarına dayanıyor: Floor,
  PlatformLeft, Shrine, Dummy ve diğerleri. Kamp bu adlarla kalıyor.
- Boss kısmının çıkış portalının bölüm tamamlanmadan kapalı olduğu da
  test ediliyor.

## Kurucuya bırakılanlar

- Parçaların tam geometrisi, renkleri ve tuzak süreleri. Hedeflere ve
  testlere uyduğu sürece serbest.
- Kısım tablolarının parça sırası.
- Boss odasının girişi kapanıyor mu? Varsayılan: kapanmıyor.
- Son kısmın sonunda kampa dönen portal olup olmayacağı.
- Fader'ın tam süresi (0.25–0.5 sn).

## Kararları kim verdi

**Kullanıcı:**
- Parça kütüphanesi.
- İki aşama; 7 saat 2. aşamada, grafiklerden sonra.
- Kısım süresi.
- Nadirliğe göre düşme şansı, oranlar internetten.
- Portal ya da kararan ekran.
- Ateş heykeli, ok, zehirli su, uçurum.

**Ben:**
- Bölge başına dört kısım ve tapınak yerleri.
- Ekstra tuzaklar: düşen platform, sallanan bıçak, ezen tavan, hareketli
  platform.
- Oranların tam değerleri.
- Tekrar kesilişte özel eşyanın da şansla düşmesi.
- Portalın yürüyerek tetiklenmesi.
- Kısım ölçümünün log'a yazılması.
- 1. aşamada gelir hedeflerinin aynı kalıp düşman başına ödülün düşmesi.
- Tuzakların düşmana vurmaması.
