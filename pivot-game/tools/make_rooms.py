"""What the rooms behind the town's doors are furnished with (interiors.gd): bedrooms, bathrooms,
restaurant kitchens, the school, the bank, the museum, the fire station, the diner, the cinema...

Run (Blender 4.x):
    blender -b --python pivot-game/tools/make_rooms.py
    ONLY=bed,wardrobe blender -b --python pivot-game/tools/make_rooms.py
Model front is Blender +Y (Godot -Z). Floor things have their origin on the floor; wall things
have it on the wall, with their back at y = 0.
"""
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from make_models import INK, RUBBER, WHITE, box, cyl, export, lathe, mat, reset, sphere, text, torus  # noqa: E402

R90 = math.radians(90)
rad = math.radians

OAK = mat("RoomOak", "#C08A55", 0.5)
OAK_D = mat("RoomOakDark", "#8A5A36", 0.55)
OAK_L = mat("RoomOakLight", "#E0B482", 0.5)
WALNUT = mat("RoomWalnut", "#5F3D28", 0.45)
CREAM = mat("RoomCream", "#F7EFDC", 0.5)
STEEL = mat("RoomSteel", "#C6CDD5", 0.28, 0.85)
STEEL_D = mat("RoomSteelDark", "#7F8893", 0.35, 0.8)
CHROME = mat("RoomChrome", "#E3E8EE", 0.12, 0.95)
BRASS = mat("RoomBrass", "#CFA64D", 0.28, 0.85)
IRON = mat("RoomIron", "#2C3038", 0.5, 0.4)
PORC = mat("RoomPorcelain", "#FBFAF5", 0.18)
WATER = mat("RoomWater", "#9FD6EA", 0.08)
RED = mat("RoomRed", "#D63A35", 0.42)
CHERRY = mat("RoomCherry", "#B5282B", 0.3)
YELLOW = mat("RoomYellow", "#FFCF3A", 0.5)
BLUE = mat("RoomBlue", "#3C82D6", 0.5)
TEAL = mat("RoomTeal", "#2C9C91", 0.55)
GREEN = mat("RoomGreen", "#4FA55A", 0.6)
PINK = mat("RoomPink", "#F49AB6", 0.6)
NAVY = mat("RoomNavy", "#22305A", 0.55)
SHEET = mat("RoomSheet", "#FBF8F1", 0.95)
DUVET = mat("RoomDuvet", "#7FA8D9", 0.95)
DUVET_D = mat("RoomDuvetDark", "#5E86B8", 0.95)
THROW = mat("RoomThrow", "#E8A24A", 0.98)
PAPER = mat("RoomPaper", "#FFFDF4", 0.9)
MIRROR = mat("RoomMirror", "#D5E8F0", 0.04, 0.95)
SCREEN = mat("RoomScreen", "#15202E", 0.2, emit="#2C5C8E")
SCREEN.node_tree.nodes["Principled BSDF"].inputs["Emission Strength"].default_value = 0.8
GLOW = mat("RoomGlow", "#FFE9BE", 0.4, emit="#FFD892")
GLOW_R = mat("RoomGlowRed", "#FF5A4A", 0.4, emit="#FF4A3A")
GLOW_G = mat("RoomGlowGreen", "#6BF08A", 0.4, emit="#46E06C")
FOAM = mat("RoomFoam", "#FFFFFF", 0.7)
BONE = mat("RoomBone", "#EDE3CB", 0.7)
VELVET = mat("RoomVelvet", "#A3212E", 0.95)
LEATHER = mat("RoomLeather", "#B23A34", 0.35)
STONE = mat("RoomStone", "#D7D2C7", 0.7)
LEAF = mat("RoomLeaf", "#3F9148", 0.6)
RUST = mat("RoomRust", "#A85F34", 0.75, 0.3)
rng = random.Random(4)


def ftext(s, loc, size, material, extrude=0.004, align="CENTER"):
    """Upright text, read from the model's front (+Y)."""
    return text(s, loc, size, material, rot=(R90, 0, math.pi), extrude=extrude, align=align)


def toptext(s, loc, size, material):
    return text(s, loc, size, material, rot=(0, 0, math.pi), extrude=0.0015)


def legs(w, d, h, m, r=0.025, inset=0.05, square=False):
    for sx in (-1, 1):
        for sy in (-1, 1):
            p = (sx * (w / 2 - inset), sy * (d / 2 - inset), h / 2)
            if square:
                box((r * 2, r * 2, h), p, m, bevel=0.006)
            else:
                cyl(r, h, p, m, verts=14)


def handle(x, y, z, l=0.12, m=STEEL, upright=False):
    cyl(0.007, l, (x, y, z), m, rot=(0, 0, 0) if upright else (0, R90, 0), verts=10)
    for s in (-1, 1):
        o = (x, y - 0.015, z + s * (l / 2 - 0.012)) if upright else (x + s * (l / 2 - 0.012), y - 0.015, z)
        cyl(0.006, 0.03, o, m, rot=(R90, 0, 0), verts=8)


def mug(x, y, z, m=WHITE, s=1.0):
    lathe([(0.0, 0.0), (0.036 * s, 0.0), (0.04 * s, 0.09 * s), (0.0, 0.09 * s)], m, loc=(x, y, z), steps=18)
    torus(0.024 * s, 0.006 * s, (x + 0.045 * s, y, z + 0.045 * s), m, rot=(R90, 0, 0))


def plate(x, y, z, r=0.12, m=WHITE):
    lathe([(0.0, 0.0), (r * 0.6, 0.0), (r, 0.018), (r * 0.62, 0.01), (0.0, 0.01)], m, loc=(x, y, z), steps=26)


def books(x, y, z, n, w=0.24, lean=False):
    cols = ["#C0392B", "#2E86C1", "#E8B93A", "#2C9C6A", "#7B5EA7", "#E67E3C", "#ECE3D0"]
    for k in range(n):
        h = rng.uniform(0.02, 0.045)
        box((w * rng.uniform(0.8, 1.0), 0.16, h), (x + rng.uniform(-0.01, 0.01), y, z + h / 2), mat("Book%d" % (k % 7), cols[k % 7], 0.7),
            bevel=0.004, rot=(0, 0, rng.uniform(-0.2, 0.2)))
        z += h


# ------------------------------------------------------------------ bedrooms

def bed():
    """A double bed, slept in: the duvet's thrown back on one side."""
    reset()
    w, l = 1.56, 2.02
    box((w + 0.08, l, 0.2), (0, 0, 0.24), OAK, bevel=0.025)
    legs(w, l, 0.16, OAK_D, 0.035, 0.09)
    box((w + 0.16, 0.08, 0.98), (0, -l / 2 - 0.02, 0.56), OAK, bevel=0.03)
    for k in range(5):
        box((0.22, 0.03, 0.44), (-0.6 + k * 0.3, -l / 2 + 0.03, 0.76), OAK_L, bevel=0.03)
    box((w, l - 0.06, 0.22), (0, 0.0, 0.44), SHEET, bevel=0.07, segments=4)
    # the duvet, and the corner of it folded back
    box((w + 0.14, 1.32, 0.13), (0, 0.3, 0.575), DUVET, bevel=0.06, segments=4)
    for k in range(4):
        box((w + 0.15, 0.035, 0.135), (0, -0.05 + k * 0.29, 0.577), DUVET_D, bevel=0.015)
    box((w + 0.12, 0.3, 0.07), (0, -0.4, 0.645), SHEET, bevel=0.034, segments=4, rot=(rad(4), 0, 0))
    box((w + 0.17, 0.42, 0.05), (0, 0.72, 0.65), THROW, bevel=0.02, rot=(0, 0, rad(3)))
    for k in range(12):
        cyl(0.007, 0.09, (-0.76 + k * 0.138, 0.94 + k * 0.007, 0.61), THROW, verts=6)
    for s in (-1, 1):
        sphere(0.3, (s * 0.38, -0.74, 0.64), SHEET, scale=(1.05, 0.68, 0.34), segs=24, rings=12, rot=(rad(12), 0, rad(s * 6)))
    sphere(0.15, (0.05, -0.56, 0.72), mat("RoomHeart", "#F2788F", 0.95), scale=(1.1, 0.7, 0.8), segs=20, rings=10)
    # slippers, one of them the wrong way round
    for (x, y, a) in ((w / 2 + 0.2, 0.55, 10), (w / 2 + 0.24, 0.8, 150)):
        sphere(0.07, (x, y, 0.04), PINK, scale=(0.75, 1.5, 0.55), segs=16, rings=8, rot=(0, 0, rad(a)))
    export("bed.glb")


def bed_single():
    reset()
    w, l = 0.94, 1.96
    m = mat("KidBed", "#F4F1EA", 0.45)
    box((w + 0.06, l, 0.18), (0, 0, 0.23), m, bevel=0.02)
    legs(w, l, 0.15, m, 0.03, 0.07)
    box((w + 0.1, 0.06, 0.8), (0, -l / 2, 0.45), m, bevel=0.05)
    box((w + 0.1, 0.06, 0.5), (0, l / 2, 0.3), m, bevel=0.05)
    box((w - 0.02, l - 0.08, 0.2), (0, 0, 0.42), SHEET, bevel=0.06, segments=4)
    d = mat("KidDuvet", "#5CB6A7", 0.95)
    box((w + 0.08, 1.3, 0.12), (0, 0.28, 0.55), d, bevel=0.055, segments=4)
    for i in range(3):   # rockets on it
        for j in range(3):
            x, y = -0.3 + i * 0.3, -0.12 + j * 0.42 + (i % 2) * 0.14
            sphere(0.045, (x, y, 0.61), WHITE, scale=(0.7, 1.6, 0.2), segs=12, rings=8)
            sphere(0.024, (x, y - 0.07, 0.612), RED, scale=(0.8, 1.2, 0.2), segs=10, rings=6)
    sphere(0.27, (0, -0.74, 0.6), SHEET, scale=(1.1, 0.66, 0.36), segs=24, rings=12, rot=(rad(12), 0, 0))
    # a bear, tucked in
    b = mat("Teddy", "#B07A48", 0.95)
    sphere(0.085, (0.24, -0.5, 0.7), b, segs=16, rings=10)
    for s in (-1, 1):
        sphere(0.032, (0.24 + s * 0.065, -0.53, 0.765), b, segs=12, rings=8)
        sphere(0.009, (0.24 + s * 0.03, -0.425, 0.72), INK, segs=8, rings=6)
    sphere(0.035, (0.24, -0.43, 0.685), mat("TeddyNose", "#E2BE92", 0.95), segs=12, rings=8)
    export("bed_single.glb")


