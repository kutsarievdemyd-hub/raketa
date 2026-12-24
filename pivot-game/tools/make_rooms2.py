"""More for the rooms behind the town's doors (rooms.gd): what a home, a hotel and a music room
still wanted after make_rooms.py.

Run (Blender 4.x):
    blender -b --python pivot-game/tools/make_rooms2.py
    ONLY=stove,teddy blender -b --python pivot-game/tools/make_rooms2.py
Model front is Blender +Y (Godot -Z), the floor is at z = 0.
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import make_rooms as R  # noqa: E402
from make_models import INK, RUBBER, WHITE, box, cyl, export, lathe, mat, reset, sphere, torus  # noqa: E402
from make_rooms import (BLUE, BRASS, CHERRY, CHROME, CREAM, FOAM, GLOW, GLOW_G, GREEN, IRON, LEAF, LEATHER, NAVY, OAK, OAK_D, OAK_L,  # noqa: E402
                        PAPER, PINK, PORC, R90, RED, SHEET, STEEL, STEEL_D, STONE, TEAL, VELVET, WALNUT, WATER, YELLOW, books, ftext,
                        handle, legs, mug, plate, rad)

rng = R.rng
MINT = mat("RoomMint", "#9ED8C6", 0.45)
MINT_D = mat("RoomMintDark", "#6FB3A0", 0.5)
BRICK = mat("RoomBrick", "#B5573E", 0.85)
BRICK_D = mat("RoomBrickDark", "#9A4532", 0.88)
SOOT = mat("RoomSoot", "#1C1816", 1.0)
EMBER = mat("RoomEmber", "#FF8A2A", 0.6, emit="#FF7A1E")
FLAME = mat("RoomFlame", "#FFD36B", 0.5, emit="#FFC24A")
FUR = mat("RoomFur", "#B9804A", 1.0)
FUR_L = mat("RoomFurLight", "#E6C79A", 1.0)
CANVAS = mat("RoomCanvas", "#F6E8CE", 0.95)
WICKER = mat("RoomWicker", "#C79A5C", 0.9)
SHELL = mat("RoomDrumShell", "#2B6CB0", 0.25, 0.2)


def sink_unit():
    """The low kitchen units: a sink with the washing up in it, drawers, a worktop. It goes under
    a window."""
    reset()
    w, d, h = 1.76, 0.6, 0.9
    box((w, d - 0.06, 0.1), (0, -0.03, 0.05), IRON, bevel=0.0)
    box((w, d, h - 0.14), (0, 0, 0.1 + (h - 0.14) / 2), MINT, bevel=0.01)
    # doors, drawers
    for (x, n) in ((-0.62, 1), (0.0, 0), (0.62, 0)):
        if n:
            for k in range(3):
                z = 0.22 + k * 0.235
                box((0.5, 0.02, 0.21), (x, d / 2 + 0.008, z), CREAM, bevel=0.012)
                handle(x, d / 2 + 0.036, z + 0.05, 0.14, BRASS)
        else:
            box((0.52, 0.02, 0.68), (x, d / 2 + 0.008, 0.46), CREAM, bevel=0.012)
            box((0.38, 0.008, 0.52), (x, d / 2 + 0.02, 0.46), MINT_D, bevel=0.004)
            handle(x - 0.2, d / 2 + 0.036, 0.68, 0.14, BRASS, upright=True)
    # the worktop, with the sink let into it
    top = 0.045
    for (sx, cx, sy, cy) in ((0.72, -0.53, d + 0.04, 0.0), (0.44, 0.67, d + 0.04, 0.0), (0.62, 0.14, 0.12, -0.26), (0.62, 0.14, 0.12, 0.26)):
        box((sx, sy, top), (cx, cy, h - 0.02), OAK, bevel=0.006)
    box((0.6, 0.42, 0.02), (0.14, 0, h - 0.18), STEEL, bevel=0.0)
    for (sx, sy, x, y) in ((0.62, 0.015, 0.14, 0.205), (0.62, 0.015, 0.14, -0.205), (0.015, 0.42, -0.165, 0), (0.015, 0.42, 0.445, 0)):
        box((sx, sy, 0.18), (x, y, h - 0.09), STEEL, bevel=0.0)
    box((0.58, 0.39, 0.01), (0.14, 0, h - 0.08), WATER, bevel=0.0)
    for k in range(9):
        a = k * 2.4
        sphere(0.03 + 0.012 * (k % 3), (0.14 + 0.19 * math.cos(a) * (k / 9), 0.11 * math.sin(a), h - 0.07), FOAM, segs=10, rings=6)
    # the tap
    cyl(0.02, 0.2, (0.14, -0.25, h + 0.1), CHROME, verts=14)
    torus(0.07, 0.013, (0.14, -0.18, h + 0.2), CHROME, rot=(0, R90, 0))
    for s in (-1, 1):
        sphere(0.024, (0.14 + s * 0.09, -0.25, h + 0.04), CHROME, segs=12, rings=8)
    # the rack, and what's drying in it
    for k in range(6):
        x = 0.52 + k * 0.05
        box((0.005, 0.28, 0.09), (x, 0, h + 0.05), STEEL_D, bevel=0.0)
    for k in range(4):
        cyl(0.115, 0.012, (0.545 + k * 0.05, 0.0, h + 0.13), (WHITE, PINK, WHITE, BLUE)[k], rot=(0, rad(82), 0), verts=26)
    # bread, a bowl of fruit, a cloth over the edge
    lathe([(0.0, 0.0), (0.07, 0.0), (0.15, 0.07), (0.142, 0.07), (0.06, 0.012), (0.0, 0.012)], TEAL, loc=(-0.6, 0.02, h), steps=26)
    for (x, y, m) in ((-0.64, 0.0, RED), (-0.56, 0.05, GREEN), (-0.59, -0.04, YELLOW), (-0.63, 0.07, RED)):
        sphere(0.045, (x, y, h + 0.07), m, segs=14, rings=8)
    box((0.3, 0.17, 0.02), (-0.33, 0.06, h + 0.012), OAK_L, bevel=0.005)
    sphere(0.07, (-0.35, 0.06, h + 0.055), mat("Loaf", "#B9753A", 0.8), scale=(1.5, 0.85, 0.75), segs=18, rings=10)
    box((0.2, 0.012, 0.28), (0.36, d / 2 + 0.03, h - 0.12), SHEET, bevel=0.004)
    for k in range(3):
        box((0.2, 0.014, 0.018), (0.36, d / 2 + 0.031, h - 0.2 + k * 0.06), RED, bevel=0.0)
    export("sink_unit.glb")


def stove():
    """The cooker at home: four rings, an oven with something in it, a pot on the go."""
    reset()
    h = 0.9
    box((0.6, 0.58, h - 0.06), (0, 0, 0.06 + (h - 0.06) / 2), CREAM, bevel=0.016)
    box((0.56, 0.5, 0.06), (0, -0.02, 0.03), IRON, bevel=0.0)
    box((0.62, 0.6, 0.03), (0, 0, h + 0.005), CREAM, bevel=0.008)
    box((0.56, 0.5, 0.012), (0, 0.0, h + 0.022), IRON, bevel=0.004)
    box((0.6, 0.04, 0.12), (0, -0.28, h + 0.07), CREAM, bevel=0.01)
    for sx in (-1, 1):
        for sy in (-1, 1):
            torus(0.075, 0.009, (sx * 0.14, sy * 0.125, h + 0.034), STEEL_D)
            cyl(0.035, 0.014, (sx * 0.14, sy * 0.125, h + 0.03), IRON, verts=16)
    # the oven door, its window lit
    box((0.52, 0.025, 0.46), (0, 0.295, 0.42), CREAM, bevel=0.012)
    box((0.36, 0.012, 0.24), (0, 0.306, 0.4), IRON, bevel=0.01)
    box((0.31, 0.008, 0.19), (0, 0.311, 0.4), GLOW, bevel=0.006)
    sphere(0.06, (0, 0.309, 0.37), mat("Roast", "#8A4B22", 0.7), scale=(1.4, 0.12, 0.7), segs=16, rings=8)
    handle(0, 0.345, 0.61, 0.42, CHROME)
    box((0.52, 0.02, 0.09), (0, 0.295, 0.13), CREAM, bevel=0.008)
    handle(0, 0.33, 0.135, 0.2, CHROME)
    for k in range(5):
        cyl(0.022, 0.03, (-0.22 + k * 0.11, 0.31, 0.78), RED if k == 2 else IRON, rot=(R90, 0, 0), verts=16)
    # a pot, a pan with an egg
    lathe([(0.0, 0.0), (0.09, 0.0), (0.095, 0.11), (0.088, 0.11), (0.084, 0.01), (0.0, 0.01)], CHERRY, loc=(-0.14, -0.1, h + 0.04), steps=26)
    cyl(0.082, 0.01, (-0.14, -0.1, h + 0.13), mat("Soup", "#E0782F", 0.4), verts=24)
    for s in (-1, 1):
        torus(0.02, 0.006, (-0.14 + s * 0.105, -0.1, h + 0.13), CHERRY)
    lathe([(0.0, 0.0), (0.085, 0.0), (0.105, 0.03), (0.098, 0.03), (0.08, 0.008), (0.0, 0.008)], IRON, loc=(0.14, 0.12, h + 0.04), steps=26)
    cyl(0.055, 0.004, (0.14, 0.12, h + 0.052), WHITE, verts=18)
    sphere(0.022, (0.145, 0.118, h + 0.056), YELLOW, scale=(1, 1, 0.6), segs=12, rings=6)
    box((0.022, 0.2, 0.014), (0.14, 0.31, h + 0.068), IRON, bevel=0.004)
    export("stove.glb")


def fireplace():
    """A brick fireplace with the fire in, and the good things along the mantelpiece."""
    reset()
    # the breast, brick by brick round the opening
    box((1.36, 0.22, 1.06), (0, -0.14, 0.55), BRICK_D, bevel=0.0)
    row = 0
    z = 0.06
    while z < 1.05:
        x = -0.7 + (0.07 if row % 2 else 0.0)
        while x < 0.69:
            w = min(0.2, 0.7 - x)
            c = x + w / 2
            if not (abs(c) < 0.4 and z < 0.68):
                box((w - 0.012, 0.3 if abs(c) > 0.42 else 0.28, 0.068), (c, 0.0, z), BRICK if (row * 7 + int(x * 10)) % 3 else BRICK_D, bevel=0.006)
            x += 0.2
        z += 0.08
        row += 1
    # the arch over it, the dark inside
    for k in range(7):
        a = rad(-66 + k * 22)
        box((0.1, 0.32, 0.15), (math.sin(a) * 0.43, 0.01, 0.36 + math.cos(a) * 0.38), BRICK, bevel=0.008, rot=(0, a, 0))
    box((0.8, 0.02, 0.66), (0, -0.03, 0.36), SOOT, bevel=0.0)
    # the hearth, a grate, logs and flames
    box((1.6, 0.62, 0.05), (0, 0.13, 0.025), STONE, bevel=0.01)
    for k in range(5):
        cyl(0.009, 0.24, (-0.2 + k * 0.1, 0.08, 0.13), IRON, rot=(R90, 0, 0), verts=8)
    for s in (-1, 1):
        box((0.02, 0.02, 0.2), (s * 0.25, 0.2, 0.13), IRON, bevel=0.003)
        sphere(0.026, (s * 0.25, 0.2, 0.25), BRASS, segs=12, rings=8)
    for (x, y, zz, a) in ((-0.03, 0.05, 0.19, 8), (0.04, 0.13, 0.19, -12), (0.0, 0.09, 0.27, 20)):
        cyl(0.05, 0.46, (x, y, zz), mat("Log", "#6B4226", 0.95), rot=(0, R90, rad(a)), verts=14)
        for s in (-1, 1):
            cyl(0.044, 0.006, (x + s * 0.231 * math.cos(rad(a)), y + s * 0.231 * math.sin(rad(a)), zz), OAK_L, rot=(0, R90, rad(a)), verts=14)
    box((0.42, 0.16, 0.03), (0, 0.08, 0.14), EMBER, bevel=0.008)
    for (x, y, s) in ((-0.13, 0.08, 0.8), (0.0, 0.1, 1.25), (0.12, 0.07, 0.95), (-0.05, 0.14, 0.7), (0.07, 0.13, 0.75)):
        lathe([(0.0, 0.0), (0.05 * s, 0.05 * s), (0.055 * s, 0.11 * s), (0.028 * s, 0.22 * s), (0.0, 0.33 * s)], EMBER, loc=(x, y, 0.2), steps=12)
        lathe([(0.0, 0.0), (0.028 * s, 0.04 * s), (0.032 * s, 0.09 * s), (0.014 * s, 0.17 * s), (0.0, 0.24 * s)], FLAME, loc=(x, y + 0.035, 0.2), steps=10)
    # the mantelpiece
    box((1.62, 0.4, 0.07), (0, 0.03, 1.12), WALNUT, bevel=0.012)
    box((1.5, 0.34, 0.05), (0, 0.02, 1.065), OAK_D, bevel=0.01)
    lathe([(0.0, 0.0), (0.1, 0.0), (0.1, 0.02), (0.05, 0.04), (0.11, 0.09), (0.11, 0.2), (0.0, 0.26)], WALNUT, loc=(0, 0.02, 1.155), steps=24)
    cyl(0.075, 0.012, (0, 0.132, 1.3), PAPER, rot=(R90, 0, 0), verts=28)
    torus(0.078, 0.008, (0, 0.134, 1.3), BRASS, rot=(R90, 0, 0))
    box((0.006, 0.004, 0.05), (0, 0.141, 1.318), INK, bevel=0.0)
    box((0.036, 0.004, 0.006), (0.014, 0.141, 1.3), INK, bevel=0.0)
    for s in (-1, 1):
        lathe([(0.0, 0.0), (0.045, 0.0), (0.045, 0.012), (0.012, 0.03), (0.012, 0.13), (0.03, 0.15), (0.0, 0.15)], BRASS, loc=(s * 0.42, 0.04, 1.155), steps=20)
        cyl(0.013, 0.12, (s * 0.42, 0.04, 1.365), SHEET, verts=12)
        sphere(0.011, (s * 0.42, 0.04, 1.44), FLAME, scale=(1, 1, 2.0), segs=10, rings=6)
    box((0.16, 0.02, 0.2), (-0.64, 0.02, 1.255), BRASS, bevel=0.006, rot=(rad(-8), 0, rad(-12)))
    box((0.13, 0.022, 0.17), (-0.64, 0.024, 1.255), mat("PhotoSky", "#8EC3E6", 0.6), bevel=0.0, rot=(rad(-8), 0, rad(-12)))
    lathe([(0.0, 0.0), (0.05, 0.0), (0.07, 0.07), (0.035, 0.16), (0.045, 0.2), (0.0, 0.2)], TEAL, loc=(0.64, 0.02, 1.155), steps=24)
    for k in range(4):
        cyl(0.004, 0.16, (0.64 + 0.02 * math.cos(k * 1.7), 0.02 + 0.02 * math.sin(k * 1.7), 1.42), LEAF, rot=(0.18 * math.sin(k * 1.7), 0.18 * math.cos(k * 1.7), 0), verts=6)
        sphere(0.026, (0.64 + 0.036 * math.cos(k * 1.7), 0.02 - 0.03 * math.sin(k * 1.7), 1.5), (YELLOW, PINK, YELLOW, RED)[k], segs=10, rings=6)
    # the poker and its friends
    cyl(0.07, 0.02, (0.66, 0.3, 0.06), IRON, verts=18)
    for k in range(3):
        cyl(0.007, 0.62, (0.62 + k * 0.04, 0.3, 0.38), IRON, verts=8)
        sphere(0.018, (0.62 + k * 0.04, 0.3, 0.7), BRASS, segs=10, rings=6)
    export("fireplace.glb")


def sideboard():
    """A sideboard: a wireless on it, a bowl, a photograph, someone's trophy for second place."""
    reset()
    w, d, h = 1.6, 0.44, 0.74
    legs(w, d, 0.16, WALNUT, r=0.02, inset=0.09)
    box((w, d, h - 0.16), (0, 0, 0.16 + (h - 0.16) / 2), WALNUT, bevel=0.012)
    box((w + 0.04, d + 0.03, 0.03), (0, 0, h + 0.012), OAK_D, bevel=0.008)
    for s in (-1, 1):
        box((0.48, 0.018, 0.48), (s * 0.53, d / 2 + 0.006, 0.45), OAK_D, bevel=0.008)
        for k in range(9):
            box((0.03, 0.012, 0.42), (s * 0.53 - 0.2 + k * 0.05, d / 2 + 0.018, 0.45), WALNUT, bevel=0.005)
        cyl(0.014, 0.03, (s * 0.32, d / 2 + 0.03, 0.45), BRASS, rot=(R90, 0, 0), verts=14)
    for k in range(3):
        box((0.5, 0.018, 0.15), (0, d / 2 + 0.006, 0.29 + k * 0.165), OAK_D, bevel=0.008)
        cyl(0.012, 0.03, (0, d / 2 + 0.025, 0.29 + k * 0.165), BRASS, rot=(R90, 0, 0), verts=14)
    top = h + 0.027
    # the wireless
    box((0.42, 0.18, 0.26), (-0.5, -0.03, top + 0.13), CHERRY, bevel=0.04)
    box((0.22, 0.012, 0.17), (-0.57, 0.062, top + 0.13), CREAM, bevel=0.01)
    for k in range(6):
        box((0.2, 0.012, 0.007), (-0.57, 0.069, top + 0.075 + k * 0.022), WALNUT, bevel=0.0)
    cyl(0.042, 0.02, (-0.38, 0.065, top + 0.16), GLOW, rot=(R90, 0, 0), verts=22)
    for k in range(2):
        cyl(0.016, 0.03, (-0.41 + k * 0.06, 0.07, top + 0.07), BRASS, rot=(R90, 0, 0), verts=14)
    # a runner, a bowl of sweets, a photo, a cup
    box((0.5, 0.3, 0.006), (0.12, 0, top + 0.003), SHEET, bevel=0.0)
    lathe([(0.0, 0.0), (0.05, 0.0), (0.13, 0.06), (0.122, 0.06), (0.045, 0.01), (0.0, 0.01)], BLUE, loc=(0.12, 0.02, top + 0.006), steps=26)
    for k in range(9):
        a = k * 2.4
        sphere(0.018, (0.12 + 0.05 * math.cos(a) * (0.4 + k % 3 * 0.3), 0.02 + 0.05 * math.sin(a) * (0.4 + k % 3 * 0.3), top + 0.05), (RED, YELLOW, GREEN, PINK)[k % 4], segs=8, rings=5)
    box((0.17, 0.018, 0.22), (0.45, -0.04, top + 0.11), BRASS, bevel=0.006, rot=(rad(-10), 0, rad(14)))
    box((0.13, 0.02, 0.18), (0.45, -0.036, top + 0.11), mat("PhotoSky", "#8EC3E6", 0.6), bevel=0.0, rot=(rad(-10), 0, rad(14)))
    lathe([(0.0, 0.0), (0.04, 0.0), (0.04, 0.02), (0.01, 0.04), (0.012, 0.09), (0.05, 0.13), (0.055, 0.2), (0.048, 0.2), (0.0, 0.14)], STEEL, loc=(0.68, 0, top), steps=22)
    export("sideboard.glb")


