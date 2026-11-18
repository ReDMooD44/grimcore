# Denge: tapınak yükseltmeleri ve dükkân

Bu belge sayıların nereden geldiğini anlatıyor. Sayıların kendisi
`data/stat_table.tres` ve `data/items/*.tres` içinde; değiştirmek serbest.
`rpg_test`'in "İçerik ve denge" bölümü, bir değişikliğin aşağıdaki tasarımı
sessizce bozup bozmadığını söylüyor.

## İlke

**Her seviye eşit güç verir, katlanarak artan fiyattır.** Can her seviyede
+20, hasar her seviyede +0.07. Fiyat her seviyede yaklaşık 1.4 katına çıkıyor.
Sonuç: ilk seviyeler bir iki düşman grubuyla alınıyor, son seviyeler bir
bölgenin bütün ruhunu istiyor. Güç artışı hiç düşmediği için oyuncu son
seviyede "boşa harcadım" hissine girmiyor; yalnızca daha uzun biriktiriyor.

10. seviyede iki stat da tavanın epey altında kalıyor (Can 300/400, Hasar
×1.70/×3.00). Aradaki boşluk eşyalar için: tapınak oyuncuyu tavana
taşıyamıyor, oraya giden yol eşyadan geçiyor.

## Tapınak (ruh)

| Seviye | Can | Fiyat | Toplam | Hasar | Fiyat | Toplam |
|---|---|---|---|---|---|---|
| — | 100 | | | ×1.00 | | |
| 1 | 120 | 30 | 30 | ×1.07 | 40 | 40 |
| 2 | 140 | 45 | 75 | ×1.14 | 60 | 100 |
| 3 | 160 | 65 | 140 | ×1.21 | 85 | 185 |
| 4 | 180 | 90 | 230 | ×1.28 | 120 | 305 |
| 5 | 200 | 125 | 355 | ×1.35 | 170 | 475 |
| 6 | 220 | 175 | 530 | ×1.42 | 240 | 715 |
| 7 | 240 | 245 | 775 | ×1.49 | 335 | 1050 |
| 8 | 260 | 340 | 1115 | ×1.56 | 470 | 1520 |
| 9 | 280 | 475 | 1590 | ×1.63 | 660 | 2180 |
| 10 | 300 | 660 | 2250 | ×1.70 | 920 | 3100 |

Hasar, candan biraz pahalı. Saldırı gücü her şeyi hızlandırıyor (daha az
vuruş, daha az alınan hasar), can ise yalnızca hata payı veriyor.

İkisini birden sonuna kadar çıkarmak **5350 ruh**.

## Eşyalar

32 eşya, beş yuvada: **silah**, **zırh**, iki **aksesuar** ve **yan el**
(menzilli silah *ya da* kalkan). Kaynağı `data/items/*.tres`; hepsi
`tools/gen_items.py` tablosundan üretildi, ama elle düzenlemek serbest.

### Nadirlik

| | Renk | Özellik | Ortalama fiyat | Nereden |
|---|---|---|---|---|
| Sıradan | gri | 1 | ~180 | kamp dükkânı, sandıklar |
| Nadir | yeşil | 1–2 | ~390 | kamp ve Batık Kale dükkânı, 1. boss ganimeti |
| Özel | mavi | 2–3 | ~550 | Batık Kale dükkânı, 2. boss ganimeti |
| Epik | mor | 2–3 | ~880 | Kül Tapınağı dükkânı, 1. boss, 3. boss ganimeti |
| Efsanevi | turuncu | 3+ | ~1600 | **satılmaz**: sandık ve boss |

"Özellik" eşyanın taşıdığı satır sayısı: her değiştirici, atış ya da blok
ayarı, mermideki yanma ya da zehir. Nadirlik gücü kendisi belirlemiyor, bir
etiket; ama `rpg_test` özellik sayısının ve ortalama fiyatın nadirlikle
birlikte arttığını, efsanevilerin dükkânda satılmadığını ve her eşyanın
oyunda bir yerden elde edilebildiğini kontrol ediyor.

### Pasifler: yanma, zehir, dirençler, zırh

