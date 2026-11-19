extends Node

## Oyunun kalıcı sahibi (Autoload: GameState). Sahne değişince yok olmayan
## her şey burada durur; Player, kuklalar, sandıklar veriyi sahiplenmez,
## buradan okur ve buraya bildirir.
##
## Üç katman, ne zaman yazıldıklarına göre:
##     ledger      Defter            değiştiği an diske
##     checkpoint  Kontrol noktası   yalnızca tapınakta dinlenince
##     session     Oturum            hiç yazılmaz
##
## Tasarım kuralları (docs/rpg-mimari.md):
##   - Ruh ve altın kazanıldığı an Defter'e geçer.
##   - Dükkân ve stat yükseltmesi yalnızca tapınakta.
##   - Ölüm cezalı bir dinlenmedir: ruhların %30'u silinir, son tapınakta
##     doğulur, can ve iksirler dolar, geçici düşmanlar yeniden doğar.
##   - Tapınakta dinlenmek canı ve iksirleri doldurur. Boss öldürmek iksir
##     doldurmaz.
##   - Boss'lar dinlenince ve ölünce geri gelmez; oyun yeniden açılınca gelir.
##   - Oyunu kapatıp açmak kabul edilmiş bir kaçış yolu: ceza yok,
##     son tapınakta doğulur.
##
## Bilerek bir sınıf adı (class_name) yok: Autoload adıyla çakışırdı.

signal souls_changed(souls: int)
signal gold_changed(gold: int)
signal health_changed(current: int, maximum: int)
signal stats_changed
signal inventory_changed
signal flag_set(flag_id: String)
signal player_died(souls_lost: int)
signal rested(shrine_id: StringName)
## Dinlenme ve ölümden sonra. auto_change_scene açıksa sahneyi kendisi
## değiştirir; değilse yalnızca bu sinyali yayınlar.
signal respawn_requested(scene_path: String, spawn_id: StringName)
## Ekranda kısa süre gösterilecek bir satır ("Öldün: 36 ruh kaybedildi").
signal event_logged(text: String)
signal potions_changed(current: int, maximum: int)
signal chapter_completed(chapter: int)
## Portal geçişi istendi. auto_change_scene açıksa SceneFader sahneyi
## karartıp değiştirir; değilse (testler) yalnızca bu sinyal yayılır.
signal travel_requested(scene_path: String, portal_id: StringName)
## Bir düşman öldü (geçici ya da boss). Kısım saati sayıyor.
signal enemy_killed(spawn_id: String)

const STAT_TABLE: StatTable = preload("res://data/stat_table.tres")
const ITEM_CATALOG: ItemCatalog = preload("res://data/items/item_catalog.tres")
const LOOT_TABLE: LootTable = preload("res://data/loot_table.tres")
## Tapınak -> sahne. Eski kayıtların kontrol noktasını doğru kısma yönlendirir.
const SHRINE_INDEX: ShrineIndex = preload("res://data/world/shrine_index.tres")
const DEFAULT_SCENE := "res://scenes/levels/test_arena.tscn"
const DEFAULT_SHRINE := &"arena_start"
## İlk açılışta elde olan kılıç. Bölge dengesi oyuncunun 1. bölgeye
## bununla girdiğini varsayıyor (docs/denge.md).
const STARTER_WEAPON := &"demir_kilic"
## Boss'un ilk kesilişini Defter'e yazan bayrağın öneki: "boss/arena/mahzen_bekcisi".
const FIRST_KILL_PREFIX := "boss/"
## Ölünce kaybedilen ruh oranı.
const DEATH_SOUL_LOSS := 0.30
## Satılan eşyanın alış fiyatına oranı.
const SELL_RATIO := 0.5
## Doğma noktaları (tapınaklar) bu gruba girer; place_player buradan arar.
const SPAWN_GROUP := &"spawn_points"

## Kapalıyken dinlenme ve ölüm sahneyi yeniden yüklemez. Testler kendi
## sahnelerini kaybetmesin diye.
var auto_change_scene: bool = true

var ledger: Ledger = null
var checkpoint: Checkpoint = null
var session: Session = null
var stats: PlayerStats = null
## Kritik zarları buradan atılır; testler tohumlayıp tekrarlanabilir kılar.
var rng := RandomNumberGenerator.new()

