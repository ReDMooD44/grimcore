# Mobil kontroller ve küçük hatalar (1. adım): tasarım

Tarih: 2026-11-18 · Dal: `feat/arayuz-sahneleri` üstüne yeni dal

## Amaç ve neden

Oyun telefonda yayınlanacak. Web sürümünü telefon boyutunda ve dokunmatik
emülasyonla denedik; ayrıca kullanıcının telefondaki deneyimine baktık.
Sorunlar şunlar:

- Kontroller rahat değil:
  - İksir, Çanta ve Pause bitişik.
  - Düğmeler koşulan yönün zeminini, portalı ve tapınağı örtüyor.
- Ok tuşlarında boş kutular görünüyor.
- Bilgisayar tuşu yazıları kalmış ("[E] Aç").
- Dash'in basılı tutunca uzaması dengesiz hissettiriyor.

Bu adım telefonda rahat oynanan bir kontrol düzeni kuruyor ve bu hataları
gideriyor. Birleşik menü (Envanter / Ayarlar / Oyun) 2. adım, sapaklı
kısımlar ve Harita 3. adım.

## Kullanıcının verdiği kararlar

- **Sol el:** hareket, sanal joystick ya da yön tuşları. Hangisi olacağı
  seçilebilir. Düğmelerin yeri değiştirilebilir (düzenleme ekranı
  2. adımda, Ayarlar'da).
- **Sağ el:** Saldır, Zıpla, Dash, Yan el, İksir.
- **Etkileşim ayrı düğme değil:** Sandık, tapınak ya da tezgâhın önündeyken
  Saldır düğmesi etkileşime girer.
- **Yan el:** bugünkü gibi takılı yan silahı kullanır (A seçeneği). İkinci
  yan el yuvası ve değiştirme düğmesi yok.
- **Dash tek uzunluk:** Basılı tutmak uzatmaz; her dash bugünkü kısa basış
  kadar gider (yaklaşık 62 piksel).
- **Menü sağ üstte:** Başlıklı birleşik menü 2. adımda. Bu adımda sağ üstte
  Menü (pause) düğmesi kalır.
- **İşlerin sırası:** 1. adım kontroller ve küçük hatalar, 2. adım birleşik
  menü ve ayarlar, 3. adım sapaklı kısımlar ve Harita. Her adımdan sonra
  telefonda deneme var.

## Hedefler

1. Telefonda sol başparmak hareket eder, sağ başparmak her aksiyona ulaşır.
   Düğmeler oyun alanının ortasını boş bırakır.
2. Hiçbir arayüz yazısı yazı tipinde olmayan bir karakter içermez. Boş kutu
   görünmez.
3. Telefonda hiçbir yerde klavye tuşu yazmaz. Bilgisayarda yazılar bugünkü
   gibi kalır.
4. Dash tek uzunlukta olur.
5. Dükkânda satıra dokunmak o eşyayı seçer, ayrıntısı görünür.

## Hedef olmayanlar (sonraki adımlar)

- Ayarlar menüsü ve ayarların kaydedilmesi. Joystick ya da yön tuşu seçimi
  bu adımda proje ayarında duruyor.
- Düğme düzenini düzenleme ekranı. Bu adımda düzen, sonradan
  değiştirilebilecek bir tabloda tutuluyor.
- Menülerde yazı boyutunun telefona göre büyümesi (2. adımda, yeni menüyle).
- Harita, sapaklı kısımlar.
- Yeni yazı tipi dosyası. İnternetten dosya indirilmiyor.

## Başarısızlık sayılacaklar (çalışsa bile)

- Tapınağın önünde düşmanla dövüşürken Saldır'ın menü açması.
- Joystick'i bırakınca karakterin yürümeye devam etmesi (takılı kalan
  hareket).
- Menü açılıp kapanınca bir parmağın basılı kalmış sayılması.
- Bilgisayarda klavye yazılarının kaybolması.

## Kısıtlar

- Godot 4.7.2, GDScript.
- Önce test, sonra kod; her görev ayrı commit; commit mesajları İngilizce.
- Dört test paketi `test.ps1` ile çalışıyor.
- Durum makinesinde yalnızca `dash_state.gd` değişiyor. Kullanıcı dash
  davranışının değişmesini açıkça istedi. Başka bir oyuncu ya da savaş
  dosyasına dokunulmuyor.
- Her adımın sonunda yeni APK ve web sürümü (`export_apk.cmd`,
  `export_web.cmd`) üretiliyor.

## Yaklaşım

