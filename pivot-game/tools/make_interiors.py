"""What's behind the wall when the truck goes through it: shop fittings, office furniture,
warehouse racks, a gym, a garage, a cinema, a church, a school, a station hall.

Run (Blender 4.x):
    blender -b --python pivot-game/tools/make_interiors.py
Uses the helpers of make_models.py. Model front is Blender +Y (Godot -Z), the origin is on the
floor under the middle. Each model is joined into one mesh (one draw call per material).
"""
import math
import os
import random
import sys

import bpy

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from make_models import INK, RUBBER, WHITE, WOOD_DARK, box, cyl, export, lathe, mat, reset, sphere, text, torus  # noqa: E402

R90 = math.radians(90)


def ftext(s, loc, size, material, extrude=0.002, align="CENTER"):
    """Upright text facing the model's front (+Y). The viewer's left is +X."""
    return text(s, loc, size, material, rot=(R90, 0, math.pi), extrude=extrude, align=align)


def btext(s, loc, size, material, extrude=0.002, align="CENTER"):
    """Upright text facing the model's back (-Y)."""
    return text(s, loc, size, material, rot=(R90, 0, 0), extrude=extrude, align=align)


def glass(name, rgb, alpha, rough=0.05):
    m = mat(name, rgb, rough, 0.0)
    m.blend_method = "BLEND"
    m.node_tree.nodes["Principled BSDF"].inputs["Alpha"].default_value = alpha
    return m


def done(filename):
    """Everything in the scene joined into one mesh, then exported."""
    objs = [o for o in bpy.context.scene.objects if o.type == "MESH"]
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.object.convert(target="MESH")
    bpy.ops.object.join()
    bpy.context.object.name = filename[:-4]
    export(filename)


def squash(o, sx=1.0, sy=1.0, sz=1.0):
    o.scale = (sx, sy, sz)
    bpy.ops.object.select_all(action="DESELECT")
    o.select_set(True)
    bpy.context.view_layer.objects.active = o
    bpy.ops.object.transform_apply(scale=True)
    return o


def seg(p0, p1, y, thick, material):
    """A marker line on a board (in the XZ plane, at depth y) from p0 to p1 (x, z)."""
    dx, dz = p1[0] - p0[0], p1[1] - p0[1]
    length = math.hypot(dx, dz)
    box((length + thick, 0.002, thick), ((p0[0] + p1[0]) / 2, y, (p0[1] + p1[1]) / 2), material, bevel=0.0,
        rot=(0, math.atan2(-dz, dx), 0))


# ------------------------------------------------------------------ materials

WOOD = mat("Wood", "#A0683D", 0.6)
WOOD_L = mat("WoodLight", "#D9A86C", 0.55)
WOOD_PEW = mat("WoodPew", "#6B4A2F", 0.5)
STONE_TOP = mat("CounterTop", "#ECE6DA", 0.3)
GREY = mat("Graphite", "#3A3F47", 0.45)
GREY_M = mat("DeskMetal", "#5E646E", 0.45, 0.4)
STEEL = mat("Steel", "#C9CED6", 0.3, 0.8)
CHROME = mat("Chrome", "#E7EBEF", 0.15, 1.0)
ALU = mat("Aluminium", "#B8BEC6", 0.35, 0.8)
GOLD = mat("Gold", "#E8B53D", 0.3, 0.9)
KRAFT = mat("Kraft", "#C9965B", 0.85)
TAPE = mat("Tape", "#8C6A3F", 0.5)
CREAM = mat("Cream", "#F6EAD2", 0.6)
PAPER = mat("Paper", "#FFFDF4", 0.9)
PAPER_Y = mat("PaperYellow", "#FFE680", 0.9)
WHITE_M = mat("ShelfWhite", "#EEF1F4", 0.4, 0.2)
PEG = mat("Pegboard", "#D9DEE4", 0.8)
PRICE = mat("PriceStrip", "#FFD23F", 0.5)
RED = mat("Red", "#D62828", 0.45)
RED_TXT = mat("RedText", "#E63946", 0.5)
BLUE = mat("Blue", "#3D7DD8", 0.45)
TEAL = mat("Teal", "#2A9D8F", 0.5)
YELLOW = mat("Yellow", "#FFD23F", 0.5)
LEAF = mat("Leaf", "#3E8E41", 0.6)
TERRACOTTA = mat("Terracotta", "#C8643C", 0.8)
SCREEN = mat("Screen", "#1A2B40", 0.2, emit="#2A4868")
SCREEN_LINE = mat("ScreenLine", "#BFE3FF", 0.3, emit="#6F9CC8")
GREEN_LED = mat("GreenLed", "#1C3A2A", 0.3, emit="#3CE07A")
BULB = mat("Bulb", "#FFF4D6", 0.2, emit="#FFD9A0")
CHALKBOARD = mat("Chalkboard", "#26312C", 0.9)
CHALK = mat("Chalk", "#F4F1EA", 0.9)
CHALK_Y = mat("ChalkYellow", "#FFE680", 0.9)
MIRROR = mat("Mirror", "#DDE6EE", 0.04, 1.0)
LEATHER_R = mat("LeatherRed", "#B5443B", 0.45)
LEATHER_K = mat("LeatherBlack", "#25272C", 0.5)
FABRIC_B = mat("FabricBlue", "#2E5A8C", 0.9)
VELVET = mat("Velvet", "#9B1D2A", 0.95)
RACK_BLUE = mat("RackBlue", "#2E5AAC", 0.45, 0.3)
BEAM = mat("BeamOrange", "#F28C28", 0.45, 0.3)
WIRE = mat("WireDeck", "#9AA3AD", 0.5, 0.6)
PALLET = mat("PalletWood", "#C9A46A", 0.85)
GLASS_T = glass("ClearGlass", "#D3E8F5", 0.12)
BOTTLE_G = glass("BottleGlass", "#9FD3F0", 0.45)
WATER = glass("Water", "#7EC8F0", 0.7)

PROD = [mat("ProdRed", "#E63946", 0.5), mat("ProdBlue", "#3D7DD8", 0.5), mat("ProdYellow", "#FFD23F", 0.5),
        mat("ProdGreen", "#43AA8B", 0.5), mat("ProdPink", "#F26CA7", 0.5), mat("ProdNavy", "#1B1F3B", 0.5)]
LABEL = mat("ProdLabel", "#FFF6E5", 0.6)
JAM = [mat("Jam", "#9B1D2A", 0.25), mat("Honey", "#E0A030", 0.25), mat("Pickles", "#6A8A2A", 0.25)]
CLOTH = [mat("ClothA", "#E63946", 0.9), mat("ClothB", "#3D7DD8", 0.9), mat("ClothC", "#FFD23F", 0.9),
         mat("ClothD", "#2A9D8F", 0.9), mat("ClothE", "#F26CA7", 0.9), mat("ClothF", "#F4F1EA", 0.9),
         mat("ClothG", "#2B2D42", 0.9)]
CRUST = mat("Crust", "#C98A3D", 0.7)
CRUST_D = mat("CrustDark", "#8C5A2B", 0.7)
DOUGH = mat("Dough", "#E8C48A", 0.75)
ICING = [mat("IcingPink", "#F7A1C4", 0.35), mat("IcingChoc", "#5A3420", 0.35), mat("IcingWhite", "#FFF8EE", 0.35)]
SPONGE = mat("Sponge", "#F2D9A0", 0.8)
CHERRY = mat("Cherry", "#C1121F", 0.2)
WICKER = mat("Wicker", "#B98A57", 0.95)


def cup(x, y, z, m=WHITE, coffee=True):
    lathe([(0.0, 0.0), (0.026, 0.0), (0.034, 0.058), (0.03, 0.058), (0.0, 0.05)], m, loc=(x, y, z), steps=16)
    torus(0.014, 0.004, (x + 0.036, y, z + 0.03), m, rot=(R90, 0, 0))
    if coffee:
        cyl(0.029, 0.002, (x, y, z + 0.051), mat("Coffee", "#4A2C17", 0.2), verts=16)


def plant_pot(x, y, z, s=1.0):
    lathe([(0.0, 0.0), (0.05 * s, 0.0), (0.065 * s, 0.11 * s), (0.0, 0.11 * s)], TERRACOTTA, loc=(x, y, z), steps=16)
    for k in range(5):
        a = k * 1.3
        sphere(0.05 * s, (x + math.cos(a) * 0.03 * s, y + math.sin(a) * 0.03 * s, z + (0.15 + 0.03 * (k % 2)) * s), LEAF,
               segs=10, rings=6)


# ------------------------------------------------------------------ products

def product_row(kind, x0, x1, y, z, face=1, hmax=0.34):
    """A row of stock on a shelf from x0 to x1, its labels toward `face` (+1: +Y)."""
    x = x0
    while True:
        if kind == "cereal":
            w, h, d = random.uniform(0.13, 0.19), min(hmax, random.uniform(0.2, 0.29)), 0.07
            if x + w > x1:
                break
            m = random.choice(PROD)
            for k in range(2):
                box((w, d, h), (x + w / 2, y - face * k * (d + 0.004), z + h / 2), m, bevel=0.004)
            box((w * 0.72, 0.002, h * 0.32), (x + w / 2, y + face * (d / 2 + 0.001), z + h * 0.58), LABEL, bevel=0.0)
            x += w + 0.012
        elif kind == "cans":
            r, h = 0.034, 0.11
            if x + 2 * r > x1:
                break
            m = random.choice(PROD)
            for k in range(2):
                cyl(r, h, (x + r, y, z + h / 2 + k * (h + 0.002)), m, verts=12)
                cyl(r + 0.0015, h * 0.45, (x + r, y, z + h / 2 + k * (h + 0.002)), LABEL, verts=12)
            x += 2 * r + 0.008
        elif kind == "bottles":
            if x + 0.075 > x1:
                break
            m = random.choice(PROD)
            lathe([(0.0, 0.0), (0.034, 0.0), (0.036, 0.012), (0.036, 0.15), (0.028, 0.185), (0.013, 0.215),
                   (0.013, 0.24), (0.0, 0.24)], m, loc=(x + 0.037, y, z), steps=12)
            cyl(0.0372, 0.06, (x + 0.037, y, z + 0.09), LABEL, verts=12)
            cyl(0.015, 0.02, (x + 0.037, y, z + 0.25), random.choice(PROD), verts=10)
            x += 0.08
        elif kind == "jars":
            if x + 0.095 > x1:
                break
            cyl(0.044, 0.1, (x + 0.046, y, z + 0.05), random.choice(JAM), verts=14)
            cyl(0.0455, 0.045, (x + 0.046, y, z + 0.05), LABEL, verts=14)
            cyl(0.047, 0.02, (x + 0.046, y, z + 0.11), random.choice(PROD), verts=14)
            x += 0.098
        elif kind == "kraft":
            w, h, d = random.uniform(0.18, 0.32), min(hmax, random.uniform(0.12, 0.28)), random.uniform(0.2, 0.3)
            if x + w > x1:
                break
            cy = y - face * (d / 2 - 0.05)
            box((w, d, h), (x + w / 2, cy, z + h / 2), KRAFT, bevel=0.004)
            box((0.05, d + 0.002, 0.004), (x + w / 2, cy, z + h + 0.001), TAPE, bevel=0.0)
            x += w + 0.015
        elif kind == "paint":
            r, h = 0.075, 0.17
            if x + 2 * r > x1:
                break
            cyl(r, h, (x + r, y - face * 0.03, z + h / 2), STEEL, verts=16)
            cyl(r + 0.0015, h * 0.6, (x + r, y - face * 0.03, z + h * 0.48), random.choice(PROD), verts=16)
            cyl(r * 0.85, 0.006, (x + r, y - face * 0.03, z + h + 0.003), GREY, verts=16)
            x += 2 * r + 0.012
        elif kind == "tape":
            if x + 0.12 > x1:
                break
            m = random.choice(PROD + [KRAFT])
            for k in range(3):
                torus(0.042, 0.018, (x + 0.06, y, z + 0.018 + k * 0.037), m)
            x += 0.125
        elif kind == "boxes":
            w, h = random.uniform(0.1, 0.16), min(hmax, random.uniform(0.1, 0.18))
            if x + w > x1:
                break
            m = random.choice(PROD)
            box((w, 0.12, h), (x + w / 2, y, z + h / 2), m, bevel=0.003)
            box((w * 0.8, 0.002, h * 0.3), (x + w / 2, y + face * 0.061, z + h * 0.6), LABEL, bevel=0.0)
            x += w + 0.01
        else:
            break