| Stat | Ne yapar |
|---|---|
| Yakma | vuruşun düşen hasarının bu oranı kadar ek hasar, **2 sn**'de yanarak |
| Zehirleme | aynısı, **5 sn**'de, daha yavaş |
| Yanma / Zehir direnci | oyuncuya gelen yanma / zehri bu oranda azaltır (tavan %75) |
| Zırh | gelen vuruş × 100 / (100 + zırh); düşmanlarınkiyle aynı formül |
| Ruh kazancı | düşmanlardan gelen ruh bu oranda artar (tavan %50) |

- Yanma ve zehir **zırhı yok sayar**: vuruş zırhtan sonra düşen hasar
  üzerinden hesaplanıyor, ama tikleri yeniden zırha girmiyor.
- Üst üste biner: her yeni vuruş hasarı havuza ekler ve süreyi yeniler.
  Sürekli vuran oyuncu yanmayı canlı tutar.
- Tikler oyuncunun dokunulmazlığını delip geçer ama sersemletmez.
- **Düşmanların da dirençleri var:** Kül Tapınağı'nın yaratıkları ateşe
  (Alev Cini bağışık), Batık Ruh zehre bağışık. Kor Kılıcı'yla 3. bölgeye
  girmek bir hata; Zehirli Hançer'le Batık Ruh'a gitmek de.

### Silahlar

| Eşya | Nadirlik | Etki | Fiyat | Nereden |
|---|---|---|---|---|
| Demir Kılıç | sıradan | hasar +0.25 | 120 | ilk açılışta elde |
| Gümüş Pala | nadir | hasar +0.30, saldırı hızı +%10 | 450 | kamp |
| Zehirli Hançer | özel | saldırı hızı +%15, zehirleme %30 | 580 | Boğulmuş Kral ganimeti |
| Kor Kılıcı | özel | hasar +0.20, yakma %25 | 620 | Batık Kale |
| Kemikkıran | epik | hasar +0.75, zırh delme +%25, saldırı hızı −%10 | 950 | Kül Tapınağı |
| Ejder Dişi | efsanevi | hasar +0.50, kritik +%8, yakma %30 | — | 3. bölgede yüksek sandık |

Güç ölçüsü (1 + hasar) × (1 + saldırı hızı) × (1 + yakma + zehir) ile Kor
Kılıcı ve Zehirli Hançer, Gümüş Pala'yla Kemikkıran arasında kalıyor; ama
dirençli düşmanlarda Pala'nın gerisine düşüyorlar. Kemikkıran zırhta hâlâ en
iyisi.

### Zırhlar

| Eşya | Nadirlik | Etki | Fiyat | Nereden |
|---|---|---|---|---|
| Deri Yelek | sıradan | zırh 15 | 180 | kamp |
| Zincir Zırh | nadir | zırh 30, can +20 | 420 | Mahzen Bekçisi ganimeti |
| Bataklık Pelerini | özel | zırh 15, zehir direnci %40 | 520 | Boğulmuş Kral ganimeti |
| Kor Zırhı | epik | zırh 40, can +30, yanma direnci %40 | 900 | Kül Lordu ganimeti |
| Kül Lordu'nun Zırhı | efsanevi | zırh 60, can +60, yanma %50, zehir %30 | — | Kül Lordu |

15 zırh hasarın ~%13'ünü, 40 zırh ~%29'unu, 60 zırh %37.5'ini kesiyor.

### Aksesuarlar

| Eşya | Nadirlik | Etki | Fiyat | Nereden |
|---|---|---|---|---|
| Kan Yüzüğü | sıradan | can çalma +%6 | 150 | kampta sandık |
| Delici Tılsım | sıradan | zırh delme +%30 | 180 | 2. bölgede sandık |
| Çevik Bilezik | sıradan | saldırı hızı +%25 | 200 | kampta sandık |
| Panzehir Muskası | sıradan | zehir direnci %35 | 150 | 1. bölgede sandık |
| Vampir Yüzüğü | nadir | can çalma +%8 | 340 | kamp, Batık Kale |
| Rüzgar Yüzüğü | nadir | saldırı hızı +%20 | 420 | kamp, Kül Tapınağı |
| Kor Yüzüğü | nadir | yakma %15 | 360 | kamp |
| Ateş Taşı Kolye | nadir | yanma direnci %35, zırh 10 | 300 | Mahzen Bekçisi ganimeti |
| Keskinlik Tılsımı | özel | kritik +%12, kritik çarpanı +0.5 | 400 | kamp, Kül Tapınağı |
| Ruh Feneri | epik | ruh kazancı +%25, can +20 | 800 | Kül Lordu ganimeti |
| Boğulmuş Taç | efsanevi | can +40, can çalma +%6, zehir direnci %35 | — | Boğulmuş Kral |

