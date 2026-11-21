extends TestKit

## RPG, envanter ve kayıt altyapısının testleri. Çoğu sahne açmadan,
## doğrudan GameState ve SaveManager üzerinden çalışıyor.
##
##     godot --headless --path . res://tests/rpg_test.tscn
##
## Tasarım kurallarının her biri burada bir kontrol: "dükkândan alıp oyunu
## kapatınca altın geri gelmiyor" gibi. Biri bozulursa test düşer.

const ARENA := "res://scenes/levels/test_arena.tscn"
const PLAYER_SCENE := "res://scenes/player/player.tscn"
const SECTIONS_JSON := "res://data/world/sections.json"
## Üreticinin süreye göre yerleştirdiği parçalar: tekrar kurallarına girmiyor.
const FIXED_PIECES := ["portal_alani", "tapinak_alani", "kilitli_arena", "seviye_donus", "boss_odasi"]
# Kısım süresi tahmininin sabitleri. Oyunda ölçülen sürelerle ayarlanır.
const COMBO_SECONDS := 1.3
const DODGE_FACTOR := 2.0
const APPROACH_SECONDS := 4.0
const PARKOUR_SECONDS := 6.0
const BOSS_DODGE_FACTOR := 3.0
## Menzilli düşmana fazladan yaklaşma (mesafe koruyor, kaçıyor).
const RANGED_APPROACH_SECONDS := 3.0
## Ölçüm katsayısı: 1-1'in tam geçişi 4:46 sürdü, formül 10.5 dk diyordu.
## Her yeni ölçümle güncellenir (tools/gen_sections.py ile aynı).
const MEASURED_SCALE := 0.45
## Haritada kullanılması gereken bütün parçalar.
const ALL_CHUNKS := ["duz_yol", "cukur_atlama", "dikenli_ucurum", "basamaklar", "platform_kulesi",
	"dusen_platformlar", "hareketli_gecit", "ates_koridoru", "ok_yolu", "zehir_havuzu",
	"bicak_salonu", "ezici_tunel", "dusman_arenasi", "pusu", "tirmanis", "okcu_kulesi",
	"devriye_koridoru", "dikenli_kopru", "karma_salon", "tapinak_alani", "boss_odasi", "portal_alani"]
const DUMMY := "res://scenes/enemies/dummy.tscn"
const ZONES: Array[String] = [
	"res://data/zones/zone_1.tres",
	"res://data/zones/zone_2.tres",
	"res://data/zones/zone_3.tres",
]
const PLAYER_ATTACKS: Array[String] = [
	"res://resources/attacks/attack_1.tres",
	"res://resources/attacks/attack_2.tres",
	"res://resources/attacks/attack_3.tres",
]


func _ready() -> void:
	isolate_save()
	print("")
	print("Grimcore RPG testi")

	_test_input_queue()
	_test_stat_table()
	_test_upgrades()
	_test_additive_and_caps()
	_test_equip_rules()
	await _test_sell_and_ranged_slot()
	await _test_potions_and_chapter()
	_test_ranged_balance()
	await _test_inventory_menu()
	await _test_shrine_menu()
	await _test_shop_menu()
	await _test_shop_menu_fits()
	_test_paper_doll()
	await _test_shop()
	await _test_collect()
	await _test_enemy_reward()
	_test_death()
	_test_rest_and_load()
	_test_save_robustness()
	_test_combat_math()
	_test_content_balance()
	_test_zones()
	_test_loot_rates()
	await _test_world_ids()
	_test_map()
	_test_section_pacing()
	_test_new_game_backup()

	finish()


# ---------------------------------------------------------------------------
# Girdi kuyruğu
# ---------------------------------------------------------------------------

func _test_input_queue() -> void:
	section("Girdi kuyruğu")
	var queue := InputQueue.new()
	queue.set_window(&"attack", 0.2)

	queue.press(&"attack")
	queue.tick(0.19)
	_check("basma pencere içinde hatırlanıyor", queue.has(&"attack"))
	queue.tick(0.02)
	_check("pencere dolunca kendiliğinden düşüyor", not queue.has(&"attack"))

	queue.press(&"attack")
	queue.paused = true
	queue.tick(1.0)
	_check("saat durunca (hit stop) basma eskimiyor", queue.has(&"attack"))
	queue.paused = false
	_check("harcanan basma bir kez sayılıyor",
		queue.consume(&"attack") and not queue.consume(&"attack"))

	queue.set_held(&"attack", true)
	_check("basılı tutma basmadan ayrı izleniyor",
		queue.is_held(&"attack") and not queue.has(&"attack"))


# ---------------------------------------------------------------------------
# Statlar ve yükseltme
# ---------------------------------------------------------------------------

func _test_stat_table() -> void:
	section("Stat tablosu ve katalog")
	GameState.new_game()
	var stats := GameState.stats
	_check("taban değerler",
		stats.max_health() == 100 and is_equal_approx(stats.value(StatId.DAMAGE), 1.0)
			and stats.value(StatId.CRIT_CHANCE) == 0.0,
		"can=%d hasar=%.2f kritik=%.2f" % [
			stats.max_health(), stats.value(StatId.DAMAGE), stats.value(StatId.CRIT_CHANCE)])

	var missing := PackedStringArray()
	for stat in StatId.STAT_NAMES.keys():
		if GameState.STAT_TABLE.find(stat) == null:
			missing.append(String(stat))
	_check("her stat kimliğinin tabloda bir tanımı var", missing.is_empty(), ", ".join(missing))

	var problems := GameState.ITEM_CATALOG.validate()
	_check("katalogda boş ya da tekrar eden eşya kimliği yok",
		problems.is_empty(), ", ".join(problems))

	# Bugün bütün yükseltmeler tablo kullanıyor; tablosuz formül yolu
	# yine de çalışmalı, yeni bir stat ona dayanabilir.
	var formula := StatDef.new()
	formula.upgradable = true
	formula.base = 0.0
	formula.cap = 0.5
	formula.per_level = 0.03
	formula.cost_base = 60
	formula.cost_growth = 1.4
	_check("tablosuz statta seviye sayısını tavan, fiyatı formül belirliyor",
		formula.max_level() == 16 and formula.cost_for_next(0) == 60
			and formula.cost_for_next(1) == 84,
		"en üst=%d, fiyatlar=%d, %d" % [
			formula.max_level(), formula.cost_for_next(0), formula.cost_for_next(1)])


func _test_upgrades() -> void:
	section("Tapınakta stat yükseltme")
	GameState.new_game()
	GameState.add_souls(1000)
	_check("tapınak dışında yükseltme reddediliyor",
		not GameState.upgrade_stat(StatId.MAX_HEALTH))

	GameState.enter_shrine(&"test")
	# Beklenen sayılar tablodan okunuyor: dengeyi değiştirmek bu testi
	# kırmamalı, kuralı (doğru maliyet, doğru artış) bozmak kırmalı.
	var health_def := GameState.STAT_TABLE.find(StatId.MAX_HEALTH)
	var first_cost := health_def.cost_for_next(0)
	var health_after := roundi(health_def.value_at(1))
	var cost := GameState.upgrade_cost(StatId.MAX_HEALTH)
	var upgraded := GameState.upgrade_stat(StatId.MAX_HEALTH)
	_check("can yükseltmesi tablodaki ruhu harcıyor, maksimum canı artırıyor",
		upgraded and cost == first_cost and GameState.souls() == 1000 - first_cost
			and GameState.max_health() == health_after,
		"maliyet=%d, ruh=%d, can=%d" % [cost, GameState.souls(), GameState.max_health()])
	_check("maksimum can artınca anlık can da aynı kadar artıyor",
		GameState.health() == health_after, "can=%d" % GameState.health())
	_check("bir sonraki seviye tablodaki daha yüksek fiyattan",
		GameState.upgrade_cost(StatId.MAX_HEALTH) == health_def.cost_for_next(1)
			and health_def.cost_for_next(1) > first_cost,
		"maliyet=%d" % GameState.upgrade_cost(StatId.MAX_HEALTH))
	_check("yalnızca eşyayla gelen stat tapınakta yükseltilemiyor",
		GameState.upgrade_cost(StatId.LIFESTEAL) == -1
			and not GameState.upgrade_stat(StatId.LIFESTEAL))

	GameState.add_souls(1_000_000)
	var crit_def := GameState.STAT_TABLE.find(StatId.CRIT_CHANCE)
	var levels := 0
	while GameState.upgrade_stat(StatId.CRIT_CHANCE) and levels < 100:
		levels += 1
	_check("tablonun sonuna varınca yükseltme satılmıyor",
		levels == crit_def.max_level()
			and is_equal_approx(GameState.stats.value(StatId.CRIT_CHANCE), crit_def.value_at(levels))
			and GameState.upgrade_cost(StatId.CRIT_CHANCE) == -1,
		"alınan seviye=%d, değer=%.2f" % [levels, GameState.stats.value(StatId.CRIT_CHANCE)])
	GameState.exit_shrine(&"test")


func _test_additive_and_caps() -> void:
	section("Eşya değiştiricileri: düz toplama ve tavan")
	var catalog := ItemCatalog.new()
	catalog.items.append(_item(&"ring_a", StatId.LIFESTEAL, 0.05))
	catalog.items.append(_item(&"ring_b", StatId.LIFESTEAL, 0.05))
	catalog.items.append(_item(&"fast_a", StatId.ATTACK_SPEED, 0.4))
	catalog.items.append(_item(&"fast_b", StatId.ATTACK_SPEED, 0.4))
	var stats := PlayerStats.new(GameState.STAT_TABLE, catalog)
	var ledger := Ledger.new()

	ledger.equipped[Ledger.SLOT_ACCESSORY_1] = &"ring_a"
	ledger.equipped[Ledger.SLOT_ACCESSORY_2] = &"ring_b"
	stats.rebuild(ledger)
	_check("iki %5 can çalma düz toplanıp %10 ediyor",
		is_equal_approx(stats.value(StatId.LIFESTEAL), 0.10),
		"%.3f" % stats.value(StatId.LIFESTEAL))

	ledger.equipped[Ledger.SLOT_ACCESSORY_1] = &"fast_a"
	ledger.equipped[Ledger.SLOT_ACCESSORY_2] = &"fast_b"
	stats.rebuild(ledger)
	_check("toplam tavanı aşınca tavanda kesiliyor",
		is_equal_approx(stats.value(StatId.ATTACK_SPEED), 0.5)
			and is_equal_approx(stats.uncapped(StatId.ATTACK_SPEED), 0.8)
			and stats.is_capped(StatId.ATTACK_SPEED),
		"nihai=%.2f, tavansız=%.2f" % [
			stats.value(StatId.ATTACK_SPEED), stats.uncapped(StatId.ATTACK_SPEED)])


func _test_equip_rules() -> void:
	section("Kuşanma: 1 silah, 2 aksesuar")
	GameState.new_game()
	_check("sahip olunmayan eşya kuşanılamıyor", not GameState.equip(&"kan_yuzugu"))

	GameState.collect("test/ring_1", 0, 0, &"kan_yuzugu")
	_check("aksesuar ilk boş aksesuar yuvasına giriyor",
		GameState.equip(&"kan_yuzugu")
			and GameState.ledger.equipped_in(Ledger.SLOT_ACCESSORY_1) == &"kan_yuzugu")
	_check("tek yüzük iki yuvaya birden takılamıyor",
		not GameState.equip(&"kan_yuzugu", Ledger.SLOT_ACCESSORY_2))
	GameState.collect("test/ring_2", 0, 0, &"kan_yuzugu")
	_check("ikinci yüzükle ikinci yuva doluyor",
		GameState.equip(&"kan_yuzugu", Ledger.SLOT_ACCESSORY_2))
	_check("aksesuar silah yuvasına girmiyor",
		not GameState.equip(&"kan_yuzugu", Ledger.SLOT_WEAPON))

	GameState.collect("test/sword", 0, 0, &"demir_kilic")
	_check("silah silah yuvasına giriyor",
		GameState.equip(&"demir_kilic")
			and GameState.ledger.equipped_in(Ledger.SLOT_WEAPON) == &"demir_kilic")
	_check("kuşanılanlar statlara yansıyor",
		is_equal_approx(GameState.stats.value(StatId.LIFESTEAL), 0.12)
			and is_equal_approx(GameState.stats.value(StatId.DAMAGE), 1.25),
		"can çalma=%.2f, hasar=%.2f" % [
			GameState.stats.value(StatId.LIFESTEAL), GameState.stats.value(StatId.DAMAGE)])


