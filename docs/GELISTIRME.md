# Grimcore — geliştirici rehberi

Oyunun İngilizce tanıtımı [README.md](../README.md)'de. Bu belge Türkçe
geliştirici notları: özellikler, tuşlar, test paketleri, yapı, ayar
yapılacak yerler ve veri üreticileri.

Godot 4.7 ile yapılmış, telefon ve tarayıcı için 2D piksel aksiyon-platform
oyunu. Üç bölge, 12 kısım, 3 boss; kısa bir hikaye, eğitim bölümü,
tapınaklarda gelişme, eşya ve ganimet.

**Hikaye (Kara Çekirdek):** Kor tarikatı yüz yıl karanlığı yaktı. Sonra
krallığın altında Kara Çekirdek uyandı: ölüleri kemiğe, yananları küle
çeviren lanetli bir taş. Tarikatın son şövalyesi iner; Mahzen Bekçisi
kapıyı tutar, Boğulmuş Kral şehrini çekirdeği saklamak için suya gömmüştür,
Kül Lordu onu besler.

- **Yeni oyun akışı:** beş hikaye kartı (atlanabilir), ardından **eğitim
  bölümü** (yürü, zıpla, çift zıplama, zıplama + dash ile çukur, kuklaya
  kombo, ok atardan kaçma, iksir; telefonda dokunmatik, bilgisayarda
  klavye tabelaları; "Eğitimi atla"), sonra kamp.
- **Hikaye anlatımı** (`Story` autoload, metin `scripts/story/story_text.gd`):
  her bölgeye ilk girişte başlık, boss uyanınca ve düşünce altyazı gibi
  bir söz, son boss'tan sonra kapanış kartları. Her biri bir kez.
- **Jenerik** (ana menü › Jenerik): bütün yapımcılar; ayrıntı
  [CREDITS.md](../CREDITS.md).

- Akıcı koşma, zıplama, **çift zıplama**, **dash** (bas: kısa, basılı tut: uzun)
- Peş peşe **3 vuruşluk kılıç kombosu**. Hitbox animasyonun doğru karesinde
  açılıp kapanıyor. Karakter vururken öne atılmıyor, her vuruşta milimlik bir adım atıyor.
- **Ruh ve altın**: tapınağa dokununca hemen dinlenilir (kayıt, can,
  iksir; kısım yeniden yüklenir), ardından **Tapınak menüsü** açılır (stat
  yükseltme: can, hasar, kritik, iksir; ruh yetmezse düğme kapalı),
  yanındaki tüccar tezgâhında **Dükkân menüsü** (altınla satın al, sat;
  alınan eşya yuvası boşsa hemen kuşanılıyor)
- **32 eşya, beş nadirlik** (sıradan, nadir, özel, epik, efsanevi; menüde
  renkli): 1 silah + 1 zırh + 2 aksesuar + 1 yan el. Can çalma, zırh delme,
  saldırı hızı, zırh, **yakma, zehirleme, yanma ve zehir direnci**, ruh
  kazancı verebiliyorlar; değerler düz toplanıyor ve her statın bir tavanı
  var. **Envanter menüsünden** kuşanılıyor, tezgâhta satılıyor. Efsaneviler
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
  **ganimetindeki** her eşya nadirliğinin şansıyla düşüyor (sıradan %40,
  nadir %30, özel %20, epik %8, efsanevi %2). Vurulan oyuncu savrulur ve
  kısa süre dokunulmaz olur.
- **Bölgeler kısımlara bölünmüş**: üç bölge, her biri dört kısım; kısımlar
  ayrı sahneler, aralarında **portal** ve kararan ekran. Ara kısımlar
  ~6, boss kısmı ~4 dakika (ölçümle düzeltilmiş tahmin). **Her kısmın
  başında, ortasında ve sonuna yakın birer tapınak** (37 tapınak, hepsinde
  küçük bir pazar), 513 sıradan düşman. Parçaların sayıları ve sırası her
  kısımda farklı: harita kendini tekrar etmiyor.
- **Kilitli arenalar**: her kısımda 2; girince iki yan kapanır, içerideki
  düşmanlar ölünce açılır. Kısmın çıkış portalı ikisi de temizlenince
  açılır ve bir daha kapanmaz.
