"""Grimcore: bölgelerin kısımlarını bir parça kütüphanesinden üretir.

Her bölge dört kısım; her kısım ayrı bir sahne (scenes/levels/zones/).
Kısım, soldan sağa dizilen parçalardan oluşuyor; her parça bir Python
fonksiyonu ve kendi zeminini, düşmanlarını, tuzaklarını yazıyor.

Kısımlar elle tablo değil, tarifle doluyor: kısmın parça havuzundan
sırayla parça eklenir, ta ki süre tahmini hedefe ulaşana kadar (ara
kısımlar ~10 dk, boss kısmı ~7 dk). Tahmin tests/rpg_test.gd'deki
formülün aynısı; test sonucu bağımsız olarak yeniden doğruluyor.
Sabitler oyunda ölçülen sürelerle ([Kısım] satırları) ayarlanacak.

Yazılanlar:
  scenes/levels/zones/z<b>_s<k>.tscn   kısımlar
  data/world/shrine_index.tres         tapınak -> sahne
  data/world/sections.json             testlerin okuduğu özet

Çalıştırma:  python tools/gen_sections.py .
"""
import json
import os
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
PARKOUR_SECONDS = 6.0
BOSS_DODGE_FACTOR = 3.0
RUN_SPEED = 330.0
TARGET_MID = 10.0
TARGET_BOSS = 7.0
# Portalların önündeki tuzaksız, düşmansız düzlük.
SAFE_PX = 400

ZONES = {
    1: dict(name="Unutulmuş Mahzen", floor=(0.20, 0.21, 0.26), plat=(0.26, 0.27, 0.33),
            normals=["z1_kemik_asker", "z1_magara_sicani"], boss="z1_mahzen_bekcisi",
            boss_id="arena/mahzen_bekcisi", trap_damage=12, crowd=1.0, tempo=1.0),
    2: dict(name="Batık Kale", floor=(0.14, 0.24, 0.26), plat=(0.19, 0.31, 0.33),
            normals=["z2_pasli_sovalye", "z2_batik_ruh"], boss="z2_bogulmus_kral",
            boss_id="arena/bogulmus_kral", trap_damage=22, crowd=1.2, tempo=0.9),
    3: dict(name="Kül Tapınağı", floor=(0.27, 0.15, 0.12), plat=(0.36, 0.21, 0.16),
            normals=["z3_kul_muhafizi", "z3_alev_cini"], boss="z3_kul_lordu",
            boss_id="arena/kul_lordu", trap_damage=32, crowd=1.4, tempo=0.8),
}

SHOPS = {
    "batik_kale": ["zehirli_yay", "kor_kilici", "kule_kalkani", "vampir_yuzugu"],
    "kul_tapinagi": ["kemikkiran", "kule_kalkani", "keskinlik_tilsimi", "ruzgar_yuzugu"],
}

# persist_id -> (ruh, altın, eşya). Eski haritanın sandıkları, kimlikleri aynı.
CHESTS = {
    "z1/chest_ledge": (80, 0, "panzehir_muskasi"),
    "z2/chest_floor": (100, 150, "delici_tilsim"),
    "z2/chest_high": (120, 150, "firtina_yayi"),
    "z3/chest_high": (200, 200, "ejder_disi"),
}

# Kısmın başındaki tapınak ve kısımdaki sandıklar (yer: "floor" ya da "high").
SHRINE_AT = {(1, 3): "mahzen_derinlik", (2, 1): "batik_kale", (2, 3): "batik_derinlik",
             (3, 1): "kul_tapinagi", (3, 3): "kul_derinlik"}
CHESTS_AT = {(1, 1): [("z1/chest_ledge", "high")],
             (2, 2): [("z2/chest_floor", "floor"), ("z2/chest_high", "high")],
             (3, 3): [("z3/chest_high", "high")]}

# Parça havuzları. Sırayla dönülüyor; havuzda aynı ad yan yana yok, bu
# yüzden kısımda da aynı parça arka arkaya gelmiyor.
POOL_MIXED = ["platform_kulesi", "duz_yol", "ates_koridoru", "cukur_atlama", "dusman_arenasi",
              "ok_yolu", "basamaklar", "dusen_platformlar", "pusu", "bicak_salonu", "zehir_havuzu",
              "hareketli_gecit", "ezici_tunel", "dikenli_ucurum"]