func _test_sell_and_ranged_slot() -> void:
	section("Satış ve menzilli yuva")
	GameState.new_game()
	GameState.collect("test/sell_1", 0, 0, &"vampir_yuzugu")
	GameState.collect("test/sell_2", 0, 0, &"vampir_yuzugu")
	GameState.equip(&"vampir_yuzugu")
	_check("tezgâh dışında satılmıyor", not GameState.sell_item(&"vampir_yuzugu"))

	GameState.enter_shop(&"test")
	var price := GameState.sell_price(&"vampir_yuzugu")
	_check("satış fiyatı alış fiyatının yarısı",
		price == floori(GameState.ITEM_CATALOG.find(&"vampir_yuzugu").price * 0.5), "%d altın" % price)
	var sold := GameState.sell_item(&"vampir_yuzugu")
	_check("fazla kopya satılıyor, altın geliyor",
		sold and GameState.gold() == price and GameState.item_count(&"vampir_yuzugu") == 1)
	_check("kuşanılmış son kopya satılmıyor",
		not GameState.sell_item(&"vampir_yuzugu") and GameState.item_count(&"vampir_yuzugu") == 1)
	await get_tree().process_frame
	var disk := _ledger_on_disk()
	_check("satış ve altın aynı yazmada diske gitti",
		disk.gold == price and disk.count(&"vampir_yuzugu") == 1)
	GameState.exit_shop(&"test")

	GameState.collect("test/bow", 0, 0, &"av_yayi")
	_check("menzilli silah ne silah ne aksesuar yuvasına giriyor",
		not GameState.equip(&"av_yayi", Ledger.SLOT_WEAPON)
			and not GameState.equip(&"av_yayi", Ledger.SLOT_ACCESSORY_2))
	_check("menzilli silah kendi yuvasına giriyor",
		GameState.equip(&"av_yayi")
			and GameState.ledger.equipped_in(Ledger.SLOT_RANGED) == &"av_yayi")
	_check("aksesuar menzilli yuvaya girmiyor",
		not GameState.equip(&"vampir_yuzugu", Ledger.SLOT_RANGED))

	GameState.collect("test/shield", 0, 0, &"tahta_kalkan")
	_check("kalkan yan ele giriyor ve menzilli silahın yerini alıyor (ikisi birden olmaz)",
		GameState.equip(&"tahta_kalkan")
			and GameState.ledger.equipped_in(Ledger.SLOT_OFFHAND) == &"tahta_kalkan"
			and GameState.equipped_count(&"av_yayi") == 0)
	GameState.collect("test/armor", 0, 0, &"deri_yelek")
	_check("zırh kendi yuvasına giriyor, aksesuar yuvasına girmiyor",
		not GameState.equip(&"deri_yelek", Ledger.SLOT_ACCESSORY_1)
			and GameState.equip(&"deri_yelek")
			and GameState.ledger.equipped_in(Ledger.SLOT_ARMOR) == &"deri_yelek"
			and GameState.stats.value(StatId.ARMOR) == 15.0)
	var old_save := {"souls": 5, "equipped": {"weapon": "", "accessory_1": "", "accessory_2": "", "ranged": "av_yayi"}}
	var old := Ledger.from_dict(old_save)
	_check("zırh yuvası olmayan eski kayıt yükleniyor (zırh boş, yan el yerinde)",
		old.equipped_in(Ledger.SLOT_ARMOR) == &"" and old.equipped_in(Ledger.SLOT_OFFHAND) == &"av_yayi")

	GameState.collect("test/ember", 0, 0, &"kor_kilici")
	GameState.equip(&"kor_kilici")
	var packet := CombatMath.make_packet(load(PLAYER_ATTACKS[0]) as AttackData, GameState.stats, 1, GameState.rng)
	_check("Kor Kılıcı'nın yakması vuruş paketine geçiyor",
		is_equal_approx(packet.burn, 0.25), "burn=%.2f" % packet.burn)

	GameState.flush_now()
	SaveManager.delete_all()
	GameState.load_game()
	_check("ilk açılışta Demir Kılıç elde ve kuşanılı (new_game ise çıplak el)",
		GameState.ledger.equipped_in(Ledger.SLOT_WEAPON) == GameState.STARTER_WEAPON
			and GameState.item_count(GameState.STARTER_WEAPON) == 1)
	GameState.new_game()


func _test_potions_and_chapter() -> void:
	section("İksirler ve bölümler")
	GameState.new_game()
	var full := GameState.max_potions()
	_check("yeni oyun 1. bölümde, dolu iksirlerle başlıyor",
		GameState.potions() == full and full == 2 and GameState.chapter() == 1,
		"iksir %d/%d, bölüm %d" % [GameState.potions(), full, GameState.chapter()])
	_check("can doluyken iksir içilmiyor (boşa gitmesin)",
		not GameState.can_drink() and GameState.drink_potion() == 0 and GameState.potions() == full)

	GameState.damage_player(60)
	var expected := GameState.potion_heal_amount()
	var healed := GameState.drink_potion()
	_check("iksir maksimum canın %35'ini iyileştirip bir şişe harcıyor",
		healed == expected and expected == 35 and GameState.potions() == full - 1,
		"iyileşen %d, beklenen %d" % [healed, expected])

	GameState.rest_at(&"test", ARENA)
	_check("tapınakta dinlenince can ve iksirler doluyor",
		GameState.potions() == full and GameState.health() == GameState.max_health())

	GameState.damage_player(60)
	GameState.drink_potion()
	GameState.damage_player(GameState.max_health())
	_check("ölünce (cezalı dinlenme) iksirler doluyor", GameState.potions() == full)

	GameState.damage_player(60)
	GameState.drink_potion()
	GameState.load_game()
	_check("oyun açılınca iksirler dolu (açılış dinlenmekle aynı)", GameState.potions() == full)

	GameState.damage_player(60)
	GameState.drink_potion()
	GameState.complete_chapter(1)
	_check("bölüm tamamlanınca sonraki bölüme geçiliyor ama iksir dolmuyor",
		GameState.chapter() == 2 and GameState.potions() == full - 1,
		"bölüm %d, iksir %d/%d" % [GameState.chapter(), GameState.potions(), full])
	GameState.complete_chapter(1)
	_check("geçilmiş bölümü yeniden tamamlamak bölümü geri almıyor", GameState.chapter() == 2)
	await get_tree().process_frame
	_check("bölüm diske hemen yazılıyor", _ledger_on_disk().chapter == 2)

	GameState.add_souls(10000)
	GameState.enter_shrine(&"test")
	var before := GameState.potions()
	GameState.upgrade_stat(StatId.POTION_COUNT)
	_check("iksir sayısı yükseltilince yeni şişe dolu geliyor",
		GameState.max_potions() == full + 1 and GameState.potions() == before + 1,
		"iksir %d/%d" % [GameState.potions(), GameState.max_potions()])
	var heal_before := GameState.potion_heal_amount()
	GameState.upgrade_stat(StatId.POTION_HEAL)
	_check("iksir gücü yükseltilince iyileştirme artıyor",
		GameState.potion_heal_amount() > heal_before,
		"%d -> %d" % [heal_before, GameState.potion_heal_amount()])
	GameState.exit_shrine(&"test")


func _test_ranged_balance() -> void:
	section("Menzilli silahlar")
	var library := load("res://resources/animations/player_anims.tres") as AnimationLibrary
	var combo_time := 0.0
	var combo_damage := 0.0
	for i in PLAYER_ATTACKS.size():
		combo_time += library.get_animation("attack_%d" % (i + 1)).length
		combo_damage += (load(PLAYER_ATTACKS[i]) as AttackData).damage
	var melee := combo_damage / combo_time

	var weapons: Array[RangedData] = []
	var names := PackedStringArray()
	var ratio_ok := true
	for item in GameState.ITEM_CATALOG.items:
		if item.slot != ItemData.Slot.RANGED:
			continue
		weapons.append(item.ranged)
		var ratio := item.ranged.effective_damage_per_second() / melee
		names.append("%s %%%d" % [item.display_name, roundi(ratio * 100.0)])
		if ratio < 0.2 or ratio > 0.45:
			ratio_ok = false
	_check("her menzilli silah, yanma ve zehir dahil, kombonun %20–45'i kadar hasar veriyor",
		ratio_ok and weapons.size() >= 5, ", ".join(names))

	var fastest := weapons[0]
	var piercing := weapons[0]
	var spread := weapons[0]
	for weapon in weapons:
		if weapon.cooldown < fastest.cooldown:
			fastest = weapon
		if weapon.pierce > piercing.pierce:
			piercing = weapon
		if weapon.count > spread.count:
			spread = weapon
	_check("her menzilli silahın kendine özgü bir artısı var (hız, delme, yelpaze)",
		fastest != piercing and piercing != spread and fastest != spread)


## Siluetli envanter: beş yuva, yuva seçince süzülen liste, stat paneli.
func _test_paper_doll() -> void:
	section("Siluet ve statlar")
	GameState.new_game()
	for item_id in [&"demir_kilic", &"kan_yuzugu", &"deri_yelek", &"kor_kilici"]:
		GameState.collect("test/doll_%s" % item_id, 0, 0, item_id)
	GameState.equip(&"demir_kilic")
	var game: GameMenu = load("res://scenes/ui/game_menu.tscn").instantiate()
	add_child(game)
	game.open_tab(&"inventory")
	var menu := game.inventory()

	var doll: PaperDoll = menu.paper_doll()
	var slots_ok := true
	for slot in Ledger.SLOTS:
		slots_ok = slots_ok and doll.slot_rect(slot).size.x > 0.0
	_check("siluette beş yuva var, kuşanılan eşyanın adı yuvasında",
		slots_ok and doll.slot_text(Ledger.SLOT_WEAPON).contains("Demir"),
		"silah yuvası: '%s'" % doll.slot_text(Ledger.SLOT_WEAPON))

	menu.select_slot(Ledger.SLOT_ARMOR)
	_check("yuva seçince liste yalnızca o yuvaya uyanları gösteriyor",
		menu.slot_filter() == Ledger.SLOT_ARMOR and menu.rows() == [&"deri_yelek"],
		", ".join(menu.rows()))

	menu.select_slot(Ledger.SLOT_ACCESSORY_2)
	menu.activate(menu.row_index(&"kan_yuzugu"))
	_check("listeden seçmek o yuvaya kuşanıyor",
		GameState.ledger.equipped_in(Ledger.SLOT_ACCESSORY_2) == &"kan_yuzugu", menu.message())
	menu.select_slot(Ledger.SLOT_ACCESSORY_2)
	_check("aynı yuvaya yeniden dokunmak süzmeyi kaldırıyor", menu.slot_filter() == &"")

	var before := "\n".join(menu.stat_lines())
	GameState.equip(&"kor_kilici")
	var after := "\n".join(menu.stat_lines())
	_check("stat panelinde can, hasar, saldırı hızı her zaman; yakma kılıçla çıkıyor",
		before.contains("Can") and before.contains("Hasar") and before.contains("Saldırı hızı")
			and not before.contains("Yakma") and after.contains("Yakma"), after)
	game.close()
	game.queue_free()


func _test_inventory_menu() -> void:
	section("Envanter menüsü")
	GameState.new_game()
	for i in 3:
		GameState.collect("test/menu_ring_%d" % i, 0, 0, &"vampir_yuzugu")
	GameState.collect("test/menu_sword", 0, 0, &"gumus_pala")
	var game: GameMenu = load("res://scenes/ui/game_menu.tscn").instantiate()
	add_child(game)
	await get_tree().process_frame
	game.open_tab(&"inventory")
	var menu := game.inventory()
	_check("açılınca oyun duruyor; menü Envanter başlığında",
		get_tree().paused and game.current_tab() == &"inventory", String(game.current_tab()))

	menu.activate(menu.row_index(&"vampir_yuzugu"))
	menu.activate(menu.row_index(&"vampir_yuzugu"))
	_check("çantadaki yüzükler menüden iki aksesuar yuvasına kuşanılıyor",
		GameState.equipped_count(&"vampir_yuzugu") == 2)
	menu.activate(menu.row_index(&"vampir_yuzugu"))
	_check("yuvalar doluyken aynı eşya seçilince bir kopyası çıkarılıyor",
		GameState.equipped_count(&"vampir_yuzugu") == 1 and "çıkarıldı" in menu.message(),
		menu.message())

	menu.activate(menu.row_index(&"gumus_pala"))
	menu.activate(menu.row_index(&"gumus_pala"))
	_check("silah kuşanılıyor ama çıkarılamıyor, yalnızca değiştiriliyor",
		GameState.ledger.equipped_in(Ledger.SLOT_WEAPON) == &"gumus_pala"
			and "çıkarılmaz" in menu.message(), menu.message())

	game.close()
	_check("kapanınca oyun devam ediyor", not get_tree().paused)

	GameState.enter_shrine(&"test")
	GameState.enter_shop(&"test")
	game.open_tab(&"inventory")
	_check("tapınakta ve tezgâhta da envanterde satış yok; satış ve yükseltme kendi menülerinde",
		not menu.has_method("sell_selected") and not menu.has_method("switch_tab"))
	game.close()
	var other := MenuPanel.new()
	add_child(other)
	other.open()
	_check("başka bir menü açıkken oyun menüsü açılmıyor",
		not game.open_tab(&"inventory") and not game.is_open() and other.is_open())
	other.close()
	other.queue_free()
	GameState.exit_shrine(&"test")
	GameState.exit_shop(&"test")
	game.queue_free()


