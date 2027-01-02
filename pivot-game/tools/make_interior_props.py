"""Set dressing for the walk-up at 9 Higgins St: the lobby, the stairwell, the corridor and
Mrs. Higgins' flat (Apt 9).

Run (Blender 4.x):
    blender -b --python pivot-game/tools/make_interior_props.py
Model front is Blender +Y (Godot -Z). Floor props have their origin on the floor; wall props
have it on the wall, with the back at y = 0. Ceiling props hang down from z = 0.
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from make_models import INK, METAL, RUBBER, WHITE, box, cyl, export, lathe, mat, reset, sphere, text, torus  # noqa: E402

R90 = math.radians(90)

WOOD = mat("IntWood", "#A0683D", 0.6)
WOOD_D = mat("IntWoodDark", "#6E4429", 0.6)
WOOD_L = mat("IntWoodLight", "#D9A86C", 0.55)
MINT = mat("RetroMint", "#9ED4B8", 0.5)
CREAM = mat("IntCream", "#F6EAD2", 0.6)
TILE = mat("IntTile", "#F4F1EA", 0.3)
GROUT = mat("IntGrout", "#CFC8BA", 0.8)
STEEL = mat("IntSteel", "#C9D0D8", 0.25, 0.9)
BRASS = mat("IntBrass", "#C9A24A", 0.3, 0.85)
RED = mat("IntRed", "#D62828", 0.4)
CHERRY = mat("IntCherry", "#E63946", 0.35)
YELLOW = mat("IntYellow", "#FFD23F", 0.5)
BLUE = mat("IntBlue", "#3FA9F5", 0.45)
PINK = mat("IntPink", "#FF8FC7", 0.6)
NAVY = mat("IntNavy", "#1B1F3B", 0.5)
GREY = mat("IntGrey", "#8D949C", 0.5, 0.4)
DARK = mat("IntDark", "#2B2F36", 0.5, 0.3)
PAPER = mat("IntPaper", "#FFFDF4", 0.9)
GLASS = mat("IntMirror", "#CFE6F2", 0.05, 0.9)
LED_RED = mat("LedRed", "#FF2A2A", 0.3, emit="#FF2A2A")
EXIT_GREEN = mat("ExitGreen", "#0E8F45", 0.4, emit="#0E8F45")
EXIT_GREEN.node_tree.nodes["Principled BSDF"].inputs["Emission Strength"].default_value = 0.5
WARM_GLOW = mat("WarmGlow", "#FFE7B8", 0.4, emit="#FFD89A")
PORCELAIN = mat("Porcelain", "#FBF7EE", 0.2)
LEAF = mat("IntLeaf", "#3E8E41", 0.6)
FABRIC = mat("PramFabric", "#7FB3E8", 0.85)
CUSHION = mat("CatBed", "#C96F5A", 0.95)


def ftext(s, loc, size, material, extrude=0.004, name=None, align="CENTER"):
    """Upright text, readable from the model's front (+Y)."""
    return text(s, loc, size, material, rot=(R90, 0, math.pi), extrude=extrude, name=name, align=align)


def toptext(s, loc, size, material, name=None):
    """Text lying flat on a surface, readable from above with the front at the bottom."""
    return text(s, loc, size, material, rot=(0, 0, 0), extrude=0.002, name=name)


def knob(x, y, z, material=BRASS, r=0.018):
    sphere(r, (x, y, z), material, segs=12, rings=8)


# ------------------------------------------------------------------ Apt 9

