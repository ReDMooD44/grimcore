"""Grimcore: bölge ve düşman .tres dosyalarını tek tablodan üretir."""
import os
import sys

ROOT = sys.argv[1]
ENEMY_DIR = os.path.join(ROOT, "data", "enemies")
ZONE_DIR = os.path.join(ROOT, "data", "zones")
os.makedirs(ENEMY_DIR, exist_ok=True)
os.makedirs(ZONE_DIR, exist_ok=True)

# id, ad, can, zırh, hasar, windup, active, recovery, hız, aggro, menzil,
# savrulma carpani, renk, ölçek, boss, ruh, altın,
# savrulma, hitbox ofset, hitbox boyu, öne kayma
ENEMIES = [
    # 1. bölge: Unutulmuş Mahzen
    ("z1_kemik_asker", "Kemik Asker", 200, 0, 14, 0.55, 0.12, 0.55, 85, 260, 58, 1.0,
     (0.82, 0.80, 0.70), 1.0, False, 15, 6, (240, -160), (30, -24), (46, 34), 160),
    ("z1_magara_sicani", "Mağara Sıçanı", 130, 0, 10, 0.35, 0.10, 0.40, 150, 300, 46, 1.3,
     (0.55, 0.45, 0.40), 0.7, False, 10, 4, (180, -120), (24, -14), (36, 24), 220),
    ("z1_mahzen_bekcisi", "Mahzen Bekçisi", 1500, 10, 24, 0.80, 0.16, 0.80, 70, 320, 80, 0.0,
     (0.50, 0.55, 0.65), 1.8, True, 400, 250, (320, -220), (54, -40), (80, 60), 120),
    # 2. bölge: Batık Kale
    ("z2_pasli_sovalye", "Paslı Şövalye", 300, 60, 30, 0.70, 0.14, 0.60, 70, 260, 64, 0.6,
     (0.55, 0.38, 0.30), 1.15, False, 40, 15, (280, -160), (34, -26), (52, 38), 140),
    ("z2_batik_ruh", "Batık Ruh", 240, 0, 24, 0.40, 0.10, 0.45, 140, 300, 52, 1.1,
     (0.40, 0.60, 0.65), 0.95, False, 30, 12, (220, -140), (28, -22), (42, 30), 240),
    ("z2_bogulmus_kral", "Boğulmuş Kral", 2600, 40, 45, 0.75, 0.16, 0.75, 80, 340, 90, 0.0,
     (0.30, 0.50, 0.55), 2.0, True, 1000, 500, (360, -240), (60, -44), (90, 64), 140),
    # 3. bölge: Kül Tapınağı
    ("z3_kul_muhafizi", "Kül Muhafızı", 450, 80, 42, 0.75, 0.14, 0.60, 75, 260, 66, 0.5,
     (0.35, 0.33, 0.33), 1.25, False, 90, 20, (300, -170), (36, -28), (54, 40), 140),
    ("z3_alev_cini", "Alev Cini", 400, 20, 31, 0.38, 0.10, 0.40, 160, 320, 52, 1.0,
     (0.90, 0.45, 0.20), 0.9, False, 70, 17, (240, -150), (28, -22), (42, 30), 260),
    ("z3_kul_lordu", "Kül Lordu", 2800, 50, 46, 0.70, 0.18, 0.70, 85, 360, 96, 0.0,
     (0.45, 0.20, 0.15), 2.2, True, 1500, 300, (380, -260), (64, -48), (96, 70), 160),
    # Menzilli türler (her bölgeye bir). Menzil = preferred_max; hitbox ve
    # öne kayma kullanılmıyor (mermi atıyorlar). Ödülleri bölgenin
    # sıradanlarının ortalaması (rescale_rewards).
    ("z1_kemik_okcu", "Kemik Okçu", 120, 0, 9, 0.65, 0.05, 1.0, 80, 520, 460, 1.2,
     (0.75, 0.72, 0.62), 0.9, False, 12, 5, (160, -100), (20, -20), (10, 10), 0),
    ("z2_zipkinci", "Zıpkıncı", 230, 20, 18, 0.80, 0.05, 1.3, 70, 540, 480, 0.8,
     (0.35, 0.50, 0.55), 1.0, False, 35, 13, (220, -120), (20, -20), (10, 10), 0),
    ("z3_kul_buyucusu", "Kül Büyücüsü", 330, 10, 20, 0.70, 0.05, 1.2, 75, 560, 480, 0.9,
     (0.60, 0.25, 0.30), 1.0, False, 80, 18, (200, -120), (20, -20), (10, 10), 0),
]
# Bölge sırası -> menzilli tür.
RANGED = {1: "z1_kemik_okcu", 2: "z2_zipkinci", 3: "z3_kul_buyucusu"}