- **Sapaklar**: her kısımda 3 (yukarı oda, aşağı mağara); içlerinde eşya
  veren sandıklar.
- **Devriye ve menzilli düşmanlar**: bazı düşmanlar kendi alanında gezip
  duruyor; her bölgede bir menzilli tür (Kemik Okçu, Zıpkıncı, Kül
  Büyücüsü) mesafe koruyup uyararak atıyor, mermisi kalkanla karşılanıyor.
- **Tuzaklar**: kurukafalı heykellerden püsküren alev, kısmı boydan boya
  geçen oklar, zehirli su, uçurumlar, düşen ve hareketli platformlar,
  sallanan bıçaklar (kalkan durdurmuyor), ezen tavanlar. Hepsinin önceden
  bir uyarısı var (heykelin ağzı ve ok atar parlıyor, tavan titriyor).
- **Ana menü ve oyun menüsü**: Devam et, Yeni oyun (eski kayıt yedeğe
  taşınır), Jenerik. Oyun içinde tek menü: Envanter, Harita, Ayarlar, Oyun (Devam,
  Ana menü, Çıkış) başlıkları, yana kaydırarak ya da ‹ › ile.
- **Ayarlar**: joystick ya da yön tuşu, tuş boyutu ve saydamlığı, tuşları
  sürükleyerek yer değiştirme, ses, kalite (30 / 60 FPS / sınırsız), menü
  yazı boyutu. `user://settings.json`'da, kayıttan ayrı.
- **Harita**: gezilen parçalar ve sapaklar açılır; tapınaklar, kilitli
  arenalar ve oyuncunun yeri işaretli.
- **Canlı HUD** (`scenes/ui/hud.tscn`): kırmızı can barı (TextureProgressBar;
  hasar izi geç yetişir), iksir şişeleri, sayarak değişen altın ve ruh, kısım
  saati. Yalnızca sinyallerle güncelleniyor, animasyonlar Tween. Ekranda
  başka bir şey yok.
- **Siluetli envanter**: karakterin üstünde beş yuva, yuvaya dokununca
  ona uyan eşyalar; yanında bütün statlar.
- **Vuruş hissi** (`scenes/feel/game_feel.tscn`): oyuncunun vuruşunda bütün
  dünya kısa süre donuyor (0.04 sn; 3. vuruşta 0.06, kritikte 0.07),
  kamera sarsılıyor (hasar alınca daha belirgin), düşmanın üstünde yukarı
  süzülen hasar sayısı (kritik büyük ve altın), vuruşta kıvılcım, dash ve
  inişte toz, ölen düşmanda dağılma. Hepsi savaş koduna dokunmadan
  sinyallerden besleniyor.
- **Ses** (`AudioManager`): savurma, darbe, kritik, hasar alma, dash,
  zıplama, iniş, ölüm, menü tıklaması; kalkan, mükemmel kalkan, atış, iksir,
  sandık, dinlenme, portal, arena kapısı, tuzak, boss kükremesi, oyuncu
  ölümü, satın alma, yükseltme. Perde her seferinde 0.9–1.1.
  `audio/sfx/<ad>.ogg` ya da `.wav` konunca o çalıyor; yoksa kodla
  üretilmiş yer tutucu ses.
- **Atmosfer** (`Atmosphere`): bölgeye göre karanlık ortam tonu, oyuncunun
  etrafında sıcak ışık, tapınaklarda mavi, portallarda mor ışık; üç
  katmanlı paralaks (uzak siluet, sütunlar, sis) ve havada süzülen
  toz/kabarcık/kül. Ekran dışındaki ışıklar kapanıyor; kalite ayarı
  (Pil tasarrufu) ışığı ve parçacığı azaltıyor. Görünüşler
  `data/looks/*.tres`'te, gerçek görseller için [ASSETS_GUIDE.md](../ASSETS_GUIDE.md).
