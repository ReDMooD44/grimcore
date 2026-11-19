# Tapınaklar, Geliştirici Konsolu ve Harita Hataları — Uygulama Planı

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Hedef:**
- Zehirli havuzun ortasındaki taş kuru oluyor.
- Platformdaki düşmanlar devriye geziyor.
- Her kısımda 3 tapınak var.
- Tapınağa dokununca önce dinleniliyor, sonra menü açılıyor.
- Şifreli bir geliştirici konsolu ekleniyor.

**Mimari:**
- Harita düzeltmeleri ve ara tapınaklar sahne üreticisinde
  (`tools/gen_sections.py`) yapılıyor; sahneler yeniden üretiliyor.
- Dinlenme sonrası menü, `GameState`'teki bir bayrakla yeni sahneye
  taşınıyor.
- Konsol `scripts/dev/` altında bir autoload. Oyunla HUD sinyali ve iki
  `GameState` bayrağı üzerinden bağlanıyor.

**Teknoloji:** Godot 4.7.2, GDScript, Python üreticileri.

**Spec:** `docs/superpowers/specs/2026-11-19-tapinak-konsol-hatalar-design.md`

## Genel kısıtlar

- Durum makinesine (`scripts/player/states/*`, `scripts/enemies/states/*`)
  ve savaş koduna dokunulmuyor.
- Önce test yazılıp kaldığı görülüyor, sonra kod. Her görev ayrı commit.
  Commit mesajları İngilizce ve `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>` ile bitiyor.
- `.\test.ps1` (dört paket); tek paket için `-Only <ad>`.
- Sahneler `python tools/gen_map.py` ve `python tools/gen_sections.py` ile
  üretiliyor; `gen_enemies.py` çalışmıyor.
- Mevcut 13 tapınak kimliği değişmiyor.
- Konsol şifresi `1123`. Kodda yalnızca `"1123".sha256_text()` değeri sabit
  olarak duruyor.
- `main`'e birleştirme ve push yok. Alt ajan yok.

## İnceleme odağı

1. **Ölümden sonra menü açılmamalı.** Ölüm, bekleyen menü bayrağını
   siliyor. Test Görev 4'te.
2. **Karartma sırasında menü.** Bayrak varken menü açılamıyorsa (karartma
   sürüyor), karartma bitince açılmalı, kaybolmamalı. Test Görev 4'te
   (`SceneFader.fading_changed(false)` yayarak).
3. **Ara tapınağın yeri.** Tapınak bir yükseklik değişiminin ortasına
   düşmemeli; tapınak alanı kendi 460 piksellik düz zeminini kuruyor ve
   yalnızca parça sınırında ekleniyor. Test Görev 3'te: tezgâh ve tapınak
   tuzakla çakışmıyor (mevcut sahne testi 37 tapınakla).
4. **Konsolun yanlışlıkla açılması.** Zamanlayıcıya 4 dokunuş ya da 5 yavaş
   dokunuş açmamalı. Test Görev 5'te.
5. **Ölümsüzlükte düşme.** Ölümsüzlük açıkken çukura düşmek canı düşürmüyor,
   karakter son güvenli zemine dönüyor (`damage_player` 0). Test Görev 5'te.

---

### Task 1: Zehirli havuzun ortası kuru

**Dosyalar:**
- Değiştir: `tools/gen_sections.py`
  - `zehir_havuzu` iki `Water` örneği kuruyor: biri `[pool_x0, pool_x0 + gap]`,
    biri `[pool_x0 + gap + stone, pool_x1]`.
  - İkisinde de bugünkü y ve yükseklik, `poison_per_tick` aynı.
- Test: `tests/world_test.gd` → `_test_scene_wiring` içinde yeni kontrol.

- [ ] **Adım 1: Kalan testi yaz**
  - Her kısım sahnesinde `PoisonWater` düğümlerini (sahne yolu
    `res://scenes/traps/poison_water.tscn`) ve adı `Floor` ile başlayan
    `StaticBody2D`'leri topla.
  - Suyun dikdörtgeni:
    - konum `_x_in` / `_y_in`, boyut düğümün `size` dışa aktarımı;
    - merkez konumda;
    - `poison_water.gd`'de alanın nasıl kurulduğuna bakıp aynısını kullan.
  - Zeminin üst kenarı: gövdenin `CollisionShape2D` dikdörtgeninin üst
    kenarı, x aralığıyla birlikte.
  - Kontrol: "hiçbir zehirli su, üstünde durulan bir zeminin üst kenarıyla
    kesişmiyor". Kesişen her çift ayrıntıda.
  - Kesişme ölçütü: zemin üst kenarının x aralığı su dikdörtgenine
    girmiyor, ya da kenarın y'si suyun y aralığının dışında.
  - Havuzun kenarındaki iki zemin (sol ve sağ kıyı) suya ancak dokunuyor;
    kesişme sayılmaması için x aralığını 1 piksel daralt.
  - `_y_in(node, root)` yardımcısını `_x_in`'in eşi olarak ekle.

