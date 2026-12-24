"""The Fragile Express: a little diesel, the boxcar everything goes in, and a caboose to argue in.
    cd pivot-game/tools; [ONLY=rail_engine,rail_boxcar] blender -b --python make_rail.py
Then ONLY=rail_engine godot --headless --script ../tools/car_bake.gd. See rail_kit.py.
"""
import math

import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from rail_kit import *  # noqa: E402,F401,F403

from make_planes import dials, pilots, ROPE  # noqa: E402

GREENS = mat("RailLeather", "#3F6B54", 0.6)
GREENS2 = mat("RailLeather2", "#2F5241", 0.7)


def engine(s):
    tone(PAINT, "#2C5FB4", 0.34, 0.1)
    tone(PAINT2, "#F4E9CF", 0.4, 0.05)
    HW, DZ, HT = 0.86, 1.45, 2.86
    C0, C1, H1 = -4.95, -1.95, 4.62
    B0, B1 = 1.88, 2.27                       # the light band along the side
    add = lambda *o: s.add("Body", *o)

    def band(o, more=None):
        stripe(o, [((0, 0, B0), (0, 0, 1)), ((0, 0, B1), (0, 0, 1))], lambda c, n: PAINT2 if B0 < c.z < B1 and abs(n.z) < 0.8 else None)
        return o

    # ---- the frame: a deck to walk round on, steps at the corners
    add(box((2.80, 10.9, 0.22), (0, 0, 1.31), FRAMEM, bevel=0.0), box((2.78, 10.9, 0.02), (0, 0, 1.43), DECKM, bevel=0.0))
    for sx in (1, -1):
        add(box((0.05, 10.96, 0.30), (sx * 1.42, 0, 1.30), PAINT, bevel=0.0), box((0.058, 10.96, 0.045), (sx * 1.42, 0, 1.445), YELLOW, bevel=0.0))
        rivets(s, "Body", row((sx * 1.446, -4.5, 1.20), (sx * 1.446, 4.5, 1.20), 46), (sx, 0, 0), PAINT)
        for sg in (1, -1):
            for k, z in enumerate((0.48, 0.80, 1.12)):
                s.add("Body", box((0.36, 0.36, 0.035), (sx * 1.23, sg * 5.03, z), DECKM, bevel=0.0))
                s.small("Body", box((0.02, 0.36, 0.045), (sx * 1.415, sg * 5.03, z), YELLOW, bevel=0.0))
            s.add("Body", box((0.37, 0.02, 0.84), (sx * 1.23, sg * 4.84, 0.88), FRAMEM, bevel=0.0), box((0.37, 0.02, 0.84), (sx * 1.23, sg * 5.22, 0.88), FRAMEM, bevel=0.0))
            bar(s, "Body", curve([(sx * 1.40, sg * 5.24, 0.95), (sx * 1.47, sg * 5.24, 1.0), (sx * 1.47, sg * 5.24, 2.0), (sx * 1.40, sg * 5.24, 2.05)], 3), 0.015, YELLOW)
            bar(s, "Body", curve([(sx * 1.40, sg * 4.80, 0.95), (sx * 1.47, sg * 4.80, 1.0), (sx * 1.47, sg * 4.80, 1.40), (sx * 1.40, sg * 4.80, 1.44)], 3), 0.015, YELLOW)
        # the walkway's railing
        bar(s, "Body", curve([(sx * 1.38, 4.72, 1.44), (sx * 1.38, 4.72, 2.42), (sx * 1.38, -1.86, 2.42), (sx * 1.38, -1.86, 1.44)], 4), 0.019, WHITEM, 8, True)
        for y in (3.5, 2.2, 0.9, -0.4):
            bar(s, "Body", [(sx * 1.38, y, 1.44), (sx * 1.38, y, 2.42)], 0.016, WHITEM)
            s.small("Body", sphere(0.03, (sx * 1.38, y, 2.42), WHITEM, segs=8, rings=5), cyl(0.035, 0.03, (sx * 1.38, y, 1.45), FRAMEM, verts=8))
    for sg in (1, -1):
        plate = prism([(-1.42, 0.44), (1.42, 0.44), (1.42, 1.455), (-1.42, 1.455)], "y", sg * 5.47 - 0.03, sg * 5.47 + 0.03, YELLOW)
        hazard(plate, 0.46 if s.plain else 0.26)
        add(plate)
        rivets(s, "Body", row((-1.36, sg * 5.50, 1.40), (1.36, sg * 5.50, 1.40), 22) + row((-1.36, sg * 5.50, 0.50), (1.36, sg * 5.50, 0.50), 22), (0, sg, 0), YELLOW)
        coupling(s, 5.52 * sg, sg)
        for sx in (1, -1):
            s.small("Body", box((0.92, 0.24, 0.035), (sx * 0.88, sg * 5.62, 0.36), DECKM, bevel=0.0), box((0.92, 0.02, 0.05), (sx * 0.88, sg * 5.745, 0.36), YELLOW, bevel=0.0),
                    box((0.05, 0.18, 0.12), (sx * 0.50, sg * 5.58, 0.42), FRAMEM, bevel=0.0), box((0.05, 0.18, 0.12), (sx * 1.26, sg * 5.58, 0.42), FRAMEM, bevel=0.0))
            bar(s, "Body", curve([(sx * 1.38, sg * 5.38, 1.44), (sx * 1.38, sg * 5.38, 2.42), (sx * 0.42, sg * 5.38, 2.42), (sx * 0.42, sg * 5.38, 1.44)], 4), 0.019, YELLOW, 8, True)
            for q in (0.24, 0.34):
                s.small("Body", tube(curve([(sx * (q + 0.36), sg * 5.48, 0.78), (sx * (q + 0.36), sg * 5.60, 0.80), (sx * (q + 0.38), sg * 5.64, 0.55), (sx * (q + 0.42), sg * 5.55, 0.50)], 3), 0.017, HOSE, n=6))
        s.small("Body", tube([(lerp(-0.42, 0.42, i / 8), sg * 5.38, 2.30 - 0.20 * (1 - (i / 4 - 1) ** 2)) for i in range(9)], 0.011, GALV, n=5))
    # ---- underneath: fuel, air, two bogies
    tank = prism(rounded([(-1.0, 1.2), (1.0, 1.2), (1.0, 0.62), (0.76, 0.34), (-0.76, 0.34), (-1.0, 0.62)], 0.08, 1 if s.plain else 3), "y", -1.62, 1.62, FRAMEM)
    add(soft(tank))
    for y in (-1.1, 0.0, 1.1):
        s.small("Body", soft(prism(rounded([(-1.02, 1.2), (1.02, 1.2), (1.02, 0.61), (0.77, 0.32), (-0.77, 0.32), (-1.02, 0.61)], 0.09, 3), "y", y - 0.04, y + 0.04, GRIME)))
    for sx in (1, -1):
        add(spin([(0.0, 1.30), (0.09, 1.27), (0.15, 1.17), (0.15, -1.17), (0.09, -1.27), (0.0, -1.30)], GALV, axis="y", at=(sx * 1.24, 0, 1.0), steps=8 if s.plain else 16, smooth=50))
        for y in (-0.8, 0.8):
            s.small("Body", box((0.04, 0.05, 0.20), (sx * 1.24, y, 1.13), FRAMEM, bevel=0.0), spin([(0.158, -0.02), (0.158, 0.02)], GRIME, axis="y", at=(sx * 1.24, y, 1.0), steps=16))
        s.small("Body", cyl(0.055, 0.10, (sx * 1.02, -1.35, 0.98), REDM, rot=(0, R90, 0), verts=12))
        flat_words(s, "DIESEL (NOT SOUP)", (sx * 1.024, 0.0, 0.72), 0.13, WHITEM, "x" if sx > 0 else "-x")
    bogie(s, 3.3, 0.48, 1.05, "engine", 1.03)
    bogie(s, -3.3, 0.48, 1.05, "engine", 1.03)

    # ---- the hood
    def prof(w, top, r=0.10, low=1.44):
        return rounded([(-w, low), (w, low), (w, top - 0.20), (w - 0.18, top), (-w + 0.18, top), (-w, top - 0.20)], r, 1 if s.plain else 3)
    add(band(soft(prism(prof(HW, HT), "y", C1, 3.66, PAINT))))
    nose = hull([[Vector((x, y, z)) for x, z in prof(w, t)] for y, w, t in ((3.62, 0.90, 2.90), (4.44, 0.90, 2.90), (4.56, 0.875, 2.87), (H1, 0.80, 2.78))], PAINT, "Nose", 50)
    stripe(nose, [((0, 0, 2.50), (0, 0, 1))], lambda c, n: PAINT2 if c.z < 2.50 else None)
    add(nose)
    n = 7
    w = (3.50 + 1.80) / n
    for sx in (1, -1):
        for i in range(n):
            y = -1.80 + (i + 0.5) * w
            if s.plain:
                break
            add(band(box((0.018, w - 0.035, 1.04), (sx * (HW + 0.006), y, 2.07), PAINT, bevel=0.0)))
            hx = sx * (HW + 0.020)
            for z in (1.72, 2.42):
                add(cyl(0.014, 0.10, (hx, y - w / 2 + 0.03, z), GALV, verts=6))
            add(box((0.022, 0.035, 0.13), (hx, y + w / 2 - 0.07, 1.74), GALV, bevel=0.006, segments=1), box((0.022, 0.035, 0.13), (hx, y + w / 2 - 0.07, 2.40), GALV, bevel=0.006, segments=1))
            if i in (1, 2, 4, 5):
                louvers(s, "Body", sx, sx * (HW + 0.014), y - 0.24, y + 0.24, 2.31, 2.54, 5, PAINT)
                louvers(s, "Body", sx, sx * (HW + 0.014), y - 0.24, y + 0.24, 1.60, 1.83, 5, PAINT)
        flat_words(s, "FRAGILE MOVERS", (sx * (HW + (0.06 if s.plain else 0.0185)), 0.86, 2.075), 0.36, PAINT, "x" if sx > 0 else "-x", far=True)
        # where the sand goes in, and the radiator's side
        s.small("Body", box((0.02, 0.62, 0.62), (sx * 0.902, 4.06, 2.02), FRAMEM, bevel=0.0))
        louvers(s, "Body", sx, sx * 0.905, 3.78, 4.34, 1.74, 2.30, 9, GALV)
        bar(s, "Body", curve([(sx * 0.90, 4.40, 2.56), (sx * 0.98, 4.40, 2.56), (sx * 0.98, 3.76, 2.56), (sx * 0.90, 3.76, 2.56)], 3), 0.013, WHITEM)
    # its face: shutters, the lamps, the number
    if s.plain:
        add(box((1.24, 0.02, 0.80), (0, H1 + 0.01, 2.06), HAZARD, bevel=0.0))
    else:
        add(box((1.30, 0.03, 0.88), (0, H1, 2.06), HAZARD, bevel=0.0))
        for q in ((-0.665, 0.0), (0.665, 0.0)):
            add(box((0.05, 0.07, 0.96), (q[0], H1 + 0.01, 2.06), YELLOW, bevel=0.012, segments=1))
        for z in (1.60, 2.52):
            add(box((1.38, 0.07, 0.05), (0, H1 + 0.01, z), YELLOW, bevel=0.012, segments=1))
        for i in range(13):
            add(box((1.27, 0.008, 0.075), (0, H1 + 0.022, 1.655 + i * 0.068), GALV, bevel=0.0, rot=(0.62, 0, 0)))
        for x in (-0.22, 0.22):
            add(box((0.03, 0.03, 0.88), (x, H1 + 0.045, 2.06), FRAMEM, bevel=0.0))
    s.add("Headlamp", box((0.60, 0.22, 0.27), (0, 4.60, 2.70), PAINT, bevel=0.0 if s.plain else 0.05, segments=2))
    for x in (-0.145, 0.145):
        lens(s, "Headlamp", x, 4.715, 2.70, 0.098, 1.0, HEAD)
    for sx in (1, -1):
        s.add("Body", box((0.34, 0.05, 0.19), (sx * 0.52, 4.60, 2.695), FRAMEM, bevel=0.0))
        s.small("Body", box((0.30, 0.012, 0.15), (sx * 0.52, 4.632, 2.695), WARM, bevel=0.0))
        flat_words(s, "FM 01", (sx * 0.52, 4.641, 2.695), 0.10, HAZARD, "y")
    # what's on top of it: a fan under a grid, two chimneys, a bell, hatches
    if not s.plain:
        fy = 4.02
        add(spin([(0.48, -0.03), (0.48, 0.06), (0.43, 0.06), (0.43, -0.03)], FRAMEM, axis="z", at=(0, fy, 2.90), steps=26), spin([(0.43, 0.004), (0.0, 0.004)], BLACK, axis="z", at=(0, fy, 2.90), steps=20))
        for r in (0.13, 0.23, 0.33):
            add(tube([(r * math.cos(2 * pi * i / 18), fy + r * math.sin(2 * pi * i / 18), 2.965) for i in range(18)], 0.006, GALV, n=4, closed=True))
        for i in range(4):
            a = pi * i / 4
            add(tube([(-0.45 * math.cos(a), fy - 0.45 * math.sin(a), 2.955), (0.45 * math.cos(a), fy + 0.45 * math.sin(a), 2.955)], 0.007, GALV, n=4))
        fan = [cyl(0.07, 0.05, (0, fy, 2.925), IRON, verts=10)]
        for i in range(6):
            a = 2 * pi * i / 6
            b = box((0.34, 0.15, 0.010), (0.235, 0, 0), YELLOW if i == 0 else GALV, bevel=0.0, rot=(0.5, 0, 0))
            turned(b, a, "Z")
            fan.append(moved(b, (0, fy, 2.925)))
        s.add("Fan", *fan)
        s.hinge["Fan"] = Vector((0, fy, 2.925))
        s.notes["moving"].append("Fan")
    for y in (1.55, 0.35):
        add(spin([(0.18, 0.0), (0.18, 0.05), (0.118, 0.09), (0.118, 0.36), (0.135, 0.39), (0.10, 0.39), (0.10, 0.06), (0.0, 0.06)], SOOT, axis="z", at=(0, y, HT - 0.01), steps=8 if s.plain else 18, smooth=40))
    for y in (2.95, 0.95, -0.35, -1.25):
        s.small("Body", box((0.98, 0.46, 0.03), (0, y, HT + 0.01), PAINT, bevel=0.01, segments=1), box((0.10, 0.03, 0.03), (0.30, y - 0.12, HT + 0.04), GALV, bevel=0.0))
    for sx in (1, -1):
        for y in (3.3, 1.95, -0.8):
            s.small("Body", tube(curve([(sx * 0.52, y - 0.06, HT - 0.02), (sx * 0.52, y - 0.05, HT + 0.07), (sx * 0.52, y + 0.05, HT + 0.07), (sx * 0.52, y + 0.06, HT - 0.02)], 2), 0.012, GALV, n=5))
    if not s.plain:
        by = 2.28
        s.add("Bell", box((0.04, 0.07, 0.30), (-0.20, by, HT + 0.14), IRON, bevel=0.0), box((0.04, 0.07, 0.30), (0.20, by, HT + 0.14), IRON, bevel=0.0), cyl(0.018, 0.44, (0, by, HT + 0.27), IRON, rot=(0, R90, 0), verts=8),
              spin([(0.0, 0.03), (0.055, 0.025), (0.085, -0.02), (0.10, -0.12), (0.145, -0.20), (0.135, -0.205), (0.09, -0.13), (0.0, -0.02)], BRASS, axis="z", at=(0, by, HT + 0.255), steps=22, smooth=40),
              sphere(0.03, (0, by, HT + 0.06), IRON, segs=8, rings=5))
        s.hinge["Bell"] = Vector((0, by, HT + 0.27))

    # ---- the cab
    ZW = 3.72
    ar = arch_line(1.40, ZW, 3.99, 4 if s.plain else 8)
    for sx in (1, -1):
        tag = "R" if sx > 0 else "L"
        lo, hi = (1.34, 1.40) if sx > 0 else (-1.40, -1.34)
        o = wall(s, "x", lo, hi, [(C0, 1.44), (C1, 1.44), (C1, ZW + 0.02), (C0, ZW + 0.02)], PAINT,
                 [([(-3.10, 2.62), (-2.22, 2.62), (-2.22, 3.48), (-3.10, 3.48)], "PaneA" + tag), ([(-4.10, 2.62), (-3.22, 2.62), (-3.22, 3.48), (-4.10, 3.48)], "PaneB" + tag),
                  ([(-4.74, 2.72), (-4.34, 2.72), (-4.34, 3.40), (-4.74, 3.40)], "PaneC" + tag)], GALV, MINT, -sx, r=0.07)
        band(o)
        flat_words(s, "FM 01", (sx * (1.405 + (0.05 if s.plain else 0.0)), -3.35, 2.075), 0.34, PAINT, "x" if sx > 0 else "-x", far=True)
        s.small("Body", box((0.05, 2.10, 0.04), (sx * 1.415, -3.16, 2.56), WHITEM, bevel=0.012, segments=1))       # (an armrest)
        s.small("Body", prism([(sx * 1.40, 3.58), (sx * 1.40, 3.60), (sx * 1.60, 3.52), (sx * 1.60, 3.50)], "y", -4.16, -2.14, PAINT2))
        s.add("Mirror" + tag, *([] if s.plain else [tube(curve([(sx * 1.40, -2.06, 3.30), (sx * 1.60, -1.98, 3.32), (sx * 1.60, -1.98, 3.02), (sx * 1.40, -2.06, 3.00)], 3), 0.010, IRON, n=5),
              box((0.13, 0.035, 0.30), (sx * 1.60, -1.99, 3.17), FRAMEM, bevel=0.012, segments=1), box((0.11, 0.006, 0.27), (sx * 1.60, -2.01, 3.17), MIRROR, bevel=0.0)]))
        # the door out onto the walkway
        if not s.plain:
            for a, b in (((0.95, C1 + 0.034, 1.60), (0.012, 0.012, 2.0)), ((1.355, C1 + 0.034, 1.60), (0.012, 0.012, 2.0))):
                add(box((b[0], b[1], 1.98), (sx * a[0], a[1], 2.60), HAZARD, bevel=0.0))
            add(box((0.04, 0.05, 0.10), (sx * 1.02, C1 + 0.045, 2.35), GALV, bevel=0.01, segments=1))
            bar(s, "Body", curve([(sx * 0.915, C1 + 0.03, 1.75), (sx * 0.915, C1 + 0.09, 1.78), (sx * 0.915, C1 + 0.09, 2.60), (sx * 0.915, C1 + 0.03, 2.63)], 3), 0.012, WHITEM)
    front = [([(sx * a, 3.02), (sx * b, 3.02), (sx * b, 3.60), (sx * a, 3.60)], "PaneF%d" % i) for i, (sx, a, b) in enumerate(((1, 0.07, 0.84), (-1, 0.07, 0.84)))]
    front += [([(sx * 0.98, 2.46), (sx * 1.32, 2.46), (sx * 1.32, 3.56), (sx * 0.98, 3.56)], "PaneG%d" % i) for i, sx in enumerate((1, -1))]
    band(wall(s, "y", C1 - 0.03, C1 + 0.03, [(-1.40, 1.44), (1.40, 1.44)] + ar[::-1], PAINT, front, GALV, MINT, -1.0, r=0.06))
    back = [([(sx * 0.46, 2.62), (sx * 1.24, 2.62), (sx * 1.24, 3.48), (sx * 0.46, 3.48)], "PaneH%d" % i) for i, sx in enumerate((1, -1))] + [([(-0.24, 2.72), (0.24, 2.72), (0.24, 3.44), (-0.24, 3.44)], "PaneI")]
    band(wall(s, "y", C0 - 0.03, C0 + 0.03, [(-1.40, 1.44), (1.40, 1.44)] + ar[::-1], PAINT, back, GALV, MINT, 1.0, r=0.06))
    if not s.plain:
        for x in (-0.36, 0.36):
            add(box((0.012, 0.012, 2.10), (x, C0 - 0.034, 2.55), HAZARD, bevel=0.0))
        add(box((0.05, 0.05, 0.12), (0.28, C0 - 0.05, 2.45), GALV, bevel=0.01, segments=1))
        for sx in (1, -1):
            bar(s, "Body", curve([(sx * 0.42, C0 - 0.03, 1.80), (sx * 0.42, C0 - 0.10, 1.84), (sx * 0.42, C0 - 0.10, 2.70), (sx * 0.42, C0 - 0.03, 2.74)], 3), 0.013, WHITEM)
            s.add("Body", spin([(0.075, -0.03), (0.075, 0.05), (0.055, 0.075), (0.0, 0.08)], TAIL, axis="y", at=(sx * 1.05, C0 - 0.05, 2.075), steps=14, sx=-1.0, smooth=50))
            # wipers
            add(tube([(sx * 0.46, C1 + 0.05, 3.62), (sx * 0.30, C1 + 0.055, 3.12)], 0.008, HAZARD, n=5), box((0.014, 0.012, 0.36), (sx * 0.30, C1 + 0.05, 3.24), HAZARD, bevel=0.0, rot=(0, 0.3 * sx, 0)))
    s.add("TailLamp", box((0.44, 0.12, 0.22), (0, C0 - 0.08, 3.68), PAINT, bevel=0.0 if s.plain else 0.03, segments=1))
    for x in (-0.10, 0.10):
        lens(s, "TailLamp", x, C0 - 0.14, 3.68, 0.075, -1.0, HEAD)
    roofing_(s, "Body", [(y, arch_line(1.52, ZW - 0.01, 4.05, 4 if s.plain else 10)) for y in ((C0 - 0.24, C1 + 0.30) if s.plain else (C0 - 0.24, -3.45, C1 + 0.30))], PAINT2, MINT, 0.05)
    for sx in (1, -1):
        s.small("Body", tube([(sx * 1.52, C0 - 0.24, ZW - 0.035), (sx * 1.52, C1 + 0.30, ZW - 0.035)], 0.028, PAINT2, n=6))
    # on its roof: the horn, a beacon, a cowl, and somebody's suitcase
    if not s.plain:
        for i, (x, l, k) in enumerate(((-0.62, 0.42, 1.0), (-0.48, 0.54, 1.0), (-0.34, 0.34, -1.0))):
            s.add("Horn", spin([(0.022, 0.0), (0.024, l * 0.6), (0.045, l * 0.86), (0.082, l), (0.076, l), (0.0, l * 0.7)], BRASS, axis="y", at=(x, -2.45, 4.16 + i % 2 * 0.02), steps=16, sx=k, smooth=50))
        s.add("Horn", box((0.44, 0.10, 0.10), (-0.48, -2.47, 4.13), IRON, bevel=0.02, segments=1), box((0.10, 0.10, 0.12), (-0.48, -2.47, 4.05), IRON, bevel=0.0))
        s.hinge["Horn"] = Vector((-0.48, -2.47, 4.02))
        s.add("Beacon", cyl(0.11, 0.05, (0.42, -2.55, 4.04), IRON, verts=16), spin([(0.085, 0.0), (0.085, 0.11), (0.06, 0.155), (0.0, 0.165)], AMBER, axis="z", at=(0.42, -2.55, 4.065), steps=16, smooth=50))
        s.hinge["Beacon"] = Vector((0.42, -2.55, 4.03))
        add(cyl(0.13, 0.16, (0, -4.35, 4.10), GALV, verts=14), spin([(0.0, 0.10), (0.20, 0.02), (0.20, -0.01), (0.0, -0.01)], GALV, axis="z", at=(0, -4.35, 4.20), steps=14, smooth=30))
        s.add("Suitcase", box((0.62, 0.42, 0.20), (-0.55, -3.75, 4.12), BLANKET2, bevel=0.04, segments=2, rot=(0, 0, 0.2)), box((0.64, 0.05, 0.215), (-0.53, -3.64, 4.12), ROPE, bevel=0.0, rot=(0, 0, 0.2)),
              box((0.64, 0.05, 0.215), (-0.57, -3.86, 4.12), ROPE, bevel=0.0, rot=(0, 0, 0.2)))
        s.hinge["Suitcase"] = Vector((-0.55, -3.75, 4.02))
        add(tube([(0.95, -4.55, 3.92), (0.95, -4.62, 4.75)], 0.008, HAZARD, n=5))
    # ---- inside it
    s.seat(-0.90, -3.10, 2.50)
    s.seat(0.90, -3.10, 2.50)
    if not s.plain:
        s.notes["seats"] = []
        FL = 1.95
        add(box((2.68, 2.90, 0.05), (0, (C0 + C1) / 2, FL - 0.025), DECKM, bevel=0.0))
        for q in range(9):
            add(box((2.60, 0.02, 0.008), (0, C0 + 0.3 + q * 0.3, FL + 0.003), GALV, bevel=0.0))
        pilots(s, 0.90, -3.10, 2.50, w=0.50, m=GREENS, m2=GREENS2, belts=False, h=0.52)
        for sx in (1, -1):
            add(cyl(0.055, 0.42, (sx * 0.90, -3.26, FL + 0.20), GALV, verts=12), cyl(0.20, 0.03, (sx * 0.90, -3.26, FL + 0.015), IRON, verts=16))
            add(box((0.90, 0.02, 0.20), (sx * 0.45, C1 - 0.10, 3.72), MINT2, bevel=0.0, rot=(0.5, 0, 0)))
        # the desk: gauges, the throttle, two brake valves
        add(prism([(C1 - 0.03, FL), (C1 - 0.36, FL), (C1 - 0.42, 2.56), (C1 - 0.40, 2.66), (C1 - 0.03, 2.74)], "x", -1.32, -0.14, MINT2))
        add(prism([(C1 - 0.03, 2.70), (C1 - 0.26, 2.68), (C1 - 0.20, 2.98), (C1 - 0.03, 2.98)], "x", -0.92, -0.14, TRIM))
        for i in range(4):
            x = -0.83 + i * 0.20
            g = [spin([(0.085, 0.0), (0.085, -0.014), (0.076, -0.018), (0.072, -0.008), (0.0, -0.008)], CHROME, axis="y", at=(0, 0, 0), steps=16, smooth=40), spin([(0.071, -0.0095), (0.0, -0.0095)], PAPER, axis="y", at=(0, 0, 0), steps=16),
                 box((0.008, 0.004, 0.06), (0.0, -0.012, 0.022), REDM, bevel=0.0, rot=(0, 0.9 - i * 0.7, 0))]
            for a in range(7):
                q = -2.2 + a * 0.73
                g.append(box((0.005, 0.003, 0.014), (math.sin(q) * 0.058, -0.0115, math.cos(q) * 0.058), HAZARD, bevel=0.0, rot=(0, q, 0)))
            for o in g:
                turned(o, -0.20, "X")
                add(moved(o, (x, C1 - 0.235, 2.835)))
        add(box((0.20, 0.26, 0.10), (-0.36, C1 - 0.27, 2.71), TRIM, bevel=0.03, segments=1))
        s.add("Lever", box((0.030, 0.030, 0.26), (-0.36, C1 - 0.27, 2.86), GALV, bevel=0.0), sphere(0.040, (-0.36, C1 - 0.27, 3.00), REDM, segs=12, rings=8))
        s.hinge["Lever"] = Vector((-0.36, C1 - 0.27, 2.74))
        s.notes["moving"].append("Lever")
        for x, m in ((-1.16, BRASS), (-1.03, REDM)):
            add(cyl(0.035, 0.12, (x, C1 - 0.30, 2.74), BRASS, verts=12), box((0.025, 0.22, 0.02), (x, C1 - 0.38, 2.80), m, bevel=0.006, segments=1, rot=(0, 0, 0.3)), sphere(0.022, (x + 0.03, C1 - 0.49, 2.81), HAZARD, segs=8, rings=6))
        for i in range(6):
            add(box((0.022, 0.012, 0.04), (-1.26 + i * 0.06, C1 - 0.425, 2.45), [WHITEM, REDM, YELLOW][i % 3], bevel=0.0))
        flat_words(s, "FAST", (-0.36, C1 - 0.405, 2.645), 0.05, WHITEM, "-y")
        flat_words(s, "NO RETURNS", (-0.72, C1 - 0.405, 2.30), 0.07, WHITEM, "-y")
        # the cupboard with the electrics, and lunch on top of it
        add(box((1.14, 0.40, 1.00), (0.74, C1 - 0.23, FL + 0.50), MINT2, bevel=0.015, segments=1))
        for x in (0.46, 1.02):
            add(box((0.52, 0.012, 0.90), (x, C1 - 0.437, FL + 0.50), MINT, bevel=0.006, segments=1), box((0.03, 0.03, 0.14), (x + 0.20 * (1 if x < 0.7 else -1), C1 - 0.45, FL + 0.55), GALV, bevel=0.0))
        add(box((0.30, 0.006, 0.20), (0.46, C1 - 0.446, FL + 0.70), YELLOW, bevel=0.0))
        flat_words(s, "HIGH VOLTAGE", (0.46, C1 - 0.450, FL + 0.735), 0.038, HAZARD, "-y")
        flat_words(s, "LOW EXPECTATIONS", (0.46, C1 - 0.450, FL + 0.665), 0.028, HAZARD, "-y")
        add(cyl(0.045, 0.24, (0.98, C1 - 0.22, FL + 1.12), REDM, verts=12, bevel=0.01), cyl(0.036, 0.06, (0.98, C1 - 0.22, FL + 1.27), GALV, verts=12), cyl(0.036, 0.08, (0.82, C1 - 0.28, FL + 1.04), WHITEM, verts=12),
            box((0.26, 0.17, 0.13), (0.46, C1 - 0.24, FL + 1.065), BLANKET, bevel=0.03, segments=2), tube(curve([(0.38, C1 - 0.24, FL + 1.13), (0.38, C1 - 0.24, FL + 1.18), (0.54, C1 - 0.24, FL + 1.18), (0.54, C1 - 0.24, FL + 1.13)], 3), 0.010, GALV, n=5))
        # behind the seats: an extinguisher, a vest on a hook, a heater, the rules
        add(cyl(0.065, 0.36, (1.20, C0 + 0.14, FL + 0.28), REDM, verts=14, bevel=0.03), cyl(0.02, 0.06, (1.20, C0 + 0.14, FL + 0.49), GALV, verts=8), tube(curve([(1.20, C0 + 0.14, FL + 0.50), (1.11, C0 + 0.15, FL + 0.50), (1.10, C0 + 0.15, FL + 0.28)], 3), 0.010, HAZARD, n=5))
        add(box((0.34, 0.07, 0.52), (-0.78, C0 + 0.09, 2.32), YELLOW, bevel=0.03, segments=1), box((0.345, 0.075, 0.05), (-0.78, C0 + 0.09, 2.28), GALV, bevel=0.0), box((0.345, 0.075, 0.05), (-0.78, C0 + 0.09, 2.40), GALV, bevel=0.0))
        add(box((0.22, 0.012, 0.30), (0.36, C0 + 0.040, 2.30), PAPER, bevel=0.0))
        flat_words(s, "RULES", (0.36, C0 + 0.050, 2.41), 0.045, REDM, "y")
        for i, t in enumerate(("1 STAY ON THE RAILS", "2 THERE IS NO RULE 2", "3 NO PIVOTING")):
            flat_words(s, t, (0.36, C0 + 0.050, 2.34 - i * 0.05), 0.017, HAZARD, "y")
        add(box((0.50, 0.16, 0.30), (0.62, C0 + 0.12, FL + 0.16), IRON, bevel=0.02, segments=1))
        for i in range(8):
            add(box((0.03, 0.01, 0.22), (0.42 + i * 0.057, C0 + 0.205, FL + 0.16), HAZARD, bevel=0.0))
        add(box((0.50, 0.24, 0.05), (0, -3.45, 3.90), GALV, bevel=0.01, segments=1), box((0.42, 0.18, 0.02), (0, -3.45, 3.872), WARM, bevel=0.0))
        add(tube([(-1.22, -2.55, 3.72), (-1.215, -2.55, 3.28)], 0.007, ROPE, n=5), cyl(0.018, 0.08, (-1.215, -2.55, 3.25), REDM, verts=8))
    s.box((0, 0, 1.0), (2.8, 10.94, 0.9))
    s.box((0, 1.33, 2.15), (1.76, 6.6, 1.42))
    s.box((0, (C0 + C1) / 2, 2.74), (2.8, 3.06, 2.56))
    s.notes.update(l=11.1, w=2.9, wr=0.48, front=-3.3, rear=3.3, body=4.0, roof=4.1)
    s.notes["pipes"] = [[0.0, HT + 0.4, -1.55], [0.0, HT + 0.4, -0.35]]
    s.notes["loose"] = {"MirrorL": [2.6, 2.0], "MirrorR": [2.6, 2.0], "Beacon": [5.0, 3.0], "Horn": [6.5, 8.0], "Bell": [6.0, 14.0], "Suitcase": [3.4, 9.0], "Headlamp": [7.0, 10.0], "TailLamp": [7.0, 8.0]}


