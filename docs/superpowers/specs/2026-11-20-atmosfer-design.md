# Aşama 7: Atmosfer, ışık ve görsel altyapı — tasarım

## Amaç

Karanlık-fantastik bir hava: karanlık ortam tonu, oyuncunun etrafında
yumuşak ışık, tapınak ve portallarda renkli ışık, bölgeye göre değişen
paralaks arka plan, havada süzülen kül/toz/sis. Telefonda ve web'de FPS
düşmeden. Gerçek görseller için eksiksiz bir asset rehberi.

## Kısıtlar

- Oynanış, savaş, kayıt ve arayüz mantığına dokunulmaz; kısım sahneleri
  (üretici çıktısı) değişmez.
- GL Compatibility, mobil ve tek iş parçacıklı web.
- Alt ajan yok; testler yalıtılmış kayıtla.

## Yaklaşımlar

- **Çalışırken ekleme (seçilen):** `Atmosphere` autoload'u sahne değişince
  katmanları sahneye ekliyor, ışıkları `node_added` ile bağlıyor. Sahne
  dosyası ve oyun kodu değişmez; kapatmak tek satır.
- Üreticiye eklemek: 12 sahnede büyük farklar, PNG değişimi sahne
  yeniden üretmeyi gerektirir. Reddedildi.

## Tasarım

- **ZoneLook** (`data/looks/z1|z2|z3|kamp.tres`): ortam tonu, gökyüzü,
  uzak/orta/sis katman renkleri, ışık renkleri, ortam parçacığı rengi ve
  yönü. `ZoneLook.for_scene(path)` sahne yolundan görünüşü seçer
  (`zones/zN_*` → zN, kamp → kamp, diğerleri yok).
- **Dokular:** `texture_for(layer)`: önce `res://art/parallax/<görünüş>_<katman>.png`,
  yoksa kodla üretilen ve bellekte saklanan küçük doku (uzak 512×256,
  orta 512×256, sis 256×64). Üretim bir kez, yükleme anında.
- **Atmosphere** sahneye `Atmosphere` düğümü ekler: `CanvasModulate`,
  üç `Parallax2D` (kaydırma 0.15 / 0.4 / 0.7, z −100…−90, x'te tekrar),
  kameraya bağlı tek `GPUParticles2D` (dünya koordinatında, ön ısıtmalı).
- **Işıklar:** `PointLight2D`, gölgesiz, hepsi aynı 128 px yumuşak daire.
  Oyuncu (sıcak, her zaman açık), tapınak (mavi, hafif titreşim), portal
  (mor). Atmosphere saniyede 5 kez kameranın gördüğü alanı hesaplar,
  ekran dışındaki ışıkları kapatır.
- **Kalite:** pil → yalnızca oyuncu ışığı, sis yok, 24 parçacık;
  dengeli → 40; yüksek → 64. Ayar değişince hemen uygulanır.
- **Okunurluk:** HUD ve menüler CanvasLayer'da, kararmıyor. Hasar sayıları
  ve vuruş parçacıkları `GameFeel`'in dünyayı izleyen CanvasLayer'ına
  (`follow_viewport`) taşınıyor: karanlık tondan etkilenmiyor.
- **Ölçüm:** konsola `fps` komutu: köşede FPS ve açık ışık sayısı.
- **ASSETS_GUIDE.md:** bütün yer tutucu görseller ve sesler; yol, boyut,
  animasyon adları, takma yolu.

## Hedef dışı

Normal haritalar, gölgeler, ön plan sis katmanı, müzik.