## Oyuncunun içinde durduğu tapınak. Yükseltme kuralı arayüzde değil
## burada, veri katmanında uygulanıyor: tapınak dışından çağrılan
## upgrade_stat sessizce reddedilir.
var current_shrine: StringName = &""
## Oyuncunun önünde durduğu tüccar tezgâhı (tapınağın kimliğiyle). Alım ve
## satım yalnızca burada; tezgâh dışından çağrılan buy_item / sell_item
## reddedilir.
var current_shop: StringName = &""
## En son olay satırı. HUD sahneyle birlikte yeniden oluştuğunda (ölüm,
## dinlenme) son olayı buradan okuyabilsin diye.
var last_event: String = ""

## Bu açılışta yenilen boss'lar. Kayda yazılmıyor ve dinlenince, ölünce
## silinmiyor; yalnızca oyun yeniden açılınca (load_game, new_game).
var _defeated_bosses: Dictionary = {}
var _pending_spawn: StringName = &""
var _flush_queued: bool = false
var _respawning: bool = false
## Dinlenilen tapınak: yeni sahnede Tapınak menüsü bunu görüp açılır
## (take_pending_shrine_menu bir kez verir). Ölüm siler.
var pending_shrine_menu: StringName = &""
## GELİŞTİRME (scripts/dev/dev_console.gd açar; yayından önce kaldır):
## hasar almama ve iksirin azalmaması.
var dev_invulnerable: bool = false
var dev_infinite_potions: bool = false
## Portal geçişi sürüyor: oyuncu kilitli ve dokunulmaz.
var _traveling: bool = false
## Oyuncunun geldiği portal. O portal, oyuncu bir kez dışarı çıkana kadar
## tetiklenmiyor (geri fırlatmasın).
var _arrival_portal: StringName = &""


func _ready() -> void:
	rng.randomize()
	stats = PlayerStats.new(STAT_TABLE, ITEM_CATALOG)
	load_game()


## Kare sonunu beklemeyen bir yazma bekliyorsa oyun kapanırken kaybolmasın.
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_EXIT_TREE:
		if _flush_queued:
			flush_now()


# ---------------------------------------------------------------------------
# Oyun yaşam döngüsü
# ---------------------------------------------------------------------------

## Var olan kaydı siler ve sıfırdan başlar. Diske hemen bir şey yazmaz;
## ilk kazanılan ruhla birlikte Defter oluşur.
func new_game() -> void:
	SaveManager.delete_all()
	ledger = Ledger.new()
	checkpoint = _default_checkpoint()
	_start_session()


## Diskteki kaydı okur. Kayıt yoksa yeni bir oyun gibi başlar ama hiçbir
## şey silmez. Oyunu yüklemek dinlenmekle aynı sonucu verir: can dolu,
## geçici düşmanlar yerinde, oyuncu son tapınakta.
func load_game() -> void:
	# Bu karede kazanılıp henüz yazılmamış bir şey varsa önce onu diske al;
	# yüklemek, bellekte duran ilerlemeyi hiçbir zaman silmemeli.
	if _flush_queued:
		flush_now()
	var saved_ledger := SaveManager.read(SaveManager.LEDGER)
	ledger = Ledger.from_dict(saved_ledger) if not saved_ledger.is_empty() else Ledger.new()
	# Hiç kayıt yoksa (ilk açılış) başlangıç kılıcıyla başlanır. new_game
	# bunu yapmıyor: testler çıplak elle, taban statlarla başlamak istiyor.
	if saved_ledger.is_empty():
		ledger.inventory[STARTER_WEAPON] = 1
		ledger.equipped[Ledger.SLOT_WEAPON] = STARTER_WEAPON

	var saved_checkpoint := SaveManager.read(SaveManager.CHECKPOINT)
	checkpoint = Checkpoint.from_dict(saved_checkpoint)
	if not checkpoint.is_valid():
		checkpoint = _default_checkpoint()
	# Kısımlardan önceki kayıtlar tapınağı eski sahnede gösteriyor. Diske
	# yazmıyoruz; bir sonraki dinlenme doğru yolu zaten yazacak.
	var indexed: String = SHRINE_INDEX.scenes.get(checkpoint.shrine_id, "")
	if not indexed.is_empty() and indexed != checkpoint.scene_path:
		checkpoint.scene_path = indexed

	_start_session()


