"""Grimcore: .tscn yazımının ortak parçaları.

gen_map.py (kamp) ve gen_sections.py (kısımlar) bunu kullanıyor. Sahne
metnini elle birleştirmek yerine: kaynakları tekrarsız kaydet, düğümleri
sırayla ekle, sonunda yaz.
"""
import os

PLAYER = "res://scenes/player/player.tscn"
ENEMY = "res://scenes/enemies/enemy.tscn"
SHRINE = "res://scenes/world/shrine.tscn"
CHEST = "res://scenes/world/chest.tscn"
SPIKES = "res://scenes/world/spikes.tscn"
PORTAL = "res://scenes/world/portal.tscn"
HUD = "res://scripts/ui/hud.gd"
INVENTORY = "res://scripts/ui/inventory_menu.gd"
PAUSE = "res://scripts/ui/pause_menu.gd"
RESPAWN = "res://scripts/levels/respawn_zone.gd"
SECTION_CLOCK = "res://scripts/levels/section_clock.gd"

HINTS = """A / D  ·  ← →      hareket
SPACE / K            zıpla  (havada tekrar: çift zıplama)
SHIFT / L             dash
J / X                      saldır  (bas ya da basılı tut: 3'lü kombo)
C / U                      yan el: menzilli atış ya da kalkan (basılı tut)
Q / H                      iksir iç
E / ↑                      dinlen, sandık aç
I / Tab                   envanter  (tapınakta: dükkân ve yükseltme)"""


def color(rgb, alpha=1):
    return "Color(%s, %s, %s, %s)" % (rgb[0], rgb[1], rgb[2], alpha)


def value(v):
    """Python değerini .tscn yazımına çevirir."""
    if isinstance(v, bool):
        return "true" if v else "false"
    if isinstance(v, (int, float)):
        return repr(float(v)) if isinstance(v, float) else str(v)
    if isinstance(v, str):
        # Godot yazımı olan değerler olduğu gibi; gerisi tırnaklı metin.
        if v.startswith(("&\"", "Vector2(", "Color(", "ExtResource(", "Array[", "SubResource(",
                         "Rect2i(", "PackedVector2Array(")):
            return v
        return '"%s"' % v
    if isinstance(v, tuple) and len(v) == 2:
        return "Vector2(%s, %s)" % (v[0], v[1])
    raise TypeError(v)


def sname(text):
    return '&"%s"' % text


def snames(items):
    return "Array[StringName]([%s])" % ", ".join(sname(i) for i in items)