# sıra, ad, giriş (hasar, delme, can), çıkış (hasar, delme, can),
# sıradan türler, boss, düşman sayısı, sandık altını, ruh hedefi, altın hedefi
ZONES = [
    (1, "Unutulmuş Mahzen", (1.25, 0.0, 100), (1.65, 0.0, 200),
     ["z1_kemik_asker", "z1_magara_sicani"], "z1_mahzen_bekcisi", 30, 200, 800, 600),
    (2, "Batık Kale", (1.65, 0.0, 200), (2.31, 0.25, 260),
     ["z2_pasli_sovalye", "z2_batik_ruh"], "z2_bogulmus_kral", 30, 300, 2000, 1200),
    (3, "Kül Tapınağı", (2.31, 0.25, 260), (2.45, 0.25, 300),
     ["z3_kul_muhafizi", "z3_alev_cini"], "z3_kul_lordu", 30, 200, 3700, 1000),
]
# Bölge sırası -> tuzak vuruş hasarı. Bölgenin sıradan düşman vuruşunun
# kabaca yarısı ile üçte ikisi arası: tuzak cezalandırır ama tek başına
# öldürmez.
TRAP_DAMAGE = {1: 12, 2: 22, 3: 32}

# Yanma / zehir saldırıları, dirençler, boss'ların ilk kesiliş eşyası ve
# ganimet listesi (her kesilişte listeden sahip olunmayan bir eşya düşer;
# bu eşyalar dükkânda satılmıyor).
# Tekrar ödülü: bölgenin sıradan düşmanlarının ortalama ruhunun 3, altınının
# 5 katı (normal düşman 5 ruh 10 altın verirse boss 15 ruh 50 altın).
EXTRAS = {
    "z1_magara_sicani": dict(poison=0.5),
    "z1_mahzen_bekcisi": dict(item="bekcinin_kalkani",
                              drops=["zincir_zirh", "ates_tasi_kolye", "demir_kalkan"]),
    "z2_batik_ruh": dict(poison=0.3, poison_resist=1.0),
    "z2_bogulmus_kral": dict(poison_resist=0.5, item="bogulmus_tac",
                             drops=["zehirli_hancer", "bataklik_pelerini", "agir_arbalet"]),
    "z3_kul_muhafizi": dict(burn_resist=0.5),
    "z3_alev_cini": dict(burn=0.35, burn_resist=1.0),
    "z3_kul_lordu": dict(burn=0.25, burn_resist=0.75, item="kul_lordunun_zirhi",
                         drops=["kor_zirhi", "ruh_feneri", "ates_bombasi"]),
    # Menzilliler: mermi hızı, tutulan mesafe, mermi rengi, merminin yanması.
    "z1_kemik_okcu": dict(ranged=True, pspeed=560, pmin=260, pmax=460, pcolor=(0.90, 0.88, 0.75)),
    "z2_zipkinci": dict(ranged=True, pspeed=380, pmin=280, pmax=480, pcolor=(0.55, 0.75, 0.80)),
    "z3_kul_buyucusu": dict(ranged=True, pspeed=420, pmin=280, pmax=480, pcolor=(1.0, 0.50, 0.15),
                            pburn=0.4, burn_resist=0.5),
}
NORMALS = {
    "z1": ["z1_kemik_asker", "z1_magara_sicani"],
    "z2": ["z2_pasli_sovalye", "z2_batik_ruh"],
    "z3": ["z3_kul_muhafizi", "z3_alev_cini"],
}