func _test_shrine_menu() -> void:
	section("Tapınak menüsü")
	GameState.new_game()
	GameState.enter_shrine(&"test")
	var menu: ShrineMenu = load("res://scenes/ui/shrine_menu.tscn").instantiate()
	add_child(menu)
	await get_tree().process_frame
	UiEvents.shrine_menu_requested.emit(&"test", ARENA)
	await get_tree().process_frame
	var upgradable := GameState.STAT_TABLE.stats.filter(func(d: StatDef) -> bool: return d.upgradable).size()
	_check("istekle açılıyor, oyunu durduruyor, her yükseltilebilir stat'a bir satır",
		menu.is_open() and get_tree().paused and menu.rows().size() == upgradable
			and menu.row_for(StatId.MAX_HEALTH) != null and menu.row_for(StatId.DAMAGE) != null,
		"açık=%s, satır=%d/%d" % [menu.is_open(), menu.rows().size(), upgradable])
	_check("ilk satırlar maksimum can ve hasar",
		menu.rows()[0].stat == StatId.MAX_HEALTH and menu.rows()[1].stat == StatId.DAMAGE)
	_check("menüde Dinlen düğmesi yok (dinlenme dokununca oluyor)", not menu.has_method("rest_button"))
	var row := menu.row_for(StatId.DAMAGE)
	_check("ruh yokken Yükselt düğmesi kapalı", row.button().disabled, row.button().text)
	GameState.add_souls(GameState.upgrade_cost(StatId.DAMAGE))
	await get_tree().process_frame
	_check("ruh yetince düğme açılıyor (sinyalle)", not row.button().disabled, row.button().text)
	var level := GameState.ledger.level(StatId.DAMAGE)
	row.button().pressed.emit()
	await get_tree().process_frame
	_check("tıklayınca ruh düşüyor, seviye artıyor, düğme yeniden kapalı",
		GameState.ledger.level(StatId.DAMAGE) == level + 1 and GameState.souls() == 0
			and row.button().disabled,
		"seviye %d -> %d, ruh %d" % [level, GameState.ledger.level(StatId.DAMAGE), GameState.souls()])
	var heal := GameState.STAT_TABLE.find(StatId.POTION_HEAL)
	GameState.ledger.stat_levels[StatId.POTION_HEAL] = heal.max_level()
	GameState.add_souls(100000)
	await get_tree().process_frame
	var top := menu.row_for(StatId.POTION_HEAL)
	_check("tavandaki stat 'En üst' ve kapalı",
		top.button().text == "En üst" and top.button().disabled, top.button().text)
	menu.close()
	_check("Kapat menüyü kapatıp oyunu devam ettiriyor", not menu.is_open() and not get_tree().paused)
	menu.queue_free()
	await get_tree().process_frame

	# Dinlenme bayrağı: bir kez verilir, ölüm siler.
	GameState.rest_at(&"test", ARENA)
	_check("dinlenince bekleyen menü bayrağı kuruluyor ve kontrol noktası yazılıyor",
		GameState.pending_shrine_menu == &"test" and GameState.checkpoint.shrine_id == &"test")
	GameState.damage_player(GameState.max_health())
	_check("ölüm bekleyen menüyü siliyor", GameState.pending_shrine_menu == &"")
	GameState.rest_at(&"test", ARENA)
	var fresh: ShrineMenu = load("res://scenes/ui/shrine_menu.tscn").instantiate()
	add_child(fresh)
	await get_tree().process_frame
	_check("yeni sahnedeki menü dinlenmeden sonra kendiliğinden açılıyor ve bayrağı tüketiyor",
		fresh.is_open() and fresh.shrine_id() == &"test" and GameState.pending_shrine_menu == &"")
	fresh.close()
	fresh.queue_free()
	# Açılamadığı anda (oyun durmuş) bekliyor, karartma bitince açılıyor.
	GameState.rest_at(&"test", ARENA)
	get_tree().paused = true
	var waiting: ShrineMenu = load("res://scenes/ui/shrine_menu.tscn").instantiate()
	add_child(waiting)
	await get_tree().process_frame
	var opened_early := waiting.is_open()
	get_tree().paused = false
	SceneFader.fading_changed.emit(false)
	await get_tree().process_frame
	_check("açılamazken bayrak kaybolmuyor, karartma bitince menü açılıyor",
		not opened_early and waiting.is_open() and GameState.pending_shrine_menu == &"")
	waiting.close()
	waiting.queue_free()
	GameState.exit_shrine(&"test")


func _test_shop_menu() -> void:
	section("Dükkân menüsü")
	GameState.new_game()
	GameState.enter_shop(&"test")
	var menu: ShopMenu = load("res://scenes/ui/shop_menu.tscn").instantiate()
	add_child(menu)
	await get_tree().process_frame
	var stock: Array[StringName] = [&"demir_kilic", &"kan_yuzugu"]
	UiEvents.shop_requested.emit(&"test", stock)
	await get_tree().process_frame
	_check("istekle açılıyor, oyunu durduruyor, stoktaki her eşyaya bir satır",
		menu.is_open() and get_tree().paused and menu.tab() == &"buy" and menu.rows().size() == 2,
		"açık=%s, sekme=%s, satır=%d" % [menu.is_open(), menu.tab(), menu.rows().size()])
	var sword := menu.row_for(&"demir_kilic")
	_check("altın yetmezken Al kapalı", sword.button().disabled, sword.button().text)
	var price := GameState.ITEM_CATALOG.find(&"demir_kilic").price
	GameState.add_gold(price)
	await get_tree().process_frame
	menu.select(&"demir_kilic")
	_check("altın yetince Al açık; ayrıntı boş yuvaya takılacağını söylüyor",
		not sword.button().disabled and menu.details_text().contains("takılır"), menu.details_text())
	sword.button().pressed.emit()
	sword.button().pressed.emit()
	await get_tree().process_frame
	_check("tek eşyalık altınla iki dokunuş tek alım yapıyor, altın eksiye düşmüyor",
		GameState.item_count(&"demir_kilic") == 1 and GameState.gold() == 0,
		"adet=%d, altın=%d" % [GameState.item_count(&"demir_kilic"), GameState.gold()])
	_check("alınan kılıç kuşanıldı, Al yeniden kapalı",
		GameState.ledger.equipped_in(Ledger.SLOT_WEAPON) == &"demir_kilic" and sword.button().disabled)
	GameState.add_gold(GameState.ITEM_CATALOG.find(&"demir_kilic").price)
	await get_tree().process_frame
	menu.select(&"demir_kilic")
	_check("yuva doluyken ayrıntı çantaya gideceğini söylüyor", menu.details_text().contains("çantaya"),
		menu.details_text())
	GameState.collect("test/shop_extra", 0, 0, &"demir_kilic")
	menu.show_tab(&"sell")
	await get_tree().process_frame
	var sell := menu.row_for(&"demir_kilic")
	_check("Sat sekmesi fazla kopyayı listeliyor", menu.tab() == &"sell" and sell != null)
	var gold_before := GameState.gold()
	sell.button().pressed.emit()
	await get_tree().process_frame
	var left := menu.row_for(&"demir_kilic")
	_check("Sat fazla kopyayı satıyor, kuşanılanı satmıyor",
		GameState.item_count(&"demir_kilic") == 1
			and GameState.gold() == gold_before + GameState.sell_price(&"demir_kilic")
			and (left == null or left.button().disabled),
		"adet=%d, altın %d -> %d" % [GameState.item_count(&"demir_kilic"), gold_before, GameState.gold()])
	menu.show_tab(&"buy")
	GameState.add_gold(-GameState.gold())
	await get_tree().process_frame
	var ring := menu.row_for(&"kan_yuzugu")
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	ring.gui_input.emit(click)
	await get_tree().process_frame
	_check("parası yetmeyen eşyanın satırına dokununca ayrıntısı görünüyor",
		ring.button().disabled
			and menu.details_text().begins_with(GameState.ITEM_CATALOG.find(&"kan_yuzugu").display_name),
		menu.details_text())
	menu.close()
	_check("kapanınca oyun devam ediyor", not get_tree().paused)
	GameState.exit_shop(&"test")
	menu.queue_free()


## Telefonda (büyük menü yazısı) uzun stok ve uzun açıklama: pencere
## ekrandan taşmıyor, liste kayıyor, parmakla sürüklemek satırdan ve
## düğmeden de listeye ulaşıyor.
func _test_shop_menu_fits() -> void:
	section("Dükkân menüsü ekrana sığıyor")
	GameState.new_game()
	GameState.enter_shop(&"test")
	Settings.set_value("ui_scale", 1.5)
	# Telefonun ekran oranı (ekran görüntüsündeki 2000×923).
	var window_size := get_window().size
	get_window().size = Vector2i(2000, 923)
	await get_tree().process_frame
	var menu: ShopMenu = load("res://scenes/ui/shop_menu.tscn").instantiate()
	add_child(menu)
	await get_tree().process_frame
	var stock: Array[StringName] = []
	var longest: StringName = &""
	for item in GameState.ITEM_CATALOG.items:
		stock.append(item.id)
		if longest == &"" or item.description.length() > GameState.ITEM_CATALOG.find(longest).description.length():
			longest = item.id
	UiEvents.shop_requested.emit(&"test", stock)
	menu.select(longest)
	for _i in 3:
		await get_tree().process_frame
	var view := menu.get_viewport().get_visible_rect().size / menu.scale.x
	var panel := menu.get_node(^"Center/Panel") as Control
	var rect := panel.get_global_rect()
	_check("uzun açıklamayla bile pencere görünür alanın içinde",
		Rect2(Vector2.ZERO, view).encloses(rect), "pencere %s, alan %s" % [rect, view])
	var scroll := menu.get_node(^"%Scroll") as ScrollContainer
	var bar := scroll.get_v_scroll_bar()
	_check("uzun stok kaydırılabiliyor", bar.max_value > bar.page + 1.0,
		"içerik %.0f, görünen %.0f" % [bar.max_value, bar.page])
	var row := menu.rows()[0]
	_check("satır ve düğmesi sürüklemeyi listeye geçiriyor (dokunmatik kaydırma)",
		row.mouse_filter == Control.MOUSE_FILTER_PASS
			and row.button().mouse_filter == Control.MOUSE_FILTER_PASS)
	menu.close()
	get_window().size = window_size
	Settings.set_value("ui_scale", 0.0)
	GameState.exit_shop(&"test")
	menu.queue_free()


# ---------------------------------------------------------------------------
# Defter: anında yazılan her şey
# ---------------------------------------------------------------------------