Hiçbiri, iki tane takılsa bile, kendi tavanını aşmıyor (testte).

### Yan el: menzilli silah ya da kalkan

Yan el tek bir yuva ve tek bir tuş (C / U). İçinde menzilli silah varsa tuş
ateş eder; kalkan varsa **basılı tutulduğu sürece kalkan kalkar**. İkisi
birden olmaz: uzaktan dürtmek mi, karşılayıp vurmak mı, seçmek gerekiyor.

| Kalkan | Nadirlik | Önden blok | Tam blok penceresi | Kalkıkken hız | Ek | Fiyat |
|---|---|---|---|---|---|---|
| Tahta Kalkan | sıradan | %50 | 0.10 sn | %40 | | 160 |
| Demir Kalkan | nadir | %70 | 0.12 sn | %35 | zırh 10 | 380, Mahzen Bekçisi ganimeti |
| Kule Kalkanı | özel | %90 | 0.10 sn | %20 | zırh 20 | 640 |
| Bekçinin Kalkanı | epik | %80 | **0.20 sn** | %40 | zırh 15, can +20 | Mahzen Bekçisi |

- Blok **yalnızca önden** gelen vuruşu karşılar; kalkan kalkıkken yön
  dönülmez. Arkadan gelen vuruş tam işler ve sersemletir.
- **Tam zamanında blok:** kalkanı kaldırdıktan sonraki ilk anlarda gelen
  vuruş tamamen karşılanır. Kalkanı önceden kaldırıp beklemek yerine
  uyarıyı (turuncu pençe) okuyup tam zamanında kaldırmayı ödüllendiriyor.
- Bloklanan vuruş sersemletmez, yalnızca biraz geri iter. Yanma ve zehir de
  aynı oranda azalır.
- Saldırı, dash ve zıplama kalkanı indirip hemen başlar.

### Eski beş dükkân eşyası

İlk dükkânın denge kararları hâlâ geçerli; aşağıdaki iki bölüm onları
anlatıyor.

### Aksesuarlar: fiyat, anında verdikleri hasar artışını izliyor

- **Rüzgar** ortalama hasarı hemen %20 artırıyor, en pahalısı o. Bedeli elde:
  kombo penceresi de %20 daralıyor.
- **Keskinlik** tek başına %15 veriyor (%12 × 1.25 fazladan çarpan). Değeri,
  tapınakta kritik şansı yükseldikçe artıyor; tapınağın kritik tavanı (%20)
  tam da iki tılsıma yer bırakacak kadar.
- **Vampir** hasar vermiyor, ayakta tutuyor. En ucuzu.

### Kılıçlar: bir yükseltme, bir yan seçim

Güç ölçüsü: (1 + hasar) × (1 + saldırı hızı) × zırh çarpanı. Zırhlı kukla 80
zırhlı.

| | Zırhsız, hasar 0. seviye | Zırhlı, 0. seviye | Zırhsız, hasar 10. seviye |
|---|---|---|---|
| Demir Kılıç (başlangıç) | 1.25 | 0.69 | 1.95 |
| Gümüş Pala | 1.43 | 0.79 | **2.20** |
| Kemikkıran | **1.58** | **0.98** | **2.21** |

- **Gümüş Pala** ilk alışveriş: başlangıç kılıcından %14 güçlü, fiyatı
  bölge sonu altınına denk.
- **Kemikkıran** iki kat pahalı. Zırhsız düşmanda %10, zırhlıda %24 önde. Ama
  yavaş, ve hasar statı arttıkça Pala'nın hız avantajı onu yakalıyor: hasar
  10. seviyedeyken zırhsız düşmanda ikisi eşit. Yani geç oyunda Kemikkıran
  zırh için, Pala hız ve kombo akışı için seçiliyor.
- Gümüş Pala + iki Rüzgar Yüzüğü saldırı hızını tam tavana (%50) getiriyor.
  Tavanın ulaşılabilir ama yalnızca bilinçli bir yapıyla ulaşılabilir olması
  bilinçli.

## İksirler