- [ ] **Adım 2: Çalıştır, kaldığını gör**
  - Komut: `.\test.ps1 -Only world_test`
  - Beklenen: KALDI, ayrıntıda `zehir_havuzu` taşları.

- [ ] **Adım 3: `zehir_havuzu`'yu değiştir, sahneleri yeniden üret**

- [ ] **Adım 4: Çalıştır** — `.\test.ps1` → dört pakette `0 kaldı`.
  - Kısım süre testleri hâlâ geçmeli: parça genişliği değişmedi.

- [ ] **Adım 5: Commit** — `fix: the stepping stone in poison pools stays dry`

---

### Task 2: Platformdaki düşmanlar devriye geziyor

**Dosyalar:**
- Değiştir: `tools/gen_sections.py`
  - `Ctx.platform_enemy(data, cx, top, w)` ekleniyor:
    `self.enemy(data, cx, top, patrol=max(w // 2 - 30, 0))`.
  - Platform üstüne düşman koyan şu satırlar onu kullanıyor:
    - `platform_kulesi` (iki düşman);
    - `pusu` (iki);
    - `tirmanis` (bir);
    - `okcu_kulesi` (iki).
  - Platformun genişliği aynı satırlardaki `ctx.platform(...)`
    çağrısından geliyor.
- Test: `tests/world_test.gd` → `_test_scene_wiring` içinde yeni kontrol.

- [ ] **Adım 1: Kalan testi yaz**
  - Her kısım sahnesinde adı `Platform` ile başlayan `StaticBody2D`'leri
    (merkez x, üst y, `CollisionShape2D` genişliği) ve düşmanları (`Enemy`)
    topla.
  - Platformun üstünde duran düşman: düşman y'si platformun üst y'sine
    eşit (±2) ve `absf(dx) <= w / 2`.
  - Kontrol: "platform üstündeki her düşman o platformda devriye geziyor".
    Koşul: `0 < patrol_range` ve `patrol_range <= w / 2 - 20`.
  - Ayrıntıda sorunlu düşmanların `spawn_id`'leri listeleniyor.

- [ ] **Adım 2: Çalıştır, kaldığını gör**
  - Komut: `.\test.ps1 -Only world_test`
  - Beklenen: KALDI (patrol 0).

- [ ] **Adım 3: Yardımcıyı ekle, parçalarda kullan, yeniden üret**
  - `sections.json`'daki `patrol` sayısı artıyor.
  - rpg_test'te devriye sayısı için alt sınır varsa (`grep -n patrol tests/rpg_test.gd`),
    daha büyük sayıyla geçer. Üst sınır varsa güncelle ve Ruling yaz.

- [ ] **Adım 4: Çalıştır** — `.\test.ps1` → `0 kaldı`.

- [ ] **Adım 5: Commit** — `fix: enemies placed on platforms patrol their platform`

---

### Task 3: Kısım başına 3 tapınak

**Dosyalar:**
- Değiştir: `tools/gen_sections.py`, `build()` parça döngüsü.
  - `estimate_minutes(ctx.info) >= target * 0.5` olduktan sonraki ilk
    döngü turunda `tapinak_alani(ctx, x, y, "z%d_s%d_orta" % (zone, index))`
    ekleniyor (`ctx.begin_piece("tapinak_alani")`).
  - `>= target * 0.85` olunca `"z%d_s%d_son"` ekleniyor.
  - Her biri bir kez.
  - Döngü bitiş koşulu değişmiyor. Tapınak alanı `placed` sayısına
    eklenmiyor.
- Test: `tests/rpg_test.gd`
  - Tapınak dizini kontrolü: 13 → 37. Beklenen liste, bugünkü 13 ve her
    kısım için `_orta` ve `_son`.
  - "her kısımda tam bir dinlenme yeri" → "her kısımda 3 tapınak".
  - Yeni kontrol: konumlar.