# ---------------------------------------------------------------- the boxcar

def boxcar(s):
    """Its door's on the right (+x); it slides towards the back."""
    tone(PAINT, "#A33A2A", 0.62, 0.05)
    tone(PAINT2, "#F3E8CF", 0.55, 0.05)
    add = lambda *o: s.add("Body", *o)
    F, T, W, L, D = 1.12, 3.75, 1.45, 5.0, 1.8       # floor, eaves, half width, half length, half a door
    OX = [mat("RailOxide%d" % i, c, 0.72, 0.05) for i, c in enumerate(("#A23B2B", "#97352A", "#AB4430", "#8E3127"))]
    steel = mat("RailBrace", "#6E2A22", 0.55, 0.25)
    # ---- what it stands on
    add(box((2.84, 9.96, 0.13), (0, 0, F - 0.085), FRAMEM, bevel=0.0), box((0.40, 10.3, 0.30), (0, 0, 0.84), GRIME, bevel=0.0))
    for sx in (1, -1):
        add(box((0.06, 9.98, 0.26), (sx * 1.42, 0, F - 0.10), steel, bevel=0.0))
        rivets(s, "Body", row((sx * 1.452, -4.8, F - 0.17), (sx * 1.452, 4.8, F - 0.17), 50), (sx, 0, 0), steel)
        # truss rods with their turnbuckles, and the brakes
        for x in (0.62, 1.05):
            bar(s, "Body", [(sx * x, 4.6, 0.94), (sx * x, 1.5, 0.52), (sx * x, -1.5, 0.52), (sx * x, -4.6, 0.94)], 0.020, GRIME, 6)
            s.small("Body", box((0.05, 0.34, 0.05), (sx * x, 0, 0.52), GRIME, bevel=0.0))
        for y in (1.5, -1.5):
            s.small("Body", box((0.08, 0.08, 0.44), (sx * 0.84, y, 0.72), GRIME, bevel=0.0), box((0.6, 0.10, 0.06), (sx * 0.84, y, 0.54), GRIME, bevel=0.0))
        for sg in (1, -1):
            # stirrups under the ladders
            bar(s, "Body", curve([(sx * 1.40, sg * 4.86, F - 0.12), (sx * 1.40, sg * 4.86, 0.52), (sx * 1.40, sg * 4.44, 0.52), (sx * 1.40, sg * 4.44, F - 0.12)], 3), 0.018, IRON)
    s.small("Body", spin([(0.0, 0.42), (0.14, 0.40), (0.17, 0.32), (0.17, -0.32), (0.14, -0.40), (0.0, -0.42)], GRIME, axis="y", at=(0.55, 0.3, 0.72), steps=14, smooth=50), cyl(0.15, 0.40, (-0.55, 0.5, 0.74), GRIME, rot=(R90, 0, 0), verts=14),
            tube([(-0.55, 0.3, 0.74), (-0.2, -1.4, 0.70)], 0.018, IRON, n=5))
    bogie(s, 3.2)
    bogie(s, -3.2)
    for sg in (1, -1):
        coupling(s, 5.02 * sg, sg)
    # ---- the walls: boards outside in a frame of steel, boards inside
    wy = (F + T) / 2
    for sx in (1, -1):
        lo, hi = (1.33, 1.42) if sx > 0 else (-1.42, -1.33)
        w = [([(-D, F - 0.02), (D, F - 0.02), (D, T - 0.22), (-D, T - 0.22)], None)] if sx > 0 else []
        if s.plain:
            add(prism([(-L, F - 0.02), (L, F - 0.02), (L, T), (-L, T)], "x", lo, hi, OX[0]))
        else:
            o = prism([(-L, F - 0.02), (L, F - 0.02), (L, T), (-L, T)], "x", lo, hi, OX[1])
            for p, _ in w:
                cut(o, prism(p, "x", lo - 0.2, hi + 0.2))
            repaint(o, CUT, steel)
            add(o)
        hole = [(L - D, L + D, 0.0, T - 0.22 - F)] if sx > 0 else []
        boards(s, "Body", (sx * 1.42, -L, F), (0, 1, 0), (0, 0, 1), (sx, 0, 0), 2 * L, T - F, 0.155, OX, 3 + sx, 0.016, 0.010, hole)
        if not s.plain:
            boards(s, "Lining", (sx * 1.33, -L + 0.1, F), (0, 0, 1), (0, 1, 0), (-sx, 0, 0), T - F, 2 * L - 0.2, 0.20, PLANKS, 11 + sx, 0.012, 0.008, [(0.0, T - 0.22 - F, L - 0.1 - D, L - 0.1 + D)] if sx > 0 else [])
        # the frame: posts, and a brace in every bay
        posts = [-4.95, -3.9, -2.85, -D - 0.06, D + 0.06, 4.95]       # (none where the name is)
        for y in posts:
            add(box((0.075, 0.12, T - F + 0.02), (sx * 1.468, y, wy), steel, bevel=0.0))
            rivets(s, "Body", row((sx * 1.506, y - 0.035, F + 0.1), (sx * 1.506, y - 0.035, T - 0.1), 9) + row((sx * 1.506, y + 0.035, F + 0.1), (sx * 1.506, y + 0.035, T - 0.1), 9), (sx, 0, 0), steel, 0.011, 0.007)
        for z in (F + 0.05, T - 0.05):
            add(box((0.085, 2 * L + 0.02, 0.11), (sx * 1.468, 0, z), steel, bevel=0.0))
        for y0, y1 in ((-4.9, -3.95), (-1.9, -2.8)):
            if not s.plain:
                add(sweep([(sx * 1.46, y0, F + 0.10), (sx * 1.46, y1, T - 0.10)], 0.055, 0.10, steel, up=Vector((0, 1, 0)), bev=0.0))
        # the ladder up its corner, a handle at the other
        ladder(s, "Body", (sx * 1.56, -4.44, F + 0.05), (sx * 1.56, -4.44, T + 0.02), (0, 0.17, 0), 7, GALV, 0.012, (sx * 0.08, 0, 0))
        for z in (0.10, 0.52):
            bar(s, "Body", curve([(sx * 1.50, 4.95, F + z), (sx * 1.58, 4.95, F + z), (sx * 1.58, 4.95, F + z + 0.36), (sx * 1.50, 4.95, F + z + 0.36)], 3), 0.012, GALV)
    # ---- the door, on rails above and below, and one just like it on the other side that's never opened
    def door(part, sx, x):
        d = D + 0.05
        s.add(part, box((0.05, 2 * d, T - F - 0.16), (sx * x, 0, wy - 0.07), OX[1], bevel=0.0))
        boards(s, part, (sx * (x + 0.025), -d, F + 0.02), (0, 1, 0), (0, 0, 1), (sx, 0, 0), 2 * d, T - F - 0.18, 0.18, OX[::-1], 21, 0.014, 0.009)
        for z in (F + 0.09, wy - 0.05, T - 0.24):
            s.add(part, box((0.045, 2 * d, 0.13), (sx * (x + 0.045), 0, z), steel, bevel=0.0))
        for y in (-d + 0.06, d - 0.06):
            s.add(part, box((0.05, 0.12, T - F - 0.16), (sx * (x + 0.047), y, wy - 0.07), steel, bevel=0.0))
        if s.plain:
            return
        s.add(part, sweep([(sx * (x + 0.044), -d + 0.1, F + 0.14), (sx * (x + 0.044), 0, wy - 0.10)], 0.04, 0.10, steel, up=Vector((0, 1, 0)), bev=0.0), sweep([(sx * (x + 0.044), d - 0.1, F + 0.14), (sx * (x + 0.044), 0, wy - 0.10)], 0.04, 0.10, steel, up=Vector((0, 1, 0)), bev=0.0))
        for y in (-1.25, 1.25):
            s.add(part, box((0.05, 0.16, 0.24), (sx * (x + 0.06), y, T - 0.13), IRON, bevel=0.0), cyl(0.075, 0.03, (sx * (x + 0.045), y, T + 0.02), GALV, rot=(0, R90, 0), verts=14))
        s.add(part, tube(curve([(sx * (x + 0.07), 1.52, F + 1.05), (sx * (x + 0.15), 1.52, F + 1.05), (sx * (x + 0.15), 1.52, F + 1.45), (sx * (x + 0.07), 1.52, F + 1.45)], 3), 0.016, GALV, n=6),
              box((0.04, 0.36, 0.07), (sx * (x + 0.085), 1.62, F + 0.80), GALV, bevel=0.01, segments=1), box((0.05, 0.10, 0.12), (sx * (x + 0.10), 1.76, F + 0.76), YELLOW, bevel=0.015, segments=1))
    if s.plain:
        door("Body", 1, 1.52)
    else:
        door("Door", 1, 1.535)
        s.hinge["Door"] = Vector((0, 0, 0))
        s.notes["moving"].append("Door")
    door("Body", -1, 1.49)
    add(box((0.05, 5.7, 0.08), (1.555, -0.95, T - 0.02), IRON, bevel=0.0), box((0.05, 5.7, 0.05), (1.555, -0.95, F - 0.03), IRON, bevel=0.0))
    add(box((0.05, 3.9, 0.08), (-1.52, 0, T + 0.03), IRON, bevel=0.0))
    # ---- its ends: pressed steel, a ladder, the brake wheel
    for sg in (1, -1):
        lo, hi = (4.94, 5.0) if sg > 0 else (-5.0, -4.94)
        ar = arch_line(1.42, T, 3.98, 4 if s.plain else 8)
        add(prism([(-1.42, F - 0.02), (1.42, F - 0.02)] + ar[::-1], "y", lo, hi, steel))
        if s.plain:
            continue
        for i in range(8):
            z = F + 0.22 + i * 0.315
            add(spin([(0.0, -1.30), (0.055, -1.20), (0.055, 1.20), (0.0, 1.30)], steel, axis="x", at=(0, sg * 5.0, z), steps=8, smooth=60))
        boards(s, "Lining", (-1.32, sg * 4.94, F), (0, 0, 1), (1, 0, 0), (0, -sg, 0), T - F + 0.06, 2.64, 0.20, PLANKS, 31 + sg, 0.012, 0.008)
        ladder(s, "Body", (1.10 * sg, sg * 5.14, F + 0.05), (1.10 * sg, sg * 5.14, T + 0.02), (0.17, 0, 0), 7, GALV, 0.012, (0, sg * 0.10, 0))
    if not s.plain:
        add(box((0.62, 0.34, 0.03), (-0.55, -5.20, 3.02), DECKM, bevel=0.0), tube([(-0.55, -5.20, 3.02), (-0.55, -5.20, 4.10)], 0.016, IRON, n=6))
        s.add("BrakeWheel", tube([(-0.55 + 0.21 * math.cos(2 * pi * i / 18), -5.20 + 0.21 * math.sin(2 * pi * i / 18), 4.12) for i in range(18)], 0.016, REDM, n=6, closed=True),
              *[tube([(-0.55, -5.20, 4.10), (-0.55 + 0.2 * math.cos(2 * pi * i / 5), -5.20 + 0.2 * math.sin(2 * pi * i / 5), 4.12)], 0.011, REDM, n=5) for i in range(5)])
        s.hinge["BrakeWheel"] = Vector((-0.55, -5.20, 4.10))
        bar(s, "Body", [(-0.55, -5.20, 3.02), (-0.55, -5.20, 1.02)], 0.012, IRON)
    # ---- the roof, ribbed, with boards to walk along
    k = 4 if s.plain else 8
    roofing_(s, "Body", [(-5.08, arch_line(1.54, T + 0.02, 4.05, k)), (5.08, arch_line(1.54, T + 0.02, 4.05, k))], ROOFM, PLANKS[1], 0.05)
    if not s.plain:
        for i in range(11):
            y = -4.9 + i * 0.98
            add(sweep([(x, y, z + 0.012) for x, z in arch_line(1.54, T + 0.02, 4.05, 8)], 0.055, 0.035, ROOFM, up=Vector((0, 1, 0)), bev=0.0) if False else hull([[Vector((x, yy, z + h)) for x, z in arch_line(1.545, T + 0.02, 4.05, 8)] for yy, h in ((y - 0.035, 0.0), (y - 0.02, 0.028), (y + 0.02, 0.028), (y + 0.035, 0.0))], ROOFM, "Rib", 20, caps=False))
        for i in range(5):
            add(prism([(-0.30, 4.10), (0.30, 4.10), (0.30, 4.13), (-0.30, 4.13)], "y", -4.95 + i * 1.99, -4.95 + i * 1.99 + 1.95, FLOORS[i % 4]))
        for x in (-0.10, 0.10):
            add(box((0.012, 9.9, 0.004), (x, 0, 4.131), HAZARD, bevel=0.0))
        for i in range(9):
            add(box((0.66, 0.05, 0.06), (0, -4.4 + i * 1.1, 4.07), IRON, bevel=0.0))
        for q in range(8):
            y = -4.2 + q * 1.2
            add(hull([[Vector((x, y + e, z - 0.055 - h)) for x, z in arch_line(1.33, T, 4.03, 6)] for e, h in ((-0.04, 0.0), (-0.04, 0.05), (0.04, 0.05), (0.04, 0.0))], PLANKS[3], "Carline", 20, caps=False))
    # ---- inside: a floor of thick boards, rails for the straps, two lamps in cages, advice
    if not s.plain:
        boards(s, "Lining", (-1.33, -4.94, F - 0.012), (0, 1, 0), (1, 0, 0), (0, 0, 1), 9.88, 2.66, 0.23, FLOORS, 5, 0.012, 0.006)
        add(box((0.14, 2 * D, 0.012), (1.38, 0, F + 0.004), GALV, bevel=0.0))
        for sx in (1, -1):
            for a, b in (((-4.85, -D - 0.1), (D + 0.1, 4.85)) if sx > 0 else ((-4.85, 4.85),)):
                for z in (F + 0.62, F + 1.60):
                    s.add("Lining", box((0.022, b - a, 0.11), (sx * 1.306, (a + b) / 2, z), GALV, bevel=0.0))
                    for i in range(int((b - a) / 0.30)):
                        s.add("Lining", box((0.004, 0.09, 0.03), (sx * 1.294, a + 0.2 + i * 0.30, z), HAZARD, bevel=0.0))
        for y in (-2.6, 2.6):
            s.add("Lining", cyl(0.10, 0.05, (0, y, 3.93), IRON, verts=14), sphere(0.075, (0, y, 3.88), WARM, scale=(1, 1, 0.9), segs=14, rings=8))
            for i in range(3):
                a = pi * i / 3
                s.add("Lining", tube(curve([(0.10 * math.cos(a), y + 0.10 * math.sin(a), 3.92), (0.10 * math.cos(a), y + 0.10 * math.sin(a), 3.78), (-0.10 * math.cos(a), y - 0.10 * math.sin(a), 3.78), (-0.10 * math.cos(a), y - 0.10 * math.sin(a), 3.92)], 3), 0.006, IRON, n=4))
        s.add("Lining", box((0.62, 0.012, 0.40), (0.0, 4.915, F + 1.72), WHITEM, bevel=0.0), box((0.62, 0.012, 0.40), (0.0, -4.915, F + 1.72), YELLOW, bevel=0.0))
        flat_words(s, "NO PIVOTING", (0, 4.906, F + 1.79), 0.085, REDM, "-y", "Lining")
        flat_words(s, "IN THIS VEHICLE", (0, 4.906, F + 1.66), 0.055, HAZARD, "-y", "Lining")
        flat_words(s, "IF IT RATTLES", (0, -4.906, F + 1.79), 0.075, HAZARD, "y", "Lining")
        flat_words(s, "IT'S LOADED", (0, -4.906, F + 1.66), 0.075, HAZARD, "y", "Lining")
    # ---- what's painted on it
    for sx in (1, -1):
        f = "x" if sx > 0 else "-x"
        x = sx * (1.4375 + (0.05 if s.plain else 0.0))
        flat_words(s, "FRAGILE", (x, 3.36, 3.13), 0.66, PAINT2, f, far=True)
        flat_words(s, "MOVERS", (x, 3.36, 2.50), 0.66, PAINT2, f, far=True)
        flat_words(s, "CAPY  40000 LB OF FEELINGS", (x, 3.36, 2.06), 0.135, PAINT2, f)
        flat_words(s, "LD LMT  ONE PIANO TOO MANY", (x, 3.36, 1.87), 0.135, PAINT2, f)
        flat_words(s, "RETURN WHEN EMPTY.  OR SAD.", (x, 3.36, 1.42), 0.125, PAINT2, f)
        c = -3.375
        flat_words(s, "FM", (x, c, 3.36), 0.36, PAINT2, f, far=True)
        flat_words(s, "4713", (x, c, 3.00), 0.36, PAINT2, f, far=True)
        flat_words(s, "THIS SIDE", (x, c, 1.68), 0.165, PAINT2, f)
        flat_words(s, "UP", (x, c, 1.46), 0.20, PAINT2, f)
        for q in (-0.22, 0.22):
            if not s.plain:
                add(prism([(c + q - 0.15, 2.30), (c + q, 2.58), (c + q + 0.15, 2.30), (c + q + 0.055, 2.30), (c + q + 0.055, 1.90), (c + q - 0.055, 1.90), (c + q - 0.055, 2.30)], "x", x - 0.002, x + 0.002, PAINT2))
    zl = 2 * L
    s.box((0, 0, F - 0.15), (2.9, zl, 0.30))
    s.box((-1.39, 0, wy), (0.12, zl, T - F))
    for sg in (1, -1):
        s.box((1.39, sg * (L + D) / 2, wy), (0.12, L - D, T - F))
        s.box((0, sg * (L - 0.06), wy), (2.9, 0.12, T - F))
    s.box((0, 0, T + 0.10), (2.9, zl, 0.16))
    s.box((0, 0, 0.72), (2.2, 9.8, 0.55))
    s.notes.update(l=10.6, w=3.1, wr=0.45, front=-3.2, rear=3.2, body=3.75, roof=4.13)
    s.notes["loose"] = {"BrakeWheel": [5.0, 6.0], "Door": [13.0, 160.0]}