İksirler **tapınakta dinlenince doluyor**. Ölüm cezalı bir dinlenme olduğu
için ölünce de, oyun açılışı dinlenmekle aynı sonucu verdiği için açılışta da
doluyor. **Boss öldürmek iksir doldurmuyor**; yalnızca bölümü ilerletiyor.
Kalan sayı kayda yazılmıyor, oturumda tutuluyor: iki tapınak arasında idareli
kullanılması gereken bir kaynak.

| Seviye | İksir sayısı | Fiyat | | İksir gücü | Fiyat |
|---|---|---|---|---|---|
| — | 2 | | | %35 | |
| 1 | 3 | 100 | | %40 | 80 |
| 2 | 4 | 160 | | %45 | 120 |
| 3 | 5 | 250 | | %50 | 180 |
| 4 | | | | %55 | 270 |

- İçmek canı **anında** iyileştiriyor ama 0.5 sn savunmasız bırakıyor:
  saldıramaz, atılamaz, zıplayamazsın. Düşmanın dibinde içmek bir risk.
- Can doluyken iksir içilmiyor; şişe boşa gitmesin.
- İksir sayısı yükseltilince **yeni şişe dolu geliyor** (yükseltme zaten
  tapınakta yapılıyor).
- İksir gücü maksimum canın yüzdesi: can yükseldikçe iksir de büyüyor.

## Menzilli silahlar

Yan el yuvası, ayrı bir tuş (C / U); aynı yuvaya kalkan da girebiliyor. Kılıç her zaman elde; menzilli silah
yanına ekleniyor. Mermi yok, sınırı bekleme süresi. Hasar kılıçla aynı yoldan
hesaplanıyor: tapınaktaki hasar, kritik, zırh delme ve can çalma mermilere de
işliyor.

| Eşya | Nadirlik | Atış | Bekleme | Menzil | Artısı | Kombonun | Fiyat |
|---|---|---|---|---|---|---|---|
| Av Yayı | sıradan | 14 | 0.55 sn | 560 | en hızlı | %30 | 300 |
| Fırlatma Bıçakları | nadir | 3 × 8 | 0.70 sn | 300 | yelpaze, yakında hepsi saplanır | %40 | 420 |
| Zehirli Yay | özel | 11 + %40 zehir | 0.55 sn | 540 | zehir | %32 | 480 |
| Ağır Arbalet | özel | 32 | 1.10 sn | 720 | ilk düşmanı delip arkadakini vurur, zırh delme +%15 | %34 | 620, Boğulmuş Kral ganimeti |
| Ateş Bombası | epik | 24 + %50 yanma | 1.00 sn | 380 | yanma | %42 | 750, Kül Lordu ganimeti |
| Fırtına Yayı | efsanevi | 3 × 7 | 0.60 sn | 600 | üç delen ok, kritik +%6, can çalma +%4 | %41 | 2. bölgede sandık |

**Bilerek kılıçtan zayıf:** saniyedeki hasarları, yanma ve zehir dahil, 3'lü
kombonun %30–42'si. Uzaktan güvenli bir dürtme; yaklaşan düşmanı eritmek,
kaçan boss'u kovalamadan vurmak için. Asıl işi kombo yapıyor. `rpg_test` bunu
%20–45 bandında tutuyor.

## Bölgeler ve düşmanlar

Düşmanlar oyuncunun **en üst** gücüne göre değil, o bölgeye gelirken
**beklenen** gücüne göre büyüyor. Birebir büyüselerdi bir "koşu bandı" olurdu:
6 seviye hasar alırsın, her şey yine aynı sürede ölür, yükseltme hiçbir şey
hissettirmez. Hedef his: bölgeye zorlanarak girersin, bölge biterken onu
ezersin, sonraki bölge çıtayı yeniden kaldırır.

Varsayımlar `data/zones/zone_*.tres` içinde (`ZoneProfile`). Oyun o dosyaları
okumuyor; `rpg_test` her düşman türünü kendi bölgesinin hedeflerine karşı
ölçüyor.

### Hedefler

- Sıradan düşman bölgeye girerken **1–4 komboda** ölür, bölge sonunda daha
  çabuk.
- Oyuncu bölgeye girerken sıradan düşmanın **6–12 darbesiyle** ölür (yanma
  ve zehir dahil).
- Boss, bölge sonundaki güçle **8–20 kombo** sürer ve oyuncuyu **5–10 darbede**
  yener.
