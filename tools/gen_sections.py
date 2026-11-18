"""Grimcore: bölgelerin kısımlarını bir parça kütüphanesinden üretir.

Her bölge dört kısım; her kısım ayrı bir sahne (scenes/levels/zones/).
Kısım, soldan sağa dizilen parçalardan oluşuyor; her parça bir Python
fonksiyonu ve kendi zeminini, düşmanlarını, tuzaklarını yazıyor. Kısım
tabloları (SECTIONS) hangi parçanın hangi ayarla geleceğini söylüyor.

Yazılanlar:
  scenes/levels/zones/z<b>_s<k>.tscn   kısımlar
  data/world/shrine_index.tres         tapınak -> sahne
  data/world/sections.json             testlerin okuduğu özet (süre tahmini)

Çalıştırma:  python tools/gen_sections.py .
"""
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import scene_kit as kit  # noqa: E402

ROOT = sys.argv[1] if len(sys.argv) > 1 else "."
CAMP_SCENE = "res://scenes/levels/test_arena.tscn"
SECTION_DIR = "scenes/levels/zones"

ZONES = {
    1: dict(name="Unutulmuş Mahzen", floor=(0.20, 0.21, 0.26), plat=(0.26, 0.27, 0.33),
            normals=["z1_kemik_asker", "z1_magara_sicani"], boss="z1_mahzen_bekcisi",
            boss_id="arena/mahzen_bekcisi", trap_damage=12),
    2: dict(name="Batık Kale", floor=(0.14, 0.24, 0.26), plat=(0.19, 0.31, 0.33),
            normals=["z2_pasli_sovalye", "z2_batik_ruh"], boss="z2_bogulmus_kral",
            boss_id="arena/bogulmus_kral", trap_damage=22),
    3: dict(name="Kül Tapınağı", floor=(0.27, 0.15, 0.12), plat=(0.36, 0.21, 0.16),
            normals=["z3_kul_muhafizi", "z3_alev_cini"], boss="z3_kul_lordu",
            boss_id="arena/kul_lordu", trap_damage=32),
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


# ---------------------------------------------------------------------------
# Bağlam ve parça sonucu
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

    # --- ortak yerleştiriciler
    def floor(self, x0, x1, top):
        self.lowest = max(self.lowest, top)
        self.highest = min(self.highest, top)
        return self.scene.floor(x0, x1, top, self.z["floor"])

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

    def trap(self, kind, wait):
        self.info["traps"].append(dict(kind=kind, wait=round(wait, 2)))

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
        ctx.scene.wall("WallWest", x, y - 700, y + 400, ctx.z["floor"])
        px = x + 110
    else:
        ctx.scene.wall("WallEast", x + w, y - 700, y + 400, ctx.z["floor"])
        px = x + w - 110
    ctx.scene.node("Portal_%s" % side.capitalize(), instance=kit.PORTAL, props={
        "position": (px, y), "portal_id": kit.sname(pid), "target_scene": target_scene,
        "target_portal": kit.sname(target_portal), "label": label,
        "requires_chapter": requires_chapter})
    ctx.info["portals"].append(dict(id=pid, target_scene=target_scene, target_portal=target_portal,
                                    requires_chapter=requires_chapter))
    if side == "west":
        ctx.spawn = (px, y - 2)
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
def duz_yol(ctx, x, y, enemies=3, length=None, chest=None, offset=0):
    """Düz zemin ve aralıklı düşmanlar; isteğe bağlı yerde bir sandık."""
    w = length or 380 + enemies * 220
    ctx.floor(x, x + w, y)
    spread(ctx, pick(ctx, enemies, offset), x + 60, x + w - 60, y)
    if chest:
        ctx.chest(chest, x + w - 90, y)
    return w, y


@chunk
def cukur_atlama(ctx, x, y, gaps=(150, 165), steps=(0, -40), spikes=False):
    """Çukurlar ve aralarında kısa zeminler; her çukur bir parkur."""
    seg = 240
    cx = x
    top = y
    ctx.floor(cx, cx + seg, top)
    cx += seg
    for gap, step in zip(gaps, steps):
        cx += gap
        top += step
        ctx.floor(cx, cx + seg, top)
        if spikes:
            ctx.scene.node("PitSpikes", instance=kit.SPIKES, props={"position": (cx - gap // 2, top + 360)})
        cx += seg
        ctx.info["parkour"] += 1
    return cx - x, top


@chunk
def boss_odasi(ctx, x, y):
    """Geniş kapalı oda ve bölgenin boss'u (kimliği eski haritadakiyle aynı)."""
    w = 1100
    ctx.floor(x, x + w, y)
    ctx.scene.label(x + 380, y - 320, "— %s —" % ctx.z["name"], 30)
    ctx.enemy(ctx.z["boss"], x + 760, y, spawn_id=ctx.z["boss_id"])
    ctx.info["boss"] = ctx.z["boss"]
    return w, y


# ---------------------------------------------------------------------------
# Kısım tabloları: (parça adı, ayarlar)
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


SECTIONS = {
    (1, 1): [("duz_yol", dict(enemies=2)), ("cukur_atlama", {}),
             ("duz_yol", dict(enemies=2, chest="z1/chest_ledge", offset=1))],
    (1, 2): [("duz_yol", dict(enemies=3)), ("cukur_atlama", dict(steps=(-40, 40))),
             ("duz_yol", dict(enemies=2, offset=1))],
    (1, 3): [("tapinak_alani", dict(shrine_id="mahzen_derinlik")), ("duz_yol", dict(enemies=3)),
             ("cukur_atlama", {})],
    (1, 4): [("duz_yol", dict(enemies=2)), ("boss_odasi", {})],
    (2, 1): [("tapinak_alani", dict(shrine_id="batik_kale")), ("duz_yol", dict(enemies=3)),
             ("cukur_atlama", {})],
    (2, 2): [("duz_yol", dict(enemies=2, chest="z2/chest_floor")), ("cukur_atlama", {}),
             ("duz_yol", dict(enemies=2, chest="z2/chest_high", offset=1))],
    (2, 3): [("tapinak_alani", dict(shrine_id="batik_derinlik")), ("duz_yol", dict(enemies=3)),
             ("cukur_atlama", dict(gaps=(160, 170), steps=(-40, 40)))],
    (2, 4): [("duz_yol", dict(enemies=2)), ("boss_odasi", {})],
    (3, 1): [("tapinak_alani", dict(shrine_id="kul_tapinagi")), ("duz_yol", dict(enemies=3)),
             ("cukur_atlama", {})],
    (3, 2): [("duz_yol", dict(enemies=3)), ("cukur_atlama", dict(spikes=True)),
             ("duz_yol", dict(enemies=2, offset=1))],
    (3, 3): [("tapinak_alani", dict(shrine_id="kul_derinlik")),
             ("duz_yol", dict(enemies=3, chest="z3/chest_high")), ("cukur_atlama", {})],
    (3, 4): [("duz_yol", dict(enemies=2)), ("boss_odasi", {})],
}


# ---------------------------------------------------------------------------
# Üretim
# ---------------------------------------------------------------------------

def build(zone, index, table):
    ctx = Ctx(zone, index)
    ctx.spawn = (110, -2)
    x, y = 0, 0
    w_scene, w_portal, w_label = west_link(zone, index)
    ctx.begin_piece("portal_alani")
    w, y = portal_alani(ctx, x, y, "west", w_scene, w_portal, "← %s" % w_label)
    x += w
    ctx.scene.label(140, -300, "%s · %s" % (ctx.section_id, ctx.z["name"]))
    for name, opts in table:
        ctx.begin_piece(name)
        w, y = CHUNKS[name](ctx, x, y, **opts)
        x += w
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
    infos = [build(zone, index, SECTIONS[(zone, index)]) for zone in (1, 2, 3) for index in (1, 2, 3, 4)]
    write_shrine_index(infos)
    path = os.path.join(ROOT, "data", "world", "sections.json")
    with open(path, "w", encoding="utf-8", newline="\n") as handle:
        json.dump({"sections": infos}, handle, ensure_ascii=False, indent=1)
    print("kısım:", len(infos), "düşman:", sum(len(i["enemies"]) for i in infos))


if __name__ == "__main__":
    main()