def luggage_cart():
    """The hotel's brass trolley, and somebody's whole life on it."""
    reset()
    box((1.1, 0.62, 0.05), (0, 0, 0.2), VELVET, bevel=0.012)
    for (sx, sy, x, y) in ((1.14, 0.03, 0, 0.32), (1.14, 0.03, 0, -0.32), (0.03, 0.64, 0.57, 0), (0.03, 0.64, -0.57, 0)):
        box((sx, sy, 0.06), (x, y, 0.2), BRASS, bevel=0.01)
    for sx in (-1, 1):
        for sy in (-1, 1):
            torus(0.055, 0.022, (sx * 0.46, sy * 0.24, 0.075), RUBBER, rot=(R90, 0, 0))
            cyl(0.03, 0.03, (sx * 0.46, sy * 0.24, 0.075), BRASS, rot=(R90, 0, 0), verts=14)
            cyl(0.018, 1.4, (sx * 0.55, sy * 0.29, 0.92), BRASS, verts=16)
        # the hoop over each end
        for k in range(9):
            a0, a1 = math.pi * k / 9, math.pi * (k + 1) / 9
            am = (a0 + a1) / 2
            cyl(0.018, 0.112, (sx * 0.55, 0.29 * math.cos(am), 1.62 + 0.29 * math.sin(am) * 0.7), BRASS, rot=(-am, 0, 0) if False else (am - 0.0, 0, 0), verts=12)
    cyl(0.018, 1.1, (0, 0, 1.823), BRASS, rot=(0, R90, 0), verts=16)
    # the cases
    for (x, y, z, w, d, h, m, a) in ((-0.2, 0, 0.225, 0.62, 0.42, 0.24, LEATHER, 0.04), (-0.17, 0.0, 0.465, 0.54, 0.36, 0.19, TEAL, -0.08),
                                     (-0.2, 0.01, 0.655, 0.44, 0.3, 0.15, YELLOW, 0.12), (0.34, 0.0, 0.225, 0.3, 0.46, 0.56, NAVY, 0.0)):
        box((w, d, h), (x, y, z + h / 2), m, bevel=0.03, rot=(0, 0, a))
        for s in (-1, 1):
            box((0.03, d + 0.008, h + 0.004), (x + s * w * 0.28 * math.cos(a), y + s * w * 0.28 * math.sin(a), z + h / 2), OAK_D, bevel=0.004, rot=(0, 0, a))
        handle(x, y + d / 2 + 0.02, z + h * 0.62, 0.14, BRASS)
    lathe([(0.0, 0.0), (0.17, 0.0), (0.17, 0.16), (0.0, 0.17)], PINK, loc=(0.34, 0, 0.785), steps=30)
    torus(0.17, 0.008, (0.34, 0, 0.9), WHITE)
    # a coat on the rail
    for s in (-1, 1):
        cyl(0.03, 0.3, (0.2 + s * 0.1, 0, 1.72), NAVY, rot=(0, s * 1.05, 0), verts=10)
    cyl(0.12, 0.62, (0.2, 0, 1.42), NAVY, r2=0.17, rot=(math.pi, 0, 0), verts=18)
    export("luggage_cart.glb")


