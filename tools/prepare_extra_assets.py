"""Ikinci asset turunu indirilen paketlerden oyunun klasorlerine hazirlar.

Kullanim:  python -I tools/prepare_extra_assets.py <kaynak_klasoru>

<kaynak_klasoru> icinde beklenenler (kaynaklar ve lisanslar CREDITS.md'de):
  dl3/keeper.png, dl3/dummy_2.png, dl3/monster_roar.wav, dl3/forest_2_0.ogg
  ext/gv_patreon/..., ext/gv_church/..., ext/gv_magic9/..., ext2/kenney_pixel_ui/...
  ext/kenney_rpg, ext/kenney_impact, ext/kenney_interface

Pillow gerekiyor. Ciktilar art/ ve audio/ altina yaziliyor; Godot bir sonraki
acilista ice aktariyor. Butun kaynaklar CC0.
"""
import array
import shutil
import sys
import wave
from collections import deque
from pathlib import Path

from PIL import Image

SRC = Path(sys.argv[1])
ROOT = Path(__file__).resolve().parent.parent
GV = SRC / "ext/gv_patreon/gothicvania patreon collection"
CHURCH = SRC / "ext/gv_church/gothicvania church files"


def out(rel: str) -> Path:
    path = ROOT / rel
    path.parent.mkdir(parents=True, exist_ok=True)
    return path


def key_out_border_black(im: Image.Image) -> Image.Image:
    """Kenara bitisik saf siyahi saydam yapar (ic siyahlar kalir)."""
    im = im.convert("RGBA")
    w, h = im.size
    px = im.load()
    seen = set()
    queue = deque([(0, 0), (w - 1, 0), (0, h - 1), (w - 1, h - 1)])
    while queue:
        x, y = queue.popleft()
        if (x, y) in seen or not (0 <= x < w and 0 <= y < h):
            continue
        seen.add((x, y))
        if px[x, y][:3] != (0, 0, 0):
            continue
        px[x, y] = (0, 0, 0, 0)
        queue.extend([(x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)])
    return im.crop(im.getbbox())