func _test_shop() -> void:
	section("Dükkân (yalnızca tezgâhta)")
	GameState.new_game()
	GameState.add_gold(100)
	_check("tezgâh dışında satın alma reddediliyor",
		not GameState.buy_item(&"kan_yuzugu"))
	GameState.enter_shop(&"test")
	_check("yetersiz altınla satın alma reddediliyor",
		not GameState.buy_item(&"kan_yuzugu") and GameState.gold() == 100)

	GameState.add_gold(400)
	var bought := GameState.buy_item(&"kan_yuzugu")
	_check("satın alma altını düşüp eşyayı envantere koyuyor",
		bought and GameState.gold() == 350 and GameState.item_count(&"kan_yuzugu") == 1,
		"altın=%d, adet=%d" % [GameState.gold(), GameState.item_count(&"kan_yuzugu")])

	await get_tree().process_frame
	var disk := _ledger_on_disk()
	_check("ödeme ve eşya aynı yazmada diske gitti",
		disk.gold == 350 and disk.count(&"kan_yuzugu") == 1,
		"diskte altın=%d, adet=%d" % [disk.gold, disk.count(&"kan_yuzugu")])

	GameState.load_game()
	_check("oyunu kapatıp açınca altın iade edilmiyor (kopyalama açığı yok)",
		GameState.gold() == 350 and GameState.item_count(&"kan_yuzugu") == 1,
		"altın=%d, adet=%d" % [GameState.gold(), GameState.item_count(&"kan_yuzugu")])
	GameState.exit_shop(&"test")

	section("Satın alınca boş yuvaya kuşanma")
	GameState.new_game()
	GameState.add_gold(5000)
	GameState.enter_shrine(&"test")
	_check("tapınakta ama tezgâhta değilken alım reddediliyor",
		not GameState.buy_item(&"kan_yuzugu"))
	GameState.exit_shrine(&"test")
	GameState.enter_shop(&"test")
	var dmg_before := GameState.stats.value(StatId.DAMAGE)
	GameState.buy_item(&"demir_kilic")
	_check("boş silah yuvasına alınan kılıç kuşanılıyor ve stat geliyor",
		GameState.ledger.equipped_in(Ledger.SLOT_WEAPON) == &"demir_kilic"
			and GameState.stats.value(StatId.DAMAGE) > dmg_before,
		"silah=%s, hasar %.2f -> %.2f" % [GameState.ledger.equipped_in(Ledger.SLOT_WEAPON),
			dmg_before, GameState.stats.value(StatId.DAMAGE)])
	GameState.buy_item(&"gumus_pala")
	_check("dolu yuvada alınan eşya çantaya giriyor, eldeki değişmiyor",
		GameState.ledger.equipped_in(Ledger.SLOT_WEAPON) == &"demir_kilic"
			and GameState.item_count(&"gumus_pala") == 1)
	for _i in 3:
		GameState.buy_item(&"kan_yuzugu")
	_check("iki yüzük yuvası dolunca üçüncü yüzük çantada",
		GameState.equipped_count(&"kan_yuzugu") == 2 and GameState.item_count(&"kan_yuzugu") == 3,
		"takılı=%d, adet=%d" % [GameState.equipped_count(&"kan_yuzugu"), GameState.item_count(&"kan_yuzugu")])
	await get_tree().process_frame
	var bought_disk := _ledger_on_disk()
	_check("alım, kuşanma ve altın aynı yazmada diskte",
		bought_disk.equipped_in(Ledger.SLOT_WEAPON) == &"demir_kilic"
			and bought_disk.gold == GameState.gold())
	# Tavan: kritik sonuna kadar yükseltilmiş, üstüne kritik veren silah ve
	# iki tılsım alınıyor; değer tavanı aşmıyor.
	var crit := GameState.STAT_TABLE.find(StatId.CRIT_CHANCE)
	GameState.ledger.stat_levels[StatId.CRIT_CHANCE] = crit.max_level()
	GameState.unequip(Ledger.SLOT_ACCESSORY_1)
	GameState.unequip(Ledger.SLOT_ACCESSORY_2)
	GameState.add_gold(100000)
	GameState.buy_item(&"keskinlik_tilsimi")
	GameState.buy_item(&"keskinlik_tilsimi")
	GameState.buy_item(&"ejder_disi")
	GameState.equip(&"ejder_disi")
	_check("alınan eşyalar stat'ı tavanın üstüne çıkarmıyor",
		GameState.stats.value(StatId.CRIT_CHANCE) <= crit.cap + 0.0001
			and GameState.stats.value(StatId.CRIT_CHANCE) > crit.value_at(crit.max_level()),
		"kritik %%%.1f / tavan %%%.1f" % [GameState.stats.value(StatId.CRIT_CHANCE) * 100.0, crit.cap * 100.0])
	GameState.exit_shop(&"test")
	_check("tezgâhtan çıkınca alım reddediliyor", not GameState.buy_item(&"kan_yuzugu"))


func _test_collect() -> void:
	section("Sandık ve kalıcı bayraklar")
	GameState.new_game()
	var first := GameState.collect("test/chest", 100, 50, &"delici_tilsim")
	var second := GameState.collect("test/chest", 100, 50, &"delici_tilsim")
	_check("sandık bir kez açılıyor, ikinci açılış ödül vermiyor",
		first and not second and GameState.souls() == 100 and GameState.gold() == 50
			and GameState.item_count(&"delici_tilsim") == 1,
		"ruh=%d, altın=%d, adet=%d" % [
			GameState.souls(), GameState.gold(), GameState.item_count(&"delici_tilsim")])

	await get_tree().process_frame
	var disk := _ledger_on_disk()
	_check("açıldığı an diske yazıldı (bayrak, ruh, altın, eşya birlikte)",
		disk.has_flag("test/chest") and disk.souls == 100 and disk.gold == 50
			and disk.count(&"delici_tilsim") == 1)

	GameState.damage_player(GameState.max_health())
	_check("öldükten sonra sandık açık, eşya envanterde",
		GameState.has_flag("test/chest") and GameState.item_count(&"delici_tilsim") == 1)
	GameState.load_game()
	_check("oyunu kapatıp açınca da öyle",
		GameState.has_flag("test/chest") and GameState.item_count(&"delici_tilsim") == 1)


func _test_enemy_reward() -> void:
	section("Düşman ödülü")
	GameState.new_game()
	var dummy: Dummy = load(DUMMY).instantiate()
	add_child(dummy)
	await get_tree().physics_frame

	var packet := DamagePacket.new()
	packet.amount = 10000
	dummy.hurtbox.take_hit(packet)
	_check("düşen can kalan canla sınırlı (can çalma şişmesin)",
		packet.dealt == dummy.max_health, "düşen=%d, can=%d" % [packet.dealt, dummy.max_health])
	_check("yenilen kukla ruhu ve altını veriyor",
		GameState.souls() == dummy.data.souls and GameState.gold() == dummy.data.gold,
		"ruh=%d, altın=%d" % [GameState.souls(), GameState.gold()])

	await get_tree().process_frame
	var disk := _ledger_on_disk()
	_check("ödül kesildiği an diske yazıldı",
		disk.souls == dummy.data.souls and disk.gold == dummy.data.gold)
	dummy.queue_free()


func _test_death() -> void:
	section("Ölüm: cezalı dinlenme")
	GameState.new_game()
	GameState.add_souls(1000)
	GameState.register_kill("test/enemy")
	var lost := [-1]
	var spawn := [&""]
	var on_died := func(amount: int) -> void: lost[0] = amount
	var on_respawn := func(_path: String, spawn_id: StringName) -> void: spawn[0] = spawn_id
	GameState.player_died.connect(on_died)
	GameState.respawn_requested.connect(on_respawn)

	GameState.damage_player(GameState.max_health())
	_check("ruhların %30'u siliniyor",
		lost[0] == 300 and GameState.souls() == 700,
		"kaybedilen=%d, kalan=%d" % [lost[0], GameState.souls()])
	_check("can doluyor", GameState.health() == GameState.max_health())
	_check("geçici düşmanlar yeniden doğuyor", not GameState.is_killed("test/enemy"))
	_check("son tapınakta doğma isteniyor", spawn[0] == GameState.checkpoint.shrine_id)
	_check("ceza diske hemen yazıldı", _ledger_on_disk().souls == 700)

	GameState.add_souls(333 - GameState.souls())
	GameState.damage_player(GameState.max_health())
	_check("kesirli kayıp aşağı yuvarlanıyor (333 -> 99 kayıp)",
		lost[0] == 99 and GameState.souls() == 234,
		"kaybedilen=%d, kalan=%d" % [lost[0], GameState.souls()])

	GameState.player_died.disconnect(on_died)
	GameState.respawn_requested.disconnect(on_respawn)


# ---------------------------------------------------------------------------
# Kontrol noktası ve yükleme
# ---------------------------------------------------------------------------

func _test_rest_and_load() -> void:
	section("Dinlenme ve yükleme")
	GameState.new_game()
	GameState.register_kill("test/enemy")
	GameState.damage_player(30)
	GameState.rest_at(&"test_shrine", ARENA)
	_check("dinlenince can doluyor, geçici düşmanlar geri geliyor",
		GameState.health() == GameState.max_health() and not GameState.is_killed("test/enemy"))

	var on_disk := Checkpoint.from_dict(SaveManager.read(SaveManager.CHECKPOINT))
	_check("kontrol noktası diske yazıldı",
		on_disk.shrine_id == &"test_shrine" and on_disk.scene_path == ARENA,
		"tapınak=%s" % on_disk.shrine_id)

	# Aynı karede kazanılıp henüz yazılmamış ruh yüklemede kaybolmamalı.
	GameState.add_souls(55)
	GameState.load_game()
	_check("yükleyince son tapınaktan devam ediliyor",
		GameState.checkpoint.shrine_id == &"test_shrine"
			and GameState._pending_spawn == &"test_shrine")
	_check("kapatıp açmak ceza vermiyor ve bekleyen yazmayı kaybetmiyor",
		GameState.souls() == 55, "ruh=%d" % GameState.souls())


func _test_save_robustness() -> void:
	section("Kayıt dosyası dayanıklılığı")
	GameState.new_game()
	GameState.add_souls(10)
	GameState.flush_now()
	GameState.add_souls(10)
	GameState.flush_now()
	var path := ProjectSettings.globalize_path(SaveManager.path_of(SaveManager.LEDGER))
	_check("her yazmada bir önceki sürüm .bak olarak duruyor, .tmp kalmıyor",
		FileAccess.file_exists(path + ".bak") and not FileAccess.file_exists(path + ".tmp"))

	var broken := FileAccess.open(path, FileAccess.WRITE)
	broken.store_string("{\"version\": 1, \"data\": {\"souls\": 2")
	broken.close()
	var recovered := _ledger_on_disk()
	_check("asıl dosya yarım kalmışsa yedekten okunuyor",
		recovered.souls == 10, "okunan ruh=%d" % recovered.souls)

	GameState.flush_now()
	var loaded := _ledger_on_disk()
	_check("JSON'dan dönen sayılar tam sayıya çevriliyor",
		typeof(loaded.souls) == TYPE_INT and loaded.souls == 20)

	var future := FileAccess.open(path, FileAccess.WRITE)
	future.store_string(JSON.stringify({"version": SaveManager.VERSION + 1, "data": {"souls": 999}}))
	future.close()
	var future_read := SaveManager.read(SaveManager.LEDGER)
	var refused := SaveManager.write(SaveManager.LEDGER, {"souls": 1})
	var still_there = JSON.parse_string(FileAccess.get_file_as_string(path))
	_check("oyundan yeni sürümün kaydı okunmuyor ve üzerine yazılmıyor",
		future_read.is_empty() and refused != OK
			and still_there is Dictionary
			and int(still_there.get("version", 0)) == SaveManager.VERSION + 1)


# ---------------------------------------------------------------------------
# Savaş formülleri
# ---------------------------------------------------------------------------

func _test_combat_math() -> void:
	section("Savaş formülleri")
	_check("zırhsız hasar aynen geçiyor", CombatMath.mitigate(100, 0.0, 0.0) == 100)
	_check("100 zırh hasarı yarıya indiriyor", CombatMath.mitigate(100, 100.0, 0.0) == 50)
	_check("%50 zırh delme, 100 zırhı 50'ye indiriyor",
		CombatMath.mitigate(100, 100.0, 0.5) == 67,
		"%d" % CombatMath.mitigate(100, 100.0, 0.5))
	_check("ne kadar zırh olursa olsun vuruş en az 1 can götürüyor",
		CombatMath.mitigate(1, 100000.0, 0.0) == 1)

	var rng := RandomNumberGenerator.new()
	rng.seed = 1234
	var never := true
	var always := true
	var crits := 0
	for _i in 4000:
		if CombatMath.roll_crit(0.0, rng):
			never = false
		if not CombatMath.roll_crit(1.0, rng):
			always = false
		if CombatMath.roll_crit(0.25, rng):
			crits += 1
	_check("%0 kritik hiç, %100 kritik her zaman", never and always)
	var rate := crits / 4000.0
	_check("%25 kritik şansı gerçekten ~%25 tutuyor",
		absf(rate - 0.25) < 0.03, "4000 zarda %.3f" % rate)

	var attack: AttackData = load("res://resources/attacks/attack_3.tres")
	var plain := CombatMath.make_packet(attack, null, -1, rng)
	_check("statsız paket taban hasarı ve yöne çevrilmiş savrulmayı taşıyor",
		plain.amount == attack.damage and is_equal_approx(plain.knockback.x, -attack.knockback.x)
			and not plain.is_crit)

	var catalog := ItemCatalog.new()
	catalog.items.append(_item(&"lucky", StatId.CRIT_CHANCE, 0.5))
	var stats := PlayerStats.new(GameState.STAT_TABLE, catalog)
	var ledger := Ledger.new()
	ledger.equipped[Ledger.SLOT_ACCESSORY_1] = &"lucky"
	stats.rebuild(ledger)
	var amounts := {}
	var crit_stop_ok := true
	for _i in 200:
		var packet := CombatMath.make_packet(attack, stats, 1, rng)
		amounts[packet.amount] = true
		if packet.is_crit and not is_equal_approx(packet.hit_stop, attack.hit_stop * CombatMath.CRIT_HIT_STOP):
			crit_stop_ok = false
	var expected_crit := roundi(attack.damage * GameState.STAT_TABLE.find(StatId.CRIT_MULTIPLIER).base)
	_check("kritik hasarı kritik çarpanıyla büyütüyor",
		amounts.has(attack.damage) and amounts.has(expected_crit) and amounts.size() == 2,
		"görülen: %s, beklenen: %d ve %d" % [str(amounts.keys()), attack.damage, expected_crit])
	_check("kritik vuruşun donması daha uzun", crit_stop_ok)


