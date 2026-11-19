"""Grimcore: bölgelerin kısımlarını bir parça kütüphanesinden üretir.

Her bölge dört kısım; her kısım ayrı bir sahne (scenes/levels/zones/).
Kısım, soldan sağa dizilen parçalardan oluşuyor; her parça bir Python
fonksiyonu ve kendi zeminini, düşmanlarını, tuzaklarını yazıyor.

Tekrar etmesin diye:
  - her kısmın kendi tohumlu rastgele üreteci var (aynı tohum aynı harita);
  - parçalar sayılarını (çukur, heykel, düşman sayısı, faz) o üreteçten seçer;
  - parça havuzu tur tur karıştırılır; 6 parçalık bir pencerede aynı parça
    iki kez gelmez.

Kısımlar süre tahmini hedefe ulaşana kadar dolar (ara kısım 10, boss kısmı
7 dakika). Tahmin tests/rpg_test.gd'deki formülün aynısı ve ölçüm
katsayısıyla düzeltiliyor (MEASURED_SCALE: 1-1'in tam geçişi 4:46,
formül 10.5 dk). Her yeni ölçümle güncellenecek.

Yazılanlar:
  scenes/levels/zones/z<b>_s<k>.tscn   kısımlar
  data/world/shrine_index.tres         tapınak -> sahne
  data/world/sections.json             testlerin okuduğu özet

Çalıştırma:  python tools/gen_sections.py .   (ardından tools/gen_enemies.py)
"""
import json
import os
import random
import re
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import scene_kit as kit  # noqa: E402

ROOT = sys.argv[1] if len(sys.argv) > 1 else "."
CAMP_SCENE = "res://scenes/levels/test_arena.tscn"
SECTION_DIR = "scenes/levels/zones"
FIRE = "res://scenes/traps/fire_statue.tscn"
LAUNCHER = "res://scenes/traps/arrow_launcher.tscn"
CRUSHER = "res://scenes/traps/crusher.tscn"
PENDULUM = "res://scenes/traps/pendulum_blade.tscn"
WATER = "res://scenes/traps/poison_water.tscn"
FALLING = "res://scenes/traps/falling_platform.tscn"
MOVING = "res://scenes/traps/moving_platform.tscn"

# Süre tahmini (tests/rpg_test.gd ile aynı).
COMBO_SECONDS = 1.3
DODGE_FACTOR = 2.0
APPROACH_SECONDS = 4.0
RANGED_APPROACH_SECONDS = 3.0
PARKOUR_SECONDS = 6.0
BOSS_DODGE_FACTOR = 3.0
MEASURED_SCALE = 0.45
RUN_SPEED = 330.0
TARGET_MID = 6.0
TARGET_BOSS = 4.0
# Portalların önündeki tuzaksız, düşmansız düzlük.
SAFE_PX = 400
# Aynı parçanın tekrar edemeyeceği pencere.
WINDOW = 6

ZONES = {
    1: dict(name="Unutulmuş Mahzen", floor=(0.20, 0.21, 0.26), plat=(0.26, 0.27, 0.33),
            normals=["z1_kemik_asker", "z1_magara_sicani"], ranged="z1_kemik_okcu",
            boss="z1_mahzen_bekcisi", boss_id="arena/mahzen_bekcisi", trap_damage=12,
            crowd=1.0, tempo=1.0),
    2: dict(name="Batık Kale", floor=(0.14, 0.24, 0.26), plat=(0.19, 0.31, 0.33),
            normals=["z2_pasli_sovalye", "z2_batik_ruh"], ranged="z2_zipkinci",
            boss="z2_bogulmus_kral", boss_id="arena/bogulmus_kral", trap_damage=22,
            crowd=1.2, tempo=0.9),
    3: dict(name="Kül Tapınağı", floor=(0.27, 0.15, 0.12), plat=(0.36, 0.21, 0.16),
            normals=["z3_kul_muhafizi", "z3_alev_cini"], ranged="z3_kul_buyucusu",
            boss="z3_kul_lordu", boss_id="arena/kul_lordu", trap_damage=32,
            crowd=1.4, tempo=0.8),
}

SHOPS = {
    "batik_kale": ["zehirli_yay", "kor_kilici", "kule_kalkani", "vampir_yuzugu"],
    "kul_tapinagi": ["kemikkiran", "kule_kalkani", "keskinlik_tilsimi", "ruzgar_yuzugu"],
}

# Her tapınağın küçük pazarı: bölgenin sıradan ve nadir eşyaları.
# SHOPS'ta adı geçen tapınaklar kendi stoğunu koruyor. Boss ganimeti
# (zincir_zirh, ates_tasi_kolye, demir_kalkan ve üst bölgelerinkiler)
# hiçbir pazarda yok: onlar boss'tan düşüyor.
ZONE_TRINKETS = {
    1: ["demir_kilic", "deri_yelek", "tahta_kalkan", "kan_yuzugu", "delici_tilsim",
        "cevik_bilezik", "panzehir_muskasi", "av_yayi"],
    2: ["gumus_pala", "vampir_yuzugu", "kor_yuzugu", "firlatma_bicaklari", "kan_yuzugu",
        "deri_yelek", "tahta_kalkan", "cevik_bilezik"],
    3: ["gumus_pala", "ruzgar_yuzugu", "kor_yuzugu", "firlatma_bicaklari", "vampir_yuzugu",
        "delici_tilsim", "panzehir_muskasi"],
}


def shop_for(shrine_id, zone):
    """Tapınağın stoğu: adı geçenler SHOPS'tan, diğerleri bölgeden 3–4 eşya.

    Tohum tapınak kimliği: aynı tapınak her üretimde aynı stoğu alıyor,
    komşu tapınaklar farklı.
    """
    if shrine_id in SHOPS:
        return SHOPS[shrine_id]
    rng = random.Random(shrine_id)
    pool = list(ZONE_TRINKETS[zone])
    rng.shuffle(pool)
    return sorted(pool[:rng.choice([3, 4])])