def teddy():
    """A bear the size of a toddler. It has seen things."""
    reset()
    sphere(0.17, (0, 0, 0.2), FUR, scale=(1, 0.86, 1.1), segs=24, rings=14)
    sphere(0.115, (0, 0.075, 0.19), FUR_L, scale=(1, 0.75, 1.1), segs=20, rings=12)
    sphere(0.135, (0, 0.01, 0.47), FUR, scale=(1.08, 0.95, 0.95), segs=24, rings=14)
    sphere(0.06, (0, 0.12, 0.445), FUR_L, scale=(1.1, 0.8, 0.85), segs=16, rings=10)
    sphere(0.02, (0, 0.165, 0.465), INK, scale=(1.3, 0.8, 0.9), segs=12, rings=8)
    for s in (-1, 1):
        sphere(0.05, (s * 0.105, 0.0, 0.58), FUR, scale=(1, 0.55, 1), segs=16, rings=10)
        sphere(0.03, (s * 0.105, 0.022, 0.58), FUR_L, scale=(1, 0.5, 1), segs=12, rings=8)
        sphere(0.015, (s * 0.048, 0.128, 0.5), INK, segs=12, rings=8)
        sphere(0.06, (s * 0.18, 0.06, 0.27), FUR, scale=(0.85, 0.85, 1.75), rot=(rad(-50), rad(s * -22), 0), segs=16, rings=10)
        sphere(0.075, (s * 0.12, 0.2, 0.075), FUR, scale=(0.9, 1.7, 0.95), rot=(0, 0, rad(-s * 16)), segs=18, rings=10)
        sphere(0.05, (s * 0.155, 0.325, 0.08), FUR_L, scale=(1, 0.4, 1.1), rot=(0, 0, rad(-s * 16)), segs=14, rings=8)
    for s in (-1, 1):
        sphere(0.045, (s * 0.05, 0.12, 0.345), RED, scale=(1.3, 0.5, 0.8), rot=(0, rad(s * 14), 0), segs=14, rings=8)
    sphere(0.02, (0, 0.135, 0.345), CHERRY, segs=10, rings=6)
    export("teddy.glb")


