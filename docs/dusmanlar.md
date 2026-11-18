# Düşmanlar

Saldıran, ölebilen gerçek düşmanların nasıl kurulduğu. Sayılar ve bölge
dengesi için: [denge.md](denge.md).

## Tek sahne, farklı veri

Bütün düşmanlar `scenes/enemies/enemy.tscn`. Bir Kemik Asker ile bir Kül Lordu
arasındaki fark yalnızca `EnemyData`: can, zırh, saldırı (yanma ve zehir
dahil), uyarı süresi, hız, algı mesafesi, savrulma, yanma ve zehir direnci,
renk, boy, ödül. Yeni bir tür eklemek bir `.tres`
yazmak demek; kod değişmiyor.

Bir düşmanı odaya koymak için sahneyi yerleştir, `data` ve `spawn_id` ver:

```
[node name="KemikAsker" parent="." instance=ExtResource("enemy")]
position = Vector2(-560, 0)
data = ExtResource("z1_kemik_asker")
spawn_id = "arena/kemik_asker"
```

`spawn_id` tekil olmalı, ve sandık kimlikleriyle de çakışmamalı: boss
bayrakları sandıklarla aynı Defter'de duruyor. `rpg_test` bunu sahnedeki
bütün sandık ve düşmanlar için kontrol ediyor.

## Davranış

Oyuncuyla aynı `StateMachine` altyapısı:

```
Idle ──fark etti──> Chase ──menzilde──> Attack ──bitti──> Chase
  ^                   │
  └──uzaklaştı────────┘          her durumdan ──can 0──> Dead
```

- **Idle:** yerinde bekler. Oyuncu yatayda `aggro_range` içinde ve dikeyde
  yakınsa kovalar. Dikey sınır olmasaydı üstteki platformda duran oyuncunun
  altında boşuna dolaşırdı.
- **Chase:** yaklaşır. Kovalamayı bırakma mesafesi fark etme mesafesinin 1.5
  katı; eşit olsaydı oyuncu tam sınırda dururken düşman her karede bir
  başlayıp bir bırakırdı. **Önü uçurumsa durur** (`LedgeCheck` ışını):
  oyuncuyu kovalarken kendini aşağı atmamalı.
- **Attack:** üç evre.
  - **Uyarı** (`windup`): gövde aydınlanır, önünde turuncu bir pençe çıkar.
    Oyuncunun okuması gereken tek işaret bu.
  - **Vuruş** (`active`): hitbox açık, düşman öne atılır.
  - **Toparlanma** (`recovery`): savunmasız; karşı saldırı anı.
- **Dead:** ödül, kayıt, solup kaybolma.

### Vurulmak düşmanı durdurmuyor

İlk sürümde vurulan düşman sersemliyor ve saldırısı kesiliyordu. Oynayınca
belli oldu ki bu, düşmanı kombo içinde kilitleyip hiç karşılık görmeden
öldürmek demekti. Şimdi:

- **Saldırırken vurulan düşman saldırısını bitiriyor.** Uyarı başladıysa vuruş
  gelecek; ya kaç ya da hasarı göze al.
- **Saldırmıyorken vurulan düşman yalnızca geri savruluyor** (`knockback_scale`
  kadar) ve kovalamaya devam ediyor. Ağır türler (Paslı Şövalye, Kül Muhafızı)
  az, hafifler (Mağara Sıçanı) çok savruluyor.
- **Boss'lar** (`knockback_scale = 0`) hiç savrulmuyor. Onlara karşı oyun,
  uyarıyı okuyup kaçmak ve toparlanma anında vurmak.

### Yanma, zehir ve dirençler

Saldırının `AttackData`'sında `burn` ve `poison` var: vuruşun düşen hasarının
o oranı kadar ek hasar süreyle işler (`StatusEffects` düğümü, oyuncuda da
düşmanda da aynı).