# ---------------------------------------------------------------- the caboose

def caboose(s):
    """Where the crew lives: bunks, a stove, a table, and a lookout on the roof."""
    tone(PAINT, "#BE3A2B", 0.5, 0.05)
    tone(PAINT2, "#F3E8CF", 0.5, 0.05)
    add = lambda *o: s.add("Body", *o)
    F, T, W, B, E = 1.15, 3.42, 1.40, 3.10, 4.22      # floor, eaves, half width, half the body, half of it all
    RD = [mat("RailCab%d" % i, c, 0.55, 0.05) for i, c in enumerate(("#BE3A2B", "#B43528", "#C74332", "#AC3126"))]
    # ---- underneath
    add(box((2.74, 2 * E, 0.14), (0, 0, F - 0.10), FRAMEM, bevel=0.0), box((0.36, 2 * E + 0.2, 0.28), (0, 0, 0.84), GRIME, bevel=0.0))
    for sx in (1, -1):
        add(box((0.06, 2 * B + 0.04, 0.22), (sx * 1.38, 0, F - 0.10), PAINT, bevel=0.0))
        s.small("Body", box((0.62, 1.1, 0.36), (sx * 0.86, 0.1, 0.74), GRIME, bevel=0.02, segments=1), box((0.02, 1.0, 0.28), (sx * 1.178, 0.1, 0.74), FRAMEM, bevel=0.0))
        flat_words(s, "TOOLS & TEARS", (sx * 1.190, 0.1, 0.74), 0.11, PAINT2, "x" if sx > 0 else "-x")
    bogie(s, 2.55, 0.42, 0.72)
    bogie(s, -2.55, 0.42, 0.72)
    for sg in (1, -1):
        coupling(s, (E + 0.06) * sg, sg)

    # ---- the walls: windows down the sides, a door at either end that stands open
    wins = {1: [(-2.62, -1.98), (-0.92, -0.28), (0.52, 1.16), (1.98, 2.62)], -1: [(-2.62, -1.98), (-1.30, -0.66), (1.10, 1.74), (2.10, 2.62)]}
    for sx in (1, -1):
        lo, hi = (1.31, 1.385) if sx > 0 else (-1.385, -1.31)
        tag = "R" if sx > 0 else "L"
        w = [([(a, 2.05), (b, 2.05), (b, 2.86), (a, 2.86)], "Pane%d%s" % (i, tag)) for i, (a, b) in enumerate(wins[sx])]
        wall(s, "x", lo, hi, [(-B, F - 0.02), (B, F - 0.02), (B, T), (-B, T)], RD[0], w, PAINT2, PANELS[1], -sx, r=0.03, seal=0.05, proud=0.03)
        hs = [(a + B - 0.05, b + B + 0.05, 2.0 - F, 2.91 - F) for a, b in wins[sx]]
        if not s.plain:
            boards(s, "Body", (sx * 1.385, -B, F), (0, 1, 0), (0, 0, 1), (sx, 0, 0), 2 * B, T - F, 0.125, RD, 3 + sx, 0.012, 0.008, hs)
            boards(s, "Lining", (sx * 1.31, -B + 0.07, F), (0, 1, 0), (0, 0, 1), (-sx, 0, 0), 2 * B - 0.14, T - F, 0.15, PANELS, 7 + sx, 0.010, 0.006, [(a + B - 0.12, b + B - 0.02, 2.0 - F, 2.91 - F) for a, b in wins[sx]])
            for a, b in wins[sx]:
                y = (a + b) / 2
                add(box((0.06, b - a + 0.16, 0.05), (sx * 1.415, y, 2.90 + 0.05), PAINT2, bevel=0.0), box((0.10, b - a + 0.16, 0.04), (sx * 1.43, y, 2.00), PAINT2, bevel=0.0), box((0.02, 0.026, 0.82), (sx * 1.35, y, 2.455), PAINT2, bevel=0.0), box((0.02, b - a, 0.026), (sx * 1.35, y, 2.46), PAINT2, bevel=0.0))
                # curtains, half drawn
                for q in (-1, 1):
                    n = 5
                    p = [(sx * (1.265 - 0.018 * (i % 2)), y + q * ((b - a) / 2 + 0.03 - 0.045 * i)) for i in range(n)]
                    k = [(x, yy, 2.0) for x, yy in p] + [(x, yy, 2.93) for x, yy in p]
                    s.add("Lining", solid(k + k, [(i, i + 1, n + i + 1, n + i) for i in range(n - 1)] + [(3 * n + i, 3 * n + i + 1, 2 * n + i + 1, 2 * n + i) for i in range(n - 1)], BLANKET, "Curtain", 60, out=False))
                s.add("Lining", tube([(sx * 1.262, a - 0.08, 2.94), (sx * 1.262, b + 0.08, 2.94)], 0.010, BRASS, n=5))
        flat_words(s, "FRAGILE MOVERS", (sx * (1.402 + (0.05 if s.plain else 0)), 0.0, 3.145), 0.36, PAINT2, "x" if sx > 0 else "-x", far=True)
        flat_words(s, "CABOOSE NO. 2   (NO. 1 IS IN THE SEA)", (sx * 1.402, 0.0, 1.52), 0.15, PAINT2, "x" if sx > 0 else "-x")
        rivets(s, "Body", row((sx * 1.412, -B + 0.1, F - 0.05), (sx * 1.412, B - 0.1, F - 0.05), 32), (sx, 0, 0), PAINT)
    ar = arch_line(1.385, T, 3.66, 4 if s.plain else 8)
    for sg in (1, -1):
        lo, hi = (B - 0.07, B) if sg > 0 else (-B, -B + 0.07)
        dx = -0.42
        ws = [([(dx - 0.40, F + 0.0), (dx + 0.40, F + 0.0), (dx + 0.40, 3.16), (dx - 0.40, 3.16)], None), ([(0.44, 2.05), (1.02, 2.05), (1.02, 2.86), (0.44, 2.86)], "PaneE%d" % (1 if sg > 0 else 0))]
        wall(s, "y", lo, hi, [(-1.385, F - 0.02), (1.385, F - 0.02)] + ar[::-1], RD[1], ws, PAINT2, PANELS[1], -sg, r=0.02, seal=0.05, proud=0.02)
        if s.plain:
            continue
        # the door itself, folded back against the wall inside
        y = sg * (B - 0.14)
        s.add("Lining", box((0.74, 0.045, 1.96), (dx - 0.0 - 0.0, 0, 0), RD[2], bevel=0.012, segments=1) if False else box((0.05, 0.76, 1.96), (dx - 0.44, sg * (B - 0.50), F + 1.0), RD[2], bevel=0.012, segments=1))
        s.add("Lining", box((0.054, 0.44, 0.60), (dx - 0.44, sg * (B - 0.50), F + 1.45), BLANKET, bevel=0.0), box((0.09, 0.04, 0.10), (dx - 0.44, sg * (B - 0.80), F + 0.98), BRASS, bevel=0.01, segments=1))
    # ---- the platforms at its ends: railings, steps, a brake wheel, red lamps
    for sg in (1, -1):
        my = (B + E) / 2
        add(box((2.70, E - B, 0.05), (0, sg * my, F - 0.03), FRAMEM, bevel=0.0))
        if not s.plain:
            for i in range(6):
                add(box((1.86, 0.15, 0.022), (0, sg * (B + 0.10 + i * 0.172), F + 0.004), FLOORS[i % 4], bevel=0.0))
        for sx in (1, -1):
            for i, z in enumerate((0.42, 0.68, 0.93)):
                add(box((0.30, 0.62, 0.035), (sx * (1.30 - i * 0.05), sg * (my + 0.10), z), DECKM, bevel=0.0))
            s.small("Body", box((0.36, 0.025, 0.72), (sx * 1.24, sg * (my + 0.42), 0.76), PAINT, bevel=0.0), box((0.36, 0.025, 0.72), (sx * 1.24, sg * (my - 0.22), 0.76), PAINT, bevel=0.0))
            bar(s, "Body", curve([(sx * 1.36, sg * (B + 0.03), F + 0.10), (sx * 1.44, sg * (B + 0.06), F + 0.15), (sx * 1.44, sg * (B + 0.06), F + 1.25), (sx * 1.36, sg * (B + 0.03), F + 1.30)], 3), 0.016, YELLOW)
            # posts that hold the roof up, and the rail between them
            bar(s, "Body", [(sx * 1.32, sg * (E - 0.04), F), (sx * 1.32, sg * (E - 0.04), T + 0.08)], 0.024, YELLOW, 8, True)
            bar(s, "Body", [(sx * 0.34, sg * (E - 0.04), F), (sx * 0.34, sg * (E - 0.04), F + 0.98)], 0.018, YELLOW)
            for z in (F + 0.98, F + 0.55):
                bar(s, "Body", [(sx * 1.32, sg * (E - 0.04), z), (sx * 0.34, sg * (E - 0.04), z)], 0.016, YELLOW, 7, True)
            for i in range(4):
                bar(s, "Body", [(sx * (0.52 + i * 0.2), sg * (E - 0.04), F), (sx * (0.52 + i * 0.2), sg * (E - 0.04), F + 0.98)], 0.009, YELLOW, 5)
            # marker lamps: red to the back, green to the side
            if not s.plain:
                at = (sx * 1.46, sg * (B - 0.10), 2.95)
                add(cyl(0.075, 0.20, at, HAZARD, verts=14, bevel=0.01), cyl(0.05, 0.05, (at[0], at[1], at[2] + 0.12), HAZARD, verts=10), box((0.10, 0.04, 0.04), (sx * 1.42, at[1], at[2]), IRON, bevel=0.0))
                add(spin([(0.05, 0.0), (0.03, 0.018), (0.0, 0.022)], TAIL, axis="y", at=(at[0], at[1] + sg * 0.072, at[2]), steps=12, sx=sg), spin([(0.05, 0.0), (0.03, 0.018), (0.0, 0.022)], NAV_GREEN, axis="x", at=(at[0] + sx * 0.072, at[1], at[2]), steps=12, sx=sx))
        s.small("Body", tube([(lerp(-0.34, 0.34, i / 8), sg * (E - 0.04), F + 0.92 - 0.16 * (1 - (i / 4 - 1) ** 2)) for i in range(9)], 0.010, GALV, n=5))
        ladder(s, "Body", (0.86, sg * (E - 0.14), F + 0.98), (0.86, sg * (E - 0.14), T + 0.30), (0.18, 0, 0), 5, YELLOW, 0.012)
        if not s.plain:
            bx, by = -1.02, sg * (E - 0.16)
            add(tube([(bx, by, F), (bx, by, F + 1.18)], 0.018, IRON, n=7), tube([(bx + 0.20 * math.cos(2 * pi * i / 18), by + 0.20 * math.sin(2 * pi * i / 18), F + 1.20) for i in range(18)], 0.015, REDM, n=6, closed=True),
                *[tube([(bx, by, F + 1.18), (bx + 0.19 * math.cos(2 * pi * i / 5), by + 0.19 * math.sin(2 * pi * i / 5), F + 1.20)], 0.010, REDM, n=5) for i in range(5)])
    s.small("Body", box((1.10, 0.03, 0.36), (0, -E - 0.06, F + 0.76), PAINT2, bevel=0.01, segments=1))
    flat_words(s, "HOW'S MY PULLING?", (0, -E - 0.078, F + 0.84), 0.10, REDM, "y" if False else "-y")
    flat_words(s, "WAVE. WE LOVE THAT.", (0, -E - 0.078, F + 0.68), 0.075, HAZARD, "-y")

    # ---- the roof, with the lookout in the middle of it
    k = 4 if s.plain else 8
    c0, c1, CW, CT = -0.95, 1.15, 1.18, 4.42
    for a, b in ((-E - 0.06, c0), (c1, E + 0.06)):
        roofing_(s, "Body", [(a, arch_line(1.50, T + 0.02, 3.74, k)), (b, arch_line(1.50, T + 0.02, 3.74, k))], ROOFM, PANELS[2], 0.05)
    for sx in (1, -1):
        # (beside the lookout: what's left of it)
        pr = [p for p in arch_line(1.50, T + 0.02, 3.74, 16) if p[0] * sx >= CW - 0.12]
        add(hull([[Vector((x, y, z)) for x, z in pr] + [Vector((x, y, z - 0.05)) for x, z in pr[::-1]] for y in (c0, c1)], ROOFM, "Side", 30))
        if not s.plain:
            add(tube([(sx * 1.50, -E - 0.06, T), (sx * 1.50, E + 0.06, T)], 0.025, PAINT2, n=6))
        lo, hi = (CW - 0.05, CW) if sx > 0 else (-CW, -CW + 0.05)
        wall(s, "x", lo, hi, [(c0, 3.44), (c1, 3.44), (c1, CT), (c0, CT)], RD[0], [([(c0 + 0.14, 3.76), (0.02, 3.76), (0.02, 4.28), (c0 + 0.14, 4.28)], "PaneT%d" % (sx + 1)), ([(0.18, 3.76), (c1 - 0.14, 3.76), (c1 - 0.14, 4.28), (0.18, 4.28)], "PaneU%d" % (sx + 1))],
             PAINT2, PANELS[1], -sx, r=0.03, seal=0.04, proud=0.02)
    car = arch_line(CW, CT, 4.56, k)
    for sg, y in ((1, c1), (-1, c0)):
        lo, hi = (y - 0.05, y) if sg > 0 else (y, y + 0.05)
        wall(s, "y", lo, hi, [(-CW, 3.44), (CW, 3.44)] + car[::-1], RD[0], [([(q * 0.12, 3.82), (q * 0.94, 3.82), (q * 0.94, 4.30), (q * 0.12, 4.30)], "PaneV%d%d" % (sg + 1, q + 1)) for q in (1, -1)], PAINT2, PANELS[1], -sg, r=0.03, seal=0.04, proud=0.02)
    roofing_(s, "Body", [(c0 - 0.14, arch_line(CW + 0.14, CT + 0.01, 4.62, k)), (c1 + 0.14, arch_line(CW + 0.14, CT + 0.01, 4.62, k))], ROOFM, PANELS[2], 0.045)
    add(spin([(0.07, 3.0), (0.07, 4.62), (0.11, 4.62), (0.11, 4.66), (0.07, 4.66), (0.07, 4.76), (0.0, 4.76)] if not s.plain else [(0.07, 3.6), (0.07, 4.7), (0.0, 4.7)], SOOT, axis="z", at=(0.98, 1.95, 0), steps=6 if s.plain else 12, smooth=40))
    s.small("Body", spin([(0.0, 0.10), (0.15, 0.0), (0.15, -0.02), (0.0, -0.02)], SOOT, axis="z", at=(0.98, 1.95, 4.82), steps=12, smooth=30))
    s.notes["pipes"] = [[0.98, 4.9, -1.95]]

    # ---- inside
    if not s.plain:
        L = "Lining"
        lin = lambda *o: s.add(L, *o)
        boards(s, L, (-1.31, -B + 0.02, F - 0.010), (1, 0, 0), (0, 1, 0), (0, 0, 1), 2.62, 2 * B - 0.04, 0.16, FLOORS, 9, 0.010, 0.005)
        # two bunks on the left, one over the other
        for z, m in ((F + 0.42, BLANKET), (F + 1.34, BLANKET2)):
            lin(box((0.72, 1.86, 0.05), (-0.94, 2.02 - 0.10, z), PANELS[3], bevel=0.0), box((0.68, 1.80, 0.13), (-0.94, 1.92, z + 0.09), PILLOW, bevel=0.04, segments=2), box((0.70, 1.26, 0.07), (-0.935, 1.68, z + 0.14), m, bevel=0.03, segments=2),
                box((0.44, 0.30, 0.10), (-0.95, 2.62, z + 0.20), PILLOW, bevel=0.045, segments=2), box((0.03, 1.86, 0.16), (-0.575, 1.92, z + 0.03), PANELS[0], bevel=0.0))
        for y in (1.0, 2.84):
            lin(box((0.06, 0.06, 1.75), (-0.58, y, F + 0.87), PANELS[3], bevel=0.0))
        lin(box((0.70, 1.80, 0.34), (-0.94, 1.92, F + 0.19), PANELS[1], bevel=0.0))
        for y in (1.48, 2.36):
            lin(box((0.012, 0.80, 0.26), (-0.586, y, F + 0.19), PANELS[2], bevel=0.0), box((0.03, 0.14, 0.02), (-0.572, y, F + 0.22), BRASS, bevel=0.0))
        # the stove, a pot of coffee on it, and wood
        lin(box((0.52, 0.52, 0.52), (0.98, 1.95, F + 0.44), SOOT, bevel=0.03, segments=1), box((0.60, 0.60, 0.04), (0.98, 1.95, F + 0.72), SOOT, bevel=0.01, segments=1), box((0.80, 0.80, 0.03), (0.98, 1.95, F + 0.015), GALV, bevel=0.0))
        for q in ((0.2, 0.2), (-0.2, 0.2), (0.2, -0.2), (-0.2, -0.2)):
            lin(cyl(0.025, 0.18, (0.98 + q[0], 1.95 + q[1], F + 0.10), SOOT, verts=8))
        lin(box((0.02, 0.30, 0.22), (0.715, 1.95, F + 0.44), IRON, bevel=0.01, segments=1), box((0.012, 0.22, 0.10), (0.702, 1.95, F + 0.44), FIREM, bevel=0.0), tube([(0.98, 1.95, F + 0.72), (0.98, 1.95, 3.60)], 0.07, SOOT, n=12))
        lin(spin([(0.09, 0.0), (0.10, 0.02), (0.075, 0.20), (0.05, 0.22), (0.0, 0.24)], BLANKET, axis="z", at=(0.90, 1.80, F + 0.745), steps=14, smooth=50), tube(curve([(0.82, 1.80, F + 0.80), (0.74, 1.80, F + 0.83), (0.74, 1.80, F + 0.92), (0.83, 1.80, F + 0.93)], 3), 0.010, BLANKET, n=5))
        for i in range(6):
            lin(cyl(0.055, 0.42, (1.08, 2.58 + (i % 3) * 0.115 - (0.06 if i > 2 else 0), F + 0.07 + (i // 3) * 0.10), PLANKS[i % 4], rot=(0, R90, 0), verts=8))
        # the desk: a lamp, the log, a radio; a chair
        lin(box((0.62, 1.10, 0.05), (0.98, -2.30, F + 0.74), PANELS[0], bevel=0.01, segments=1), box((0.56, 0.05, 0.72), (0.98, -2.82, F + 0.36), PANELS[1], bevel=0.0), box((0.56, 0.34, 0.68), (0.98, -1.95, F + 0.36), PANELS[1], bevel=0.0))
        for i in range(3):
            lin(box((0.012, 0.30, 0.19), (0.695, -1.95, F + 0.16 + i * 0.215), PANELS[2], bevel=0.0), box((0.03, 0.08, 0.02), (0.68, -1.95, F + 0.18 + i * 0.215), BRASS, bevel=0.0))
        lin(box((0.24, 0.34, 0.03), (0.86, -2.36, F + 0.78), PAPER, bevel=0.0, rot=(0, 0, 0.1)), box((0.18, 0.34, 0.20), (1.16, -2.66, F + 0.865), TRIM, bevel=0.02, segments=1), cyl(0.05, 0.01, (1.065, -2.72, F + 0.89), GALV, rot=(0, R90, 0), verts=12), box((0.01, 0.12, 0.05), (1.068, -2.58, F + 0.90), WARM, bevel=0.0))
        lin(cyl(0.07, 0.02, (1.12, -2.00, F + 0.775), BRASS, verts=14), tube(curve([(1.12, -2.00, F + 0.78), (1.12, -2.00, F + 1.10), (0.98, -2.05, F + 1.16)], 4), 0.012, BRASS, n=6), spin([(0.03, 0.07), (0.11, -0.05), (0.105, -0.055), (0.0, 0.05)], GREENS, axis="z", at=(0.96, -2.06, F + 1.13), steps=16, smooth=50), sphere(0.035, (0.96, -2.06, F + 1.10), WARM, segs=10, rings=6))
        cx, cy = 0.42, -2.36
        lin(box((0.42, 0.42, 0.05), (cx, cy, F + 0.46), PANELS[3], bevel=0.02, segments=1), box((0.05, 0.42, 0.50), (cx - 0.20, cy, F + 0.74), PANELS[3], bevel=0.02, segments=1))
        for q in ((0.17, 0.17), (-0.17, 0.17), (0.17, -0.17), (-0.17, -0.17)):
            lin(cyl(0.02, 0.44, (cx + q[0], cy + q[1], F + 0.22), PANELS[3], verts=7))
        # a table with a bench either side, cards on it
        lin(box((0.74, 0.62, 0.045), (-0.93, -1.50, F + 0.72), PANELS[0], bevel=0.012, segments=1), cyl(0.04, 0.70, (-0.93, -1.50, F + 0.36), IRON, verts=10))
        for y, q in ((-2.18, -1), (-0.82, 1)):
            lin(box((0.74, 0.40, 0.42), (-0.93, y, F + 0.21), PANELS[1], bevel=0.0), box((0.74, 0.42, 0.09), (-0.93, y, F + 0.46), GREENS, bevel=0.035, segments=2), box((0.74, 0.09, 0.56), (-0.93, y + q * 0.20, F + 0.78), GREENS, bevel=0.035, segments=2))
        for i in range(5):
            lin(box((0.06, 0.09, 0.002), (-0.80 - i * 0.045, -1.38 + i * 0.012, F + 0.746 + i * 0.001), PAPER, bevel=0.0, rot=(0, 0, 0.5 - i * 0.22)))
        lin(cyl(0.038, 0.09, (-0.66, -1.66, F + 0.79), REDM, verts=12), cyl(0.038, 0.09, (-1.12, -1.32, F + 0.79), BLANKET, verts=12))
        s.seats_ = None
        # the lookout: two seats up a ladder
        for sx in (1, -1):
            lin(box((0.62, 1.96, 0.05), (sx * 0.98, 0.10, F + 1.86), PANELS[3], bevel=0.0), box((0.05, 1.96, 0.10), (sx * 0.68, 0.10, F + 1.84), PANELS[0], bevel=0.0))
            for q in (-0.86, 1.06):
                lin(box((0.06, 0.06, 1.86), (sx * 0.70, q, F + 0.93), PANELS[3], bevel=0.0))
            for q, y in ((1, 0.62), (-1, -0.42)):
                lin(box((0.50, 0.44, 0.09), (sx * 0.90, y, F + 2.28), GREENS, bevel=0.035, segments=2), box((0.44, 0.38, 0.32), (sx * 0.90, y, F + 2.06), PANELS[1], bevel=0.0))
            ladder(s, L, (sx * 0.665, 0.10, F), (sx * 0.665, 0.10, F + 1.86), (0, 0.17, 0), 6, IRON, 0.012)
        # lamps, a clock, a picture of the first caboose, coats
        for y in (-2.2, 2.2):
            lin(cyl(0.09, 0.04, (0, y, 3.62), BRASS, verts=14), sphere(0.08, (0, y, 3.55), WARM, scale=(1, 1, 0.8), segs=14, rings=8))
        lin(cyl(0.14, 0.04, (0.73, -B + 0.10, F + 1.95), BRASS, rot=(R90, 0, 0), verts=18), cyl(0.12, 0.01, (0.73, -B + 0.125, F + 1.95), PAPER, rot=(R90, 0, 0), verts=18), box((0.012, 0.004, 0.09), (0.73, -B + 0.133, F + 1.985), HAZARD, bevel=0.0), box((0.06, 0.004, 0.012), (0.755, -B + 0.133, F + 1.95), HAZARD, bevel=0.0))
        lin(box((0.46, 0.02, 0.34), (0.74, B - 0.09, F + 1.95) if False else (0.74, B - 0.09, F + 0.62), PANELS[3], bevel=0.0), box((0.40, 0.012, 0.28), (0.74, B - 0.102, F + 0.62), BLANKET, bevel=0.0))
        flat_words(s, "CABOOSE NO. 1", (0.74, B - 0.110, F + 0.70), 0.045, PAPER, "-y", L)
        flat_words(s, "GLUG", (0.74, B - 0.110, F + 0.58), 0.07, PAPER, "-y", L)
    s.box((0, 0, F - 0.15), (2.78, 2 * E, 0.30))
    for sx in (1, -1):
        s.box((sx * 1.35, 0, (F + T) / 2 + 0.03), (0.10, 2 * B, T - F + 0.06))
    for sg in (1, -1):
        y = sg * (B - 0.04)
        s.box((0.70, y, (F + T) / 2 + 0.1), (1.40, 0.10, T - F + 0.2))
        s.box((-1.11, y, (F + T) / 2 + 0.1), (0.56, 0.10, T - F + 0.2))
        s.box((-0.42, y, 3.36), (0.84, 0.10, 0.36))
        s.box((sg * 0.0 + 0.83, sg * (E - 0.04), F + 0.5), (0.98, 0.08, 1.0))
        s.box((-0.83, sg * (E - 0.04), F + 0.5), (0.98, 0.08, 1.0))
        s.box((0, sg * (E + c1) / 2, 3.58), (2.9, E - c1 + 0.1, 0.22))
    s.box((-0.94, 1.92, F + 0.28), (0.74, 1.86, 0.56))
    s.box((-0.94, 1.92, F + 1.38), (0.74, 1.86, 0.20))
    s.box((0.98, 1.95, F + 0.40), (0.56, 0.56, 0.74))
    s.box((0.98, -2.30, F + 0.40), (0.62, 1.10, 0.78))
    s.box((-0.93, -1.50, F + 0.70), (0.74, 0.60, 0.10))
    s.box((-0.93, -2.18, F + 0.25), (0.74, 0.42, 0.50))
    s.box((-0.93, -0.82, F + 0.25), (0.74, 0.42, 0.50))
    for sx in (1, -1):
        s.box((sx * 0.98, 0.10, F + 1.86), (0.62, 1.96, 0.08))
        s.box((sx * 1.155, 0.10, 3.94), (0.06, 2.10, 1.0))
    for y in (c0, c1):
        s.box((0, y, 4.0), (2.36, 0.06, 0.9))
    s.box((0, 0.10, 4.55), (2.6, 2.36, 0.12))
    s.notes["seats"] = [[-0.80, F + 0.50, 2.18], [-0.80, F + 0.50, 0.82], [0.90, F + 2.33, -0.62], [0.90, F + 2.33, 0.42]]
    s.notes.update(l=8.7, w=2.9, wr=0.42, front=-2.55, rear=2.55, body=3.7, roof=4.6)


FIREM = mat("RailFire", "#FF7A1E", 0.6, emit="#FF7A1E")

if __name__ == "__main__":
    run({"rail_engine": engine, "rail_boxcar": boxcar, "rail_caboose": caboose})