def shelf_unit(filename, kinds, seed, sign):
    reset()
    random.seed(seed)
    W, D, H = 1.2, 0.45, 2.0
    for sx in (-1, 1):
        box((0.04, D, H), (sx * (W / 2 - 0.02), 0, H / 2), WHITE_M, bevel=0.006)
    box((W - 0.08, 0.02, H - 0.1), (0, -D / 2 + 0.01, H / 2 + 0.02), PEG, bevel=0.0)
    box((W - 0.08, D - 0.02, 0.12), (0, 0.01, 0.06), WHITE_M, bevel=0.006)
    box((W - 0.08, 0.006, 0.04), (0, 0.2285, 0.085), PRICE, bevel=0.0)
    levels = [0.12, 0.52, 0.92, 1.32, 1.72]
    for i, z in enumerate(levels):
        if i > 0:
            box((W - 0.08, D - 0.04, 0.025), (0, 0.0, z - 0.0125), WHITE_M, bevel=0.004)
            box((W - 0.08, 0.006, 0.04), (0, 0.211, z - 0.012), PRICE, bevel=0.0)
        product_row(random.choice(kinds), -W / 2 + 0.06, W / 2 - 0.06, 0.12, z, 1, hmax=0.33)
    box((0.8, 0.03, 0.16), (0, -0.05, H + 0.1), RED, bevel=0.01)
    ftext(sign, (0, -0.05 + 0.017, H + 0.1), 0.07, CREAM)
    done(filename)


# ------------------------------------------------------------------ shops

def shop_counter():
    reset()
    random.seed(2)
    W, D = 1.8, 0.6
    box((W - 0.06, D - 0.14, 0.08), (0, -0.04, 0.04), GREY, bevel=0.0)
    box((W, D - 0.06, 0.87), (0, -0.03, 0.515), WOOD_L, bevel=0.012)
    n = 12
    for i in range(n):
        x = -W / 2 + 0.09 + i * (W - 0.18) / (n - 1)
        box((0.1, 0.02, 0.66), (x, 0.25, 0.5), WOOD, bevel=0.004)
    box((W + 0.06, D + 0.06, 0.05), (0, 0, 0.975), STONE_TOP, bevel=0.008)
    # the till (the cashier stands at the back, -Y)
    x0 = -0.55
    box((0.44, 0.4, 0.1), (x0, -0.06, 1.05), GREY, bevel=0.012)
    box((0.36, 0.004, 0.006), (x0, -0.262, 1.035), INK, bevel=0.0)
    box((0.3, 0.17, 0.025), (x0, -0.13, 1.112), GREY, bevel=0.006)
    for i in range(4):
        for j in range(3):
            box((0.05, 0.035, 0.014), (x0 - 0.09 + i * 0.06, -0.19 + j * 0.05, 1.13), CREAM, bevel=0.003)
    box((0.04, 0.04, 0.16), (x0, 0.04, 1.18), GREY, bevel=0.005)
    box((0.3, 0.03, 0.2), (x0, 0.04, 1.33), GREY, bevel=0.008)
    box((0.27, 0.004, 0.17), (x0, 0.024, 1.33), SCREEN, bevel=0.0)
    box((0.16, 0.004, 0.05), (x0, 0.056, 1.29), GREEN_LED, bevel=0.0)
    # a card reader, a sign, the tip jar and a bell; the right end stays free for what the shop puts there
    box((0.09, 0.15, 0.03), (-0.2, 0.15, 1.015), INK, bevel=0.008)
    box((0.06, 0.05, 0.004), (-0.2, 0.12, 1.031), SCREEN, bevel=0.0)
    box((0.1, 0.06, 0.01), (-0.2, -0.04, 1.005), INK, bevel=0.0)
    box((0.2, 0.008, 0.13), (-0.2, -0.04, 1.075), PAPER, bevel=0.002)
    ftext("RING FOR\nSERVICE\n(we won't)", (-0.2, -0.0355, 1.075), 0.021, INK, extrude=0.001)
    lathe([(0.0, 0.0), (0.055, 0.0), (0.06, 0.01), (0.06, 0.12), (0.052, 0.14), (0.0, 0.14)], GLASS_T, loc=(0.0, 0.12, 1.0),
          steps=20)
    cyl(0.05, 0.025, (0.0, 0.12, 1.015), GOLD, verts=16)
    box((0.075, 0.003, 0.035), (0.0, 0.1825, 1.07), PAPER, bevel=0.0)
    ftext("TIPS", (0.0, 0.1845, 1.07), 0.022, INK, extrude=0.001)
    cyl(0.05, 0.012, (0.16, 0.18, 1.006), INK, verts=20)
    sphere(0.045, (0.16, 0.18, 1.012), CHROME, scale=(1, 1, 0.8), segs=20, rings=10)
    sphere(0.01, (0.16, 0.18, 1.052), CHROME, segs=10, rings=6)
    done("shop_counter.glb")


def gondola():
    reset()
    random.seed(31)
    W, D, H = 1.8, 0.9, 1.4
    box((W, D, 0.12), (0, 0, 0.06), WHITE_M, bevel=0.006)
    box((W - 0.06, 0.04, H - 0.12), (0, 0, 0.12 + (H - 0.12) / 2), PEG, bevel=0.0)
    for sx in (-1, 1):
        box((0.05, 0.08, H), (sx * (W / 2 - 0.025), 0, H / 2), WHITE_M, bevel=0.005)
    box((W, 0.3, 0.03), (0, 0, H + 0.015), WHITE_M, bevel=0.005)
    for side in (1, -1):
        box((W - 0.06, 0.006, 0.04), (side * 0, side * (D / 2 + 0.003), 0.085), PRICE, bevel=0.0)
        for i, z in enumerate([0.12, 0.55, 0.98]):
            if i:
                box((W - 0.1, D / 2 - 0.04, 0.025), (0, side * (D / 4 + 0.0), z - 0.0125), WHITE_M, bevel=0.004)
                box((W - 0.1, 0.006, 0.04), (0, side * (D / 2 - 0.017), z - 0.012), PRICE, bevel=0.0)
            product_row(random.choice(["cereal", "cans", "bottles", "jars", "boxes"]), -W / 2 + 0.07, W / 2 - 0.07,
                        side * 0.3, z, side, hmax=0.36)
    # the end cap's offer
    cyl(0.012, 0.42, (0, 0, H + 0.24), STEEL, verts=10)
    box((0.95, 0.025, 0.25), (0, 0, H + 0.58), YELLOW, bevel=0.01)
    ftext("BUY ONE\nGET ONE BROKEN", (0, 0.0135, H + 0.58), 0.055, INK)
    btext("BUY ONE\nGET ONE BROKEN", (0, -0.0135, H + 0.58), 0.055, INK)
    done("gondola.glb")