| Tür | Saldırısı | Direnci |
|---|---|---|
| Mağara Sıçanı | %50 zehir | |
| Batık Ruh | %30 zehir | zehre bağışık |
| Boğulmuş Kral | | zehir %50 |
| Kül Muhafızı | | yanma %50 |
| Alev Cini | %35 yanma | yanmaya bağışık |
| Kül Lordu | %25 yanma | yanma %75 |

Zehirli düşmanlar zehir direnci, yakıcılar yanma direnci taşıyan eşyaları
anlamlı kılıyor; dirençli düşmanlar da oyuncunun yakan ya da zehirleyen
silahını her yerde aynı işi görmekten çıkarıyor.

### Kalkan

Yan elde kalkan varken oyuncu atış tuşunu basılı tutup kalkanı kaldırabiliyor.
Düşman vuruşu kalkanla karşılanınca oyuncu sersemlemiyor; vuruş önden
gelmeli. `DamagePacket.source` vuranı taşıyor, `Player` yönü ona bakarak
hesaplıyor. Tuzaklar (diken) bloklanmıyor: kaynakları yok.

### Neden zamanlama AnimationPlayer'da değil

Oyuncunun saldırı zamanlaması AnimationPlayer'dan geliyor. Düşmanınki üç
sayıdan, `windup` / `active` / `recovery`. Sebep: henüz düşman animasyonu yok,
ve dokuz tür için üç süreyi Inspector'da ayarlamak dokuz animasyon kütüphanesi
yazmaktan çok daha hızlı. Animasyonlar geldiğinde `Enemy.strike()` ve
`set_telegraph()` method track kancası olabilir; durumların değişmesi
gerekmiyor.

## Oyuncu tarafı

Düşmanlar oyuncuya vurunca:
- Can `GameState`'ten düşüyor (Oturum katmanı).
- Oyuncu **Hurt** durumuna geçiyor: 0.22 sn kontrol elden çıkıyor, vurandan
  uzağa savruluyor ve vurana dönüyor. Yarıda kalan saldırısı kesiliyor.
- **0.7 sn dokunulmazlık:** yanıp sönüyor, yeni vuruşlar işlemiyor. Olmasaydı
  iki düşmanın art arda gelen vuruşu canı bir anda bitirirdi.
- Bu sürede basılan tuşlar girdi kuyruğunda bekliyor; savrulma biter bitmez
  dash'e basmış olmak kaybolmuyor.

Dikenler de aynı yoldan geçiyor ama yatay değil, yukarı sektiriyor. Kenardaki
dikenden sekip boşluğa düşmek dikenin değil, oyuncunun hatası olmalı. Dikenin
yineleme aralığı (0.8 sn) dokunulmazlıktan biraz uzun; dikende kalan yanmaya
devam ediyor.

## Devriye

