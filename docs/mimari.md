# Mimari

Bu belge **neden** böyle yazıldığını anlatıyor. Ne olduğunu kodun
kendisi söylüyor; burada yalnızca kolayca geri alınabilecek kararlar ve
kaçındığımız tuzaklar var.

## Amaç ve sınırlar

Hedef: Grimvalor ve Swordigo'nun hissini veren hareket ve kılıç
çekirdeği. Bu oyunlar 3B görünür ama tek düzlemde oynanır, bu yüzden
mekanik 2D (`CharacterBody2D`).

Kapsam dışı, bilinçli olarak: RPG sistemleri, envanter, düşman yapay
zekâsı, can/ölüm ekonomisi, ses, gerçek sanat. Kukla bile ölmüyor.

Başarısız sayılacağı yer: mekanik "doğru" çalışsa bile hareket ağır ya
da kombo gecikmeli hissediliyorsa. Bu yüzden akıcılık ayrıntıları
(tamponlar, coyote time, hit stop) en baştan içeride.

## Üç durum makinesi yaklaşımı ve seçilen

1. **`_physics_process` içinde tek `match` bloğu.** En hızlı yazılan,
   altı durumda spagettiye dönen yol. İstenmedi.
2. **Betik içi durumlar (`RefCounted`).** Hafif, test etmesi kolay, ama
   editörde görünmez ve her durum kendi sayılarını Inspector'da
   taşıyamaz.
3. **Düğüm tabanlı durumlar — seçilen.** Her durum `StateMachine`
   altında bir `Node`. Editörde görünür, Godot'nun kendi araçlarıyla
   (sinyal, `@export`, sahne) uyumlu, yeni durum eklemek eski dosyalara
   dokunmayı gerektirmiyor.

## Üç kural

**Durumlar birbirini tanımaz.** Bir durum sadece hedefin *adını*
söyler (`transition_requested.emit(&"Dash", {})`); hangi düğüm olduğunu
`StateMachine` çözer. `Jump` içinde `FallState` diye bir şey geçmez.
Bunun bedeli: hedef adı yazım hatası çalışma anında yakalanır, derleme
anında değil. `StateMachine.transition_to` bu durumda `push_error`
atıyor.

**Ortak iş tek yerde.** Yerçekimi, yatay ivme, sürtünme, yön çevirme
`Player`'da. Durumlar "benim için yerçekimi şu çarpanla geçerli" der.
Aksi halde aynı yerçekimi satırı altı dosyada durur ve biri
güncellenmeyi kaçırır.

**Hitbox'ın tek sahibi var.** Yalnızca `Attack` durumu (ve dash'in
iptali) hitbox'ı açıp kapatır. İki yerden yönetilen bir hitbox, açık
kalıp dash sırasında hasar veren hitbox'tır.

## Zamanlama neden AnimationPlayer'da

Vuruşun **ne zaman** olduğu `resources/animations/player_anims.tres`
içindeki method track'lerinde; **ne kadar** olduğu
`resources/attacks/*.tres` içinde.

Method track'ler `Player` üzerindeki kancaları çağırıyor:

| Çağrı | İş |
|---|---|
| `anim_lunge()` | vuruş anında yatay hızı `lunge_speed`'e ayarlar (oyuncuda 0: öne atılmıyor, koşu kayması kesiliyor; düşmanlarda öne kayma) |
| `anim_hitbox_on()` / `anim_hitbox_off()` | kılıcın hasar penceresi |
| `anim_combo_window(bool)` | sonraki vuruşa bağlanma penceresi |

Bunun kazancı: animasyonu değiştirdiğinde zamanlama onunla kayıyor,
koda dönmen gerekmiyor. Bedeli: zamanlama iki yere dağılıyor, ve bir
animasyonu yeniden oluştururken method anahtarlarını da taşımayı
hatırlaman gerekiyor.

`AnimationPlayer.callback_mode_process` **PHYSICS**'e alındı
(varsayılan IDLE). Sebep: `anim_lunge` doğrudan `velocity`'ye yazıyor ve
hitbox penceresi fizik karelerinde ölçülüyor. IDLE'da kalsaydı vuruş
zamanlaması kare hızına göre kayardı — 144 Hz'de farklı, 30 Hz'de
farklı.

## Akıcılık nereden geliyor

Bu dört şey olmasa mekanik "doğru" ama sert hissedilir:

- **Coyote time** (0.10 s): kenardan düştükten sonra kısa süre zıplama
  hakkı açık kalır.