# 2. kısımlar tuzak ağırlıklı.
POOL_TRAPS = ["platform_kulesi", "ates_koridoru", "dusen_platformlar", "ok_yolu", "bicak_salonu",
              "pusu", "ezici_tunel", "zehir_havuzu", "dikenli_ucurum", "hareketli_gecit",
              "duz_yol", "ates_koridoru", "bicak_salonu", "ezici_tunel"]


# ---------------------------------------------------------------------------
# Süre tahmini için veri: düşmanların can ve zırhı, bölgenin beklenen oyuncusu
# ---------------------------------------------------------------------------

def _tres_number(path, key):
    text = open(os.path.join(ROOT, path), encoding="utf-8").read()
    match = re.search(r"^%s = ([-0-9.]+)" % key, text, re.M)
    return float(match.group(1)) if match else 0.0


def _combo_damage():
    return sum(_tres_number("resources/attacks/attack_%d.tres" % i, "damage") for i in (1, 2, 3))


COMBO = None


def combos(enemy_id, damage, pen):
    path = "data/enemies/%s.tres" % enemy_id
    hp = _tres_number(path, "max_health")
    armor = _tres_number(path, "armor")
    mitigation = 100.0 / (100.0 + armor * (1.0 - pen))
    return hp / (COMBO * damage * mitigation)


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
    seconds += sum(t["wait"] for t in info["traps"])
    seconds += info["parkour"] * PARKOUR_SECONDS
    if info["boss"]:
        seconds += combos(info["boss"], damage, pen) * COMBO_SECONDS * BOSS_DODGE_FACTOR
    return seconds / 60.0


# ---------------------------------------------------------------------------
# Bağlam
# ---------------------------------------------------------------------------

class Ctx:
    """Bir kısmın üretim bağlamı: sahne, bölge, sayaçlar ve özet."""

    def __init__(self, zone, index):
        self.zone = zone
        self.index = index
        self.z = ZONES[zone]
        self.scene = kit.Scene("Z%dS%d" % (zone, index))
        self.section_id = "%d-%d" % (zone, index)
        self.prefix = "z%d_s%d" % (zone, index)
        self.piece_no = 0
        self.info = dict(id=self.section_id, zone=zone, index=index,
                         scene="res://%s/%s.tscn" % (SECTION_DIR, self.prefix),
                         chunks=[], walk_px=0, enemies=[], traps=[], parkour=0, boss="",
                         shrines=[], portals=[])
        self.lowest = 0     # en derin zemin üstü (ölüm alanı için)
        self.highest = 0    # en yüksek nokta (kamera için)
        self.spawn = (110, -2)
        self.pending_chests = {"floor": [], "high": []}

    def count(self, base):
        """Bölgenin kalabalık çarpanıyla düşman sayısı."""
        return max(1, round(base * self.z["crowd"]))

    def tempo(self, seconds):
        """Bölgenin tempo çarpanıyla tuzak süresi (ileride daha sık)."""
        return round(seconds * self.z["tempo"], 2)

    # --- ortak yerleştiriciler
    def floor(self, x0, x1, top):
        self.lowest = max(self.lowest, top)
        self.highest = min(self.highest, top)
        return self.scene.floor(x0, x1, top, self.z["floor"])

    def solid(self, name, x, y, w, h):
        self.highest = min(self.highest, y)
        return self.scene.solid(name, x, y, w, h, self.z["plat"])

    def platform(self, cx, top, w):
        self.highest = min(self.highest, top)
        return self.scene.platform("Platform", cx, top, w, self.z["plat"])

    def enemy(self, data, x, y, spawn_id=None):
        self.scene.node("Enemy", parent=".", instance=kit.ENEMY, props={
            "position": (x, y),
            "data": self.scene.ext("res://data/enemies/%s.tres" % data, "Resource"),
            "spawn_id": spawn_id or "%s/%s_%d" % (self.prefix, self._piece_name, self._enemy_no())})
        if spawn_id is None:
            self.info["enemies"].append(data)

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
        props = dict(props)
        return self.scene.node(name, instance=scene, props=props)

    def _enemy_no(self):
        self._enemies_in_piece += 1
        return self._enemies_in_piece

    def begin_piece(self, name):
        self.piece_no += 1
        self._piece_name = "%s%d" % (name, self.piece_no)
        self._enemies_in_piece = 0
        self.info["chunks"].append(name)