def tepee():
    """A tent in the bedroom. Grown-ups need a password."""
    reset()
    n = 6
    for k in range(n):
        a = 2 * math.pi * (k + 0.5) / n
        x, y = 0.62 * math.cos(a), 0.62 * math.sin(a)
        L = math.sqrt(0.62 ** 2 * 1.2 + 1.55 ** 2)
        cyl(0.014, L * 1.08, (x * 0.45, y * 0.45, 0.8), OAK_L, rot=(-math.atan2(y, 1.5) * -1.0, math.atan2(-x, 1.5), 0), verts=8)
    import bmesh
    import bpy
    me = bpy.data.meshes.new("cloth")
    bm = bmesh.new()
    rows = 8
    for k in range(n):
        if k == 1:
            continue   # (the way in)
        a0, a1 = 2 * math.pi * (k + 0.5) / n, 2 * math.pi * (k + 1.5) / n
        for j in range(rows):
            t0, t1 = j / rows, (j + 1) / rows
            r0, r1 = 0.6 * (1 - t0 * 0.92), 0.6 * (1 - t1 * 0.92)
            z0, z1 = 0.01 + 1.3 * t0, 0.01 + 1.3 * t1
            q = [bm.verts.new((r0 * math.cos(a0), r0 * math.sin(a0), z0)), bm.verts.new((r0 * math.cos(a1), r0 * math.sin(a1), z0)),
                 bm.verts.new((r1 * math.cos(a1), r1 * math.sin(a1), z1)), bm.verts.new((r1 * math.cos(a0), r1 * math.sin(a0), z1))]
            f = bm.faces.new(q)
            f.material_index = j % 2
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=0.001)
    bm.to_mesh(me)
    bm.free()
    o = bpy.data.objects.new("cloth", me)
    bpy.context.collection.objects.link(o)
    me.materials.append(CANVAS)
    me.materials.append(mat("TentStripe", "#5FA8A0", 0.95))
    s = o.modifiers.new("t", "SOLIDIFY")
    s.thickness = 0.012
    # the flaps tied back, a cushion inside, a flag
    for sgn in (-1, 1):
        a = 2 * math.pi * 1.5 / n + 0.0
        base = 2 * math.pi * (2 + sgn * 0.42) / n
        cyl(0.05, 0.95, (0.42 * math.cos(base), 0.42 * math.sin(base), 0.5), CANVAS, r2=0.02, rot=(rad(20) * math.sin(base), -rad(20) * math.cos(base), 0), verts=10)
    sphere(0.3, (0, 0, 0.07), PINK, scale=(1, 1, 0.24), segs=22, rings=10)
    box((0.2, 0.012, 0.12), (0.12, 0, 1.62), RED, bevel=0.0)
    for k in range(5):
        a = 2 * math.pi * (1.55 + k * 0.22) / n
        sphere(0.022, (0.5 * math.cos(a), 0.5 * math.sin(a), 0.62 - 0.05 * math.sin(math.pi * k / 4)), GLOW, segs=10, rings=6)
    export("tepee.glb")