# ---------------------------------------------------------------------------
# Sahnedeki kimlikler
# ---------------------------------------------------------------------------

## Bu aşamanın tasarım iddiaları. Sayıları değiştirmek serbest; bu
## kontroller, değişikliğin tasarımı sessizce bozup bozmadığını söylüyor.
func _test_content_balance() -> void:
	section("İçerik ve denge")
	for stat in [StatId.MAX_HEALTH, StatId.DAMAGE, StatId.CRIT_CHANCE]:
		var def := GameState.STAT_TABLE.find(stat)
		var label := StatId.display_name(stat)
		var ratios := PackedStringArray()
		var exponential := def.level_costs.size() >= 2
		for i in range(1, def.level_costs.size()):
			var ratio := float(def.level_costs[i]) / float(def.level_costs[i - 1])
			ratios.append("%.2f" % ratio)
			if ratio < 1.25 or ratio > 1.6:
				exponential = false
		_check("%s: tapınakta tam 10 seviye" % label,
			def.max_level() == 10, "en üst=%d" % def.max_level())
		_check("%s: her seviyenin fiyatı bir öncekinin 1.25–1.6 katı" % label,
			exponential, ", ".join(ratios))
		_check("%s: 10. seviye tavanın altında, eşyalara yer kalıyor" % label,
			def.value_at(def.max_level()) < def.cap,
			"%.2f < %.2f" % [def.value_at(def.max_level()), def.cap])

	# Katalog: her yuvada yeterince seçenek, her nadirlikten eşya.
	var per_slot := {}
	var per_rarity := {}
	var over_cap := PackedStringArray()
	var trait_problems := PackedStringArray()
	const MIN_TRAITS := [1, 1, 2, 2, 3]
	const MAX_TRAITS := [1, 2, 3, 3, 5]
	for item in GameState.ITEM_CATALOG.items:
		per_slot[item.slot] = int(per_slot.get(item.slot, 0)) + 1
		if not per_rarity.has(item.rarity):
			per_rarity[item.rarity] = []
		per_rarity[item.rarity].append(item)
		var traits := item.trait_count()
		if traits < MIN_TRAITS[item.rarity] or traits > MAX_TRAITS[item.rarity]:
			trait_problems.append("%s (%s, %d)" % [item.id, item.rarity_name(), traits])
		var copies := 2 if item.slot == ItemData.Slot.ACCESSORY else 1
		for mod in item.modifiers:
			var def := GameState.STAT_TABLE.find(StringName(mod.stat))
			if def.base + mod.value * copies > def.cap + 0.0001:
				over_cap.append("%s/%s" % [item.id, mod.stat])
	_check("her yuvada seçenek var (silah 5+, zırh 5+, aksesuar 10+, menzilli 5+, kalkan 4+)",
		per_slot.get(ItemData.Slot.WEAPON, 0) >= 5 and per_slot.get(ItemData.Slot.ARMOR, 0) >= 5
			and per_slot.get(ItemData.Slot.ACCESSORY, 0) >= 10 and per_slot.get(ItemData.Slot.RANGED, 0) >= 5
			and per_slot.get(ItemData.Slot.SHIELD, 0) >= 4, str(per_slot))
	_check("beş nadirliğin hepsinden eşya var", per_rarity.size() == 5, str(per_rarity.keys()))
	_check("nadirlik özellik sayısını belirliyor (sıradan 1, nadir 1–2, özel 2–3, epik 2–3, efsanevi 3+)",
		trait_problems.is_empty(), ", ".join(trait_problems))
	var averages := PackedStringArray()
	var price_ok := true
	var last := 0.0
	for rarity in range(5):
		var total := 0.0
		for item in per_rarity.get(rarity, []):
			total += item.price
		var average: float = total / maxi(per_rarity.get(rarity, []).size(), 1)
		averages.append("%s %d" % [ItemData.RARITY_NAMES[rarity], roundi(average)])
		if average <= last:
			price_ok = false
		last = average
	_check("nadirlik arttıkça ortalama fiyat artıyor", price_ok, ", ".join(averages))
	_check("hiçbir eşya tek başına tavanı aşmıyor (aksesuar iki tane takılsa bile)",
		over_cap.is_empty(), ", ".join(over_cap))

	var sources := _item_sources()
	var nowhere := PackedStringArray()
	var legendary_in_shop := PackedStringArray()
	for item in GameState.ITEM_CATALOG.items:
		if not sources.has(item.id):
			nowhere.append(String(item.id))
		elif item.rarity == ItemData.Rarity.LEGENDARY and sources[item.id] == "dükkân":
			legendary_in_shop.append(String(item.id))
	_check("her eşya oyunda bir yerden elde ediliyor (dükkân, sandık, boss)",
		nowhere.is_empty(), ", ".join(nowhere))
	_check("efsanevi eşyalar satılmıyor: sandıktan ya da boss'tan çıkıyor",
		legendary_in_shop.is_empty(), ", ".join(legendary_in_shop))

	var shields_ok := true
	for item in GameState.ITEM_CATALOG.items:
		if item.slot == ItemData.Slot.SHIELD and (item.shield == null
				or item.shield.block_reduction <= 0.0 or item.shield.perfect_window <= 0.0):
			shields_ok = false
	_check("her kalkanın blok ayarı var", shields_ok)

	# Kılıç gücü ölçüsü: (1 + hasar) × (1 + saldırı hızı) × zırh çarpanı.
	var armor: float = (load("res://data/enemies/armored_dummy.tres") as EnemyData).armor
	var starter := GameState.ITEM_CATALOG.find(&"demir_kilic")
	var pala := GameState.ITEM_CATALOG.find(&"gumus_pala")
	var kemik := GameState.ITEM_CATALOG.find(&"kemikkiran")
	var max_levels := GameState.STAT_TABLE.find(StatId.DAMAGE).value_at(10) - 1.0
	_check("dükkân kılıçlarının ikisi de başlangıç kılıcından güçlü",
		_sword_power(pala, 0.0, 0.0) > _sword_power(starter, 0.0, 0.0)
			and _sword_power(kemik, 0.0, 0.0) > _sword_power(starter, 0.0, 0.0),
		"Demir %.2f, Pala %.2f, Kemikkıran %.2f" % [
			_sword_power(starter, 0.0, 0.0), _sword_power(pala, 0.0, 0.0), _sword_power(kemik, 0.0, 0.0)])
	_check("zırhlı düşmanda Kemikkıran en az %15 önde",
		_sword_power(kemik, 0.0, armor) > _sword_power(pala, 0.0, armor) * 1.15,
		"Pala %.3f, Kemikkıran %.3f" % [_sword_power(pala, 0.0, armor), _sword_power(kemik, 0.0, armor)])
	var pala_late := _sword_power(pala, max_levels, 0.0)
	var kemik_late := _sword_power(kemik, max_levels, 0.0)
	_check("hasar 10. seviyedeyken zırhsız düşmanda Gümüş Pala yetişiyor (fark %3'ten az)",
		absf(pala_late - kemik_late) / kemik_late < 0.03,
		"Pala %.3f, Kemikkıran %.3f" % [pala_late, kemik_late])
	_check("güçlü kılıç pahalı", kemik.price > pala.price and pala.price > starter.price)

	# Aksesuarlar: fiyat, anında verdikleri ortalama hasar artışıyla aynı sırada.
	var mult_base := GameState.STAT_TABLE.find(StatId.CRIT_MULTIPLIER).base
	var wind := GameState.ITEM_CATALOG.find(&"ruzgar_yuzugu")
	var edge := GameState.ITEM_CATALOG.find(&"keskinlik_tilsimi")
	var vampire := GameState.ITEM_CATALOG.find(&"vampir_yuzugu")
	var wind_gain := _mod_sum(wind, StatId.ATTACK_SPEED)
	var edge_gain := _mod_sum(edge, StatId.CRIT_CHANCE) \
		* (mult_base + _mod_sum(edge, StatId.CRIT_MULTIPLIER) - 1.0)
	# Tapınakta kritik sonuna kadar + iki Keskinlik Tılsımı: tavana çarpıp
	# tılsımın bir kısmının boşa gitmemesi gerekiyor.
	var crit_def := GameState.STAT_TABLE.find(StatId.CRIT_CHANCE)
	var crit_full := crit_def.value_at(crit_def.max_level()) + 2.0 * _mod_sum(edge, StatId.CRIT_CHANCE)
	_check("tapınakta kritik sonuna kadar + iki Keskinlik Tılsımı tavana çarpmıyor",
		crit_full <= crit_def.cap + 0.0001, "%%%d / tavan %%%d" % [
			roundi(crit_full * 100.0), roundi(crit_def.cap * 100.0)])
	_check("aksesuar fiyatları hasar artışına göre sıralı (Rüzgar > Keskinlik > Vampir)",
		wind_gain > edge_gain and wind.price > edge.price and edge.price > vampire.price,
		"Rüzgar +%%%d / %d altın, Keskinlik +%%%d / %d altın, Vampir can çalma / %d altın" % [
			roundi(wind_gain * 100.0), wind.price, roundi(edge_gain * 100.0), edge.price, vampire.price])


## Bölge tablosunun hedefleri (docs/denge.md). Her düşman türü, kendi
## bölgesindeki beklenen oyuncu gücüne karşı ölçülüyor:
##   - sıradan düşman bölgeye girerken 1–4 komboda ölür, bölge sonunda
##     daha çabuk (yükseltmeler hissedilmeli)
##   - oyuncu bölgeye girerken sıradan düşmanın 6–12 darbesiyle ölür
##   - boss, bölge sonundaki güçle 8–20 kombo sürer, oyuncuyu 5–10 darbede yener
##   - her bölgenin geliri, hedefinin ±%15'i içinde
## Boss ganimetinin düşme şansı nadirliğe bağlı. Oranlar araştırılan
## oyunların tablolarından derlendi (docs/denge.md); burada tablonun tam
## değerleri ve zarın gerçekten o oranda tuttuğu kontrol ediliyor.
func _test_loot_rates() -> void:
	section("Ganimet oranları")
	var table: LootTable = GameState.LOOT_TABLE
	var expected := {
		ItemData.Rarity.COMMON: 0.40, ItemData.Rarity.RARE: 0.30, ItemData.Rarity.SPECIAL: 0.20,
		ItemData.Rarity.EPIC: 0.08, ItemData.Rarity.LEGENDARY: 0.02,
	}
	var values_ok := true
	var notes := PackedStringArray()
	for rarity in expected:
		values_ok = values_ok and is_equal_approx(table.chance(rarity), expected[rarity])
		notes.append("%s %.2f" % [ItemData.RARITY_NAMES[rarity], table.chance(rarity)])
	_check("tablo: sıradan %40, nadir %30, özel %20, epik %8, efsanevi %2",
		values_ok, ", ".join(notes))

	var rng := RandomNumberGenerator.new()
	rng.seed = 1234
	var rates_ok := true
	var observed := PackedStringArray()
	for rarity in expected:
		var hits := 0
		for i in 10000:
			if table.rolls(rarity, rng):
				hits += 1
		var rate := hits / 10000.0
		rates_ok = rates_ok and absf(rate - float(expected[rarity])) <= 0.01
		observed.append("%.3f" % rate)
	_check("10 000 zarda her nadirliğin oranı tablonun ±%1'i içinde",
		rates_ok, ", ".join(observed))