def tile_wide(im: Image.Image, width: int, gap: int = 0) -> Image.Image:
    im = im.convert("RGBA")
    step = im.width + gap
    count = max(1, round(width / step))
    canvas = Image.new("RGBA", (step * count, im.height), (0, 0, 0, 0))
    for i in range(count):
        canvas.paste(im, (i * step + gap // 2, 0), im)
    return canvas


def fade(im: Image.Image, alpha: float) -> Image.Image:
    im = im.convert("RGBA")
    r, g, b, a = im.split()
    a = a.point(lambda v: int(v * alpha))
    return Image.merge("RGBA", (r, g, b, a))


# --- Dukkan tezgahi: tuccar (OpenGameArt "Shopkeeper", CC0) arkada, onde yana
# yatirilmis kapi tahtasi (Gothicvania Old Dark Castle, CC0).
keeper = key_out_border_black(Image.open(SRC / "dl3/keeper.png"))
tiles = Image.open(GV / "Old-dark-Castle-tileset-Files/PNG/old-dark-castle-interior-tileset.png").convert("RGBA")
board = tiles.crop((667, 57, 694, 111)).rotate(90, expand=True)
counter_w = max(keeper.width, board.width)
counter = Image.new("RGBA", (counter_w, keeper.height + 6), (0, 0, 0, 0))
counter.paste(keeper, ((counter_w - keeper.width) // 2, 0), keeper)
counter.paste(board, ((counter_w - board.width) // 2, counter.height - board.height), board)
counter.save(out("art/world/shop_counter.png"))

# --- Kukla (OpenGameArt "Dummy pixel art", CC0).
dummy = Image.open(SRC / "dl3/dummy_2.png").convert("RGBA")
dummy.crop(dummy.getbbox()).save(out("art/world/dummy.png"))

# --- Ok atar govdesi: oyulmus tas blok (Old Dark Castle).
# Zeminle ayni tas (art/tiles/stone_fill.png, GothicVania Church) uzerine koyu
# cerceve, ok yuvasi ve yuvadan gorunen bronz ok ucu. Sag tarafa bakar
# (kod sola atandan cevirir). Eski yosunlu yesil blok bolgeye uymuyordu.
stone = Image.open(ROOT / "art/tiles/stone_fill.png").convert("RGBA").resize((28, 28), Image.NEAREST)
launcher = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
launcher.paste(stone, (2, 2))
frame_dark, rim, slot, bronze, bronze_hi = (28, 24, 36, 255), (150, 140, 170, 255), (8, 6, 10, 255), \
    (176, 120, 52, 255), (232, 180, 96, 255)
for i in range(32):
    for j in (0, 1, 30, 31):
        launcher.putpixel((i, j), frame_dark)
        launcher.putpixel((j, i), frame_dark)
for i in range(2, 30):
    launcher.putpixel((i, 2), rim)
for x in range(14, 30):
    for y in range(13, 19):
        launcher.putpixel((x, y), slot)
for x, y in [(27, 15), (27, 16), (28, 14), (28, 15), (28, 16), (28, 17), (29, 15), (29, 16)]:
    launcher.putpixel((x, y), bronze)
for x, y in [(28, 15), (29, 15)]:
    launcher.putpixel((x, y), bronze_hi)
for x in range(16, 27):
    launcher.putpixel((x, 16), (120, 90, 60, 255))
launcher.save(out("art/traps/launcher.png"))

# --- Kemik Okcu'nun oku: kemik renginde kisa ok, yatay (cizildi).
arrow = Image.new("RGBA", (18, 5), (0, 0, 0, 0))
bone, dark, tip = (226, 214, 186, 255), (120, 108, 92, 255), (200, 196, 190, 255)
for x in range(3, 14):
    arrow.putpixel((x, 2), bone)
for x, y in [(14, 1), (14, 2), (14, 3), (15, 2), (16, 2), (15, 1), (15, 3), (17, 2)]:
    arrow.putpixel((x, y), tip)
for x, y in [(0, 0), (1, 1), (2, 2), (1, 3), (0, 4), (2, 1), (2, 3), (3, 1), (3, 3)]:
    arrow.putpixel((x, y), dark)
arrow.save(out("art/projectiles/bone_arrow.png"))

# --- Arka plan orta katmanlari ve sis.
town = Image.open(GV / "Gothic-Horror-Files/PNG/layers/town.png")
tile_wide(town, 512).save(out("art/parallax/kamp_mid.png"))
# Kampin uzak katmani acik hava: gece gogu, daglar ve uzak evler (Night Town).
# Kilise ic mekani (kurukafali sutunlar) koy siluetiyle ic ice gecip
# karisik duruyordu.
NIGHT = GV / "night-town-background-files/layers"
sky = tile_wide(Image.open(NIGHT / "night-town-background-sky.png"), 960)
mountains = tile_wide(Image.open(NIGHT / "night-town-background-mountains.png"), 960)
far_town = tile_wide(Image.open(NIGHT / "night-town-background-far-buildings.png"), 960)
night = sky.copy()
night.alpha_composite(mountains)
night.alpha_composite(far_town, (0, night.height - far_town.height))
night.save(out("art/parallax/kamp_far.png"))
column = Image.open(CHURCH / "ENVIRONMENT/column.png").convert("RGBA")
tile_wide(column, 512, gap=90).save(out("art/parallax/z1_mid.png"))
# Batik Kale: uzak katmanla ayni setten (Old Dark Castle) yosunlu yikik
# sutunlar. Onceki kasaba evleri yesil kale ic mekaniyla uyusmuyordu.
pillar = tiles.crop((320, 152, 352, 224))
tile_wide(pillar, 512, gap=140).save(out("art/parallax/z2_mid.png"))
# Kul Tapinagi: uzak katman kilise ic mekani (avize, heykel); orta katman
# Mahzen'in kurukafali sutunlarinin kor tonlusu. Onceki kizil orman
# siluetiyle uyusmuyordu.
ember = (0.95, 0.42, 0.3)
embered = tile_wide(column, 512, gap=90)
r, g, b, a = embered.split()
lum = Image.merge("RGB", (r, g, b)).convert("L").point(lambda v: min(255, int(v * 0.95)))
embered = Image.merge("RGBA", tuple(lum.point(lambda v, k=k: int(v * k)) for k in ember) + (a,))
embered.save(out("art/parallax/z3_mid.png"))
clouds = fade(Image.open(GV / "night-town-background-files/layers/night-town-background-clouds.png"), 0.45)
for zone in ["kamp", "z1", "z2", "z3"]:
    clouds.save(out(f"art/parallax/{zone}_fog.png"))

# --- Vurus kivilcimi: 8 kare yan yana (Gothicvania Magic Pack 9, CC0).
sparks = [Image.open(SRC / f"ext/gv_magic9/Magic Pack 9 files/sprites/spark/spark{i}.png").convert("RGBA")
          for i in range(1, 9)]
sheet = Image.new("RGBA", (32 * len(sparks), 32), (0, 0, 0, 0))
for i, frame in enumerate(sparks):
    sheet.paste(frame, (i * 32, 0), frame)
sheet.save(out("art/fx/spark.png"))

# --- Menu temasi: Kenney Pixel UI Pack (CC0), 9-slice paneller.
UI = SRC / "ext2/kenney_pixel_ui/9-Slice/Ancient"
for name, target in [("grey.png", "panel.png"), ("brown.png", "button.png"),
                     ("brown_pressed.png", "button_pressed.png"), ("grey_inlay.png", "inlay.png")]:
    shutil.copy(UI / name, out(f"art/ui/theme/{target}"))

# --- Muzik: kamp ve ana menu (OpenGameArt "Cathedral in the Forest", CC0).
shutil.copy(SRC / "dl3/forest_2_0.ogg", out("audio/music/kor_ocagi.ogg"))


# --- Boss kukremesi (OpenGameArt "CC0 Deep Monster Roar"): mono, 22 kHz.
def shrink_wav(source: Path, target: Path, seconds: float) -> None:
    with wave.open(str(source)) as src:
        channels, width, rate = src.getnchannels(), src.getsampwidth(), src.getframerate()
        frames = src.readframes(min(src.getnframes(), int(rate * seconds)))
    samples = array.array("h", frames)
    mono = samples[::channels][::2]
    with wave.open(str(target), "wb") as dst:
        dst.setnchannels(1)
        dst.setsampwidth(width)
        dst.setframerate(rate // 2)
        dst.writeframes(mono.tobytes())


shrink_wav(SRC / "dl3/monster_roar.wav", out("audio/sfx/boss_roar.wav"), 3.0)

# --- Eksik efekt sesleri: Kenney RPG / Impact / Interface (CC0).
RPG, IMPACT, FACE = SRC / "ext/kenney_rpg", SRC / "ext/kenney_impact", SRC / "ext/kenney_interface"


def find(folder: Path, name: str) -> Path:
    hits = list(folder.rglob(name))
    if not hits:
        raise SystemExit(f"bulunamadi: {folder}/{name}")
    return hits[0]


SFX = {
    "block": [(IMPACT, "impactPlate_heavy_00%d.ogg" % i) for i in range(3)],
    "perfect_block": [(IMPACT, "impactBell_heavy_00%d.ogg" % i) for i in range(2)],
    "shoot": [(RPG, "drawKnife%d.ogg" % i) for i in range(1, 4)],
    "drink": [(RPG, "metalPot%d.ogg" % i) for i in range(1, 3)],
    "chest_open": [(RPG, "doorOpen_1.ogg"), (RPG, "metalLatch.ogg")],
    "rest": [(RPG, "bookOpen.ogg")],
    "portal": [(FACE, "maximize_006.ogg")],
    "arena_close": [(RPG, "doorClose_4.ogg")],
    "arena_open": [(RPG, "doorOpen_2.ogg")],
    "trap": [(RPG, "metalClick.ogg"), (RPG, "creak1.ogg")],
    "player_death": [(IMPACT, "impactMetal_heavy_003.ogg")],
    "buy": [(RPG, "handleCoins.ogg"), (RPG, "handleCoins2.ogg")],
    "upgrade": [(FACE, "confirmation_003.ogg")],
}
for name, sources in SFX.items():
    for i, (folder, file) in enumerate(sources, 1):
        shutil.copy(find(folder, file), out(f"audio/sfx/{name}_{i}.ogg"))

print("tamam")


# --- Kemik Okcu (OpenGameArt "Skeleton Archer", sonild, CC0). Kaynak buyuk
# vektor cizimi; kucultulup renkleri azaltilarak piksel gorunusune
# yaklastiriliyor. Her animasyon tek satir, kareler esit (FRAME), ayaklar
# karenin altinda ortada. Kaynak sola bakiyor (katalogda flip).
ARCHER = SRC / "ext3/archer/Archer Skeleton  Animations"
if ARCHER.exists():
    FRAME = (80, 72)
    SCALE = 0.12

    def archer_frames(folder: str) -> list:
        files = sorted((ARCHER / folder / "Separate sp").glob("*.png"),
                       key=lambda p: int(p.stem.split("(")[1].rstrip(")")))
        return [Image.open(f).convert("RGBA") for f in files]

    def pixelate(im: Image.Image) -> Image.Image:
        small = im.resize((max(1, round(im.width * SCALE)), max(1, round(im.height * SCALE))), Image.LANCZOS)
        r, g, b, a = small.split()
        a = a.point(lambda v: 255 if v > 110 else 0)
        rgb = Image.merge("RGB", (r, g, b)).quantize(colors=20, method=Image.Quantize.MEDIANCUT).convert("RGB")
        out_im = rgb.convert("RGBA")
        out_im.putalpha(a)
        return out_im

    for name, folder in [("idle", "Idle"), ("walk", "Walk"), ("attack", "Attack"), ("death", "Dead")]:
        frames = archer_frames(folder)
        # Butun karelerin ortak siniri: animasyon icinde karakter kaymasin.
        box = frames[0].getbbox()
        for f in frames[1:]:
            b = f.getbbox()
            box = (min(box[0], b[0]), min(box[1], b[1]), max(box[2], b[2]), max(box[3], b[3]))
        sheet = Image.new("RGBA", (FRAME[0] * len(frames), FRAME[1]), (0, 0, 0, 0))
        for i, f in enumerate(frames):
            px = pixelate(f.crop(box))
            # Sag kenara (sirtina) hizali: yay one uzanirken govde yerinde kalsin.
            x = i * FRAME[0] + FRAME[0] - px.width - 8
            sheet.paste(px, (max(i * FRAME[0], x), FRAME[1] - px.height), px)
        sheet.save(out(f"art/enemies/skeleton_archer/{name}.png"))
    print("okcu hazir")


# --- Ates heykeli: kurukafali sutunun ust parcasi (GothicVania Church,
# CC0). Sagdaki profil kurukafanin agzi alevin ciktigi yer; sola atan
# heykelde kod cevirir. Agiz noktasi (STATUE_MOUTH) trap_skins.gd'de.
column_src = Image.open(CHURCH / "ENVIRONMENT/column.png").convert("RGBA")
column_src.crop((44, 48, 90, 104)).save(out("art/traps/fire_statue.png"))
print("heykel hazir")