Mevcut `TouchControls` genişletiliyor. Bu katman dokunuşları kendisi izliyor,
eylemleri gerçek `InputEventAction` olarak yayıyor ve çoklu dokunuşu
destekliyor; oyuncu kodu klavyedekiyle aynı yoldan çalışıyor.

Elenen yollar:

- **Godot'nun `TouchScreenButton` düğümleri:** Parmağın düğmeden düğmeye
  kaymasını ve joystick'i kendisi vermiyor. Yine özel kod gerekiyor.
- **Hazır joystick eklentisi:** İndirme gerektiriyor, mevcut parmak izleme
  ile çakışıyor.

## Tasarım

### Sol el: joystick ya da yön tuşları

**Seçim:** Proje ayarı `grimcore/touch_move_style`. Değeri `"joystick"`
(varsayılan, Grimvalor gibi) ya da `"dpad"`. 2. adımda Ayarlar'a taşınıyor.

**Joystick:** Yüzen bir joystick.
- **Bölge:** Ekranın sol %40'ı ve alt %65'i.
- **Taban:** Bölgeye dokunulan yerde belirir (yarıçap 90). Topuz parmağı
  izler, tabanın dışına çıkmaz (yarıçap 40).
- **Ölü bölge:** Yatay sapma yarıçapın %25'ini geçince `move_left` ya da
  `move_right` basılır, ölü bölgeye dönünce bırakılır.
- **Dikey sapma:** Yok sayılır.
- **Boşta:** Parmak kalkınca taban varsayılan yerine (sol alt) soluk olarak
  döner.

**Yön tuşları:** Bugünkü iki düğme. Yazı yerine çizilmiş üçgenler kullanılıyor.

**Konum:** Düğme ve joystick konumları tek bir tablodan (`LAYOUT`) geliyor.
2. adımdaki düzenleme ekranı bu tabloyu kayıtlı değerlerle ezecek.

### Sağ el kümesi (sağ alt köşe)

1152×648 tabanında, köşeye yaslı bir yay. Yarıçaplar bugünkünden küçük.

| Düğme | Yarıçap | Köşeden (x, y) |
|---|---|---|
| Saldır | 70 | (105, 105) |
| Zıpla | 54 | (250, 80) |
| Dash | 48 | (235, 205) |
| Yan el | 48 | (100, 240) |
| İksir | 40 | (330, 180) |

**Sağ üst:** Menü (pause) köşede. Çanta, 2. adıma kadar onun solunda, araları
geniş. İksir artık burada değil.

**Ayrı Etkileşim düğmesi kalkıyor.**

**Görünüm:** Dolgu saydamlığı 0.14'ten 0.10'a, kenar çizgisi 0.55'ten
0.45'e iniyor. Basılınca bugünkü gibi parlıyor.

**Yazılar:** Kısa. "Saldır", "Zıpla", "Dash", "Yan el", "İksir", "II".
Hepsi yazı tipinde olan karakterler.

### Saldır düğmesinin etkileşimi üstlenmesi

- `Interactable`'a `func touch_label() -> String` ekleniyor:
  - sandık: "Aç"
  - tapınak: "Tapınak"
  - tezgâh: "Dükkân"
- **Düğme ne zaman etkileşime girer:** Oyuncu `can_interact()` olan bir
  etkileşim alanının içindeyse ve yakında düşman yoksa. "Yakında düşman
  yok" şu demek: `enemies` grubunda, canlı olup oyuncuya yatayda 320,
  dikeyde 200 pikselden yakın düşman yok.
- **O zaman:** Saldır düğmesinin yazısı `touch_label()` olur. Dokunmak
  `attack` yerine `interact` eylemini basar.
- **Değilse:** Saldır vurur.
- **Basılı parmak:** Düğmeye basıldığı an hangi eylemi bastıysa parmak
  kalkana kadar o eylemi tutar. Yarıda değişmez.
- **Klavye değişmiyor:** E etkileşim, J/X saldırı.

### Klavye yazıları

- **Ortak yardımcı:** `TouchControls.is_touch_device() -> bool` (static).
  Dokunmatik ekran varsa ya da `force_touch_controls` açıksa true. Bugünkü
  `visible_on_this_device()` mantığı buraya taşınıyor.
- **Etkileşim yazısı:** `Interactable.prompt_text()` artık tuşsuz metin
  döndürüyor ("Aç", "Tapınak", "Dükkân"). `refresh_prompt()` yalnızca
  dokunmatik olmayan cihazda başına "[E] " ekliyor. Telefonda yazı
  "Tapınak" oluyor; Saldır düğmesinin yazısı da aynı anda değişiyor.