def rescale_rewards():
    """Sıradan düşman sayısı kısımlardan (data/world/sections.json) geliyor.
    Bölgenin gelir hedefi değişmiyor: düşman başına ruh ve altın, yeni
    sayıyla aynı hedefe ulaşacak kadar. İki türün birbirine oranı korunuyor;
    altın en az 1. Her bölgenin en ucuz düşmanı öncekinin en değerlisinden
    değerli kalıyor."""
    global ZONES
    path = os.path.join(ROOT, "data", "world", "sections.json")
    if not os.path.exists(path):
        return
    import json
    sections = json.load(open(path, encoding="utf-8"))["sections"]
    rows = {r[0]: list(r) for r in ENEMIES}
    new_zones = []
    # Ruh: her bölgenin en ucuz türü öncekinin en değerlisinden değerli.
    # Altın: düşman başına bir altının altına inince bu tutmuyor (bütçe
    # sabit); altında bölge ortalaması bölgeden bölgeye artıyor. Bir türün
    # altını 0 olabilir.
    previous_max_souls = 0
    previous_avg_gold = -1.0
    for zone in ZONES:
        order, normals, boss, chest = zone[0], zone[4], zone[5], zone[7]
        count = sum(len(s["enemies"]) for s in sections if s["zone"] == order)
        targets = {15: zone[8] - rows[boss][15], 16: zone[9] - rows[boss][16] - chest}
        for col, total in targets.items():
            base = [rows[n][col] for n in normals]
            per_enemy = total / count
            best = None
            limit = int(per_enemy * 3) + 4
            for a in range(0, limit):
                for b in range(0, limit):
                    if (base[0] >= base[1]) != (a >= b) and a != b:
                        continue
                    avg = (a + b) / 2
                    if col == 15 and (min(a, b) <= previous_max_souls or min(a, b) < 1):
                        continue
                    if col == 16 and avg <= previous_avg_gold:
                        continue
                    ratio_gap = abs((a / max(b, 1)) - (base[0] / max(base[1], 1)))
                    score = (abs(avg - per_enemy), ratio_gap)
                    if best is None or score < best[0]:
                        best = (score, a, b)
            values = [best[1], best[2]]
            for n, v in zip(normals, values):
                rows[n][col] = v
            if col == 15:
                previous_max_souls = max(values)
            else:
                previous_avg_gold = sum(values) / 2
            # Menzilli tür sıradanların ortalamasını veriyor.
            rows[RANGED[order]][col] = int(sum(values) / 2 + 0.5)
        new_zones.append(zone[:6] + (count,) + zone[7:])
    ZONES = new_zones
    for i, r in enumerate(ENEMIES):
        ENEMIES[i] = tuple(rows[r[0]])


rescale_rewards()


def repeat_reward(eid):
    rows = [r for r in ENEMIES if r[0] in NORMALS[eid[:2]]]
    souls = sum(r[15] for r in rows) / len(rows)
    gold = sum(r[16] for r in rows) / len(rows)
    # Yarımlar yukarı yuvarlanıyor (Python'un round'u çifte yuvarlıyor).
    return int(souls * 3 + 0.5), int(gold * 5 + 0.5)


def f(value):
    text = repr(float(value))
    return text