# ---------------------------------------------------------------------------
# Parçalar. İmza: chunk(ctx, x, y, **opts) -> (genişlik, çıkış_y)
# ---------------------------------------------------------------------------

CHUNKS = {}


def chunk(fn):
    CHUNKS[fn.__name__] = fn
    return fn


def spread(ctx, kinds, x0, x1, y):
    """Düşmanları [x0, x1] aralığına eşit aralıkla dizer."""
    if not kinds:
        return
    step = (x1 - x0) / (len(kinds) + 1)
    for i, data in enumerate(kinds):
        ctx.enemy(data, round(x0 + step * (i + 1)), y)


def pick(ctx, count, offset=0):
    """Bölgenin iki türünden sırayla count düşman."""
    normals = ctx.z["normals"]
    return [normals[(i + offset) % len(normals)] for i in range(count)]


@chunk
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
    ctx.scene.node("Portal_%s" % side.capitalize(), instance=kit.PORTAL, props={
        "position": (px, y), "portal_id": kit.sname(pid), "target_scene": target_scene,
        "target_portal": kit.sname(target_portal), "label": label,
        "requires_chapter": requires_chapter})
    ctx.info["portals"].append(dict(id=pid, target_scene=target_scene, target_portal=target_portal,
                                    requires_chapter=requires_chapter))
    if side == "west":
        # Sahne doğrudan açılırsa oyuncu portalın içinde değil, yanında doğsun:
        # varış koruması yalnızca portaldan gelince var.
        ctx.spawn = (px + 100, y - 2)
    return w, y