- **Zıplama tamponu** (0.12 s): yere inmeden hemen önce basılan zıplama
  yutulmaz, iniş anında tetiklenir. Tampon harcanmazsa duruyor, bu
  yüzden `Fall` durumunda önce hak kontrol edilip sonra tampon
  harcanıyor.
- **Saldırı tamponu** (0.20 s): kombo penceresi açılmadan hemen önce
  basmak da sayılır. Pencere kapandıktan sonra basmak sayılmaz — kombo
  böylece ritme bağlanıyor, tuş yığmaya değil.

Tamponlar artık `Player`'ın içinde değil, durum makinesinin
`InputQueue`'sunda; durumlar tuşları oradan okuyor. Neden taşındıkları ve
saldırı hızıyla ilişkileri: [rpg-mimari.md](rpg-mimari.md).
- **Hit stop**: Aşama 6'dan beri bütün dünya donuyor (`Engine.time_scale`
  0.05; 0.04 sn, 3. vuruşta 0.06, kritikte 0.07). Eskiden yalnızca oyuncu
  donuyordu; düşman akmaya devam edince darbe zayıf kalıyordu. Süre fizik
  karesiyle sayılıyor, menü açıkken (ağaç duraklatılmış) başlamıyor ve en
  fazla 0.07 sn sürdüğü için tween'leri fark edilir bozmuyor. Ayrıntı:
  "Vuruş hissi ve ses".

## Bilerek verilmiş kararlar

**Çift zıplama ayrı durum değil.** `Jump` içinde `msg["air"]` bayrağı ve
`air_jumps_left` sayacı. Ayrı durum yapmak aynı dosyanın neredeyse
birebir kopyası olurdu. `max_air_jumps = 2` yazmak üçlü zıplama veriyor,
kod değişmiyor.

**Üç vuruş tek durum.** `Attack` bir indeks tutuyor; vuruşlar arasındaki
fark koddan değil, `AttackData` kaynaklarından ve animasyonlardan
geliyor. Dördüncü vuruş = diziye bir `.tres` daha.

**Dash iptal edilemez, ama saldırıyı iptal eder.** Dash süresince
yerçekimi ve yatay kontrol kapalı: atılma bir taahhüt, keskinliği
buradan geliyor. Buna karşılık saldırının ortasında dash'e basmak
saldırıyı kesiyor — oyuncunun kaçış hakkı her zaman açık kalmalı.

**Animasyon bitişi anında geçiş yapılmıyor.** `animation_finished`
sinyali bir bayrak bırakıyor, geçiş bir sonraki fizik karesinde
oluyor. Böylece durum değişimi her zaman aynı, öngörülebilir anda
gerçekleşiyor.

## Kaçındığımız iki tuzak

**`area_entered` kullanmıyoruz.** İki sebeple, ve ikisi de yaygın:

1. Hitbox hedefle **zaten çakışırken** açılırsa `area_entered` hiç
   gelmez. Düşmana yapışıkken saldırınca vuruşun boşa gitmesi tam
   olarak budur.
2. Aynı alan tek bir vuruş içinde birden fazla sinyal üretebilir;
   3'lü komboda bu çift hasar olarak geri döner.

Yerine `Hitbox` penceresi açıkken her fizik karesinde
`get_overlapping_areas()` tarıyor ve `_already_hit` kümesinde olmayanı
vuruyor. Küme her `activate()`'te temizleniyor: bir vuruş bir hedefe
bir kez giriyor. Bedeli: pencere açıldıktan bir fizik karesi sonra
tarama başlıyor (fizik sunucusu senkronize olana kadar). 0.08 s'lik bir
pencerede bu ~5 kareden biri, fark edilmiyor.

**`@onready` ve `_ready` sırası.** Çocukların `_ready`'si ebeveynden
**önce** çalışır, `@onready` alanları ise düğümün kendi `_ready`'sinden
hemen önce atanır. `StateMachine` başlangıç durumuna kendi
`_ready`'sinde girse, ilk `enter()` sırasında `player.anim` henüz null
olurdu. Bu yüzden `StateMachine.start()` ayrı bir fonksiyon ve onu
`Player._ready` çağırıyor.

## Kısımlar, portallar ve karartma

Bölgeler ayrı sahnelerde. `Portal` (`scripts/world/portal.gd`) bir
`Area2D` ve aynı zamanda bir doğma noktası: oyuncu içine yürüyünce
`GameState.travel(hedef_sahne, hedef_portal)` çağrılıyor.

