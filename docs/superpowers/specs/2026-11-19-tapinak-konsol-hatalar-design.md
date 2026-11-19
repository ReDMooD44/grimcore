# Tapınaklar, geliştirici konsolu ve iki harita hatası: tasarım

Tarih: 2026-11-19 · Dal: `feat/mobil-kontroller` üstüne yeni dal
(`feat/tapinak-konsol`)

## Amaç ve neden

Kullanıcı 1. adımın APK'sını telefonda oynadı. Kontroller iyi bulundu ve
öyle kalıyor. Oyun testinden çıkanlar:

- İlk kısım geçilemiyor: tek tapınak var, ölünce kısmın başına dönülüyor.
- Tapınakta önce menü açılıyor, dinlenmek için ayrıca düğmeye basmak
  gerekiyor.
- Zehirli havuzun ortasındaki taşın üstünde de zehir hasarı alınıyor.
- Platformlardaki düşmanlar kımıldamıyor.
- Geliştirme sürecinde denemeyi kolaylaştıracak şifreli bir hile konsolu
  isteniyor. Proje GitHub'a yayınlanırken kaldırılacak.

## Kullanıcının verdiği kararlar

- Kontroller bu haliyle kalıyor. Yer değiştirme ve boyut ayarı 2. adımda,
  Ayarlar'da (bu belgenin konusu değil).
- **Tapınak:** Etkileşimde hemen dinlenme oluyor. Tapınakla ilgili diğer
  işler (yükseltme) dinlenmeden sonra yapılıyor.
- **Kısım başına 3 tapınak:** biri başta (bugünkü), biri ortada, biri sona
  yakın. Daha fazla değil.