- Sıradan düşmanlar en az **0.3 sn** uyarı verir. Saldırmıyorken vurulunca
  geri savrulurlar; boss'lar hiç savrulmaz ve ölünce bölümü bitirir.
- Boss'lar dinlenince ve ölünce geri gelmez, **oyun yeniden açılınca gelir**.
  Büyük ödül yalnızca ilk kesilişte; sonrakiler küçük (aşağıda).
- Her bölgenin en zayıf düşmanı, öncekinin en güçlüsünden güçlü ve değerli.

### Beklenen oyuncu

| | Girişte hasar | Girişte can | Sonunda hasar | Sonunda can |
|---|---|---|---|---|
| 1. Unutulmuş Mahzen | ×1.25 (Demir Kılıç) | 100 | ×1.65 (Hasar 5 + Pala) | 200 |
| 2. Batık Kale | ×1.65 | 200 | ×2.31, %25 delme (Hasar 8 + Kemikkıran) | 260 |
| 3. Kül Tapınağı | ×2.31, %25 delme | 260 | ×2.45 (Hasar 10) | 300 |

### Düşmanlar

| | Can | Zırh | Vuruş | Uyarı | Ruh | Altın | Girişte kombo | Oyuncu ölür |
|---|---|---|---|---|---|---|---|---|
| Kemik Asker | 200 | 0 | 14 | 0.55 sn | 2 | 1 | 2.0 → 1.5 | 7 darbe |
| Mağara Sıçanı | 130 | 0 | 10 + %50 zehir | 0.35 sn | 1 | 0 | 1.3 → 1.0 | 7 darbe |
| **Mahzen Bekçisi** | 1500 | 10 | 24 | 0.80 sn | 400 | 250 | 12.5 (sonda) | 8 darbe |
| Paslı Şövalye | 300 | 60 | 30 | 0.70 sn | 4 | 2 | 3.6 → 2.4 | 7 darbe |
| Batık Ruh | 240 | 0 | 24 + %30 zehir | 0.40 sn | 3 | 1 | 1.8 → 1.3 | 6 darbe |
| **Boğulmuş Kral** | 2600 | 40 | 45 | 0.75 sn | 1000 | 500 | 18.3 (sonda) | 6 darbe |
| Kül Muhafızı | 450 | 80 | 42 | 0.75 sn | 9 | 2 | 3.9 → 3.7 | 6 darbe |
| Alev Cini | 400 | 20 | 31 + %35 yanma | 0.38 sn | 7 | 2 | 2.5 → 2.3 | 6 darbe |
| **Kül Lordu** | 2800 | 50 | 46 + %25 yanma | 0.70 sn | 1500 | 300 | 19.6 (sonda) | 5 darbe |
| Kemik Okçu (menzilli) | 120 | 0 | 9 (ok) | 0.65 sn | 2 | 1 | 1.2 | 11 isabet |
| Zıpkıncı (menzilli) | 230 | 20 | 18 (zıpkın) | 0.80 sn | 4 | 2 | 2.1 | 11 isabet |
| Kül Büyücüsü (menzilli) | 330 | 10 | 20 + %40 yanma | 0.70 sn | 8 | 2 | 1.9 | 13 isabet |

"Oyuncu ölür" yanma ve zehri de sayıyor. Boss'ların ruh ve altını **ilk
kesilişin** ödülü; tekrar ödülü aşağıda.

Sıradan düşmanların ruhu ve altını küçük, çünkü sayıları çok: bölge başına
~120 (kısımlar). `tools/gen_enemies.py` düşman başına ödülü, bölgenin gelir
hedefi değişmeyecek şekilde düşman sayısından hesaplıyor.

Her bölgede bir ağır, bir hızlı tür var. Ağır olan zırhlı, yavaş vuruyor ve
uzun uyarı veriyor; hızlı olan zırhsız, kısa uyarıyla vuruyor.

Tasarımın geri kalanıyla örtüşen iki şey:
- **Zırh 2. bölgede başlıyor.** Kemikkıran ve Delici Tılsım tam orada anlam
  kazanıyor. 1. bölgede zırh delme neredeyse işe yaramıyor; bu bilinçli.