def kitchenette():
    """1.75 m of 1970s kitchen: mint cupboards, a sink, two rings, a kettle, tea, cookies."""
    reset()
    w = 1.75
    # base cupboards + drawers
    box((w, 0.58, 0.82), (0, 0, 0.45), MINT, bevel=0.015)
    box((w - 0.04, 0.5, 0.08), (0, -0.02, 0.04), DARK, bevel=0.01)  # toe kick
    for i in range(3):
        x = -w / 2 + w / 6 + i * w / 3
        box((w / 3 - 0.05, 0.02, 0.5), (x, 0.295, 0.36), MINT, bevel=0.012)
        box((w / 3 - 0.05, 0.02, 0.16), (x, 0.295, 0.74), MINT, bevel=0.012)
        box((0.12, 0.02, 0.02), (x, 0.31, 0.75), STEEL, bevel=0.006)
        knob(x + (0.17 if i != 1 else -0.17), 0.31, 0.5, STEEL)
    # worktop
    box((w + 0.04, 0.62, 0.04), (0, 0.01, 0.88), mat("Worktop", "#E9DCC9", 0.45), bevel=0.008)
    # sink on the left
    box((0.46, 0.38, 0.02), (-0.5, 0.02, 0.901), STEEL, bevel=0.006)
    box((0.38, 0.3, 0.02), (-0.5, 0.02, 0.904), mat("SinkHole", "#59606A", 0.3, 0.8), bevel=0.004)
    cyl(0.018, 0.22, (-0.5, -0.2, 1.0), STEEL)
    cyl(0.014, 0.18, (-0.5, -0.12, 1.1), STEEL, rot=(R90, 0, 0))
    for dx in (-0.09, 0.09):
        cyl(0.02, 0.03, (-0.5 + dx, -0.22, 0.92), (RED if dx < 0 else BLUE))
    # stove plate with two rings and knobs on the right
    box((0.52, 0.46, 0.012), (0.5, 0.02, 0.905), DARK, bevel=0.004)
    for (x, y) in ((0.38, 0.1), (0.62, -0.06)):
        torus(0.08, 0.012, (x, y, 0.915), mat("Ring", "#3A3D44", 0.4, 0.6))
    for i in range(4):
        cyl(0.018, 0.025, (0.32 + i * 0.12, 0.31, 0.83), INK, rot=(R90, 0, 0))
    # oven door window + handle + a striped tea towel
    box((0.5, 0.015, 0.28), (0.5, 0.305, 0.38), mat("OvenGlass", "#3B3328", 0.15, 0.3), bevel=0.01)
    cyl(0.012, 0.46, (0.5, 0.34, 0.6), STEEL, rot=(0, R90, 0))
    box((0.2, 0.01, 0.34), (0.42, 0.352, 0.45), PAPER, bevel=0.004)
    for k in range(3):
        box((0.2, 0.012, 0.025), (0.42, 0.354, 0.36 + k * 0.08), RED, bevel=0.0)
    # kettle on the back ring
    lathe([(0.0, 0.0), (0.1, 0.0), (0.11, 0.06), (0.09, 0.16), (0.04, 0.2), (0.0, 0.2)], CHERRY, loc=(0.62, -0.06, 0.92))
    torus(0.06, 0.01, (0.62, -0.06, 1.16), INK, rot=(R90, 0, 0))
    cyl(0.015, 0.12, (0.71, -0.06, 1.0), CHERRY, rot=(0, math.radians(55), 0))
    # tiled splashback (grid of tiles on grout)
    box((w, 0.02, 0.56), (0, -0.3, 1.18), GROUT, bevel=0.0)
    for r in range(4):
        for c in range(12):
            box((w / 12 - 0.012, 0.012, 0.128), (-w / 2 + w / 24 + c * w / 12, -0.285, 0.97 + r * 0.14), TILE, bevel=0.004)
    # wall cupboards
    box((w, 0.34, 0.6), (0, -0.14, 1.85), MINT, bevel=0.015)
    for i in range(3):
        x = -w / 2 + w / 6 + i * w / 3
        box((w / 3 - 0.05, 0.02, 0.54), (x, 0.035, 1.85), MINT, bevel=0.012)
        knob(x + (0.17 if i != 1 else -0.17), 0.05, 1.66, STEEL)
    box((w + 0.04, 0.38, 0.03), (0, -0.13, 2.165), WOOD_L, bevel=0.008)
    # on the worktop: tea tin, cookie jar, a bowl of lemons, a toaster
    cyl(0.06, 0.16, (-0.05, -0.15, 0.98), RED, bevel=0.004)
    ftext("TEA", (-0.05, -0.088, 1.0), 0.04, YELLOW)
    lathe([(0.0, 0.0), (0.09, 0.0), (0.1, 0.12), (0.07, 0.2), (0.0, 0.2)], mat("Jar", "#F2D7B5", 0.3), loc=(0.15, -0.12, 0.9))
    sphere(0.035, (0.15, -0.12, 1.11), WOOD_D, segs=12, rings=8)
    box((0.13, 0.005, 0.05), (0.15, -0.025, 0.99), PAPER, bevel=0.0)
    ftext("COOKIES", (0.15, -0.021, 0.982), 0.022, NAVY)
    lathe([(0.0, 0.0), (0.05, 0.0), (0.12, 0.06), (0.0, 0.06)], mat("Bowl", "#3FA9F5", 0.3), loc=(-0.15, 0.12, 0.9))
    for k in range(3):
        a = k * 2.1
        sphere(0.035, (-0.15 + math.cos(a) * 0.05, 0.12 + math.sin(a) * 0.05, 0.95), YELLOW, scale=(1.25, 1, 1), segs=12, rings=8)
    box((0.22, 0.14, 0.16), (-0.78, -0.12, 0.98), STEEL, bevel=0.04)
    for dy in (-0.035, 0.035):
        box((0.14, 0.025, 0.01), (-0.78, -0.12 + dy, 1.062), DARK, bevel=0.0)
    export("kitchenette.glb")


