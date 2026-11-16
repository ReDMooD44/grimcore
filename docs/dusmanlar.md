# Düşmanlar

Saldıran, ölebilen gerçek düşmanların nasıl kurulduğu. Sayılar ve bölge
dengesi için: [denge.md](denge.md).

## Tek sahne, farklı veri

Bütün düşmanlar `scenes/enemies/enemy.tscn`. Bir Kemik Asker ile bir Kül Lordu
arasındaki fark yalnızca `EnemyData`: can, zırh, saldırı, uyarı süresi, hız,
algı mesafesi, sersemleme, renk, boy, ödül. Yeni bir tür eklemek bir `.tres`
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
  ^                   │                   │
  └──uzaklaştı────────┘                vuruldu (boss değilse)
                                           v
             her durumdan ──can 0──> Dead  Stagger ──süre──> Chase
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
- **Stagger:** vurulunca saldırı kesilir, düşman savrulur ve `hit_stun` kadar
  sersemler. Sersemlerken yeniden vurulursa süre baştan başlıyor; küçük bir
  düşmanı kombo içinde kilitlemek bilinçli olarak mümkün.
- **Dead:** ödül, kayıt, solup kaybolma.

**Boss'lar** (`hit_stun = 0`) hiç sersemlemiyor ve savrulmuyor: vuruşlar
canlarını götürüyor ama saldırılarını kesmiyor. Onlara karşı oyun, uyarıyı
okuyup kaçmak ve toparlanma anında vurmak.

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

## Ölüm kaydı

| | Ölünce | Dinlenince | Oyun yeniden açılınca |
|---|---|---|---|
| Sıradan düşman | Oturum'a yazılır | geri gelir | geri gelir |
| Boss | Defter'e kalıcı bayrak, anında diske | gelmez | gelmez |

Düşman `_ready`'sinde kendi kaydına bakıyor; ölmüşse durum makinesini hiç
başlatmadan siliniyor. Ödülü (ruh, altın) `DefeatReward` düğümü veriyor;
düşmanın kendisi GameState'e ödül yazmıyor.

## Bilinen eksikler

- **Düşmanlar oyuncunun ve birbirinin içinden geçebiliyor.** Gövdeler
  birbirini engellemiyor; yalnızca saldırılar temas ediyor. Bu yüzden iki
  düşman aynı noktaya yığılabiliyor.
- **Temas hasarı yok.** Düşmana değmek can götürmüyor, yalnızca vuruşu.
- **Boss'a özel desen yok.** Boss'lar büyük, sersemlemeyen sıradan
  düşmanlar. Çok evreli saldırılar, alan vuruşları ve boss arayüzü ayrı bir
  aşama.
- **Menzilli düşman yok.** Hepsi yakın dövüşçü.