func _default_checkpoint() -> Checkpoint:
	var fresh := Checkpoint.new()
	fresh.scene_path = DEFAULT_SCENE
	fresh.shrine_id = DEFAULT_SHRINE
	return fresh


func _start_session() -> void:
	_flush_queued = false
	_respawning = false
	pending_shrine_menu = &""
	current_shrine = &""
	current_shop = &""
	_pending_spawn = checkpoint.shrine_id
	stats.rebuild(ledger)
	# Oyun her açıldığında boss'lar geri doğuyor; dinlenince ve ölünce değil.
	_defeated_bosses.clear()
	_reset_session()
	souls_changed.emit(ledger.souls)
	gold_changed.emit(ledger.gold)
	stats_changed.emit()
	inventory_changed.emit()


## Dinlenme, ölüm ve oyunun açılışı: can ve iksirler dolar, geçici düşmanlar
## geri gelir.
func _reset_session() -> void:
	session = Session.new()
	session.health = stats.max_health()
	session.potions = max_potions()
	health_changed.emit(session.health, stats.max_health())
	potions_changed.emit(session.potions, max_potions())


# ---------------------------------------------------------------------------
# Para birimleri (Defter, anında)
# ---------------------------------------------------------------------------

func souls() -> int:
	return ledger.souls


func gold() -> int:
	return ledger.gold


func add_souls(amount: int) -> void:
	if amount == 0:
		return
	ledger.souls = maxi(ledger.souls + amount, 0)
	souls_changed.emit(ledger.souls)
	_mark_dirty()


func add_gold(amount: int) -> void:
	if amount == 0:
		return
	ledger.gold = maxi(ledger.gold + amount, 0)
	gold_changed.emit(ledger.gold)
	_mark_dirty()


# ---------------------------------------------------------------------------
# Kalıcı dünya bayrakları ve tek seferlik ödüller (Defter, anında)
# ---------------------------------------------------------------------------

func has_flag(flag_id: String) -> bool:
	return ledger.has_flag(flag_id)


## Tek seferlik bir ödülü alır: sandık, yerdeki eşya, boss. Bayrak ve
## içerik aynı yazmaya girer; biri yazılıp diğeri yazılmadan oyun
## çökemez, yani eşya ne kaybolur ne kopyalanır. Zaten alınmışsa hiçbir
## şey vermez ve false döner.
func collect(flag_id: String, souls_reward: int = 0, gold_reward: int = 0,
		item_id: StringName = &"") -> bool:
	if flag_id.is_empty():
		push_error("GameState.collect: persist_id boş.")
		return false
	if has_flag(flag_id):
		return false
	if item_id != &"" and ITEM_CATALOG.find(item_id) == null:
		push_error("GameState.collect: '%s' eşyası katalogda yok." % item_id)
		return false

	ledger.flags[flag_id] = true
	if item_id != &"":
		_add_item(item_id)
	add_souls(souls_reward)
	add_gold(gold_reward)
	flag_set.emit(flag_id)
	_mark_dirty()
	return true


## Yenilen düşmanın ödülü. Sıradan düşman her seferinde aynı ödülü verir.
## Boss'un ilk kesilişi büyük ödülü ve eşyasını verir, bu Defter'e bir
## bayrakla yazılır; oyun yeniden açılıp boss yeniden kesildiğinde yalnızca
## küçük tekrar ödülü (repeat_souls, repeat_gold) gelir. İlk kesiliş
## olduysa true döner.
##
## Ganimet her kesilişte şansla düşer (roll_boss_loot). İlk kesilişte özel
## eşya garanti; sonrakilerde o da nadirliğinin şansıyla zar atar.
##
## Ruh kazancı statı (eşyalardan) bütün düşman ruhunu artırır; sandık
## ruhunu artırmaz.
func reward_defeat(data: EnemyData, spawn_id: String = "") -> bool:
	if data == null:
		return false
	if data.is_boss and not spawn_id.is_empty():
		var first := collect(FIRST_KILL_PREFIX + spawn_id, with_soul_gain(data.souls), data.gold,
			data.first_kill_item)
		var loot := roll_boss_loot(data, not first)
		if first:
			_log("%s yenildi! İlk zafer: %d ruh, %d altın%s%s" % [data.display_name,
				with_soul_gain(data.souls), data.gold, _item_suffix(data.first_kill_item),
				_loot_suffix(loot)])
			return true
		add_souls(with_soul_gain(data.repeat_souls))
		add_gold(data.repeat_gold)
		_log("%s yeniden yenildi: %d ruh, %d altın%s" % [data.display_name,
			with_soul_gain(data.repeat_souls), data.repeat_gold, _loot_suffix(loot)])
		return false
	add_souls(with_soul_gain(data.souls))
	add_gold(data.gold)
	return false