- **Konsol:**
  - Şifre `1123`.
  - Telefonda HUD'daki zamanlayıcıya hızlıca 5 kez dokununca açılıyor.
  - Bilgisayarda ` tuşuyla açılıyor (önerim, kullanıcı itiraz etmedi).
  - Hile komutları: ölümsüzlük, ruh, altın, sınırsız iksir. Benim
    eklediklerim: tam can, kısma ışınlanma.
- **Hatalar:**
  - Havuzun ortasındaki taş kuru olmalı.
  - Platformdaki düşmanlar kendi platformlarında devriye gezmeli.

## Hedefler

1. Her kısımda 3 tapınak. Ortadaki tapınak kısmın tahmini süresinin
   yaklaşık yarısında, sondaki %85'inde. Ölünce en son dinlenilen tapınakta
   doğuluyor.
2. **Tapınağa dokununca** (E ya da Saldır düğmesi):
   - Hemen dinlenme oluyor: kayıt alınıyor, can ve iksirler doluyor, kısım
     yeniden yükleniyor.
   - Karakter o tapınakta doğuyor ve Tapınak menüsü kendiliğinden açılıyor.
   - Menüde "Dinlen" düğmesi yok. Yalnızca yükseltmeler ve Kapat var.
3. Hiçbir zehirli su alanı, üstünde durulan bir zeminin üst yüzeyiyle
   kesişmiyor.
4. Platform üstündeki her düşmanın devriye alanı platformun içinde kalıyor
   (> 0).
5. **Geliştirici konsolu:**
   - Şifreyle açılıyor ve oyunu durduruyor.
   - Telefon için hazır düğmeleri var, bilgisayar için yazılı komut satırı.
   - Bütün kodu `scripts/dev/` klasöründe. Oyunun geri kalanında yalnızca
     tek bir autoload satırı ve iki küçük kanca var.

## Hedef olmayanlar

- Ayarlar menüsü, düğme düzenleyicisi, birleşik menü (2. adım).
- Sapaklı kısımlar ve harita (3. adım).
- Kayıt dosyasında hile işareti. Hileyle alınan ruh ve altın kalıcı oluyor;
  kullanıcıya söylendi.
- Konsolun güvenliği: 4 haneli şifre yalnızca yanlışlıkla açılmayı önlüyor.
  Gizlilik amacı yok.

## Başarısızlık sayılacaklar

- Ortadaki tapınak bir tuzağın, çukurun ya da düşman arenasının içine
  düşüyor.
- Dinlenmeden sonra menü açılmıyor, ya da karartma bitmeden açılmaya
  çalışıp reddediliyor ve hiç açılmıyor.
- Menü her sahne yüklemesinde açılıyor (yalnızca dinlenmeden sonra
  açılmalı; ölümden sonra açılmamalı).
- Konsol şifresiz açılıyor, ya da zamanlayıcıya oyun sırasında yanlışlıkla
  dokunmak kolayca açıyor. 5 dokunuşun 2 saniye içinde olması gerekiyor.
- Eski kayıtlar bozuluyor. Mevcut tapınak kimlikleri aynı kalmalı.

## Yaklaşım ve tasarım

### 1. Zehirli havuz (`tools/gen_sections.py`, `zehir_havuzu`)

- Tek su alanı ikiye bölünüyor: taşın solundaki ve sağındaki boşluklar.
  İkisinin genişliği de `gap`.
- Taşın üstü kuru.
- **Test:** Bütün kısım sahnelerinde her `PoisonWater` alanının dikdörtgeni,
  her `Floor*` zemininin üst kenarıyla kesişmiyor. Zemin üst kenarı:
  zeminin y'si ve x aralığı; su alanı: konumu ± boyutun yarısı.

### 2. Platform devriyesi (`tools/gen_sections.py`)

- Platform üstüne konan düşmanlara `patrol = max(int(w / 2) - 30, 0)` veriliyor.
  Platform yerleşimini düşmanla birlikte yapan küçük bir yardımcı:
  `ctx.platform_enemy(data, cx, top, w)`.
  - Kapsadığı parçalar: `platform_kulesi`, `pusu`, `okcu_kulesi` ve
    platforma düşman koyan diğer parçalar.
- Devriye kodu kenarda zaten dönüyor (`enemy_patrol.gd`, değişmiyor).
- **Test:** Kısım sahnelerinde bir platformun üstünde duran her düşmanın
  `patrol_range`'i 0'dan büyük ve `w / 2`'den küçük. "Üstünde duran":
  düşmanın y'si platformun y'sine eşit ve x'i platformun içinde.

### 3. Kısım başına 3 tapınak (`tools/gen_sections.py`)

- **Bugünkü başlangıç tapınağı:** kimliği aynı (`SHRINE_AT`), kayıtlar
  bozulmuyor.
- **Ara tapınaklar:** Parça döngüsünde tahmini süre hedefin %50'sini
  geçtikten sonraki ilk parça sınırında bir `tapinak_alani` ekleniyor;
  %85'i geçince bir tane daha.
  - Kimlikler: `z<b>_s<k>_orta`, `z<b>_s<k>_son`.
  - Bu tapınakların dükkân stoğu yok, tezgâhları görünmüyor.
- `shrine_index.tres` ve `sections.json` (`shrines`) üretici tarafından
  yazılıyor: toplam 1 + 12 × 3 = 37 tapınak.
- Süre tahmini tapınak alanını düz zemin olarak sayıyor. Kısım süreleri
  hedef bandında kalmalı; mevcut süre testleri bunu kontrol ediyor.
- **Test:** Her kısımda 3 tapınak var. Sıraları x'e göre baş < orta < son.
  Ortadaki, kısım uzunluğunun %35–65'inde; sondaki %70–95'inde. Hepsi
  dizinde.

### 4. Dinlen, sonra menü

- **`Shrine.interact()`:** Doğrudan `GameState.rest_at(shrine_id, _room_path())`
  çağırıyor. Bu, 1. turdaki davranışın geri dönüşü.
- **`GameState`:**
  - `rest_at` başarılı olunca `pending_shrine_menu = shrine_id` kuruyor.
  - Yeni `func take_pending_shrine_menu() -> StringName` bayrağı bir kez
    verip siliyor.
  - Ölüm (`die`) bayrağı kurmuyor ve kurulu bayrağı siliyor.
- **`ShrineMenu`:**
  - "Dinlen" düğmesi ve satırı kalkıyor.
  - `_ready`'de ve `GameState.rested` sinyalinde bekleyen bayrağa bakıyor.
    Bayrak varsa ve oyun açılabilir durumdaysa (karartma bitti, geçiş yok,
    ağaç durmuyor) menüyü açıyor.
  - Açılamıyorsa `SceneFader.fading_changed(false)` gelince yeniden deniyor.
  - Menünün sahnesi için gereken yol bilgisi artık yok. Tapınak kimliği
    bayraktan geliyor.
- `UiEvents.shrine_menu_requested` kalıyor; tapınak artık onu yaymıyor.
  Menü, dinlenme bayrağıyla açılıyor.

### 5. Geliştirici konsolu (`scripts/dev/`)

**Dosyalar:**
- `scripts/dev/dev_console.gd`: autoload `DevConsole`, `CanvasLayer`,
  `layer = 90`, `process_mode = ALWAYS`.
- `project.godot`: autoload satırı.
- Kanca 1: `HUD`'daki zamanlayıcı etiketi dokunulabilir hale geliyor ve
  `UiEvents.hud_timer_tapped` sinyalini yayıyor. HUD konsolu tanımıyor.
- Kanca 2: `GameState`'e iki geliştirici bayrağı ekleniyor:
  - `dev_invulnerable: bool`: `damage_player` 0 döndürür.
  - `dev_infinite_potions: bool`: `drink_potion` sayıyı azaltmaz.

**Açılma:**
- Telefonda: `hud_timer_tapped` 2 saniye içinde 5 kez gelince.
- Bilgisayarda: ` (`KEY_QUOTELEFT`) ya da F12.
- Önce şifre kutusu çıkıyor (`LineEdit`, gizli; telefonda sanal klavye).
  Girilen şifrenin `sha256_text()`'i saklanan karma ile karşılaştırılıyor.
  Kodda yalnızca `"1123".sha256_text()`'in değeri sabit olarak duruyor.