func _test_zones() -> void:
	section("Bölgeler ve düşmanlar")
	var combo := 0.0
	for path in PLAYER_ATTACKS:
		combo += (load(path) as AttackData).damage

	var zones: Array[ZoneProfile] = []
	for path in ZONES:
		zones.append(load(path) as ZoneProfile)
	var shop_items := _all_shop_items()

	for zone in zones:
		var tag := "%d. bölge (%s)" % [zone.order, zone.display_name]
		var kill_ok := true
		var die_ok := true
		var shape_ok := true
		var kill_notes := PackedStringArray()
		var die_notes := PackedStringArray()
		for enemy in zone.enemies:
			var at_entry := _combos(enemy, combo, zone.entry_damage, zone.entry_armor_pen)
			var at_exit := _combos(enemy, combo, zone.exit_damage, zone.exit_armor_pen)
			var hits := float(zone.entry_health) / _hit_damage(enemy)
			kill_notes.append("%s %.1f→%.1f" % [enemy.display_name, at_entry, at_exit])
			die_notes.append("%s %.1f" % [enemy.display_name, hits])
			if at_entry < 1.0 or at_entry > 4.0 or at_exit >= at_entry:
				kill_ok = false
			if hits < 6.0 or hits > 12.0:
				die_ok = false
			if enemy.is_boss or enemy.knockback_scale <= 0.0 or enemy.windup < 0.3 \
					or enemy.completes_chapter != 0:
				shape_ok = false
		_check("%s: düşmanlar girişte 1–4 komboda, bölge sonunda daha çabuk ölüyor" % tag,
			kill_ok, ", ".join(kill_notes))
		_check("%s: oyuncu girişte 6–12 darbede ölüyor" % tag, die_ok, ", ".join(die_notes))
		_check("%s: sıradan düşmanlar vurulunca savruluyor ve en az 0.3 sn uyarıyor" % tag, shape_ok)

		var boss := zone.boss
		var boss_combos := _combos(boss, combo, zone.exit_damage, zone.exit_armor_pen)
		var boss_hits := float(zone.exit_health) / _hit_damage(boss)
		_check("%s: boss savrulmuyor, ölünce bölümü bitiriyor" % tag,
			boss.is_boss and boss.knockback_scale == 0.0 and boss.completes_chapter == zone.order,
			"bölüm=%d" % boss.completes_chapter)
		_check("%s: boss bölge sonunda 8–20 kombo sürüyor, oyuncuyu 5–10 darbede yeniyor" % tag,
			boss_combos >= 8.0 and boss_combos <= 20.0
				and boss_hits >= 5.0 and boss_hits <= 10.0,
			"%s: %.1f kombo, %.1f darbe" % [boss.display_name, boss_combos, boss_hits])

		var normal_souls := _average(zone.enemies, "souls")
		var normal_gold := _average(zone.enemies, "gold")
		# Düşman başına ödül birkaç birim olunca ±%10 bir yuvarlamaya eşit:
		# ±1 de kabul.
		var souls_off := absf(boss.repeat_souls - normal_souls * 3.0)
		var gold_off := absf(boss.repeat_gold - normal_gold * 5.0)
		_check("%s: boss'u yeniden kesmek sıradan düşmanın ~3 katı ruh, ~5 katı altın veriyor" % tag,
			(souls_off <= 1.0 or souls_off <= normal_souls * 0.3)
				and (gold_off <= 1.0 or gold_off <= normal_gold * 0.5)
				and boss.repeat_souls * 5 < boss.souls and boss.repeat_gold * 3 < boss.gold,
			"tekrar %d ruh / %d altın, ilk %d / %d" % [boss.repeat_souls, boss.repeat_gold, boss.souls, boss.gold])
		_check("%s: boss'un ilk kesilişte düşürdüğü eşya katalogda" % tag,
			GameState.ITEM_CATALOG.find(boss.first_kill_item) != null, String(boss.first_kill_item))
		var loot_ok := boss.drops.size() >= 3
		for item_id in boss.drops:
			var item := GameState.ITEM_CATALOG.find(item_id)
			loot_ok = loot_ok and item != null and not shop_items.has(item_id) \
				and item.rarity != ItemData.Rarity.LEGENDARY and item_id != boss.first_kill_item
		_check("%s: boss'un en az 3 eşyalık ganimeti var, dükkânda satılmıyor" % tag,
			loot_ok, ", ".join(boss.drops))
		# Menzilli düşmanlar: bölgede bir tür; girişte 1–3 komboda ölüyor,
		# oyuncuyu 8–16 isabette öldürüyor, ödülü sıradanların ortalamasında.
		var ranged_ok := zone.ranged_enemies.size() == 1
		var ranged_notes := PackedStringArray()
		for shooter in zone.ranged_enemies:
			var shooter_combos := _combos(shooter, combo, zone.entry_damage, zone.entry_armor_pen)
			var shooter_hits := zone.entry_health / _hit_damage(shooter)
			var normal_avg := _average(zone.enemies, "souls")
			var reward_ratio := shooter.souls / maxf(normal_avg, 1.0)
			var reward_off := absf(shooter.souls - normal_avg)
			ranged_notes.append("%s: %.1f kombo, %.1f isabet, ödül ×%.2f" % [
				shooter.display_name, shooter_combos, shooter_hits, reward_ratio])
			ranged_ok = ranged_ok and shooter.ranged and shooter_combos >= 1.0 and shooter_combos <= 3.0 \
				and shooter_hits >= 8.0 and shooter_hits <= 16.0 \
				and (absf(reward_ratio - 1.0) <= 0.3 or reward_off <= 1.0) \
				and shooter.preferred_min >= 260.0 and shooter.preferred_max <= 480.0 \
				and shooter.windup >= 0.6 and shooter.windup <= 0.8
		_check("%s: bir menzilli tür; girişte 1–3 kombo, oyuncu 8–16 isabette ölür" % tag,
			ranged_ok, ", ".join(ranged_notes))
		var souls := zone.enemy_count * _average(zone.enemies, "souls") + boss.souls
		var gold := zone.enemy_count * _average(zone.enemies, "gold") + zone.chest_gold + boss.gold
		_check("%s: ruh ve altın geliri hedefin ±%%15'i içinde" % tag,
			absf(souls / zone.souls_target - 1.0) <= 0.15
				and absf(gold / zone.gold_target - 1.0) <= 0.15,
			"ruh %d / %d, altın %d / %d" % [roundi(souls), zone.souls_target, roundi(gold), zone.gold_target])

	var growth_failures := PackedStringArray()
	var boss_ok := true
	for i in range(1, zones.size()):
		var before := zones[i - 1]
		var after := zones[i]
		for field in ["max_health", "souls"]:
			var weakest := _minimum(after.enemies, field)
			var strongest := _maximum(before.enemies, field)
			if weakest <= strongest:
				growth_failures.append("%d→%d %s: %d ≤ %d" % [
					before.order, after.order, field, weakest, strongest])
		# Altın düşman başına 0–3; bütçe sabitken en ucuz–en pahalı kuralı
		# tutamıyor. Bölge ortalaması artıyor.
		if _average(after.enemies, "gold") <= _average(before.enemies, "gold"):
			growth_failures.append("%d→%d altın ortalaması: %.1f ≤ %.1f" % [before.order, after.order,
				_average(after.enemies, "gold"), _average(before.enemies, "gold")])
		if _min_damage(after.enemies) <= _max_damage(before.enemies):
			growth_failures.append("%d→%d hasar: %d ≤ %d" % [
				before.order, after.order, _min_damage(after.enemies), _max_damage(before.enemies)])
		if after.boss.max_health <= before.boss.max_health \
				or after.boss.attack.damage <= before.boss.attack.damage:
			boss_ok = false
		if not before.ranged_enemies.is_empty() and not after.ranged_enemies.is_empty():
			var a := before.ranged_enemies[0]
			var b := after.ranged_enemies[0]
			if b.max_health <= a.max_health or _hit_damage(b) <= _hit_damage(a):
				growth_failures.append("%d→%d menzilli: %s ≤ %s" % [
					before.order, after.order, b.display_name, a.display_name])
	_check("her bölgenin en zayıf düşmanı, öncekinin en güçlüsünden güçlü ve değerli",
		growth_failures.is_empty(), ", ".join(growth_failures))
	_check("boss'lar bölge bölge güçleniyor", boss_ok)

	var shrine_total := 0
	for def in GameState.STAT_TABLE.stats:
		for cost in def.level_costs:
			shrine_total += cost
	var souls_total := 0
	var gold_total := 0
	for zone in zones:
		souls_total += zone.souls_target
		gold_total += zone.gold_target
	# İksir yükseltmeleri ve menzilli silahlar geldiğinden beri tapınak ve
	# dükkân, bir oyunda kazanılandan fazlasını satıyor: her şeyi almak
	# değil, seçmek gerekiyor. Ama gelir, ikisinin de büyük kısmına yetmeli.
	_check("üç bölgenin ruhu tapınağın %70–100'üne yetiyor (hepsi değil, seçim gerekiyor)",
		souls_total >= shrine_total * 0.70 and souls_total <= shrine_total,
		"%d ruh / tapınak %d" % [souls_total, shrine_total])
	var shop_total := 0
	for item_id in _all_shop_items():
		shop_total += GameState.ITEM_CATALOG.find(item_id).price
	# Dükkânlar bir oyunda kazanılandan fazlasını satıyor: her şey alınamaz,
	# yapı seçmek gerekiyor. Altın az; eşyaların bir kısmı dükkân yerine
	# boss ganimetinden geliyor. Sandık ve boss eşyalarını satmak da gelir.
	_check("üç bölgenin altı bütün dükkânların %35–60'ına yetiyor (yapı seçmek gerekiyor)",
		gold_total >= shop_total * 0.35 and gold_total <= shop_total * 0.60,
		"%d altın / dükkânlar %d" % [gold_total, shop_total])