## Boss'un ganimetinden düşenler. Her eşya kendi nadirliğinin şansıyla
## (LOOT_TABLE) ayrı zar atar; sahip olunan eşya da düşebilir.
## include_signature: özel eşya da zar atsın mı (tekrar kesilişler).
## Düşenler hemen envantere girer ve Defter'e yazılır.
func roll_boss_loot(data: EnemyData, include_signature: bool) -> Array[StringName]:
	var candidates: Array[StringName] = data.drops.duplicate()
	if include_signature and data.first_kill_item != &"":
		candidates.append(data.first_kill_item)
	var dropped: Array[StringName] = []
	for item_id in candidates:
		var item := ITEM_CATALOG.find(item_id)
		if item != null and LOOT_TABLE.rolls(item.rarity, rng):
			_add_item(item_id)
			dropped.append(item_id)
	if not dropped.is_empty():
		_mark_dirty()
	return dropped


func _item_suffix(item_id: StringName) -> String:
	var item := ITEM_CATALOG.find(item_id) if item_id != &"" else null
	return ", %s" % item.display_name if item != null else ""


func _loot_suffix(loot: Array[StringName]) -> String:
	var names := PackedStringArray()
	for item_id in loot:
		names.append(ITEM_CATALOG.find(item_id).display_name)
	return ", Ganimet: %s" % ", ".join(names) if not names.is_empty() else ""


func with_soul_gain(amount: int) -> int:
	return roundi(amount * (1.0 + stats.value(StatId.SOUL_GAIN)))


## İçeriği olmayan kalıcı bayrak: kesilen boss, açılan kapı.
func set_flag(flag_id: String) -> bool:
	return collect(flag_id)


# ---------------------------------------------------------------------------
# Envanter ve kuşanma (Defter, anında)
# ---------------------------------------------------------------------------

func item_count(item_id: StringName) -> int:
	return ledger.count(item_id)


func equipped_in(slot: StringName) -> ItemData:
	return ITEM_CATALOG.find(ledger.equipped_in(slot))


## Eşyayı kuşanır. Yuva verilmezse uygun ilk boş yuva, o da yoksa ilk
## uygun yuva (içindekinin yerine) kullanılır. Aynı eşyayı iki aksesuar
## yuvasına takmak için iki tanesine sahip olmak gerekir.
func equip(item_id: StringName, slot: StringName = &"") -> bool:
	var item := ITEM_CATALOG.find(item_id)
	if item == null or ledger.count(item_id) == 0:
		return false
	if slot == &"":
		slot = _free_slot_for(item)
		if slot == &"":
			slot = _first_slot_for(item)
	if not _slot_accepts(slot, item):
		return false
	if _equipped_elsewhere(item_id, slot) >= ledger.count(item_id):
		return false
	ledger.equipped[slot] = item_id
	_loadout_changed()
	return true


## Yalnızca uygun boş bir yuva varsa kuşanır; dolu yuvadaki eşyayı
## yerinden etmez.
func equip_if_free(item_id: StringName) -> bool:
	var item := ITEM_CATALOG.find(item_id)
	if item == null:
		return false
	var slot := _free_slot_for(item)
	return slot != &"" and equip(item_id, slot)


func unequip(slot: StringName) -> void:
	if ledger.equipped_in(slot) == &"":
		return
	ledger.equipped[slot] = &""
	_loadout_changed()


func _add_item(item_id: StringName) -> void:
	ledger.inventory[item_id] = ledger.count(item_id) + 1
	inventory_changed.emit()


