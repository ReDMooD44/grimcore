# Depoyu herkese açmadan önce

Depo şimdilik gizli. Herkese açık yapmadan önce bu liste bitmeli.

## Şart olanlar

- [ ] **`art/_ozel/` (Mahzen Bekçisi ve Kül Lordu görselleri).** Lisansları
  ham dosyaların yeniden dağıtılmasını yasaklıyor. Klasörü silmek yetmez:
  dosyalar **git geçmişinde** de var, açık depoda eski commit'lerden
  indirilebilir. Seçenekler:
  1. Yapımcılardan (Kronovi-, CreativeKind) açık depoda paylaşma izni almak.
  2. Klasörü `.gitignore`'a geri alıp geçmişten de silmek
     (`git filter-repo --path art/_ozel --invert-paths`, ardından zorla
     push). Bu geçmişi yeniden yazar; önce yedek al.
  3. O iki boss için yeniden dağıtımı serbest (CC0 / CC-BY) görsel bulmak.
- [ ] **Hile konsolu.** Kaldırma adımları
  [GELISTIRME.md](GELISTIRME.md) › "Yayından önce". Şifre (`1123`) README
  ve planlarda yazılı; konsol kalkınca anlamı kalmaz.
- [ ] **CREDITS.md** son haliyle doğru mu: yeni eklenen her görsel ve ses
  için kaynak, yapımcı ve lisans satırı. CC-BY olanların (chierit,
  Frakassets) adı oyunun içindeki jenerikte geçiyor.

## GitHub sayfası

- [ ] **About** kutusu (depo sayfasında sağ üstteki dişli):
  - Description: `Dark 2D pixel-art action platformer for Android and the web, made with Godot 4.7.`
  - Topics: `godot`, `godot4`, `gdscript`, `game`, `platformer`, `pixel-art`, `metroidvania`, `android`, `mobile-game`
- [ ] **Social preview** (Settings › General › Social preview):
  `docs/screenshots/boss_ash_lord.png` uygun (1152×648; GitHub 1280×640
  öneriyor, kenarları kırpılabilir).
- [ ] **Release:** Releases › Draft a new release, etiket `v0.1.0`,
  `build/grimcore-debug.apk`'yı ekle. Play Store için ayrı bir sürüm
  imzası (release keystore) gerekiyor; parolası depoya girmemeli
  (`export_presets.cfg` zaten git dışında).
- [ ] İstersen web sürümü için **GitHub Pages**: `build/web/` içeriği
  ayrı bir `gh-pages` dalına. Oyun tek iş parçacıklı derleniyor, özel
  sunucu başlığı gerekmiyor.

## İsteğe bağlı

- [ ] Testleri her push'ta çalıştıran bir GitHub Actions iş akışı
  (Godot 4.7.2'yi indirip `test.ps1`). Godot sürümünün indirme adresi
  doğrulanmadan eklenmedi; kırmızı bir CI rozeti kötü görünür.
- [ ] Hata bildirimi için issue şablonları.
- [ ] Oyun metinleri yalnızca Türkçe; İngilizce çeviri daha geniş kitle
  demek.