# persist_id -> (ruh, altın, eşya). Eski haritanın sandıkları, kimlikleri aynı.
CHESTS = {
    "z1/chest_ledge": (80, 0, "panzehir_muskasi"),
    "z2/chest_floor": (100, 150, "delici_tilsim"),
    "z2/chest_high": (120, 150, "firtina_yayi"),
    "z3/chest_high": (200, 200, "ejder_disi"),
}

# Her kısmın başındaki tapınak. Eski kimlikler yerinde; yenileri yalnızca
# dinlenme yeri.
SHRINE_AT = {
    (1, 1): "mahzen_esigi", (1, 2): "mahzen_dehlizi", (1, 3): "mahzen_derinlik", (1, 4): "bekci_onu",
    (2, 1): "batik_kale", (2, 2): "batik_avlu", (2, 3): "batik_derinlik", (2, 4): "kral_onu",
    (3, 1): "kul_tapinagi", (3, 2): "kul_koridoru", (3, 3): "kul_derinlik", (3, 4): "lord_onu",
}
CHESTS_AT = {(1, 1): [("z1/chest_ledge", "high")],
             (2, 2): [("z2/chest_floor", "floor"), ("z2/chest_high", "high")],
             (3, 3): [("z3/chest_high", "high")]}

POOL_MIXED = ["platform_kulesi", "duz_yol", "ates_koridoru", "cukur_atlama", "dusman_arenasi",
              "ok_yolu", "basamaklar", "dusen_platformlar", "pusu", "bicak_salonu", "zehir_havuzu",
              "hareketli_gecit", "ezici_tunel", "dikenli_ucurum", "tirmanis", "okcu_kulesi",
              "devriye_koridoru", "dikenli_kopru", "karma_salon"]
# 2. kısımlar tuzak ağırlıklı.
POOL_TRAPS = ["platform_kulesi", "ates_koridoru", "dusen_platformlar", "ok_yolu", "bicak_salonu",
              "pusu", "ezici_tunel", "zehir_havuzu", "dikenli_ucurum", "hareketli_gecit",
              "duz_yol", "karma_salon", "dikenli_kopru", "tirmanis", "devriye_koridoru",
              "okcu_kulesi"]


# ---------------------------------------------------------------------------
# Süre tahmini için veri
# ---------------------------------------------------------------------------

def _tres_number(path, key):
    text = open(os.path.join(ROOT, path), encoding="utf-8").read()
    match = re.search(r"^%s = ([-0-9.]+|true|false)" % key, text, re.M)
    if not match:
        return 0.0
    value = match.group(1)
    return 1.0 if value == "true" else 0.0 if value == "false" else float(value)


COMBO = None


def combos(enemy_id, damage, pen):
    path = "data/enemies/%s.tres" % enemy_id
    hp = _tres_number(path, "max_health")
    armor = _tres_number(path, "armor")
    mitigation = 100.0 / (100.0 + armor * (1.0 - pen))
    return hp / (COMBO * damage * mitigation)


def is_ranged(enemy_id):
    return _tres_number("data/enemies/%s.tres" % enemy_id, "ranged") > 0.5


def expected_player(zone, index):
    path = "data/zones/zone_%d.tres" % zone
    t = (index - 1) / 3.0
    damage = (_tres_number(path, "entry_damage") * (1 - t) + _tres_number(path, "exit_damage") * t)
    pen = (_tres_number(path, "entry_armor_pen") * (1 - t) + _tres_number(path, "exit_armor_pen") * t)
    return damage, pen


def estimate_minutes(info):
    damage, pen = expected_player(info["zone"], info["index"])
    seconds = info["walk_px"] / RUN_SPEED
    for enemy in info["enemies"]:
        seconds += combos(enemy, damage, pen) * COMBO_SECONDS * DODGE_FACTOR + APPROACH_SECONDS
        if is_ranged(enemy):
            seconds += RANGED_APPROACH_SECONDS
    seconds += sum(t["wait"] for t in info["traps"])
    seconds += info["parkour"] * PARKOUR_SECONDS
    if info["boss"]:
        seconds += combos(info["boss"], damage, pen) * COMBO_SECONDS * BOSS_DODGE_FACTOR
    return seconds * MEASURED_SCALE / 60.0


# ---------------------------------------------------------------------------
# Bağlam
# ---------------------------------------------------------------------------