func _slot_accepts(slot: StringName, item: ItemData) -> bool:
	match item.slot:
		ItemData.Slot.WEAPON:
			return slot == Ledger.SLOT_WEAPON
		ItemData.Slot.RANGED, ItemData.Slot.SHIELD:
			return slot == Ledger.SLOT_OFFHAND
		ItemData.Slot.ARMOR:
			return slot == Ledger.SLOT_ARMOR
		_:
			return slot in Ledger.ACCESSORY_SLOTS


## Bu eşyadan kaç tanesi kuşanılmış.
func equipped_count(item_id: StringName) -> int:
	return _equipped_elsewhere(item_id, &"")


## Eşyanın takılı olduğu ilk yuva; takılı değilse &"".
func slot_of(item_id: StringName) -> StringName:
	for slot in Ledger.SLOTS:
		if ledger.equipped_in(slot) == item_id:
			return slot
	return &""


## Eşya bir yuvaya sığar mı (boş ya da dolu)? Envanter arayüzü "kuşan"
## seçeneğini göstermek için soruyor.
func has_free_slot_for(item_id: StringName) -> bool:
	var item := ITEM_CATALOG.find(item_id)
	return item != null and _free_slot_for(item) != &""


func _free_slot_for(item: ItemData) -> StringName:
	for slot in Ledger.SLOTS:
		if _slot_accepts(slot, item) and ledger.equipped_in(slot) == &"":
			return slot
	return &""


func _first_slot_for(item: ItemData) -> StringName:
	for slot in Ledger.SLOTS:
		if _slot_accepts(slot, item):
			return slot
	return &""


func _equipped_elsewhere(item_id: StringName, except_slot: StringName) -> int:
	var total := 0
	for slot in Ledger.SLOTS:
		if slot != except_slot and ledger.equipped_in(slot) == item_id:
			total += 1
	return total


## Kuşanılanlar ya da seviyeler değişti: statları yeniden hesapla. Maksimum
## can arttıysa artış anlık cana da eklenir; azaldıysa can yeni tavana kesilir.
func _loadout_changed() -> void:
	var old_max := stats.max_health()
	stats.rebuild(ledger)
	var new_max := stats.max_health()
	session.health = clampi(session.health + maxi(new_max - old_max, 0), 0, new_max)
	stats_changed.emit()
	inventory_changed.emit()
	health_changed.emit(session.health, new_max)
	_mark_dirty()


# ---------------------------------------------------------------------------
# Tapınak: stat yükseltme ve dükkân (yalnızca tapınakta)
# ---------------------------------------------------------------------------

func enter_shrine(shrine_id: StringName) -> void:
	current_shrine = shrine_id


func exit_shrine(shrine_id: StringName) -> void:
	if current_shrine == shrine_id:
		current_shrine = &""


func is_at_shrine() -> bool:
	return current_shrine != &""


func enter_shop(shrine_id: StringName) -> void:
	current_shop = shrine_id


func exit_shop(shrine_id: StringName) -> void:
	if current_shop == shrine_id:
		current_shop = &""


func is_at_shop() -> bool:
	return current_shop != &""


## Bir sonraki seviyenin ruh maliyeti; yükseltilemiyorsa ya da tavandaysa -1.
func upgrade_cost(stat: StringName) -> int:
	var def := STAT_TABLE.find(stat)
	if def == null or not def.upgradable:
		return -1
	var current := ledger.level(stat)
	if current >= def.max_level():
		return -1
	return def.cost_for_next(current)


func can_upgrade(stat: StringName) -> bool:
	var cost := upgrade_cost(stat)
	return is_at_shrine() and cost >= 0 and ledger.souls >= cost


## Ruhu harcayıp seviyeyi artırır. İkisi aynı yazmaya girer.
func upgrade_stat(stat: StringName) -> bool:
	if not can_upgrade(stat):
		return false
	var cost := upgrade_cost(stat)
	var potions_before := max_potions()
	ledger.souls -= cost
	ledger.stat_levels[stat] = ledger.level(stat) + 1
	souls_changed.emit(ledger.souls)
	_loadout_changed()
	# Yeni iksir şişesi dolu gelir. Bölüm ortasında bir doldurma hakkı gibi
	# görünebilir ama pahalı ve tek seferlik; yükseltmenin hemen hissedilmesi
	# daha önemli.
	var gained := max_potions() - potions_before
	if gained > 0:
		session.potions += gained
		potions_changed.emit(session.potions, max_potions())
	_log("%s yükseltildi: %d ruh" % [StatId.display_name(stat), cost])
	return true