class Scene:
    def __init__(self, root_name, root_type="Node2D"):
        self.root_name = root_name
        self.root_type = root_type
        self.root_props = {}
        self._ext = {}      # yol -> id
        self._ext_lines = []
        self._sub = {}      # anahtar -> id
        self._sub_lines = []
        self.nodes = []
        self._names = set()

    # --- kaynaklar
    def ext(self, path, kind="PackedScene"):
        if path not in self._ext:
            rid = "%d_%s" % (len(self._ext) + 1, os.path.splitext(os.path.basename(path))[0])
            self._ext[path] = rid
            self._ext_lines.append('[ext_resource type="%s" path="%s" id="%s"]' % (kind, path, rid))
        return 'ExtResource("%s")' % self._ext[path]

    def rect(self, w, h):
        key = ("rect", w, h)
        if key not in self._sub:
            rid = "RectangleShape2D_%d" % (len(self._sub) + 1)
            self._sub[key] = rid
            self._sub_lines.append('[sub_resource type="RectangleShape2D" id="%s"]\nsize = Vector2(%s, %s)\n'
                                   % (rid, w, h))
        return 'SubResource("%s")' % self._sub[key]

    # --- düğümler
    def unique(self, name):
        base, n = name, 2
        while name in self._names:
            name = "%s%d" % (base, n)
            n += 1
        self._names.add(name)
        return name

    def node(self, name, kind=None, parent="World", instance=None, props=None):
        name = self.unique(name)
        head = '[node name="%s"' % name
        if kind:
            head += ' type="%s"' % kind
        head += ' parent="%s"' % parent
        if instance:
            head += " instance=%s" % self.ext(instance)
        head += "]"
        lines = [head]
        for key, val in (props or {}).items():
            lines.append("%s = %s" % (key, value(val)))
        self.nodes.append("\n".join(lines) + "\n")
        return name

    def child(self, parent_path, name, kind, props):
        lines = ['[node name="%s" type="%s" parent="%s"]' % (name, kind, parent_path)]
        for key, val in props.items():
            lines.append("%s = %s" % (key, value(val)))
        self.nodes.append("\n".join(lines) + "\n")

    def solid(self, name, x, y, w, h, rgb, polygon=None):
        """Sol üst köşesi (x, y) olan dikdörtgen katı gövde."""
        name = self.node(name, "StaticBody2D", props={"position": (x, y)})
        poly = polygon or "PackedVector2Array(0, 0, %s, 0, %s, %s, 0, %s)" % (w, w, h, h)
        self.child("World/" + name, "Visual", "Polygon2D", {"color": color(rgb), "polygon": poly})
        self.child("World/" + name, "CollisionShape2D", "CollisionShape2D",
                   {"position": (w / 2, h / 2), "shape": self.rect(w, h)})
        return name

    def floor(self, x0, x1, top, rgb, depth=400, name="Floor"):
        """Ana yol zemini. Testler 'Floor' önekiyle buluyor."""
        return self.solid(name, x0, top, x1 - x0, depth, rgb)

    def platform(self, name, cx, top, w, rgb):
        name = self.node(name, "StaticBody2D", props={"position": (cx, top)})
        self.child("World/" + name, "Visual", "Polygon2D", {
            "color": color(rgb),
            "polygon": "PackedVector2Array(%s, 0, %s, 0, %s, 24, %s, 24)" % (-w // 2, w // 2, w // 2, -w // 2)})
        self.child("World/" + name, "CollisionShape2D", "CollisionShape2D",
                   {"position": (0, 12), "shape": self.rect(w, 24)})
        return name

    def wall(self, name, x, top, bottom, rgb):
        return self.solid(name, x - 20, top, 40, bottom - top, rgb)

    def kill_zone(self, x0, x1, y):
        name = self.node("KillZone", "Area2D", props={
            "position": ((x0 + x1) // 2, y), "collision_layer": 0, "collision_mask": 6,
            "script": self.ext(RESPAWN, "Script")})
        self.child("World/" + name, "CollisionShape2D", "CollisionShape2D",
                   {"shape": self.rect(x1 - x0, 300)})

    def label(self, x, y, text, size=26):
        name = self.node("Sign", "Label", props={
            "offset_left": float(x), "offset_top": float(y), "offset_right": float(x + 480),
            "offset_bottom": float(y + 40),
            "theme_override_colors/font_color": "Color(0.85, 0.8, 0.65, 0.85)",
            "theme_override_font_sizes/font_size": size, "text": text})
        return name

    def player(self, x, y):
        self.node("Player", parent=".", instance=PLAYER, props={"position": (x, y)})

    def ui(self):
        self.node("UI", "CanvasLayer", parent=".")
        self.child("UI", "Hints", "Label", {
            "offset_left": 20.0, "offset_top": 16.0, "offset_right": 560.0, "offset_bottom": 190.0,
            "theme_override_colors/font_color": "Color(0.792157, 0.819608, 0.882353, 1)",
            "theme_override_font_sizes/font_size": 15, "text": HINTS})
        self.child("UI", "Hud", "Label", {
            "anchors_preset": 1, "anchor_left": 1.0, "anchor_right": 1.0,
            "offset_left": -720.0, "offset_top": 16.0, "offset_right": -20.0, "offset_bottom": 110.0,
            "grow_horizontal": 0,
            "theme_override_colors/font_color": "Color(0.92549, 0.937255, 0.968627, 1)",
            "theme_override_font_sizes/font_size": 14, "horizontal_alignment": 2,
            "script": self.ext(HUD, "Script")})
        self.node("InventoryMenu", "CanvasLayer", parent=".", props={"script": self.ext(INVENTORY, "Script")})
        self.node("PauseMenu", "CanvasLayer", parent=".", props={"script": self.ext(PAUSE, "Script")})

    def write(self, path):
        root = ['[node name="%s" type="%s"]' % (self.root_name, self.root_type)]
        for key, val in self.root_props.items():
            root.append("%s = %s" % (key, value(val)))
        body = ["\n".join(root) + "\n", '[node name="World" type="Node2D" parent="."]\n'] + self.nodes
        steps = len(self._ext_lines) + len(self._sub_lines) + 1
        text = ("[gd_scene load_steps=%d format=3]\n\n" % steps
                + "\n".join(self._ext_lines) + "\n\n"
                + "\n".join(self._sub_lines) + "\n"
                + "\n".join(body))
        os.makedirs(os.path.dirname(path), exist_ok=True)
        with open(path, "w", encoding="utf-8", newline="\n") as handle:
            handle.write(text)