def easel():
    """An easel with a painting on it, nearly finished. It's a couch."""
    reset()
    for s in (-1, 1):
        box((0.04, 0.03, 1.62), (s * 0.24, 0.05, 0.8), OAK, bevel=0.005, rot=(rad(8), rad(s * -7), 0))
    box((0.04, 0.03, 1.5), (0, -0.3, 0.72), OAK, bevel=0.005, rot=(rad(-16), 0, 0))
    box((0.62, 0.07, 0.03), (0, 0.13, 0.62), OAK_D, bevel=0.005)
    box((0.5, 0.03, 0.03), (0, 0.0, 1.4), OAK_D, bevel=0.005)
    t = rad(8)
    def on(x, u, m, w, h, out=0.0):
        box((w, 0.012, h), (x, 0.105 - 0.139 * u + 0.018 + out, 0.64 + u), m, bevel=0.0, rot=(t, 0, 0))
    on(0, 0.34, SHEET, 0.74, 0.66)
    on(0, 0.42, mat("ArtSky", "#F3C77A", 0.8), 0.68, 0.42, 0.01)
    on(0, 0.13, mat("ArtFloor", "#5E8C6A", 0.8), 0.68, 0.18, 0.01)
    on(0, 0.27, TEAL, 0.46, 0.15, 0.022)
    on(0, 0.19, TEAL, 0.5, 0.08, 0.03)
    for s in (-1, 1):
        on(s * 0.25, 0.24, TEAL, 0.07, 0.15, 0.034)
    on(0.22, 0.5, RED, 0.09, 0.09, 0.022)
    # tubes and a jar of brushes on the ledge
    lathe([(0.0, 0.0), (0.035, 0.0), (0.035, 0.09), (0.0, 0.09)], mat("Jar", "#BFE0E8", 0.1), loc=(0.24, 0.17, 0.635), steps=16)
    for k in range(4):
        cyl(0.005, 0.2, (0.23 + k * 0.008, 0.17, 0.76), (OAK_L, RED, BLUE, OAK_L)[k], rot=(rad(-10 + k * 7), rad(-12 + k * 8), 0), verts=6)
    for k in range(4):
        cyl(0.012, 0.07, (-0.24 + k * 0.05, 0.155, 0.648), (RED, BLUE, YELLOW, GREEN)[k], rot=(R90, 0, 0.3 * k), verts=10)
    # drips
    for (x, y, m) in ((0.1, 0.3, TEAL), (-0.15, 0.24, RED), (0.25, 0.34, YELLOW), (-0.05, 0.4, TEAL)):
        cyl(0.02 + abs(x) * 0.05, 0.003, (x, y, 0.002), m, verts=12)
    export("easel.glb")