def wardrobe():
    """Two doors, one of which won't shut on a sleeve."""
    reset()
    w, d, h = 1.24, 0.58, 2.02
    box((w, d, h - 0.12), (0, 0, 0.12 + (h - 0.12) / 2), OAK, bevel=0.012)
    box((w + 0.08, d + 0.06, 0.07), (0, 0.01, h + 0.01), OAK_D, bevel=0.02)
    box((w - 0.06, d - 0.06, 0.12), (0, 0, 0.06), OAK_D, bevel=0.01)
    for s in (-1, 1):
        a = 0.0 if s < 0 else rad(-5)
        cx = s * w / 4
        box((w / 2 - 0.02, 0.03, h - 0.52), (cx, d / 2 + 0.018 + (0.02 if s > 0 else 0), 1.2), OAK_L, bevel=0.01, rot=(0, 0, a))
        for (z, hh) in ((1.58, 0.72), (0.82, 0.56)):
            if s < 0 and z > 1.0:
                continue
            box((w / 2 - 0.16, 0.016, hh), (cx, d / 2 + 0.038 + (0.02 if s > 0 else 0), z), OAK, bevel=0.012, rot=(0, 0, a))
        handle(s * 0.06, d / 2 + 0.06 + (0.04 if s > 0 else 0), 1.12, 0.16, BRASS, upright=True)
    box((w / 2 - 0.14, 0.012, 1.36), (-w / 4, d / 2 + 0.036, 1.24), MIRROR, bevel=0.004)
    for z in (0.24,):   # a drawer along the bottom
        box((w - 0.03, 0.03, 0.2), (0, d / 2 + 0.018, z), OAK_L, bevel=0.01)
        for s in (-1, 1):
            handle(s * 0.3, d / 2 + 0.06, z, 0.12, BRASS)
    sl = mat("Sleeve", "#E5533D", 0.95)
    box((0.09, 0.05, 0.42), (0.015, d / 2 + 0.05, 0.8), sl, bevel=0.03, rot=(0, rad(6), 0))
    box((0.1, 0.06, 0.05), (-0.008, d / 2 + 0.05, 0.6), SHEET, bevel=0.02, rot=(0, rad(6), 0))
    # on top: a suitcase and a hat box
    box((0.62, 0.36, 0.2), (-0.22, 0, h + 0.15), mat("OldCase", "#7A4B2C", 0.6), bevel=0.04)
    for x in (-0.4, -0.04):
        box((0.04, 0.37, 0.21), (x, 0, h + 0.15), WALNUT, bevel=0.008)
    cyl(0.16, 0.18, (0.36, 0, h + 0.14), PINK, bevel=0.01)
    cyl(0.17, 0.04, (0.36, 0, h + 0.24), SHEET, bevel=0.01)
    export("wardrobe.glb")


def nightstand():
    reset()
    box((0.46, 0.38, 0.42), (0, 0, 0.31), OAK, bevel=0.015)
    box((0.5, 0.42, 0.035), (0, 0, 0.535), OAK_D, bevel=0.01)
    legs(0.46, 0.38, 0.1, OAK_D, 0.02, 0.045)
    for z in (0.42, 0.22):
        box((0.4, 0.02, 0.16), (0, 0.195, z), OAK_L, bevel=0.01)
        sphere(0.016, (0, 0.215, z), BRASS, segs=10, rings=8)
    # a lamp, an alarm clock that's been thrown at least once, a glass of water, a book
    cyl(0.055, 0.02, (-0.11, -0.06, 0.562), BRASS)
    lathe([(0.0, 0.0), (0.035, 0.0), (0.055, 0.06), (0.02, 0.14), (0.0, 0.14)], TEAL, loc=(-0.11, -0.06, 0.572), steps=20)
    lathe([(0.0, 0.0), (0.115, 0.0), (0.075, 0.15), (0.0, 0.15)], GLOW, loc=(-0.11, -0.06, 0.73), steps=24)
    cyl(0.045, 0.035, (0.12, 0.07, 0.605), RED, rot=(R90, 0, rad(-14)))
    cyl(0.038, 0.037, (0.12, 0.071, 0.605), PAPER, rot=(R90, 0, rad(-14)))
    for s in (-1, 1):
        sphere(0.018, (0.12 + s * 0.026, 0.065, 0.655), BRASS, segs=10, rings=8)
    books(0.1, -0.08, 0.553, 2, 0.15)
    export("nightstand.glb")


def dresser():
    """Six drawers, one of them open with a sock in it."""
    reset()
    m = mat("DresserMint", "#B9D9C9", 0.5)
    box((1.1, 0.46, 0.78), (0, 0, 0.47), m, bevel=0.015)
    box((1.16, 0.5, 0.04), (0, 0, 0.88), OAK, bevel=0.012)
    legs(1.1, 0.46, 0.1, OAK_D, 0.024, 0.06)
    for r in range(3):
        for s in (-1, 1):
            o = 0.12 if (r == 0 and s > 0) else 0.0
            z = 0.72 - r * 0.24
            box((0.5, 0.03 + o * 2, 0.2), (s * 0.265, 0.24 + o, z), CREAM, bevel=0.012)
            handle(s * 0.265, 0.27 + o * 2, z, 0.12, BRASS)
    box((0.09, 0.2, 0.03), (0.36, 0.42, 0.83), mat("Sock", "#E8B93A", 0.98), bevel=0.012, rot=(rad(-24), 0, rad(12)))
    # photos, perfume, a jewellery box
    for (x, c) in ((-0.38, BLUE), (-0.2, RED)):
        box((0.14, 0.015, 0.18), (x, -0.1, 0.99), WALNUT, bevel=0.004, rot=(rad(-10), 0, rad(8)))
        box((0.11, 0.017, 0.15), (x, -0.096, 0.99), c, bevel=0.0, rot=(rad(-10), 0, rad(8)))
    lathe([(0.0, 0.0), (0.03, 0.0), (0.035, 0.05), (0.01, 0.07), (0.01, 0.1), (0.0, 0.1)], PINK, loc=(0.12, 0.02, 0.9), steps=16)
    box((0.2, 0.14, 0.09), (0.36, -0.04, 0.945), CHERRY, bevel=0.012)
    export("dresser.glb")


# ------------------------------------------------------------------ bathrooms

def basin():
    """A pedestal basin with a tap that drips, a mug of toothbrushes and the good soap."""
    reset()
    lathe([(0.0, 0.0), (0.14, 0.0), (0.1, 0.1), (0.08, 0.5), (0.13, 0.68), (0.0, 0.7)], PORC, loc=(0, -0.05, 0.0), steps=28)
    box((0.58, 0.46, 0.15), (0, 0.0, 0.78), PORC, bevel=0.06, segments=5)
    sphere(0.2, (0, 0.03, 0.88), mat("BasinBowl", "#E4EBEE", 0.15), scale=(1.05, 0.72, 0.28), segs=26, rings=12)
    cyl(0.016, 0.004, (0, 0.03, 0.826), STEEL_D)
    cyl(0.014, 0.13, (0, -0.17, 0.91), CHROME)
    cyl(0.012, 0.12, (0, -0.12, 0.97), CHROME, rot=(rad(75), 0, 0))
    for s in (-1, 1):
        cyl(0.022, 0.035, (s * 0.12, -0.17, 0.87), CHROME)
        box((0.05, 0.014, 0.01), (s * 0.12, -0.17, 0.893), RED if s < 0 else BLUE, bevel=0.003)
    mug(-0.22, -0.11, 0.855, TEAL, 0.9)
    for (a, c) in ((12, RED), (-14, BLUE), (4, YELLOW)):
        box((0.01, 0.008, 0.17), (-0.22 + math.sin(rad(a)) * 0.05, -0.11, 0.95), c, bevel=0.003, rot=(0, rad(a), 0))
    box((0.08, 0.05, 0.028), (0.22, -0.02, 0.87), PINK, bevel=0.012, rot=(0, 0, rad(20)))
    export("basin.glb")


def bathtub():
    """A tub on lion's feet, full of foam, with the captain on watch."""
    reset()
    prof = [(0.0, 0.0), (0.24, 0.0), (0.33, 0.1), (0.37, 0.36), (0.42, 0.44), (0.43, 0.47), (0.39, 0.47), (0.34, 0.42), (0.0, 0.4)]
    lathe(prof, PORC, loc=(0, 0, 0.12), steps=48).scale = (1.95, 0.93, 1.0)
    for sx in (-1, 1):
        for sy in (-1, 1):
            sphere(0.055, (sx * 0.44, sy * 0.17, 0.055), BRASS, scale=(1.1, 1.1, 1.0), segs=16, rings=10)
            cyl(0.034, 0.16, (sx * 0.43, sy * 0.165, 0.13), BRASS, r2=0.05, rot=(sy * 0.2, sx * -0.2, 0), verts=16)
    rng.seed(9)
    for k in range(46):
        a, r = rng.uniform(0, math.tau), rng.uniform(0.0, 1.0) ** 0.5
        s = rng.uniform(0.04, 0.105)
        sphere(s, (math.cos(a) * r * 0.6, math.sin(a) * r * 0.27, 0.545 + rng.uniform(-0.01, 0.03)), FOAM, scale=(1, 1, 0.7), segs=12, rings=8)
    # the duck
    sphere(0.055, (0.24, 0.08, 0.64), YELLOW, scale=(1.25, 0.95, 0.8), segs=18, rings=10)
    sphere(0.036, (0.29, 0.08, 0.7), YELLOW, segs=16, rings=10)
    sphere(0.014, (0.328, 0.08, 0.695), mat("DuckBeak", "#F2762E", 0.5), scale=(1.4, 1, 0.6), segs=10, rings=6)
    for s in (-1, 1):
        sphere(0.005, (0.315, 0.08 + s * 0.018, 0.712), INK, segs=8, rings=6)
    cyl(0.03, 0.014, (0.283, 0.08, 0.737), NAVY)
    # taps and a hand shower on its hook
    for s in (-1, 1):
        cyl(0.016, 0.22, (-0.78, s * 0.07, 0.68), CHROME, verts=14)
        cyl(0.03, 0.02, (-0.78, s * 0.07, 0.8), CHROME)
    cyl(0.018, 0.2, (-0.7, 0, 0.72), CHROME, rot=(0, rad(78), 0))
    box((0.1, 0.34, 0.03), (0.86, 0, 0.6), OAK_L, bevel=0.01)
    export("bathtub.glb")


def shower():
    """A corner shower: a tray, tiles, a curtain with fish on it."""
    reset()
    w = 0.9
    box((w, w, 0.12), (0, 0, 0.06), PORC, bevel=0.03)
    cyl(0.04, 0.01, (0, 0, 0.122), STEEL_D)
    tile = mat("ShowerTile", "#BFE0E6", 0.2)
    for i in range(6):
        for j in range(13):
            box((0.142, 0.012, 0.142), (-w / 2 + 0.075 + i * 0.15, -w / 2 + 0.008, 0.2 + j * 0.15), tile, bevel=0.006, segments=1)
    cyl(0.012, 1.0, (0, -w / 2 + 0.06, 1.55), CHROME, verts=12)
    cyl(0.09, 0.02, (0, -w / 2 + 0.2, 2.06), CHROME, rot=(rad(20), 0, 0))
    cyl(0.01, 0.2, (0, -w / 2 + 0.12, 2.08), CHROME, rot=(rad(70), 0, 0), verts=10)
    for s in (-1, 1):
        cyl(0.03, 0.03, (s * 0.09, -w / 2 + 0.04, 1.1), CHROME, rot=(R90, 0, 0))
    cyl(0.012, w, (0, w / 2 - 0.02, 2.02), CHROME, rot=(0, R90, 0), verts=12)
    cur = mat("ShowerCurtain", "#F7F2E6", 0.8)
    for k in range(9):
        x = -w / 2 + 0.05 + k * 0.066
        cyl(0.036, 1.8, (x, w / 2 - 0.02 + (0.018 if k % 2 else -0.018), 1.1), cur, verts=12)
    for (x, z, c) in ((-0.33, 1.5, RED), (-0.12, 1.1, BLUE), (-0.3, 0.7, YELLOW), (-0.05, 1.7, TEAL)):
        sphere(0.05, (x, w / 2 + 0.045, z), c, scale=(1.4, 0.2, 0.8), segs=14, rings=8)
        cyl(0.035, 0.012, (x - 0.08, w / 2 + 0.045, z), c, rot=(R90, 0, 0), verts=3)
    export("shower.glb")