def display_case():
    reset()
    random.seed(5)
    W, D = 1.6, 0.72
    paint = mat("CasePaint", "#F3E6CF", 0.5)
    panel = mat("CasePanel", "#E2CBA6", 0.55)
    box((W - 0.04, D - 0.08, 0.08), (0, -0.02, 0.04), GREY, bevel=0.0)
    box((W, D, 0.72), (0, 0, 0.44), paint, bevel=0.012)
    for x in (-0.52, 0.0, 0.52):
        box((0.44, 0.012, 0.48), (x, D / 2 + 0.004, 0.45), panel, bevel=0.006)
    box((W - 0.06, D - 0.1, 0.02), (0, -0.02, 0.81), WHITE_M, bevel=0.0)
    # glass: sloped front, top, ends, sliding doors at the back
    box((W - 0.04, 0.008, 0.34), (0, 0.28, 0.97), GLASS_T, bevel=0.0, rot=(math.radians(20), 0, 0))
    box((W - 0.04, 0.53, 0.008), (0, -0.045, 1.13), GLASS_T, bevel=0.0)
    for sx in (-1, 1):
        box((0.008, 0.62, 0.32), (sx * (W / 2 - 0.02), -0.01, 0.97), GLASS_T, bevel=0.0)
        box((0.02, 0.02, 0.33), (sx * (W / 2 - 0.02), -0.31, 0.975), STEEL, bevel=0.0)
        box((W / 2 - 0.03, 0.008, 0.28), (sx * W / 4, -0.3, 0.96), GLASS_T, bevel=0.0)
    box((W - 0.02, 0.02, 0.02), (0, 0.222, 1.13), STEEL, bevel=0.0)
    box((W - 0.02, 0.02, 0.02), (0, -0.31, 1.13), STEEL, bevel=0.0)
    # trays of things you shouldn't eat after a crash
    z = 0.82
    for x in (-0.5, 0.0, 0.5):
        for y in (0.13, -0.15):
            box((0.42, 0.22, 0.012), (x, y, z + 0.006), STEEL, bevel=0.003)
    z += 0.012
    for k in range(4):  # croissants
        cx, cy = -0.62 + k * 0.08, 0.13 + (0.04 if k % 2 else -0.04)
        for j, (dx, s) in enumerate([(-0.04, 0.62), (-0.02, 0.85), (0.0, 1.0), (0.02, 0.85), (0.04, 0.62)]):
            sphere(0.026 * s, (cx + dx * 0.6, cy + abs(dx) * 0.6, z + 0.02 * s), CRUST, segs=12, rings=8, rot=(0, 0, 0.6))
    for k in range(6):  # doughnuts
        cx, cy = -0.12 + (k % 3) * 0.12, 0.08 + (k // 3) * 0.1
        torus(0.035, 0.016, (cx, cy, z + 0.016), DOUGH)
        torus(0.035, 0.012, (cx, cy, z + 0.024), ICING[k % 3])
    for k in range(3):  # cake slices
        cx = 0.38 + k * 0.12
        cyl(0.07, 0.05, (cx, 0.13, z + 0.025), SPONGE, verts=3, rot=(0, 0, k * 0.4))
        cyl(0.07, 0.01, (cx, 0.13, z + 0.031), ICING[2], verts=3, rot=(0, 0, k * 0.4))
        cyl(0.071, 0.008, (cx, 0.13, z + 0.054), ICING[0], verts=3, rot=(0, 0, k * 0.4))
        sphere(0.012, (cx, 0.13, z + 0.07), CHERRY, segs=10, rings=6)
    for k in range(6):  # cupcakes
        cx, cy = -0.64 + (k % 3) * 0.12, -0.2 + (k // 3) * 0.1
        lathe([(0.0, 0.0), (0.022, 0.0), (0.03, 0.04), (0.0, 0.04)], mat("CupcakePaper", "#7FB3D5", 0.6), loc=(cx, cy, z),
              steps=14)
        sphere(0.03, (cx, cy, z + 0.05), ICING[k % 3], scale=(1, 1, 0.8), segs=14, rings=8)
        sphere(0.008, (cx, cy, z + 0.078), CHERRY, segs=8, rings=5)
    sphere(0.06, (0.0, -0.15, z + 0.04), CRUST, scale=(1.7, 0.95, 0.7), segs=18, rings=10)  # a loaf, rolls
    for k in range(3):
        box((0.012, 0.07, 0.006), (-0.05 + k * 0.05, -0.15, z + 0.08), CRUST_D, bevel=0.0, rot=(0, 0, 0.5))
    for k in range(3):
        sphere(0.032, (0.12 + (k % 2) * 0.03, -0.2 + k * 0.05, z + 0.025), CRUST, segs=12, rings=8)
    for k in range(3):  # eclairs
        cy = -0.22 + k * 0.07
        cyl(0.018, 0.13, (0.5, cy, z + 0.018), DOUGH, rot=(0, R90, 0), verts=12)
        box((0.11, 0.026, 0.012), (0.5, cy, z + 0.034), ICING[1], bevel=0.005)
    # a cake on top, and today's news
    lathe([(0.0, 0.0), (0.05, 0.0), (0.02, 0.012), (0.015, 0.08), (0.12, 0.09), (0.12, 0.1), (0.0, 0.1)], STEEL,
          loc=(0.45, -0.05, 1.134), steps=24)
    cyl(0.1, 0.09, (0.45, -0.05, 1.28), mat("CakePink", "#F4B6C8", 0.6), verts=28)
    cyl(0.102, 0.015, (0.45, -0.05, 1.33), ICING[2], verts=28)
    for k in range(6):
        a = k * math.tau / 6
        sphere(0.014, (0.45 + math.cos(a) * 0.07, -0.05 + math.sin(a) * 0.07, 1.345), CHERRY, segs=8, rings=5)
    box((0.08, 0.04, 0.01), (-0.45, -0.05, 1.139), INK, bevel=0.0)
    box((0.28, 0.015, 0.18), (-0.45, -0.05, 1.235), CHALKBOARD, bevel=0.004)
    ftext("TODAY:\nCAKE", (-0.45, -0.041, 1.235), 0.045, CHALK, extrude=0.001)
    done("display_case.glb")


def bread_shelf():
    reset()
    random.seed(9)
    W, D, H = 1.4, 0.42, 1.9
    for sx in (-1, 1):
        box((0.05, D, H), (sx * (W / 2 - 0.025), 0, H / 2), WOOD, bevel=0.008)
    box((W - 0.1, 0.02, H - 0.05), (0, -D / 2 + 0.01, H / 2), WOOD_DARK, bevel=0.0)
    for i, z in enumerate([0.08, 0.52, 0.96, 1.4]):
        box((W - 0.1, D - 0.03, 0.03), (0, 0.01, z), WOOD_L, bevel=0.004)
        for k, x in enumerate((-0.43, 0.0, 0.43)):
            if i == 3 and k == 2:
                continue
            box((0.38, 0.3, 0.1), (x, 0.03, z + 0.065), WICKER, bevel=0.01)
            box((0.4, 0.32, 0.02), (x, 0.03, z + 0.115), CRUST_D, bevel=0.005)
            kind = (i + k) % 3
            if kind == 0:  # round loaves
                for j in range(2):
                    sphere(0.075, (x - 0.08 + j * 0.16, 0.03, z + 0.13), CRUST, scale=(1.15, 1, 0.7), segs=16, rings=10)
                    box((0.1, 0.01, 0.006), (x - 0.08 + j * 0.16, 0.03, z + 0.183), CRUST_D, bevel=0.0, rot=(0, 0, 0.6))
            elif kind == 1:  # long loaves
                for j in range(2):
                    sphere(0.06, (x, -0.04 + j * 0.13, z + 0.13), CRUST, scale=(2.4, 0.95, 0.65), segs=16, rings=10)
                    for s in range(3):
                        box((0.012, 0.08, 0.005), (x - 0.06 + s * 0.06, -0.04 + j * 0.13, z + 0.168), CRUST_D,
                            bevel=0.0, rot=(0, 0, 0.6))
            else:  # rolls
                for j in range(6):
                    sphere(0.04, (x - 0.1 + (j % 3) * 0.1, -0.03 + (j // 3) * 0.12, z + 0.135), DOUGH if j % 2 else CRUST,
                           segs=12, rings=8)
    # baguettes standing in a tall basket at the top
    cyl(0.12, 0.3, (0.43, 0.03, 1.565), WICKER, verts=16)
    for k in range(5):
        a = k * 1.3
        cyl(0.028, 0.62, (0.43 + math.cos(a) * 0.05, 0.03 + math.sin(a) * 0.05, 1.75), CRUST,
            rot=(math.sin(a) * 0.15, -math.cos(a) * 0.15, 0), verts=10)
    box((0.55, 0.02, 0.24), (0, 0.0, H + 0.14), CHALKBOARD, bevel=0.006)
    ftext("FRESH(ISH)", (0, 0.0115, H + 0.14), 0.06, CHALK, extrude=0.001)
    done("bread_shelf.glb")


def coffee_machine():
    reset()
    brushed = mat("BrushedSteel", "#D5DAE0", 0.28, 0.85)
    box((0.6, 0.42, 0.34), (0, 0, 0.21), brushed, bevel=0.02)
    box((0.62, 0.44, 0.02), (0, 0, 0.39), STEEL, bevel=0.005)
    for i in range(4):
        cup(-0.18 + i * 0.12, -0.05, 0.4, coffee=False)
    box((0.62, 0.34, 0.04), (0, 0.05, 0.02), GREY, bevel=0.005)
    box((0.5, 0.14, 0.03), (0, 0.27, 0.035), STEEL, bevel=0.004)
    box((0.48, 0.12, 0.004), (0, 0.27, 0.052), INK, bevel=0.0)
    for x in (-0.13, 0.13):
        cyl(0.035, 0.05, (x, 0.24, 0.27), CHROME, verts=16)
        cyl(0.04, 0.03, (x, 0.24, 0.235), INK, verts=16)
        box((0.025, 0.13, 0.025), (x, 0.33, 0.235), INK, bevel=0.008)
    cup(-0.13, 0.26, 0.055)
    cyl(0.006, 0.18, (0.26, 0.245, 0.2), CHROME, rot=(0.2, 0, 0), verts=8)
    cyl(0.035, 0.01, (0, 0.215, 0.33), CHROME, rot=(R90, 0, 0), verts=20)
    cyl(0.03, 0.003, (0, 0.221, 0.33), WHITE, rot=(R90, 0, 0), verts=20)
    box((0.002, 0.002, 0.026), (0.006, 0.223, 0.34), RED, bevel=0.0, rot=(0, 0.5, 0))
    ftext("ESPRESSO-ISH", (0, 0.212, 0.13), 0.028, INK, extrude=0.001)
    done("coffee_machine.glb")


def cafe_table():
    reset()
    marble = mat("Marble", "#F2EFEA", 0.2)
    black = mat("BlackMetal", "#23252A", 0.4, 0.6)
    cyl(0.36, 0.035, (0, 0, 0.742), marble, verts=40)
    cyl(0.035, 0.7, (0, 0, 0.375), black, verts=16)
    cyl(0.24, 0.025, (0, 0, 0.0125), black, verts=32)
    lathe([(0.0, 0.0), (0.025, 0.0), (0.027, 0.06), (0.02, 0.07), (0.0, 0.07)], GLASS_T, loc=(0.12, 0.05, 0.76), steps=14)
    cyl(0.021, 0.02, (0.12, 0.05, 0.835), CHROME, verts=12)
    lathe([(0.0, 0.0), (0.02, 0.0), (0.03, 0.03), (0.008, 0.1), (0.011, 0.12), (0.0, 0.12)], BLUE, loc=(-0.1, -0.06, 0.76),
          steps=14)
    cyl(0.003, 0.14, (-0.1, -0.06, 0.92), LEAF, verts=6)
    sphere(0.024, (-0.1, -0.06, 0.995), mat("Flower", "#FF5A6E", 0.6), scale=(1, 1, 0.7), segs=12, rings=8)
    done("cafe_table.glb")


def cafe_chair():
    reset()
    black = mat("BlackMetal", "#23252A", 0.4, 0.6)
    cyl(0.21, 0.035, (0, 0.02, 0.46), WOOD_L, verts=28)
    for sx in (-1, 1):
        for sy in (-1, 1):
            cyl(0.012, 0.47, (sx * 0.15, sy * 0.14 + 0.01, 0.225), black, rot=(sy * 0.12, -sx * 0.12, 0), verts=8)
    torus(0.165, 0.007, (0, 0.01, 0.2), black)
    for sx in (-1, 1):
        cyl(0.012, 0.46, (sx * 0.14, -0.17, 0.68), black, rot=(0.15, 0, 0), verts=8)
    for k in range(7):
        a = -0.6 + k * 0.2
        box((0.065, 0.02, 0.1), (0.2 * math.sin(a), -0.2 * math.cos(a) - 0.01, 0.86), WOOD_L, bevel=0.004, rot=(0, 0, a))
    done("cafe_chair.glb")


def chalk_board(filename, W, Hh, title, lines, title_size=0.09, line_size=0.05):
    """A blackboard on the wall: its back on the wall (y = 0), its bottom at z = 0."""
    reset()
    box((W, 0.03, Hh), (0, 0.015, Hh / 2), CHALKBOARD, bevel=0.0)
    for z in (-0.02, Hh + 0.02):
        box((W + 0.08, 0.045, 0.04), (0, 0.0225, z), WOOD, bevel=0.006)
    for sx in (-1, 1):
        box((0.04, 0.045, Hh + 0.08), (sx * (W / 2 + 0.02), 0.0225, Hh / 2), WOOD, bevel=0.006)
    ftext(title, (0, 0.032, Hh - 0.12), title_size, CHALK_Y, extrude=0.001)
    for i, (item, price) in enumerate(lines):
        z = Hh - 0.12 - title_size - 0.06 - i * line_size * 2.1
        ftext(item, (W / 2 - 0.08, 0.032, z), line_size, CHALK, extrude=0.001, align="LEFT")
        if price:
            ftext(price, (-W / 2 + 0.08, 0.032, z), line_size, CHALK_Y, extrude=0.001, align="RIGHT")
    done(filename)


# ------------------------------------------------------------------ salon, boutique

def barber_chair():
    reset()
    cyl(0.28, 0.04, (0, 0, 0.02), CHROME, verts=32)
    cyl(0.07, 0.3, (0, 0, 0.19), CHROME, verts=20)
    box((0.4, 0.4, 0.06), (0, 0, 0.36), INK, bevel=0.01)
    box((0.56, 0.56, 0.12), (0, 0.02, 0.45), LEATHER_R, bevel=0.04)
    box((0.52, 0.12, 0.62), (0, -0.27, 0.8), LEATHER_R, bevel=0.04, rot=(math.radians(10), 0, 0))
    cyl(0.012, 0.12, (0, -0.335, 1.13), CHROME, verts=8)
    box((0.3, 0.1, 0.14), (0, -0.345, 1.22), LEATHER_R, bevel=0.03, rot=(math.radians(10), 0, 0))
    for sx in (-1, 1):
        box((0.08, 0.46, 0.06), (sx * 0.32, 0.0, 0.67), LEATHER_R, bevel=0.02)
        box((0.09, 0.47, 0.015), (sx * 0.32, 0.0, 0.632), CHROME, bevel=0.0)
        box((0.03, 0.03, 0.2), (sx * 0.32, 0.18, 0.54), CHROME, bevel=0.0)
        cyl(0.01, 0.3, (sx * 0.15, 0.37, 0.3), CHROME, rot=(0.7, 0, 0), verts=8)
    box((0.42, 0.1, 0.025), (0, 0.47, 0.19), CHROME, bevel=0.005, rot=(-0.3, 0, 0))
    box((0.12, 0.06, 0.02), (0.22, 0.15, 0.06), CHROME, bevel=0.005)
    done("barber_chair.glb")


def salon_station():
    reset()
    gloss = mat("GlossWhite", "#F4F1EA", 0.3)
    box((1.0, 0.4, 0.8), (0, 0, 0.4), gloss, bevel=0.012)
    for x in (-0.25, 0.25):
        for z in (0.2, 0.56):
            box((0.46, 0.008, 0.3), (x, 0.2 + 0.003, z), mat("GlossGrey", "#E2E4E7", 0.3), bevel=0.004)
            box((0.12, 0.02, 0.015), (x, 0.215, z + 0.1), CHROME, bevel=0.004)
    box((1.04, 0.44, 0.04), (0, 0, 0.82), mat("DarkTop", "#2B2D42", 0.25), bevel=0.006)
    box((0.86, 0.04, 1.06), (0, -0.18, 1.42), WOOD_DARK, bevel=0.01)
    box((0.76, 0.01, 0.96), (0, -0.155, 1.42), MIRROR, bevel=0.0)
    for sx in (-1, 1):
        for k in range(4):
            sphere(0.028, (sx * 0.4, -0.15, 1.04 + k * 0.25), BULB, segs=12, rings=8)
    # bottles, a spray, scissors, a comb, a hair dryer
    lathe([(0.0, 0.0), (0.03, 0.0), (0.032, 0.16), (0.012, 0.19), (0.0, 0.19)], PROD[4], loc=(-0.38, 0.0, 0.84), steps=12)
    lathe([(0.0, 0.0), (0.028, 0.0), (0.03, 0.13), (0.012, 0.16), (0.0, 0.16)], PROD[1], loc=(-0.3, 0.04, 0.84), steps=12)
    lathe([(0.0, 0.0), (0.035, 0.0), (0.035, 0.15), (0.015, 0.17), (0.0, 0.17)], BOTTLE_G, loc=(-0.2, -0.02, 0.84), steps=12)
    box((0.03, 0.05, 0.05), (-0.2, 0.0, 1.04), GREY, bevel=0.008)
    for r in (0.4, -0.4):
        box((0.012, 0.16, 0.004), (0.05, 0.08, 0.844), CHROME, bevel=0.0, rot=(0, 0, r))
    for dx in (-0.03, 0.03):
        torus(0.018, 0.004, (0.05 + dx, 0.0, 0.845), INK)
    box((0.2, 0.025, 0.006), (0.22, 0.12, 0.843), INK, bevel=0.0, rot=(0, 0, 0.2))
    cyl(0.04, 0.17, (0.34, -0.03, 0.9), mat("Dryer", "#F26CA7", 0.4), rot=(0, R90, 0), verts=16)
    cyl(0.025, 0.06, (0.24, -0.03, 0.9), INK, rot=(0, R90, 0), verts=12)
    box((0.035, 0.04, 0.12), (0.36, -0.03, 0.82), INK, bevel=0.01)
    done("salon_station.glb")


def clothes_rack():
    reset()
    random.seed(13)
    W = 1.3
    for sx in (-1, 1):
        cyl(0.015, 1.5, (sx * W / 2, 0, 0.8), CHROME, verts=12)
        cyl(0.015, 0.5, (sx * W / 2, 0, 0.06), CHROME, rot=(R90, 0, 0), verts=12)
        for sy in (-1, 1):
            sphere(0.03, (sx * W / 2, sy * 0.24, 0.03), INK, segs=10, rings=6)
    cyl(0.015, W, (0, 0, 1.55), CHROME, rot=(0, R90, 0), verts=12)
    x = -W / 2 + 0.12
    while x < W / 2 - 0.1:
        m = random.choice(CLOTH)
        h = random.uniform(0.6, 0.95)
        torus(0.022, 0.003, (x, 0, 1.56), CHROME, rot=(0, R90, 0))
        box((0.012, 0.4, 0.015), (x, 0, 1.5), WOOD_L, bevel=0.0)
        box((0.03, 0.42, h), (x, 0, 1.49 - h / 2), m, bevel=0.012)
        for sy in (-1, 1):
            box((0.028, 0.12, 0.3), (x, sy * 0.25, 1.36), m, bevel=0.01, rot=(sy * 0.35, 0, 0))
        x += random.uniform(0.075, 0.11)
    done("clothes_rack.glb")


def mannequin():
    reset()
    skin = mat("Mannequin", "#F1E3D3", 0.35)
    cyl(0.18, 0.03, (0, 0, 0.015), INK, verts=28)
    cyl(0.012, 0.8, (0, 0, 0.42), CHROME, verts=8)
    squash(lathe([(0.0, 0.78), (0.15, 0.8), (0.16, 0.9), (0.13, 1.05), (0.15, 1.2), (0.17, 1.32), (0.12, 1.4), (0.05, 1.44),
                  (0.045, 1.5), (0.0, 1.5)], skin, steps=28), sy=0.65)
    squash(lathe([(0.0, 0.98), (0.142, 1.0), (0.142, 1.05), (0.158, 1.2), (0.178, 1.32), (0.13, 1.385), (0.0, 1.385)],
                 TEAL, steps=28), sy=0.68)
    ftext("FRAGILE", (0, 0.112, 1.19), 0.05, CREAM, extrude=0.002)
    sphere(0.1, (0, 0, 1.6), skin, scale=(0.85, 0.9, 1.1), segs=20, rings=12)
    box((0.16, 0.02, 0.035), (0, 0.092, 1.62), INK, bevel=0.008)
    cyl(0.035, 0.55, (0.21, 0, 1.08), skin, rot=(0, -0.12, 0), verts=12)
    sphere(0.04, (0.245, 0, 0.8), skin, segs=10, rings=6)
    cyl(0.035, 0.5, (-0.24, 0, 1.5), skin, rot=(0, -0.5, 0), verts=12)
    sphere(0.045, (-0.36, 0, 1.72), skin, segs=10, rings=6)
    done("mannequin.glb")


# ------------------------------------------------------------------ office

def office_desk():
    reset()
    random.seed(21)
    W, D = 1.5, 0.75
    top = mat("Laminate", "#E9E4DA", 0.35)
    box((W, D, 0.035), (0, 0, 0.735), top, bevel=0.006)
    for sx in (-1, 1):
        box((0.04, D - 0.08, 0.72), (sx * (W / 2 - 0.05), 0, 0.36), GREY_M, bevel=0.005)
    box((W - 0.14, 0.02, 0.38), (0, -D / 2 + 0.08, 0.52), GREY_M, bevel=0.0)
    box((0.42, 0.6, 0.6), (W / 2 - 0.3, -0.04, 0.31), GREY_M, bevel=0.008)
    for k in range(3):
        box((0.4, 0.005, 0.004), (W / 2 - 0.3, 0.2625, 0.21 + k * 0.18), INK, bevel=0.0)
        box((0.12, 0.015, 0.015), (W / 2 - 0.3, 0.27, 0.16 + k * 0.18), STEEL, bevel=0.004)
    # the screen, showing a spreadsheet nobody understands
    box((0.24, 0.18, 0.015), (0, -0.18, 0.76), GREY, bevel=0.004)
    box((0.05, 0.03, 0.26), (0, -0.21, 0.88), GREY, bevel=0.004)
    box((0.58, 0.035, 0.36), (0, -0.19, 1.04), INK, bevel=0.008)
    box((0.55, 0.004, 0.33), (0, -0.17, 1.04), SCREEN, bevel=0.0)
    for k in range(6):
        box((0.48, 0.002, 0.012), (0, -0.167, 0.93 + k * 0.042), SCREEN_LINE, bevel=0.0)
    box((0.06, 0.004, 0.06), (0.25, -0.168, 1.19), PAPER_Y, bevel=0.0, rot=(0, 0.1, 0))
    box((0.44, 0.15, 0.02), (0, 0.08, 0.762), GREY, bevel=0.005)
    for k in range(3):
        box((0.4, 0.03, 0.006), (0, 0.035 + k * 0.04, 0.774), mat("Keys", "#6E7480", 0.5), bevel=0.0)
    sphere(0.03, (0.3, 0.1, 0.765), GREY, scale=(0.7, 1.1, 0.45), segs=12, rings=8)
    cup(-0.45, 0.08, 0.7525, mat("MugRed", "#D62828", 0.3))
    for k in range(3):
        box((0.21, 0.297, 0.003), (-0.42 + k * 0.01, -0.16, 0.755 + k * 0.004), PAPER, bevel=0.0, rot=(0, 0, 0.2 + k * 0.1))
    plant_pot(0.6, -0.25, 0.7525)
    done("office_desk.glb")


def office_chair():
    reset()
    for k in range(5):
        a = k * math.tau / 5 + 0.3
        box((0.3, 0.05, 0.035), (0.15 * math.cos(a), 0.15 * math.sin(a), 0.08), INK, rot=(0, 0, a), bevel=0.01)
        cyl(0.025, 0.03, (0.29 * math.cos(a), 0.29 * math.sin(a), 0.03), INK, rot=(R90, 0, a), verts=12)
    cyl(0.03, 0.3, (0, 0, 0.26), CHROME, verts=12)
    box((0.5, 0.48, 0.08), (0, 0.02, 0.46), FABRIC_B, bevel=0.035)
    box((0.06, 0.06, 0.24), (0, -0.25, 0.56), INK, bevel=0.005)
    box((0.46, 0.08, 0.56), (0, -0.27, 0.86), FABRIC_B, bevel=0.035, rot=(0.12, 0, 0))
    for sx in (-1, 1):
        box((0.03, 0.03, 0.2), (sx * 0.25, 0.0, 0.56), INK, bevel=0.0)
        box((0.07, 0.26, 0.03), (sx * 0.25, 0.02, 0.67), INK, bevel=0.01)
    done("office_chair.glb")


def water_cooler():
    reset()
    body = mat("CoolerWhite", "#F2F2EE", 0.35)
    box((0.32, 0.32, 1.0), (0, 0, 0.5), body, bevel=0.02)
    box((0.22, 0.06, 0.2), (0, 0.14, 0.86), GREY, bevel=0.01)
    box((0.03, 0.04, 0.04), (-0.05, 0.18, 0.9), RED, bevel=0.005)
    box((0.03, 0.04, 0.04), (0.05, 0.18, 0.9), BLUE, bevel=0.005)
    box((0.2, 0.08, 0.02), (0, 0.18, 0.77), GREY, bevel=0.004)
    lathe([(0.0, 1.0), (0.05, 1.0), (0.05, 1.04), (0.14, 1.08), (0.145, 1.3), (0.14, 1.42), (0.1, 1.46), (0.0, 1.46)],
          BOTTLE_G, steps=24)
    lathe([(0.0, 1.03), (0.13, 1.09), (0.135, 1.33), (0.0, 1.33)], WATER, steps=24)
    cyl(0.04, 0.26, (0.2, 0, 0.62), PAPER, verts=14)
    for z in (0.5, 0.74):
        torus(0.043, 0.006, (0.2, 0, z), STEEL)
    done("water_cooler.glb")


def filing_cabinet():
    reset()
    random.seed(41)
    body = mat("FileGrey", "#8E98A3", 0.45, 0.5)
    front = mat("FileGreyLight", "#A3ADB7", 0.4, 0.5)
    folders = [mat("FolderA", "#E9C46A", 0.8), mat("FolderB", "#7FB3D5", 0.8), mat("FolderC", "#F4A6A6", 0.8)]
    box((0.47, 0.62, 1.32), (0, 0, 0.66), body, bevel=0.008)
    for k in range(4):
        z = 0.2 + k * 0.32
        dy = 0.2 if k == 1 else 0.0
        box((0.43, 0.02, 0.28), (0, 0.31 + dy, z), front, bevel=0.006)
        box((0.14, 0.02, 0.025), (0, 0.33 + dy, z + 0.05), CHROME, bevel=0.005)
        box((0.08, 0.004, 0.035), (0, 0.322 + dy, z + 0.1), PAPER, bevel=0.0)
        if dy:
            box((0.41, 0.2, 0.015), (0, 0.31 + dy / 2, z - 0.12), body, bevel=0.0)
            for sx in (-1, 1):
                box((0.01, 0.2, 0.22), (sx * 0.2, 0.31 + dy / 2, z - 0.02), body, bevel=0.0)
            for i in range(6):
                box((0.37, 0.012, 0.25), (0, 0.24 + i * 0.03, z), random.choice(folders), bevel=0.002,
                    rot=(random.uniform(-0.1, 0.1), 0, 0))
    box((0.3, 0.38, 0.05), (0, 0, 1.345), GREY, bevel=0.004)
    for k in range(4):
        box((0.21, 0.297, 0.004), (0.0, 0.0, 1.355 + k * 0.006), PAPER, bevel=0.0, rot=(0, 0, k * 0.08))
    done("filing_cabinet.glb")


def whiteboard():
    reset()
    W = 1.5
    face = mat("WhiteBoard", "#FBFBF8", 0.15)
    marker_b = mat("MarkerBlue", "#2E5AAC", 0.5)
    for sx in (-1, 1):
        box((0.04, 0.04, 1.75), (sx * (W / 2 + 0.03), 0, 0.92), ALU, bevel=0.006)
        box((0.06, 0.55, 0.04), (sx * (W / 2 + 0.03), 0, 0.08), ALU, bevel=0.006)
        for sy in (-1, 1):
            sphere(0.03, (sx * (W / 2 + 0.03), sy * 0.25, 0.03), INK, segs=10, rings=6)
    box((W + 0.04, 0.035, 0.95), (0, 0, 1.3), ALU, bevel=0.008)
    box((W - 0.02, 0.004, 0.89), (0, 0.018, 1.3), face, bevel=0.0)
    box((W - 0.02, 0.004, 0.89), (0, -0.018, 1.3), face, bevel=0.0)
    box((W * 0.7, 0.06, 0.02), (0, 0.045, 0.84), ALU, bevel=0.004)
    for k, m in enumerate((marker_b, RED, mat("MarkerGreen", "#2DA44E", 0.5))):
        cyl(0.009, 0.12, (-0.2 + k * 0.15, 0.05, 0.86), m, rot=(0, R90, 0), verts=8)
    y = 0.0215
    ftext("THE PLAN", (0.38, y, 1.62), 0.07, marker_b, extrude=0.001)
    ftext("1. lift\n2. ???\n3. profit", (0.66, y, 1.3), 0.055, marker_b, extrude=0.001, align="LEFT")
    seg((-0.2, 1.07), (-0.2, 1.55), y, 0.008, INK)
    seg((-0.2, 1.07), (-0.72, 1.07), y, 0.008, INK)
    pts = [(-0.23, 1.45), (-0.34, 1.38), (-0.44, 1.42), (-0.56, 1.22), (-0.68, 1.1)]
    for a, b in zip(pts, pts[1:]):
        seg(a, b, y, 0.012, RED)
    ftext("PROFITS", (-0.46, y, 1.62), 0.05, RED, extrude=0.001)
    done("whiteboard.glb")


# ------------------------------------------------------------------ warehouse, garage

def pallet(x, y, z, w=1.2, d=0.95):
    for k in range(5):
        box((w, 0.13, 0.02), (x, y - d / 2 + 0.065 + k * (d - 0.13) / 4, z + 0.13), PALLET, bevel=0.003)
    for sy in (-1, 0, 1):
        box((w, 0.1, 0.1), (x, y + sy * (d / 2 - 0.05), z + 0.07), PALLET, bevel=0.004)
    for sx in (-1, 0, 1):
        box((0.12, d, 0.02), (x + sx * (w / 2 - 0.06), y, z + 0.01), PALLET, bevel=0.0)


def load(x, y, z, w, d, hmax):
    """Boxes stacked on a pallet; some of them say what everybody ignores."""
    layers = random.randint(1, max(1, int(hmax / 0.3)))
    for layer in range(layers):
        bh = min(0.3, hmax / layers - 0.01)
        for i in range(2):
            for j in range(2):
                if random.random() < 0.15 and layer == layers - 1:
                    continue
                bw, bd = w / 2 - 0.03, d / 2 - 0.03
                cx = x - w / 4 + i * w / 2
                cy = y - d / 4 + j * d / 2
                cz = z + layer * (bh + 0.005) + bh / 2
                box((bw, bd, bh), (cx, cy, cz), KRAFT, bevel=0.006, rot=(0, 0, random.uniform(-0.04, 0.04)))
                box((0.06, bd + 0.002, bh + 0.002), (cx, cy, cz), TAPE, bevel=0.0)
                if j == 1 and random.random() < 0.45:
                    ftext("FRAGILE", (cx, cy + bd / 2 + 0.002, cz), 0.045, RED_TXT, extrude=0.001)


def pallet_rack():
    reset()
    random.seed(17)
    W, D, H = 2.7, 1.0, 2.9
    for sx in (-1, 1):
        px = sx * (W / 2 - 0.04)
        for sy in (-1, 1):
            box((0.08, 0.07, H), (px, sy * (D / 2 - 0.035), H / 2), RACK_BLUE, bevel=0.004)
        for k in range(5):
            z0 = 0.2 + k * 0.52
            box((0.025, 0.93, 0.03), (px, 0, z0), RACK_BLUE, bevel=0.0)
            box((0.025, 1.05, 0.03), (px, 0, z0 + 0.26), RACK_BLUE, bevel=0.0, rot=(0.49 if k % 2 else -0.49, 0, 0))
    for z in (0.12, 1.1, 2.08):
        for sy in (-1, 1):
            box((W - 0.08, 0.05, 0.11), (0, sy * (D / 2 - 0.035), z), BEAM, bevel=0.004)
        box((W - 0.12, D - 0.1, 0.02), (0, 0, z + 0.065), WIRE, bevel=0.0)
        for x in (-0.66, 0.66):
            if z > 2.0 and x > 0 and random.random() < 0.5:
                continue
            pallet(x, 0, z + 0.075, w=1.15, d=0.9)
            load(x, 0, z + 0.235, 1.1, 0.86, 0.72 if z < 2.0 else 0.6)
    for x, lbl in ((-0.66, "A-01"), (0.66, "A-02")):
        box((0.22, 0.006, 0.08), (x, D / 2 - 0.007, 0.12), YELLOW, bevel=0.0)
        ftext(lbl, (x, D / 2 - 0.003, 0.12), 0.045, INK, extrude=0.001)
    done("pallet_rack.glb")


def oil_drum():
    reset()
    blue = mat("DrumBlue", "#2E5AAC", 0.45, 0.4)
    cyl(0.29, 0.88, (0, 0, 0.44), blue, verts=32)
    for z in (0.015, 0.3, 0.58, 0.865):
        torus(0.292, 0.012, (0, 0, z), blue)
    cyl(0.2915, 0.18, (0, 0, 0.44), YELLOW, verts=32)
    cyl(0.03, 0.015, (0.15, 0.05, 0.885), GREY, verts=12)
    box((0.1, 0.004, 0.1), (0, 0.292, 0.66), mat("Hazard", "#FF7A1A", 0.5), bevel=0.0, rot=(0, 0.785, 0))
    done("oil_drum.glb")


def tyre_stack():
    reset()
    random.seed(3)
    for k in range(4):
        squash(torus(0.24, 0.105, (random.uniform(-0.03, 0.03), random.uniform(-0.03, 0.03), 0.0), RUBBER), sz=0.95)
        bpy.context.object.location.z = 0.1 + k * 0.2
    done("tyre_stack.glb")


def tool_chest():
    reset()
    red = mat("ToolRed", "#C1272D", 0.35, 0.3)
    W, D, H = 0.8, 0.5, 1.05
    box((W, D, H - 0.1), (0, 0, 0.1 + (H - 0.1) / 2), red, bevel=0.01)
    for sx in (-1, 1):
        for sy in (-1, 1):
            cyl(0.04, 0.03, (sx * 0.33, sy * 0.19, 0.045), INK, rot=(0, R90, 0), verts=14)
            box((0.05, 0.05, 0.04), (sx * 0.33, sy * 0.19, 0.09), STEEL, bevel=0.0)
    z = 0.14
    for h in (0.08, 0.08, 0.08, 0.1, 0.1, 0.14, 0.18):
        box((W - 0.04, 0.003, 0.006), (0, D / 2 + 0.0015, z), INK, bevel=0.0)
        box((W - 0.16, 0.02, 0.012), (0, D / 2 + 0.012, z + h - 0.025), CHROME, bevel=0.003)
        z += h
    box((W, D, 0.01), (0, 0, H + 0.005), RUBBER, bevel=0.0)
    box((0.45, 0.22, 0.16), (-0.1, 0, H + 0.09), red, bevel=0.01)
    box((0.22, 0.02, 0.02), (-0.1, 0, H + 0.21), INK, bevel=0.005)
    for dx in (-0.1, 0.1):
        box((0.02, 0.02, 0.05), (-0.1 + dx, 0, H + 0.185), INK, bevel=0.0)
    box((0.22, 0.03, 0.01), (0.25, 0.12, H + 0.015), CHROME, bevel=0.003, rot=(0, 0, 0.3))
    torus(0.022, 0.007, (0.355, 0.155, H + 0.016), CHROME)
    cyl(0.013, 0.09, (0.22, -0.12, H + 0.02), YELLOW, rot=(0, R90, -0.4), verts=10)
    cyl(0.004, 0.11, (0.31, -0.16, H + 0.02), CHROME, rot=(0, R90, -0.4), verts=6)
    cyl(0.012, 0.4, (W / 2 + 0.05, 0, 0.8), CHROME, rot=(R90, 0, 0), verts=10)
    for sy in (-1, 1):
        box((0.06, 0.02, 0.02), (W / 2 + 0.025, sy * 0.18, 0.8), CHROME, bevel=0.0)
    done("tool_chest.glb")


# ------------------------------------------------------------------ gym

def weight_bench():
    reset()
    dark = mat("GymSteel", "#30343B", 0.4, 0.6)
    plate = [mat("PlateRed", "#C1272D", 0.6), mat("PlateBlue", "#2E5AAC", 0.6)]
    box((0.3, 1.2, 0.1), (0, -0.05, 0.45), LEATHER_K, bevel=0.03)
    box((0.06, 1.0, 0.05), (0, -0.05, 0.375), dark, bevel=0.0)
    for y in (0.4, -0.5):
        box((0.05, 0.05, 0.38), (0, y, 0.2), dark, bevel=0.0)
        box((0.5, 0.05, 0.04), (0, y, 0.02), dark, bevel=0.005)
    for sx in (-1, 1):
        box((0.05, 0.05, 1.15), (sx * 0.55, -0.62, 0.575), dark, bevel=0.0)
        box((0.06, 0.09, 0.04), (sx * 0.55, -0.57, 1.05), INK, bevel=0.005)
        box((0.05, 0.5, 0.04), (sx * 0.55, -0.62, 0.02), dark, bevel=0.005)
    cyl(0.014, 1.9, (0, -0.56, 1.1), CHROME, rot=(0, R90, 0), verts=12)
    for sx in (-1, 1):
        cyl(0.22, 0.05, (sx * 0.74, -0.56, 1.1), plate[0], rot=(0, R90, 0), verts=28)
        cyl(0.17, 0.04, (sx * 0.8, -0.56, 1.1), plate[1], rot=(0, R90, 0), verts=24)
        cyl(0.03, 0.03, (sx * 0.84, -0.56, 1.1), CHROME, rot=(0, R90, 0), verts=12)
    done("weight_bench.glb")


def dumbbell_rack():
    reset()
    dark = mat("GymSteel", "#30343B", 0.4, 0.6)
    W = 1.4
    for sx in (-1, 1):
        box((0.05, 0.45, 0.04), (sx * W / 2, 0, 0.02), dark, bevel=0.005)
        box((0.05, 0.05, 0.75), (sx * W / 2, -0.12, 0.375), dark, bevel=0.0)
        box((0.05, 0.05, 0.42), (sx * W / 2, 0.12, 0.21), dark, bevel=0.0)
    for z, y in ((0.42, 0.06), (0.76, -0.1)):
        box((W + 0.05, 0.26, 0.03), (0, y, z), dark, bevel=0.004)
        for k in range(5):
            x = -W / 2 + 0.16 + k * 0.27
            r = 0.045 + 0.006 * k + (0.0 if z < 0.5 else -0.01)
            cyl(0.016, 0.16, (x, y, z + 0.015 + r), CHROME, rot=(R90, 0, 0), verts=10)
            for s in (-1, 1):
                cyl(r, 0.06, (x, y + s * 0.1, z + 0.015 + r), RUBBER, rot=(R90, 0, 0), verts=6)
    done("dumbbell_rack.glb")


# ------------------------------------------------------------------ machines

def drinks_fridge():
    reset()
    random.seed(23)
    W, D, H = 0.75, 0.7, 2.0
    body = mat("FridgeRed", "#D62828", 0.35, 0.2)
    glow = mat("FridgeGlow", "#EAF6FF", 0.5, emit="#5D7C92")
    for sx in (-1, 1):
        box((0.04, D, H), (sx * (W / 2 - 0.02), 0, H / 2), body, bevel=0.006)
    box((W, D, 0.28), (0, 0, H - 0.14), body, bevel=0.006)
    box((W, D, 0.12), (0, 0, 0.06), body, bevel=0.006)
    box((W - 0.08, 0.03, H - 0.4), (0, -D / 2 + 0.015, 0.12 + (H - 0.4) / 2), glow, bevel=0.0)
    box((W - 0.1, 0.01, 0.2), (0, D / 2 + 0.006, H - 0.14), mat("SignWhite", "#FFF8EE", 0.4, emit="#6E6A62"), bevel=0.0)
    ftext("ICE COLD", (0, D / 2 + 0.013, H - 0.14), 0.075, RED_TXT, extrude=0.002)
    for i, z in enumerate((0.13, 0.5, 0.87, 1.24)):
        box((W - 0.08, D - 0.1, 0.012), (0, -0.02, z), WIRE, bevel=0.0)
        kind = "bottles" if i % 2 == 0 else "cans"
        product_row(kind, -W / 2 + 0.06, W / 2 - 0.06, 0.16, z + 0.006, 1, hmax=0.32)
        product_row(kind, -W / 2 + 0.06, W / 2 - 0.06, -0.06, z + 0.006, 1, hmax=0.32)
    box((W - 0.06, 0.012, H - 0.42), (0, D / 2 - 0.01, 0.12 + (H - 0.4) / 2), GLASS_T, bevel=0.0)
    for sx in (-1, 1):
        box((0.035, 0.03, H - 0.4), (sx * (W / 2 - 0.04), D / 2 - 0.005, 0.12 + (H - 0.4) / 2), GREY, bevel=0.0)
    for z in (0.135, H - 0.295):
        box((W - 0.06, 0.03, 0.035), (0, D / 2 - 0.005, z), GREY, bevel=0.0)
    box((0.025, 0.04, 0.5), (W / 2 - 0.08, D / 2 + 0.025, 1.0), CHROME, bevel=0.005)
    done("drinks_fridge.glb")


def vending_machine():
    reset()
    random.seed(29)
    W, D, H = 0.9, 0.8, 1.9
    body = mat("VendBlue", "#2E5AAC", 0.35, 0.2)
    inner = mat("VendInner", "#1B1F2A", 0.6)
    # the cabinet is a shell: the snacks stand in a lit recess behind the glass
    bay, back, front = 0.26, D / 2 - 0.28, D / 2 - 0.02
    box((W, back + D / 2, H), (0, (back - D / 2) / 2, H / 2), body, bevel=0.0)
    box((W, bay, 0.4), (0, (back + front) / 2, 0.2), body, bevel=0.0)
    box((W, bay, H - 1.7), (0, (back + front) / 2, (H + 1.7) / 2), body, bevel=0.0)
    box((0.03, bay, 1.3), (-0.435, (back + front) / 2, 1.05), body, bevel=0.0)
    box((0.29, bay, 1.3), (0.305, (back + front) / 2, 1.05), body, bevel=0.0)
    box((0.58, 0.004, 1.3), (-0.13, back + 0.003, 1.05), inner, bevel=0.0)
    box((0.56, 0.03, 0.02), (-0.13, front - 0.03, 1.688), mat("VendLight", "#FFF8E8", 0.4, emit="#FFF3DC"), bevel=0.0)
    for r in range(5):
        z = 0.43 + r * 0.25
        box((0.58, bay - 0.05, 0.012), (-0.13, back + (bay - 0.05) / 2, z), STEEL, bevel=0.0)
        box((0.58, 0.008, 0.035), (-0.13, front - 0.045, z), LABEL, bevel=0.0)
        for k in range(4):
            x = -0.35 + k * 0.147
            m = random.choice(PROD)
            for q in range(2):
                box((0.115, 0.03, 0.155), (x, front - 0.085 - q * 0.075, z + 0.088), m, bevel=0.012, segments=1)
            box((0.075, 0.002, 0.05), (x, front - 0.0685, z + 0.1), LABEL, bevel=0.0)
            for q in range(2):
                torus(0.045, 0.0035, (x, front - 0.06 - q * 0.075, z + 0.055), STEEL, rot=(R90, 0, 0))
    box((0.58, 0.01, 1.3), (-0.13, D / 2 + 0.005, 1.05), GLASS_T, bevel=0.0)
    box((0.2, 0.012, 0.08), (0.32, D / 2 - 0.012, 1.45), GREEN_LED, bevel=0.0)
    for i in range(3):
        for j in range(4):
            box((0.045, 0.012, 0.035), (0.27 + i * 0.05, D / 2 - 0.012, 1.3 - j * 0.05), STEEL, bevel=0.003)
    box((0.03, 0.012, 0.08), (0.32, D / 2 - 0.012, 1.0), INK, bevel=0.0)
    box((0.58, 0.02, 0.18), (-0.13, D / 2 - 0.01, 0.24), INK, bevel=0.005)
    box((W, 0.04, 0.2), (0, D / 2 - 0.01, H - 0.12), YELLOW, bevel=0.006)
    ftext("SNAX", (0, D / 2 + 0.012, H - 0.12), 0.12, INK, extrude=0.003)
    done("vending_machine.glb")


# ------------------------------------------------------------------ school, cinema, church, station

def school_desk():
    reset()
    green = mat("SchoolGreen", "#3E7D5A", 0.45, 0.4)
    plastic = mat("SchoolPlastic", "#3D7DD8", 0.4)
    box((0.7, 0.5, 0.03), (0, 0, 0.72), WOOD_L, bevel=0.006)
    for sx in (-1, 1):
        for sy in (-1, 1):
            cyl(0.015, 0.7, (sx * 0.31, sy * 0.21, 0.355), green, verts=8)
    box((0.62, 0.35, 0.015), (0, -0.03, 0.58), green, bevel=0.0)
    box((0.2, 0.15, 0.025), (0.12, 0.04, 0.75), PROD[0], bevel=0.004)
    cyl(0.004, 0.17, (-0.15, 0.1, 0.742), YELLOW, rot=(0, R90, 0.4), verts=6)
    box((0.38, 0.36, 0.02), (0, 0.45, 0.43), plastic, bevel=0.008)
    box((0.38, 0.02, 0.25), (0, 0.63, 0.66), plastic, bevel=0.008, rot=(-0.1, 0, 0))
    for sx in (-1, 1):
        for sy in (0.3, 0.6):
            cyl(0.011, 0.43, (sx * 0.17, sy, 0.215), green, verts=8)
        cyl(0.011, 0.3, (sx * 0.17, 0.62, 0.58), green, verts=8)
    done("school_desk.glb")


def cinema_seats():
    reset()
    shell = mat("SeatShell", "#2B2D42", 0.5)
    for k in range(3):
        x = (k - 1) * 0.58
        box((0.5, 0.5, 0.12), (x, 0.05, 0.44), VELVET, bevel=0.04)
        box((0.52, 0.14, 0.62), (x, -0.22, 0.8), VELVET, bevel=0.04, rot=(0.12, 0, 0))
        box((0.54, 0.04, 0.66), (x, -0.31, 0.78), shell, bevel=0.01, rot=(0.12, 0, 0))
    for k in range(4):
        x = (k - 1.5) * 0.58
        box((0.07, 0.5, 0.06), (x, 0.0, 0.66), INK, bevel=0.02)
        box((0.06, 0.4, 0.62), (x, -0.02, 0.33), shell, bevel=0.01)
        torus(0.035, 0.008, (x, 0.2, 0.695), INK)
    lathe([(0.0, 0.0), (0.06, 0.0), (0.08, 0.18), (0.0, 0.18)], RED, loc=(0.58, 0.1, 0.5), steps=16)
    for k in range(9):
        a = k * 0.7
        sphere(0.025, (0.58 + math.cos(a) * 0.04, 0.1 + math.sin(a) * 0.04, 0.69 + 0.01 * (k % 3)), CREAM, segs=8, rings=5)
    done("cinema_seats.glb")


def pew():
    reset()
    L = 2.4
    box((L, 0.42, 0.05), (0, 0.04, 0.45), WOOD_PEW, bevel=0.01)
    box((L, 0.05, 0.5), (0, -0.17, 0.75), WOOD_PEW, bevel=0.01, rot=(0.1, 0, 0))
    for sx in (-1, 1):
        box((0.06, 0.5, 0.95), (sx * (L / 2 - 0.03), -0.02, 0.475), WOOD_PEW, bevel=0.015)
        cyl(0.25, 0.06, (sx * (L / 2 - 0.03), -0.02, 0.95), WOOD_PEW, rot=(0, R90, 0), verts=24)
    box((L - 0.2, 0.1, 0.04), (0, -0.26, 0.6), WOOD_PEW, bevel=0.005)
    for k, x in enumerate((-0.7, -0.5, 0.3, 0.8)):
        box((0.15, 0.06, 0.2), (x, -0.26, 0.72), PROD[k % 2 * 5], bevel=0.005)
    done("pew.glb")


def pane(pts, y, material, lead=0.016, thick=0.012):
    """A flat piece of coloured glass, (x, z) round its edge, with a line of lead round it."""
    def slab(ring, y0, m):
        me = bpy.data.meshes.new("Pane")
        n = len(ring)
        area = sum(ring[i][0] * ring[(i + 1) % n][1] - ring[(i + 1) % n][0] * ring[i][1] for i in range(n))
        ring = ring if area < 0 else ring[::-1]          # (its face looks to the front, +Y)
        me.from_pydata([(x, y0, z) for x, z in ring], [], [tuple(range(n))])
        me.materials.append(m)
        ob = bpy.data.objects.new("Pane", me)
        bpy.context.collection.objects.link(ob)
        return ob
    cx, cz = sum(p[0] for p in pts) / len(pts), sum(p[1] for p in pts) / len(pts)
    if lead > 0.0:
        big = []
        for x, z in pts:
            r = max(1e-4, math.hypot(x - cx, z - cz))
            big.append((x + (x - cx) / r * lead, z + (z - cz) / r * lead))
        slab(big, y, INK)
    slab(pts, y + thick * 0.4, material)


def stained_window(load="couch", words="LIFT WITH THY LEGS", name="stained_window", seed=9):
    """St. Bernard of the Bent Back, patron of movers, carrying a couch (or worse) to heaven (second floor, no lift).
    Hangs on the wall: its back at y = 0, its bottom at z = 0."""
    reset()
    W, H = 1.24, 2.5

    def glow(name, rgb, k=0.75):
        m = mat("Stained" + name, rgb, 0.25, 0.0, rgb)
        m.node_tree.nodes["Principled BSDF"].inputs["Emission Strength"].default_value = k
        return m
    BLUES = [glow("Blue%d" % i, c) for i, c in enumerate(("#2456A6", "#2F74C9", "#4A9BDB", "#1E3F86"))]
    GREENS = [glow("Green%d" % i, c) for i, c in enumerate(("#2E8B57", "#4DAF6A"))]
    GOLD, RED, DEEP, SKIN, OVERALL, CREAM = glow("Gold", "#FFC93C", 1.0), glow("Red", "#D3222A"), glow("Deep", "#8E1420"), glow("Skin", "#E9B58C"), glow("Teal", "#1FA79B"), glow("Cream", "#FFF1CF", 0.9)
    rng = random.Random(seed)
    spring = H - W * 0.86

    def half(z):                       # how wide the pointed arch is up there
        if z <= spring:
            return W / 2
        r = W * 1.0
        return max(0.0, math.sqrt(max(0.0, r * r - (z - spring) ** 2)) - r + W / 2)
    outline = [(-W / 2, 0.0), (W / 2, 0.0)] + [(half(spring + (H - spring) * k / 12), spring + (H - spring) * k / 12) for k in range(13)]
    outline += [(-x, z) for x, z in outline[:1:-1]]
    big = [((x * 1.11), z * 1.035 - 0.05) for x, z in outline]
    STONE = mat("StoneTrim", "#CFC6B4", 0.9)
    pane(big, 0.03, STONE, lead=0.0)
    # its frame stands out from the wall
    for i, (a, b) in enumerate(zip(big, big[1:] + big[:1])):
        d = math.hypot(b[0] - a[0], b[1] - a[1])
        if d < 1e-3:
            continue
        box((d + 0.05, 0.10 + 0.006 * (i % 2), 0.07 + 0.006 * (i % 2)), ((a[0] + b[0]) / 2, 0.05, (a[1] + b[1]) / 2), STONE, rot=(0, -math.atan2(b[1] - a[1], b[0] - a[0]), 0), bevel=0.0)
    pane(outline, 0.040, INK, lead=0.0)
    # lozenges behind it all
    s = 0.155
    for i in range(-5, 6):
        for k in range(0, 18):
            x, z = i * s + (k % 2) * s / 2, 0.02 + k * s * 0.9
            pts = [(x, z - s * 0.84), (x + s * 0.46, z), (x, z + s * 0.84), (x - s * 0.46, z)]
            pts = [(max(-half(max(q, 0.0)) + 0.012, min(half(max(q, 0.0)) - 0.012, p)), max(0.012, min(H - 0.03, q))) for p, q in pts]
            ar = abs(sum(pts[a][0] * pts[(a + 1) % 4][1] - pts[(a + 1) % 4][0] * pts[a][1] for a in range(4))) / 2
            if ar > 0.0012 and half(max(0.0, z)) > abs(x) - 0.05:
                pane(pts, 0.046, rng.choice(GREENS if z < 0.42 else BLUES), lead=0.0)
    ring = lambda cx, cz, r, n=20, a0=0.0: [(cx + r * math.cos(a0 + math.tau * i / n), cz + r * math.sin(a0 + math.tau * i / n)) for i in range(n)]
    # rays, halo, head
    for i in range(12):
        a = math.tau * (i + 0.5) / 12
        pane([(math.cos(a - 0.07) * 0.2, 1.22 + math.sin(a - 0.07) * 0.2), (math.cos(a) * 0.36, 1.22 + math.sin(a) * 0.36), (math.cos(a + 0.07) * 0.2, 1.22 + math.sin(a + 0.07) * 0.2)], 0.056, GOLD, lead=0.008)
    pane(ring(0, 1.22, 0.205), 0.062, GOLD)
    pane(ring(0, 1.20, 0.115), 0.074, SKIN)
    pane([(-0.125, 1.24), (0.125, 1.24), (0.10, 1.33), (-0.10, 1.33)], 0.082, RED, lead=0.01)      # his cap
    pane([(-0.125, 1.225), (-0.19, 1.225), (-0.19, 1.25), (-0.125, 1.25)], 0.082, RED, lead=0.006)
    for sx in (-1, 1):
        pane(ring(sx * 0.04, 1.205, 0.012, 8), 0.090, INK, lead=0.0)
        pane([(sx * 0.17, 0.98), (sx * 0.09, 1.04), (sx * 0.33, 1.48), (sx * 0.41, 1.44)], 0.070, CREAM, lead=0.012)     # arms up
        pane([(sx * 0.02, 0.18), (sx * 0.17, 0.18), (sx * 0.17, 0.58), (sx * 0.02, 0.58)], 0.070, OVERALL, lead=0.012)
        pane([(sx * 0.01, 0.10), (sx * 0.23, 0.10), (sx * 0.17, 0.18), (sx * 0.02, 0.18)], 0.078, DEEP, lead=0.012)       # boots
    pane([(-0.03, 1.135), (0.03, 1.135), (0.045, 1.15), (-0.045, 1.15)], 0.090, DEEP, lead=0.0)
    pane([(-0.18, 0.58), (0.18, 0.58), (0.19, 1.03), (-0.19, 1.03)], 0.078, OVERALL, lead=0.014)
    pane([(-0.09, 0.72), (0.09, 0.72), (0.09, 0.90), (-0.09, 0.90)], 0.088, GOLD, lead=0.010)
    if load == "couch":
        pane([(-0.40, 1.62), (0.40, 1.62), (0.40, 1.86), (0.34, 1.90), (-0.34, 1.90), (-0.40, 1.86)], 0.070, DEEP)
        for sx in (-1, 1):
            pane([(sx * 0.02, 1.50), (sx * 0.36, 1.50), (sx * 0.36, 1.66), (sx * 0.02, 1.66)], 0.080, RED, lead=0.012)
            pane([(sx * 0.36, 1.48), (sx * 0.47, 1.48), (sx * 0.47, 1.76), (sx * 0.36, 1.76)], 0.084, RED, lead=0.012)
    elif load == "piano":
        WOOD, IVORY = glow("Walnut", "#7A3F1D"), glow("Ivory", "#FFF6DC")
        for sx in (-1, 1):
            pane([(sx * 0.34, 1.46), (sx * 0.43, 1.46), (sx * 0.43, 1.66), (sx * 0.34, 1.66)], 0.070, WOOD, lead=0.012)
        pane([(-0.43, 1.70), (0.43, 1.70), (0.43, 1.98), (0.10, 2.06), (-0.43, 1.98)], 0.070, WOOD)
        pane([(-0.47, 1.58), (0.47, 1.58), (0.47, 1.71), (-0.47, 1.71)], 0.082, IVORY)
        for i in range(-6, 7):
            if i % 7 not in (2, 6):
                pane([(i * 0.066 + 0.012, 1.63), (i * 0.066 + 0.046, 1.63), (i * 0.066 + 0.046, 1.71), (i * 0.066 + 0.012, 1.71)], 0.092, INK, lead=0.0)
        # it plays on by itself
        for x, z in ((-0.30, 2.10), (0.27, 2.12)):
            pane(ring(x, z, 0.035, 12), 0.078, GOLD, lead=0.008)
            pane([(x + 0.022, z), (x + 0.040, z), (x + 0.040, z + 0.13), (x + 0.022, z + 0.13)], 0.078, GOLD, lead=0.006)
    elif load == "fridge":
        ICE, SILVER = glow("Ice", "#CFEFFB"), glow("Silver", "#9FB7C4")
        pane([(-0.26, 1.46), (0.26, 1.46), (0.26, 1.84), (-0.26, 1.84)], 0.072, ICE)
        pane([(-0.26, 1.86), (0.26, 1.86), (0.26, 2.12), (-0.26, 2.12)], 0.072, ICE)
        for z0, z1 in ((1.62, 1.80), (1.90, 2.02)):
            pane([(0.16, z0), (0.20, z0), (0.20, z1), (0.16, z1)], 0.084, SILVER, lead=0.008)
        # (a note is stuck to it, and the milk is on its way out)
        pane([(-0.18, 1.94), (-0.04, 1.93), (-0.03, 2.06), (-0.17, 2.07)], 0.084, GOLD, lead=0.008)
        pane([(-0.44, 1.60), (-0.34, 1.62), (-0.36, 1.78), (-0.46, 1.76)], 0.080, CREAM, lead=0.012)
        pane([(-0.46, 1.76), (-0.36, 1.78), (-0.42, 1.84)], 0.080, RED, lead=0.012)
    pane([(-0.52, 0.24), (0.52, 0.24), (0.56, 0.36), (-0.56, 0.36)], 0.098, CREAM, lead=0.012)
    ftext(words, (0, 0.104, 0.300), 0.085, INK, extrude=0.001)
    done(name + ".glb")


def stained_piano():
    """The Ascension of the Upright Piano."""
    stained_window("piano", "PIVOT AND BE SAVED", "stained_piano", 21)


def stained_fridge():
    """The Miracle of the Fridge (it was still full)."""
    stained_window("fridge", "IT WAS STILL FULL", "stained_fridge", 33)


def hymn_board():
    """What's sung today, on the wall: its back at y = 0, its middle at z = 0."""
    reset()
    box((0.62, 0.035, 0.92), (0, 0.02, 0), WOOD_PEW, bevel=0.01)
    box((0.70, 0.06, 0.06), (0, 0.03, 0.47), WOOD_PEW, bevel=0.012)
    box((0.70, 0.06, 0.05), (0, 0.03, -0.47), WOOD_PEW, bevel=0.012)
    cyl(0.24, 0.05, (0, 0.028, 0.49), WOOD_PEW, rot=(R90, 0, 0), verts=24)
    ftext("HYMNS", (0, 0.055, 0.575), 0.10, PAPER_Y, extrude=0.001)
    for i, s in enumerate(("212", "9", "PIVOT", "404")):
        z = 0.30 - i * 0.2
        box((0.52, 0.02, 0.165), (0, 0.045, z), WHITE, bevel=0.004)
        ftext(s, (0, 0.057, z), 0.13, INK, extrude=0.001)
    done("hymn_board.glb")


def pulpit():
    """Six steps nearer to heaven (two, in fact: the budget)."""
    reset()
    box((1.1, 1.5, 0.22), (0, 0.1, 0.11), mat("StoneTrim", "#CFC6B4", 0.9), bevel=0.02)
    for i in range(6):
        a = math.tau * (i + 0.5) / 6
        if i == 4:
            continue
        box((0.56, 0.07, 1.0), (math.cos(a) * 0.46, math.sin(a) * 0.46, 0.72), WOOD_PEW, rot=(0, 0, a + R90), bevel=0.012)
        box((0.34, 0.02, 0.62), (math.cos(a) * 0.50, math.sin(a) * 0.50, 0.74), mat("PewLight", "#A8733F", 0.55), rot=(0, 0, a + R90), bevel=0.01)
        box((0.64, 0.16, 0.06), (math.cos(a) * 0.47, math.sin(a) * 0.47, 1.25), WOOD_PEW, rot=(0, 0, a + R90), bevel=0.015)
    box((0.5, 0.36, 0.04), (0, 0.42, 1.38), WOOD_PEW, rot=(math.radians(-22), 0, 0), bevel=0.01)
    box((0.36, 0.26, 0.05), (0, 0.43, 1.42), WHITE, rot=(math.radians(-22), 0, 0), bevel=0.01)
    box((0.02, 0.27, 0.052), (0, 0.43, 1.422), mat("Ribbon", "#A3303A", 0.6), rot=(math.radians(-22), 0, 0), bevel=0.0)
    cyl(0.012, 0.32, (0.18, 0.5, 1.5), INK, rot=(math.radians(-20), 0, 0), verts=8)
    sphere(0.035, (0.18, 0.44, 1.66), INK, segs=12, rings=8)
    ftext("PLEASE SILENCE", (0, 0.518, 0.86), 0.07, PAPER_Y, extrude=0.002)
    ftext("YOUR FORKLIFTS", (0, 0.518, 0.74), 0.07, PAPER_Y, extrude=0.002)
    done("pulpit.glb")


def candle_stand():
    """Three tiers of candles, for lost parcels."""
    reset()
    iron = mat("BlackIron", "#2A2B30", 0.5, 0.6)
    flame = mat("CandleFlame", "#FFD27A", 0.4, 0.0, "#FFB347")
    for sx in (-1, 1):
        box((0.03, 0.03, 1.0), (sx * 0.42, -0.14, 0.5), iron, bevel=0.005)
        box((0.03, 0.03, 0.62), (sx * 0.42, 0.2, 0.31), iron, bevel=0.005)
        box((0.03, 0.44, 0.03), (sx * 0.42, 0.03, 0.05), iron, bevel=0.005)
    rng = random.Random(4)
    for r in range(3):
        y, z = 0.2 - r * 0.17, 0.62 + r * 0.17
        box((0.92, 0.13, 0.02), (0, y, z), iron, bevel=0.004)
        for i in range(7):
            x = -0.39 + i * 0.13
            h = rng.uniform(0.04, 0.17)
            cyl(0.026, h, (x, y, z + 0.01 + h / 2), mat("Wax", "#F6EBCF", 0.5), verts=12)
            if rng.random() < 0.8:
                sphere(0.014, (x, y, z + 0.035 + h), flame, scale=(1, 1, 1.9), segs=8, rings=6)
    box((0.5, 0.02, 0.16), (0, 0.27, 0.45), WHITE, bevel=0.006)
    ftext("LOST PARCELS", (0, 0.283, 0.46), 0.05, INK, extrude=0.001)
    ftext("1 CANDLE EACH", (0, 0.283, 0.40), 0.034, INK, extrude=0.001)
    done("candle_stand.glb")


def suitcase():
    reset()
    shell = mat("CaseTeal", "#2A9D8F", 0.35)
    rib = mat("CaseTealDark", "#1E7A6F", 0.4)
    box((0.45, 0.25, 0.62), (0, 0, 0.36), shell, bevel=0.04)
    for z in (0.22, 0.36, 0.5):
        box((0.46, 0.256, 0.015), (0, 0, z), rib, bevel=0.005)
    for sx in (-1, 1):
        cyl(0.01, 0.3, (sx * 0.09, -0.09, 0.8), CHROME, verts=8)
        cyl(0.03, 0.025, (sx * 0.17, -0.09, 0.03), INK, rot=(0, R90, 0), verts=12)
    box((0.22, 0.03, 0.03), (0, -0.09, 0.95), INK, bevel=0.01)
    box((0.14, 0.004, 0.1), (0.08, 0.127, 0.45), PAPER_Y, bevel=0.0)
    ftext("PALM\nISLE", (0.08, 0.13, 0.45), 0.028, RED_TXT, extrude=0.001)
    done("suitcase.glb")


def departure_board():
    """On the wall: its back at y = 0, its bottom at z = 0."""
    reset()
    W, Hh = 2.2, 0.9
    led_y = mat("LedYellow", "#FFD23F", 0.4, emit="#E0A000")
    led_r = mat("LedRed", "#FF5A5A", 0.4, emit="#D02020")
    led_g = mat("LedGreen", "#5AFF8A", 0.4, emit="#20C050")
    box((W, 0.08, Hh), (0, 0.04, Hh / 2), INK, bevel=0.01)
    box((W - 0.1, 0.005, Hh - 0.16), (0, 0.082, Hh / 2 - 0.04), mat("BoardDark", "#11141A", 0.6), bevel=0.0)
    box((W, 0.085, 0.12), (0, 0.0425, Hh - 0.06), YELLOW, bevel=0.005)
    ftext("DEPARTURES", (0, 0.088, Hh - 0.06), 0.07, INK)
    rows = [("09:15", "PALM ISLE", "DELAYED"), ("09:40", "CRATE ISLAND", "CANCELLED"), ("10:05", "CLAMSHELL COVE", "ON TIME?"),
            ("10:30", "YOUR LUGGAGE", "LOST")]
    for i, (t, dest, st) in enumerate(rows):
        z = Hh - 0.22 - i * 0.16
        ftext(t, (W / 2 - 0.08, 0.088, z), 0.065, led_y, extrude=0.001, align="LEFT")
        ftext(dest, (W / 2 - 0.42, 0.088, z), 0.065, led_y, extrude=0.001, align="LEFT")
        ftext(st, (-W / 2 + 0.08, 0.088, z), 0.065, led_g if st == "ON TIME?" else led_r, extrude=0.001, align="RIGHT")
    done("departure_board.glb")


if __name__ == "__main__":
    only = [a for a in sys.argv[sys.argv.index("--") + 1:]] if "--" in sys.argv else []
    makers = {
        "shop_counter": shop_counter,
        "stained_window": stained_window,
        "stained_piano": stained_piano,
        "stained_fridge": stained_fridge,
        "hymn_board": hymn_board,
        "pulpit": pulpit,
        "candle_stand": candle_stand,
        "shop_shelf": lambda: shelf_unit("shop_shelf.glb", ["cereal", "cans", "bottles", "jars", "boxes"], 11, "AISLE 3 1/2"),
        "goods_shelf": lambda: shelf_unit("goods_shelf.glb", ["kraft", "paint", "tape", "boxes"], 12, "MISC."),
        "gondola": gondola,
        "display_case": display_case,
        "bread_shelf": bread_shelf,
        "coffee_machine": coffee_machine,
        "cafe_table": cafe_table,
        "cafe_chair": cafe_chair,
        "menu_cafe": lambda: chalk_board("menu_cafe.glb", 1.2, 0.8, "MENU", [
            ("COFFEE", "3"), ("MORE COFFEE", "5"), ("TEA (why?)", "2"), ("CAKE", "yes"), ("WIFI", "no")]),
        "menu_food": lambda: chalk_board("menu_food.glb", 1.2, 0.8, "TODAY", [
            ("SOUP OF THE DAY", "soup"), ("FISH & CHIPS", "7"), ("CHIPS & FISH", "7"), ("NOODLES", "8"),
            ("MYSTERY BOX", "?")]),
        "blackboard": lambda: chalk_board("blackboard.glb", 2.2, 1.0, "TODAY'S LESSON", [
            ("LIFT WITH YOUR LEGS", ""), ("2 + 2 = 5 (ask the movers)", ""), ("HOMEWORK: none, ever", "")],
            title_size=0.1, line_size=0.07),
        "barber_chair": barber_chair,
        "salon_station": salon_station,
        "clothes_rack": clothes_rack,
        "mannequin": mannequin,
        "office_desk": office_desk,
        "office_chair": office_chair,
        "water_cooler": water_cooler,
        "filing_cabinet": filing_cabinet,
        "whiteboard": whiteboard,
        "pallet_rack": pallet_rack,
        "oil_drum": oil_drum,
        "tyre_stack": tyre_stack,
        "tool_chest": tool_chest,
        "weight_bench": weight_bench,
        "dumbbell_rack": dumbbell_rack,
        "drinks_fridge": drinks_fridge,
        "vending_machine": vending_machine,
        "school_desk": school_desk,
        "cinema_seats": cinema_seats,
        "pew": pew,
        "suitcase": suitcase,
        "departure_board": departure_board,
    }
    for name, f in makers.items():
        if not only or name in only:
            f()
    print("ALL INTERIORS DONE")