def amp():
    """A guitar amplifier that goes up to eleven, and a microphone in front of it."""
    reset()
    box((0.66, 0.34, 0.62), (0, 0, 0.36), IRON, bevel=0.025)
    box((0.58, 0.02, 0.4), (0, 0.172, 0.29), mat("AmpCloth", "#8C7B5E", 0.95), bevel=0.006)
    for s in (-1, 1):
        torus(0.115, 0.006, (s * 0.14, 0.183, 0.29), IRON, rot=(R90, 0, 0))
    box((0.58, 0.02, 0.1), (0, 0.172, 0.585), BRASS, bevel=0.004)
    for k in range(7):
        cyl(0.016, 0.03, (-0.24 + k * 0.07, 0.19, 0.585), IRON if k else CHERRY, rot=(R90, 0, 0), verts=16)
    cyl(0.01, 0.02, (0.26, 0.188, 0.585), R.GLOW_R, rot=(R90, 0, 0), verts=12)
    ftext("PIVOT 11", (0.17, 0.186, 0.45), 0.05, CREAM, extrude=0.002)
    for sx in (-1, 1):
        for sz in (0.07, 0.65):
            box((0.06, 0.35, 0.06), (sx * 0.31, 0, sz), STEEL_D, bevel=0.01)
    box((0.2, 0.04, 0.03), (0, 0, 0.69), RUBBER, bevel=0.01)
    # the microphone
    cyl(0.12, 0.02, (0.5, 0.26, 0.01), IRON, verts=22)
    cyl(0.011, 1.3, (0.5, 0.26, 0.66), CHROME, verts=12)
    cyl(0.018, 0.16, (0.5, 0.29, 1.34), IRON, rot=(rad(-62), 0, 0), verts=14)
    sphere(0.034, (0.5, 0.368, 1.382), STEEL_D, segs=16, rings=10)
    export("amp.glb")