- Doğru şifre o oyun açılışı boyunca hatırlanıyor, bir sonraki açılış
  şifre sormuyor. Yanlışsa "Yanlış şifre" yazıyor.
- Açıkken oyun duruyor. Kapat, Esc ya da geri tuşu konsolu kapatıyor;
  `modal_menu` grubunda.

**Komutlar:** Hem düğme (telefon) hem yazı (bilgisayar).

| Düğme | Komut | Ne yapar |
|---|---|---|
| Ölümsüz: açık/kapalı | `god` | `dev_invulnerable` aç/kapa |
| +1000 ruh | `souls 1000` | `add_souls` |
| +1000 altın | `gold 1000` | `add_gold` |
| Sınırsız iksir: açık/kapalı | `potions` | `dev_infinite_potions` aç/kapa |
| Tam can | `heal` | `heal_player(max_health)` |
| Kısma git (1-1 … 3-4, Kamp) | `go 2-3` | O kısmın sahnesine geçiş, varış: başlangıç tapınağı |

- Her komutun sonucu konsolun kayıt satırına yazılıyor.
- **Kaldırma:** `scripts/dev/` silinir, autoload satırı ve iki GameState
  bayrağının kontrolü kaldırılır. README'de "Yayından önce" başlığı altında
  yazılı.

**Test (world_test):**
- Yanlış şifre açmıyor, doğrusu açıyor.
- 5 dokunuş 2 saniye içindeyse kutu çıkıyor, 4 dokunuş ya da yavaş
  dokunuş çıkarmıyor.
- `god` açıkken `damage_player` can düşürmüyor.
- `souls 1000` ruhu 1000 artırıyor.
- `potions` açıkken iksir sayısı azalmıyor.
- Bilinmeyen komut hata yazıyor.
- Konsol açıkken oyun duruyor.

## Kısıtlar

- Önce test, sonra kod; her görev ayrı commit; commit mesajları İngilizce.
- Durum makinesine ve savaş koduna dokunulmuyor.
  - `GameState`'teki iki bayrak veri katmanında.
  - `enemy_patrol.gd` değişmiyor.
- Sahneler üreticiyle yeniden üretiliyor. Ekonomi değişmiyor
  (`gen_enemies.py` yok).
- Mevcut 13 tapınağın kimlikleri değişmiyor.
- Sonunda yeni APK ve web sürümü üretiliyor.

## Benim kararlarım (düzeltilebilir)

- Ara tapınakların yeri: süre tahmininin %50'si ve %85'i.
- Platform devriyesi: yarı genişlik eksi 30 piksel.
- Konsol için 2 saniye içinde 5 dokunuş; bilgisayarda ` ve F12.
- Doğru şifre o açılış boyunca hatırlanıyor.
- Ek komutlar: tam can ve kısma git.