- **Düşmanın vuruşu, oyuncunun canından hızlı büyüyor** (14 → 46 + yanma, can 100 →
  300). 3. bölgede Vampir Yüzüğü bir lüks değil, hayatta kalma aracı.

3\. bölgede düşmanlar bölge sonunda yalnızca biraz daha çabuk ölüyor (3.9 →
3.7), çünkü son bölgeden sonra yükseltecek pek bir şey kalmıyor. Son bölge
bilinçli olarak sonuna kadar zor.

### Boss ödülü: ilk kesiliş ve sonrası

Boss'lar oyun yeniden açılınca geri doğuyor. İlk kesiliş büyük ödülü ve bir
eşyayı veriyor, ve bu Defter'e yazılıyor (`boss/<spawn_id>` bayrağı). Sonraki
kesilişler yalnızca **küçük bir tekrar ödülü** veriyor: bölgenin sıradan
düşmanlarının ortalama ruhunun **3**, altınının **5** katı.

Altın yerine **eşya**: her boss'un üç eşyalık bir **ganimeti** var. Her
kesilişte, ilki de dahil, ganimetteki **her eşya kendi nadirliğinin şansıyla
ayrı zar atıyor**; bir kesilişte hiç eşya düşmeyebilir ya da birkaçı birden
düşebilir. Sahip olunan eşya da düşebilir; fazlası satılır. İlk kesilişte
boss'un özel eşyası garanti; tekrar kesilişlerde o da nadirliğinin şansıyla
zar atıyor. Ganimetteki eşyalar dükkânda satılmıyor.

| Nadirlik | Düşme şansı (eşya başına, kesiliş başına) |
|---|---|
| Sıradan | %40 |
| Nadir | %30 |
| Özel | %20 |
| Epik | %8 |
| Efsanevi | %2 |

Oranlar araştırılan oyunların tablolarından derlendi; evrensel bir tablo
yok, her oyun kendi oranını kullanıyor. Örnek alınanlar: Miden Quest'in
sandık tablosu (%39 sıradan, %30 sıradışı, %25 nadir, %5 ultra nadir, %1
efsanevi), Dark and Darker'ın hazine tabloları (epik ~%20, efsanevi ~%8–9)
ve Grim Dawn'da boss'a özgü bir eşyanın ~%25 şansı. Değerler
`data/loot_table.tres`'te.

Kesiliş başına beklenen ganimet: Mahzen Bekçisi (üç nadir) ~0.9 eşya,
Boğulmuş Kral (üç özel) ~0.6, Kül Lordu (üç epik) ~0.24. Kül Lordu'nun
ganimeti bilerek zor.

| Boss | İlk kesiliş | İlk eşya | Ganimet | Tekrar |
|---|---|---|---|---|
| Mahzen Bekçisi | 400 ruh, 250 altın | Bekçinin Kalkanı (epik) | Zincir Zırh, Ateş Taşı Kolye, Demir Kalkan | 10 ruh, 5 altın |
| Boğulmuş Kral | 1000 ruh, 500 altın | Boğulmuş Taç (efsanevi) | Zehirli Hançer, Bataklık Pelerini, Ağır Arbalet | 26 ruh, 18 altın |
| Kül Lordu | 1500 ruh, 300 altın | Kül Lordu'nun Zırhı (efsanevi) | Kor Zırhı, Ruh Feneri, Ateş Bombası | 56 ruh, 25 altın |

Ganimet her boss'un bölgesine uyuyor: Bekçi'den 2. bölgenin zırhı ve kalkanı,
zehirli Kral'dan zehir eşyaları, Kül Lordu'ndan ateş eşyaları. Kapat-aç-kes
döngüsü bir altın kaynağı değil, ama ganimeti toplamak için bir sebep.

### Gelir

| | Ruh hedefi | Altın hedefi | Nereden |
|---|---|---|---|
| 1. bölge | 800 | 600 | 123 düşman + boss + 200 altınlık sandık |
| 2. bölge | 2000 | 1200 | 119 düşman + boss + 300 altınlık sandık |
| 3. bölge | 3700 | 1000 | 118 düşman + boss + 200 altınlık sandık |
| **Toplam** | **6500** | **2800** | |