def write_enemy(row):
    (eid, name, hp, armor, dmg, windup, active, recovery, speed, aggro, reach, stun,
     color, scale, boss, souls, gold, kb, offset, size, lunge) = row
    extra = EXTRAS.get(eid, {})
    repeat = repeat_reward(eid) if boss else (0, 0)
    text = f"""[gd_resource type="Resource" script_class="EnemyData" load_steps=4 format=3]

[ext_resource type="Script" path="res://scripts/combat/enemy_data.gd" id="1_enemy"]
[ext_resource type="Script" path="res://scripts/combat/attack_data.gd" id="2_attack"]

[sub_resource type="Resource" id="AttackData_hit"]
script = ExtResource("2_attack")
animation = &""
damage = {dmg}
hit_stop = 0.0
knockback = Vector2({kb[0]}, {kb[1]})
lunge_speed = {f(lunge)}
gravity_scale = 1.0
hitbox_offset = Vector2({offset[0]}, {offset[1]})
hitbox_size = Vector2({size[0]}, {size[1]})
burn = {f(extra.get("burn", 0.0))}
poison = {f(extra.get("poison", 0.0))}

[resource]
script = ExtResource("1_enemy")
display_name = "{name}"
max_health = {hp}
armor = {f(armor)}
attack = SubResource("AttackData_hit")
windup = {f(windup)}
active = {f(active)}
recovery = {f(recovery)}
move_speed = {f(speed)}
aggro_range = {f(aggro)}
attack_range = {f(reach)}
knockback_scale = {f(stun)}
burn_resist = {f(extra.get("burn_resist", 0.0))}
poison_resist = {f(extra.get("poison_resist", 0.0))}
color = Color({color[0]}, {color[1]}, {color[2]}, 1)
body_scale = {f(scale)}
is_boss = {"true" if boss else "false"}
completes_chapter = {int(eid[1]) if boss else 0}
souls = {souls}
gold = {gold}
first_kill_item = &"{extra.get("item", "")}"
drops = Array[StringName]([{", ".join(f'&"{d}"' for d in extra.get("drops", []))}])
repeat_souls = {repeat[0]}
repeat_gold = {repeat[1]}
ranged = {"true" if extra.get("ranged") else "false"}
projectile_speed = {f(extra.get("pspeed", 480))}
preferred_min = {f(extra.get("pmin", 260))}
preferred_max = {f(extra.get("pmax", 480))}
projectile_color = Color({extra.get("pcolor", (0.9, 0.85, 0.7))[0]}, {extra.get("pcolor", (0.9, 0.85, 0.7))[1]}, {extra.get("pcolor", (0.9, 0.85, 0.7))[2]}, 1)
projectile_burn = {f(extra.get("pburn", 0.0))}
"""
    with open(os.path.join(ENEMY_DIR, eid + ".tres"), "w", encoding="utf-8", newline="\n") as handle:
        handle.write(text)


def write_zone(row):
    (order, name, entry, exit_, normals, boss, count, chest, souls, gold) = row
    ranged = RANGED[order]
    ids = normals + [ranged, boss]
    ext = "\n".join(
        f'[ext_resource type="Resource" path="res://data/enemies/{eid}.tres" id="{i + 2}_{eid}"]'
        for i, eid in enumerate(ids))
    enemy_refs = ", ".join(f'ExtResource("{i + 2}_{eid}")' for i, eid in enumerate(normals))
    ranged_ref = f'ExtResource("{len(normals) + 2}_{ranged}")'
    boss_ref = f'ExtResource("{len(ids) + 1}_{boss}")'
    text = f"""[gd_resource type="Resource" script_class="ZoneProfile" load_steps={len(ids) + 2} format=3]

[ext_resource type="Script" path="res://scripts/rpg/zone_profile.gd" id="1_zone"]
{ext}

[resource]
script = ExtResource("1_zone")
display_name = "{name}"
order = {order}
entry_damage = {f(entry[0])}
entry_armor_pen = {f(entry[1])}
entry_health = {entry[2]}
exit_damage = {f(exit_[0])}
exit_armor_pen = {f(exit_[1])}
exit_health = {exit_[2]}
enemies = Array[EnemyData]([{enemy_refs}])
ranged_enemies = Array[EnemyData]([{ranged_ref}])
boss = {boss_ref}
enemy_count = {count}
chest_gold = {chest}
souls_target = {souls}
gold_target = {gold}
trap_damage = {TRAP_DAMAGE[order]}
"""
    with open(os.path.join(ZONE_DIR, f"zone_{order}.tres"), "w", encoding="utf-8", newline="\n") as handle:
        handle.write(text)


for enemy in ENEMIES:
    write_enemy(enemy)
for zone in ZONES:
    write_zone(zone)
print("düşman:", len(ENEMIES), "bölge:", len(ZONES))