- Test: `tests/world_test.gd`, `_test_scene_wiring` tezgâh sayısı 13 → 37.
  Görünmeyen tezgâhlar da sayılıyor; mevcut çakışma kontrolü hepsine
  bakıyor.

- [ ] **Adım 1: Testleri güncelle**
  - Konum kontrolü: her kısım sahnesinde `Shrine` düğümlerini x'e göre
    sırala, kısmın uzunluğuyla (`sections.json` `walk_px`) karşılaştır.
  - Koşullar:
    - Sıra: `<baş>`, `_orta`, `_son`.
    - Orta tapınak `walk_px`'in %30–70'inde.
    - Son tapınak %65–95'inde.
  - Sınırlar spec'tekinden biraz geniş, çünkü süre tahmini uzunlukla doğru
    orantılı değil. Ruling yaz.

- [ ] **Adım 2: Çalıştır, kaldığını gör**
  - Komut: `.\test.ps1 -Only rpg_test`
  - Beklenen: 13 ≠ 37, her kısımda 1.

- [ ] **Adım 3: `build()`'i değiştir, sahneleri yeniden üret**
  - `shrine_index.tres` 37 kayıtla yazılıyor.
  - Kısım sürelerini üreticinin çıktısında kontrol et: ara 9–16, boss 6–12
    dakika bandında kalmalı (rpg_test de bakıyor).

- [ ] **Adım 4: Çalıştır** — `.\test.ps1` → `0 kaldı`.

- [ ] **Adım 5: Commit** — `feat: three shrines per section (start, middle, near the end)`

---

### Task 4: Dokununca dinlen, sonra menü

**Dosyalar:**
- Değiştir: `scripts/world/shrine.gd`
  - `interact()` → `GameState.rest_at(shrine_id, _room_path())`.
- Değiştir: `scripts/core/game_state.gd`
  - `var pending_shrine_menu: StringName = &""`
  - `rest_at` başarılıysa (yani `_respawning` değilken) `rested.emit`'ten
    önce bayrağı kuruyor.
  - `die()` bayrağı siliyor.
  - `func take_pending_shrine_menu() -> StringName`: değeri döndürüp
    siliyor.
  - `new_game` / `load_game` (oturum başlangıcı) da siliyor.
- Değiştir: `scripts/ui/shrine_menu.gd`, `scenes/ui/shrine_menu.tscn`
  - `RestLine` (Dinlen düğmesi ve ipucu) kalkıyor, `rest_button()` gidiyor.
  - `_ready` ve `GameState.rested` → `_try_open_pending()`.
  - Açılamazsa `SceneFader.fading_changed` false gelince yeniden deniyor.
  - Odak ilk etkin Yükselt düğmesinde; yoksa Kapat'ta.
  - `UiEvents.shrine_menu_requested` dinlemesi kalıyor (test ve ileride
    başka kaynaklar için).
- Test: `tests/rpg_test.gd` (`_test_shrine_menu`), `tests/smoke_test.gd`
  (`_test_rest_at_shrine`).

**Arayüzler:**
- `GameState.pending_shrine_menu`, `GameState.take_pending_shrine_menu() -> StringName`.
- `ShrineMenu._try_open_pending() -> void`. Testler `GameState.rested`
  sinyaliyle ya da yeni menü örneğiyle tetikliyor.

- [ ] **Adım 1: Testleri güncelle (kalan hale getir)**
  - **smoke:**
    - Tapınakta E: hemen `rested` geliyor.
    - Can ve iksir doluyor (mevcut iki kontrol aynen kalıyor).
    - Tapınak menüsü açık.
    - Menüyü kapatınca oyun devam ediyor.
  - **rpg `_test_shrine_menu`:**
    - "odak Dinlen'de" ve "Dinlen düğmesi" kontrolleri siliniyor.
    - Yeni kontroller:

```gdscript
	# Dinlenme bayrağı: bir kez verilir, ölüm siler.
	GameState.rest_at(&"test", ARENA)
	_check("dinlenince bekleyen menü bayrağı kuruluyor",
		GameState.pending_shrine_menu == &"test")
	GameState.damage_player(GameState.max_health())
	_check("ölüm bekleyen menüyü siliyor", GameState.pending_shrine_menu == &"")
	GameState.rest_at(&"test", ARENA)
	var fresh: ShrineMenu = load("res://scenes/ui/shrine_menu.tscn").instantiate()
	add_child(fresh)
	await get_tree().process_frame
	_check("yeni sahnedeki menü dinlenmeden sonra kendiliğinden açılıyor ve bayrağı tüketiyor",
		fresh.is_open() and GameState.pending_shrine_menu == &"")
	fresh.close()
	fresh.queue_free()
```

  - Karartma testi: Bayrağı kur. `SceneFader`'ı meşgul gösteremiyorsan
    (`is_busy` dışarıdan kurulamıyorsa) testte menüyü `get_tree().paused =
    true` iken oluştur; açılmamalı. Sonra `paused = false` ve
    `SceneFader.fading_changed.emit(false)`; açılmalı.

