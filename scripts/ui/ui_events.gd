extends Node

## Arayüz olay kanalı (autoload UiEvents). Durumu yok, yalnızca sinyaller:
## dünya nesneleri (tapınak, tezgâh, kısım saati) yayar, arayüz sahneleri
## (Tapınak ve Dükkân menüsü, HUD) dinler. Böylece dünya arayüzü, arayüz
## de dünyayı tanımıyor.

## Tapınakta E: Tapınak menüsünü aç. scene_path dinlenince dönülecek oda.
signal shrine_menu_requested(shrine_id: StringName, scene_path: String)
## Tezgâhta E: Dükkân menüsünü bu stokla aç.
signal shop_requested(shrine_id: StringName, stock: Array[StringName])
## Kısım saati: geçen tam saniye değiştikçe (ve başlarken 0 ile) bir kez.
signal section_time_changed(seconds: int)
## Kısım saati ağaçtan çıktı (kısımdan ayrılındı); zamanlayıcı gizlenir.
signal section_clock_stopped
## HUD'daki zamanlayıcıya dokunuldu (geliştirici konsolu 5 dokunuşta açılır).
signal hud_timer_tapped