- **Piksel karakterler**: oyuncu Fire Knight, her düşmanın ve bossun kendi
  animasyonlu görseli (duruş, yürüme, saldırı, hasar, ölüm; saldırı karesi
  olmayan iki yaratıkta saldırı hareketle gösteriliyor), düşman mermileri ve
  Kenney sesleri. Kaynaklar ve lisanslar [CREDITS.md](../CREDITS.md). İki
  bossun görselleri `art/_ozel/` klasöründe; lisansları yeniden dağıtımı
  yasaklıyor, depoyu paylaşmadan önce CREDITS.md'deki nota bakın.
- **Dünya görselleri ve müzik**: taş zemin ve bölgeye göre Gothicvania arka
  planları (uzak, orta, sis), sandık, portal, tapınak kristali, tüccarlı
  tezgâh, kamp kuklaları, tuzak görselleri, vuruş kıvılcımı, eşya ve tuş
  ikonları, Kenney menü teması, Pixeloid ve Vyaz yazı tipleri; kamp/menü,
  bölge ve boss müzikleri (yumuşak geçişli). Hepsi [CREDITS.md](../CREDITS.md)'de.
- Hepsi spagetti değil, **girdi kuyruklu bir durum makinesi** üzerinde.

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
| `test.cmd` | sekiz test paketini ekransız çalıştırır |

Editörden oynamak için `project.godot`'ı aç ve F5. Ana sahne ana menü
(`scenes/ui/main_menu.tscn`); kamp `scenes/levels/test_arena.tscn`, eğitim
`scenes/levels/tutorial.tscn`.

| Tuş | İş |
|---|---|
| `A` / `D` · `←` `→` | hareket |
| `Space` / `K` | zıpla; havada tekrar basınca çift zıplama |
| `Shift` / `L` | dash (tek uzunluk, ~62 piksel) |
| `J` / `X` | saldır; peş peşe bas ya da basılı tut, 3'lü kombo |
| `C` / `U` | yan el: menzilli atış, ya da basılı tut: kalkan |
| `Q` / `H` | iksir iç |
| `E` / `↑` | tapınakta dinlen (sonra yükseltme menüsü), tezgâhta Dükkân, sandık aç |
| `I` / `Tab` | oyun menüsü, Envanter başlığında |
| `Esc` | oyun menüsü (açık bir menüyü kapatır); menüde ← → başlık |

Menüler (Envanter, Tapınak, Dükkân) açıkken oyun duruyor; aynı anda biri
açık olabiliyor. **Envanter**: `↑` `↓` seç, `Enter` / `E` kuşan-çıkar, `Esc`
kapat. **Tapınak** (tapınakta `E`): odak Dinlen'de, `Enter` dinlendirir;
her stat'ın Yükselt düğmesi ruh yetmezse kapalı. **Dükkân** (tapınağın
yanındaki tezgâhta `E`): Satın al ve Sat sekmeleri; satış alış fiyatının
yarısına, kuşanılmış son kopya satılmaz. Fare de çalışıyor. Envanterde soldaki
siluette bir yuvaya tıklayınca liste o yuvaya uyanlara süzülüyor; birini
seçmek o yuvaya kuşanıyor.

Dünya:
- **Kamp:** başlangıç tapınağı ve dükkânı, iki kukla (sağdaki zırhsız,
  soldaki platformdaki zırhlı; ölmüyorlar ama canları bitince ruh ve altın
  veriyorlar, yanma ve zehir onlarda da işliyor), iki sandık, diken. Sağ
  uçtaki **portal** 1. bölgeye açılıyor.
- **1. Unutulmuş Mahzen** (1-1 … 1-4): Kemik Asker, Mağara Sıçanı (zehirli)
  ve Kemik Okçu, 1-4'ün sonunda **Mahzen Bekçisi**.
- **2. Batık Kale** (2-1 … 2-4): 2-1'de dükkân, Paslı Şövalye, Batık Ruh ve
  Zıpkıncı, 2-2'de yüksekte efsanevi Fırtına Yayı'nın sandığı, sonda
  **Boğulmuş Kral**.
- **3. Kül Tapınağı** (3-1 … 3-4): 3-1'de dükkân, Kül Muhafızı, Alev Cini
  (yakıcı) ve Kül Büyücüsü (ateş topu), 3-3'te yüksekte efsanevi Ejder
  Dişi'nin sandığı, sonda **Kül Lordu**.

