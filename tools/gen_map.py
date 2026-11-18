"""Grimcore: kampı (scenes/levels/test_arena.tscn) üretir.

Kamp oyunun merkezi: başlangıç tapınağı ve dükkânı, kuklalar, iki sandık,
diken. Sağ uçtaki portal 1. bölgenin ilk kısmına açılıyor; bölgeler artık
ayrı sahneler (tools/gen_sections.py).

Testler kamptaki düğümlere adıyla bakıyor: Floor, PlatformLeft,
PlatformRight, KillZone, Shrine, ChestFloor, ChestHigh, Spikes, Player,
Dummy, DummyOnPlatform, UI, InventoryMenu. Bu adları değiştirme.

Çalıştırma:  python tools/gen_map.py .
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import scene_kit as kit  # noqa: E402

ROOT = sys.argv[1] if len(sys.argv) > 1 else "."
OUT = os.path.join(ROOT, "scenes", "levels", "test_arena.tscn")
CAMP_COLOR = (0.164706, 0.180392, 0.247059)
PLATFORM_COLOR = (0.215686, 0.235294, 0.313726)
CAMP_SHOP = ["vampir_yuzugu", "ruzgar_yuzugu", "keskinlik_tilsimi", "gumus_pala", "av_yayi",
             "firlatma_bicaklari", "tahta_kalkan", "deri_yelek", "kor_yuzugu"]
# Kampın zemini -900'den sağdaki portala kadar; sol uç açık (düşme testi).
FLOOR_LEFT, FLOOR_RIGHT = -900, 1300
PORTAL_X = 1210


def main():
    s = kit.Scene("TestArena")
    s.root_props["metadata/camera_limits"] = "Rect2i(-1300, -800, 2700, 1300)"
    # Kamp zemini: eski arenadakiyle aynı düğüm (konum 0, çokgen -900'den).
    s.node("Floor", "StaticBody2D")
    s.child("World/Floor", "Visual", "Polygon2D", {
        "color": kit.color(CAMP_COLOR),
        "polygon": "PackedVector2Array(%d, 0, %d, 0, %d, 400, %d, 400)" % (
            FLOOR_LEFT, FLOOR_RIGHT, FLOOR_RIGHT, FLOOR_LEFT)})
    s.child("World/Floor", "CollisionShape2D", "CollisionShape2D", {
        "position": ((FLOOR_LEFT + FLOOR_RIGHT) / 2, 60),
        "shape": s.rect(FLOOR_RIGHT - FLOOR_LEFT, 120)})
    for name, x, y in (("PlatformLeft", -330, -120), ("PlatformRight", 340, -230)):
        s.platform(name, x, y, 260, PLATFORM_COLOR)
    s.kill_zone(-2200, 2000, 700)
    s.node("Shrine", instance=kit.SHRINE, props={
        "position": (-120, 0), "shrine_id": kit.sname("arena_start"),
        "shop_stock": kit.snames(CAMP_SHOP)})
    s.node("ChestFloor", instance=kit.CHEST, props={
        "position": (-300, 0), "persist_id": "arena/chest_floor", "souls": 60, "gold": 150,
        "item_id": kit.sname("kan_yuzugu")})
    s.node("ChestHigh", instance=kit.CHEST, props={
        "position": (400, -230), "persist_id": "arena/chest_high", "souls": 200, "gold": 60,
        "item_id": kit.sname("cevik_bilezik")})
    s.node("Spikes", instance=kit.SPIKES, props={"position": (760, 0)})
    s.wall("EndWall", FLOOR_RIGHT + 20, -700, 400, CAMP_COLOR)
    s.node("PortalZ1", instance=kit.PORTAL, props={
        "position": (PORTAL_X, 0), "portal_id": kit.sname("camp_east"),
        "target_scene": "res://scenes/levels/zones/z1_s1.tscn",
        "target_portal": kit.sname("z1_s1_west"), "label": "1. Unutulmuş Mahzen ›"})
    s.label(960, -300, "Bölgeler ›")

    s.player(-120, -10)
    s.node("Dummy", parent=".", instance="res://scenes/enemies/dummy.tscn", props={"position": (200, 0)})
    s.node("DummyOnPlatform", parent=".", instance="res://scenes/enemies/dummy.tscn", props={
        "modulate": "Color(0.701961, 0.768627, 0.901961, 1)", "position": (-330, -120),
        "data": s.ext("res://data/enemies/armored_dummy.tres", "Resource")})
    s.ui()
    s.write(OUT)
    print("kamp yazıldı:", OUT)


main()