def towel_rail():
    reset()
    for s in (-1, 1):
        cyl(0.014, 0.08, (s * 0.3, 0.04, 0), CHROME, rot=(R90, 0, 0), verts=12)
    cyl(0.01, 0.64, (0, 0.08, 0), CHROME, rot=(0, R90, 0), verts=12)
    for (x, c, l) in ((-0.13, mat("TowelA", "#F2C46D", 0.98), 0.52), (0.15, mat("TowelB", "#7FC1C9", 0.98), 0.4)):
        box((0.25, 0.03, l), (x, 0.097, -l / 2 + 0.02), c, bevel=0.012)
        box((0.25, 0.03, l * 0.7), (x, 0.063, -l * 0.35 + 0.02), c, bevel=0.012)
        box((0.252, 0.033, 0.03), (x, 0.097, -l + 0.12), SHEET, bevel=0.004)
    export("towel_rail.glb")


# ------------------------------------------------------------------ kitchens and tables

def cooker():
    """A restaurant range: six rings, an oven, a hood, and something on the boil."""
    reset()
    w, d = 1.2, 0.72
    box((w, d, 0.84), (0, 0, 0.5), STEEL, bevel=0.012)
    legs(w, d, 0.1, IRON, 0.03, 0.08)
    box((w, d, 0.03), (0, 0, 0.935), IRON, bevel=0.006)
    for i in range(3):
        for s in (-1, 1):
            x, y = -0.38 + i * 0.38, s * 0.16
            torus(0.1, 0.012, (x, y, 0.962), IRON)
            for a in range(4):
                box((0.2, 0.012, 0.012), (x, y, 0.966), IRON, bevel=0.0, rot=(0, 0, rad(45 * a)))
            cyl(0.035, 0.014, (x, y, 0.956), BRASS)
    for i in range(6):
        cyl(0.026, 0.035, (-0.48 + i * 0.19, d / 2 + 0.016, 0.85), IRON, rot=(R90, 0, 0), verts=16)
        box((0.006, 0.01, 0.022), (-0.48 + i * 0.19, d / 2 + 0.038, 0.858), WHITE, bevel=0.0)
    box((w - 0.12, 0.02, 0.52), (0, d / 2 + 0.01, 0.48), STEEL_D, bevel=0.012)
    box((w - 0.4, 0.024, 0.28), (0, d / 2 + 0.012, 0.46), mat("OvenDark", "#2A231C", 0.1, 0.3), bevel=0.01)
    handle(0, d / 2 + 0.06, 0.7, w - 0.24, STEEL)
    # pots: a stock pot with its lid ajar, a pan of eggs, a sauce pan
    cyl(0.13, 0.2, (-0.38, -0.16, 1.07), STEEL, bevel=0.01)
    cyl(0.132, 0.012, (-0.36, -0.15, 1.18), STEEL_D, rot=(rad(8), rad(5), 0))
    sphere(0.016, (-0.355, -0.15, 1.2), IRON, segs=10, rings=8)
    cyl(0.12, 0.03, (0.38, 0.16, 0.99), IRON, r2=0.14)
    box((0.2, 0.03, 0.014), (0.6, 0.2, 1.005), IRON, bevel=0.004, rot=(0, 0, rad(12)))
    for (x, y) in ((0.35, 0.13), (0.42, 0.18)):
        sphere(0.045, (x, y, 1.004), SHEET, scale=(1.2, 1, 0.18), segs=16, rings=8)
        sphere(0.018, (x, y, 1.01), YELLOW, scale=(1, 1, 0.6), segs=12, rings=8)
    cyl(0.085, 0.1, (0.0, 0.16, 1.02), RED, bevel=0.006)
    cyl(0.078, 0.004, (0.0, 0.16, 1.066), mat("Soup", "#D9782D", 0.3))
    box((0.024, 0.2, 0.012), (0.03, 0.27, 1.1), OAK_L, bevel=0.004, rot=(rad(-18), 0, 0))
    # the back, the shelf and the hood
    box((w, 0.03, 1.1), (0, -d / 2 + 0.0, 1.5), STEEL, bevel=0.004)
    box((w - 0.1, 0.2, 0.02), (0, -d / 2 + 0.12, 1.42), STEEL_D, bevel=0.004)
    for k in range(5):
        cyl(0.026, 0.09, (-0.42 + k * 0.2, -d / 2 + 0.13, 1.475), [RED, YELLOW, GREEN, OAK_D, SHEET][k], verts=14)
    box((w + 0.06, d + 0.02, 0.1), (0, 0, 2.06), STEEL, bevel=0.01)
    lathe([(0.0, 0.0), (0.72, 0.0), (0.3, 0.3), (0.0, 0.3)], STEEL, loc=(0, -0.04, 2.1), steps=4).rotation_euler = (0, 0, rad(45))
    for s in (-1, 1):
        box((0.3, 0.12, 0.01), (s * 0.28, 0.1, 2.008), GLOW, bevel=0.0)
    export("cooker.glb")


