# Aşama 6: Vuruş hissi ve ses altyapısı — tasarım

## Amaç

Savaşa ağırlık ve geri bildirim katmak: vuruş donması, kamera sarsıntısı,
yüzen hasar sayıları, parçacıklar ve merkezi ses. Grafik aşamasından önce
bunların altyapısı kurulsun; ileride sprite ve gerçek ses dosyaları
kodu değiştirmeden takılabilsin.

## Kısıtlar (kullanıcıdan)

- Savaş, kayıt ve arayüz mantığına dokunulmaz; efektler yalnızca mevcut
  sinyallere bağlanır. Tek istisna (onaylı): `player.gd`'deki
  `_on_hit_landed` içinde oyuncunun kendi donmasını başlatan satır
  kapatılıyor, çifte donma olmasın.
- Alt ajan yok. Testler yalıtılmış kayıtla.

## Yaklaşımlar

- **Dünya donması (seçilen):** `Engine.time_scale` ile bütün dünya
  0.04 / 0.06 / kritikte 0.07 sn donar. Hissi en güçlü olan.
- Mevcut oyuncu-yerel donmayı tutup yalnızca süreleri ayarlamak: koda
  dokunmaz ama yalnızca oyuncu donar, kritik çarpanı 0.07'yi aşar.
  Reddedildi.

## Tasarım

**Olay kanalı `FeelEvents` (autoload).** Sinyaller:
`enemy_hit(at, dealt, crit, heavy, by_player)`, `player_hurt(at, dealt)`,
`enemy_died(at)`, `swing(at)`, `dash(at, dir)`, `jumped(at)`,
`landed(at)`, `ui_click`.

**Dağıtıcı `GameFeel` (autoload sahne, `scenes/feel/game_feel.tscn`).**
`SceneTree.node_added` ile düğümleri bulur ve bağlantıyı bir kare
erteleyerek kurar (sahibinin kendi bağlantısından sonra çalışsın, `dealt`
hesaplanmış olsun):

- `Hurtbox.hit_taken` → sahibi `Enemy` ise ve `dealt > 0` ise
  `enemy_hit`; sahibi `Player` ise ve `dealt > 0` ise `player_hurt`.
- `Enemy.defeated` → `enemy_died`.
- Oyuncunun `state_changed`: `Attack`'e giriş → `swing`, `Dash` → `dash`,
  `Jump` → `jumped`, `Fall`'dan `Idle`/`Run`'a → `landed`.
- `BaseButton.pressed` → `ui_click`.

Efektler `GameFeel`'in çocukları, her biri ayrı betik, yalnızca kanalı
dinler:

- **HitStop:** oyuncunun vuruşunda (`by_player`) süre: kritik 0.07,
  ağır 0.06 (saldırının `hit_stop` verisi ≥ 0.06; şu an 3. vuruş),
  diğer 0.04. `Engine.time_scale = 0.05`; süre fizik karesi başına
  sabit adımla sayılır (cihazda gerçek zaman, testte belirlenimci).
  Ağaç duraklatılmışsa ya da sahne değişirse hız 1'e döner.
- **CameraShake:** etkin `Camera2D`'nin `offset`'i, sönen rastgele sapma.
  Güçler: hafif vuruş 3 px, kritik 7 px, hasar alma 9 px.
- **DamageNumbers:** düşmanın üstünde yukarı süzülüp sönen sayı
  (`scenes/feel/damage_number.tscn`). Kritik daha büyük, altın rengi.
- **ParticleFx:** `scenes/feel/` altında `hit_spark`, `dust`,
  `death_burst` (GPUParticles2D, tek atım, dokusu boş = düz kare;
  sprite için `texture` alanı). Ömür bitince silinir.
- **SoundCues:** olayları `AudioManager.play` çağrılarına çevirir.

**AudioManager (autoload).** `play(name)`: SFX kanalında, 8 oyunculu
havuz, perde 0.9–1.1 rastgele, aynı ses 30 ms içinde ikinci kez çalmaz,
duraklatılmışken de çalar (menü). Önce `res://audio/sfx/<ad>.ogg|.wav`;
yoksa kodla üretilmiş yer tutucu (`AudioStreamWAV`). Adlar: `swing`,
`hit`, `crit`, `hurt`, `dash`, `jump`, `land`, `death`, `click`.

## Hedef dışı

Müzik, ayarlarda sarsıntı kapatma, durum etkisi (yanma/zehir) sayıları,
oyuncunun ölüm efekti. İstenirse sonra.

## Uygulayıcıya kalan

Parçacık renkleri ve sayıları, yer tutucu seslerin dalga biçimi, sayı
yazısının boyutları.