Toplam ruh, tapınağın tamamının (8040, iksir yükseltmeleri dahil) %81'i.
Eşya çeşidi üç katına çıktı ama altın artmadı (2800). Onun yerine dokuz
eşya (~5300 altınlık) dükkândan çıkıp boss ganimetine geçti. Dükkânların
toplamı ~5700; bir oyunda **%49**'u alınabiliyor. Her şey alınmıyor, bir yapı
seçiliyor (kor mu zehir mi, kalkan mı yay mı). Sandık ve boss eşyalarını,
fazlaları yarı fiyatına satmak açığı biraz kapatıyor. `rpg_test` ruh oranını %70–100, altın oranını %35–60
arasında tutuyor.

**Kamptaki kuklalar bu ekonominin dışında.** Ölmüyorlar ve her kırılışta
25–45 ruh, 10–20 altın veriyorlar; sınırsız bir test çiftliği. Yanma ve zehir
onlarda da işliyor: eşyayı denemek için.

## Harita

Kamp ayrı bir sahne ve merkez; sağ ucundaki portal 1-1'e açılıyor. Her bölge
dört kısım, her kısım ayrı bir sahne (`scenes/levels/zones/`), kısımlar
portalla bağlı. Geçerken ekran kararıyor; geçiş hiçbir şey kaydetmiyor.

| Kısım | Süre (tahmin) | Sıradan düşman (menzilli / devriye) | Tuzak | Parkur | Genişlik | Tapınak |
|---|---|---|---|---|---|---|
| 1-1 | 10.4 dk | 79 (21 / 37) | 73 | 72 | 62 800 px | Mahzen Eşiği; Panzehir Muskası (yüksekte) |
| 1-2 | 10.1 dk | 76 (24 / 29) | 89 | 71 | 63 600 px | Mahzen Dehlizi; tuzak ağırlıklı |
| 1-3 | 10.1 dk | 84 (21 / 34) | 77 | 68 | 62 300 px | Mahzen Derinliği |
| 1-4 | 7.1 dk | 54 (15 / 22) | 48 | 49 | 44 500 px | Bekçi Önü; **Mahzen Bekçisi** |
| 2-1 | 10.2 dk | 75 (17 / 24) | 48 | 52 | 48 200 px | Batık Kale (dükkân) |
| 2-2 | 10.1 dk | 70 (19 / 32) | 85 | 59 | 57 100 px | Batık Avlu; Delici Tılsım, **Fırtına Yayı**; tuzak ağırlıklı |
| 2-3 | 10.4 dk | 80 (19 / 45) | 69 | 60 | 58 800 px | Batık Derinliği |
| 2-4 | 7.8 dk | 59 (12 / 30) | 44 | 44 | 42 500 px | Kral Önü; **Boğulmuş Kral** |
| 3-1 | 10.4 dk | 72 (18 / 27) | 54 | 52 | 48 200 px | Kül Tapınağı (dükkân) |
| 3-2 | 10.3 dk | 74 (19 / 29) | 68 | 47 | 47 300 px | Kül Koridoru; tuzak ağırlıklı |
| 3-3 | 10.3 dk | 75 (15 / 43) | 48 | 50 | 46 300 px | Kül Derinliği; **Ejder Dişi** |
| 3-4 | 7.3 dk | 47 (11 / 24) | 36 | 37 | 32 600 px | Lord Önü; **Kül Lordu** |

Toplam ~2 saat (düzeltilmiş tahmin). Her kısmın başında bir dinlenme yeri
var. Kısımlar bir **parça kütüphanesinden** (`tools/gen_sections.py`)
üretiliyor: düz yol, çukur, dikenli uçurum, basamaklar, platform kulesi,
düşen platformlar, hareketli geçit, ateş koridoru, ok yolu, zehir havuzu,
bıçak salonu, ezici tünel, düşman arenası, pusu, **tırmanış**, **okçu
kulesi**, **devriye koridoru**, **dikenli köprü**, **karma salon**, tapınak
alanı, boss odası, portal alanı.

**Tekrar etmiyor:** her kısmın kendi tohumlu rastgele üreteci var (aynı
tohum aynı harita). Parçalar sayılarını (çukur genişliği, heykel ve bıçak
sayısı, faz kayması, düşman sayısı) bu üreteçten seçiyor; havuz tur tur
karışıyor ve 6 parçalık bir pencerede aynı parça iki kez gelmiyor. Üretici
parça eklemeyi süre tahmini hedefe (ara kısım 10, boss kısmı 7 dakika)
ulaşana kadar sürdürüyor. Bölge ilerledikçe düşman kalabalığı ×1 / ×1.2 /
×1.4, tuzak temposu ×1 / ×0.9 / ×0.8.