@chunk
def tapinak_alani(ctx, x, y, shrine_id):
    """Güvenli düz alan, tapınak ve (varsa) dükkân."""
    w = 460
    ctx.floor(x, x + w, y)
    ctx.scene.node("Shrine_%s" % shrine_id, instance=kit.SHRINE, props={
        "position": (x + w // 2, y), "shrine_id": kit.sname(shrine_id),
        "shop_stock": kit.snames(SHOPS.get(shrine_id, []))})
    ctx.info["shrines"].append(shrine_id)
    return w, y


@chunk
def duz_yol(ctx, x, y, enemies=3, offset=0):
    """Düz zemin ve aralıklı düşmanlar; bekleyen yer sandığı burada."""
    n = ctx.count(enemies)
    w = 380 + n * 220
    ctx.floor(x, x + w, y)
    spread(ctx, pick(ctx, n, offset), x + 60, x + w - 160, y)
    chest = ctx.take_chest("floor")
    if chest:
        ctx.chest(chest, x + w - 90, y)
    return w, y


@chunk
def cukur_atlama(ctx, x, y, gaps=(150, 165)):
    """Çukurlar ve aralarında kısa zeminler; her çukur bir parkur."""
    seg = 240
    cx = x
    top = y
    ctx.floor(cx, cx + seg, top)
    cx += seg
    for i, gap in enumerate(gaps):
        cx += gap
        top += (-40 if top > -120 else 40) if i % 2 == 0 else 0
        ctx.floor(cx, cx + seg, top)
        cx += seg
        ctx.info["parkour"] += 1
    return cx - x, top


@chunk
def dikenli_ucurum(ctx, x, y, gaps=(170, 180)):
    """Dibinde diken olan uçurumlar: düşen hem can kaybeder hem dikene yanar."""
    seg = 240
    cx = x
    ctx.floor(cx, cx + seg, y)
    cx += seg
    for gap in gaps:
        ctx.scene.node("PitSpikes", instance=kit.SPIKES, props={"position": (cx + gap // 2, y + 300)})
        cx += gap
        ctx.floor(cx, cx + seg, y)
        cx += seg
        ctx.info["parkour"] += 1
        ctx.trap("spike_pit", 0.5)
    return cx - x, y


@chunk
def basamaklar(ctx, x, y, steps=4):
    """Yükselen ya da alçalan basamaklar (yükseklik kısmın ortasında kalsın)."""
    seg = 200
    direction = -1 if y > -150 else 1
    top = y
    for i in range(steps):
        ctx.floor(x + i * seg, x + (i + 1) * seg, top)
        top += 50 * direction
    top -= 50 * direction
    ctx.info["parkour"] += steps // 2
    return steps * seg, top


@chunk
def platform_kulesi(ctx, x, y):
    """Üst üste platformlar (çift zıplama); tepede düşman ve bekleyen yüksek sandık."""
    w = 760
    ctx.floor(x, x + w, y)
    ctx.platform(x + 200, y - 100, 180)
    ctx.platform(x + 420, y - 200, 180)
    ctx.platform(x + 620, y - 300, 180)
    ctx.enemy(pick(ctx, 1, ctx.piece_no)[0], x + 420, y - 200)
    chest = ctx.take_chest("high")
    if chest:
        ctx.chest(chest, x + 640, y - 300)
    ctx.info["parkour"] += 3
    return w, y


@chunk
def dusen_platformlar(ctx, x, y, count=3):
    """Çukurun üstünde düşen platform dizisi: durmadan geç."""
    seg = 240
    ctx.floor(x, x + seg, y)
    cx = x + seg
    for i in range(count):
        cx += 140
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
    start = x + seg + 20 + 70
    ctx.instance("Mover", MOVING, {"position": (start, y), "travel": (300, 0),
                                   "period": ctx.tempo(4.0)})
    end = start + 300 + 70 + 20
    ctx.floor(end, end + seg, y)
    ctx.info["parkour"] += 2
    ctx.trap("moving", ctx.tempo(4.0) / 2)
    return end + seg - x, y


@chunk
def ates_koridoru(ctx, x, y, statues=3):
    """Duvarda sırayla yanan ateş heykelleri."""
    w = 300 + statues * 260
    ctx.floor(x, x + w, y)
    for i in range(statues):
        sx = x + 160 + i * 260
        # Heykelin oyuğu yalnızca görüntü: yolu kesmesin.
        ctx.scene.node("Niche", "Polygon2D", props={
            "position": (sx - 34, y - 70), "color": kit.color(ctx.z["plat"]),
            "polygon": "PackedVector2Array(0, 0, 24, 0, 24, 70, 0, 70)"})
        ctx.instance("Fire", FIRE, {"position": (sx, y - 20), "direction": 1,
                                    "damage": ctx.z["trap_damage"], "phase": round(i * 0.8, 2),
                                    "period": ctx.tempo(2.4)})
        ctx.trap("fire", 0.9)
    return w, y


@chunk
def ok_yolu(ctx, x, y, enemies=2):
    """Uçtan uca ok atılan uzun yol; arada düşmanlar. Oklar arkadan da önden de."""
    w = 1500
    ctx.floor(x, x + w, y)
    ctx.instance("Launcher", LAUNCHER, {"position": (x + 30, y - 20), "direction": 1,
                                        "damage": ctx.z["trap_damage"], "max_distance": w - 60,
                                        "period": ctx.tempo(2.0)})
    ctx.instance("Launcher", LAUNCHER, {"position": (x + w - 30, y - 28), "direction": -1,
                                        "damage": ctx.z["trap_damage"], "max_distance": w - 60,
                                        "phase": 1.0, "period": ctx.tempo(2.4)})
    ctx.trap("arrow", 0.6)
    ctx.trap("arrow", 0.6)
    spread(ctx, pick(ctx, ctx.count(enemies), 1), x + 300, x + w - 300, y)
    return w, y


@chunk
def zehir_havuzu(ctx, x, y):
    """Zehirli su dolu çukur, ortasında basamak taşı. Suya düşen yavaşlar ve zehirlenir."""
    seg = 240
    gap = 170
    stone = 200
    ctx.floor(x, x + seg, y)
    pool_x0 = x + seg
    pool_x1 = pool_x0 + gap + stone + gap
    ctx.solid("PoolBed", pool_x0, y + 70, pool_x1 - pool_x0, 330)
    ctx.instance("Water", WATER, {"position": ((pool_x0 + pool_x1) // 2, y + 10),
                                  "size": (pool_x1 - pool_x0, 60),
                                  "poison_per_tick": round(ctx.z["trap_damage"] / 4, 1)})
    ctx.floor(pool_x0 + gap, pool_x0 + gap + stone, y + 20)
    ctx.floor(pool_x1, pool_x1 + seg, y)
    ctx.info["parkour"] += 2
    ctx.trap("poison_water", 2.0)
    return pool_x1 + seg - x, y


@chunk
def bicak_salonu(ctx, x, y, blades=3):
    """Tavandan sarkan, sırayla sallanan bıçaklar."""
    w = 300 + blades * 260
    ctx.floor(x, x + w, y)
    for i in range(blades):
        bx = x + 200 + i * 260
        ctx.instance("Blade", PENDULUM, {"position": (bx, y - 200), "damage": ctx.z["trap_damage"],
                                         "phase": round(i * 0.55, 2), "period": ctx.tempo(2.2)})
        ctx.trap("pendulum", ctx.tempo(2.2) / 2)
    return w, y


@chunk
def ezici_tunel(ctx, x, y, crushers=3):
    """Alçak tavanlı tünelde ezen tavanlar."""
    w = 300 + crushers * 240
    ctx.floor(x, x + w, y)
    ctx.solid("Ceiling", x, y - 200, w, 40)
    for i in range(crushers):
        ctx.instance("Crusher", CRUSHER, {"position": (x + 200 + i * 240, y - 160), "drop": 120,
                                          "damage": round(ctx.z["trap_damage"] * 1.5),
                                          "phase": round(i * 0.9, 2), "period": ctx.tempo(3.0)})
        ctx.trap("crusher", ctx.tempo(3.0) / 2)
    return w, y


@chunk
def dusman_arenasi(ctx, x, y, enemies=6):
    """Geniş düz alan, iki tür karışık bir kalabalık."""
    n = ctx.count(enemies)
    w = 500 + n * 160
    ctx.floor(x, x + w, y)
    spread(ctx, pick(ctx, n), x + 120, x + w - 120, y)
    return w, y


@chunk
def pusu(ctx, x, y, enemies=4):
    """Dar yer: önden gelenler ve üstteki platformlardan bakanlar."""
    n = ctx.count(enemies)
    w = 1000
    ctx.floor(x, x + w, y)
    ctx.platform(x + 300, y - 110, 200)
    ctx.platform(x + 620, y - 110, 200)
    kinds = pick(ctx, n, 1)
    ctx.enemy(kinds[0], x + 300, y - 110)
    if n > 1:
        ctx.enemy(kinds[1], x + 620, y - 110)
    spread(ctx, kinds[2:], x + 700, x + w - 40, y)
    return w, y


@chunk
def boss_odasi(ctx, x, y):
    """Geniş kapalı oda ve bölgenin boss'u (kimliği eski haritadakiyle aynı)."""
    w = 1200
    ctx.floor(x, x + w, y)
    ctx.scene.label(x + 420, y - 320, "— %s —" % ctx.z["name"], 30)
    ctx.enemy(ctx.z["boss"], x + 800, y, spawn_id=ctx.z["boss_id"])
    ctx.info["boss"] = ctx.z["boss"]
    return w, y


# ---------------------------------------------------------------------------
# Kısımlar
# ---------------------------------------------------------------------------

def section_scene(zone, index):
    return "res://%s/z%d_s%d.tscn" % (SECTION_DIR, zone, index)


def west_link(zone, index):
    """Batı portalının hedefi: önceki kısım ya da kamp."""
    if zone == 1 and index == 1:
        return CAMP_SCENE, "camp_east", "Kamp"
    if index == 1:
        return section_scene(zone - 1, 4), "z%d_s4_east" % (zone - 1), "%d-4" % (zone - 1)
    return section_scene(zone, index - 1), "z%d_s%d_east" % (zone, index - 1), "%d-%d" % (zone, index - 1)


def east_link(zone, index):
    """Doğu portalının hedefi ve gereken bölüm."""
    if index < 4:
        return section_scene(zone, index + 1), "z%d_s%d_west" % (zone, index + 1), "%d-%d" % (zone, index + 1), 0
    if zone < 3:
        return section_scene(zone + 1, 1), "z%d_s1_west" % (zone + 1), ZONES[zone + 1]["name"], zone
    return CAMP_SCENE, "camp_east", "Kamp", zone


def build(zone, index):
    ctx = Ctx(zone, index)
    for persist_id, where in CHESTS_AT.get((zone, index), []):
        ctx.pending_chests[where].append(persist_id)
    x, y = 0, 0
    w_scene, w_portal, w_label = west_link(zone, index)
    ctx.begin_piece("portal_alani")
    w, y = portal_alani(ctx, x, y, "west", w_scene, w_portal, "← %s" % w_label)
    x += w
    # Portaldan çıkan oyuncu önce bir nefes alsın: tuzaksız, düşmansız düzlük.
    ctx.floor(x, x + SAFE_PX, y)
    x += SAFE_PX
    ctx.scene.label(140, -300, "%s · %s" % (ctx.section_id, ctx.z["name"]))
    if (zone, index) in SHRINE_AT:
        ctx.begin_piece("tapinak_alani")
        w, y = tapinak_alani(ctx, x, y, SHRINE_AT[(zone, index)])
        x += w

    boss = index == 4
    target = TARGET_BOSS if boss else TARGET_MID
    pool = POOL_TRAPS if index == 2 else POOL_MIXED
    start = (zone * 5 + index * 3) % len(pool)
    # Boss odasının süresi en baştan hesaba katılsın.
    if boss:
        ctx.info["boss"] = ctx.z["boss"]
    i = 0
    while True:
        ctx.info["walk_px"] = x + 260 + (1200 if boss else 0)
        if estimate_minutes(ctx.info) >= target and i >= 4 and not any(ctx.pending_chests.values()):
            break
        name = pool[(start + i) % len(pool)]
        if ctx.info["chunks"][-1] == name:
            i += 1
            continue
        ctx.begin_piece(name)
        w, y = CHUNKS[name](ctx, x, y)
        x += w
        i += 1
    if y != 0:
        # Portal ve boss odası zemini aynı yükseklikte başlasın.
        ctx.begin_piece("basamaklar")
        while y != 0:
            y = min(y + 50, 0) if y < 0 else max(y - 50, 0)
            ctx.floor(x, x + 200, y)
            x += 200
        ctx.info["parkour"] += 1
    if boss:
        ctx.begin_piece("boss_odasi")
        w, y = boss_odasi(ctx, x, y)
        x += w
    # Geri dönen oyuncu için de doğu portalının önü güvenli.
    ctx.floor(x, x + SAFE_PX, y)
    x += SAFE_PX
    e_scene, e_portal, e_label, chapter = east_link(zone, index)
    ctx.begin_piece("portal_alani")
    w, y = portal_alani(ctx, x, y, "east", e_scene, e_portal, "%s →" % e_label, chapter)
    x += w
    ctx.info["walk_px"] = x

    scene = ctx.scene
    scene.kill_zone(-200, x + 200, ctx.lowest + 520)
    scene.player(ctx.spawn[0], ctx.spawn[1])
    top = ctx.highest - 600
    scene.root_props["metadata/camera_limits"] = "Rect2i(%d, %d, %d, %d)" % (
        -40, top, x + 80, ctx.lowest + 460 - top)
    scene.node("SectionClock", "Node", parent=".", props={
        "script": scene.ext(kit.SECTION_CLOCK, "Script"), "section_id": ctx.section_id})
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
    COMBO = _combo_damage()
    infos = [build(zone, index) for zone in (1, 2, 3) for index in (1, 2, 3, 4)]
    write_shrine_index(infos)
    path = os.path.join(ROOT, "data", "world", "sections.json")
    with open(path, "w", encoding="utf-8", newline="\n") as handle:
        json.dump({"sections": infos}, handle, ensure_ascii=False, indent=1)
    for info in infos:
        print("%s  %5.1f dk  %3d düşman  %2d tuzak  %2d parkur  %6d px" % (
            info["id"], info["estimate_minutes"], len(info["enemies"]), len(info["traps"]),
            info["parkour"], info["walk_px"]))
    print("kısım:", len(infos), "sıradan düşman:", sum(len(i["enemies"]) for i in infos))


if __name__ == "__main__":
    main()