Her kısmın başında, portalın önündeki güvenli düzlükten hemen sonra bir
tapınak var: ölünce o kısmın başından devam edersin.

Kısmın iki ucunda portal var: içine yürüyünce ekran kararıyor ve sonraki
(ya da önceki) kısım açılıyor. Portaldan geçmek kaydetmiyor; ölünce son
dinlendiğin tapınağa dönersin. Boss kısmının çıkış portalı boss kesilene
kadar kapalı. 2. kısımlar tuzak ağırlıklı.

Boss'lar savrulmaz; saldırı hazırlığını (geriye çekilme, kılıç kaldırma)
görünce kaç ya da kalkanı kaldır, vuruştan sonra vur. Bölüm sonu boss'u ölünce bölüm tamamlanır; dinlenince dönmez,
oyunu yeniden açınca döner.

Çukura düşersen canının %10'unu kaybedip son sağlam zemine dönersin. Zehirli
suda yavaşlarsın ve zehirlenirsin; çift zıplamayla çıkılıyor.

Her kısımdan çıkarken `godot.log`'a bir satır yazılıyor:
`[Kısım] 1-2: 11:42, ölüm 1, öldürülen 17` (pause'da saat durur). Kısım
süreleri buna göre ayarlanıyor: tahmin formülü, 1-1'in ölçülen tam geçişine
göre 0.45 katsayısıyla düzeltildi.

Hitbox'ları görmek için editörde **Debug → Visible Collision Shapes**.

## Telefon (Android)

```
export_apk.cmd
```

`build\grimcore-debug.apk` üretir: hata ayıklama imzalı, arm64, Android 7.0
ve üstü, yatay ekran. Telefonda "bilinmeyen kaynaklardan yükleme" izni
gerekiyor; telefon USB hata ayıklamayla bağlıysa
`adb install -r build\grimcore-debug.apk`. Godot'nun Android ayarları (JDK,
SDK, `~/.android/debug.keystore`) düzenleyici ayarlarında. Ön ayar
`export_presets.template.cfg`; asıl `export_presets.cfg` git dışında (ileride
sürüm imzasının parolası girebilir). Play Store için ayrı bir sürüm imzası
gerekiyor.

Telefonda ekranda dokunmatik kontroller var:
- **Sol el:** yüzen joystick (ekranın sol tarafında dokunulan yerde belirir)
  ya da iki yön tuşu (Menü › Ayarlar).
- **Sağ alt:** Saldır (köşede, en büyük), Zıpla, Dash, Yan el, İksir.
  Sandık, tapınak ya da tezgâhın önünde ve yakında düşman yokken Saldır'ın
  yazısı "Aç" / "Tapınak" / "Dükkân" olur ve etkileşime girer.
- **Sağ üst:** Menü.
- Tuşların boyutu, saydamlığı ve yerleri Menü › Ayarlar'dan değişiyor
  ("Düzeni düzenle": tuşu sürükle, Kaydet).

Telefonda hiçbir yerde klavye tuşu yazmaz ("[E]" yok, Oyun başlığında
Tuşlar gizli). Geri tuşu açık menüyü kapatır, yoksa oyun menüsünü açar
(oyunu kapatmaz). Masaüstünde düğmeleri görmek için proje ayarı
`grimcore/force_touch_controls`. Tarayıcıda denemek için `export_web.cmd`,
sonra `python -m http.server 8060 -d build\web`.

## Geliştirici konsolu (geçici)

Herkese açmadan önceki liste: [yayin-oncesi.md](yayin-oncesi.md).

Geliştirme sürecinde denemek için şifreli bir hile konsolu var
(`scripts/dev/dev_console.gd`, autoload `DevConsole`).