def drum_kit():
    """The whole kit. The neighbours have been in touch."""
    reset()
    def drum(r, h, loc, rot, front=None):
        cyl(r, h, loc, SHELL, rot=rot, verts=32)
        for s in (-1, 1):
            off = [0, 0, 0]
            ax = (math.sin(rot[1]) if rot[1] else 0.0, -math.sin(rot[0]), math.cos(rot[0]) * math.cos(rot[1]))
            p = tuple(loc[i] + ax[i] * s * h / 2 for i in range(3))
            cyl(r * 1.02, 0.02, p, CHROME, rot=rot, verts=32)
            q = tuple(loc[i] + ax[i] * s * (h / 2 + 0.006) for i in range(3))
            cyl(r * 0.96, 0.014, q, SHEET, rot=rot, verts=32)
    drum(0.29, 0.4, (0, 0.18, 0.29), (R90, 0, 0))
    ftext("THE", (0, 0.4, 0.38), 0.07, INK, extrude=0.001)
    ftext("DROPPERS", (0, 0.4, 0.28), 0.085, CHERRY, extrude=0.001)
    drum(0.145, 0.18, (-0.19, 0.12, 0.74), (rad(-22), 0, 0))
    drum(0.145, 0.18, (0.19, 0.12, 0.74), (rad(-22), 0, 0))
    drum(0.2, 0.36, (0.52, -0.22, 0.32), (0, 0, 0))
    drum(0.175, 0.13, (-0.45, -0.22, 0.58), (0, 0, 0))
    for (x, y, z, r, tilt) in ((-0.62, 0.12, 1.05, 0.2, -10), (0.62, 0.16, 1.12, 0.23, 12)):
        cyl(0.011, z, (x, y, z / 2), CHROME, verts=10)
        lathe([(0.0, 0.022), (r * 0.2, 0.018), (r * 0.25, 0.006), (r, 0.0), (r, -0.004), (0.0, 0.006)], BRASS, loc=(x, y, z), steps=30)
        for k in range(3):
            a = k * 2.09
            cyl(0.009, 0.3, (x + 0.1 * math.cos(a), y + 0.1 * math.sin(a), 0.11), CHROME, rot=(math.sin(a) * 0.75, -math.cos(a) * -0.75, 0), verts=8)
    cyl(0.011, 0.5, (-0.45, -0.22, 0.25), CHROME, verts=10)
    # the stool
    cyl(0.16, 0.08, (0, -0.52, 0.5), LEATHER, verts=26, bevel=0.02)
    cyl(0.018, 0.46, (0, -0.52, 0.23), CHROME, verts=12)
    for k in range(3):
        a = k * 2.09
        cyl(0.01, 0.32, (0.11 * math.cos(a), -0.52 + 0.11 * math.sin(a), 0.09), CHROME, rot=(math.sin(a) * 0.9, math.cos(a) * 0.9, 0), verts=8)
    for (x, a) in ((-0.48, 0.5), (-0.4, 0.9)):
        cyl(0.007, 0.34, (x, -0.22, 0.662), OAK_L, rot=(R90, 0, a), verts=8)
    export("drum_kit.glb")