def prep_table():
    """A steel table: half a pumpkin, a fish with an opinion, knives in a row."""
    reset()
    w, d = 1.5, 0.68
    box((w, d, 0.04), (0, 0, 0.9), STEEL, bevel=0.008)
    box((w - 0.08, d - 0.1, 0.025), (0, 0, 0.28), STEEL_D, bevel=0.005)
    legs(w, d, 0.88, STEEL_D, 0.022, 0.05)
    # below: pans, a crate of onions
    for k in range(3):
        cyl(0.15 - k * 0.02, 0.05, (-0.45, 0, 0.32 + k * 0.05), IRON if k % 2 else STEEL, bevel=0.006)
    box((0.42, 0.36, 0.16), (0.36, 0, 0.375), OAK_L, bevel=0.008)
    for k in range(9):
        sphere(0.055, (0.24 + (k % 3) * 0.12, -0.1 + (k // 3) * 0.1, 0.46), mat("Onion", "#D9944A", 0.5), scale=(1, 1, 0.9), segs=14, rings=8)
    # on it
    box((0.5, 0.32, 0.028), (-0.38, 0.06, 0.934), OAK, bevel=0.01)
    for k in range(7):
        cyl(0.03, 0.012, (-0.53 + k * 0.045, 0.08, 0.955), RED, rot=(0, rad(18), 0), verts=16)
    sphere(0.042, (-0.2, 0.1, 0.985), RED, segs=16, rings=10)
    box((0.17, 0.004, 0.036), (-0.42, -0.04, 0.955), CHROME, bevel=0.0, rot=(R90, 0, 0))
    box((0.1, 0.022, 0.02), (-0.28, -0.04, 0.958), INK, bevel=0.006)
    fish = mat("Fish", "#8FB3C4", 0.25, 0.3)
    sphere(0.1, (0.22, 0.08, 0.96), fish, scale=(1.8, 0.62, 0.42), segs=24, rings=12)
    cyl(0.07, 0.014, (0.02, 0.08, 0.957), fish, verts=3, rot=(0, 0, rad(180)))
    sphere(0.013, (0.34, 0.11, 0.985), WHITE, segs=10, rings=8)
    sphere(0.007, (0.345, 0.115, 0.995), INK, segs=8, rings=6)
    lathe([(0.0, 0.0), (0.06, 0.0), (0.14, 0.09), (0.13, 0.09), (0.05, 0.01), (0.0, 0.01)], STEEL, loc=(0.55, -0.12, 0.92), steps=28)
    for k in range(6):
        sphere(0.034, (0.55 + math.cos(k) * 0.05, -0.12 + math.sin(k) * 0.05, 0.985), GREEN, segs=12, rings=8)
    export("prep_table.glb")


def steel_sink():
    """A double sink with a mountain of washing-up."""
    reset()
    w, d = 1.3, 0.62
    box((w, d, 0.05), (0, 0, 0.88), STEEL, bevel=0.01)
    for s in (-1, 1):
        box((0.52, 0.42, 0.26), (s * 0.31, 0.02, 0.76), STEEL_D, bevel=0.02)
        box((0.46, 0.36, 0.01), (s * 0.31, 0.02, 0.902), mat("SinkIn", "#5C6570", 0.3, 0.7), bevel=0.0)
    legs(w, d, 0.86, STEEL_D, 0.02, 0.05)
    box((w, 0.02, 0.36), (0, -d / 2 + 0.01, 1.06), STEEL, bevel=0.004)
    cyl(0.014, 0.34, (0, -0.22, 1.06), CHROME, verts=12)
    torus(0.09, 0.012, (0, -0.13, 1.23), CHROME, rot=(0, R90, 0))
    rng.seed(3)
    z = 0.9
    for k in range(9):
        plate(0.31 + rng.uniform(-0.02, 0.02), 0.02 + rng.uniform(-0.02, 0.02), z, 0.14, [WHITE, SHEET, mat("PlateB", "#CFE0EA", 0.3)][k % 3])
        z += 0.022
    mug(0.3, 0.02, z + 0.01, RED)
    for k in range(8):
        sphere(rng.uniform(0.03, 0.06), (-0.31 + rng.uniform(-0.16, 0.16), 0.02 + rng.uniform(-0.12, 0.12), 0.91), FOAM, segs=12, rings=8)
    cyl(0.1, 0.03, (-0.36, 0.04, 0.96), IRON, rot=(rad(60), 0, rad(20)))
    cyl(0.03, 0.16, (-0.02, -0.2, 0.985), GREEN, bevel=0.008)
    export("steel_sink.glb")


def dining_table():
    """Laid for four, and somebody's already started."""
    reset()
    w, d = 1.44, 0.86
    box((w, d, 0.045), (0, 0, 0.735), OAK, bevel=0.012)
    box((w - 0.2, d - 0.2, 0.08), (0, 0, 0.67), OAK_D, bevel=0.006)
    legs(w, d, 0.72, OAK_D, 0.03, 0.08, square=True)
    box((0.42, d + 0.02, 0.006), (0, 0, 0.761), RED, bevel=0.002)
    for s in (-1, 1):
        box((0.42, 0.004, 0.12), (0, s * (d / 2 + 0.012), 0.7), RED, bevel=0.0)
        for t in (-1, 1):
            x, y = s * 0.48, t * 0.24
            plate(x, y, 0.759, 0.115)
            for (dx, m) in ((-0.15, STEEL), (0.15, STEEL)):
                box((0.014, 0.16, 0.005), (x + dx, y, 0.761), m, bevel=0.0)
            cyl(0.028, 0.1, (x + 0.13, y - t * 0.13, 0.81), WATER, verts=16)
    sphere(0.05, (0.48, 0.24, 0.79), mat("Meatball", "#8A4B2A", 0.7), segs=14, rings=8)
    lathe([(0.0, 0.0), (0.05, 0.0), (0.075, 0.08), (0.03, 0.17), (0.04, 0.2), (0.0, 0.2)], BLUE, loc=(0, 0, 0.764), steps=26)
    for k in range(6):
        a = k * 1.05
        cyl(0.004, 0.18, (math.cos(a) * 0.035, math.sin(a) * 0.035, 1.03), LEAF, rot=(math.sin(a) * -0.3, math.cos(a) * 0.3, 0), verts=6)
        sphere(0.03, (math.cos(a) * 0.07, math.sin(a) * 0.07, 1.12), [YELLOW, PINK, RED][k % 3], scale=(1, 1, 0.7), segs=12, rings=8)
    export("dining_table.glb")


def dining_chair():
    reset()
    box((0.42, 0.42, 0.04), (0, 0, 0.45), OAK, bevel=0.012)
    box((0.37, 0.36, 0.04), (0, 0.01, 0.485), mat("ChairPad", "#D9674E", 0.95), bevel=0.018)
    for sx in (-1, 1):
        cyl(0.018, 0.45, (sx * 0.17, 0.17, 0.225), OAK_D, verts=12)
        cyl(0.018, 0.96, (sx * 0.18, -0.19, 0.48), OAK_D, verts=12, rot=(rad(4), 0, 0))
        cyl(0.011, 0.34, (sx * 0.17, 0, 0.2), OAK_D, rot=(R90, 0, 0), verts=10)
    for z in (0.92, 0.78, 0.64):
        box((0.36, 0.022, 0.07), (0, -0.215 + (z - 0.6) * -0.06, z), OAK, bevel=0.01)
    export("dining_chair.glb")


def stool():
    """A diner stool: chrome and red leatherette."""
    reset()
    cyl(0.2, 0.02, (0, 0, 0.012), CHROME, bevel=0.006)
    cyl(0.03, 0.62, (0, 0, 0.32), CHROME)
    torus(0.15, 0.012, (0, 0, 0.24), CHROME)
    for k in range(3):
        cyl(0.008, 0.15, (math.cos(k * 2.09) * 0.075, math.sin(k * 2.09) * 0.075, 0.24), CHROME, rot=(0, R90, k * 2.09), verts=8)
    cyl(0.19, 0.05, (0, 0, 0.645), CHROME, bevel=0.012)
    cyl(0.185, 0.08, (0, 0, 0.7), LEATHER, bevel=0.035)
    sphere(0.014, (0, 0, 0.742), CHERRY, segs=10, rings=6)
    export("stool.glb")


def booth():
    """A diner booth for four: two benches, a table, ketchup and a jukebox selector."""
    reset()
    for s in (-1, 1):
        box((0.5, 1.12, 0.36), (s * 0.7, 0, 0.18), IRON, bevel=0.01)
        box((0.52, 1.14, 0.14), (s * 0.69, 0, 0.43), LEATHER, bevel=0.05, segments=4)
        for k in range(5):
            box((0.13, 0.212, 0.62), (s * 0.95, -0.456 + k * 0.228, 0.76), LEATHER, bevel=0.045, segments=4)
        box((0.15, 1.16, 0.04), (s * 0.95, 0, 1.085), CHROME, bevel=0.01)
        box((0.02, 1.13, 0.05), (s * 0.44, 0, 0.36), CHROME, bevel=0.004)
    box((0.72, 1.06, 0.045), (0, 0, 0.745), SHEET, bevel=0.012)
    box((0.735, 1.075, 0.025), (0, 0, 0.745), CHROME, bevel=0.008)
    cyl(0.045, 0.72, (0, 0.05, 0.36), CHROME)
    cyl(0.24, 0.025, (0, 0.05, 0.014), CHROME, bevel=0.006)
    for (x, c) in ((-0.06, RED), (0.02, YELLOW)):
        lathe([(0.0, 0.0), (0.028, 0.0), (0.03, 0.1), (0.01, 0.14), (0.005, 0.18), (0.0, 0.18)], c, loc=(x, -0.42, 0.768), steps=16)
    box((0.09, 0.07, 0.1), (0.13, -0.42, 0.82), CHROME, bevel=0.01)
    for s in (-1, 1):
        plate(s * 0.2, 0.2, 0.768, 0.11)
        sphere(0.055, (s * 0.2, 0.2, 0.8), mat("Bun", "#D79A4E", 0.6), scale=(1, 1, 0.62), segs=16, rings=8)
        cyl(0.052, 0.012, (s * 0.2, 0.2, 0.79), LEAF, verts=14)
        mug(s * 0.24, -0.08, 0.768)
    export("booth.glb")


def jukebox():
    reset()
    box((0.78, 0.56, 1.0), (0, 0, 0.5), CHERRY, bevel=0.04)
    cyl(0.39, 0.56, (0, 0, 1.0), CHERRY, rot=(R90, 0, 0), verts=48)
    cyl(0.33, 0.02, (0, 0.285, 1.0), GLOW, rot=(R90, 0, 0), verts=48)
    cyl(0.25, 0.03, (0, 0.29, 1.0), INK, rot=(R90, 0, 0), verts=48)
    cyl(0.14, 0.034, (0, 0.293, 1.02), RED, rot=(R90, 0, 0))
    cyl(0.02, 0.04, (0, 0.295, 1.02), CHROME, rot=(R90, 0, 0))
    for (r, m) in ((0.41, CHROME), (0.36, GLOW_G)):
        torus(r, 0.022, (0, 0.27, 1.0), m, rot=(R90, 0, 0))
    for s in (-1, 1):
        for (x, m) in ((0.41, CHROME), (0.36, GLOW_G)):
            cyl(0.022, 0.9, (s * x, 0.27, 0.55), m, verts=14)
    box((0.6, 0.05, 0.24), (0, 0.29, 0.66), CHROME, bevel=0.012, rot=(rad(-22), 0, 0))
    for i in range(8):
        for j in range(3):
            box((0.05, 0.01, 0.03), (-0.22 + i * 0.063, 0.325 - j * 0.02, 0.6 + j * 0.055), [SHEET, RED, YELLOW][j], bevel=0.003, rot=(rad(-22), 0, 0))
    for k in range(7):
        box((0.56, 0.02, 0.018), (0, 0.285, 0.14 + k * 0.05), CHROME, bevel=0.004)
    ftext("HITS & SHIFTS", (0, 0.31, 1.28), 0.05, SHEET)
    export("jukebox.glb")


def popcorn():
    """The cinema's popcorn cart: red, gold wheels, always a bit on fire."""
    reset()
    box((0.8, 0.5, 0.5), (0, 0, 0.55), RED, bevel=0.02)
    ftext("POPCORN", (0, 0.262, 0.56), 0.14, YELLOW, extrude=0.008)
    for s in (-1, 1):
        torus(0.27, 0.02, (s * 0.43, 0.02, 0.29), YELLOW, rot=(0, R90, 0))
        for k in range(4):
            cyl(0.009, 0.52, (s * 0.43, 0.02, 0.29), YELLOW, rot=(rad(45 * k), 0, 0), verts=8)
        cyl(0.02, 0.24, (s * 0.33, -0.2, 0.18), IRON, verts=10)
    box((0.84, 0.54, 0.04), (0, 0, 0.82), YELLOW, bevel=0.01)
    for sx in (-1, 1):
        for sy in (-1, 1):
            cyl(0.015, 0.72, (sx * 0.36, sy * 0.21, 1.2), BRASS, verts=10)
    box((0.84, 0.54, 0.05), (0, 0, 1.58), RED, bevel=0.012)
    for k in range(8):
        box((0.105, 0.56, 0.12), (-0.3675 + k * 0.105, 0, 1.66), RED if k % 2 else SHEET, bevel=0.012)
    cyl(0.1, 0.16, (0, 0, 1.42), STEEL, bevel=0.01)
    cyl(0.01, 0.08, (0, 0, 1.53), STEEL, verts=8)
    rng.seed(5)
    for k in range(70):
        x, y = rng.uniform(-0.3, 0.3), rng.uniform(-0.17, 0.17)
        top = 0.28 * (1 - (x / 0.42) ** 2) * (1 - (y / 0.3) ** 2)
        sphere(rng.uniform(0.026, 0.038), (x, y, 0.85 + top * rng.uniform(0.6, 1.0)), mat("Corn%d" % (k % 2), ["#FFF4C9", "#FFE08A"][k % 2], 0.8),
               segs=8, rings=6)
    export("popcorn.glb")


# ------------------------------------------------------------------ halls, schools, stations

def lockers():
    """Four lockers. The third has been drawn on."""
    reset()
    w, d, h = 0.32, 0.42, 1.82
    for k in range(4):
        x = -1.5 * w + k * w
        m = mat("Locker%d" % (k % 2), ["#4B86B8", "#5E97C6"][k % 2], 0.42, 0.25)
        box((w - 0.008, d, h), (x, 0, 0.08 + h / 2), m, bevel=0.008)
        box((w - 0.04, 0.012, h - 0.05), (x, d / 2 + 0.004, 0.08 + h / 2), m, bevel=0.006)
        for z in (1.62, 1.66, 1.7, 0.34, 0.38, 0.42):
            box((w * 0.5, 0.008, 0.012), (x, d / 2 + 0.012, z), INK, bevel=0.0)
        box((0.02, 0.022, 0.1), (x + w * 0.32, d / 2 + 0.02, 1.02), STEEL, bevel=0.004)
        box((0.09, 0.005, 0.04), (x, d / 2 + 0.012, 1.52), PAPER, bevel=0.0)
        ftext(str(101 + k), (x, d / 2 + 0.016, 1.52), 0.032, INK, extrude=0.001)
    box((4 * w, d - 0.05, 0.08), (0, 0, 0.04), IRON, bevel=0.004)
    ftext("COUCH\nWAS HERE", (0.5 * w, d / 2 + 0.014, 1.24), 0.055, YELLOW, extrude=0.001)
    # a sticker, and a gym bag on top
    cyl(0.04, 0.004, (-1.5 * w, d / 2 + 0.014, 1.25), PINK, rot=(R90, 0, 0))
    sphere(0.17, (0.35, 0, h + 0.2), mat("GymBag", "#D8573C", 0.9), scale=(1.5, 0.8, 0.72), segs=20, rings=10)
    torus(0.1, 0.012, (0.35, 0, h + 0.31), INK, rot=(R90, 0, 0))
    export("lockers.glb")


def canteen_table():
    """A long table with its benches on, trays, and a food fight about to start."""
    reset()
    w = 1.9
    top = mat("CanteenTop", "#EFE7D6", 0.4)
    box((w, 0.7, 0.04), (0, 0, 0.72), top, bevel=0.012)
    box((w + 0.01, 0.71, 0.02), (0, 0, 0.72), TEAL, bevel=0.006)
    for s in (-1, 1):
        box((w, 0.28, 0.035), (0, s * 0.62, 0.44), BLUE, bevel=0.012)
        for x in (-0.7, 0.7):
            cyl(0.018, 0.44, (x, s * 0.62, 0.22), STEEL_D, verts=10)
            cyl(0.018, 0.62, (x, s * 0.31, 0.3), STEEL_D, rot=(R90, 0, 0), verts=10)
    for x in (-0.7, 0.7):
        cyl(0.025, 0.7, (x, 0, 0.36), STEEL_D, verts=12)
    for (x, y, c) in ((-0.55, 0.16, RED), (0.1, -0.17, YELLOW), (0.62, 0.15, GREEN)):
        box((0.38, 0.28, 0.018), (x, y, 0.752), c, bevel=0.01)
        plate(x - 0.06, y, 0.762, 0.085)
        sphere(0.05, (x - 0.06, y, 0.785), mat("Mash", "#F5E2A8", 0.9), scale=(1, 1, 0.6), segs=14, rings=8)
        for k in range(5):
            sphere(0.011, (x - 0.12 + k * 0.03, y + 0.05, 0.785), LEAF, segs=8, rings=6)
        box((0.045, 0.045, 0.08), (x + 0.12, y, 0.8), SHEET, bevel=0.006)
    export("canteen_table.glb")


def bunk():
    """The fire station's bunk beds."""
    reset()
    w, l = 0.94, 1.98
    m = mat("BunkRed", "#B8322E", 0.4, 0.3)
    for sx in (-1, 1):
        for sy in (-1, 1):
            cyl(0.028, 1.72, (sx * w / 2, sy * l / 2, 0.86), m, verts=14)
    for z in (0.36, 1.24):
        box((w, l, 0.06), (0, 0, z), m, bevel=0.008)
        box((w - 0.04, l - 0.04, 0.14), (0, 0, z + 0.1), SHEET, bevel=0.045, segments=4)
        box((w - 0.01, l * 0.62, 0.06), (0, 0.32, z + 0.17), NAVY, bevel=0.025)
        sphere(0.24, (0, -0.78, z + 0.2), SHEET, scale=(1.1, 0.6, 0.32), segs=20, rings=10)
    box((0.02, l * 0.55, 0.05), (w / 2, -0.25, 1.62), m, bevel=0.008)
    box((0.02, l * 0.55, 0.05), (w / 2, -0.25, 1.5), m, bevel=0.008)
    for k in range(5):   # the ladder
        cyl(0.013, 0.34, (w / 2 + 0.03, 0.62, 0.3 + k * 0.24), m, rot=(R90, 0, 0), verts=10)
    for s in (-1, 1):
        cyl(0.015, 1.5, (w / 2 + 0.03, 0.62 + s * 0.17, 0.78), m, verts=10)
    # boots ready at the foot
    for s in (-1, 1):
        cyl(0.055, 0.3, (w / 2 + 0.2, -0.2 + s * 0.08, 0.17), YELLOW, bevel=0.01)
        box((0.18, 0.1, 0.09), (w / 2 + 0.25, -0.2 + s * 0.08, 0.045), IRON, bevel=0.03)
    export("bunk.glb")


def rope_post():
    """Two brass posts and a velvet rope. For looking important behind."""
    reset()
    for s in (-1, 1):
        cyl(0.15, 0.025, (s * 0.7, 0, 0.014), BRASS, bevel=0.008)
        cyl(0.022, 0.92, (s * 0.7, 0, 0.47), BRASS)
        sphere(0.045, (s * 0.7, 0, 0.96), BRASS, segs=18, rings=12)
        torus(0.032, 0.008, (s * 0.7, 0, 0.88), BRASS)
    n = 16
    for k in range(n):
        a, b = -0.68 + k * 1.36 / n, -0.68 + (k + 1) * 1.36 / n
        za, zb = 0.6 + 0.27 * (a / 0.68) ** 2, 0.6 + 0.27 * (b / 0.68) ** 2
        l = math.hypot(b - a, zb - za)
        cyl(0.02, l + 0.012, ((a + b) / 2, 0, (za + zb) / 2), VELVET, rot=(0, R90 - math.atan2(zb - za, b - a), 0), verts=12)
    export("rope_post.glb")


def copier():
    """PC LOAD COUCH."""
    reset()
    box((0.66, 0.6, 0.78), (0, 0, 0.44), CREAM, bevel=0.02)
    box((0.62, 0.56, 0.05), (0, 0, 0.03), IRON, bevel=0.01)
    for z in (0.2, 0.4, 0.6):
        box((0.6, 0.02, 0.16), (0, 0.305, z), SHEET, bevel=0.008)
        box((0.16, 0.012, 0.022), (0, 0.32, z + 0.04), IRON, bevel=0.004)
    box((0.7, 0.64, 0.14), (0, 0, 0.92), SHEET, bevel=0.02)
    box((0.62, 0.5, 0.06), (0, -0.05, 1.03), STEEL_D, bevel=0.02)
    box((0.28, 0.16, 0.02), (0.18, 0.3, 1.0), IRON, bevel=0.006, rot=(rad(-28), 0, 0))
    box((0.14, 0.1, 0.022), (0.22, 0.305, 1.004), SCREEN, bevel=0.002, rot=(rad(-28), 0, 0))
    ftext("PC LOAD COUCH", (0.0, 0.328, 0.93), 0.036, RED, extrude=0.001)
    for k in range(6):   # it's been busy
        box((0.21, 0.29, 0.003), (0.42 + rng.uniform(-0.02, 0.02), rng.uniform(-0.03, 0.03), 0.72 + k * 0.006), PAPER, bevel=0.0, rot=(0, rad(8), rng.uniform(-0.15, 0.15)))
    box((0.22, 0.34, 0.02), (0.43, 0, 0.7), STEEL_D, bevel=0.004, rot=(0, rad(8), 0))
    export("copier.glb")


def meeting_table():
    """A meeting that should have been an email: laptops, cold coffee, a doodle of a couch."""
    reset()
    cyl(0.62, 0.05, (0, 0, 0.73), WALNUT, bevel=0.015, verts=64).scale = (2.0, 1.0, 1.0)
    for s in (-1, 1):
        cyl(0.09, 0.68, (s * 0.62, 0, 0.36), IRON)
        cyl(0.26, 0.03, (s * 0.62, 0, 0.02), IRON, bevel=0.008)
    for (x, y, a) in ((-0.6, 0.26, 180), (0.55, -0.26, 0), (0.1, 0.32, 172)):
        c, s = math.cos(rad(a)), math.sin(rad(a))
        box((0.32, 0.22, 0.014), (x, y, 0.763), STEEL_D, bevel=0.004, rot=(0, 0, rad(a)))
        box((0.32, 0.012, 0.21), (x + s * 0.13, y + c * 0.13, 0.86), STEEL_D, bevel=0.004, rot=(rad(-14) * c, 0, rad(a)))
        box((0.29, 0.014, 0.18), (x + s * 0.124, y + c * 0.124, 0.862), SCREEN, bevel=0.0, rot=(rad(-14) * c, 0, rad(a)))
    for (x, y) in ((-0.2, 0.2), (0.9, -0.12), (-0.95, 0.05)):
        mug(x, y, 0.757, [WHITE, RED, TEAL][int(x * 3) % 3])
    for (x, y, a) in ((-0.25, -0.25, 12), (0.75, 0.2, -20), (-0.8, -0.2, 40)):
        box((0.21, 0.29, 0.004), (x, y, 0.758), PAPER, bevel=0.0, rot=(0, 0, rad(a)))
    toptext("SYNERGY?", (-0.25, -0.2, 0.762), 0.035, BLUE)
    box((0.09, 0.04, 0.004), (-0.25, -0.28, 0.761), RED, bevel=0.0)
    lathe([(0.0, 0.0), (0.12, 0.0), (0.16, 0.05), (0.0, 0.03)], OAK_L, loc=(0.25, 0, 0.757), steps=24)
    for k in range(3):
        sphere(0.045, (0.25 + math.cos(k * 2.1) * 0.06, math.sin(k * 2.1) * 0.06, 0.82), [RED, GREEN, YELLOW][k], segs=14, rings=10)
    export("meeting_table.glb")


def step_ladder():
    reset()
    for s in (-1, 1):
        box((0.05, 0.025, 1.36), (s * 0.24, 0.2, 0.67), YELLOW, bevel=0.006, rot=(rad(12), 0, 0))
        box((0.04, 0.02, 1.32), (s * 0.24, -0.26, 0.65), STEEL, bevel=0.005, rot=(rad(-14), 0, 0))
    for k in range(4):
        box((0.46, 0.11, 0.025), (0, 0.29 - k * 0.062, 0.26 + k * 0.29), YELLOW, bevel=0.006)
    box((0.52, 0.28, 0.035), (0, -0.02, 1.34), YELLOW, bevel=0.012)
    cyl(0.075, 0.13, (0.1, -0.02, 1.42), STEEL, bevel=0.004)
    cyl(0.07, 0.01, (0.1, -0.02, 1.48), RED)
    box((0.12, 0.02, 0.05), (0.03, 0.02, 1.51), RED, bevel=0.01, rot=(0, rad(20), 0))
    export("step_ladder.glb")


# ------------------------------------------------------------------ the library, the bank, city hall, the museum

def book_trolley():
    reset()
    for z in (0.28, 0.72):
        box((0.8, 0.38, 0.025), (0, 0, z), OAK, bevel=0.006)
        box((0.8, 0.02, 0.12), (0, -0.18, z + 0.06), OAK, bevel=0.004)
    for s in (-1, 1):
        box((0.025, 0.38, 0.9), (s * 0.41, 0, 0.56), OAK, bevel=0.01)
        for sy in (-1, 1):
            cyl(0.05, 0.03, (s * 0.36, sy * 0.13, 0.05), RUBBER, rot=(0, R90, 0), verts=18)
    cols = ["#B63A32", "#2F6FB0", "#E2B13C", "#2F8F62", "#6E57A3", "#DD7B38", "#E9DFC9", "#3B4254"]
    rng.seed(8)
    for z in (0.295, 0.735):
        x = -0.36
        k = 0
        while x < 0.34:
            t = rng.uniform(0.025, 0.055)
            h = rng.uniform(0.2, 0.29)
            box((t, 0.2, h), (x + t / 2, -0.02, z + h / 2), mat("Spine%d" % (k * 3 % 8), cols[k * 3 % 8], 0.7), bevel=0.004)
            x += t + 0.003
            k += 1
    export("book_trolley.glb")


def atm():
    """An ATM that would like a word about your account."""
    reset()
    m = mat("AtmBlue", "#2F6DB5", 0.4)
    box((0.72, 0.6, 1.6), (0, 0, 0.8), CREAM, bevel=0.03)
    box((0.74, 0.62, 0.3), (0, 0, 1.6), m, bevel=0.03)
    ftext("CASH", (0, 0.315, 1.6), 0.16, WHITE, extrude=0.006)
    box((0.56, 0.05, 0.44), (0, 0.29, 1.2), STEEL_D, bevel=0.012, rot=(rad(-10), 0, 0))
    box((0.42, 0.05, 0.28), (0, 0.3, 1.23), SCREEN, bevel=0.004, rot=(rad(-10), 0, 0))
    ftext("INSUFFICIENT\nEVERYTHING", (0, 0.333, 1.235), 0.045, WHITE, extrude=0.001)
    box((0.6, 0.2, 0.04), (0, 0.36, 0.93), STEEL, bevel=0.01, rot=(rad(-16), 0, 0))
    for i in range(3):
        for j in range(4):
            box((0.036, 0.026, 0.016), (-0.2 + i * 0.046, 0.42 - j * 0.036, 0.94 + j * 0.0105), SHEET, bevel=0.004, rot=(rad(-16), 0, 0))
    box((0.2, 0.02, 0.016), (0.14, 0.41, 0.957), INK, bevel=0.0, rot=(rad(-16), 0, 0))
    box((0.09, 0.03, 0.03), (0.2, 0.31, 1.02), GLOW_G, bevel=0.004)
    box((0.3, 0.02, 0.03), (0, 0.302, 0.76), INK, bevel=0.0)
    box((0.13, 0.06, 0.004), (0.02, 0.33, 0.755), mat("Money", "#7DB97A", 0.9), bevel=0.0, rot=(rad(14), 0, 0))
    export("atm.glb")


def vault_door():
    """The bank's vault: two metres of steel. Hung on the wall; there's nothing behind it. (Shh.)"""
    reset()
    cyl(1.08, 0.12, (0, 0.06, 1.12), STEEL_D, rot=(R90, 0, 0), verts=64, bevel=0.02)
    cyl(0.96, 0.16, (0, 0.14, 1.12), STEEL, rot=(R90, 0, 0), verts=64, bevel=0.03)
    for k in range(16):
        a = k * math.tau / 16
        cyl(0.036, 0.04, (math.cos(a) * 0.86, 0.235, 1.12 + math.sin(a) * 0.86), CHROME, rot=(R90, 0, 0), verts=12, bevel=0.006)
    cyl(0.6, 0.04, (0, 0.235, 1.12), STEEL_D, rot=(R90, 0, 0), verts=48, bevel=0.01)
    torus(0.36, 0.024, (0, 0.33, 1.12), BRASS, rot=(R90, 0, 0))
    for k in range(5):
        a = k * math.tau / 5 + 0.3
        cyl(0.018, 0.5, (math.cos(a) * 0.22, 0.33, 1.12 + math.sin(a) * 0.22), BRASS, rot=(0, R90 - a, 0), verts=12)
        sphere(0.038, (math.cos(a) * 0.46, 0.33, 1.12 + math.sin(a) * 0.46), BRASS, segs=14, rings=10)
    cyl(0.07, 0.12, (0, 0.31, 1.12), BRASS, rot=(R90, 0, 0), bevel=0.01)
    for z in (0.62, 1.62):
        box((0.3, 0.2, 0.2), (-1.02, 0.16, z), STEEL_D, bevel=0.03)
        cyl(0.05, 0.34, (-1.14, 0.2, z), CHROME)
    export("vault_door.glb")


def flag_stand():
    reset()
    cyl(0.17, 0.05, (0, 0, 0.025), BRASS, bevel=0.012)
    cyl(0.016, 2.1, (0, 0, 1.08), OAK_D, verts=14)
    sphere(0.045, (0, 0, 2.15), BRASS, segs=16, rings=10)
    for (k, c) in enumerate((BLUE, BLUE, SHEET, SHEET, RED, RED, RED)):   # hanging in folds
        cyl(0.075, 1.24 - k * 0.07, (0.04 + k * 0.062, 0.05 * math.cos(k * 2.1), 1.46 - k * 0.012), c, verts=14, r2=0.03, rot=(0, rad(-5), k * 0.55))
    export("flag_stand.glb")


def counter_glass():
    """The bank's counter: brass bars, a lamp, a pen on a chain (the pen's gone)."""
    reset()
    w = 1.7
    box((w, 0.6, 1.02), (0, 0, 0.51), WALNUT, bevel=0.015)
    box((w + 0.06, 0.68, 0.05), (0, 0.02, 1.045), STONE, bevel=0.015)
    for k in range(4):
        box((0.36, 0.02, 0.66), (-0.63 + k * 0.42, 0.305, 0.5), OAK_D, bevel=0.02)
    box((w, 0.05, 0.06), (0, 0.06, 1.72), WALNUT, bevel=0.012)
    for s in (-1, 0, 1):
        box((0.06, 0.06, 0.66), (s * (w / 2 - 0.03), 0.06, 1.39), WALNUT, bevel=0.01)
    for k in range(21):
        x = -w / 2 + 0.08 + k * (w - 0.16) / 20
        if abs(x) < 0.05:
            continue
        gap = 0.2 if 0.28 < abs(x) < 0.56 else 0.0
        cyl(0.009, 0.62 - gap, (x, 0.06, 1.385 + gap / 2), BRASS, verts=8)
    for s in (-1, 1):
        ftext("NEXT" if s < 0 else "CLOSED", (s * 0.42, 0.095, 1.725), 0.045, BRASS, extrude=0.004)
    cyl(0.05, 0.02, (0.7, 0.22, 1.08), BRASS)
    cyl(0.008, 0.18, (0.7, 0.22, 1.17), BRASS, verts=8)
    sphere(0.07, (0.7, 0.26, 1.27), GREEN, scale=(1.5, 0.8, 0.5), segs=18, rings=10)
    for k in range(7):
        sphere(0.007, (-0.2 + k * 0.016, 0.26, 1.078), BRASS, segs=6, rings=4)
    export("counter_glass.glb")


def dino():
    """Movosaurus rex, three metres of him, on his plinth."""
    reset()
    box((3.3, 1.2, 0.28), (0, 0, 0.14), mat("PlinthDark", "#3E4654", 0.5), bevel=0.03)
    box((3.36, 1.26, 0.05), (0, 0, 0.3), BRASS, bevel=0.012)
    box((3.24, 1.14, 0.02), (0, 0, 0.322), mat("PlinthTop", "#5A4632", 0.6), bevel=0.0)
    box((0.7, 0.02, 0.14), (0, 0.615, 0.15), BRASS, bevel=0.008)
    ftext("MOVOSAURUS REX", (0, 0.628, 0.17), 0.05, INK, extrude=0.001)
    ftext("tiny arms. never lifted.", (0, 0.628, 0.115), 0.034, INK, extrude=0.001)
    # the spine: tail, back, neck (head to +x)
    pts = [(-1.55, 1.05), (-1.25, 1.1), (-0.95, 1.2), (-0.65, 1.34), (-0.35, 1.47), (-0.05, 1.56), (0.25, 1.64), (0.5, 1.78), (0.72, 1.98), (0.92, 2.14)]
    fine = []
    for k in range(len(pts) - 1):
        for j in range(4):
            t = j / 4
            fine.append((pts[k][0] + (pts[k + 1][0] - pts[k][0]) * t, pts[k][1] + (pts[k + 1][1] - pts[k][1]) * t))
    for k, (x, z) in enumerate(fine):
        r = 0.03 + 0.045 * min(k / 20, 1.0) * (1.0 if k < 28 else 0.8)
        sphere(r, (x, 0, z), BONE, scale=(0.8, 1.1, 1.0), segs=12, rings=8)
        if k > 6:
            box((0.02, 0.018, r * 2.4), (x, 0, z + r * 1.5), BONE, bevel=0.006, rot=(0, rad(-14), 0))
    # ribs
    for k in range(8):
        x = -0.28 + k * 0.095
        z = 1.5 + (x + 0.3) * 0.28
        r = 0.27 + 0.06 * math.sin(k / 7 * math.pi)
        for s in (-1, 1):
            for j in range(6):
                a0, a1 = rad(18 + j * 25), rad(18 + (j + 1) * 25)
                y0, z0 = math.sin(a0) * r * 0.85, math.cos(a0) * r
                y1, z1 = math.sin(a1) * r * 0.85, math.cos(a1) * r
                l = math.hypot(y1 - y0, z1 - z0)
                cyl(0.014, l + 0.01, (x + j * 0.008, s * (y0 + y1) / 2, z - r + 0.02 + (z0 + z1) / 2), BONE,
                    rot=(-s * (math.atan2(y1 - y0, z1 - z0)), 0, 0), verts=8)
    # the legs, a hip, those arms
    sphere(0.16, (-0.42, 0, 1.36), BONE, scale=(1.2, 1.0, 0.8), segs=16, rings=10)
    for s in (-1, 1):
        y = s * 0.2
        for (x0, z0, x1, z1, r) in ((-0.42, 1.34, -0.14, 0.94, 0.05), (-0.14, 0.94, -0.42, 0.56, 0.04), (-0.42, 0.56, -0.26, 0.36, 0.034)):
            l = math.hypot(x1 - x0, z1 - z0)
            cyl(r, l, ((x0 + x1) / 2, y, (z0 + z1) / 2), BONE, rot=(0, math.atan2(x1 - x0, z1 - z0), 0), verts=12)
            sphere(r * 1.45, (x1, y, z1), BONE, segs=12, rings=8)
        for t in (-0.07, 0.0, 0.07):
            sphere(0.035, (-0.14, y + t, 0.35), BONE, scale=(2.4, 0.7, 0.7), segs=12, rings=8)
        cyl(0.02, 0.2, (0.42, s * 0.16, 1.4), BONE, rot=(0, rad(24), 0), verts=10)
        cyl(0.016, 0.16, (0.48, s * 0.16, 1.27), BONE, rot=(0, rad(-50), 0), verts=10)
        for t in (-0.02, 0.02):
            cyl(0.009, 0.06, (0.4, s * 0.16 + t, 1.2), BONE, rot=(0, rad(20), 0), verts=6)
    # the head: skull, jaw, teeth
    box((0.52, 0.26, 0.17), (1.2, 0, 2.24), BONE, bevel=0.05, rot=(0, rad(8), 0))
    sphere(0.15, (0.99, 0, 2.27), BONE, scale=(1.0, 0.95, 0.95), segs=18, rings=12)
    box((0.46, 0.22, 0.06), (1.17, 0, 2.04), BONE, bevel=0.025, rot=(0, rad(24), 0))
    for s in (-1, 1):
        sphere(0.05, (1.06, s * 0.12, 2.3), INK, scale=(1, 0.5, 1), segs=14, rings=8)
        sphere(0.02, (1.42, s * 0.08, 2.24), INK, scale=(1, 0.6, 1), segs=10, rings=6)
        for k in range(7):
            cyl(0.014, 0.06, (1.05 + k * 0.058, s * 0.105, 2.145 - k * 0.008), WHITE, r2=0.001, rot=(math.pi, 0, 0), verts=8)
            cyl(0.012, 0.05, (1.02 + k * 0.055, s * 0.09, 2.105 - k * 0.022), WHITE, r2=0.001, verts=8)
    # a party hat. (It was his birthday.)
    cyl(0.07, 0.18, (0.98, 0, 2.48), RED, r2=0.002, rot=(0, rad(-10), 0), verts=20)
    sphere(0.022, (0.965, 0, 2.58), YELLOW, segs=10, rings=8)
    export("dino.glb")


def exhibit():
    """A museum case with the oldest known moving box in it."""
    reset()
    box((0.7, 0.7, 0.86), (0, 0, 0.43), STONE, bevel=0.02)
    box((0.76, 0.76, 0.05), (0, 0, 0.875), WALNUT, bevel=0.012)
    glass = mat("CaseGlass", "#CFE6F0", 0.05)
    glass.node_tree.nodes["Principled BSDF"].inputs["Alpha"].default_value = 0.22
    glass.blend_method = "BLEND"
    box((0.6, 0.6, 0.6), (0, 0, 1.2), glass, bevel=0.0)
    for sx in (-1, 1):
        for sy in (-1, 1):
            box((0.018, 0.018, 0.62), (sx * 0.3, sy * 0.3, 1.2), BRASS, bevel=0.003)
    box((0.62, 0.62, 0.018), (0, 0, 1.51), BRASS, bevel=0.004)
    cl = mat("ClayBox", "#C47A4A", 0.9)
    box((0.3, 0.26, 0.2), (0, 0, 1.02), cl, bevel=0.03, rot=(0, 0, rad(18)))
    ftext("THIS\nWAY UP", (0.045, 0.142, 1.02), 0.045, WALNUT, extrude=0.001).rotation_euler = (R90, 0, math.pi + rad(18))
    box((0.4, 0.012, 0.16), (0, 0.356, 0.6), PAPER, bevel=0.004)
    ftext("BOX, c. 3000 BC\ncontents: \"misc.\"", (0, 0.364, 0.6), 0.036, INK, extrude=0.001)
    export("exhibit.glb")


def gears():
    """The clock tower's works: the big wheel, the little ones, the pendulum."""
    reset()
    box((1.5, 0.7, 0.12), (0, 0, 0.06), OAK_D, bevel=0.01)
    for s in (-1, 1):
        for y in (-0.26, 0.26):
            box((0.09, 0.07, 1.9), (s * 0.66, y, 1.05), IRON, bevel=0.01)
        box((0.09, 0.6, 0.09), (s * 0.66, 0, 1.96), IRON, bevel=0.01)
    for y in (-0.26, 0.26):
        box((1.4, 0.06, 0.08), (0, y, 1.96), IRON, bevel=0.01)

    def gear(x, z, r, n, y, m, spokes=5):
        torus(r * 0.86, r * 0.09, (x, y, z), m, rot=(R90, 0, 0))
        for k in range(n):
            a = k * math.tau / n
            box((r * 0.2, 0.06, math.tau * r / n * 0.5), (x + math.cos(a) * r, y, z + math.sin(a) * r), m, bevel=0.006, rot=(0, -a, 0))
        for k in range(spokes):
            a = k * math.tau / spokes
            box((r * 0.8, 0.04, r * 0.1), (x + math.cos(a) * r * 0.42, y, z + math.sin(a) * r * 0.42), m, bevel=0.006, rot=(0, -a, 0))
        cyl(r * 0.16, 0.12, (x, y, z), IRON, rot=(R90, 0, 0), verts=18)

    gear(-0.16, 1.18, 0.5, 26, 0.06, BRASS)
    gear(0.42, 1.55, 0.24, 13, 0.06, RUST, 4)
    gear(0.4, 0.74, 0.3, 16, -0.06, STEEL_D, 4)
    for (x, z) in ((-0.16, 1.18), (0.42, 1.55), (0.4, 0.74)):
        cyl(0.025, 0.62, (x, 0, z), STEEL, rot=(R90, 0, 0), verts=14)
    cyl(0.014, 1.2, (-0.16, 0.3, 1.0), BRASS, rot=(0, rad(9), 0), verts=10)
    cyl(0.13, 0.05, (-0.27, 0.3, 0.42), BRASS, rot=(R90, 0, 0), bevel=0.012)
    export("gears.glb")


# ------------------------------------------------------------------ churches, stations, shops

def altar():
    reset()
    box((1.9, 0.72, 0.9), (0, 0, 0.45), STONE, bevel=0.02)
    box((1.96, 0.78, 0.05), (0, 0, 0.92), SHEET, bevel=0.015)
    box((0.5, 0.012, 0.6), (0, 0.392, 0.64), VELVET, bevel=0.004)
    for k in range(9):
        cyl(0.007, 0.07, (-0.22 + k * 0.055, 0.396, 0.31), BRASS, verts=6)
    box((0.04, 0.012, 0.3), (0, 0.402, 0.68), BRASS, bevel=0.003)
    box((0.2, 0.012, 0.04), (0, 0.402, 0.74), BRASS, bevel=0.003)
    for s in (-1, 1):
        for (x, h) in ((0.45, 0.2), (0.66, 0.28), (0.85, 0.16)):
            lathe([(0.0, 0.0), (0.05, 0.0), (0.02, 0.03), (0.016, 0.08), (0.035, 0.1), (0.0, 0.1)], BRASS, loc=(s * x, -0.08, 0.945), steps=18)
            cyl(0.02, h, (s * x, -0.08, 1.045 + h / 2), SHEET, verts=14)
            sphere(0.013, (s * x, -0.08, 1.065 + h), GLOW, scale=(1, 1, 2.0), segs=10, rings=8)
    box((0.42, 0.3, 0.05), (0, 0.05, 1.0), CHERRY, bevel=0.012, rot=(rad(-12), 0, 0))
    for s in (-1, 1):
        box((0.19, 0.27, 0.02), (s * 0.1, 0.05, 1.032), PAPER, bevel=0.004, rot=(rad(-12), rad(s * 6), 0))
    export("altar.glb")


def organ():
    """The church organ. Two of the pipes are kazoos."""
    reset()
    box((2.3, 0.7, 1.1), (0, 0, 0.55), WALNUT, bevel=0.02)
    box((1.3, 0.34, 0.05), (0, 0.46, 0.76), OAK_D, bevel=0.01)
    for k in range(28):
        box((0.036, 0.15, 0.02), (-0.52 + k * 0.0385, 0.52, 0.8), SHEET, bevel=0.003)
        if k % 7 not in (2, 6):
            box((0.02, 0.09, 0.02), (-0.5 + k * 0.0385, 0.48, 0.817), INK, bevel=0.003)
    for s in (-1, 1):
        for j in range(3):
            for i in range(2):
                cyl(0.018, 0.03, (s * (0.74 + i * 0.09), 0.37, 0.84 + j * 0.08), SHEET, rot=(R90, 0, 0), verts=14)
    box((0.9, 0.3, 0.06), (0, 0.95, 0.46), OAK, bevel=0.015)
    for s in (-1, 1):
        box((0.05, 0.28, 0.44), (s * 0.4, 0.95, 0.22), OAK_D, bevel=0.01)
    n = 17
    for k in range(n):
        x = -1.04 + k * 2.08 / (n - 1)
        h = 1.0 + 0.85 * abs(math.cos(k / (n - 1) * math.pi)) ** 1.4 + (0.35 if k == n // 2 else 0.0)
        r = 0.052 if k % 2 == 0 else 0.042
        cyl(r, h, (x, -0.06 + (0.05 if k % 2 else 0), 1.1 + h / 2), CHROME if k % 2 else BRASS, verts=18)
        box((r * 1.1, 0.02, 0.03), (x, -0.06 + (0.05 if k % 2 else 0) + r * 0.86, 1.24), INK, bevel=0.0)
    box((2.36, 0.76, 0.08), (0, 0, 1.12), OAK_D, bevel=0.015)
    export("organ.glb")


def check_in():
    """An airport check-in desk with a scale that's never on your side."""
    reset()
    m = mat("DeskBlue", "#2C6FB7", 0.45)
    box((1.5, 0.6, 1.0), (0, 0, 0.5), SHEET, bevel=0.03)
    box((1.52, 0.62, 0.14), (0, 0, 0.3), m, bevel=0.012)
    box((1.6, 0.7, 0.05), (0, 0.02, 1.03), STONE, bevel=0.015)
    ftext("CHECK-IN", (0, 0.305, 0.68), 0.14, m, extrude=0.006)
    box((0.42, 0.03, 0.3), (-0.35, -0.12, 1.26), IRON, bevel=0.01)
    box((0.38, 0.032, 0.26), (-0.35, -0.128, 1.26), SCREEN, bevel=0.0)
    cyl(0.03, 0.12, (-0.35, -0.12, 1.09), IRON)
    box((0.62, 0.66, 0.22), (1.12, 0.02, 0.11), IRON, bevel=0.015)
    box((0.54, 0.62, 0.02), (1.12, 0.02, 0.225), STEEL, bevel=0.004)
    for k in range(5):
        cyl(0.02, 0.52, (1.12, -0.22 + k * 0.12, 0.236), STEEL_D, rot=(0, R90, 0), verts=12)
    box((0.3, 0.05, 0.14), (0.62, 0.31, 0.92), IRON, bevel=0.01)
    ftext("TOO MUCH kg", (0.62, 0.338, 0.92), 0.042, GLOW_R, extrude=0.001)
    box((0.22, 0.16, 0.015), (0.2, 0.1, 1.065), PAPER, bevel=0.0, rot=(0, 0, rad(12)))
    export("check_in.glb")


def fruit_stand():
    """Crates of fruit on a slope. One banana has been to 9 Higgins St."""
    reset()
    box((1.7, 0.7, 0.4), (0, -0.05, 0.2), OAK_D, bevel=0.015)
    cols = [("#E2402F", 0.05), ("#FF9B2E", 0.052), ("#7CC24A", 0.048), ("#F4D03F", 0.045), ("#8E3B6E", 0.036), ("#F2A07B", 0.05)]
    rng.seed(12)
    for j in range(2):
        for i in range(3):
            x, y, z = -0.55 + i * 0.55, 0.22 - j * 0.36, 0.5 + j * 0.24
            a = rad(-18)
            box((0.52, 0.34, 0.03), (x, y, z - 0.05), OAK_L, bevel=0.004, rot=(a, 0, 0))
            for s in (-1, 1):
                box((0.02, 0.34, 0.11), (x + s * 0.25, y, z), OAK_L, bevel=0.004, rot=(a, 0, 0))
                box((0.52, 0.02, 0.11), (x, y + s * 0.165, z - s * 0.052), OAK_L, bevel=0.004, rot=(a, 0, 0))
            c, r = cols[j * 3 + i]
            m = mat("Fruit%d" % (j * 3 + i), c, 0.45)
            for p in range(5):
                for q in range(3):
                    fx = x - 0.19 + p * 0.095 + rng.uniform(-0.012, 0.012)
                    fy = y - 0.1 + q * 0.1 + rng.uniform(-0.012, 0.012)
                    sphere(r, (fx, fy, z + 0.02 - (fy - y) * 0.32 + rng.uniform(0, 0.02)), m, segs=12, rings=8)
            box((0.17, 0.012, 0.1), (x, y + 0.185, z + 0.03), PAPER, bevel=0.003, rot=(rad(-10), 0, 0))
            ftext(["99c", "3 for 1", "ripe-ish", "$2", "purple", "fuzzy"][j * 3 + i], (x, y + 0.193, z + 0.03), 0.034, INK, extrude=0.001).rotation_euler = (R90 - rad(10), 0, math.pi)
    box((1.74, 0.05, 0.9), (0, -0.4, 0.45), OAK_D, bevel=0.01)
    export("fruit_stand.glb")


def hat_wall():
    """Coats, a hat and an umbrella on hooks (for a wall by the door)."""
    reset()
    box((0.9, 0.025, 0.14), (0, 0.0125, 0), OAK, bevel=0.008)
    for k in range(4):
        x = -0.33 + k * 0.22
        cyl(0.01, 0.08, (x, 0.055, 0.0), BRASS, rot=(rad(70), 0, 0), verts=10)
        sphere(0.018, (x, 0.093, 0.013), BRASS, segs=12, rings=8)
    for (x, c, h) in ((-0.33, mat("CoatA", "#4A6C8C", 0.95), 0.86), (0.11, mat("CoatB", "#B8473A", 0.95), 0.72)):
        box((0.26, 0.13, h), (x, 0.1, -h / 2 + 0.01), c, bevel=0.055, segments=4)
        for s in (-1, 1):
            box((0.075, 0.09, h * 0.74), (x + s * 0.14, 0.09, -h * 0.4), c, bevel=0.035, segments=4, rot=(0, rad(-s * 5), 0))
        box((0.012, 0.012, h * 0.8), (x, 0.168, -h / 2), SHEET, bevel=0.0)
    lathe([(0.0, 0.0), (0.16, 0.0), (0.16, 0.012), (0.09, 0.02), (0.085, 0.1), (0.0, 0.11)], WALNUT, loc=(-0.11, 0.1, -0.02), steps=28).rotation_euler = (rad(-62), 0, 0)
    cyl(0.03, 0.62, (0.33, 0.09, -0.36), NAVY, r2=0.006, rot=(math.pi, 0, 0), verts=12)
    torus(0.03, 0.007, (0.33, 0.09, -0.02), OAK_D, rot=(R90, 0, 0))
    export("hat_wall.glb")


def shelf_wall():
    """A shelf of somebody's life: books, a cactus, a trophy for second place."""
    reset()
    for (z, off) in ((0.0, 0.0), (-0.42, 0.12)):
        box((0.86, 0.2, 0.028), (off, 0.1, z), OAK, bevel=0.006)
        for s in (-1, 1):
            box((0.02, 0.16, 0.09), (off + s * 0.32, 0.085, z - 0.055), IRON, bevel=0.004)
    cols = ["#B63A32", "#2F6FB0", "#E2B13C", "#2F8F62", "#6E57A3", "#DD7B38"]
    x = -0.4
    for k in range(8):
        t = 0.028 + 0.012 * (k % 3)
        h = 0.18 + 0.03 * ((k * 5) % 4)
        box((t, 0.14, h), (x + t / 2, 0.1, 0.014 + h / 2), mat("Spine%d" % (k % 6), cols[k % 6], 0.7), bevel=0.004)
        x += t + 0.002
    lathe([(0.0, 0.0), (0.045, 0.0), (0.055, 0.08), (0.0, 0.08)], RUST, loc=(0.08, 0.1, 0.014), steps=18)
    sphere(0.045, (0.08, 0.1, 0.15), LEAF, scale=(1, 1, 1.5), segs=14, rings=10)
    sphere(0.014, (0.08, 0.1, 0.222), PINK, segs=10, rings=6)
    lathe([(0.0, 0.0), (0.04, 0.0), (0.04, 0.03), (0.012, 0.05), (0.012, 0.09), (0.05, 0.15), (0.045, 0.2), (0.0, 0.17)], STEEL, loc=(0.28, 0.1, 0.014), steps=20)
    ftext("2nd", (0.28, 0.143, 0.032), 0.024, INK, extrude=0.001)
    box((0.17, 0.02, 0.22), (-0.12, 0.08, -0.29), WALNUT, bevel=0.005, rot=(rad(-8), 0, 0))
    box((0.13, 0.022, 0.18), (-0.12, 0.083, -0.29), mat("PhotoSky", "#8CC4E8", 0.6), bevel=0.0, rot=(rad(-8), 0, 0))
    sphere(0.04, (-0.12, 0.096, -0.31), YELLOW, scale=(1, 0.2, 1), segs=14, rings=8)
    cyl(0.05, 0.12, (0.12, 0.1, -0.345), TEAL, bevel=0.01)
    for k in range(5):
        cyl(0.004, 0.16, (0.12 + 0.012 * (k - 2), 0.1, -0.22), LEAF, rot=(0, rad(9 * (k - 2)), 0), verts=6)
    books(0.38, 0.1, -0.405, 3, 0.17)
    export("shelf_wall.glb")


def pool_table():
    reset()
    w, d = 2.1, 1.15
    felt = mat("Felt", "#2E8B57", 0.98)
    box((w, d, 0.2), (0, 0, 0.72), WALNUT, bevel=0.03)
    box((w - 0.22, d - 0.22, 0.02), (0, 0, 0.822), felt, bevel=0.0)
    for s in (-1, 1):
        box((w, 0.1, 0.05), (0, s * (d / 2 - 0.05), 0.84), OAK_D, bevel=0.018)
        box((0.1, d, 0.05), (s * (w / 2 - 0.05), 0, 0.84), OAK_D, bevel=0.018)
        box((w - 0.3, 0.03, 0.035), (0, s * (d / 2 - 0.115), 0.845), felt, bevel=0.01)
        box((0.03, d - 0.3, 0.035), (s * (w / 2 - 0.115), 0, 0.845), felt, bevel=0.01)
    for x in (-1, 0, 1):
        for s in (-1, 1):
            cyl(0.052, 0.03, (x * (w / 2 - 0.09), s * (d / 2 - 0.09 + (0.02 if x == 0 else 0)), 0.852), INK, verts=20)
    for sx in (-1, 1):
        for sy in (-1, 1):
            lathe([(0.0, 0.0), (0.06, 0.0), (0.045, 0.1), (0.07, 0.4), (0.085, 0.62), (0.0, 0.62)], WALNUT, loc=(sx * 0.85, sy * 0.4, 0), steps=20)
    cols = ["#F4C430", "#2C5FB3", "#C8352B", "#6A3D8F", "#E8762C", "#2E8B4F", "#8C2F39", "#1B1B1F", "#F4C430", "#2C5FB3"]
    k = 0
    for row in range(4):
        for j in range(row + 1):
            sphere(0.029, (0.4 + row * 0.052, (j - row / 2) * 0.06, 0.861), mat("Ball%d" % k, cols[k], 0.1), segs=16, rings=10)
            k += 1
    sphere(0.029, (-0.55, 0.05, 0.861), WHITE, segs=16, rings=10)
    cyl(0.011, 1.35, (-0.5, 0.33, 0.885), OAK_L, rot=(0, R90, rad(-24)), r2=0.006, verts=12)
    export("pool_table.glb")


def tv_flat():
    """A big flat screen on the wall. It's the football. It's always the football."""
    reset()
    box((1.24, 0.05, 0.72), (0, 0.045, 0), INK, bevel=0.012)
    pitch = mat("Pitch", "#3FA34D", 0.4, emit="#2F8F3F")
    pitch.node_tree.nodes["Principled BSDF"].inputs["Emission Strength"].default_value = 0.7
    box((1.18, 0.052, 0.66), (0, 0.047, 0), pitch, bevel=0.0)
    line = mat("PitchLine", "#F4FFF4", 0.4, emit="#E6FFE6")
    line.node_tree.nodes["Principled BSDF"].inputs["Emission Strength"].default_value = 0.7
    box((0.008, 0.054, 0.66), (0, 0.047, 0), line, bevel=0.0)
    torus(0.12, 0.004, (0, 0.074, 0), line, rot=(R90, 0, 0))
    for (x, z, c) in ((-0.3, 0.12, RED), (-0.12, -0.14, RED), (0.22, 0.05, BLUE), (0.38, -0.18, BLUE), (0.1, 0.2, RED)):
        box((0.03, 0.056, 0.055), (x, 0.047, z), c, bevel=0.0)
    box((0.26, 0.056, 0.06), (-0.42, 0.047, 0.27), NAVY, bevel=0.0)
    ftext("MOV 2 - 9 STA", (-0.42, 0.077, 0.27), 0.032, WHITE, extrude=0.001)
    export("tv_flat.glb")


def hose_reel():
    reset()
    box((0.7, 0.05, 0.7), (0, 0.025, 0), RED, bevel=0.012)
    for k in range(5):
        torus(0.26 - k * 0.035, 0.02, (0, 0.09 + k * 0.004, 0), mat("Hose", "#E9DCC0", 0.8), rot=(R90, 0, 0))
    cyl(0.07, 0.16, (0, 0.09, 0), BRASS, rot=(R90, 0, 0))
    cyl(0.022, 0.2, (0.24, 0.12, -0.3), BRASS, r2=0.012, rot=(math.pi, 0, 0))
    ftext("HOSE", (0, 0.055, 0.29), 0.08, WHITE, extrude=0.004)
    export("hose_reel.glb")


def turnout_rack():
    """Firefighters' coats and helmets, ready to go."""
    reset()
    box((1.6, 0.36, 0.05), (0, 0, 1.72), IRON, bevel=0.008)
    box((1.6, 0.05, 0.1), (0, -0.15, 1.5), OAK, bevel=0.008)
    for s in (-1, 1):
        box((0.05, 0.36, 1.72), (s * 0.78, 0, 0.86), IRON, bevel=0.008)
    box((1.55, 0.36, 0.05), (0, 0, 0.3), OAK, bevel=0.01)
    coat = mat("Turnout", "#D9A441", 0.95)
    for k in range(4):
        x = -0.57 + k * 0.38
        box((0.28, 0.17, 0.78), (x, 0.0, 1.06), coat, bevel=0.06, segments=4)
        for s in (-1, 1):
            box((0.08, 0.12, 0.6), (x + s * 0.155, 0.0, 1.1), coat, bevel=0.035, segments=3)
        for z in (0.78, 1.02):
            box((0.285, 0.175, 0.045), (x, 0.0, z), mat("Reflect", "#F2F4E8", 0.3), bevel=0.004)
        sphere(0.12, (x, 0.0, 1.8), RED if k != 2 else YELLOW, scale=(1, 1.25, 0.8), segs=20, rings=12)
        cyl(0.16, 0.014, (x, 0.02, 1.765), RED if k != 2 else YELLOW, verts=26)
        for s in (-1, 1):
            cyl(0.05, 0.26, (x + s * 0.07, 0.02, 0.455), IRON, bevel=0.01)
            box((0.095, 0.17, 0.08), (x + s * 0.07, 0.06, 0.36), IRON, bevel=0.028)
    export("turnout_rack.glb")


def elevator():
    """The lift. It's out of order. It has always been out of order."""
    reset()
    grey = mat("LiftFrame", "#6E7882", 0.35, 0.7)
    for s in (-1, 1):
        box((0.13, 0.1, 2.2), (s * 0.59, 0.05, 1.1), grey, bevel=0.012)
        for k in range(2):
            pass
        box((0.52, 0.03, 2.1), (s * 0.262, 0.03, 1.05), STEEL, bevel=0.004)
        for k in range(4):
            box((0.014, 0.034, 2.0), (s * (0.1 + k * 0.11), 0.032, 1.05), STEEL_D, bevel=0.0)
    box((1.31, 0.1, 0.16), (0, 0.05, 2.2), grey, bevel=0.012)
    # the arrow and the numbers over it, stuck between floors
    box((0.6, 0.03, 0.12), (0, 0.1, 2.2), IRON, bevel=0.006)
    for (k, n) in enumerate("G1234"):
        ftext(n, (0.2 - k * 0.1, 0.118, 2.205), 0.07, GLOW_R if k == 2 else STEEL_D, extrude=0.001)
    # the button. Somebody's worn it away
    box((0.12, 0.03, 0.2), (0.8, 0.015, 1.12), STEEL, bevel=0.006)
    cyl(0.026, 0.02, (0.8, 0.035, 1.15), GLOW_R, rot=(R90, 0, 0), verts=20)
    # tape across it, and the notice
    tape = mat("Tape", "#F4C430", 0.5)
    for (z, a) in ((0.86, 14), (1.5, -11)):
        box((1.2, 0.012, 0.07), (0, 0.062, z), tape, bevel=0.0, rot=(0, rad(a), 0))
        for k in range(7):
            x = -0.5 + k * 0.167
            box((0.05, 0.014, 0.07), (x, 0.063, z - x * math.tan(rad(a))), INK, bevel=0.0, rot=(0, rad(a + 25), 0))
    box((0.44, 0.012, 0.32), (0.02, 0.072, 1.2), PAPER, bevel=0.0, rot=(0, rad(-4), 0))
    ftext("OUT OF ORDER", (0.02, 0.08, 1.28), 0.055, RED, extrude=0.001)
    ftext("back in 5 min", (0.02, 0.08, 1.19), 0.045, INK, extrude=0.001)
    ftext("(since 1987)", (0.02, 0.08, 1.11), 0.036, INK, extrude=0.001)
    export("elevator.glb")


ALL = [elevator, bed, bed_single, wardrobe, nightstand, dresser, basin, bathtub, shower, towel_rail, cooker, prep_table, steel_sink, dining_table,
       dining_chair, stool, booth, jukebox, popcorn, lockers, canteen_table, bunk, rope_post, copier, meeting_table, step_ladder,
       book_trolley, atm, vault_door, flag_stand, counter_glass, dino, exhibit, gears, altar, organ, check_in, fruit_stand, hat_wall,
       shelf_wall, pool_table, tv_flat, hose_reel, turnout_rack]

if __name__ == "__main__":
    only = [s for s in os.environ.get("ONLY", "").split(",") if s]
    for f in ALL:
        if only and f.__name__ not in only:
            continue
        rng.seed(4)
        f()