`patrol_range` 0'dan büyükse düşman boştayken doğduğu yerin ± bu kadar
içinde gidip geliyor (`Patrol` durumu): hızı `move_speed`'in %40'ı, uçlarda
0.6–1.2 sn bekliyor (spawn_id'den tohumlu), önü uçurumsa dönüyor. Oyuncuyu
görünce kovalıyor; bırakınca alanına dönüp devriyeye devam ediyor. Üretici
düz yol, devriye koridoru, ok yolu ve bazı arenalardaki düşmanlara alan
veriyor.

## Menzilli düşmanlar

| Bölge | Tür | Mermi | Uyarı | Mesafe |
|---|---|---|---|---|
| 1 | Kemik Okçu | ok, hızlı | 0.65 sn | 260–460 |
| 2 | Zıpkıncı | zıpkın, yavaş, ağır | 0.80 sn | 280–480 |
| 3 | Kül Büyücüsü | ateş topu, yakar | 0.70 sn | 280–480 |

Menzilli düşman kovalamıyor (`Keep`): bandın içinde duruyor, oyuncu
yaklaşınca geri çekiliyor (arkası uçurumsa olduğu yerden atıyor), uzaksa
yaklaşıyor. `Shoot`'ta windup kadar parlayıp oyuncuya doğru bir
`EnemyProjectile` atıyor, iki atış arası `recovery`. **Görüş ışınında** dünya
geometrisi varsa atmıyor. Mermi kendisini kaynak olarak taşıdığı için kalkan
önden karşılıyor. Denge: girişte 1–3 komboda ölüyor, oyuncuyu 8–16 isabette
öldürüyor, ödülü bölgenin sıradanlarının ortalaması. Kulelerin, pusuların ve
arenaların arkasında, platformların tepesinde duruyorlar.

## Ölüm kaydı

| | Ölünce | Dinlenince | Oyun yeniden açılınca |
|---|---|---|---|
| Sıradan düşman | Oturum'a yazılır | geri gelir | geri gelir |
| Boss | açılış boyunca hatırlanır, kayda yazılmaz | gelmez | **geri gelir** |

Ölmek de dinlenmek gibi: sıradan düşmanlar geri gelir, yenilen boss gelmez.

Bölüm sonu boss'u (`completes_chapter`) ölünce bölüm tamamlanıyor ve bu
Defter'e anında yazılıyor; boss yeniden doğup yeniden kesilse de bölüm geri
gitmiyor. Boss ölümü **iksir doldurmuyor**; iksirler tapınakta doluyor.

Boss'un **ilk kesilişi** büyük ödülü (ruh, altın) ve bir eşyayı
(`first_kill_item`) veriyor; bu Defter'e `boss/<spawn_id>` bayrağıyla yazılıyor.
Oyun yeniden açılıp boss yeniden kesilince yalnızca küçük tekrar ödülü
(`repeat_souls`, `repeat_gold`) geliyor: bölgenin sıradan düşmanlarının
ortalama ruhunun 3, altınının 5 katı. Kapat-aç-kes döngüsü artık bir gelir
kaynağı değil.

Boss'un ayrıca üç eşyalık bir ganimeti (`drops`) var. Her kesilişte, ilki de
dahil, her ganimet eşyası kendi nadirliğinin şansıyla ayrı zar atıyor
(`GameState.roll_boss_loot`, oranlar `data/loot_table.tres`). Sahip olunan
eşya da düşebilir. Tekrar kesilişlerde boss'un özel eşyası da zar atıyor.

Düşman `_ready`'sinde kendi kaydına bakıyor; ölmüşse durum makinesini hiç
başlatmadan siliniyor. Ödülü `DefeatReward` düğümü `GameState.reward_defeat`
üzerinden veriyor; ilk kesiliş mi tekrar mı, oraya GameState karar veriyor.

## Haritadaki yerleşim

Haritada 845 sıradan düşman (212'si menzilli, 376'sı devriye geziyor) ve 3
boss var: her bölgenin dört kısmına dağılmış. Düşmanlar parçalarla geliyor (düz yol,
düşman arenası, pusu, ok yolu, platform kulesi); bazıları platformların
üstünde, kenar ışını onları orada tutuyor. Yerleşim `tools/gen_sections.py`
tarafından üretiliyor; `spawn_id`'ler kısım ve parçadan türetiliyor
(`z2_s3/dusman_arenasi7_4`). Boss'lar eski kimliklerini koruyor
(`arena/mahzen_bekcisi`), böylece eski kayıtlardaki ilk kesiliş bayrakları
geçerli kalıyor.

Tuzaklar düşmanlara vurmuyor: tuzak hasar alanı yalnızca oyuncunun hurtbox
katmanını tarıyor.

## Bilinen eksikler

- **Düşmanlar oyuncunun ve birbirinin içinden geçebiliyor.** Gövdeler
  birbirini engellemiyor; yalnızca saldırılar temas ediyor. Bu yüzden iki
  düşman aynı noktaya yığılabiliyor.
- **Temas hasarı yok.** Düşmana değmek can götürmüyor, yalnızca vuruşu.
- **Boss'a özel desen yok.** Boss'lar büyük, sersemlemeyen sıradan
  düşmanlar. Çok evreli saldırılar, alan vuruşları ve boss arayüzü ayrı bir
  aşama.
- **Menzilli düşman yok.** Hepsi yakın dövüşçü.