def writing_desk():
    """A writing desk: a typewriter, a lamp, a great deal of crumpled paper."""
    reset()
    w, d, h = 1.2, 0.6, 0.75
    box((w, d, 0.04), (0, 0, h - 0.02), OAK_D, bevel=0.01)
    box((w - 0.1, d - 0.08, 0.11), (0, 0, h - 0.095), OAK, bevel=0.006)
    legs(w, d, h - 0.04, OAK_D, r=0.025, inset=0.06, square=True)
    for s in (-1, 0, 1):
        box((0.32, 0.016, 0.085), (s * 0.35, d / 2 - 0.036, h - 0.095), OAK_L, bevel=0.005)
        cyl(0.011, 0.026, (s * 0.35, d / 2 - 0.018, h - 0.095), BRASS, rot=(R90, 0, 0), verts=12)
    # the typewriter (it faces the chair: that's the front)
    box((0.34, 0.26, 0.05), (0.02, 0.05, h + 0.025), TEAL, bevel=0.012)
    box((0.34, 0.12, 0.1), (0.02, -0.03, h + 0.09), TEAL, bevel=0.02)
    cyl(0.024, 0.42, (0.02, -0.05, h + 0.155), RUBBER, rot=(0, R90, 0), verts=16)
    for s in (-1, 1):
        cyl(0.03, 0.02, (0.02 + s * 0.215, -0.05, h + 0.155), INK, rot=(0, R90, 0), verts=14)
    box((0.22, 0.004, 0.2), (0.02, -0.075, h + 0.26), PAPER, bevel=0.0, rot=(rad(10), 0, 0))
    for r in range(3):
        for k in range(8):
            cyl(0.012, 0.014, (0.02 - 0.12 + k * 0.034 + r * 0.008, 0.07 + r * 0.034, h + 0.06), CREAM, verts=10)
    # the lamp
    cyl(0.07, 0.02, (-0.44, -0.1, h + 0.01), BRASS, verts=22)
    cyl(0.008, 0.3, (-0.44, -0.1, h + 0.16), BRASS, verts=10)
    sphere(0.1, (-0.42, -0.05, h + 0.31), GREEN, scale=(1.35, 0.8, 0.55), segs=20, rings=10)
    cyl(0.09, 0.006, (-0.42, -0.04, h + 0.285), GLOW, verts=20)
    books(0.42, -0.1, h, 4, 0.2)
    for (x, y, z) in ((0.36, 0.16, h + 0.03), (-0.2, 0.44, 0.035), (0.3, 0.5, 0.03), (0.05, 0.42, 0.03)):
        sphere(0.034, (x, y, z), PAPER, scale=(1.1, 0.9, 0.95), segs=7, rings=5)
    mug(-0.25, 0.14, h, RED)
    export("writing_desk.glb")


def laundry_basket():
    """A wicker basket with a week's washing coming out of it."""
    reset()
    lathe([(0.0, 0.0), (0.19, 0.0), (0.24, 0.42), (0.228, 0.42), (0.18, 0.02), (0.0, 0.02)], WICKER, steps=26)
    for k in range(7):
        torus(0.195 + 0.045 * k / 6.5, 0.012, (0, 0, 0.04 + k * 0.062), WICKER if k % 2 else OAK_L)
    for (x, y, z, m, s) in ((0.05, 0.04, 0.42, SHEET, 1.0), (-0.09, 0.0, 0.44, BLUE, 0.9), (0.03, -0.09, 0.45, RED, 0.8), (0.1, 0.0, 0.47, YELLOW, 0.65), (-0.02, 0.09, 0.47, PINK, 0.7)):
        sphere(0.13 * s, (x, y, z), m, scale=(1.1, 0.95, 0.6), segs=12, rings=8)
    box((0.09, 0.02, 0.24), (0.21, 0.1, 0.36), WHITE, bevel=0.008, rot=(rad(8), rad(14), rad(30)))
    export("laundry_basket.glb")


def mop_bucket():
    """The mop, in its bucket, in the way."""
    reset()
    lathe([(0.0, 0.0), (0.14, 0.0), (0.18, 0.26), (0.168, 0.26), (0.13, 0.02), (0.0, 0.02)], YELLOW, loc=(0, 0, 0.06), steps=24)
    cyl(0.155, 0.01, (0, 0, 0.27), WATER, verts=22)
    for k in range(4):
        a = k * R90 + 0.78
        sphere(0.034, (0.13 * math.cos(a), 0.13 * math.sin(a), 0.034), RUBBER, segs=12, rings=8)
    box((0.3, 0.16, 0.05), (0, -0.09, 0.34), YELLOW, bevel=0.012)
    cyl(0.012, 1.25, (0.05, 0.06, 0.84), OAK_L, rot=(rad(-9), rad(7), 0), verts=10)
    for k in range(12):
        a = k * 0.52
        cyl(0.017, 0.2, (0.0 + 0.05 * math.cos(a), 0.0 + 0.05 * math.sin(a), 0.28), SHEET, rot=(0.35 * math.sin(a), -0.35 * math.cos(a) * -1, 0), verts=8)
    ftext("OOPS", (0, 0.178, 0.2), 0.07, INK, extrude=0.004)
    export("mop_bucket.glb")


def hand_dryer():
    """A hand dryer. It makes a great deal of noise and that's all it does."""
    reset()
    box((0.3, 0.17, 0.26), (0, 0.085, 0.13), STEEL, bevel=0.03)
    cyl(0.035, 0.07, (0, 0.12, 0.0), CHROME, rot=(rad(24), 0, 0), verts=18)
    cyl(0.028, 0.02, (0, 0.175, 0.15), CHROME, rot=(R90, 0, 0), verts=18)
    ftext("WIPE HANDS", (0, 0.173, 0.21), 0.03, INK, extrude=0.001)
    ftext("ON TROUSERS", (0, 0.173, 0.085), 0.03, INK, extrude=0.001)
    export("hand_dryer.glb")


ALL = [sink_unit, stove, fireplace, sideboard, luggage_cart, teddy, tepee, easel, amp, drum_kit, writing_desk, laundry_basket, mop_bucket, hand_dryer]

if __name__ == "__main__":
    only = [s for s in os.environ.get("ONLY", "").split(",") if s]
    for f in ALL:
        if only and f.__name__ not in only:
            continue
        rng.seed(4)
        f()
