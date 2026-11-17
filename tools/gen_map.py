"""Grimcore: arenayı (kamp + üç bölge) tek tablodan üretir.

Kamp (x -900..900) eski arenayla aynı: testler oradaki düğümlere adıyla
bakıyor. Sağına üç bölge ekleniyor; her birinde tapınak, çukurlar,
platformlar, sandık, 8 sıradan düşman ve bir boss var.
"""
import os
import sys

ROOT = sys.argv[1]
OUT = os.path.join(ROOT, "scenes", "levels", "test_arena.tscn")

ZONE_COLORS = {
    0: (0.164706, 0.180392, 0.247059),
    1: (0.20, 0.21, 0.26),
    2: (0.14, 0.24, 0.26),
    3: (0.27, 0.15, 0.12),
}
PLATFORM_COLORS = {
    1: (0.26, 0.27, 0.33),
    2: (0.19, 0.31, 0.33),
    3: (0.36, 0.21, 0.16),
}

# (bölge, x0, x1, üst y): yürünebilir zemin parçaları. Aralarındaki boşluk
# çukur: düşen oyuncu biraz can kaybedip son sağlam zemine döner.
FLOORS = [
    (1, 1080, 1900, 0), (1, 2080, 2900, -60), (1, 3060, 4700, 0),
    (2, 4880, 5700, 0), (2, 5880, 6800, -50), (2, 6980, 8600, 0),
    (3, 8780, 9600, 0), (3, 9780, 10700, -60), (3, 10880, 12400, 0),
]
# (ad, bölge, orta x, üst y, genişlik)
PLATFORMS = [
    ("Z1Platform1", 1, 1500, -130, 220),
    ("Z1Platform2", 1, 2600, -200, 200),
    ("Z2Platform1", 2, 6200, -170, 200),
    ("Z2Platform2", 2, 6450, -290, 200),
    ("Z3Platform1", 3, 10150, -180, 200),
    ("Z3Platform2", 3, 10400, -300, 200),
]
# (ad, x, y, shrine_id, dükkân)
SHRINES = [
    ("ShrineMahzen", 2200, -60, "mahzen_derinlik", []),
    ("ShrineBatikKale", 5000, 0, "batik_kale",
     ["zincir_zirh", "demir_kalkan", "bataklik_pelerini", "zehirli_hancer", "zehirli_yay",
      "kor_kilici", "ates_tasi_kolye", "kule_kalkani"]),
    ("ShrineKulTapinagi", 8900, 0, "kul_tapinagi",
     ["kor_zirhi", "ruh_feneri", "ates_bombasi", "kemikkiran", "kule_kalkani"]),
]
# (ad, x, y, persist_id, ruh, altın, eşya)
CHESTS = [
    ("Z1ChestLedge", 2650, -200, "z1/chest_ledge", 80, 0, "panzehir_muskasi"),
    ("Z2ChestFloor", 5600, 0, "z2/chest_floor", 100, 150, "delici_tilsim"),
    ("Z2ChestHigh", 6480, -290, "z2/chest_high", 120, 150, "firtina_yayi"),
    ("Z3ChestHigh", 10430, -300, "z3/chest_high", 200, 200, "ejder_disi"),
]
SPIKES = [("Z3Spikes", 10300, -60)]
# (ad, veri, x, y, spawn_id)
ENEMIES = [
    ("Z1KemikAsker1", "z1_kemik_asker", 1400, 0),
    ("Z1MagaraSicani1", "z1_magara_sicani", 1750, 0),
    ("Z1MagaraSicani2", "z1_magara_sicani", 1500, -130),
    ("Z1KemikAsker2", "z1_kemik_asker", 2550, -60),
    ("Z1MagaraSicani3", "z1_magara_sicani", 2800, -60),
    ("Z1MagaraSicani4", "z1_magara_sicani", 3300, 0),
    ("Z1KemikAsker3", "z1_kemik_asker", 3500, 0),
    ("Z1KemikAsker4", "z1_kemik_asker", 3720, 0),
    ("MahzenBekcisi", "z1_mahzen_bekcisi", 4400, 0),
    ("Z2PasliSovalye1", "z2_pasli_sovalye", 5450, 0),
    ("Z2BatikRuh1", "z2_batik_ruh", 6050, -50),
    ("Z2BatikRuh2", "z2_batik_ruh", 6200, -170),
    ("Z2PasliSovalye2", "z2_pasli_sovalye", 6450, -50),
    ("Z2BatikRuh3", "z2_batik_ruh", 6700, -50),
    ("Z2BatikRuh4", "z2_batik_ruh", 7200, 0),
    ("Z2PasliSovalye3", "z2_pasli_sovalye", 7450, 0),
    ("Z2PasliSovalye4", "z2_pasli_sovalye", 7650, 0),
    ("BogulmusKral", "z2_bogulmus_kral", 8200, 0),
    ("Z3KulMuhafizi1", "z3_kul_muhafizi", 9400, 0),
    ("Z3AlevCini1", "z3_alev_cini", 10000, -60),
    ("Z3AlevCini2", "z3_alev_cini", 10150, -180),
    ("Z3KulMuhafizi2", "z3_kul_muhafizi", 10450, -60),
    ("Z3AlevCini3", "z3_alev_cini", 10620, -60),
    ("Z3AlevCini4", "z3_alev_cini", 11100, 0),
    ("Z3KulMuhafizi3", "z3_kul_muhafizi", 11350, 0),
    ("Z3KulMuhafizi4", "z3_kul_muhafizi", 11550, 0),
    ("KulLordu", "z3_kul_lordu", 12000, 0),
]
SIGNS = [
    (1120, -300, "1. Unutulmuş Mahzen"),
    (4920, -300, "2. Batık Kale"),
    (8820, -300, "3. Kül Tapınağı"),
]
END_WALL_X = 12420
KILL_LEFT, KILL_RIGHT = -2200, 13600