- [ ] **Adım 2: Çalıştır, kaldığını gör**
  - Komut: `.\test.ps1 -Only rpg_test` ve `-Only smoke_test`
  - Beklenen: `pending_shrine_menu` tanımsız; smoke'ta menü açılmıyor.

- [ ] **Adım 3: Değişiklikleri yap**

- [ ] **Adım 4: Çalıştır** — `.\test.ps1` → `0 kaldı`.

- [ ] **Adım 5: Commit** — `feat: touching a shrine rests at once, the upgrade menu opens after`

---

### Task 5: Geliştirici konsolu

**Dosyalar:**
- Oluştur: `scripts/dev/dev_console.gd`
  - `extends CanvasLayer`, autoload `DevConsole`.
  - Görünümü kodla kuruyor; tek dosya, kolay silinsin.
- Değiştir: `project.godot`
  - autoload `DevConsole="*res://scripts/dev/dev_console.gd"`
  - Üstünde `; GELİŞTİRME: yayından önce kaldır` yorumu.
- Değiştir: `scripts/ui/ui_events.gd`: `signal hud_timer_tapped`.
- Değiştir: `scenes/ui/hud.tscn`, `scripts/ui/hud.gd`
  - `TimerLabel` `mouse_filter = STOP`.
  - `gui_input`'ta dokunma ya da sol tık basışında
    `UiEvents.hud_timer_tapped.emit()`.
- Değiştir: `scripts/core/game_state.gd`
  - `var dev_invulnerable := false`, `var dev_infinite_potions := false`.
  - `damage_player` başında `if dev_invulnerable: return 0`.
  - `drink_potion` sayıyı `dev_infinite_potions` iken azaltmıyor.
  - İkisinin üstünde `## GELİŞTİRME` yorumu.
- Test: `tests/world_test.gd`, yeni `_test_dev_console()`.

**Arayüzler (`DevConsole`):**
- `const PASSWORD_HASH := "<\"1123\".sha256_text() değeri>"`
- `const TAP_COUNT := 5`, `const TAP_WINDOW := 2.0`
- `func is_open() -> bool`
- `func open_prompt() -> void`: şifre doğrulanmışsa konsolu, değilse şifre
  kutusunu açar.
- `func submit_password(text: String) -> bool`
- `func run(command: String) -> String`: komutu çalıştırıp sonuç satırını
  döndürür.
  - `god`, `potions`, `heal`, `souls N`, `gold N`, `go <b-k>|kamp`.
  - Bilinmeyen komut: `"Bilinmeyen komut: …"`.
- `func close() -> void`
- `modal_menu` grubunda.
- Açıkken `get_tree().paused = true`; kapanınca false.
- Telefon düğmeleri `run()`'ı çağırıyor.
- `go`: hedef sahne `res://scenes/levels/zones/z<b>_s<k>.tscn`. Varış
  portalı `z<b>_s<k>_west` (kamp için `test_arena.tscn` / `camp_east`).
  Önce `close()`, sonra `GameState.travel(scene, portal)`.

- [ ] **Adım 1: Kalan testi yaz**