class Ctx:
    """Bir kısmın üretim bağlamı: sahne, bölge, rastgele üreteç ve özet."""

    def __init__(self, zone, index):
        self.zone = zone
        self.index = index
        self.z = ZONES[zone]
        self.rng = random.Random(zone * 100 + index)
        self.scene = kit.Scene("Z%dS%d" % (zone, index))
        self.section_id = "%d-%d" % (zone, index)
        self.prefix = "z%d_s%d" % (zone, index)
        self.piece_no = 0
        self.info = dict(id=self.section_id, zone=zone, index=index,
                         scene="res://%s/%s.tscn" % (SECTION_DIR, self.prefix),
                         chunks=[], walk_px=0, enemies=[], traps=[], parkour=0, boss="",
                         shrines=[], portals=[], patrol=0, ranged=0, arenas=[], pieces=[])
        self.branch = None
        self.lowest = 0
        self.highest = 0
        self.spawn = (110, -2)
        self.pending_chests = {"floor": [], "high": []}

    def count(self, low, high):
        """Bölgenin kalabalık çarpanıyla, aralıktan bir düşman sayısı."""
        return max(1, round(self.rng.randint(low, high) * self.z["crowd"]))

    def tempo(self, seconds):
        return round(seconds * self.z["tempo"], 2)

    def phase(self, period):
        return round(self.rng.uniform(0.0, period), 2)

    # --- ortak yerleştiriciler
    def floor(self, x0, x1, top, depth=400):
        self.lowest = max(self.lowest, top)
        self.highest = min(self.highest, top)
        return self.scene.floor(x0, x1, top, self.z["floor"], depth=depth)

    def solid(self, name, x, y, w, h):
        self.highest = min(self.highest, y)
        return self.scene.solid(name, x, y, w, h, self.z["plat"])

    def platform(self, cx, top, w):
        self.highest = min(self.highest, top)
        return self.scene.platform("Platform", cx, top, w, self.z["plat"])

    def enemy(self, data, x, y, patrol=0, spawn_id=None, counted=None):
        props = {
            "position": (x, y),
            "data": self.scene.ext("res://data/enemies/%s.tres" % data, "Resource"),
            "spawn_id": spawn_id or "%s/%s_%d" % (self.prefix, self._piece_name, self._enemy_no())}
        if patrol > 0:
            props["patrol_range"] = float(patrol)
            self.info["patrol"] += 1
        self.scene.node("Enemy", parent=".", instance=kit.ENEMY, props=props)
        if counted is None:
            counted = spawn_id is None
        if counted:
            self.info["enemies"].append(data)
            if data == self.z["ranged"]:
                self.info["ranged"] += 1

    def platform_enemy(self, data, cx, top, w):
        """Platformun üstünde, platformun içinde devriye gezen düşman."""
        self.enemy(data, cx, top, patrol=max(w // 2 - 30, 0))

    def melee(self, offset=0):
        normals = self.z["normals"]
        return normals[(self.piece_no + offset) % len(normals)]

    def patrol_range(self):
        return self.rng.randint(12, 26) * 10

    def chest(self, persist_id, x, y):
        souls, gold, item = CHESTS[persist_id]
        self.scene.node("Chest", instance=kit.CHEST, props={
            "position": (x, y), "persist_id": persist_id, "souls": souls, "gold": gold,
            "item_id": kit.sname(item)})

    def take_chest(self, where):
        return self.pending_chests[where].pop(0) if self.pending_chests[where] else None

    def trap(self, kind, wait):
        self.info["traps"].append(dict(kind=kind, wait=round(wait, 2)))

    def instance(self, name, scene, props):
        return self.scene.node(name, instance=scene, props=dict(props))

    def _enemy_no(self):
        self._enemies_in_piece += 1
        return self._enemies_in_piece

    def begin_piece(self, name):
        self.piece_no += 1
        self._piece_name = "%s%d" % (name, self.piece_no)
        self._enemies_in_piece = 0
        self.info["chunks"].append(name)


# ---------------------------------------------------------------------------
# Parçalar. İmza: chunk(ctx, x, y) -> (genişlik, çıkış_y)
# ---------------------------------------------------------------------------

CHUNKS = {}


def chunk(fn):
    CHUNKS[fn.__name__] = fn
    return fn


def spread(ctx, kinds, x0, x1, y, patrol=False):
    """Düşmanları [x0, x1] aralığına eşit aralıkla dizer."""
    if not kinds:
        return
    step = (x1 - x0) / (len(kinds) + 1)
    for i, data in enumerate(kinds):
        rng = 0
        if patrol and data != ctx.z["ranged"]:
            rng = min(ctx.patrol_range(), int(step * 0.45))
        ctx.enemy(data, round(x0 + step * (i + 1)), y, patrol=rng)


def mix(ctx, count, ranged=0):
    """count yakın dövüşçü (iki tür sırayla) ve sonda ranged menzilli."""
    normals = ctx.z["normals"]
    start = ctx.rng.randint(0, 1)
    return [normals[(start + i) % 2] for i in range(count)] + [ctx.z["ranged"]] * ranged


def _item_chest(ctx, persist_id, x, y):
    """Sapak sandığı: ruh ve altın yok, bölgenin ufak tefek eşyası (gelir
    dengesine dokunmuyor)."""
    rng = random.Random(persist_id)
    item = rng.choice(ZONE_TRINKETS[ctx.zone])
    ctx.scene.node("Chest", instance=kit.CHEST, props={
        "position": (x, y), "persist_id": persist_id, "souls": 0, "gold": 0,
        "item_id": kit.sname(item)})


def yukari_sapak(ctx, x, y, n):
    """Sapak: ana yol düz; üstte basamaklarla çıkılan bir oda, sandık ve
    bir düşman. Odanın kenarından ana yola inilir."""
    w = 1000
    ctx.floor(x, x + w, y)
    ctx.platform(x + 180, y - 100, 160)
    ctx.platform(x + 360, y - 200, 160)
    ctx.platform(x + 540, y - 300, 160)
    room = 360
    ctx.platform(x + 800, y - 300, room)
    ctx.platform_enemy(ctx.melee(), x + 780, y - 300, room)
    _item_chest(ctx, "%s/sapak_%d" % (ctx.prefix, n), x + 920, y - 300)
    ctx.info["parkour"] += 3
    ctx.branch = dict(branch="up", bx0=x + 100, bx1=x + w, by0=y - 420, by1=y - 80)
    return w, y


def asagi_sapak(ctx, x, y, n):
    """Sapak: ana yol bir köprü ve küçük bir boşlukla geçiliyor; boşluktan
    aşağıdaki mağaraya inilir (sandık, bir düşman), basamaklarla çıkılır."""
    w = 1000
    ctx.floor(x, x + 300, y)
    ctx.floor(x + 300, x + 580, y, depth=24)  # ince köprü; altı mağara
    ctx.floor(x + 700, x + w, y)              # boşluk: x+580..x+700
    cave = y + 300
    # Mağara zemini ana yolun parçası değil (adı Floor değil).
    ctx.solid("CaveFloor", x + 300, cave, 400, 100)
    ctx.lowest = max(ctx.lowest, cave)
    ctx.enemy(ctx.melee(), x + 440, cave, patrol=90)
    _item_chest(ctx, "%s/sapak_%d" % (ctx.prefix, n), x + 340, cave)
    ctx.platform(x + 640, cave - 100, 100)
    ctx.platform(x + 640, cave - 200, 100)
    ctx.info["parkour"] += 3
    ctx.branch = dict(branch="down", bx0=x + 300, bx1=x + 700, by0=y + 40, by1=cave + 10)
    return w, y


def kilitli_arena(ctx, x, y, n):
    """Kilitli arena: girince iki yan kapanır, içerideki düşmanlar ölünce açılır."""
    w = 900
    ctx.floor(x, x + w, y)
    arena_id = "%s/arena_%d" % (ctx.prefix, n)
    kinds = mix(ctx, ctx.count(2, 4)) + [ctx.z["ranged"]]
    ids = []
    step = (w - 300) / max(len(kinds) - 1, 1)
    for i, data in enumerate(kinds):
        spawn_id = "%s_%d" % (arena_id, i + 1)
        ids.append(spawn_id)
        ctx.enemy(data, round(x + 150 + step * i), y, spawn_id=spawn_id, counted=True)
    ctx.scene.node("ArenaGate_%d" % n, instance=kit.ARENA_GATE, props={
        "position": (x + w // 2, y), "arena_id": arena_id, "enemy_ids": kit.strings(ids),
        "width": float(w)})
    ctx.info["arenas"].append(arena_id)
    return w, y


def portal_alani(ctx, x, y, side, target_scene, target_portal, label, requires_chapter=0):
    """Kısmın ucu: duvar, zemin, portal."""
    w = 260
    ctx.floor(x, x + w, y)
    pid = "%s_%s" % (ctx.prefix, side)
    if side == "west":
        ctx.scene.wall("WallWest", x, y - 900, y + 400, ctx.z["floor"])
        px = x + 110
    else:
        ctx.scene.wall("WallEast", x + w, y - 900, y + 400, ctx.z["floor"])
        px = x + w - 110
    props = {
        "position": (px, y), "portal_id": kit.sname(pid), "target_scene": target_scene,
        "target_portal": kit.sname(target_portal), "label": label,
        "requires_chapter": requires_chapter}
    if side == "east" and ctx.info["arenas"]:
        # Çıkış, kısmın kilitli arenaları temizlenince açılıyor ve açık kalıyor.
        props["requires_arenas"] = kit.strings(ctx.info["arenas"])
        props["section_id"] = ctx.prefix
    ctx.scene.node("Portal_%s" % side.capitalize(), instance=kit.PORTAL, props=props)
    ctx.info["portals"].append(dict(id=pid, target_scene=target_scene, target_portal=target_portal,
                                    requires_chapter=requires_chapter))
    if side == "west":
        # Sahne doğrudan açılırsa oyuncu portalın içinde değil, yanında doğsun.
        ctx.spawn = (px + 100, y - 2)
    return w, y


def tapinak_alani(ctx, x, y, shrine_id):
    """Güvenli düz alan, tapınak ve (varsa) dükkân."""
    w = 460
    ctx.floor(x, x + w, y)
    ctx.scene.node("Shrine_%s" % shrine_id, instance=kit.SHRINE, props={
        "position": (x + w // 2, y), "shrine_id": kit.sname(shrine_id),
        "shop_stock": kit.snames(shop_for(shrine_id, ctx.zone))})
    ctx.info["shrines"].append(shrine_id)
    return w, y


@chunk
def duz_yol(ctx, x, y):
    """Düz zemin, devriye gezen düşmanlar; bekleyen yer sandığı burada."""
    n = ctx.count(2, 4)
    w = 420 + n * 240
    ctx.floor(x, x + w, y)
    spread(ctx, mix(ctx, n), x + 60, x + w - 160, y, patrol=True)
    chest = ctx.take_chest("floor")
    if chest:
        ctx.chest(chest, x + w - 90, y)
    return w, y


@chunk
def cukur_atlama(ctx, x, y):
    """Çukurlar ve aralarında kısa zeminler; her çukur bir parkur."""
    seg = ctx.rng.choice([200, 240, 280])
    cx = x
    top = y
    ctx.floor(cx, cx + seg, top)
    cx += seg
    for i in range(ctx.rng.randint(2, 4)):
        cx += ctx.rng.randint(14, 18) * 10
        if i % 2 == 0:
            top += -40 if top > -120 else 40
        ctx.floor(cx, cx + seg, top)
        cx += seg
        ctx.info["parkour"] += 1
    return cx - x, top


@chunk
def dikenli_ucurum(ctx, x, y):
    """Dibinde diken olan uçurumlar."""
    seg = 240
    cx = x
    ctx.floor(cx, cx + seg, y)
    cx += seg
    for _ in range(ctx.rng.randint(2, 3)):
        gap = ctx.rng.randint(16, 18) * 10
        ctx.scene.node("PitSpikes", instance=kit.SPIKES, props={"position": (cx + gap // 2, y + 300)})
        cx += gap
        ctx.floor(cx, cx + seg, y)
        cx += seg
        ctx.info["parkour"] += 1
        ctx.trap("spike_pit", 0.5)
    return cx - x, y


@chunk
def basamaklar(ctx, x, y):
    """Yükselen ya da alçalan basamaklar."""
    steps = ctx.rng.randint(3, 5)
    seg = ctx.rng.choice([180, 200, 240])
    rise = ctx.rng.choice([40, 50, 60])
    direction = -1 if y > -150 else 1
    top = y
    for i in range(steps):
        ctx.floor(x + i * seg, x + (i + 1) * seg, top)
        top += rise * direction
    top -= rise * direction
    ctx.info["parkour"] += steps // 2
    return steps * seg, top


@chunk
def platform_kulesi(ctx, x, y):
    """Üst üste platformlar (çift zıplama); tepede düşman ve bekleyen yüksek sandık."""
    w = 760
    ctx.floor(x, x + w, y)
    step = ctx.rng.choice([95, 100, 110])
    ctx.platform(x + 200, y - step, 180)
    ctx.platform(x + 420, y - step * 2, 180)
    ctx.platform(x + 620, y - step * 3, 180)
    ctx.platform_enemy(ctx.melee(), x + 420, y - step * 2, 180)
    chest = ctx.take_chest("high")
    if chest:
        ctx.chest(chest, x + 640, y - step * 3)
    else:
        ctx.platform_enemy(ctx.z["ranged"], x + 620, y - step * 3, 180)
    ctx.info["parkour"] += 3
    return w, y


@chunk
def dusen_platformlar(ctx, x, y):
    """Çukurun üstünde düşen platform dizisi: durmadan geç."""
    seg = 240
    ctx.floor(x, x + seg, y)
    cx = x + seg
    for _ in range(ctx.rng.randint(2, 4)):
        cx += ctx.rng.randint(12, 15) * 10
        ctx.instance("Falling", FALLING, {"position": (cx + 60, y), "shake_time": ctx.tempo(0.5)})
        cx += 120
        ctx.info["parkour"] += 1
        ctx.trap("falling", 0.5)
    cx += 140
    ctx.floor(cx, cx + seg, y)
    return cx + seg - x, y


@chunk
def hareketli_gecit(ctx, x, y):
    """Hareketli platformla geçilen geniş boşluk."""
    seg = 240
    ctx.floor(x, x + seg, y)
    travel = ctx.rng.choice([260, 300, 340])
    period = ctx.tempo(ctx.rng.choice([3.5, 4.0, 4.5]))
    start = x + seg + 20 + 70
    ctx.instance("Mover", MOVING, {"position": (start, y), "travel": (travel, 0), "period": period})
    end = start + travel + 70 + 20
    ctx.floor(end, end + seg, y)
    ctx.info["parkour"] += 2
    ctx.trap("moving", period / 2)
    return end + seg - x, y


@chunk
def ates_koridoru(ctx, x, y):
    """Duvarda sırayla yanan ateş heykelleri."""
    statues = ctx.rng.randint(2, 4)
    gap = ctx.rng.choice([240, 260, 300])
    w = 300 + statues * gap
    period = ctx.tempo(2.4)
    ctx.floor(x, x + w, y)
    for i in range(statues):
        sx = x + 160 + i * gap
        ctx.scene.node("Niche", "Polygon2D", props={
            "position": (sx - 34, y - 70), "color": kit.color(ctx.z["plat"]),
            "polygon": "PackedVector2Array(0, 0, 24, 0, 24, 70, 0, 70)"})
        ctx.instance("Fire", FIRE, {"position": (sx, y - 20), "direction": 1,
                                    "damage": ctx.z["trap_damage"], "phase": ctx.phase(period),
                                    "period": period})
        ctx.trap("fire", 0.9)
    return w, y


@chunk
def ok_yolu(ctx, x, y):
    """Uçtan uca ok atılan uzun yol; arada devriye ve sonda bir okçu."""
    w = ctx.rng.choice([1400, 1500, 1700])
    ctx.floor(x, x + w, y)
    ctx.instance("Launcher", LAUNCHER, {"position": (x + 30, y - 20), "direction": 1,
                                        "damage": ctx.z["trap_damage"], "max_distance": w - 60,
                                        "period": ctx.tempo(2.0), "phase": ctx.phase(2.0)})
    ctx.instance("Launcher", LAUNCHER, {"position": (x + w - 30, y - 28), "direction": -1,
                                        "damage": ctx.z["trap_damage"], "max_distance": w - 60,
                                        "phase": ctx.phase(2.4), "period": ctx.tempo(2.4)})
    ctx.trap("arrow", 0.6)
    ctx.trap("arrow", 0.6)
    spread(ctx, mix(ctx, ctx.count(1, 2), 1), x + 300, x + w - 300, y, patrol=True)
    return w, y


@chunk
def zehir_havuzu(ctx, x, y):
    """Zehirli su dolu çukur, ortasında basamak taşı."""
    seg = 240
    gap = ctx.rng.choice([150, 170])
    stone = ctx.rng.choice([180, 200, 240])
    ctx.floor(x, x + seg, y)
    pool_x0 = x + seg
    pool_x1 = pool_x0 + gap + stone + gap
    ctx.solid("PoolBed", pool_x0, y + 70, pool_x1 - pool_x0, 330)
    # Taşın iki yanında ayrı su: taşın üstü kuru (tek su alanı taşı da
    # kaplıyordu, üstünde durana zehir işliyordu).
    for wx0 in (pool_x0, pool_x0 + gap + stone):
        ctx.instance("Water", WATER, {"position": (wx0 + gap // 2, y + 10),
                                      "size": (gap, 60),
                                      "poison_per_tick": round(ctx.z["trap_damage"] / 4, 1)})
    ctx.floor(pool_x0 + gap, pool_x0 + gap + stone, y + 20)
    ctx.floor(pool_x1, pool_x1 + seg, y)
    ctx.info["parkour"] += 2
    ctx.trap("poison_water", 2.0)
    return pool_x1 + seg - x, y


@chunk
def bicak_salonu(ctx, x, y):
    """Tavandan sarkan, sırayla sallanan bıçaklar (kalkan durdurmaz)."""
    blades = ctx.rng.randint(2, 4)
    w = 300 + blades * 260
    period = ctx.tempo(ctx.rng.choice([2.0, 2.2, 2.6]))
    ctx.floor(x, x + w, y)
    for i in range(blades):
        ctx.instance("Blade", PENDULUM, {"position": (x + 200 + i * 260, y - 200),
                                         "damage": ctx.z["trap_damage"], "phase": ctx.phase(period),
                                         "period": period})
        ctx.trap("pendulum", period / 2)
    return w, y


@chunk
def ezici_tunel(ctx, x, y):
    """Alçak tavanlı tünelde ezen tavanlar."""
    crushers = ctx.rng.randint(2, 4)
    w = 300 + crushers * 240
    period = ctx.tempo(ctx.rng.choice([2.6, 3.0, 3.4]))
    ctx.floor(x, x + w, y)
    ctx.solid("Ceiling", x, y - 200, w, 40)
    for i in range(crushers):
        ctx.instance("Crusher", CRUSHER, {"position": (x + 200 + i * 240, y - 160), "drop": 120,
                                          "damage": round(ctx.z["trap_damage"] * 1.5),
                                          "phase": ctx.phase(period), "period": period})
        ctx.trap("crusher", period / 2)
    return w, y


@chunk
def dusman_arenasi(ctx, x, y):
    """Geniş düz alan: yakın dövüşçü kalabalığı, arkada okçular."""
    n = ctx.count(5, 8)
    ranged = ctx.rng.randint(1, 2)
    w = 500 + (n + ranged) * 160
    ctx.floor(x, x + w, y)
    spread(ctx, mix(ctx, n, ranged), x + 120, x + w - 120, y, patrol=ctx.rng.random() < 0.5)
    return w, y


@chunk
def pusu(ctx, x, y):
    """Dar yer: üstteki platformlarda okçular, önde yakın dövüşçüler."""
    n = ctx.count(3, 5)
    w = 1000
    ctx.floor(x, x + w, y)
    ctx.platform(x + 300, y - 110, 200)
    ctx.platform(x + 620, y - 110, 200)
    ctx.platform_enemy(ctx.z["ranged"], x + 300, y - 110, 200)
    ctx.platform_enemy(ctx.z["ranged"] if n > 3 else ctx.melee(), x + 620, y - 110, 200)
    spread(ctx, mix(ctx, max(n - 2, 1)), x + 700, x + w - 40, y)
    return w, y


@chunk
def tirmanis(ctx, x, y):
    """Yüksek bir duvar: platformlarla tırmanıp öbür taraftan inmek."""
    w = 1000
    step = ctx.rng.choice([90, 100])
    wall_h = step * 3 - 20
    ctx.floor(x, x + w, y)
    ctx.platform(x + 200, y - step, 160)
    ctx.platform(x + 380, y - step * 2, 160)
    ctx.platform(x + 560, y - step * 3, 160)
    ctx.solid("ClimbWall", x + 660, y - wall_h, 50, wall_h)
    ctx.platform_enemy(ctx.melee(1), x + 380, y - step * 2, 160)
    ctx.enemy(ctx.melee(), x + 850, y, patrol=120)
    ctx.info["parkour"] += 4
    return w, y


@chunk
def okcu_kulesi(ctx, x, y):
    """Yüksekte iki okçu, altta yakın dövüşçüler: önce yukarı çık."""
    w = 1000
    ctx.floor(x, x + w, y)
    ctx.platform(x + 260, y - 140, 200)
    ctx.platform(x + 700, y - 140, 200)
    ctx.platform(x + 480, y - 70, 140)
    ctx.platform_enemy(ctx.z["ranged"], x + 260, y - 140, 200)
    ctx.platform_enemy(ctx.z["ranged"], x + 700, y - 140, 200)
    spread(ctx, mix(ctx, ctx.count(1, 2)), x + 120, x + w - 120, y)
    ctx.info["parkour"] += 2
    return w, y


@chunk
def devriye_koridoru(ctx, x, y):
    """Uzun koridor: devriye gezen düşmanlar, aralarında ateş heykelleri."""
    n = ctx.count(2, 3)
    w = 400 + n * 360
    period = ctx.tempo(2.4)
    ctx.floor(x, x + w, y)
    step = (w - 200) / (n + 1)
    for i in range(n):
        ex = round(x + 100 + step * (i + 1))
        ctx.enemy(ctx.melee(i), ex, y, patrol=min(ctx.patrol_range(), int(step * 0.4)))
        if i < n - 1:
            sx = round(ex + step / 2)
            ctx.instance("Fire", FIRE, {"position": (sx, y - 20), "direction": 1,
                                        "damage": ctx.z["trap_damage"], "phase": ctx.phase(period),
                                        "period": period})
            ctx.trap("fire", 0.9)
    return w, y


@chunk
def dikenli_kopru(ctx, x, y):
    """Dikenli uçurumun üstünde düşen platformlar; karşıda bir okçu bekliyor."""
    seg = 240
    ctx.floor(x, x + seg, y)
    cx = x + seg
    count = ctx.rng.randint(2, 3)
    for _ in range(count):
        cx += 140
        ctx.scene.node("PitSpikes", instance=kit.SPIKES, props={"position": (cx - 70, y + 300)})
        ctx.instance("Falling", FALLING, {"position": (cx + 60, y), "shake_time": ctx.tempo(0.45)})
        cx += 120
        ctx.info["parkour"] += 1
        ctx.trap("falling", 0.5)
        ctx.trap("spike_pit", 0.5)
    cx += 140
    ctx.floor(cx, cx + 480, y)
    ctx.enemy(ctx.z["ranged"], cx + 400, y)
    return cx + 480 - x, y


@chunk
def karma_salon(ctx, x, y):
    """Sallanan bıçak, ezen tavan ve iki düşman bir arada."""
    w = 1100
    ctx.floor(x, x + w, y)
    period = ctx.tempo(2.4)
    ctx.instance("Blade", PENDULUM, {"position": (x + 260, y - 200), "damage": ctx.z["trap_damage"],
                                     "phase": ctx.phase(period), "period": period})
    ctx.solid("Ceiling", x + 520, y - 200, 160, 40)
    ctx.instance("Crusher", CRUSHER, {"position": (x + 600, y - 160), "drop": 120,
                                      "damage": round(ctx.z["trap_damage"] * 1.5),
                                      "phase": ctx.phase(3.0), "period": ctx.tempo(3.0)})
    ctx.trap("pendulum", period / 2)
    ctx.trap("crusher", ctx.tempo(3.0) / 2)
    ctx.enemy(ctx.melee(), x + 420, y)
    ctx.enemy(ctx.melee(1), x + 900, y, patrol=120)
    return w, y


def boss_odasi(ctx, x, y):
    """Geniş kapalı oda ve bölgenin boss'u (kimliği eski haritadakiyle aynı)."""
    w = 1200
    ctx.floor(x, x + w, y)
    ctx.scene.label(x + 420, y - 320, "— %s —" % ctx.z["name"], 30)
    ctx.enemy(ctx.z["boss"], x + 800, y, spawn_id=ctx.z["boss_id"])
    ctx.info["boss"] = ctx.z["boss"]
    return w, y


# ---------------------------------------------------------------------------
# Parça sırası
# ---------------------------------------------------------------------------

def chunk_order(ctx, pool):
    """Havuzu tur tur karıştırarak sonsuz bir parça dizisi üretir; 6 parçalık
    pencerede aynı parça yok. Bekleyen sandıklar için gereken parça (yüksek
    sandık: platform kulesi, yer sandığı: düz yol) ilk turda erkene alınır."""
    recent = []
    first = True
    while True:
        round_ = pool[:]
        for attempt in range(200):
            ctx.rng.shuffle(round_)
            ok = all(round_[i] != round_[j] for i in range(len(round_))
                     for j in range(i + 1, min(i + WINDOW, len(round_))))
            ok = ok and all(name not in recent[-(WINDOW - 1 - i):] for i, name in
                            enumerate(round_[:WINDOW - 1]) if WINDOW - 1 - i > 0)
            if ok:
                break
        if first:
            for need in (["platform_kulesi"] if ctx.pending_chests["high"] else []) + \
                    (["duz_yol"] if ctx.pending_chests["floor"] else []):
                if need in round_[3:]:
                    round_.remove(need)
                    round_.insert(1 if need == "platform_kulesi" else 2, need)
            first = False
        for name in round_:
            recent.append(name)
            yield name


# ---------------------------------------------------------------------------
# Kısımlar
# ---------------------------------------------------------------------------

def section_scene(zone, index):
    return "res://%s/z%d_s%d.tscn" % (SECTION_DIR, zone, index)


def west_link(zone, index):
    if zone == 1 and index == 1:
        return CAMP_SCENE, "camp_east", "Kamp"
    if index == 1:
        return section_scene(zone - 1, 4), "z%d_s4_east" % (zone - 1), "%d-4" % (zone - 1)
    return section_scene(zone, index - 1), "z%d_s%d_east" % (zone, index - 1), "%d-%d" % (zone, index - 1)


def east_link(zone, index):
    if index < 4:
        return section_scene(zone, index + 1), "z%d_s%d_west" % (zone, index + 1), "%d-%d" % (zone, index + 1), 0
    if zone < 3:
        return section_scene(zone + 1, 1), "z%d_s1_west" % (zone + 1), ZONES[zone + 1]["name"], zone
    return CAMP_SCENE, "camp_east", "Kamp", zone


def build(zone, index):
    ctx = Ctx(zone, index)
    for persist_id, where in CHESTS_AT.get((zone, index), []):
        ctx.pending_chests[where].append(persist_id)
    pos = {"x": 0, "y": 0}

    def put(name, fn):
        """Bir parçayı yerleştirir ve harita için kaydını tutar (ana yol
        x aralığı; sapaksa dalın dikdörtgeni)."""
        ctx.begin_piece(name)
        ctx.branch = None
        x0, y0 = pos["x"], pos["y"]
        w, pos["y"] = fn(x0, y0)
        pos["x"] = x0 + w
        entry = dict(name=name, x0=x0, x1=x0 + w, y=y0, branch="", bx0=0, bx1=0, by0=0, by1=0)
        if ctx.branch:
            entry.update(ctx.branch)
        ctx.info["pieces"].append(entry)

    def safe_floor(x0, y0):
        ctx.floor(x0, x0 + SAFE_PX, y0)
        return SAFE_PX, y0

    w_scene, w_portal, w_label = west_link(zone, index)
    put("portal_alani", lambda x, y: portal_alani(ctx, x, y, "west", w_scene, w_portal, "‹ %s" % w_label))
    put("guvenli_zemin", safe_floor)
    ctx.scene.label(140, -300, "%s · %s" % (ctx.section_id, ctx.z["name"]))
    put("tapinak_alani", lambda x, y: tapinak_alani(ctx, x, y, SHRINE_AT[(zone, index)]))

    boss = index == 4
    target = TARGET_BOSS if boss else TARGET_MID
    if boss:
        ctx.info["boss"] = ctx.z["boss"]
    order = chunk_order(ctx, POOL_TRAPS if index == 2 else POOL_MIXED)
    placed = 0
    # Tahmini süreye göre parça sınırında yerleşenler: sapaklar (%20, %45,
    # %75), kilitli arenalar (%35, %70), ara tapınaklar (%50, %85).
    milestones = [(0.20, "detour", "up"), (0.35, "arena", 1), (0.45, "detour", "down"),
                  (0.5, "shrine", "z%d_s%d_orta" % (zone, index)), (0.70, "arena", 2),
                  (0.75, "detour", "up"), (0.85, "shrine", "z%d_s%d_son" % (zone, index))]
    detour_no = [0]
    while True:
        ctx.info["walk_px"] = pos["x"] + SAFE_PX + 260 + (1200 if boss else 0)
        if milestones and estimate_minutes(ctx.info) >= target * milestones[0][0]:
            _, kind, what = milestones.pop(0)
            if kind == "arena":
                put("kilitli_arena", lambda x, y, n=what: kilitli_arena(ctx, x, y, n))
            elif kind == "detour":
                detour_no[0] += 1
                fn = yukari_sapak if what == "up" else asagi_sapak
                put("%s_sapak" % ("yukari" if what == "up" else "asagi"),
                    lambda x, y, f=fn, n=detour_no[0]: f(ctx, x, y, n))
            else:
                put("tapinak_alani", lambda x, y, sid=what: tapinak_alani(ctx, x, y, sid))
            continue
        if estimate_minutes(ctx.info) >= target and placed >= 4 and not any(ctx.pending_chests.values()):
            break
        name = next(order)
        put(name, lambda x, y, n=name: CHUNKS[n](ctx, x, y))
        placed += 1
    if pos["y"] != 0:
        # Portal ve boss odası zemini aynı yükseklikte başlasın.
        # Havuzdaki basamaklar parçası değil, bir geçiş: ayrı adı var.
        def level_return(x0, y0):
            x1, yy = x0, y0
            while yy != 0:
                yy = min(yy + 50, 0) if yy < 0 else max(yy - 50, 0)
                ctx.floor(x1, x1 + 200, yy)
                x1 += 200
            ctx.info["parkour"] += 1
            return x1 - x0, yy
        put("seviye_donus", level_return)
    if boss:
        put("boss_odasi", lambda x, y: boss_odasi(ctx, x, y))
    put("guvenli_zemin", safe_floor)
    e_scene, e_portal, e_label, chapter = east_link(zone, index)
    put("portal_alani", lambda x, y: portal_alani(ctx, x, y, "east", e_scene, e_portal, "%s ›" % e_label, chapter))
    x, y = pos["x"], pos["y"]
    ctx.info["walk_px"] = x

    scene = ctx.scene
    scene.kill_zone(-200, x + 200, ctx.lowest + 520)
    scene.player(ctx.spawn[0], ctx.spawn[1])
    top = ctx.highest - 600
    scene.root_props["metadata/camera_limits"] = "Rect2i(%d, %d, %d, %d)" % (
        -40, top, x + 80, ctx.lowest + 460 - top)
    scene.node("SectionClock", "Node", parent=".", props={
        "script": scene.ext(kit.SECTION_CLOCK, "Script"), "section_id": ctx.section_id})
    scene.node("EnemyCuller", "Node", parent=".", props={
        "script": scene.ext("res://scripts/levels/enemy_culler.gd", "Script")})
    scene.node("ExploreTracker", "Node", parent=".", props={
        "script": scene.ext("res://scripts/levels/explore_tracker.gd", "Script"),
        "section_id": ctx.section_id})
    scene.ui()
    scene.write(os.path.join(ROOT, SECTION_DIR, "%s.tscn" % ctx.prefix))
    ctx.info["estimate_minutes"] = round(estimate_minutes(ctx.info), 2)
    return ctx.info


def write_shrine_index(infos):
    entries = {"arena_start": CAMP_SCENE}
    for info in infos:
        for shrine_id in info["shrines"]:
            entries[shrine_id] = info["scene"]
    lines = ",\n".join('&"%s": "%s"' % (k, v) for k, v in sorted(entries.items()))
    text = ('[gd_resource type="Resource" script_class="ShrineIndex" load_steps=2 format=3]\n\n'
            '[ext_resource type="Script" path="res://scripts/world/shrine_index.gd" id="1_index"]\n\n'
            '[resource]\nscript = ExtResource("1_index")\nscenes = {\n%s\n}\n' % lines)
    path = os.path.join(ROOT, "data", "world", "shrine_index.tres")
    with open(path, "w", encoding="utf-8", newline="\n") as handle:
        handle.write(text)


def main():
    global COMBO
    COMBO = sum(_tres_number("resources/attacks/attack_%d.tres" % i, "damage") for i in (1, 2, 3))
    infos = [build(zone, index) for zone in (1, 2, 3) for index in (1, 2, 3, 4)]
    write_shrine_index(infos)
    path = os.path.join(ROOT, "data", "world", "sections.json")
    with open(path, "w", encoding="utf-8", newline="\n") as handle:
        json.dump({"sections": infos}, handle, ensure_ascii=False, indent=1)
    for info in infos:
        print("%s  %5.1f dk  %3d düşman (%2d menzilli, %2d devriye)  %3d tuzak  %3d parkur  %6d px" % (
            info["id"], info["estimate_minutes"], len(info["enemies"]), info["ranged"], info["patrol"],
            len(info["traps"]), info["parkour"], info["walk_px"]))
    print("kısım:", len(infos), "sıradan düşman:", sum(len(i["enemies"]) for i in infos))


if __name__ == "__main__":
    main()
