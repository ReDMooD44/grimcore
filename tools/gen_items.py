"""Grimcore: bütün eşya .tres dosyalarını ve kataloğu tek tablodan üretir."""
import os
import sys

ROOT = sys.argv[1]
ITEM_DIR = os.path.join(ROOT, "data", "items")

SLOT = {"weapon": 0, "accessory": 1, "ranged": 2, "shield": 3, "armor": 4}
RARITY = {"common": 0, "rare": 1, "special": 2, "epic": 3, "legendary": 4}

# Menzilli: dict(damage, cooldown, range, speed, pierce, count, spread, color, size, kb, burn, poison)
# Kalkan: dict(block, perfect, guard, kb, color)
ITEMS = [
    # ---- Silahlar
    dict(id="demir_kilic", name="Demir Kılıç", slot="weapon", rarity="common", price=120,
         mods=[("damage", 0.25)],
         desc="Sade ama ağır. Her vuruş biraz daha derin."),
    dict(id="gumus_pala", name="Gümüş Pala", slot="weapon", rarity="rare", price=450,
         mods=[("damage", 0.3), ("attack_speed", 0.1)],
         desc="Hafif ve hızlı. Tapınakta hasar yükseldikçe zırhsız düşmanda Kemikkıran'a yetişir; Rüzgar Yüzüğü'yle saldırı hızını tavana getirir."),
    dict(id="zehirli_hancer", name="Zehirli Hançer", slot="weapon", rarity="special", price=580,
         mods=[("attack_speed", 0.15), ("poison_on_hit", 0.3)],
         desc="Hasarı düşük, ama her vuruş vurduğunun %30'u kadar zehir bırakır (5 sn). Zehir zırhı yok sayar. Batık Ruh zehre bağışık."),
    dict(id="kor_kilici", name="Kor Kılıcı", slot="weapon", rarity="special", price=620,
         mods=[("damage", 0.2), ("burn_on_hit", 0.25)],
         desc="Vurduğu yeri tutuşturur: vuruşun %25'i kadar ek hasar 2 saniyede yanarak gelir. Kül Tapınağı'nın yaratıkları ateşe dayanıklı."),
    dict(id="kemikkiran", name="Kemikkıran", slot="weapon", rarity="epic", price=950,
         mods=[("damage", 0.75), ("armor_pen", 0.25), ("attack_speed", -0.1)],
         desc="Ağır ve yavaş, ama zırhı ezip geçer. Zırhlı düşmanlarda en güçlü kılıç."),
    dict(id="ejder_disi", name="Ejder Dişi", slot="weapon", rarity="legendary", price=1800,
         mods=[("damage", 0.5), ("crit_chance", 0.08), ("burn_on_hit", 0.3)],
         desc="Kül Tapınağı'nın derinliklerinde, yüksek bir sandıkta. Sert vurur, sık kritik atar, ve dokunduğunu yakar."),

    # ---- Zırhlar
    dict(id="deri_yelek", name="Deri Yelek", slot="armor", rarity="common", price=180,
         mods=[("armor", 15.0)],
         desc="Gelen vuruşu biraz yumuşatır: 15 zırh, hasarın ~%13'ünü keser."),
    dict(id="zincir_zirh", name="Zincir Zırh", slot="armor", rarity="rare", price=420,
         mods=[("armor", 30.0), ("max_health", 20.0)],
         desc="30 zırh, hasarın ~%23'ünü keser. Batık Kale'nin şövalyelerine karşı."),
    dict(id="bataklik_pelerini", name="Bataklık Pelerini", slot="armor", rarity="special", price=520,
         mods=[("armor", 15.0), ("poison_resist", 0.4)],
         desc="Hafif, ama zehrin %40'ını süzer. Mağara Sıçanı ve Batık Ruh'a karşı."),
    dict(id="kor_zirhi", name="Kor Zırhı", slot="armor", rarity="epic", price=900,
         mods=[("armor", 40.0), ("max_health", 30.0), ("burn_resist", 0.4)],
         desc="Kül Tapınağı için dövülmüş: ağır zırh ve yanmanın %40'ına direnç."),
    dict(id="kul_lordunun_zirhi", name="Kül Lordu'nun Zırhı", slot="armor", rarity="legendary", price=1600,
         mods=[("armor", 60.0), ("max_health", 60.0), ("burn_resist", 0.5), ("poison_resist", 0.3)],
         desc="Kül Lordu'nu ilk kez yenince düşer. Oyunun en sağlam zırhı."),

    # ---- Aksesuarlar
    dict(id="kan_yuzugu", name="Kan Yüzüğü", slot="accessory", rarity="common", price=150,
         mods=[("lifesteal", 0.06)],
         desc="Verdiğin hasarın bir kısmı sana can olarak döner."),
    dict(id="delici_tilsim", name="Delici Tılsım", slot="accessory", rarity="common", price=180,
         mods=[("armor_pen", 0.3)],
         desc="Zırhın %30'unu yok sayar. Zırhsız düşmanda işe yaramaz; iki tanesi zırh delmeyi tavana (%60) getirir."),
    dict(id="cevik_bilezik", name="Çevik Bilezik", slot="accessory", rarity="common", price=200,
         mods=[("attack_speed", 0.25)],
         desc="Bütün vuruşu hızlandırır, kombo penceresi dahil. İki tanesi saldırı hızını tavana getirir."),
    dict(id="panzehir_muskasi", name="Panzehir Muskası", slot="accessory", rarity="common", price=150,
         mods=[("poison_resist", 0.35)],
         desc="Zehrin %35'ini süzer. İki tanesi %70."),
    dict(id="vampir_yuzugu", name="Vampir Yüzüğü", slot="accessory", rarity="rare", price=340,
         mods=[("lifesteal", 0.08)],
         desc="Kan Yüzüğü'nün açgözlü kardeşi: can çalma +%8. İki tanesi %16."),
    dict(id="ruzgar_yuzugu", name="Rüzgar Yüzüğü", slot="accessory", rarity="rare", price=420,
         mods=[("attack_speed", 0.2)],
         desc="Saldırı hızı +%20. Kombo penceresi de aynı oranda daralır."),
    dict(id="kor_yuzugu", name="Kor Yüzüğü", slot="accessory", rarity="rare", price=360,
         mods=[("burn_on_hit", 0.15)],
         desc="Her vuruş, vuruşun %15'i kadar yanma bırakır. Kor Kılıcı'yla toplanır."),
    dict(id="ates_tasi_kolye", name="Ateş Taşı Kolye", slot="accessory", rarity="rare", price=300,
         mods=[("burn_resist", 0.35), ("armor", 10.0)],
         desc="Yanmanın %35'ini söndürür, biraz da zırh verir."),
    dict(id="keskinlik_tilsimi", name="Keskinlik Tılsımı", slot="accessory", rarity="special", price=400,
         mods=[("crit_chance", 0.12), ("crit_multiplier", 0.5)],
         desc="Kritik şansı +%12, kritik çarpanı +0.5. Tapınakta kritik yükseldikçe değeri artar."),
    dict(id="ruh_feneri", name="Ruh Feneri", slot="accessory", rarity="epic", price=800,
         mods=[("soul_gain", 0.25), ("max_health", 20.0)],
         desc="Düşmanlardan %25 fazla ruh toplar. Gücü hemen değil, tapınakta hissedilir."),
    dict(id="bogulmus_tac", name="Boğulmuş Taç", slot="accessory", rarity="legendary", price=1500,
         mods=[("max_health", 40.0), ("lifesteal", 0.06), ("poison_resist", 0.35)],
         desc="Boğulmuş Kral'ı ilk kez yenince düşer."),

    # ---- Yan el: menzilli
    dict(id="av_yayi", name="Av Yayı", slot="ranged", rarity="common", price=300, mods=[],
         ranged=dict(damage=14, cooldown=0.55, range=560.0, speed=900.0, pierce=0, count=1, spread=0.0,
                     color=(0.85, 0.72, 0.45), size=(18, 4), kb=(120, -40)),
         desc="Sade bir yay. Uzaktan güvenli bir dürtme: yaklaşan düşmanı karşılamadan önce biraz eritir."),
    dict(id="firlatma_bicaklari", name="Fırlatma Bıçakları", slot="ranged", rarity="rare", price=420, mods=[],
         ranged=dict(damage=8, cooldown=0.7, range=300.0, speed=760.0, pierce=0, count=3, spread=16.0,
                     color=(0.88, 0.9, 0.95), size=(12, 4), kb=(80, -30)),
         desc="Üç bıçak yelpaze gibi açılır. Kısa menzil; yakına gelen düşmana üçü birden saplanır."),
    dict(id="zehirli_yay", name="Zehirli Yay", slot="ranged", rarity="special", price=480, mods=[],
         ranged=dict(damage=11, cooldown=0.55, range=540.0, speed=880.0, pierce=0, count=1, spread=0.0,
                     color=(0.55, 0.85, 0.35), size=(18, 4), kb=(100, -30), poison=0.4),
         desc="Oklar zehirli: her isabet, vuruşun %40'ı kadar zehir bırakır."),
    dict(id="agir_arbalet", name="Ağır Arbalet", slot="ranged", rarity="special", price=620,
         mods=[("armor_pen", 0.15)],
         ranged=dict(damage=32, cooldown=1.1, range=720.0, speed=1400.0, pierce=1, count=1, spread=0.0,
                     color=(0.7, 0.72, 0.78), size=(22, 5), kb=(260, -80)),
         desc="Yavaş doldurulur ama sert vurur; cıvata ilk düşmanı delip arkadakine de gider. Kuşanılıyken zırh delme +%15."),
    dict(id="ates_bombasi", name="Ateş Bombası", slot="ranged", rarity="epic", price=750, mods=[],
         ranged=dict(damage=24, cooldown=1.0, range=380.0, speed=620.0, pierce=0, count=1, spread=0.0,
                     color=(1.0, 0.5, 0.15), size=(14, 14), kb=(160, -120), burn=0.5),
         desc="Yavaş uçar, kısa menzilli, ama değdiği yeri tutuşturur: vuruşun %50'si kadar yanma."),
    dict(id="firtina_yayi", name="Fırtına Yayı", slot="ranged", rarity="legendary", price=1500,
         mods=[("crit_chance", 0.06), ("lifesteal", 0.04)],
         ranged=dict(damage=7, cooldown=0.6, range=600.0, speed=1100.0, pierce=1, count=3, spread=8.0,
                     color=(0.6, 0.85, 1.0), size=(18, 3), kb=(90, -30)),
         desc="Batık Kale'de, yüksek bir sandıkta. Üç delen ok birden."),

    # ---- Yan el: kalkan
    dict(id="tahta_kalkan", name="Tahta Kalkan", slot="shield", rarity="common", price=160, mods=[],
         shield=dict(block=0.5, perfect=0.10, guard=0.4, kb=0.5, color=(0.55, 0.4, 0.25)),
         desc="C / U basılı tutunca kalkar. Önden gelen vuruşun yarısını, ilk 0.10 sn'de tamamını keser."),
    dict(id="demir_kalkan", name="Demir Kalkan", slot="shield", rarity="rare", price=380,
         mods=[("armor", 10.0)],
         shield=dict(block=0.7, perfect=0.12, guard=0.35, kb=0.35, color=(0.6, 0.62, 0.68)),
         desc="Önden gelen vuruşun %70'i. Takılıyken de 10 zırh verir."),
    dict(id="kule_kalkani", name="Kule Kalkanı", slot="shield", rarity="special", price=640,
         mods=[("armor", 20.0)],
         shield=dict(block=0.9, perfect=0.10, guard=0.2, kb=0.2, color=(0.42, 0.45, 0.5)),
         desc="Neredeyse her şeyi durdurur, ama arkasında ancak sürünürsün."),
    dict(id="bekcinin_kalkani", name="Bekçinin Kalkanı", slot="shield", rarity="epic", price=1000,
         mods=[("armor", 15.0), ("max_health", 20.0)],
         shield=dict(block=0.8, perfect=0.2, guard=0.4, kb=0.3, color=(0.5, 0.58, 0.72)),
         desc="Mahzen Bekçisi'ni ilk kez yenince düşer. Tam zamanında blok penceresi iki kat uzun."),
]