def cuckoo_clock():
    """Wall clock shaped like a little chalet, with a bird that has opinions."""
    reset()
    box((0.32, 0.14, 0.3), (0, 0.07, 0.0), WOOD, bevel=0.01)
    for s in (-1, 1):
        box((0.24, 0.16, 0.025), (s * 0.095, 0.075, 0.2), WOOD_D, rot=(0, s * math.radians(-35), 0), bevel=0.005)
    cyl(0.085, 0.012, (0, 0.147, 0.0), CREAM, rot=(R90, 0, 0))
    torus(0.085, 0.008, (0, 0.15, 0.0), BRASS, rot=(R90, 0, 0))
    box((0.006, 0.004, 0.06), (0, 0.156, 0.025), INK, bevel=0.0)
    box((0.045, 0.004, 0.006), (0.02, 0.156, 0.0), INK, bevel=0.0)
    box((0.07, 0.02, 0.06), (0, 0.15, 0.13), mat("Hole", "#2A1A10", 0.9), bevel=0.004)
    sphere(0.028, (0, 0.17, 0.13), YELLOW, segs=12, rings=8)
    box((0.02, 0.02, 0.008), (0, 0.2, 0.13), mat("Beak", "#FF7A1A", 0.5), bevel=0.0)
    for s in (-1, 1):  # carved leaves
        sphere(0.04, (s * 0.15, 0.13, -0.16), LEAF, scale=(1.4, 0.3, 0.7), segs=12, rings=8)
    for s in (-1, 1):  # chains + pine-cone weights
        cyl(0.004, 0.42, (s * 0.06, 0.09, -0.36), BRASS, verts=6)
        lathe([(0.0, 0.0), (0.03, 0.03), (0.032, 0.09), (0.0, 0.13)], WOOD_D, loc=(s * 0.06, 0.09, -0.7))
    cyl(0.004, 0.2, (0, 0.09, -0.25), BRASS, verts=6)
    lathe([(0.0, 0.0), (0.05, 0.0), (0.05, 0.012), (0.0, 0.012)], BRASS, loc=(0, 0.09, -0.36))
    export("cuckoo_clock.glb")


def ceiling_fan():
    """Hangs from z = 0. The blades are a separate node ("Blades") so the game can spin them."""
    reset()
    cyl(0.07, 0.03, (0, 0, -0.015), WHITE)
    cyl(0.012, 0.3, (0, 0, -0.17), BRASS)
    cyl(0.1, 0.12, (0, 0, -0.36), BRASS, bevel=0.01)
    lathe([(0.0, 0.0), (0.13, 0.0), (0.1, -0.08), (0.0, -0.1)], WARM_GLOW, loc=(0, 0, -0.42))
    blades = []
    for k in range(4):
        a = k * R90
        b = box((0.6, 0.13, 0.012), (math.cos(a) * 0.42, math.sin(a) * 0.42, -0.33), WOOD,
                rot=(math.radians(10) if k % 2 == 0 else 0, math.radians(10) if k % 2 == 1 else 0, a), bevel=0.004)
        blades.append(b)
        blades.append(box((0.12, 0.05, 0.015), (math.cos(a) * 0.12, math.sin(a) * 0.12, -0.33), BRASS, rot=(0, 0, a), bevel=0.003))
    from make_models import join
    join(blades, "Blades")
    export("ceiling_fan.glb")