- **Envanter ipucu satırı:**
  - Telefonda: "Eşyaya dokun: kuşan · çıkar    Siluette yuvaya dokun: süz".
  - Bilgisayarda: bugünkü satır, okların yerine "yukarı/aşağı" yazıyor.
- **Pause:** "Tuşlar" düğmesi telefonda gizli. Bilgisayardaki tuş listesinde
  "← →" yerine "sol/sağ ok" yazıyor.

### Yazı tipinde olmayan karakterler

Yerleşik yazı tipinde ◀ ▶ ● ◈ → ↑ ↓ ← yok. Bilgisayarda Windows'un
yazı tiplerinden geliyorlardı, web'de ve büyük ihtimalle telefonda boş kutu.

| Bugün | Yerine |
|---|---|
| ● (altın) | "altın" |
| ◈ (ruh) | "ruh" |
| → (değer okları, portal yazıları) | "›" |
| ↑↓ ← → (ipuçları) | kelime |
| ◀ ▶ (dokunmatik oklar) | çizilmiş üçgen |

HUD'daki altın ve ruh simgeleri zaten doku, değişmiyor.

**Test:** Bütün arayüz sahnelerindeki (HUD, Tapınak, Dükkân, Envanter,
Pause, dokunmatik, ana menü) ve dünya nesnelerinin yazılarındaki her
karakter `ThemeDB.fallback_font.has_char()` ile kontrol ediliyor. Kapsamı:
Label, Button ve TouchVisual metinleri; `prompt_text()`; `touch_label()`;
portal ve kısım etiketleri.

### Dash

- `dash_state.gd`: Tek süre var. `dash_duration` 0.10 (≈62 piksel). Basılı
  tutmanın etkisi yok.
- `player.gd`: `dash_short_duration` ve `dash_long_duration` gidiyor,
  `dash_duration` geri geliyor.
- Bekleme süresi bugünkü 0.6 saniye kalıyor (benim kararım; bölünmeden
  önce 0.45'ti).

### Dükkân satırı seçimi

`ShopRow`'a dokunmak ya da tıklamak (satırın herhangi bir yeri) `focused`
sinyalini yayıyor, ayrıntı paneli o eşyayı gösteriyor. Düğmeye basmak
bugünkü gibi alır ya da satar.

## Test edilecekler

- **Joystick:**
  - Bölgeye dokunup sağa sürükleyince `move_right` basılı.
  - Ölü bölgeye dönünce bırakılıyor.
  - Sola geçince sağ bırakılıp sol basılıyor.
  - Parmak kalkınca hepsi bırakılıyor.
  - Dikey sapma bir şey basmıyor.
  - Bölge dışındaki dokunuş joystick açmıyor.
- **Yön tuşu modu:** Ayar `"dpad"` iken iki düğme var, joystick yok.
- **Düğme düzeni:**
  - Sağ el düğmeleri ve Menü var.
  - Etkileşim düğmesi yok.
  - Düğmeler birbiriyle ve HUD ile çakışmıyor.
  - En küçük düğmenin çapı 80 pikselden küçük değil.
  - İksir ile Menü/Çanta arası en az 150 piksel.
- **Saldır ve etkileşim:**
  - Sandığın önünde, düşman yokken: Saldır yazısı "Aç", dokunmak sandığı
    açıyor, vurmuyor.
  - Düşman yakınken: Saldır vuruyor.
  - Basılı parmak, düşman yaklaşsa bile ilk eylemini tutuyor.
- **Yazılar:**
  - Telefonda tapınak yazısı "Tapınak", bilgisayarda "[E] Tapınak".
  - Envanter ipucu telefonda tuşsuz.
  - Pause'ta "Tuşlar" telefonda gizli.
- **Yazı tipi:** Arayüzdeki bütün metinlerde yazı tipinde olmayan karakter
  yok.
- **Dash:** Bas-bırak ≈62 piksel. Basılı tutmak da ≈62 piksel (aynı mesafe).
  Tamponlanmış basma da aynı.
- **Dükkân:** Parası yetmeyen bir eşyanın satırına dokununca ayrıntı o eşyayı
  gösteriyor.
- **Görüntü:** Web sürümünde telefon boyutunda (740×360) ekran görüntüleri:
  - kamp;
  - 1-1;
  - tapınak önünde Saldır'ın "Tapınak" yazısı;
  - joystick basılıyken.

## Builder'a bırakılanlar (benim kararlarım)

- Joystick bölgesinin ölçüleri, yarıçaplar, ölü bölge.
- Sağ el kümesinin yay şeklindeki tam yerleşimi.
- "Yakında düşman" mesafeleri (320 / 200 piksel).
- Dash bekleme süresinin 0.6'da kalması.
- Saydamlık değerleri.