def f(value):
    return repr(float(value))


def write_item(item):
    subs = []
    ext = ['[ext_resource type="Script" path="res://scripts/rpg/item_data.gd" id="1_item"]',
           '[ext_resource type="Script" path="res://scripts/rpg/stat_modifier.gd" id="2_mod"]']
    mod_refs = []
    for i, (stat, value) in enumerate(item["mods"]):
        sid = f"StatModifier_{i}_{stat}"
        subs.append(f'[sub_resource type="Resource" id="{sid}"]\nscript = ExtResource("2_mod")\n'
                    f'stat = "{stat}"\nvalue = {f(value)}\n')
        mod_refs.append(f'SubResource("{sid}")')
    extra = ""
    if "ranged" in item:
        r = item["ranged"]
        ext.append('[ext_resource type="Script" path="res://scripts/rpg/ranged_data.gd" id="3_ranged"]')
        ext.append('[ext_resource type="Script" path="res://scripts/combat/attack_data.gd" id="4_attack"]')
        subs.append(f'''[sub_resource type="Resource" id="AttackData_shot"]
script = ExtResource("4_attack")
animation = &""
damage = {r["damage"]}
hit_stop = 0.0
knockback = Vector2({r["kb"][0]}, {r["kb"][1]})
burn = {f(r.get("burn", 0.0))}
poison = {f(r.get("poison", 0.0))}
lunge_speed = 0.0
gravity_scale = 1.0
hitbox_offset = Vector2(0, 0)
hitbox_size = Vector2({r["size"][0]}, {r["size"][1]})
''')
        subs.append(f'''[sub_resource type="Resource" id="RangedData_shot"]
script = ExtResource("3_ranged")
attack = SubResource("AttackData_shot")
projectile_speed = {f(r["speed"])}
cooldown = {f(r["cooldown"])}
max_range = {f(r["range"])}
pierce = {r["pierce"]}
count = {r["count"]}
spread_degrees = {f(r["spread"])}
color = Color({r["color"][0]}, {r["color"][1]}, {r["color"][2]}, 1)
size = Vector2({r["size"][0]}, {r["size"][1]})
''')
        extra = 'ranged = SubResource("RangedData_shot")\n'
    if "shield" in item:
        s = item["shield"]
        ext.append('[ext_resource type="Script" path="res://scripts/rpg/shield_data.gd" id="5_shield"]')
        subs.append(f'''[sub_resource type="Resource" id="ShieldData_guard"]
script = ExtResource("5_shield")
block_reduction = {f(s["block"])}
perfect_window = {f(s["perfect"])}
guard_speed = {f(s["guard"])}
knockback_scale = {f(s["kb"])}
color = Color({s["color"][0]}, {s["color"][1]}, {s["color"][2]}, 1)
''')
        extra = 'shield = SubResource("ShieldData_guard")\n'
    desc = item["desc"].replace('"', '\\"')
    text = (f'[gd_resource type="Resource" script_class="ItemData" load_steps={len(ext) + len(subs) + 1} format=3]\n\n'
            + "\n".join(ext) + "\n\n" + "\n".join(subs) + ("\n" if subs else "")
            + f'''[resource]
script = ExtResource("1_item")
id = &"{item["id"]}"
display_name = "{item["name"]}"
slot = {SLOT[item["slot"]]}
rarity = {RARITY[item["rarity"]]}
price = {item["price"]}
modifiers = Array[StatModifier]([{", ".join(mod_refs)}])
{extra}description = "{desc}"
''')
    with open(os.path.join(ITEM_DIR, item["id"] + ".tres"), "w", encoding="utf-8", newline="\n") as handle:
        handle.write(text)


def write_catalog():
    ext = "\n".join(f'[ext_resource type="Resource" path="res://data/items/{it["id"]}.tres" id="{i + 2}_{it["id"]}"]'
                    for i, it in enumerate(ITEMS))
    refs = ", ".join(f'ExtResource("{i + 2}_{it["id"]}")' for i, it in enumerate(ITEMS))
    text = f'''[gd_resource type="Resource" script_class="ItemCatalog" load_steps={len(ITEMS) + 2} format=3]

[ext_resource type="Script" path="res://scripts/rpg/item_catalog.gd" id="1_catalog"]
{ext}

[resource]
script = ExtResource("1_catalog")
items = Array[ItemData]([{refs}])
'''
    with open(os.path.join(ITEM_DIR, "item_catalog.tres"), "w", encoding="utf-8", newline="\n") as handle:
        handle.write(text)


for it in ITEMS:
    write_item(it)
write_catalog()
print(len(ITEMS), "eşya")