def cat_shelf():
    """A wall shelf of porcelain cats. Mrs. Higgins dusts them daily. They watch."""
    reset()
    box((0.8, 0.18, 0.025), (0, 0.09, 0.0), WOOD_L, bevel=0.006)
    for s in (-1, 1):
        box((0.02, 0.12, 0.1), (s * 0.3, 0.06, -0.06), WOOD_D, bevel=0.004)
    for k, (x, c) in enumerate([(-0.28, PORCELAIN), (-0.1, mat("CatGinger", "#F2A65A", 0.3)), (0.08, PORCELAIN), (0.26, mat("CatGrey", "#9AA3AD", 0.3))]):
        h = 0.07 + 0.02 * (k % 2)
        sphere(0.045, (x, 0.1, 0.012 + h * 0.6), c, scale=(1, 0.9, 1.3), segs=14, rings=10)
        sphere(0.032, (x, 0.11, 0.012 + h * 1.35), c, segs=14, rings=10)
        for s in (-1, 1):
            box((0.018, 0.01, 0.03), (x + s * 0.018, 0.11, 0.012 + h * 1.35 + 0.03), c, rot=(0, s * 0.3, 0), bevel=0.003)
        for s in (-1, 1):
            sphere(0.005, (x + s * 0.012, 0.14, 0.012 + h * 1.4), INK, segs=8, rings=6)
    export("cat_shelf.glb")


def mirror_oval():
    reset()
    o = sphere(0.3, (0, 0.02, 0), GLASS, scale=(0.75, 0.05, 1.0), segs=32, rings=16)
    torus(0.3, 0.03, (0, 0.03, 0), BRASS, rot=(R90, 0, 0)).scale = (0.75, 1.0, 1.0)
    sphere(0.05, (0, 0.04, 0.33), BRASS, segs=12, rings=8)
    export("mirror_oval.glb")


def embroidery():
    """An embroidery hoop: BLESS THIS MESS, with flowers."""
    reset()
    cyl(0.2, 0.01, (0, 0.005, 0), PAPER, rot=(R90, 0, 0))
    torus(0.2, 0.012, (0, 0.012, 0), WOOD_L, rot=(R90, 0, 0))
    ftext("BLESS\nTHIS\nMESS", (0, 0.012, 0.01), 0.055, mat("Thread", "#C1272D", 0.9), extrude=0.002)
    for k, c in enumerate([PINK, YELLOW, BLUE]):
        a = math.radians(210 + k * 60)
        sphere(0.018, (math.cos(a) * 0.15, 0.012, math.sin(a) * 0.15), c, scale=(1, 0.3, 1), segs=10, rings=6)
    cyl(0.008, 0.06, (0, 0.012, 0.225), BRASS, rot=(R90, 0, 0))
    export("embroidery.glb")


def wall_calendar():
    """It still says 1997. Nobody has turned the page."""
    reset()
    box((0.34, 0.01, 0.5), (0, 0.005, 0), PAPER, bevel=0.0)
    box((0.3, 0.012, 0.2), (0, 0.006, 0.11), mat("KittenPhoto", "#F2C14E", 0.8), bevel=0.0)
    sphere(0.05, (0, 0.012, 0.1), mat("Kitten", "#F28C28", 0.8), scale=(1, 0.2, 0.9), segs=14, rings=8)
    ftext("MAY 1997", (0, 0.012, -0.015), 0.03, RED, extrude=0.001)
    for r in range(4):
        for c in range(7):
            box((0.03, 0.012, 0.025), (-0.12 + c * 0.04, 0.006, -0.06 - r * 0.04), mat("Grid", "#D8D2C4", 0.9), bevel=0.0)
    cyl(0.006, 0.02, (0, 0.012, 0.25), BRASS, rot=(R90, 0, 0))
    export("wall_calendar.glb")