```gdscript
func _test_dev_console() -> void:
	section("Geliştirici konsolu")
	var console: Node = get_node(^"/root/DevConsole")
	for i in 4:
		UiEvents.hud_timer_tapped.emit()
	await get_tree().process_frame
	_check("zamanlayıcıya 4 dokunuş konsolu açmıyor", not console.is_open())
	await _wait_seconds(2.2)
	for i in 5:
		UiEvents.hud_timer_tapped.emit()
	await get_tree().process_frame
	_check("2 sn içinde 5 dokunuş şifre kutusunu açıyor, oyun duruyor",
		console.is_open() and get_tree().paused)
	_check("yanlış şifre kabul edilmiyor", not console.submit_password("0000"))
	_check("doğru şifre kabul ediliyor", console.submit_password("1123"))
	var hp := GameState.health()
	console.run("god")
	GameState.damage_player(10)
	_check("ölümsüzlükte hasar canı düşürmüyor", GameState.health() == hp)
	console.run("god")
	var souls := GameState.souls()
	console.run("souls 1000")
	_check("souls 1000 ruhu 1000 artırıyor", GameState.souls() == souls + 1000)
	console.run("potions")
	var potions := GameState.potions()
	GameState.damage_player(20)
	GameState.drink_potion()
	_check("sınırsız iksirde sayı azalmıyor", GameState.potions() == potions)
	console.run("potions")
	_check("bilinmeyen komut hata yazıyor", console.run("uç").begins_with("Bilinmeyen komut"))
	console.close()
	_check("kapanınca oyun devam ediyor", not get_tree().paused and not console.is_open())
```

  - Ölümsüzlükte düşme: `_test_fall_respawn` benzeri bir kontrol. Bu
    testte `world_test`'teki düşme yardımcısı yoksa `GameState.damage_player`
    ile ölçmek yeterli. Düşmenin hasarı `damage_player` üzerinden geliyor;
    `grep -n "damage_player" scripts/player/player.gd` ile doğrula ve
    Ruling'e yaz.
  - Testin sonunda `GameState.new_game()` çağrısı yok; konsolun açtığı
    bayraklar kapatılmış durumda.

- [ ] **Adım 2: Çalıştır, kaldığını gör**
  - Komut: `.\test.ps1 -Only world_test`
  - Beklenen: `/root/DevConsole` yok, ya da `hud_timer_tapped` tanımsız.

- [ ] **Adım 3: Dosyaları yaz**
  - **Konsol görünümü:**
    - Tam ekran yarı saydam arka plan, ortada bir panel.
    - Şifre aşamasında: gizli `LineEdit` (`secret = true`,
      `virtual_keyboard_type = KEYBOARD_TYPE_NUMBER`) ve "Gir" düğmesi.
    - Komut aşamasında:
      - düğme ızgarası (Ölümsüz, +1000 ruh, +1000 altın, Sınırsız iksir,
        Tam can);
      - kısım seçimi (`OptionButton`: Kamp, 1-1 … 3-4) ve "Git";
      - bir komut `LineEdit`'i ve kayıt `Label`'ı (son 6 satır);
      - Kapat.
    - Düğmeler en az 64 px yüksek.
  - **Klavye:** ` (`KEY_QUOTELEFT`) ve F12 `open_prompt()`. Açıkken Esc
    kapatır.

- [ ] **Adım 4: Çalıştır** — `.\test.ps1` → `0 kaldı`.
  - Yazı tipi testi konsolu kapsamıyor (autoload, açık değil). Konsol
    metinlerinde de yalnızca yazı tipindeki karakterleri kullan.

- [ ] **Adım 5: Commit** — `feat: password-protected dev console with cheats (remove before publishing)`

---

### Task 6: Belgeler, dışa aktarma, tarayıcıda deneme

**Dosyalar:**
- Değiştir: `README.md`
  - Tapınaklar: her kısımda 3, dokununca dinlenme.
  - Geliştirici konsolu: açma yolu, komutlar.
  - "Yayından önce" başlığı: kaldırılacak klasör, autoload satırı ve
    `GameState`'teki iki bayrak.
  - Test sayıları.
- Değiştir: `docs/mimari.md`: tapınak akışı ve konsol notu.

- [ ] **Adım 1: Belgeleri yaz** — `.\test.ps1` → `0 kaldı`.

- [ ] **Adım 2: Dışa aktar**
  - `cmd.exe /c ".\export_web.cmd"` ve `cmd.exe /c ".\export_apk.cmd"`.
  - Beklenen: çıkış 0, iki dosya da yeni tarihli.

- [ ] **Adım 3: Tarayıcıda telefon görünümünde dene**
  - Ortam: 740×360, JS `TouchEvent`.
  - Denenecekler:
    - Tapınakta Saldır ("Tapınak") → karartma → tapınakta doğma → menü
      açık.
    - Zamanlayıcıya 5 dokunuş → şifre → "Ölümsüz", "+1000 ruh".
    - "Git 1-2" → 1-2'de doğma.
    - 1-1'de zehirli havuzun taşına çıkıp zehirlenmeme (yeşil renk yok).
    - Platform okçularının gidip gelmesi (iki ekran görüntüsü arasında
      konum farkı).
  - Her biri için ekran görüntüsü; konsolda hata yok.

- [ ] **Adım 4: Commit** — `docs: three shrines, rest-first shrines and the dev console`