**Süre tahmini** (`rpg_test` ve üretici aynı formülü kullanıyor):

```
( yürüme (genişlik / 330)
+ her düşman: kombo sayısı × 1.3 sn × 2 (kaçınma) + 4 sn (yaklaşma)
             menzilliyse + 3 sn
+ her tuzak: ortalama bekleme
+ her parkur: 6 sn
+ boss: kombo sayısı × 1.3 sn × 3 ) × 0.45
```

**0.45 ölçüm katsayısı:** 1-1'in tam geçişi (36 düşmanın 35'i öldürülerek)
4:46 sürdü, formül 10.5 dakika diyordu. Her yeni ölçümle güncelleniyor.

Kombo sayısı, bölgenin beklenen oyuncusuyla (kısım sırasına göre bölgenin
girişi ile çıkışı arası) hesaplanıyor. Her kısımdan çıkarken `godot.log`'a
yazılan `[Kısım]` satırları gerçek süreyi veriyor (pause'da saat durur).

**Ekonomi:** düşman sayısı ~2.3 katına çıktı ama bölge gelir hedefleri
aynı. Düşman başına ruh 1–9, altın 0–2; bir türün altını 0 olabilir.
`gen_enemies.py` her bölge için gelir hedefine en yakın tam sayı çiftini
seçiyor. Ruhta her bölgenin en ucuz türü öncekinin en değerlisinden değerli;
altında bölge ortalaması bölgeden bölgeye artıyor (düşman başına bir altının
altında en ucuz–en pahalı kuralı tutamıyor).

- Zemin parçaları arasında çukurlar var. Düşen oyuncu **canının %10'unu**
  kaybedip son sağlam zemine döner; can biterse ölür.
- Her çukur tek zıplamayla (≤186 piksel), her basamak tek zıplamayla
  (≤70 piksel) geçiliyor; düşen ve hareketli platformlar da yolun parçası
  sayılıyor. `rpg_test` bunu Player'ın hareket ayarlarından hesaplayıp her
  kısım için kontrol ediyor. Yüksek sandıklar çift zıplama istiyor.
- Tuzak hasarı bölgeyle artıyor: 12 / 22 / 32 (`ZoneProfile.trap_damage`).
  Ezen tavan bunun 1.5 katı.
- Kamp `tools/gen_map.py` ile üretiliyor. Kamp düğümlerinin adları
  değişmedi: testler onlara adıyla bakıyor.

## Kritik şansı

Kritik de 10 seviyelik bir tabloda: her seviye +%2, tapınakta en fazla %20.
Statın kendi tavanı %50'de kalıyor; aradaki boşluk Keskinlik Tılsımı'nın.
Tapınak sonuna kadar + iki tılsım = %44, yani tılsımın hiçbir kısmı tavana
çarpıp boşa gitmiyor.

| Seviye | Kritik | Fiyat | Toplam |
|---|---|---|---|
| 1 | %2 | 20 | 20 |
| 2 | %4 | 30 | 50 |
| 3 | %6 | 40 | 90 |
| 4 | %8 | 60 | 150 |
| 5 | %10 | 85 | 235 |
| 6 | %12 | 120 | 355 |
| 7 | %14 | 165 | 520 |
| 8 | %16 | 230 | 750 |
| 9 | %18 | 325 | 1075 |
| 10 | %20 | 455 | 1530 |

Fiyatlar hasar tablosunun yaklaşık yarısı, çünkü bir kritik seviyesi ortalama
hasarı %1.5 artırıyor (Keskinlik Tılsımı'yla %2.5), bir hasar seviyesi %7.
Kritiğin kendine ait değeri hissinde: kritik vuruşun donması %60 daha uzun
ve kukla altın rengine patlıyor.

Üç statı birden sonuna kadar çıkarmak **6880 ruh**.

İkinci aşamadaki eski kritik yükseltmesi formülle 16 seviye, %48'e kadar
gidiyordu; tapınakta 13 seviyeden sonra tılsımın kritik şansı tavana
çarpıyordu. Kayıt seviyeyi tuttuğu için eski kayıtlar yeni değeri alıyor:
2. seviye artık %6 değil %4.