## Haritanın geçilebilirliği: zemin parçaları arasındaki çukurlar zıplayarak
## (dash'siz) geçilebilecek genişlikte, yükselen basamaklar tek zıplamayla
## çıkılabilecek yükseklikte. Sayılar Player'ın hareket ayarlarından.
func _test_map() -> void:
	section("Harita")
	var probe := load(PLAYER_SCENE).instantiate() as Player
	var airtime := 2.0 * absf(probe.jump_velocity) / probe.gravity
	var max_gap := probe.max_speed * airtime
	var max_step := probe.jump_velocity * probe.jump_velocity / (2.0 * probe.gravity)
	probe.free()

	var sections := _sections()
	_check("üç bölge, her biri dört kısım (sections.json)", sections.size() == 12,
		"kısım=%d" % sections.size())

	var problems := PackedStringArray()
	var enemies := 0
	var bosses := 0
	var shrine_scenes := {}  # shrine_id -> [sahneler]
	var ids := {}
	var duplicates := PackedStringArray()
	var portal_problems := PackedStringArray()
	for path in _world_scenes():
		var scene: Node = load(path).instantiate()
		if path != ARENA:
			for issue in _path_problems(scene, max_gap * 0.95, max_step * 0.9):
				problems.append("%s %s" % [path.get_file(), issue])
		for node in _all_nodes(scene):
			if node is Enemy:
				enemies += 1
				if (node as Enemy).data.is_boss:
					bosses += 1
				var sid := (node as Enemy).spawn_id
				if ids.has(sid):
					duplicates.append(sid)
				ids[sid] = true
			elif node is Chest:
				var pid := (node as Chest).persist_id
				if ids.has(pid):
					duplicates.append(pid)
				ids[pid] = true
			elif node is Shrine:
				var list: Array = shrine_scenes.get((node as Shrine).shrine_id, [])
				list.append(path)
				shrine_scenes[(node as Shrine).shrine_id] = list
			elif node is Portal:
				portal_problems.append_array(_portal_problems(node as Portal, path))
		scene.free()

	_check("her kısım geçilebilir: çukur ve basamak tek zıplamayla (en fazla %d / %d piksel)" % [
		roundi(max_gap * 0.95), roundi(max_step * 0.9)], problems.is_empty(), ", ".join(problems))
	_check("haritada 3 boss ve 24+ sıradan düşman",
		enemies - bosses >= 24 and bosses == 3, "düşman %d, boss %d" % [enemies - bosses, bosses])
	_check("her sandığın ve düşmanın kimliği bütün haritada tekil",
		duplicates.is_empty(), ", ".join(duplicates))
	_check("her portalın hedefi gerçek bir sahne ve portal, boss çıkışları bölüm istiyor",
		portal_problems.is_empty(), ", ".join(portal_problems))

	var expected_shrines := [&"arena_start", &"mahzen_esigi", &"mahzen_dehlizi", &"mahzen_derinlik",
		&"bekci_onu", &"batik_kale", &"batik_avlu", &"batik_derinlik", &"kral_onu",
		&"kul_tapinagi", &"kul_koridoru", &"kul_derinlik", &"lord_onu"]
	for zone in range(1, 4):
		for idx in range(1, 5):
			expected_shrines.append(StringName("z%d_s%d_orta" % [zone, idx]))
			expected_shrines.append(StringName("z%d_s%d_son" % [zone, idx]))
	var index_ok := shrine_scenes.size() == expected_shrines.size()
	var index_notes := PackedStringArray()
	for shrine_id in expected_shrines:
		var scenes: Array = shrine_scenes.get(shrine_id, [])
		var indexed: String = GameState.SHRINE_INDEX.scenes.get(shrine_id, "")
		if scenes.size() != 1 or indexed != scenes[0]:
			index_ok = false
			index_notes.append("%s: sahneler=%s, dizin=%s" % [shrine_id, scenes, indexed])
	_check("37 tapınak (kamp ve her kısımda üç), her biri tek sahnede, dizin doğru", index_ok,
		"%d tapınak; %s" % [shrine_scenes.size(), ", ".join(index_notes)])
	var shrine_counts := PackedStringArray()
	var one_each := true
	for section_info in sections:
		var count: int = (section_info.shrines as Array).size()
		one_each = one_each and count == 3
		shrine_counts.append("%s:%d" % [section_info.id, count])
	_check("her kısımda üç dinlenme yeri", one_each and not sections.is_empty(),
		", ".join(shrine_counts))
	# Sıra ve yer: baş, orta (uzunluğun %30–70'i), son (%65–95'i).
	var placement_ok := not sections.is_empty()
	var placement := PackedStringArray()
	for section_info in sections:
		var root: Node = load(section_info.scene).instantiate()
		var found: Array = []
		for node in root.get_node(^"World").get_children():
			if node is Shrine:
				found.append([(node as Shrine).position.x, String((node as Shrine).shrine_id)])
		root.free()
		found.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
		var walk := float(section_info.walk_px)
		var ok := found.size() == 3
		if ok:
			var mid: float = found[1][0] / walk
			var late: float = found[2][0] / walk
			ok = String(found[1][1]).ends_with("_orta") and String(found[2][1]).ends_with("_son") 				and mid >= 0.30 and mid <= 0.70 and late >= 0.60 and late <= 0.95
			placement.append("%s: orta %%%d, son %%%d" % [section_info.id, roundi(mid * 100), roundi(late * 100)])
		placement_ok = placement_ok and ok
	_check("ortadaki tapınak kısmın ortasında, sondaki sona yakın", placement_ok, ", ".join(placement))
	# Kilitli arenalar: her kısımda 2, yerleri ve doğu portalının şartı.
	var arenas_ok := not sections.is_empty()
	var arena_notes := PackedStringArray()
	for section_info in sections:
		var root: Node = load(section_info.scene).instantiate()
		var gates: Array = []
		var east_arenas = null
		for node in root.get_node(^"World").get_children():
			if node is ArenaGate:
				gates.append([(node as ArenaGate).position.x, (node as ArenaGate).arena_id,
					(node as ArenaGate).enemy_ids.size()])
			elif String(node.name) == "Portal_East":
				east_arenas = Array((node as Portal).requires_arenas)
		root.free()
		gates.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
		var walk := float(section_info.walk_px)
		var ok := gates.size() == 2 and east_arenas != null
		if ok:
			var first: float = gates[0][0] / walk
			var second: float = gates[1][0] / walk
			ok = first >= 0.25 and first <= 0.50 and second >= 0.55 and second <= 0.85 				and gates[0][2] >= 3 and gates[1][2] >= 3 				and east_arenas == [gates[0][1], gates[1][1]]
			arena_notes.append("%s: %%%d, %%%d" % [section_info.id, roundi(first * 100), roundi(second * 100)])
		else:
			arena_notes.append("%s: %d arena, doğu portalı şartı=%s" % [section_info.id, gates.size(), east_arenas])
		arenas_ok = arenas_ok and ok
	_check("her kısımda 2 kilitli arena (3+ düşman), doğu portalı ikisine bağlı", arenas_ok,
		", ".join(arena_notes))
	# Sapaklar: her kısımda en az 2, her birinde yalnızca eşya veren bir sandık;
	# ana yol parçaları x'te boşluksuz (harita bunları çiziyor).
	var detours_ok := not sections.is_empty()
	var detour_notes := PackedStringArray()
	for section_info in sections:
		var pieces: Array = section_info.get("pieces", [])
		var branches := pieces.filter(func(p: Dictionary) -> bool: return String(p.branch) != "")
		var root: Node = load(section_info.scene).instantiate()
		var chests: Array = []
		for node in root.get_node(^"World").get_children():
			if node is Chest:
				chests.append(node)
		var rewarded := 0
		for piece in branches:
			for chest in chests:
				var at: Vector2 = (chest as Chest).position
				if at.x >= float(piece.bx0) and at.x <= float(piece.bx1) 						and at.y >= float(piece.by0) and at.y <= float(piece.by1) 						and chest.souls == 0 and chest.gold == 0 and chest.item_id != &"":
					rewarded += 1
					break
		root.free()
		var joined := pieces.size() > 3
		for i in range(1, pieces.size()):
			joined = joined and absf(float(pieces[i].x0) - float(pieces[i - 1].x1)) < 0.5
		var ok := branches.size() >= 2 and rewarded == branches.size() and joined
		detours_ok = detours_ok and ok
		detour_notes.append("%s: %d sapak, %d ödüllü, bitişik=%s" % [section_info.id, branches.size(),
			rewarded, joined])
	_check("her kısımda 2+ sapak, her sapakta eşya sandığı, ana yol parçaları bitişik", detours_ok,
		", ".join(detour_notes))

	var kept := ["arena/chest_floor", "arena/chest_high", "z1/chest_ledge", "z2/chest_floor",
		"z2/chest_high", "z3/chest_high", "arena/mahzen_bekcisi", "arena/bogulmus_kral", "arena/kul_lordu"]
	var missing := PackedStringArray()
	for id in kept:
		if not ids.has(id):
			missing.append(id)
	_check("eski haritanın sandık ve boss kimlikleri yeni haritada", missing.is_empty(),
		", ".join(missing))

	var repeats := PackedStringArray()
	for section_info in sections:
		var chunks: Array = section_info.chunks
		for i in range(1, chunks.size()):
			if chunks[i] == chunks[i - 1] and chunks[i] != "duz_yol":
				repeats.append("%s: %s" % [section_info.id, chunks[i]])
	_check("aynı parça arka arkaya gelmiyor", repeats.is_empty(), ", ".join(repeats))

	# Tekrar etmesin: 6 parçalık her pencerede bir parça bir kez; kısımların
	# dizileri birbirinden farklı; bütün parça türleri kullanılıyor.
	var window_hits := PackedStringArray()
	var sequences := {}
	var used := {}
	for section_info in sections:
		var chunks: Array = section_info.chunks
		for i in chunks.size():
			used[chunks[i]] = true
			# Sabit yerleşimli parçalar (tapınak, arena, portal) karışıklığa girmiyor.
			if chunks[i] in FIXED_PIECES:
				continue
			for j in range(i + 1, mini(i + 6, chunks.size())):
				if chunks[j] == chunks[i]:
					window_hits.append("%s: %s (%d, %d)" % [section_info.id, chunks[i], i, j])
		sequences[",".join(chunks)] = true
	_check("6 parçalık pencerede aynı parça yok", window_hits.is_empty(),
		", ".join(window_hits.slice(0, 5)))
	_check("kısımların parça dizileri birbirinden farklı", sequences.size() == sections.size(),
		"%d farklı / %d kısım" % [sequences.size(), sections.size()])
	var unused := PackedStringArray()
	for chunk_name in ALL_CHUNKS:
		if not used.has(chunk_name):
			unused.append(chunk_name)
	_check("her parça türü haritada kullanılıyor", unused.is_empty(), ", ".join(unused))

	# Her bölgede devriye gezen ve menzilli düşman var.
	var zone_notes := PackedStringArray()
	var zones_ok := true
	for zone_order in [1, 2, 3]:
		var patrol := 0
		var ranged := 0
		for section_info in sections:
			if int(section_info.zone) == zone_order:
				patrol += int(section_info.get("patrol", 0))
				for data_id in section_info.enemies:
					ranged += 1 if (load("res://data/enemies/%s.tres" % data_id) as EnemyData).ranged else 0
		zones_ok = zones_ok and patrol >= 10 and ranged >= 10
		zone_notes.append("%d. bölge: %d devriye, %d menzilli" % [zone_order, patrol, ranged])
	_check("her bölgede devriye gezen ve menzilli düşman var (10+)", zones_ok, ", ".join(zone_notes))

	# Çarpışma şekli olan her katı gövdenin görüntüsü de çizilebilir olmalı:
	# görünmeyen zeminde oyuncu neye bastığını bilemez.
	var invisible := PackedStringArray()
	for path in _world_scenes():
		var scene: Node = load(path).instantiate()
		for node in _all_nodes(scene):
			# Düşen ve hareketli platform görüntülerini _ready'de kendileri
			# çiziyor; burada sahne ağaca eklenmediği için atlanıyorlar.
			if node is StaticBody2D and not node is FallingPlatform and not node is MovingPlatform:
				var visual := node.get_node_or_null(^"Visual") as Polygon2D
				if visual == null or visual.polygon.size() < 3:
					invisible.append("%s:%s" % [path.get_file(), node.name])
		scene.free()
	_check("her zeminin, platformun ve duvarın görüntüsü çiziliyor", invisible.is_empty(),
		"%d görünmez gövde, ör. %s" % [invisible.size(), ", ".join(invisible.slice(0, 4))])

	# Portaldan çıkan oyuncu önce nefes alsın: iki uçtaki portalın 400 piksel
	# içinde ne tuzak ne düşman. Canı azalmış gelen oyuncu kapıda ölmesin.
	var unsafe := PackedStringArray()
	for path in _world_scenes():
		if path == ARENA:
			continue
		var scene: Node = load(path).instantiate()
		var portals: Array[float] = []
		var threats: Array[Node2D] = []
		for node in _all_nodes(scene):
			if node is Portal:
				portals.append((node as Portal).position.x)
			elif node is TimedTrap or node is PendulumBlade or node is PoisonWater \
					or node is FallingPlatform or node is MovingPlatform or node is Enemy \
					or node is Hazard:
				threats.append(node as Node2D)
		for threat in threats:
			for px in portals:
				if absf(threat.position.x - px) < 400.0:
					unsafe.append("%s:%s x=%d" % [path.get_file(), threat.name, threat.position.x])
		scene.free()
	_check("portalların 400 piksel çevresinde tuzak ve düşman yok", unsafe.is_empty(),
		"%d tehlike, ör. %s" % [unsafe.size(), ", ".join(unsafe.slice(0, 4))])

	var camp: Node = load(ARENA).instantiate()
	var camp_portal := camp.get_node_or_null(^"World/PortalZ1") as Portal
	_check("kamp: sağ uçta 1-1'e giden portal",
		camp_portal != null and camp_portal.portal_id == &"camp_east"
			and camp_portal.target_portal == &"z1_s1_west",
		"portal=%s" % camp_portal)
	camp.free()


## Ana menünün "Yeni oyun"u kaydı silmiyor: klasörü tarihli bir yedeğe
## taşıyor. Kayıt yokken hiçbir şey taşımıyor, boş yedek açmıyor.
func _test_new_game_backup() -> void:
	section("Ana menü")
	GameState.flush_now()
	SaveManager.delete_all()
	_check("kayıt yokken yeni oyun yedek açmıyor", SaveManager.backup_and_clear() == "")

	SaveManager.write(SaveManager.LEDGER, Ledger.new().to_dict())
	SaveManager.write(SaveManager.CHECKPOINT, {"scene_path": ARENA, "shrine_id": "batik_kale"})
	var menu := Control.new()
	menu.set_script(load("res://scripts/ui/main_menu.gd"))
	GameState.load_game()
	var target: String = menu.continue_target()
	_check("devam et kontrol noktasının sahnesini hedefliyor",
		target == GameState.SHRINE_INDEX.scenes[&"batik_kale"], target)
	menu.free()

	var backup := SaveManager.backup_and_clear()
	var backed_up := not backup.is_empty() \
		and FileAccess.file_exists(backup.path_join("ledger.json"))
	_check("yeni oyun kaydı tarihli bir yedeğe taşıyor, eskisi boşalıyor",
		backed_up and backup.get_file().begins_with("test_saves_yedek_") and not SaveManager.has_save(),
		backup)
	if backed_up:
		for file in DirAccess.get_files_at(backup):
			DirAccess.remove_absolute(backup.path_join(file))
		DirAccess.remove_absolute(backup)
	GameState.new_game()