- `travel` bekleyen doğma noktasını hedef portal yapıyor ve oyuncuyu
  kilitliyor: girdiler okunmuyor, dokunulmaz.
- `SceneFader` (autoload) ekranı karartıyor, sahneyi değiştiriyor, yeni sahne
  çizilince açıyor ve `end_travel()` ile kilidi kaldırıyor. Dinlenme ve
  ölümdeki sahne yeniden yüklemesi de bundan geçiyor.
- Yeni sahnede `Player._ready` → `GameState.place_player` oyuncuyu hedef
  portalın önüne koyuyor.
- **Varış koruması:** oyuncu geldiği portalın içinde doğuyor; o portal,
  oyuncu bir kez dışarı çıkana kadar onu görmezden geliyor.
- `requires_chapter`: boss kısmının çıkışı bölüm tamamlanana kadar kapalı.
- Geçiş hiçbir şey kaydetmiyor. Oturum (öldürülen geçici düşmanlar)
  kısımlar arasında taşınıyor; düşmanlar yalnızca dinlenince geri geliyor.

Kısmın kökündeki `metadata/camera_limits` kamerayı kısmın içinde tutuyor.
`SectionClock` kısımdan çıkarken süreyi log'a yazıyor.

Tuzaklar `scripts/traps/` altında. Zamanlı olanlar (`TimedTrap`) aynı döngüyü
paylaşıyor: bekleme → uyarı → etkin. Hasarı `TrapDamage` veriyor: yalnızca
oyuncunun hurtbox'ını tarıyor, paketin kaynağı tuzak; bu yüzden kalkan önden
gelen ateşi ve oku karşılıyor.

## Dokunmatik kontroller

- `TouchControls` (`scripts/ui/touch_controls.gd`) dokunuşları kendisi
  izliyor ve eylemleri gerçek `InputEventAction` olarak yayıyor; oyuncu kodu
  klavyedekiyle aynı yoldan çalışıyor. Oyun durunca gizlenip basılı her şeyi
  bırakıyor.
- Sol el: `grimcore/touch_move_style` `"joystick"` ise `TouchJoystick`
  (`scripts/ui/touch_joystick.gd`): sol %40 / alt %65 bölgesindeki ilk parmak
  onun; yatay sapma ölü bölgeyi geçince `move_left` / `move_right`. `"dpad"`
  ise iki yön tuşu (çizilmiş üçgenler).
- Sağ el kümesi ve sağ üst düğmeler `LAYOUT` tablosundan; ayrı etkileşim
  düğmesi yok. Saldır, `can_interact()` olan bir `Interactable`'ın içindeyken
  ve ona 320×200 px yakında canlı düşman yokken `interact` basıyor; yazısı
  nesnenin `touch_label()`'ı. Parmak bastığı eylemi kalkana kadar tutuyor.
