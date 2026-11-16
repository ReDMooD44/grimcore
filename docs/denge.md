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

## Dükkân (altın)

| Eşya | Yuva | Etki | Fiyat |
|---|---|---|---|
| Vampir Yüzüğü | aksesuar | can çalma +%8 | 340 |
| Keskinlik Tılsımı | aksesuar | kritik şansı +%12, kritik çarpanı +0.5 | 400 |
| Rüzgar Yüzüğü | aksesuar | saldırı hızı +%20 | 420 |
| Gümüş Pala | silah | hasar +0.30, saldırı hızı +%10 | 450 |
| Kemikkıran | silah | hasar +0.75, zırh delme +%25, saldırı hızı −%10 | 950 |

Hepsi kendi tavanının altında, aksesuarlar iki tane takılsa bile: iki Vampir
%16 (tavan %25), iki Rüzgar %40 (tavan %50), iki Keskinlik %24 kritik ve
×2.75 çarpan (tavanlar %50 ve ×3.00).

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

## Ekonomi varsayımı

Henüz gerçek düşman yok, o yüzden fiyatlar şu hedef gelire göre kuruldu.
Düşmanlar eklenirken bu tablo kullanılmalı:

| | Ruh | Altın |
|---|---|---|
| 1. bölge sıradan düşman | 10–20 | 5–10 |
| 1. bölge sandık | — | 50–150 |
| 1. bölge boss | ~400 | ~250 |
| **1. bölgenin toplamı** | **~800** | **~600** |

Bu gelirle 1. bölge sonunda: Can ve Hasar'da 4–5'er seviye (~830 ruh) ve bir
dükkân eşyası (340–450 altın). Kemikkıran 2. bölgenin sonu civarında. İki
statın 10. seviyesi oyunun sonuna doğru.

**Arenadaki kuklalar bu ekonominin dışında.** Ölmüyorlar ve her kırılışta
25–45 ruh, 10–20 altın veriyorlar; sınırsız bir test çiftliği. Dengeyi
oynayarak değerlendirmek için gerçek bir bölge gerekiyor.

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