## Altını harcayıp eşyayı envantere koyar; eşyanın yuvası boşsa hemen
## kuşanır (dolu yuvadaki eşyayı yerinden etmez). Stat'lar PlayerStats'ın
## tavanıyla kırpılarak gelir. Altın, envanter ve kuşanma aynı yazmaya
## girer: eşyayı alıp oyunu kapatınca altının geri gelmesi mümkün değil.
func buy_item(item_id: StringName) -> bool:
	if not is_at_shop():
		return false
	var item := ITEM_CATALOG.find(item_id)
	if item == null or ledger.gold < item.price:
		return false
	ledger.gold -= item.price
	_add_item(item_id)
	var worn := equip_if_free(item_id)
	gold_changed.emit(ledger.gold)
	_mark_dirty()
	if worn:
		_log("%s alındı ve kuşanıldı: %d altın" % [item.display_name, item.price])
	else:
		_log("%s alındı (çantada): %d altın" % [item.display_name, item.price])
	return true


func sell_price(item_id: StringName) -> int:
	var item := ITEM_CATALOG.find(item_id)
	return floori(item.price * SELL_RATIO) if item != null else 0


## Satılabilir mi: tezgâhtayız ve kuşanılmamış bir kopyası var.
func can_sell(item_id: StringName) -> bool:
	return is_at_shop() and ITEM_CATALOG.find(item_id) != null \
		and ledger.count(item_id) > equipped_count(item_id)


## Kuşanılmamış bir kopyayı alış fiyatının yarısına satar. Altın ve envanter
## aynı yazmaya girer. Kuşanılmış son kopya satılamaz: önce çıkarılmalı.
func sell_item(item_id: StringName) -> bool:
	if not can_sell(item_id):
		return false
	var item := ITEM_CATALOG.find(item_id)
	var price := sell_price(item_id)
	var left := ledger.count(item_id) - 1
	if left > 0:
		ledger.inventory[item_id] = left
	else:
		ledger.inventory.erase(item_id)
	ledger.gold += price
	gold_changed.emit(ledger.gold)
	inventory_changed.emit()
	_log("%s satıldı: %d altın" % [item.display_name, price])
	_mark_dirty()
	return true


# ---------------------------------------------------------------------------
# İksirler (Oturum) ve bölümler (Defter)
#
# İksirler tapınakta dinlenince doluyor. Ölüm cezalı bir dinlenme, oyunu
# açmak da dinlenmekle aynı sonucu veriyor; ikisi de dolduruyor. Bu yüzden
# kalan sayı kayda yazılmıyor, Oturum'da duruyor. Boss öldürmek iksir
# doldurmuyor; yalnızca bölümü ilerletiyor.
# ---------------------------------------------------------------------------

func potions() -> int:
	return session.potions


func max_potions() -> int:
	return roundi(stats.value(StatId.POTION_COUNT))


func potion_heal_amount() -> int:
	return roundi(max_health() * stats.value(StatId.POTION_HEAL))


func chapter() -> int:
	return ledger.chapter


## İçmeye değer mi: iksir var ve can dolu değil. Dolu canla içmek bir
## iksiri boşa harcamak olurdu.
func can_drink() -> bool:
	return not _respawning and session.potions > 0 and session.health < max_health()


## Bir iksir harcar ve canı iyileştirir. İyileşen canı döndürür.
func drink_potion() -> int:
	if not can_drink():
		return 0
	if not dev_infinite_potions:  ## GELİŞTİRME: sınırsız iksirde azalmaz
		session.potions -= 1
	var healed := heal_player(potion_heal_amount())
	potions_changed.emit(session.potions, max_potions())
	return healed


## Bölüm sonu boss'u öldü: bir sonraki bölüme geçilir. İksir doldurmuyor;
## iksirler tapınakta doluyor. Geçilmiş bir bölümü yeniden tamamlamak
## (yeniden doğan boss'u tekrar kesmek) bölümü geri almıyor.
func complete_chapter(number: int) -> void:
	if number < ledger.chapter:
		return
	ledger.chapter = number + 1
	chapter_completed.emit(number)
	_log("%d. bölüm tamamlandı." % number)
	_mark_dirty()