def cat_bed():
    reset()
    cyl(0.32, 0.06, (0, 0, 0.03), CUSHION, bevel=0.02)
    torus(0.28, 0.07, (0, 0, 0.09), CUSHION)
    cyl(0.22, 0.03, (0, 0, 0.07), mat("CatBedIn", "#F4D9C6", 0.95), bevel=0.01)
    box((0.22, 0.005, 0.05), (0, 0.345, 0.09), PAPER, bevel=0.0, rot=(math.radians(-15), 0, 0))
    ftext("MR. WHISKERS", (0, 0.352, 0.085), 0.024, NAVY, extrude=0.001)
    sphere(0.04, (0.12, -0.1, 0.1), mat("Mouse", "#9AA3AD", 0.8), scale=(1.4, 1, 1), segs=12, rings=8)
    export("cat_bed.glb")


# ------------------------------------------------------------------ lobby

def concierge_desk():
    """The concierge has been back in 5 minutes since 2009."""
    reset()
    box((1.6, 0.6, 0.06), (0, 0, 0.78), WOOD_L, bevel=0.01)       # desk top
    box((1.64, 0.08, 1.1), (0, 0.3, 0.55), WOOD, bevel=0.015)     # raised front
    box((1.7, 0.16, 0.05), (0, 0.27, 1.12), WOOD_D, bevel=0.012)  # counter cap
    for s in (-1, 1):
        box((0.06, 0.6, 0.78), (s * 0.77, 0, 0.39), WOOD, bevel=0.01)
    for k in range(4):  # panel mouldings on the front
        box((0.32, 0.012, 0.6), (-0.57 + k * 0.38, 0.345, 0.5), WOOD_D, bevel=0.006)
    box((0.9, 0.012, 0.12), (0, 0.346, 0.92), BRASS, bevel=0.004)
    ftext("CONCIERGE", (0, 0.354, 0.9), 0.07, NAVY)
    # on the counter: the bell, the tent card, the guest book, a mug
    lathe([(0.0, 0.0), (0.05, 0.0), (0.045, 0.03), (0.03, 0.05), (0.0, 0.055)], BRASS, loc=(-0.45, 0.26, 1.145))
    cyl(0.005, 0.02, (-0.45, 0.26, 1.21), BRASS)
    for s in (-1, 1):
        box((0.26, 0.004, 0.12), (0.25, 0.26 + s * 0.025, 1.2), PAPER, rot=(s * math.radians(12), 0, 0), bevel=0.0)
    ftext("BACK IN\n5 MIN", (0.25, 0.292, 1.205), 0.03, RED, extrude=0.001)
    box((0.36, 0.26, 0.02), (0.35, -0.05, 0.82), PAPER, bevel=0.003)
    box((0.005, 0.26, 0.025), (0.35, -0.05, 0.82), WOOD_D, bevel=0.0)
    lathe([(0.0, 0.0), (0.045, 0.0), (0.045, 0.1), (0.0, 0.1)], WHITE, loc=(-0.3, -0.1, 0.81))
    torus(0.03, 0.008, (-0.35, -0.1, 0.86), WHITE, rot=(R90, 0, 0))
    # desk lamp
    cyl(0.07, 0.02, (-0.6, -0.15, 0.82), DARK)
    cyl(0.01, 0.35, (-0.6, -0.15, 0.99), DARK)
    lathe([(0.0, 0.0), (0.1, 0.0), (0.05, 0.12), (0.0, 0.12)], mat("LampShade", "#2F6B4F", 0.5), loc=(-0.6, -0.15, 1.1))
    # the empty chair behind
    cyl(0.25, 0.06, (0.0, -0.55, 0.5), mat("ChairSeat", "#3A3D44", 0.7), bevel=0.02)
    box((0.42, 0.06, 0.45), (0.0, -0.78, 0.8), mat("ChairBack", "#3A3D44", 0.7), bevel=0.03)
    cyl(0.03, 0.42, (0.0, -0.55, 0.26), STEEL)
    for k in range(5):
        a = k * 2 * math.pi / 5
        box((0.3, 0.04, 0.03), (math.cos(a) * 0.15, -0.55 + math.sin(a) * 0.15, 0.05), DARK, rot=(0, 0, a), bevel=0.01)
    export("concierge_desk.glb")