- **Açma:** telefonda HUD'daki zamanlayıcıya ya da menünün Oyun
  başlığındaki "GRIMCORE" yazısına 2 saniye içinde 5 kez dokun,
  bilgisayarda ` ya da F12. Şifre sorulur; doğru şifre o açılış boyunca
  hatırlanır. Açıkken oyun durur.
- **Komutlar** (düğme ya da yazı): `god` ölümsüzlük, `potions` sınırsız
  iksir, `heal` tam can, `souls N`, `gold N`, `go 1-2` / `go kamp` /
  `go egitim` oraya git, `ileri` / `geri` kısımda 1500 piksel atla, `boss`
  boss'un önüne ışınlan, `fps` göstergesi. Işınlanma için her kısmın ayrı
  düğmesi var.
- Şifre şimdilik `1123` (kodda yalnızca SHA-256 karması var). Konsol final
  sürümden önce kaldırılacak.
- Hileyle alınan ruh ve altın kayda yazılır (kalıcıdır).

### Yayından önce

Konsolu kaldırmak için:

1. `scripts/dev/` klasörünü sil.
2. `project.godot`'taki `DevConsole=` satırını sil.
3. `scripts/core/game_state.gd`'de `## GELİŞTİRME` ile işaretli
   `dev_invulnerable` ve `dev_infinite_potions` alanlarını ve kontrollerini
   sil.
4. `tests/world_test.gd`'deki `_test_dev_console` testini sil.
5. İstersen `UiEvents.hud_timer_tapped` ve HUD'daki dokunma kancasını da
   sil (zararsız).

## Kayıt