# ---------------------------------------------------------------------------
# Boss'lar (açılış boyunca)
#
# Yenilen boss dinlenince ve ölünce geri gelmiyor, ama oyun yeniden
# açılınca geliyor. Bu yüzden ne Defter'de ne Oturum'da: GameState'in
# kendisinde, yalnızca load_game ve new_game'in temizlediği bir listede.
# Ödülü (ruh, altın) ve bölüm ilerlemesi ise Defter'e anında yazılıyor.
# ---------------------------------------------------------------------------

func defeat_boss(spawn_id: String) -> void:
	_defeated_bosses[spawn_id] = true
	enemy_killed.emit(spawn_id)


func is_boss_defeated(spawn_id: String) -> bool:
	return _defeated_bosses.has(spawn_id)


# ---------------------------------------------------------------------------
# Can (Oturum)
# ---------------------------------------------------------------------------

func max_health() -> int:
	return stats.max_health()


func health() -> int:
	return session.health


## Gerçekten düşen canı döndürür. Can sıfırlanırsa ölüm burada tetiklenir.
func damage_player(amount: int) -> int:
	if dev_invulnerable:  ## GELİŞTİRME
		return 0
	if _respawning or amount <= 0 or session.health <= 0:
		return 0
	var dealt := mini(amount, session.health)
	session.health -= dealt
	health_changed.emit(session.health, max_health())
	if session.health == 0:
		die()
	return dealt


func heal_player(amount: int) -> int:
	if _respawning or amount <= 0:
		return 0
	var healed := mini(amount, max_health() - session.health)
	if healed <= 0:
		return 0
	session.health += healed
	health_changed.emit(session.health, max_health())
	return healed


## Can çalma. Zırhtan sonra gerçekten düşen hasar üzerinden hesaplanır;
## yuvarlanmayan artık bir sonraki vuruşa taşınır.
func apply_lifesteal(damage_dealt: int) -> int:
	var rate := stats.value(StatId.LIFESTEAL)
	if rate <= 0.0 or damage_dealt <= 0:
		return 0
	var total := damage_dealt * rate + session.lifesteal_carry
	var whole := floori(total)
	session.lifesteal_carry = total - whole
	return heal_player(whole)


# ---------------------------------------------------------------------------
# Geçici düşmanlar (Oturum)
# ---------------------------------------------------------------------------

## Geçici bir düşman öldü. Oda yeniden açılınca bu kimlik atlanır;
## dinlenince, ölünce ve oyun yüklenince liste temizlenir.
func register_kill(spawn_id: String) -> void:
	session.killed[spawn_id] = true
	enemy_killed.emit(spawn_id)


func is_killed(spawn_id: String) -> bool:
	return session.killed.has(spawn_id)


# ---------------------------------------------------------------------------
# Dinlenme ve ölüm
# ---------------------------------------------------------------------------

## Tapınakta dinlen: kontrol noktasını yaz, canı doldur, geçici düşmanları
## geri getir (oda yeniden yüklenir).
func rest_at(shrine_id: StringName, scene_path: String) -> void:
	if _respawning:
		return
	checkpoint.shrine_id = shrine_id
	checkpoint.scene_path = scene_path
	SaveManager.write(SaveManager.CHECKPOINT, checkpoint.to_dict())
	flush_now()
	_reset_session()
	_log("Dinlendin. Düşmanlar geri döndü.")
	pending_shrine_menu = shrine_id
	rested.emit(shrine_id)
	_respawn_at_checkpoint()


## Cezalı dinlenme: ruhların %30'u silinir (aşağı yuvarlanır), son
## tapınakta doğulur, can dolar, geçici düşmanlar yeniden doğar. Ceza
## Defter'e hemen yazılır; ölüp oyunu kapatmak cezayı geri almaz.
func die() -> void:
	if _respawning:
		return
	pending_shrine_menu = &""
	var lost := floori(ledger.souls * DEATH_SOUL_LOSS)
	ledger.souls -= lost
	souls_changed.emit(ledger.souls)
	flush_now()
	_reset_session()
	_log("Öldün: %d ruh kaybedildi." % lost)
	player_died.emit(lost)
	_respawn_at_checkpoint()