- `TouchControls.is_touch_device()` telefonda klavye yazılarını gizleyen her
  yerin sorduğu tek yer (bilgi yazısı, envanter ipucu, pause'taki Tuşlar).
- Arayüz yazıları yalnızca yerleşik yazı tipindeki karakterleri kullanıyor
  (ok, nokta, elmas yok; web'de ve telefonda boş kutu çıkıyorlardı). Bir
  dünya testi bütün menüleri ve sahne yazılarını tarıyor.

## Ayarlar

- `Settings` autoload (`scripts/core/settings.gd`), `user://settings.json`
  (kayıttan ayrı; testler kendi dosyasını kullanıyor). Değerler doğrulanıyor,
  hemen uygulanıyor (kare hızı, Music/SFX ses kanalları) ve `changed`
  yayılıyor. `TouchControls` hareket stilini, tuş boyutunu, saydamlığı ve
  tuş düzeninden gelen konumları (köşeye göre) buradan okuyor; düzenleme
  kipi (`begin_edit` / `end_edit`) düzeni buraya yazıyor.

## Oyun menüsü

- `GameMenu` (`scripts/ui/game_menu.gd`, `MenuPanel`): Envanter
  (`InventoryTab`), Harita (`MapTab`), Ayarlar (`SettingsTab`), Oyun
  (`GameTab`). Esc / Menü / geri tuşu son başlıkla, I Envanter'de açıyor.
  Android geri tuşunu merkezden işliyor: açık başka bir modal menüyü
  kapatıyor. `MenuPanel` menü yazı boyutunu CanvasLayer ölçeğiyle
  uyguluyor; kök Control'ler görünür alan / ölçek boyutunda.

## Kilitli arenalar ve kısım çıkışı

- `ArenaGate` (`scripts/world/arena_gate.gd`): düşmanlarını spawn
  kimliğiyle buluyor; girişte duvarları kapatıyor, son düşman ölünce açıp
  `arena/<id>` yazıyor; bayrak varsa hiç kapanmıyor; ölüm açıyor.
  Temizlenmemiş arenanın düşmanları duvarlar kapanana kadar
  `PROCESS_MODE_DISABLED` (dışarı çekilip arena kapanmadan temizlenmesin).
- Doğu `Portal`'ı `requires_arenas` ve `section_id` taşıyor; arenalar temizse
  açılıp `portal/<kısım>` yazıyor, sonra hep açık.
  `GameState.section_unlocked_by_progress` eski kayıtlarda kontrol
  noktasından önceki kısımları açık sayıyor.

## Harita

- Üretici her parçanın x aralığını (sapaklarda kutusunu) `sections.json`'a
  yazıyor. `ExploreTracker` her kısımda oyuncunun parçasını
  `harita/<kısım>/<no>` (sapak `<no>s`) olarak Defter'e yazıyor; `MapTab`
  bunlardan çiziyor.

## Tapınaklar

- Her kısımda 3 tapınak: başta (kimliği eski haritadan), tahmini sürenin
  yarısında (`z<b>_s<k>_orta`) ve %85'inde (`z<b>_s<k>_son`).
  `tools/gen_sections.py` parça sınırında ekliyor; dizin
  `data/world/shrine_index.tres` (37 kayıt).
- Tapınağa dokunmak doğrudan `GameState.rest_at` çağırıyor. rest_at
  `pending_shrine_menu`'yu kuruyor, ölüm siliyor. Yeniden yüklenen sahnedeki
  `ShrineMenu`, oyuncu yerine konup karartma bitince bayrağı bir kez alıp
  açılıyor.

## Geliştirici konsolu (geçici)

- `scripts/dev/dev_console.gd`, autoload `DevConsole`. Oyunla bağı:
  `UiEvents.hud_timer_tapped` (HUD zamanlayıcısı) ve `GameState`'teki
  `dev_invulnerable` / `dev_infinite_potions` (`## GELİŞTİRME`). Kaldırma
  adımları docs/GELISTIRME.md'de "Yayından önce".

## Menüler ve HUD

- Arayüz oyunla yalnızca sinyallerle konuşuyor. `UiEvents` autoload'u
  (`scripts/ui/ui_events.gd`) durumsuz bir olay kanalı:
  `shrine_menu_requested(shrine_id, scene_path)` (tapınakta E),
  `shop_requested(shrine_id, stock)` (tezgâhta E),
  `section_time_changed(seconds)` ve `section_clock_stopped` (kısım saati).
  Dünya nesneleri yayıyor, menüler dinliyor; ikisi birbirini tanımıyor.
  Menüler veriyi `GameState`'in fonksiyonlarından okuyor, işlemi onun
  fonksiyonlarıyla yapıyor (`upgrade_stat`, `buy_item`, `sell_item`) ve
  `GameState` sinyalleriyle yenileniyor.
- Her arayüz parçası ayrı sahne: `scenes/ui/hud.tscn`, `shrine_menu.tscn`
  (+ `upgrade_row.tscn`), `shop_menu.tscn` (+ `shop_row.tscn`). Tezgâh
  `scenes/world/shop_counter.tscn`, tapınak sahnesinin çocuğu (120 px sağda);
  stoğu tapınağın `shop_stock`'u. Alım ve satım yalnızca tezgâhın önünde
  (`GameState.is_at_shop()`), yükseltme yalnızca tapınakta.
- `MenuPanel` (`scripts/ui/menu_panel.gd`) Tapınak ve Dükkân menüsünün
  tabanı: açılınca ağacı durduruyor; ağaç zaten durmuşken, portal geçişinde
  ve karartmada açılmıyor, böylece aynı anda tek menü. Açıkken Esc'i yutup
  kapanıyor. Envanter de `modal_menu` grubunda ve başka menü açıkken açılmıyor.
- `PauseMenu` (`scripts/ui/pause_menu.gd`) her sahnede; `_unhandled_input`
  ile yalnızca yakalanmamış Esc'i alıyor. Android geri tuşunu merkezden
  işliyor: `modal_menu` grubunda açık bir menü varsa onu kapatıyor, yoksa
  pause'u açıp kapatıyor.
- Ana sahne `scenes/ui/main_menu.tscn`. "Yeni oyun" kayıt klasörünü
  `SaveManager.backup_and_clear()` ile tarihli bir yedeğe taşıyor.
- `SectionClock` oyun süresini `_process`'te topluyor; pause'da duruyor. Geçen
  tam saniyeyi `UiEvents.section_time_changed` ile duyuruyor.
- HUD (`scenes/ui/hud.tscn`, `scripts/ui/hud.gd`): TextureProgressBar can
  barı ve izi, iksirler, sayaçlar, saat, olay satırı. `_process` ve `_draw`
  yok; değerler sinyalle geliyor, can izi, sayma ve solma Tween. Kök
  `PROCESS_MODE_ALWAYS`: menü oyunu durdururken de sayaçlar yürüyor. Statlar
  envanterde.

## Vuruş hissi ve ses

- `FeelEvents` (autoload) olay kanalı; `GameFeel` (autoload sahne)
  `node_added` ile Hurtbox, Enemy, Player ve düğmeleri bulup ham
  sinyallerini olaylara çeviriyor. Bağlantı bir kare ertelenerek kuruluyor:
  sahibinin kendi işleyicisi (`packet.dealt`'ı dolduran) önce çalışsın.
- Efektler `GameFeel`'in çocukları, yalnızca kanalı dinliyor: `HitStop`,
  `CameraShake` (etkin kameranın `offset`'i), `DamageNumbers`,
  `ParticleFx` (`scenes/feel/` altında tek atımlık GPUParticles2D;
  dokusuz, `texture` verilince sprite), `SoundCues`.
- `AudioManager` (autoload): 8 sesli havuz, SFX kanalı, perde 0.9–1.1,
  aynı ses 30 ms içinde bir kez, duraklatılmışken de çalıyor. Önce
  `res://audio/sfx/<ad>.ogg|.wav`, yoksa `PlaceholderSounds`.
- Savaş koduna tek dokunuş: `Player._on_hit_landed` oyuncunun kendi
  donmasını artık başlatmıyor (çifte donma olmasın).

## Atmosfer ve ışık

- `Atmosphere` (autoload) kısım ya da kamp sahnesi yüklenince sahneye
  `Atmosphere` düğümü ekliyor: `CanvasModulate` (bölgenin tonu), üç
  `Parallax2D` (z −100…−90, yalnızca yatayda paralaks: `Parallax2D`
  `position`'ı kendisi yazdığı için yer `scroll_offset` ile) ve kameraya
  bağlı tek `GPUParticles2D`. Görünüş `ZoneLook`'ta (`data/looks/`);
  katman dokusu önce `res://art/parallax/<bölge>_<katman>.png`, yoksa
  `BackdropTextures` (bir kez üretilip saklanıyor, bölge başına ~4 ms).
- Işıklar `PointLight2D`, gölgesiz, hepsi aynı 128 px doku. Oyuncu,
  tapınak ve portallara `node_added` ile bağlanıyor. Saniyede 5 kez
  kameranın gördüğü alan hesaplanıp dışındaki ışıklar kapatılıyor (GL
  Compatibility'de her ışık menzilindeki her şeyi yeniden çiziyor).
  Paralaks `light_mask = 0`: ışık arka planı yeniden çizmiyor.
- Kalite: Pil tasarrufu yalnızca oyuncu ışığı, sis yok, 24 parçacık;
  Dengeli 40; Yüksek 64.
- Hasar sayıları ve vuruş parçacıkları `GameFeel`'in dünyayı izleyen
  CanvasLayer'ında (`follow_viewport`): karanlık tondan etkilenmiyor.
- Ölçüm: konsolda `fps` (köşede FPS ve açık ışık). Ekran görüntüsü:
  `tests/preview/atmosphere_shots.tscn` (pencereli, yalıtılmış kayıt).

## Buradan sonrası

Çekirdeğin üzerine gelecek şeyler için hazır olan yerler:

- Gerçek animasyonlar: `player_anims.tres` yerine `AnimatedSprite2D` +
  aynı method track'ler. Kancaların adı değişmiyor.
- Oyuncunun hasar alırken savrulması: `Player`'ın `Hurtbox`'ı artık var
  ve can `GameState`'e gidiyor; eksik olan bir `Hurt` durumu.
- Gerçek düşman: `Dummy`'nin yerine aynı `Hurtbox`'ı taşıyan, kendi
  `StateMachine`'i olan bir düğüm. Durum makinesinde oyuncuya özel
  hiçbir şey yok.
- Havada saldırı farkı: `AttackData`'ya `air_variant` alanı ve
  `Attack.enter`'da seçim.