## Kısım süresi tahmini. Hedef: ara kısımlar 6 dakika (5–8 kabul), boss
## kısmı 4 (3–6). Kullanıcı kısımları uzun buldu, oyunun sonu görülsün. Tahmin bir ölçüm değil: sabitler
## oyunda ölçülen sürelerle ([Kısım] satırları, godot.log) ayarlanacak.
func _test_section_pacing() -> void:
	section("Kısım süresi")
	var sections := _sections()
	var zones: Array[ZoneProfile] = []
	for path in ZONES:
		zones.append(load(path) as ZoneProfile)
	var mid_ok := true
	var boss_ok := true
	var proportion_ok := true
	var variety_ok := true
	var notes := PackedStringArray()
	var proportion_notes := PackedStringArray()
	var variety_notes := PackedStringArray()
	var kinds := {}
	for zone in zones:
		var mids: Array[float] = []
		for info in sections:
			if int(info.zone) != zone.order:
				continue
			var minutes := _estimate_minutes(info, zone)
			notes.append("%s %.1f" % [info.id, minutes])
			if String(info.boss).is_empty():
				mids.append(minutes)
				mid_ok = mid_ok and minutes >= 5.0 and minutes <= 8.0
			else:
				boss_ok = boss_ok and minutes >= 3.0 and minutes <= 6.0
			var chunks: Array = info.chunks
			if info.traps.is_empty() or not (chunks.has("dusman_arenasi") or chunks.has("pusu")):
				variety_ok = false
				variety_notes.append(String(info.id))
			for trap in info.traps:
				kinds[trap.kind] = true
		if not mids.is_empty() and mids.max() > mids.min() * 1.6:
			proportion_ok = false
			proportion_notes.append("%d. bölge %.1f / %.1f" % [zone.order, mids.max(), mids.min()])
	_check("1–3. kısımlar 5–8 dakika", mid_ok, ", ".join(notes))
	_check("boss kısmı 3–6 dakika", boss_ok, ", ".join(notes))
	_check("her bölgenin ara kısımları orantılı (en uzun, en kısanın 1.6 katını geçmiyor)",
		proportion_ok, ", ".join(proportion_notes))
	_check("her kısımda zıplama dışı engel var: tuzak ve düşman arenası ya da pusu",
		variety_ok, ", ".join(variety_notes))
	var expected_kinds := ["fire", "arrow", "crusher", "pendulum", "poison_water", "falling",
		"moving", "spike_pit"]
	var missing := PackedStringArray()
	for kind in expected_kinds:
		if not kinds.has(kind):
			missing.append(kind)
	_check("her tuzak türü haritada en az bir kez", missing.is_empty(), ", ".join(missing))


func _estimate_minutes(info: Dictionary, zone: ZoneProfile) -> float:
	var combo := 0.0
	for path in PLAYER_ATTACKS:
		combo += (load(path) as AttackData).damage
	# Beklenen oyuncu, kısım sırasına göre bölgenin girişi ile çıkışı arasında.
	var t := (int(info.index) - 1) / 3.0
	var damage := lerpf(zone.entry_damage, zone.exit_damage, t)
	var pen := lerpf(zone.entry_armor_pen, zone.exit_armor_pen, t)
	var seconds := float(info.walk_px) / 330.0
	for data_id in info.enemies:
		var enemy := load("res://data/enemies/%s.tres" % data_id) as EnemyData
		seconds += _combos(enemy, combo, damage, pen) * COMBO_SECONDS * DODGE_FACTOR + APPROACH_SECONDS
		if enemy.ranged:
			seconds += RANGED_APPROACH_SECONDS
	for trap in info.traps:
		seconds += float(trap.wait)
	seconds += int(info.parkour) * PARKOUR_SECONDS
	if not String(info.boss).is_empty():
		var boss := load("res://data/enemies/%s.tres" % info.boss) as EnemyData
		seconds += _combos(boss, combo, damage, pen) * COMBO_SECONDS * BOSS_DODGE_FACTOR
	return seconds * MEASURED_SCALE / 60.0


## Bir kısmın ana yolu: Floor adlı zeminler, düşen ve hareketli platformlar.
## Soldan sağa sıralanınca aradaki çukur ve basamaklar.
func _path_problems(scene: Node, max_gap: float, max_step: float) -> PackedStringArray:
	var pieces: Array[Vector3] = []  # x0, x1, üst y
	for node in _all_nodes(scene):
		if node is StaticBody2D and String(node.name).begins_with("Floor"):
			var shape := (node.get_node(^"CollisionShape2D") as CollisionShape2D).shape as RectangleShape2D
			pieces.append(Vector3(node.position.x, node.position.x + shape.size.x, node.position.y))
		elif node is FallingPlatform:
			var fp := node as FallingPlatform
			pieces.append(Vector3(fp.position.x - fp.width / 2.0, fp.position.x + fp.width / 2.0,
				fp.position.y))
		elif node is MovingPlatform:
			var mp := node as MovingPlatform
			var left := minf(mp.position.x, mp.position.x + mp.travel.x) - mp.width / 2.0
			var right := maxf(mp.position.x, mp.position.x + mp.travel.x) + mp.width / 2.0
			pieces.append(Vector3(left, right, minf(mp.position.y, mp.position.y + mp.travel.y)))
	pieces.sort_custom(func(a: Vector3, b: Vector3) -> bool: return a.x < b.x)
	var issues := PackedStringArray()
	if pieces.is_empty():
		issues.append("zemin yok")
	for i in range(1, pieces.size()):
		var gap := pieces[i].x - pieces[i - 1].y
		var rise := pieces[i - 1].z - pieces[i].z
		if gap > max_gap or rise > max_step:
			issues.append("x=%d: çukur %d, basamak %d" % [pieces[i].x, gap, rise])
	return issues


func _portal_problems(portal: Portal, path: String) -> PackedStringArray:
	var issues := PackedStringArray()
	if not ResourceLoader.exists(portal.target_scene):
		issues.append("%s→%s: sahne yok" % [portal.portal_id, portal.target_scene])
		return issues
	var target: Node = load(portal.target_scene).instantiate()
	var found := false
	for node in _all_nodes(target):
		if node is Portal and (node as Portal).portal_id == portal.target_portal:
			found = true
	target.free()
	if not found:
		issues.append("%s→%s: hedef portal yok" % [portal.portal_id, portal.target_portal])
	var id := String(portal.portal_id)
	if id.ends_with("_s4_east"):
		var zone := int(id.substr(1, 1))
		if portal.requires_chapter != zone:
			issues.append("%s: bölüm %d istemeli (%d)" % [id, zone, portal.requires_chapter])
	return issues


func _sections() -> Array:
	if not FileAccess.file_exists(SECTIONS_JSON):
		return []
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(SECTIONS_JSON))
	return parsed.get("sections", []) if parsed is Dictionary else []


## Kamp ve bütün kısım sahneleri.
func _world_scenes() -> Array[String]:
	var scenes: Array[String] = [ARENA]
	for section_info in _sections():
		scenes.append(String(section_info.scene))
	return scenes


## Düşmanın bir vuruşunun oyuncuya toplam maliyeti: yanma ve zehir dahil.
func _hit_damage(enemy: EnemyData) -> float:
	return enemy.attack.damage * (1.0 + enemy.attack.burn + enemy.attack.poison)


## Arenadaki bütün tapınakların dükkânlarındaki eşyalar, tekrarsız.
func _all_shop_items() -> Array[StringName]:
	var found: Array[StringName] = []
	for path in _world_scenes():
		var scene: Node = load(path).instantiate()
		for node in _all_nodes(scene):
			if node is Shrine:
				for item_id in (node as Shrine).shop_stock:
					if not found.has(item_id):
						found.append(item_id)
		scene.free()
	return found


## Oyunda bir eşyanın elde edilebildiği yerler: dükkân, sandık, boss.
func _item_sources() -> Dictionary:
	var sources := {}
	for path in _world_scenes():
		var scene: Node = load(path).instantiate()
		for node in _all_nodes(scene):
			if node is Shrine:
				for item_id in (node as Shrine).shop_stock:
					sources[item_id] = "dükkân"
			elif node is Chest and (node as Chest).item_id != &"":
				sources[(node as Chest).item_id] = "sandık"
			elif node is Enemy and (node as Enemy).data != null and (node as Enemy).data.is_boss:
				var data := (node as Enemy).data
				if data.first_kill_item != &"":
					sources[data.first_kill_item] = "boss"
				for item_id in data.drops:
					if not sources.has(item_id):
						sources[item_id] = "boss ganimeti"
		scene.free()
	sources[GameState.STARTER_WEAPON] = "başlangıç"
	return sources


func _combos(enemy: EnemyData, combo: float, damage: float, pen: float) -> float:
	var mitigation := CombatMath.ARMOR_SCALE / (CombatMath.ARMOR_SCALE + enemy.armor * (1.0 - pen))
	return enemy.max_health / (combo * damage * mitigation)


func _average(enemies: Array[EnemyData], field: String) -> float:
	var total := 0.0
	for enemy in enemies:
		total += float(enemy.get(field))
	return total / enemies.size()


func _minimum(enemies: Array[EnemyData], field: String) -> float:
	var result := INF
	for enemy in enemies:
		result = minf(result, float(enemy.get(field)))
	return result


func _maximum(enemies: Array[EnemyData], field: String) -> float:
	var result := -INF
	for enemy in enemies:
		result = maxf(result, float(enemy.get(field)))
	return result


func _min_damage(enemies: Array[EnemyData]) -> int:
	var result := 1 << 30
	for enemy in enemies:
		result = mini(result, enemy.attack.damage)
	return result


func _max_damage(enemies: Array[EnemyData]) -> int:
	var result := 0
	for enemy in enemies:
		result = maxi(result, enemy.attack.damage)
	return result


func _sword_power(item: ItemData, level_damage: float, armor: float) -> float:
	var damage := 1.0 + level_damage + _mod_sum(item, StatId.DAMAGE)
	var speed := 1.0 + _mod_sum(item, StatId.ATTACK_SPEED)
	var pen := _mod_sum(item, StatId.ARMOR_PEN)
	var mitigation := CombatMath.ARMOR_SCALE / (CombatMath.ARMOR_SCALE + armor * (1.0 - pen))
	return damage * speed * mitigation


func _mod_sum(item: ItemData, stat: StringName) -> float:
	var total := 0.0
	for mod in item.modifiers:
		if StringName(mod.stat) == stat:
			total += mod.value
	return total


## Arenadaki tapınağın dükkân stoku. Sahne ağaca eklenmeden okunuyor;
## hiçbir _ready çalışmıyor.
func _shop_stock() -> Array[StringName]:
	var arena: Node = load(ARENA).instantiate()
	var shrine := arena.get_node(^"World/Shrine") as Shrine
	var stock: Array[StringName] = shrine.shop_stock.duplicate()
	arena.free()
	return stock


func _test_world_ids() -> void:
	section("Sahnedeki kalıcı kimlikler")
	GameState.new_game()
	var arena: Node = load(ARENA).instantiate()
	add_child(arena)
	await get_tree().process_frame

	var ids := {}
	var duplicates := PackedStringArray()
	var empty := 0
	var unknown_items := PackedStringArray()
	for node in _all_nodes(arena):
		if node is Chest:
			var chest := node as Chest
			if chest.persist_id.is_empty():
				empty += 1
			elif ids.has(chest.persist_id):
				duplicates.append(chest.persist_id)
			ids[chest.persist_id] = true
			if chest.item_id != &"" and GameState.ITEM_CATALOG.find(chest.item_id) == null:
				unknown_items.append(String(chest.item_id))
		elif node is Shrine:
			for item_id in (node as Shrine).shop_stock:
				if GameState.ITEM_CATALOG.find(item_id) == null:
					unknown_items.append(String(item_id))
		elif node is Enemy:
			# Ölüm kayıtları bu kimlikle tutuluyor; iki düşman aynı kimliği
			# taşırsa birini öldürmek ikisini de öldürür.
			var enemy := node as Enemy
			if enemy.spawn_id.is_empty():
				empty += 1
			elif ids.has(enemy.spawn_id):
				duplicates.append(enemy.spawn_id)
			ids[enemy.spawn_id] = true

	# Kampta yalnızca iki sandık var; bütün haritanın tekilliği "Harita"da.
	_check("kamptaki sandıkların kalıcı kimliği var ve birbirinden farklı",
		empty == 0 and duplicates.is_empty() and ids.size() >= 2,
		"kimlik=%d, boş=%d, tekrar=%s" % [ids.size(), empty, ", ".join(duplicates)])
	_check("sandıklar ve dükkân yalnızca katalogdaki eşyaları veriyor",
		unknown_items.is_empty(), ", ".join(unknown_items))

	var player := arena.get_node(^"Player") as Node2D
	var shrine := arena.get_node(^"World/Shrine") as Node2D
	_check("yeni oyunda oyuncu varsayılan tapınakta doğuyor",
		player.global_position.distance_to(shrine.global_position) < 1.0,
		"oyuncu=%s, tapınak=%s" % [player.global_position, shrine.global_position])

	arena.queue_free()
	await get_tree().process_frame


# ---------------------------------------------------------------------------
# Yardımcılar
# ---------------------------------------------------------------------------

func _ledger_on_disk() -> Ledger:
	return Ledger.from_dict(SaveManager.read(SaveManager.LEDGER))


func _item(id: StringName, stat: StringName, value: float) -> ItemData:
	var item := ItemData.new()
	item.id = id
	item.slot = ItemData.Slot.ACCESSORY
	var mod := StatModifier.new()
	mod.stat = String(stat)
	mod.value = value
	item.modifiers.append(mod)
	return item


func _all_nodes(root: Node) -> Array[Node]:
	var found: Array[Node] = [root]
	for child in root.get_children():
		found.append_array(_all_nodes(child))
	return found