func _respawn_at_checkpoint() -> void:
	_pending_spawn = checkpoint.shrine_id
	current_shrine = &""
	current_shop = &""
	var scene_path := checkpoint.scene_path
	if not ResourceLoader.exists(scene_path):
		push_error("GameState: kontrol noktası sahnesi '%s' yok, varsayılana dönülüyor." % scene_path)
		scene_path = DEFAULT_SCENE
	respawn_requested.emit(scene_path, checkpoint.shrine_id)
	if auto_change_scene and is_inside_tree():
		_respawning = true
		_arrival_portal = &""
		SceneFader.change_scene.call_deferred(scene_path)


## Player her odada yeniden oluşuyor ve _ready'sinde bunu çağırıyor:
## bekleyen bir doğma noktası varsa (oyun yüklendi, dinlenildi, ölündü)
## oyuncu oraya yerleşir. Yoksa sahnedeki yerinde kalır.
func place_player(player: Node2D) -> void:
	_respawning = false
	if _pending_spawn == &"":
		return
	var target := _pending_spawn
	_pending_spawn = &""
	for node in get_tree().get_nodes_in_group(SPAWN_GROUP):
		var point := node as Node2D
		if point != null and point.get(&"spawn_id") == target:
			player.global_position = point.global_position
			return


# ---------------------------------------------------------------------------
# Portal geçişi
# ---------------------------------------------------------------------------

## Hedef sahnedeki portala yolculuk. Hiçbir şey kaydetmez. Oyuncu, ekran
## açılıp end_travel çağrılana kadar kilitli ve dokunulmaz.
func travel(target_scene: String, target_portal: StringName) -> void:
	if _traveling:
		return
	_traveling = true
	_pending_spawn = target_portal
	_arrival_portal = target_portal
	current_shrine = &""
	current_shop = &""
	travel_requested.emit(target_scene, target_portal)
	if auto_change_scene and is_inside_tree():
		if not ResourceLoader.exists(target_scene):
			push_error("GameState: portal hedefi '%s' yok." % target_scene)
			end_travel()
			return
		SceneFader.change_scene(target_scene)


## Karartma bitti (SceneFader çağırır; testler elle).
func end_travel() -> void:
	_traveling = false


## Eski kayıtlar ve geri dönüş: kontrol noktasının kısmı bu kısmın
## ilerisindeyse (z1_s3 > z1_s1) bu kısmın arenaları ve çıkışı açık sayılır.
## section_key "z<b>_s<k>" ya da test için başka bir şey (o zaman false).
func section_unlocked_by_progress(section_key: String) -> bool:
	var here := _section_order(section_key)
	var saved := _section_order(checkpoint.scene_path.get_file().get_basename())
	return here >= 0 and saved > here


static func _section_order(key: String) -> int:
	var parts := key.split("_")
	if parts.size() != 2 or not parts[0].begins_with("z") or not parts[1].begins_with("s"):
		return -1
	return int(parts[0].substr(1)) * 10 + int(parts[1].substr(1))


## Bekleyen Tapınak menüsünü bir kez verir (&"" yoksa) ve siler.
func take_pending_shrine_menu() -> StringName:
	var id := pending_shrine_menu
	pending_shrine_menu = &""
	return id


## Ölüm ya da dinlenme sonrası sahne yükleniyor (oyuncu yerine konmadı).
func is_respawning() -> bool:
	return _respawning


func is_traveling() -> bool:
	return _traveling


func arrival_portal() -> StringName:
	return _arrival_portal


func clear_arrival() -> void:
	_arrival_portal = &""


# ---------------------------------------------------------------------------
# Kaydetme
# ---------------------------------------------------------------------------

## "Anında kaydet" her olayda diske yazmak demek değil. Boss ölür, eşya
## düşürür, altın verir: aynı karede üç olay. Defter kirli diye işaretlenir
## ve kare sonunda tek seferde yazılır; ilgili değişiklikler böylece
## kendiliğinden aynı yazmaya girer.
func _mark_dirty() -> void:
	if _flush_queued:
		return
	_flush_queued = true
	_flush_deferred.call_deferred()


func _flush_deferred() -> void:
	if _flush_queued:
		flush_now()


func flush_now() -> void:
	_flush_queued = false
	SaveManager.write(SaveManager.LEDGER, ledger.to_dict())


func _log(text: String) -> void:
	last_event = text
	event_logged.emit(text)