def stroller():
    """A baby stroller someone parked in the lobby. It is empty. Probably."""
    reset()
    lathe([(0.0, 0.0), (0.3, 0.02), (0.34, 0.18), (0.32, 0.3), (0.0, 0.32)], FABRIC, loc=(0, 0, 0.32)).scale = (0.75, 1.2, 1.0)
    sphere(0.3, (0, -0.2, 0.62), mat("Hood", "#3D5A80", 0.8), scale=(0.8, 0.9, 0.85), segs=24, rings=12)
    for s in (-1, 1):
        cyl(0.012, 0.85, (s * 0.22, 0.42, 0.62), STEEL, rot=(math.radians(-35), 0, 0))
    cyl(0.02, 0.5, (0, 0.66, 0.96), RUBBER, rot=(0, R90, 0))
    for (x, y) in ((-0.24, -0.3), (0.24, -0.3), (-0.24, 0.32), (0.24, 0.32)):
        cyl(0.11, 0.04, (x, y, 0.11), RUBBER, rot=(0, R90, 0))
        cyl(0.05, 0.045, (x, y, 0.11), STEEL, rot=(0, R90, 0))
        cyl(0.01, 0.26, (x, y * 0.6, 0.24), STEEL, rot=(math.radians(30 if y > 0 else -30), 0, 0))
    sphere(0.05, (0.08, 0.0, 0.66), mat("Bear", "#C48A5A", 0.9), segs=12, rings=8)
    export("stroller.glb")


def intercom():
    """The buzzer panel by the street door. Every name is a warning."""
    reset()
    box((0.24, 0.03, 0.4), (0, 0.015, 0), BRASS, bevel=0.008)
    for k in range(5):
        box((0.12, 0.004, 0.004), (0, 0.032, 0.16 - k * 0.01), DARK, bevel=0.0)
    names = ["1B  DRILL GUY", "4B  K. (NO MOVERS)", "9  M. HIGGINS"]
    for k, n in enumerate(names):
        z = 0.06 - k * 0.09
        box((0.15, 0.004, 0.05), (-0.03, 0.032, z), PAPER, bevel=0.0)
        ftext(n, (-0.03, 0.035, z - 0.008), 0.016, NAVY, extrude=0.0008)
        cyl(0.016, 0.014, (0.08, 0.035, z), STEEL, rot=(R90, 0, 0), verts=16)
    export("intercom.glb")


def fuse_box():
    """Grey box, yellow triangle, a sticker that says no. Wall-mounted."""
    reset()
    box((0.5, 0.14, 0.62), (0, 0.07, 0), mat("FuseGrey", "#9AA1A8", 0.5, 0.5), bevel=0.012)
    box((0.46, 0.012, 0.58), (0, 0.145, 0), mat("FuseDoor", "#A9B0B7", 0.45, 0.5), bevel=0.008)
    box((0.02, 0.02, 0.1), (0.2, 0.16, 0), DARK, bevel=0.004)
    tri = mat("Warn", "#FFD23F", 0.5)
    cyl(0.09, 0.006, (0, 0.155, 0.12), tri, rot=(R90, 0, 0), verts=3).rotation_euler = (R90, math.radians(-90), 0)
    ftext("!", (0, 0.16, 0.085), 0.08, INK, extrude=0.002)
    box((0.36, 0.004, 0.1), (0, 0.153, -0.12), PAPER, bevel=0.0)
    ftext("DO NOT TOUCH.\nSERIOUSLY.", (0, 0.156, -0.1), 0.026, RED, extrude=0.001)
    for s in (-1, 1):  # conduits up to the ceiling
        cyl(0.018, 1.2, (s * 0.15, 0.04, 0.9), GREY)
    export("fuse_box.glb")