Kayıt `%APPDATA%\Godot\app_userdata\Grimcore\saves\` altında, iki JSON
dosyası. Can ve iksirler kayda yazılmıyor: tapınakta dinlenince, ölünce ve oyun
açılınca doluyorlar.

| Dosya | Ne zaman yazılır | İçinde |
|---|---|---|
| `ledger.json` | değiştiği an | ruh, altın, stat seviyeleri, envanter, kuşanılanlar, açılan sandıklar, boss'ların ilk kesilişi, bölüm |
| `checkpoint.json` | tapınakta dinlenince | son tapınak ve sahnesi (eski kayıtlarda tapınak, `data/world/shrine_index.tres` ile doğru kısma yönleniyor) |

Sıfırdan başlamak için o klasörü sil. Testler gerçek kayda dokunmuyor,
kendi `test_saves\` klasörlerini kullanıyorlar.

## Test

```
test.cmd
```

Sekiz paket var (668 kontrol), hepsi ekransız çalışıyor. Çalıştırıcı (`test.ps1`) önce
projeyi içe aktarıyor (yeni `class_name`'ler derlensin), her paket için bir
zaman aşımı tutuyor ve çıktıda "N kontrol, 0 kaldı" satırını şart koşuyor:
derlenemeyen bir test dosyası takılmak yerine "kaldı" sayılıyor. Çalışma
anındaki bir `SCRIPT ERROR` da paketi düşürüyor. Tek paket için:
`powershell -File test.ps1 -Only world_test`.

- **`tests/story_test.tscn`** (38 kontrol): **hikaye kartları** (dokunuşla geçme, yazı belirirken atlanmama, Atla, tam ekran), **yeni oyun akışı** (giriş › eğitim › kamp, müzik), **bölge başlığı ve boss sözleri** (bir kez, altyazı konumu, son kartları oyunu durdurup devam ettiriyor), **eğitim bölümü** (tabelalar, kukla, ok atar, çıkış; koşup zıplayıp havada dash ile çukuru gerçekten geçmek), **jenerik** (CC-BY yapımcıları), **ikinci asset turu** (tezgâh, kukla, ok atar, zehirli su, kemik ok, menü teması) ve **yeni sesler**.
- **`tests/skin_test.tscn`** (43 kontrol): **katalog** (dosyalar, kare sayıları, her düşmanın görünüşü, paylaşılan kareler, ekrandaki boy), **oyuncu** (görsel, gizli çokgenler, duruş, saldırının süreye sığması, dash, hasar, dönme), **düşmanlar** (iskelet, tonlu okçu, yürüme, saldırı, ölüm, özel klasörsüz boss, görünüşsüz düşman), **mermiler** (ateş topu).
- **`tests/visual_test.tscn`** (37 kontrol): **bölge görünüşleri** (sahneden seçim, ton aralığı, dokuların üretimi, hızı, önbelleği, dikişsizliği), **atmosfer katmanları** (ton, arkada ve ışıksız üç paralaks, kaydırma sırası, kameraya bağlı parçacıklar, tekrar uygulama, kalite), **ışıklar** (oyuncu, tapınak, portal, tek doku, ekran dışında kapanma, titreşim, pil tasarrufu), **gerçek kısım** (1-1'de en fazla 4 açık ışık), **efekt katmanı**, **fps göstergesi**.
- **`tests/feel_test.tscn`** (46 kontrol): **olay kanalı** (düşmana vuruş, kritik ve ağır vuruş, hasar alma, ölüm, dash, zıplama, iniş, savurma; olay hasar hesaplandıktan sonra), **dünya donması** (süreler, bütün dünya donup geri akıyor, çifte donma yok, düşmanın vuruşu ve duraklatılmış oyun dondurmuyor), **kamera sarsıntısı** (sarsılıp yerine dönme, güç sırası), **hasar sayıları** (konum, kritik büyük ve altın, süzülme, silinme), **parçacıklar** (kıvılcım, toz, dağılma, tek atım, silinme), **AudioManager** (yer tutucu sesler, perde aralığı, SFX kanalı, 30 ms kuralı, duraklatılmışken çalma, düğme tıklaması, olay sesleri).
- **`tests/smoke_test.tscn`** (60 kontrol): hareket, kombo, isabet, savrulma, vururken milimlik adım (öne atılmamak), tapınakta E ile hemen dinlenme ve ardından menü,
  çukura düşüp canın %10'unu kaybederek son sağlam zemine dönmek; **girdi kuyruğunun** pencereden önce basılan saldırıyı
  bağlaması (kuyruk kapalıyken bağlamadığı da kontrol ediliyor), can çalma,
  en yüksek saldırı hızında üç vuruşun da isabet etmesi, hit stop'un saldırı
  hızını sıfırlamaması, dikende ölüp %30 ruh kaybetmek, iksir içmek,
  gerçek tapınakta `E` ile dinlenip can ve iksirin dolması.
- **`tests/enemy_test.tscn`** (61 kontrol): fark etme, kovalama, **devriye** (oyuncu yokken gezme, alanda ve platformda kalma, kovalayıp geri dönme), **menzilli düşman** (mesafe, uyarı, mermi, kalkan, duvar arkasına atmama, ateş topu), uyarı
  süresinin gerçekten beklenmesi, vuruşun hasarı, oyuncunun savrulması ve
  dokunulmazlığı, **vuruşun düşmanın saldırısını kesmemesi**, boss'un
  savrulmaması, ölüm ödülü, geçici düşmanın dinlenince / boss'un hiç geri
  gelmemesi, boss'un dinlenince dönmeyip açılışta dönmesi, ölümünün iksir
  doldurmaması, uçurum kenarında
  durmak; **ok, bıçak yelpazesi ve delen arbalet cıvatası**; **boss'un ilk
  ve tekrar ödülü, ganimeti** (ilk kesilişte özel eşya garanti, tekrarda
  nadirliğinin şansıyla; sahip olunan eşya da düşebiliyor); düşmanda **yanma ve zehir**, Alev Cini'nin bağışıklığı;
  **kalkan** (tam zamanında blok, gerçek düşmana karşı önden yarı blok,
  arkadan blok yok); oyuncuda **zırh, zehir ve zehir direnci**.
- **`tests/rpg_test.tscn`** (218 kontrol): **eşya kataloğu** (her yuvada
  seçenek, nadirlik kuralları, fiyat sırası, efsanevilerin satılmaması, her
  eşyanın elde edilebilmesi), **ganimet oranları** (10 000 zarda tablonun
  ±%1'i), **harita** (kamp ve 12 kısım: yol geçilebilir, kimlikler tekil,
  portal hedefleri gerçek, boss çıkışı bölüm istiyor, tapınak dizini, eski
  sandık ve boss kimlikleri), **kısım süresi** (ara kısımlar 9–16, boss
  kısmı 6–12 dakika, orantılı, her kısımda tuzak ve düşman arenası),
  yan elde kalkan ya da menzilli, zırh yuvası, eski kaydın yüklenmesi, ilk
  açılışta Demir Kılıç, **envanter menüsü** (kuşanma, silahın
  çıkarılmaması, tek sekme, başka menü açıkken açılmaması), **Tapınak
  menüsü** (satırlar, ruhla açılıp kapanan düğmeler, tavan, Dinlen),
  **Dükkân menüsü** (Al/Sat, çift dokunuşta tek alım, boş yuvaya kuşanma,
  ayrıntıda yuva durumu), satın almanın tezgâh şartı, **iksirler ve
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
- **`tests/world_test.tscn`** (165 kontrol): **bıçak kalkanı geçiyor**, **düşen platformdan düşme** (son sabit zemine dönüş), **kilitli arena ve kısım çıkışı** (kapanma, açılma, kalıcılık, arenada ölme, eski kayıt), **küçük düzeltmeler** (kukla, sahne geçişi kuyruğu, uzak düşmanlar), **ayarlar** (dosya, bozuk dosya, kırpma, kalite, ses, tuş boyutu), **tuş düzenleyici**, **oyun menüsü** (başlıklar, tek menü, geri tuşu, yazı ölçeği, konsol), **Ayarlar başlığı**, **harita** (keşif bayrakları, sapak, çizim, yeni oyun), **harita geometrisi** (zehirli su basılan zemine taşmıyor, platformdaki her düşman platformunda devriye geziyor), **geliştirici konsolu** (5 dokunuş, şifre, komutlar), **tek uzunlukta dash** (basılı tutmak uzatmıyor), **yazı tipi** (hiçbir arayüz ve dünya yazısında yazı tipinde olmayan karakter yok), **telefon yazıları** (tuşsuz bilgi yazısı, envanter ipucu, gizli Tuşlar), **joystick** (yön, ölü bölge, bırakma, Saldır'a kayan parmak, oyun durunca bırakma), **Saldır'ın etkileşimi** (sandıkta "Aç", düşman yakınken vurma, ölü düşman, basılı parmak), **pause** (oyun ve saat duruyor, envanterde ve portalda açılmıyor), **menü tabanı** (tek menü, Esc ve geri tuşu menüyü kapatıyor, pause açmıyor), **olay kanalı** ve **tezgâh** (E dükkân isteğini stokla yayıyor), **sahnelerde arayüz** (13 sahnede menüler, tezgâhlar tuzakla çakışmıyor), **HUD** (sahne, TextureProgressBar, `_process` yok, can izi, sayaçlar oyun dururken de, maks. can, saat, olay satırı), **portal** (içine yürüyünce
  yolculuk, varış portalının geri fırlatmaması, geçişte kilit,
  dokunulmazlık ve yanma/zehir tikinin işlememesi, hiçbir şey yazmaması, öldürülen düşmanın geri gelmemesi,
  kapalı boss çıkışı), eski kontrol noktasının doğru kısma yönlenmesi, kısım
  saati satırı; **tuzaklar** (ateş uyarıdan sonra yakıyor, ok 1200 pikseli
  geçip vuruyor, kalkan oku karşılıyor, ezen tavan savuruyor, bıçak ortada
  vuruyor, tuzak hasarı bölgeyle artıyor); **ortam** (zehirli su yavaşlatıp
  zehirliyor, Panzehir Muskası süzüyor, düşen platform düşüp geri geliyor
  ama oyuncunun içine doğmuyor, hareketli platform taşıyor).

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
| Sandık içeriği, dükkân stoku | `tools/gen_sections.py` (`CHESTS`, `SHOPS`), kamp için `tools/gen_map.py` |
| Kısımların içeriği ve uzunluğu | `tools/gen_sections.py` (parçalar, havuzlar, `TARGET_MID` / `TARGET_BOSS`) |
| Tuzakların süresi ve hasarı | `scripts/traps/*.gd` varsayılanları; bölge hasarı `data/zones/zone_*.tres` → `trap_damage` |
| Ganimet düşme oranları | `data/loot_table.tres` |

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
  world/              tapınak, tüccar tezgâhı, sandık, portal, tapınak dizini
  traps/              ateş heykeli, ok, ezen tavan, sallanan bıçak, zehirli su,
                      düşen ve hareketli platform (TimedTrap, TrapDamage)
  ui/                 UiEvents, MenuPanel, HUD, Tapınak ve Dükkân menüsü,
                      oyun menüsü (Envanter, Harita, Ayarlar, Oyun), dokunmatik
  levels/             ölüm alanı, kısım saati, eğitim bölümü
  story/              hikaye metni, kartlar, Story autoload, giriş sahnesi
  feel/               FeelEvents, GameFeel, vuruş donması, sarsıntı, hasar
                      sayıları, parçacıklar, ses bağlantıları
  audio/              AudioManager, yer tutucu sesler
  visual/             Atmosphere, ZoneLook, paralaks dokuları, karakter ve
                      tuzak görselleri (SkinCatalog, SkinRig, TrapSkins)
data/                 stat tablosu, eşyalar, düşmanlar, bölgeler (.tres)
resources/            vuruşlar ve animasyonlar
scenes/               player, enemies, world, traps, levels (kamp), levels/zones (kısımlar)
tests/                sekiz test paketi, ortak TestKit, preview/ önizlemeleri
tools/                veri ve sahne üreticileri
```

Neden böyle:
- Hareket ve savaş çekirdeği: [docs/mimari.md](mimari.md)
- RPG, envanter ve kayıt: [docs/rpg-mimari.md](rpg-mimari.md)
- Yükseltme tablosu, eşyalar, fiyatlar, bölgeler: [docs/denge.md](denge.md)
- Düşmanlar: [docs/dusmanlar.md](dusmanlar.md)

## Durum

Godot 4.7.2'de içe aktarılıyor ve çalışıyor, hata yok. Sekiz test paketinin
668 kontrolü geçiyor. APK ve web derlemesi çalışıyor; birlikte oynarken
bulunan eksikler [docs/oyun-notlari.md](oyun-notlari.md)'de.

Görselleri incelemek için pencere açan önizlemeler (`tests/preview/`):
`section_tour` 12 kısmı ve boss'ları, `focus_shots` okçu, ok atar ve
heykeli, `story_shots` giriş, eğitim, menü ve kampı çekiyor:
`godot --path . res://tests/preview/section_tour.tscn -- <klasör>`.

Kısım süreleri şimdilik bir **tahmin** (`rpg_test`'teki formül); oyunda
ölçülen `[Kısım]` satırlarıyla ayarlanacak.

Henüz olmayanlar: daha uzun içerik (yeni bölgeler, düşman türleri ve
boss'lar), boss'a özel saldırı desenleri, kalkan için ayrı bir animasyon
(şimdilik kolda bir dikdörtgen), düşen/hareketli platformlara özel görsel,
iki yaratığın gerçek saldırı kareleri.
Ayrıntısı [docs/rpg-mimari.md](rpg-mimari.md) ve
[docs/dusmanlar.md](dusmanlar.md) sonunda.

## Veri üreticileri

Eşyalar, düşmanlar ve harita tablo halinde `tools/` altındaki Python
betiklerinde: `python tools/gen_items.py .` gibi, proje kökünü vererek
çalıştırılıyor ve `.tres` / `.tscn` dosyalarını baştan yazıyor.

| Betik | Yazdığı |
|---|---|
| `gen_items.py` | eşyalar ve katalog |
| `gen_map.py` | kamp |
| `gen_sections.py` | 12 kısım, tapınak dizini, `data/world/sections.json` |
| `gen_enemies.py` | düşmanlar ve bölgeler; düşman sayısını `sections.json`'dan okuyup düşman başına ödülü gelir hedefine göre ölçekliyor |
| `prepare_extra_assets.py` | indirilen paketlerden ikinci tur görsel ve sesleri hazırlar (kesme, saydamlaştırma, döşeme, okçu kareleri); paket klasörünü argüman alır |

Sıra önemli: önce `gen_sections.py`, sonra `gen_enemies.py`. Ortak `.tscn`
yazıcısı `tools/scene_kit.py`. Üretilen
dosyaları editörde elle düzenlemek de serbest; ama betiği yeniden
çalıştırmak elle yapılanı ezer.