def c(rgb):
    return "Color(%s, %s, %s, 1)" % rgb


def spawn_id(name, data):
    special = {"MahzenBekcisi": "arena/mahzen_bekcisi", "BogulmusKral": "arena/bogulmus_kral",
               "KulLordu": "arena/kul_lordu"}
    if name in special:
        return special[name]
    return "arena/" + "".join("_" + ch.lower() if ch.isupper() and i else ch.lower()
                              for i, ch in enumerate(name))


def main():
    enemy_data = []
    for _, data, _, _ in ENEMIES:
        if data not in enemy_data:
            enemy_data.append(data)

    ext = [
        '[ext_resource type="PackedScene" path="res://scenes/player/player.tscn" id="1_player"]',
        '[ext_resource type="PackedScene" path="res://scenes/enemies/dummy.tscn" id="2_dummy"]',
        '[ext_resource type="Script" path="res://scripts/levels/respawn_zone.gd" id="3_respawn"]',
        '[ext_resource type="PackedScene" path="res://scenes/world/shrine.tscn" id="4_shrine"]',
        '[ext_resource type="PackedScene" path="res://scenes/world/chest.tscn" id="5_chest"]',
        '[ext_resource type="PackedScene" path="res://scenes/world/spikes.tscn" id="6_spikes"]',
        '[ext_resource type="Script" path="res://scripts/ui/hud.gd" id="7_hud"]',
        '[ext_resource type="Resource" path="res://data/enemies/armored_dummy.tres" id="8_armored"]',
        '[ext_resource type="PackedScene" path="res://scenes/enemies/enemy.tscn" id="9_enemy"]',
        '[ext_resource type="Script" path="res://scripts/ui/inventory_menu.gd" id="13_inventory"]',
    ]
    for i, data in enumerate(enemy_data):
        ext.append(f'[ext_resource type="Resource" path="res://data/enemies/{data}.tres" id="e{i}_{data}"]')
    data_ref = {d: f'ExtResource("e{i}_{d}")' for i, d in enumerate(enemy_data)}

    subs = [
        '[sub_resource type="RectangleShape2D" id="RectangleShape2D_floor"]\nsize = Vector2(1800, 120)\n',
        '[sub_resource type="RectangleShape2D" id="RectangleShape2D_platform"]\nsize = Vector2(260, 24)\n',
        f'[sub_resource type="RectangleShape2D" id="RectangleShape2D_killzone"]\nsize = Vector2({KILL_RIGHT - KILL_LEFT}, 300)\n',
        '[sub_resource type="RectangleShape2D" id="RectangleShape2D_wall"]\nsize = Vector2(40, 900)\n',
    ]
    for i, (_, x0, x1, _) in enumerate(FLOORS):
        subs.append(f'[sub_resource type="RectangleShape2D" id="RectangleShape2D_seg{i}"]\nsize = Vector2({x1 - x0}, 400)\n')
    widths = sorted({w for *_, w in PLATFORMS})
    for w in widths:
        subs.append(f'[sub_resource type="RectangleShape2D" id="RectangleShape2D_plat{w}"]\nsize = Vector2({w}, 24)\n')

    nodes = []
    nodes.append('[node name="TestArena" type="Node2D"]\n')
    nodes.append('[node name="World" type="Node2D" parent="."]\n')
    # --- Kamp: eski arena, testler buna adıyla bakıyor.
    nodes.append(f'''[node name="Floor" type="StaticBody2D" parent="World"]

[node name="Visual" type="Polygon2D" parent="World/Floor"]
color = {c(ZONE_COLORS[0])}
polygon = PackedVector2Array(-900, 0, 900, 0, 900, 400, -900, 400)

[node name="CollisionShape2D" type="CollisionShape2D" parent="World/Floor"]
position = Vector2(0, 60)
shape = SubResource("RectangleShape2D_floor")
''')
    for name, x, y in (("PlatformLeft", -330, -120), ("PlatformRight", 340, -230)):
        nodes.append(f'''[node name="{name}" type="StaticBody2D" parent="World"]
position = Vector2({x}, {y})

[node name="Visual" type="Polygon2D" parent="World/{name}"]
color = Color(0.215686, 0.235294, 0.313726, 1)
polygon = PackedVector2Array(-130, 0, 130, 0, 130, 24, -130, 24)

[node name="CollisionShape2D" type="CollisionShape2D" parent="World/{name}"]
position = Vector2(0, 12)
shape = SubResource("RectangleShape2D_platform")
''')
    nodes.append(f'''[node name="KillZone" type="Area2D" parent="World"]
position = Vector2({(KILL_LEFT + KILL_RIGHT) // 2}, 700)
collision_layer = 0
collision_mask = 6
script = ExtResource("3_respawn")

[node name="CollisionShape2D" type="CollisionShape2D" parent="World/KillZone"]
shape = SubResource("RectangleShape2D_killzone")
debug_color = Color(0.886275, 0.321569, 0.329412, 0.14902)
''')
    nodes.append('''[node name="Shrine" parent="World" instance=ExtResource("4_shrine")]
position = Vector2(-120, 0)
shrine_id = &"arena_start"
shop_stock = Array[StringName]([&"vampir_yuzugu", &"ruzgar_yuzugu", &"keskinlik_tilsimi", &"gumus_pala", &"kemikkiran", &"av_yayi", &"firlatma_bicaklari", &"agir_arbalet", &"tahta_kalkan", &"deri_yelek", &"kor_yuzugu"])
''')
    nodes.append('''[node name="ChestFloor" parent="World" instance=ExtResource("5_chest")]
position = Vector2(40, 0)
persist_id = "arena/chest_floor"
souls = 60
gold = 150
item_id = &"kan_yuzugu"

[node name="ChestHigh" parent="World" instance=ExtResource("5_chest")]
position = Vector2(400, -230)
persist_id = "arena/chest_high"
souls = 200
gold = 60
item_id = &"cevik_bilezik"

[node name="Spikes" parent="World" instance=ExtResource("6_spikes")]
position = Vector2(760, 0)
''')
    # --- Bölgeler
    for i, (zone, x0, x1, top) in enumerate(FLOORS):
        name = f"Z{zone}Floor{i}"
        nodes.append(f'''[node name="{name}" type="StaticBody2D" parent="World"]
position = Vector2({x0}, {top})

[node name="Visual" type="Polygon2D" parent="World/{name}"]
color = {c(ZONE_COLORS[zone])}
polygon = PackedVector2Array(0, 0, {x1 - x0}, 0, {x1 - x0}, 400, 0, 400)

[node name="CollisionShape2D" type="CollisionShape2D" parent="World/{name}"]
position = Vector2({(x1 - x0) / 2}, 200)
shape = SubResource("RectangleShape2D_seg{i}")
''')
    for name, zone, x, y, w in PLATFORMS:
        nodes.append(f'''[node name="{name}" type="StaticBody2D" parent="World"]
position = Vector2({x}, {y})

[node name="Visual" type="Polygon2D" parent="World/{name}"]
color = {c(PLATFORM_COLORS[zone])}
polygon = PackedVector2Array({-w // 2}, 0, {w // 2}, 0, {w // 2}, 24, {-w // 2}, 24)

[node name="CollisionShape2D" type="CollisionShape2D" parent="World/{name}"]
position = Vector2(0, 12)
shape = SubResource("RectangleShape2D_plat{w}")
''')
    nodes.append(f'''[node name="EndWall" type="StaticBody2D" parent="World"]
position = Vector2({END_WALL_X}, -450)

[node name="Visual" type="Polygon2D" parent="World/EndWall"]
color = {c(ZONE_COLORS[3])}
polygon = PackedVector2Array(-20, -450, 20, -450, 20, 450, -20, 450)

[node name="CollisionShape2D" type="CollisionShape2D" parent="World/EndWall"]
shape = SubResource("RectangleShape2D_wall")
''')
    for name, x, y, sid, stock in SHRINES:
        stock_text = ", ".join(f'&"{s}"' for s in stock)
        nodes.append(f'''[node name="{name}" parent="World" instance=ExtResource("4_shrine")]
position = Vector2({x}, {y})
shrine_id = &"{sid}"
shop_stock = Array[StringName]([{stock_text}])
''')
    for name, x, y, pid, souls, gold, item in CHESTS:
        nodes.append(f'''[node name="{name}" parent="World" instance=ExtResource("5_chest")]
position = Vector2({x}, {y})
persist_id = "{pid}"
souls = {souls}
gold = {gold}
item_id = &"{item}"
equip_on_pickup = false
''')
    for name, x, y in SPIKES:
        nodes.append(f'''[node name="{name}" parent="World" instance=ExtResource("6_spikes")]
position = Vector2({x}, {y})
''')
    for i, (x, y, text) in enumerate(SIGNS):
        nodes.append(f'''[node name="Sign{i + 1}" type="Label" parent="World"]
offset_left = {x}.0
offset_top = {y}.0
offset_right = {x + 420}.0
offset_bottom = {y + 40}.0
theme_override_colors/font_color = Color(0.85, 0.8, 0.65, 0.85)
theme_override_font_sizes/font_size = 26
text = "{text}"
''')

    nodes.append('''[node name="Player" parent="." instance=ExtResource("1_player")]
position = Vector2(-120, -10)

[node name="Dummy" parent="." instance=ExtResource("2_dummy")]
position = Vector2(200, 0)

[node name="DummyOnPlatform" parent="." instance=ExtResource("2_dummy")]
modulate = Color(0.701961, 0.768627, 0.901961, 1)
position = Vector2(-330, -120)
data = ExtResource("8_armored")
''')
    for name, data, x, y in ENEMIES:
        nodes.append(f'''[node name="{name}" parent="." instance=ExtResource("9_enemy")]
position = Vector2({x}, {y})
data = {data_ref[data]}
spawn_id = "{spawn_id(name, data)}"
''')

    nodes.append('''[node name="UI" type="CanvasLayer" parent="."]

[node name="Hints" type="Label" parent="UI"]
offset_left = 20.0
offset_top = 16.0
offset_right = 560.0
offset_bottom = 190.0
theme_override_colors/font_color = Color(0.792157, 0.819608, 0.882353, 1)
theme_override_font_sizes/font_size = 15
text = "A / D  ·  ← →      hareket
SPACE / K            zıpla  (havada tekrar: çift zıplama)
SHIFT / L             dash
J / X                      saldır  (bas ya da basılı tut: 3'lü kombo)
C / U                      yan el: menzilli atış ya da kalkan (basılı tut)
Q / H                      iksir iç
E / ↑                      dinlen, sandık aç
I / Tab                   envanter  (tapınakta: dükkân ve yükseltme)"

[node name="Hud" type="Label" parent="UI"]
anchors_preset = 1
anchor_left = 1.0
anchor_right = 1.0
offset_left = -720.0
offset_top = 16.0
offset_right = -20.0
offset_bottom = 110.0
grow_horizontal = 0
theme_override_colors/font_color = Color(0.92549, 0.937255, 0.968627, 1)
theme_override_font_sizes/font_size = 14
horizontal_alignment = 2
script = ExtResource("7_hud")

[node name="InventoryMenu" type="CanvasLayer" parent="."]
script = ExtResource("13_inventory")
''')

    text = (f'[gd_scene load_steps={len(ext) + len(subs) + 1} format=3]\n\n'
            + "\n".join(ext) + "\n\n" + "\n".join(subs) + "\n" + "\n".join(nodes))
    with open(OUT, "w", encoding="utf-8", newline="\n") as handle:
        handle.write(text)
    print("düğüm:", len(nodes), "düşman:", len(ENEMIES))


main()