def exit_sign():
    """A glowing EXIT box with a running man. Origin on the wall, at its top."""
    reset()
    box((0.42, 0.1, 0.18), (0, 0.05, -0.12), WHITE, bevel=0.01)
    # white letters that glow on a green that hardly does: the other way round it's a green blur
    glow = mat("ExitWhite", "#F4FFF6", 0.4, emit="#E6FFEC")
    glow.node_tree.nodes["Principled BSDF"].inputs["Emission Strength"].default_value = 1.1
    box((0.38, 0.012, 0.14), (0, 0.104, -0.12), EXIT_GREEN, bevel=0.004)
    text("EXIT", (0.045, 0.111, -0.121), 0.105, glow, rot=(R90, 0, math.pi), extrude=0.002)
    sphere(0.015, (-0.128, 0.112, -0.078), glow, segs=10, rings=8)
    box((0.018, 0.004, 0.05), (-0.13, 0.112, -0.115), glow, rot=(0, math.radians(20), 0), bevel=0.0)
    box((0.05, 0.004, 0.011), (-0.128, 0.112, -0.103), glow, rot=(0, math.radians(-25), 0), bevel=0.0)
    for s in (-1, 1):
        box((0.013, 0.004, 0.048), (-0.135 + s * 0.015, 0.112, -0.155), glow, rot=(0, s * math.radians(35), 0), bevel=0.0)
    box((0.02, 0.04, 0.02), (0, 0.02, 0.0), STEEL, bevel=0.004)
    export("exit_sign.glb")


def wall_sconce():
    """A brass arm with a warm glass shade. Origin on the wall."""
    reset()
    cyl(0.05, 0.02, (0, 0.01, 0), BRASS, rot=(R90, 0, 0))
    cyl(0.012, 0.16, (0, 0.08, 0.03), BRASS, rot=(math.radians(70), 0, 0))
    lathe([(0.0, 0.0), (0.05, 0.0), (0.09, 0.14), (0.0, 0.14)], WARM_GLOW, loc=(0, 0.16, 0.02))
    export("wall_sconce.glb")


# ------------------------------------------------------------------ corridor

def security_cam():
    """Karen's camera. It's pointed at your truck. It has always been pointed at your truck."""
    reset()
    box((0.1, 0.02, 0.14), (0, 0.01, 0), WHITE, bevel=0.006)
    cyl(0.015, 0.14, (0, 0.08, 0.0), WHITE, rot=(R90, 0, 0))
    b = box((0.12, 0.26, 0.11), (0, 0.22, -0.04), WHITE, rot=(math.radians(-20), 0, 0), bevel=0.02)
    cyl(0.04, 0.04, (0, 0.36, -0.09), INK, rot=(math.radians(70), 0, 0))
    cyl(0.028, 0.01, (0, 0.38, -0.1), mat("Lens", "#1E3A5F", 0.05, 0.6), rot=(math.radians(70), 0, 0))
    sphere(0.012, (0.04, 0.33, -0.03), LED_RED, segs=10, rings=6)
    box((0.1, 0.004, 0.04), (0, 0.24, 0.025), YELLOW, rot=(math.radians(-20), 0, 0), bevel=0.0)
    text("KAREN-CAM", (0, 0.24, 0.03), 0.016, INK, rot=(math.radians(-20), 0, math.pi), extrude=0.0008)
    export("security_cam.glb")


def door_sign_sleep():
    """A cardboard sign taped to 3B."""
    reset()
    box((0.36, 0.006, 0.26), (0, 0.003, 0), mat("Cardboard", "#C9A36B", 0.9), bevel=0.0, rot=(0, math.radians(4), 0))
    ftext("NIGHT SHIFT.\nSLEEPING.\nSHHHHHH.", (0, 0.008, 0.02), 0.03, INK, extrude=0.001)
    for s in (-1, 1):
        box((0.08, 0.004, 0.025), (s * 0.15, 0.009, 0.12), mat("Tape", "#E8E0C8", 0.6), rot=(0, s * 0.6, 0), bevel=0.0)
    export("door_sign_sleep.glb")


if __name__ == "__main__":
    for f in [kitchenette, cuckoo_clock, ceiling_fan, cat_shelf, mirror_oval, embroidery, wall_calendar, cat_bed,
              concierge_desk, stroller, intercom, fuse_box, exit_sign, wall_sconce, security_cam, door_sign_sleep]:
        f()
    print("ALL INTERIOR PROPS DONE")
