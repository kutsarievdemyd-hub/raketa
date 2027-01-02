"""What the farms and the golf course get about on: JOHN DENT the tractor, and a golf cart. And a kart, for TURN! TURN! TURN!

Run (Blender 4.x):
    ONLY=tractor blender -b --python pivot-game/tools/make_tractors.py
Then: ONLY=tractor godot --headless --script ../tools/car_bake.gd (from pivot-game/godot).

They're cars like the others (car_model.gd), only open ones: no skins to cut doors out of, so they're put
together out of plain parts the way the forklift is (make_machines.py).
"""
import math
import os
import sys
import time

from mathutils import Matrix, Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from make_machines import *  # noqa: E402,F401,F403
from make_machines import BRASS_, DARK, WORN, Machine, deg  # noqa: E402
from make_big_cars import R90  # noqa: E402

RIM = mat("TractorRim", "#F2C12E", 0.42)
STRAW = mat("Straw", "#D9B45A", 0.95)
SAIL = mat("CartSail", "#F7F1E1", 0.75)
TURF = mat("CartTurf", "#4E9A46", 0.95)
BAGS = [mat("GolfBagR", "#B8332E", 0.6), mat("GolfBagN", "#2C3E63", 0.6)]
WHEELS4 = (("F", 1, "R"), ("F", -1, "L"), ("R", 1, "R"), ("R", -1, "L"))


def side_view(s, pts, half, m, bevel=0.03, r=0.03, name="Side"):
    """A drawing seen from the side, (forward, up), pushed out to `half` on either side."""
    return finish(prism(rounded(pts, r, 3), "x", -half, half, m, name), None, bevel=bevel, segments=3, smooth=True)


def lamp(at, r, m=HEAD, face=1.0, shell=CHROME):
    """A round lamp looking forward (or back)."""
    x, y, z = at
    return [finish(spin([(0.0, -0.10), (r * 0.5, -0.095), (r, -0.02), (r, 0.0), (r * 0.9, 0.006)], shell, axis="y", at=at, steps=22, smooth=60, sx=1.0)) if face > 0 else
            cyl(r, 0.05, (x, y + 0.02, z), shell, rot=(R90, 0, 0), verts=22), cyl(r * 0.88, 0.012, (x, y + 0.004 * face, z), m, rot=(R90, 0, 0), verts=22)]


# ------------------------------------------------------------------ JOHN DENT

T_F, T_R = 0.42, 0.78          # its front wheels and its back ones


def tractor(s):
    B, paint = "Body", s.paint
    yf, yr = s.yf, s.yr
    # what everything's bolted to: the gearbox, the axles, the engine
    s.add(B, box((0.42, 1.55, 0.40), (0, -0.42, 0.80), DARK, bevel=0.05, segments=2), cyl(0.17, 1.02, (0, yr, T_R), DARK, rot=(0, R90, 0), verts=22), cyl(0.22, 0.44, (0, yr, T_R), DARK, rot=(0, R90, 0), verts=22, bevel=0.02),
          box((0.16, 0.62, 0.20), (0, 1.06, 0.62), DARK, bevel=0.03, segments=1), box((1.02, 0.13, 0.11), (0, yf, 0.50), DARK, bevel=0.02, segments=1))
    for sx in (-1, 1):
        s.add(B, cyl(0.035, 0.24, (sx * 0.47, yf, 0.50), IRON, verts=12), cyl(0.05, 0.16, (sx * 0.52, yf, T_F), IRON, rot=(0, R90, 0), verts=12), tube([(sx * 0.46, yf - 0.10, 0.40), (0.0, yf - 0.12, 0.40)], 0.014, WORN, n=8))
    s.engine_at(0.78, 0.84, 0.40, 0.92, 0.42)
    s.add(B, box((0.44, 0.95, 0.16), (0, 0.78, 0.66), IRON, bevel=0.03, segments=1), tube([(0.23, 0.45, 0.98), (0.27, 0.70, 0.96), (0.27, 0.98, 0.96), (0.22, 1.10, 1.06)], 0.035, WORN, n=10),
          cyl(0.055, 0.16, (-0.26, 0.98, 0.86), WHITEM, verts=16), cyl(0.10, 0.05, (0.0, 1.27, 0.86), IRON, rot=(R90, 0, 0), verts=20), tube([(-0.23, 0.50, 0.70), (-0.27, 0.62, 0.98), (-0.22, 0.80, 1.02)], 0.016, BLACK, n=6))
    # the bonnet: a part of its own, it's been open more than shut
    H = "Hood"
    shape = [(-0.31, 0.98), (0.31, 0.98), (0.31, 1.30), (0.20, 1.44), (-0.20, 1.44), (-0.31, 1.30)]
    s.add(H, finish(prism(rounded(shape, 0.06, 4), "y", 0.24, 1.46, paint, "Bonnet"), None, bevel=0.03, segments=3, smooth=True))
    s.hinge[H] = Vector((0, 0.26, 1.42))
    for sx in (-1, 1):
        s.add(H, box((0.012, 1.10, 0.035), (sx * 0.312, 0.85, 1.285), RIM, bevel=0.0))
        s.words_at(H, "JOHN DENT", (sx * 0.3125, 0.95, 1.13), 0.140, RIM, "x", sx)
        for i in range(4):
            s.add(H, box((0.012, 0.022, 0.10), (sx * 0.312, 0.30 + i * 0.045, 1.13), BLACK, bevel=0.0))
    # its face: bars, a badge, and two lamps on stalks
    G = "Grille"
    s.add(G, finish(prism(rounded([(-0.29, 0.70), (0.29, 0.70), (0.29, 1.30), (0.19, 1.42), (-0.19, 1.42), (-0.29, 1.30)], 0.05, 3), "y", 1.44, 1.52, paint, "Face"), None, bevel=0.018, segments=2, smooth=True),
          box((0.44, 0.02, 0.52), (0, 1.518, 1.00), BLACK, bevel=0.01, segments=1))
    for i in range(9):
        s.add(G, box((0.016, 0.022, 0.50), (-0.20 + i * 0.05, 1.530, 1.00), RIM, bevel=0.004, segments=1))
    s.add(G, cyl(0.055, 0.014, (0, 1.528, 1.345), RIM, rot=(R90, 0, 0), verts=22), face_of(text("JD", (0, 1.537, 1.345), 0.05, INK, rot=(R90, 0, math.pi), extrude=0.001), Vector((0, 1, 0))))
    for sx in (-1, 1):
        s.add(B, tube([(sx * 0.28, 1.36, 1.04), (sx * 0.42, 1.38, 1.10)], 0.018, DARK, n=8), *lamp((sx * 0.44, 1.46, 1.14), 0.095))
        s.blocks.append(((0.17, 0.10, 0.17), (sx * 0.44, 1.42, 1.14), HEAD))
    s.add(B, box((0.52, 0.10, 0.20), (0, 1.60, 0.60), DARK, bevel=0.03, segments=1), box((0.34, 0.14, 0.30), (0, 1.62, 0.62), paint, bevel=0.03, segments=2))       # (the weight in front)
    s.words_at(B, "OOF", (0, 1.6925, 0.62), 0.13, RIM, "y", 1)
    # the pipe, with a lid that never stops rattling, and what it breathes through
    s.add("Exhaust", cyl(0.032, 0.95, (0.17, 1.02, 1.86), WORN, verts=14), finish(cyl(0.072, 0.40, (0.17, 1.02, 1.78), IRON, verts=22, bevel=0.012)), tube([(0.17, 1.02, 2.30), (0.17, 0.98, 2.40)], 0.034, WORN, n=12), cyl(0.045, 0.008, (0.17, 0.955, 2.445), IRON, rot=(deg(62), 0, 0), verts=14))
    s.hinge["Exhaust"] = Vector((0.17, 1.02, 1.42))
    s.add(B, cyl(0.036, 0.30, (-0.16, 0.62, 1.56), DARK, verts=14), finish(cyl(0.075, 0.12, (-0.16, 0.62, 1.74), DARK, verts=20, bevel=0.02)))
    # behind it: the tank, the dash, a wheel, levers for everything
    s.add(B, side_view(s, [(0.24, 0.96), (0.02, 0.96), (-0.02, 1.22), (0.06, 1.46), (0.24, 1.46)], 0.30, paint, 0.03, 0.03, "Cowl"),
          box((0.46, 0.012, 0.16), (0, -0.002, 1.345), DASHM, bevel=0.004, segments=1, rot=(-0.32, 0, 0)), tube([(0, 0.02, 1.20), (0, -0.20, 1.40)], 0.028, DASHM, n=10))
    for i, (x, m, r) in enumerate(((-0.14, LCD, 0.045), (0.0, HUB, 0.036), (0.13, HUB, 0.036))):
        s.add(B, cyl(r * 1.18, 0.012, (x, -0.010, 1.362), CHROME, rot=(R90 - 0.32, 0, 0), verts=20), cyl(r, 0.016, (x, -0.012, 1.362), m, rot=(R90 - 0.32, 0, 0), verts=20))
    for i, (x, y, z, m) in enumerate(((0.26, -0.20, 1.26, REDM), (0.32, -0.26, 1.20, INK), (-0.28, -0.14, 1.22, INK), (0.12, -0.10, 1.12, RIM))):
        s.add(B, tube([(x, y + 0.10, 0.92), (x, y + 0.04, z - 0.08), (x, y, z)], 0.010, CHROME, n=6), sphere(0.026, (x, y, z), m, segs=12, rings=8))
    s.add("SteeringWheel", steering(0, -0.21, 1.42, 0.205, 38.0))
    s.hinge["SteeringWheel"] = None
    # somewhere to stand, somewhere to sit
    s.add(B, box((1.02, 0.86, 0.04), (0, -0.16, 0.66), DARK, bevel=0.008, segments=1))
    for i in range(5):
        for j in range(8):
            if abs(-0.42 + j * 0.12) > 0.2:
                s.add(B, box((0.05, 0.012, 0.006), (-0.42 + j * 0.12, -0.46 + i * 0.14, 0.683), WORN, bevel=0.0, rot=(0, 0, 0.8 if (i + j) % 2 else -0.8)))
    for sx in (-1, 1):
        s.add(B, box((0.26, 0.24, 0.03), (sx * 0.62, 0.10, 0.44), DARK, bevel=0.006, segments=1), box((0.03, 0.04, 0.24), (sx * 0.50, 0.18, 0.55), DARK, bevel=0.0), box((0.03, 0.04, 0.24), (sx * 0.50, 0.02, 0.55), DARK, bevel=0.0),
              box((0.13, 0.20, 0.02), (sx * 0.26, 0.16, 0.76), WORN, bevel=0.006, segments=1, rot=(0.7, 0, 0)))
    for i in range(5):
        s.add(B, torus_(0.055, 0.010, (0, -0.60, 0.92 + i * 0.026), WORN))
    s.add(B, *seat(0, -0.38, 1.16, 0.50, 0.42, BLACK, SEAT2, head=False), box((0.10, 0.40, 0.05), (0, -0.60, 1.01), DARK, bevel=0.01, segments=1))
    s.seats = [(0, -0.58, 1.16)]
    s.dash = [0.0, 1.34]
    # wings over the back wheels, with somewhere to put a sandwich
    for sx in (-1, 1):
        ro, ri = T_R + 0.10, T_R + 0.075
        arc = [(yr + ro * math.cos(a), T_R + ro * math.sin(a)) for a in (deg(18 + 150.0 * i / 20) for i in range(21))]
        inn = [(yr + ri * math.cos(a), T_R + ri * math.sin(a)) for a in (deg(168 - 150.0 * i / 20) for i in range(21))]
        s.add(B, finish(prism(arc + inn, "x", *sorted((sx * 0.46, sx * 0.94)), paint, "Wing"), None, bevel=0.010, segments=1))
        cheek = [(yr + ro * math.cos(a), T_R + ro * math.sin(a)) for a in (deg(18 + 150.0 * i / 20) for i in range(21))] + [(yr - 0.60, 0.98), (yr + 0.62, 0.70)]
        s.add(B, prism(cheek, "x", *sorted((sx * 0.455, sx * 0.475)), paint, "Cheek"))
        s.add(B, box((0.12, 0.05, 0.07), (sx * 0.72, yr - 0.80, 1.22), BLACK, bevel=0.01, segments=1), box((0.10, 0.012, 0.05), (sx * 0.72, yr - 0.828, 1.22), TAIL, bevel=0.0),
              box((0.10, 0.05, 0.07), (sx * 0.72, yr + 0.72, 1.30), BLACK, bevel=0.01, segments=1), box((0.08, 0.012, 0.05), (sx * 0.72, yr + 0.748, 1.30), AMBER, bevel=0.0))
        s.blocks += [((0.46, 0.62, 0.05), (sx * 0.70, yr, T_R + ro), paint), ((0.46, 0.60, 0.05), (sx * 0.70, yr + 0.55, T_R + 0.66), paint, (deg(-48), 0, 0)), ((0.46, 0.60, 0.05), (sx * 0.70, yr - 0.55, T_R + 0.66), paint, (deg(48), 0, 0))]
    # the bar that keeps the sky off you, and a roof on it that keeps the rain off as well
    for sx in (-1, 1):
        s.add(B, sweep([(sx * 0.42, -1.02, 0.96), (sx * 0.47, -1.04, 1.40), (sx * 0.47, -1.02, 2.42)], 0.06, 0.06, DARK, "Bar", bev=0.012), sweep([(sx * 0.29, 0.14, 1.40), (sx * 0.45, 0.10, 1.60), (sx * 0.47, 0.06, 2.42)], 0.035, 0.035, DARK, "Post", bev=0.008))
        s.blocks += [((0.06, 0.06, 1.44), (sx * 0.47, -1.03, 1.70), DARK), ((0.035, 0.035, 0.90), (sx * 0.46, 0.08, 1.97), DARK)]
    C = "Canopy"
    s.add(C, finish(box((1.20, 1.44, 0.07), (0, -0.48, 2.45), WHITEM, bevel=0.0), None, bevel=0.03, segments=3, smooth=True), box((1.21, 1.45, 0.022), (0, -0.48, 2.45), paint, bevel=0.0))
    s.hinge[C] = Vector((0, -0.48, 2.42))
    s.add(C, cyl(0.062, 0.03, (0.42, -1.02, 2.50), BLACK, verts=16), finish(spin([(0.0, 0.0), (0.054, 0.0), (0.052, 0.09), (0.034, 0.12), (0.0, 0.124)], MARK_A, axis="z", at=(0.42, -1.02, 2.512), steps=16)))
    # behind: who's in a hurry can read something
    s.add(B, box((0.72, 0.014, 0.30), (0, -1.075, 1.72), RIM, bevel=0.0), box((0.96, 0.03, 0.03), (0, -1.055, 1.88), DARK, bevel=0.0), box((0.96, 0.03, 0.03), (0, -1.055, 1.56), DARK, bevel=0.0))
    s.words_at(B, "I'M NOT SLOW.\nYOU'RE EARLY.", (0, -1.083, 1.765), 0.088, INK, "y", -1)
    s.add(B, box((0.20, 0.30, 0.06), (0, -1.52, 0.50), DARK, bevel=0.01, segments=1), cyl(0.045, 0.05, (0, -1.62, 0.55), WORN, verts=14), sphere(0.045, (0, -1.62, 0.60), WORN, segs=14, rings=10))
    for sx in (-1, 1):
        s.add(B, tube([(sx * 0.22, -1.02, 0.62), (sx * 0.34, -1.40, 0.50), (sx * 0.36, -1.62, 0.50)], 0.026, DARK, n=8), tube([(sx * 0.30, -1.34, 0.52), (sx * 0.26, -1.10, 1.02)], 0.016, WORN, n=8))
    s.add(B, tube([(0, -1.04, 1.00), (0, -1.40, 0.90)], 0.024, WORN, n=8), box((0.34, 0.012, 0.13), (0.0, -1.075, 1.30), PLATE, bevel=0.0), box((0.05, 0.03, 0.30), (0, -1.05, 1.34), DARK, bevel=0.0))
    s.words_at(B, "MOO 1", (0, -1.083, 1.30), 0.095, INK, "y", -1)
    # a bit of the last field
    for i in range(7):
        s.add(B, box((0.012, 0.22, 0.010), (-0.34 + i * 0.11, -0.52 + 0.06 * (i % 3), 0.690), STRAW, bevel=0.0, rot=(0, 0, 0.5 * i)))
    # its wheels
    for t, sx, sd in WHEELS4:
        r, x, y, w = (T_F, sx * 0.66, yf, 0.24) if t == "F" else (T_R, sx * 0.72, yr, 0.42)
        n = "Wheel" + t + sd
        s.add(n, wheel(r, x, y, "W", "steel", w, tyre=0.40 if t == "F" else 0.36, colour=RIM), *lugs(r, x, y, w, 14 if t == "F" else 20))
        s.parts[n] = [join(s.parts[n], n, origin=(x, y, r))]
        s.hinge[n] = None
        s.blocks.append(("obj", lambda r=r, x=x, y=y, sx=sx, w=w: spin([(0.0, -w / 2), (r, -w / 2), (r, w / 2), (r * 0.64, w / 2)], RUBBER, at=(x, y, r), sx=sx, steps=16)))
        s.blocks.append(("obj", lambda r=r, x=x, y=y, sx=sx, w=w: spin([(r * 0.64, w / 2), (r * 0.3, w * 0.3), (0.0, w * 0.4)], RIM, at=(x, y, r), sx=sx, steps=14)))
    s.blocks += [((0.62, 1.24, 0.46), (0, 0.85, 1.21), paint), ((0.50, 0.03, 0.50), (0, 1.52, 1.00), BLACK), ((0.44, 2.5, 0.46), (0, 0.10, 0.78), DARK), ((0.60, 0.26, 0.50), (0, 0.12, 1.20), paint), ((0.34, 0.16, 0.30), (0, 1.62, 0.62), paint),
                 ((1.02, 0.86, 0.05), (0, -0.16, 0.66), DARK), ((0.50, 0.46, 0.14), (0, -0.58, 1.08), BLACK), ((0.48, 0.10, 0.42), (0, -0.84, 1.34), BLACK, (0.22, 0, 0)), ((1.20, 1.44, 0.07), (0, -0.48, 2.45), WHITEM), ((0.72, 0.02, 0.30), (0, -1.075, 1.72), RIM),
                 ((0.11, 0.11, 0.98), (0.17, 1.02, 1.90), IRON), ((0.10, 0.10, 0.36), (-0.16, 0.62, 1.60), DARK), ((1.02, 0.12, 0.11), (0, yf, 0.50), DARK)]


def lugs(r, x, y, w, n):
    """The bars across a tractor's tyre, in a V."""
    out = []
    for i in range(n):
        for e in (-1, 1):
            a = 2 * math.pi * (i + (0.5 if e > 0 else 0.0)) / n
            o = box((w * 0.56, r * 0.075, r * 0.075), (0, 0, 0), RUBBER, bevel=0.0)
            o.data.transform(Matrix.Translation((x + e * w * 0.24, y, r)) @ Matrix.Rotation(a - R90, 4, "X") @ Matrix.Translation((0, 0, r - r * 0.012)) @ Matrix.Rotation(e * 0.62, 4, "Z"))
            out.append(o)
    return out


# ------------------------------------------------------------------ the golf cart

G_R = 0.225


def golf_cart(s):
    B, paint = "Body", s.paint
    yf, yr = s.yf, s.yr
    # the tub: a nose, a floor low enough to fall out of, a box to sit on
    tub = side_view(s, [(1.20, 0.30), (1.25, 0.52), (1.12, 0.80), (0.90, 0.96), (0.78, 0.94), (0.68, 0.36), (-0.02, 0.34), (-0.08, 0.60), (-0.66, 0.62), (-1.16, 0.60), (-1.22, 0.48), (-1.20, 0.30)], 0.58, paint, 0.05, 0.06, "Tub")
    for sx in (-1, 1):
        for y in (yf, yr):
            cut(tub, cyl(G_R + 0.06, 0.30, (sx * 0.52, y, G_R), DARK, rot=(0, R90, 0), verts=36))
    s.add(B, tub, box((0.70, 2.10, 0.14), (0, 0.0, 0.30), DARK, bevel=0.02, segments=1), box((1.06, 0.66, 0.02), (0, 0.32, 0.352), INNER, bevel=0.004, segments=1))
    for i in range(7):
        s.add(B, box((1.0, 0.016, 0.008), (0, 0.08 + i * 0.08, 0.365), BLACK, bevel=0.0))
    for sx in (-1, 1):
        s.add(B, box((0.02, 0.64, 0.05), (sx * 0.585, 0.32, 0.34), CHROME, bevel=0.008, segments=1), *lamp((sx * 0.38, 1.205, 0.66), 0.075))
        s.add(B, box((0.10, 0.03, 0.07), (sx * 0.46, -1.215, 0.52), BLACK, bevel=0.008, segments=1), box((0.08, 0.012, 0.05), (sx * 0.46, -1.232, 0.52), TAIL, bevel=0.0))
        s.words_at(B, "UPPER CRUST G.C.", (sx * 0.5825, -0.36, 0.50), 0.068, INK, "x", sx)
        s.blocks.append(((0.13, 0.05, 0.13), (sx * 0.38, 1.20, 0.66), HEAD))
    s.words_at(B, "FORE!", (0, 1.212, 0.46), 0.17, WHITEM, "y", 1)
    s.words_at(B, "PAR 72. ME 140.", (0, -1.228, 0.42), 0.075, WHITEM, "y", -1)
    s.add(B, box((1.10, 0.07, 0.09), (0, 1.24, 0.34), BLACK, bevel=0.03, segments=2), box((1.10, 0.07, 0.09), (0, -1.23, 0.32), BLACK, bevel=0.03, segments=2))
    # the dash: a shelf for balls, two cups, the card
    s.add(B, finish(prism(rounded([(0.92, 0.94), (0.70, 0.92), (0.66, 0.98), (0.70, 1.05), (0.90, 1.04)], 0.02, 2), "x", -0.54, 0.54, DASHM, "Dash"), None, bevel=0.014, segments=2, smooth=True),
          box((0.44, 0.10, 0.004), (0.24, 0.79, 1.052), BLACK, bevel=0.0))
    for i, x in enumerate((0.10, 0.19, 0.34)):
        s.add(B, sphere(0.0214, (x, 0.79 + 0.02 * (i % 2), 1.073), WHITEM, segs=12, rings=8))
    s.add(B, finish(spin([(0.0, 0.0), (0.030, 0.0), (0.038, 0.11), (0.034, 0.11), (0.028, 0.01)], CUPM, axis="z", at=(0.46, 0.79, 1.045), steps=16)), tube([(-0.28, 0.72, 0.99), (-0.28, 0.56, 1.10)], 0.024, DASHM, n=10))
    s.add("SteeringWheel", steering(-0.28, 0.53, 1.12, 0.165, 40.0))
    s.add(B, box((0.11, 0.004, 0.15), (-0.28, 0.70, 1.115), PAPER, bevel=0.0, rot=(-0.84, 0, 0)))
    s.hinge["SteeringWheel"] = None
    for x in (-0.34, -0.18):
        s.add(B, box((0.09, 0.02, 0.12), (x, 0.66, 0.44), WORN, bevel=0.006, segments=1, rot=(-0.6, 0, 0)))
    # a bench for two, or for one who's had lunch
    s.add(B, *seat(0, -0.06, 0.80, 1.06, 0.44, SAIL, SEAT2, head=False), box((1.0, 0.44, 0.06), (0, -0.30, 0.65), DARK, bevel=0.01, segments=1))
    for sx in (-1, 1):
        s.add(B, tube([(sx * 0.55, -0.50, 0.70), (sx * 0.56, -0.40, 0.98), (sx * 0.56, -0.16, 1.00), (sx * 0.55, -0.08, 0.74)], 0.014, CHROME, n=8))
    s.seats = [(-0.27, -0.26, 0.80), (0.27, -0.26, 0.80)]
    s.dash = [0.68, 0.98]
    # four posts and a sail, with a fringe on top
    for sx in (-1, 1):
        s.add(B, tube([(sx * 0.53, 0.84, 0.94), (sx * 0.51, 0.52, 1.80)], 0.016, CHROME, n=10), tube([(sx * 0.53, -0.66, 0.62), (sx * 0.51, -0.62, 1.80)], 0.016, CHROME, n=10))
        s.blocks += [((0.03, 0.03, 0.92), (sx * 0.52, 0.68, 1.37), CHROME, (deg(20), 0, 0)), ((0.03, 0.03, 1.18), (sx * 0.52, -0.64, 1.21), CHROME)]
    C = "Canopy"
    s.add(C, finish(box((1.22, 1.62, 0.07), (0, -0.05, 1.83), SAIL, bevel=0.0), None, bevel=0.032, segments=4, smooth=True))
    s.hinge[C] = Vector((0, -0.05, 1.80))
    for i in range(10):
        for sx in (-1, 1):
            y = -0.05 - 0.729 + i * 0.162
            s.add(C, prism([(y - 0.081, 1.812), (y + 0.081, 1.812), (y, 1.725)], "x", *sorted((sx * 0.602, sx * 0.608)), paint if i % 2 else SAIL, "Fringe"))
    for i in range(8):
        for sy in (-1, 1):
            x = -0.525 + i * 0.15
            s.add(C, prism([(x - 0.075, 1.812), (x + 0.075, 1.812), (x, 1.725)], "y", *sorted((-0.05 + sy * 0.802, -0.05 + sy * 0.808)), paint if i % 2 else SAIL, "Fringe"))
    # behind: two bags, a cooler, a flag that isn't theirs
    s.add(B, tube([(-0.44, -0.70, 0.98), (-0.44, -0.98, 1.00), (0.44, -0.98, 1.00), (0.44, -0.70, 0.98)], 0.014, CHROME, n=8), box((1.0, 0.36, 0.03), (0, -0.98, 0.625), DARK, bevel=0.006, segments=1))
    for k, sx in enumerate((-1, 1)):
        m = BAGS[k]
        a = Vector((sx * 0.26, -0.96, 0.64))
        up = Vector((0.0, -0.16, 0.987)).normalized()
        q = (deg(9.2), 0, 0)
        s.add(B, finish(cyl(0.115, 0.70, tuple(a + up * 0.35), m, rot=q, verts=22, bevel=0.02)), cyl(0.122, 0.05, tuple(a + up * 0.68), BLACK, rot=q, verts=22), cyl(0.122, 0.05, tuple(a + up * 0.06), BLACK, rot=q, verts=22),
              box((0.15, 0.06, 0.26), tuple(a + up * 0.30 + Vector((0, -0.12, 0))), m, bevel=0.02, segments=2, rot=q), tube([tuple(a + up * 0.60 + Vector((0, -0.12, 0))), tuple(a + up * 0.42 + Vector((sx * 0.08, -0.19, 0))), tuple(a + up * 0.16 + Vector((0, -0.12, 0)))], 0.014, BLACK, n=6))
        for i in range(6):
            p = a + Vector((0.055 * math.cos(i * 1.05 + k), 0.055 * math.sin(i * 1.05 + k), 0)) + up * 0.66
            l = 0.26 + 0.05 * ((i * 5 + k) % 4)
            e = p + up * l
            s.add(B, tube([tuple(p), tuple(e)], 0.007, CHROME, n=6))
            if i % 3 == 0:
                s.add(B, sphere(0.042, tuple(e), [REDM, INK, TURF][(i // 3 + k) % 3], scale=(0.8, 1.2, 0.7), segs=12, rings=8))
            else:
                s.add(B, box((0.018, 0.085, 0.045), tuple(e + Vector((0, 0.025, 0))), WORN, bevel=0.005, segments=1, rot=(0.3, 0, 0)))
        s.blocks.append(((0.22, 0.22, 0.98), tuple(a + up * 0.48), m, q))
    s.add(B, tube([(0.0, -1.10, 0.62), (0.0, -1.14, 2.35)], 0.010, WHITEM, n=8), prism([(-1.14, 2.34), (-1.14, 2.06), (-1.52, 2.20)], "x", -0.004, 0.004, REDM, "Flag"))
    for sx in (-1, 1):
        s.words_at(B, "19", (sx * 0.0055, -1.245, 2.20), 0.13, WHITEM, "x", sx)
    s.blocks.append(((0.012, 0.32, 0.18), (0, -1.30, 2.20), REDM))
    s.engine_at(-0.36, 0.44, 0.5, 0.36, 0.14)
    for t, sx, sd in WHEELS4:
        x, y = sx * 0.50, yf if t == "F" else yr
        s.add("Wheel" + t + sd, wheel(G_R, x, y, "W", "steel", 0.17, tyre=0.44, colour=WHITEM))
        s.hinge["Wheel" + t + sd] = None
        s.blocks.append(("obj", lambda x=x, y=y, sx=sx: spin([(0.0, -0.085), (G_R, -0.085), (G_R, 0.085), (G_R * 0.56, 0.085), (0.0, 0.05)], RUBBER, at=(x, y, G_R), sx=sx, steps=12)))
    s.blocks += [((1.16, 0.44, 0.52), (0, 0.98, 0.62), paint), ((1.16, 0.74, 0.06), (0, 0.32, 0.33), paint), ((1.16, 1.12, 0.30), (0, -0.64, 0.46), paint), ((1.06, 0.46, 0.14), (0, -0.25, 0.72), SAIL), ((1.06, 0.12, 0.44), (0, -0.52, 0.98), SAIL, (0.22, 0, 0)),
                 ((1.22, 1.62, 0.07), (0, -0.05, 1.83), SAIL), ((1.215, 1.615, 0.05), (0, -0.05, 1.77), paint)]


# ------------------------------------------------------------------ a kart that was a lawnmower

K_R = 0.155


def go_kart(s):
    B, paint = "Body", s.paint
    yf, yr = s.yf, s.yr
    TUBE = ROD
    # a frame of bent tube with a tin tray in it
    for sx in (-1, 1):
        s.add(B, tube([(sx * 0.24, 0.86, 0.13), (sx * 0.30, 0.50, 0.10), (sx * 0.31, -0.30, 0.10), (sx * 0.34, -0.80, 0.14)], 0.018, TUBE, n=10),
              tube([(sx * 0.30, 0.44, 0.11), (sx * 0.52, 0.34, 0.17), (sx * 0.52, -0.22, 0.17), (sx * 0.31, -0.32, 0.11)], 0.014, TUBE, n=8))
    for y in (0.60, 0.05, -0.36, -0.72):
        s.add(B, tube([(-0.32, y, 0.105), (0.32, y, 0.105)], 0.016, TUBE, n=8))
    s.add(B, box((0.58, 0.98, 0.012), (0, 0.22, 0.096), WORN, bevel=0.0))
    for i in range(6):
        s.add(B, box((0.46, 0.014, 0.006), (0, 0.20 + i * 0.07, 0.106), DARK, bevel=0.0))
    # the axles: one that turns, one that's driven
    s.add(B, cyl(0.022, 1.0, (0, yr, K_R), CHROME, rot=(0, R90, 0), verts=14), cyl(0.10, 0.010, (-0.16, yr, K_R), WORN, rot=(0, R90, 0), verts=26), cyl(0.085, 0.014, (0.20, yr, K_R), BRASS_, rot=(0, R90, 0), verts=22),
          box((0.05, 0.10, 0.08), (-0.16, yr + 0.09, K_R + 0.03), BRAKE, bevel=0.012, segments=2))
    for sx in (-1, 1):
        s.add(B, box((0.05, 0.08, 0.10), (sx * 0.30, yr, K_R), DARK, bevel=0.012, segments=1), tube([(sx * 0.29, yf, 0.12), (sx * 0.44, yf, K_R)], 0.016, DARK, n=8), box((0.03, 0.06, 0.11), (sx * 0.43, yf, K_R), DARK, bevel=0.008, segments=1),
              tube([(0.0, yf - 0.10, 0.20), (sx * 0.40, yf - 0.07, K_R)], 0.008, CHROME, n=6))
    # a nose, and a sorry on it
    nose = finish(prism(rounded([(1.00, 0.09), (1.00, 0.245), (0.90, 0.30), (0.72, 0.335), (0.66, 0.30), (0.66, 0.09)], 0.03, 3), "x", -0.50, 0.50, paint, "Nose"), None, bevel=0.045, segments=3, smooth=True)
    s.add(B, nose)
    s.words_at(B, "SORRY!", (0, 1.0025, 0.165), 0.12, WHITEM, "y", 1)
    # the shield before the wheel, with a number nobody else wanted
    s.add(B, finish(prism(rounded([(0.44, 0.24), (0.47, 0.26), (0.36, 0.62), (0.31, 0.60)], 0.012, 2), "x", -0.15, 0.15, paint, "Shield"), None, bevel=0.014, segments=2, smooth=True))
    no = text("13", (0, 0, 0), 0.17, INK, rot=(0, 0, 0), extrude=0.002)
    no = face_of(no, Vector((0, 0, 1)))
    slope = math.atan2(0.11, 0.36)
    M = Matrix.Translation((0, 0.424, 0.44)) @ Matrix.Rotation(slope, 4, "X") @ Matrix.Rotation(math.pi, 4, "Z") @ Matrix.Rotation(R90, 4, "X")
    disc = cyl(0.115, 0.006, (0, 0, 0), WHITEM, verts=30)
    for o, z in ((disc, -0.002), (no, 0.003)):
        o.data.transform(M @ Matrix.Translation((0, 0, z)) @ o.matrix_world)
        o.matrix_world = Matrix.Identity(4)
        s.add(B, o)
    # the pods either side: what you fend each other off with
    for sx in (-1, 1):
        lo, hi = sorted((sx * 0.40, sx * 0.64))
        s.add(B, finish(prism(rounded([(0.40, 0.09), (0.36, 0.24), (0.26, 0.29), (-0.24, 0.27), (-0.31, 0.20), (-0.31, 0.08)], 0.035, 3), "x", lo, hi, paint, "Pod"), None, bevel=0.035, segments=3, smooth=True))
        s.words_at(B, "LEFT (I THINK)" if sx < 0 else "THE OTHER LEFT", (sx * 0.6415, 0.02, 0.18), 0.068, WHITEM, "x", sx)
    # and a bar at the back, for those who didn't
    s.add(B, tube([(-0.60, -0.80, 0.18), (-0.54, -0.90, 0.18), (0.54, -0.90, 0.18), (0.60, -0.80, 0.18)], 0.035, paint, n=12), box((0.86, 0.012, 0.13), (0, -0.925, 0.24), WHITEM, bevel=0.004, segments=1))
    s.words_at(B, "BRAKES: ASK AGAIN LATER", (0, -0.932, 0.24), 0.06, INK, "y", -1)
    for sx in (-1, 1):
        s.add(B, tube([(sx * 0.33, -0.78, 0.14), (sx * 0.36, -0.88, 0.18)], 0.014, TUBE, n=8), box((0.07, 0.014, 0.05), (sx * 0.40, -0.930, 0.335), TAIL, bevel=0.0))
        s.add(B, tube([(sx * 0.40, -0.905, 0.20), (sx * 0.40, -0.915, 0.335)], 0.008, DARK, n=6))
    # a tin bucket to sit in
    shell = [(-0.40, 0.60), (-0.36, 0.44), (-0.33, 0.24), (-0.27, 0.13), (-0.12, 0.115), (0.04, 0.16), (0.045, 0.175), (-0.11, 0.135), (-0.255, 0.15), (-0.31, 0.25), (-0.34, 0.44), (-0.38, 0.60)]
    s.add(B, finish(prism(shell, "x", -0.19, 0.19, REDM, "Bucket"), None, bevel=0.006, segments=1, smooth=True))
    for sx in (-1, 1):
        lo, hi = sorted((sx * 0.185, sx * 0.20))
        s.add(B, finish(prism(rounded([(-0.40, 0.58), (-0.33, 0.24), (-0.26, 0.12), (-0.11, 0.115), (0.04, 0.16), (0.02, 0.24), (-0.14, 0.29), (-0.25, 0.42), (-0.34, 0.60)], 0.02, 2), "x", lo, hi, REDM, "Wing"), None, bevel=0.005, segments=1, smooth=True))
    s.add(B, box((0.32, 0.018, 0.30), (0, -0.328, 0.40), BLACK, bevel=0.006, segments=1, rot=(math.atan2(0.05, 0.3), 0, 0)))
    # between the knees: the tank, the pedals, the wheel on its bent stick
    s.add(B, finish(cyl(0.085, 0.16, (0, 0.24, 0.20), WHITEM, verts=22, bevel=0.02)), cyl(0.03, 0.02, (0, 0.24, 0.29), REDM, verts=14), tube([(0, 0.50, 0.12), (0, 0.22, 0.42), (0, 0.13, 0.50)], 0.013, CHROME, n=8))
    for sx, m in ((-1, REDM), (1, WORN)):
        s.add(B, box((0.09, 0.016, 0.13), (sx * 0.17, 0.52, 0.20), m, bevel=0.006, segments=1, rot=(-0.35, 0, 0)), tube([(sx * 0.17, 0.54, 0.11), (sx * 0.17, 0.53, 0.20)], 0.008, CHROME, n=6))
    s.add("SteeringWheel", steering(0, 0.115, 0.515, 0.145, 48.0))
    s.hinge["SteeringWheel"] = None
    s.seats = [(0.0, -0.20, 0.10)]
    s.dash = [0.30, 0.55]
    # what drives it: it used to do lawns
    E = "Engine"
    s.add(E, box((0.22, 0.26, 0.12), (0.36, -0.44, 0.22), IRON, bevel=0.02, segments=2), cyl(0.115, 0.10, (0.36, -0.44, 0.36), REDM, verts=26), cyl(0.09, 0.02, (0.36, -0.44, 0.42), DARK, verts=22), box((0.05, 0.05, 0.03), (0.36, -0.44, 0.44), WHITEM, bevel=0.006, segments=1))
    for i in range(6):
        s.add(E, box((0.15, 0.11, 0.008), (0.36, -0.615, 0.17 + i * 0.022), WORN, bevel=0.0))
    s.add(E, tube([(0.36, -0.66, 0.20), (0.36, -0.78, 0.20), (0.30, -0.84, 0.30), (0.10, -0.84, 0.33)], 0.022, WORN, n=10), cyl(0.045, 0.20, (0.02, -0.84, 0.335), CHROME, rot=(0, R90, 0), verts=18, bevel=0.01), box((0.012, 0.25, 0.03), (0.215, -0.50, 0.185), BRASS_, bevel=0.0))
    s.words_at(E, "EX-LAWNMOWER", (0.4725, -0.44, 0.215), 0.030, WHITEM, "x", 1)
    # a stick with a flag, so that the buses see it
    s.add(B, tube([(-0.30, -0.78, 0.15), (-0.31, -0.86, 1.28)], 0.007, WHITEM, n=6), prism([(-0.86, 1.28), (-0.86, 1.08), (-1.14, 1.19)], "x", -0.314, -0.306, REDM, "Flag"))
    for t, sx, sd in WHEELS4:
        x, y = sx * (0.545 if t == "F" else 0.535), yf if t == "F" else yr
        w = 0.15 if t == "F" else 0.20
        s.add("Wheel" + t + sd, wheel(K_R, x, y, "W", "steel", w, tyre=0.50, colour=BRASS_))
        s.hinge["Wheel" + t + sd] = None
        s.blocks.append(("obj", lambda x=x, y=y, sx=sx, w=w: spin([(0.0, -w / 2), (K_R, -w / 2), (K_R, w / 2), (K_R * 0.5, w / 2), (0.0, w * 0.3)], RUBBER, at=(x, y, K_R), sx=sx, steps=12)))
    s.blocks += [((0.98, 0.34, 0.22), (0, 0.84, 0.21), paint), ((0.24, 0.70, 0.18), (0.52, 0.04, 0.18), paint), ((0.24, 0.70, 0.18), (-0.52, 0.04, 0.18), paint), ((0.60, 1.5, 0.03), (0, 0.0, 0.10), DARK), ((1.18, 0.07, 0.09), (0, -0.90, 0.19), paint),
                 ((0.38, 0.06, 0.46), (0, -0.34, 0.37), REDM, (0.16, 0, 0)), ((0.30, 0.05, 0.36), (0, 0.39, 0.43), paint, (0.3, 0, 0)), ((0.24, 0.30, 0.28), (0.36, -0.46, 0.29), IRON), ((0.012, 0.24, 0.16), (-0.31, -0.98, 1.18), REDM)]


# ------------------------------------------------------------------ DODGY PARKING

D_R = 0.10


def dodgem(s):
    """A bumper car: a bath with a tyre round it, and a pole to the ceiling."""
    B, paint = "Body", s.paint
    yf, yr = s.yf, s.yr
    out = [(-0.60, -0.93), (0.60, -0.93), (0.60, 0.62), (0.40, 0.95), (-0.40, 0.95), (-0.60, 0.62)]
    ring = rounded(out, 0.26, 8)
    s.add(B, tube([(x * 0.99, y * 0.99, 0.225) for x, y in ring], 0.088, BLACK, n=14, closed=True), tube([(x * 1.055, y * 1.035, 0.225) for x, y in ring], 0.030, REDM, n=8, closed=True))
    # the floor and what's under it
    s.add(B, finish(prism(rounded([(x * 0.93, y * 0.95) for x, y in out], 0.22, 6), "z", 0.075, 0.15, DARK, "Floor"), None, bevel=0.01, segments=1), box((0.70, 0.62, 0.012), (0, 0.10, 0.157), WORN, bevel=0.0))
    for i in range(7):
        s.add(B, box((0.62, 0.014, 0.008), (0, -0.14 + i * 0.08, 0.165), DARK, bevel=0.0))
    # the nose: chrome, two lamps and a face that's been through a lot
    s.add(B, side_view(s, [(0.86, 0.14), (0.87, 0.36), (0.74, 0.50), (0.40, 0.64), (0.27, 0.66), (0.27, 0.56), (0.34, 0.14)], 0.50, paint, bevel=0.075, r=0.05, name="Nose"))
    s.add(B, finish(prism(rounded([(0.88, 0.30), (0.89, 0.35), (0.76, 0.505), (0.41, 0.645), (0.38, 0.64), (0.72, 0.50)], 0.012, 2), "x", -0.075, 0.075, WHITEM, "Stripe"), None, bevel=0.01, segments=1, smooth=True))
    for sx in (-1, 1):
        s.add(B, *lamp((sx * 0.30, 0.845, 0.405), 0.085))
        s.add(B, tube([(sx * 0.20, 0.915, 0.33), (sx * 0.08, 0.925, 0.295)], 0.012, CHROME, n=8))
    s.add(B, tube([(-0.10, 0.918, 0.300), (0, 0.925, 0.285), (0.10, 0.918, 0.300)], 0.014, CHROME, n=8))
    # the sides sweep down for getting in, and up again behind
    for sx in (-1, 1):
        lo, hi = sorted((sx * 0.42, sx * 0.56))
        s.add(B, finish(prism(rounded([(0.44, 0.14), (0.44, 0.58), (0.28, 0.62), (0.12, 0.50), (-0.08, 0.40), (-0.30, 0.43), (-0.48, 0.60), (-0.84, 0.70), (-0.88, 0.14)], 0.05, 4), "x", lo, hi, paint, "Flank"), None, bevel=0.05, segments=3, smooth=True))
        s.add(B, tube([(sx * 0.49, 0.40, 0.605), (sx * 0.49, 0.26, 0.622), (sx * 0.49, 0.10, 0.505), (sx * 0.49, -0.08, 0.412), (sx * 0.49, -0.28, 0.435), (sx * 0.49, -0.46, 0.600), (sx * 0.49, -0.66, 0.672)], 0.016, CHROME, n=8))
        s.words_at(B, "MY RIGHT OF WAY" if sx < 0 else "ALSO MY RIGHT OF WAY", (sx * 0.5625, -0.20, 0.335), 0.062 if sx < 0 else 0.050, WHITEM, "x", sx)
    # the back, with a word about the insurance
    s.add(B, side_view(s, [(-0.88, 0.14), (-0.88, 0.62), (-0.80, 0.76), (-0.62, 0.80), (-0.56, 0.72), (-0.60, 0.14)], 0.55, paint, bevel=0.07, r=0.05, name="Tail"))
    s.add(B, box((0.66, 0.014, 0.17), (0, -0.888, 0.47), WHITEM, bevel=0.006, segments=1))
    s.words_at(B, "UNINSURED", (0, -0.8965, 0.505), 0.085, INK, "y", -1)
    s.words_at(B, "(AND PROUD)", (0, -0.8965, 0.425), 0.045, INK, "y", -1)
    for sx in (-1, 1):
        s.add(B, *lamp((sx * 0.43, -0.875, 0.47), 0.045, TAIL, -1.0))
    # a bench for two who trust each other
    s.add(B, box((0.82, 0.44, 0.15), (0, -0.28, 0.285), REDM, bevel=0.045, segments=3), box((0.82, 0.12, 0.40), (0, -0.55, 0.54), REDM, bevel=0.045, segments=3, rot=(0.16, 0, 0)))
    for i in range(5):
        s.add(B, box((0.012, 0.40, 0.012), (-0.28 + i * 0.14, -0.27, 0.360), BLACK, bevel=0.0))
    s.add(B, tube([(-0.20, 0.44, 0.34), (-0.20, 0.20, 0.545)], 0.018, CHROME, n=10), box((0.10, 0.02, 0.15), (-0.10, 0.30, 0.24), WORN, bevel=0.006, segments=1, rot=(-0.5, 0, 0)))
    s.add("SteeringWheel", steering(-0.20, 0.175, 0.565, 0.150, 42.0))
    s.hinge["SteeringWheel"] = None
    s.seats = [(-0.20, -0.24, 0.355), (0.22, -0.24, 0.355)]
    s.dash = [0.30, 0.60]
    # the pole, its brush up against the ceiling, and a flag that says who's boss
    P = "Pole"
    s.add(P, cyl(0.055, 0.10, (0, -0.72, 0.80), CHROME, verts=18, bevel=0.012), tube([(0, -0.72, 0.80), (0, -0.735, 2.0), (0, -0.80, 3.43)], 0.018, CHROME, n=10), tube([(0, -0.80, 3.40), (0, -0.88, 3.50), (0, -1.02, 3.52)], 0.012, BRASS_, n=8), box((0.05, 0.16, 0.014), (0, -1.02, 3.527), BRASS_, bevel=0.004, segments=1),
          box((0.10, 0.04, 0.10), (0, -0.745, 2.0), BLACK, bevel=0.01, segments=1), prism([(-0.76, 1.86), (-0.76, 1.62), (-1.06, 1.74)], "x", -0.004, 0.004, RIM, "Flag"))
    s.hinge[P] = Vector((0, -0.72, 0.80))
    for t, sx, sd in WHEELS4:
        x, y = sx * 0.36, yf if t == "F" else yr
        s.add("Wheel" + t + sd, wheel(D_R, x, y, "W", "steel", 0.08, tyre=0.45, colour=WORN))
        s.hinge["Wheel" + t + sd] = None
        s.blocks.append(("obj", lambda x=x, y=y, sx=sx: spin([(0.0, -0.04), (D_R, -0.04), (D_R, 0.04), (0.0, 0.04)], RUBBER, at=(x, y, D_R), sx=sx, steps=8)))
    s.blocks += [("obj", lambda: prism(rounded([(x * 1.09, y * 1.07) for x, y in out], 0.28, 3), "z", 0.14, 0.31, BLACK, "FarRing")), ((1.04, 0.50, 0.36), (0, 0.60, 0.36), paint), ((0.13, 1.1, 0.32), (0.49, -0.30, 0.34), paint), ((0.13, 1.1, 0.32), (-0.49, -0.30, 0.34), paint), ((1.04, 0.28, 0.46), (0, -0.74, 0.54), paint),
                 ((0.82, 0.46, 0.14), (0, -0.28, 0.29), REDM), ((0.82, 0.12, 0.40), (0, -0.55, 0.54), REDM), ((0.03, 0.03, 2.7), (0, -0.76, 2.13), CHROME)]


KIND = {
    "dodgem": dict(make=dodgem, L=2.08, W=1.36, H=0.80, wr=D_R, yf=0.52, yr=-0.56, belt=0.56, paint=PAINT, cab=[0.9, 0.80, 0.90, 0.28], pipes=[],
                   notes=dict(finish=[0.10, 0.30, 1.0, 0.0], inside=[], door=[-0.62, 0.05], doors=[],
                              boxes=[[0, 0.60, 0.72, 1.06, 0.34, 0.32, 0], [0, 0.42, -0.62, 1.02, 0.28, 0.46, 0]],
                              loose={"Pole": [6.0, 9.0], "WheelRL": [14.0, 4.0], "WheelRR": [14.0, 4.0], "WheelFL": [14.0, 4.0], "WheelFR": [14.0, 4.0]})),
    "go_kart": dict(make=go_kart, L=1.96, W=1.30, H=0.62, wr=K_R, yf=0.60, yr=-0.56, belt=0.30, paint=PAINT, cab=[0.62, 0.60, 0.60, 0.12], pipes=[(-0.08, -0.86, 0.34)],
                    notes=dict(finish=[0.02, 0.30, 0.4, 0.0], inside=[], door=[-1.05, 0.05], doors=[],
                               boxes=[[0, 0.21, -0.84, 0.98, 0.22, 0.32, 0], [0, 0.37, 0.36, 0.40, 0.42, 0.10, 0], [0, 0.19, 0.90, 1.18, 0.12, 0.08, 0]],
                               loose={"WheelRL": [11.0, 5.0], "WheelRR": [11.0, 5.0], "WheelFL": [11.0, 4.0], "WheelFR": [11.0, 4.0], "Engine": [12.0, 14.0]})),
    "tractor": dict(make=tractor, L=3.36, W=1.90, H=2.5, wr=T_F, yf=1.12, yr=-0.82, belt=1.0, paint=PAINT, cab=[1.2, 2.48, 1.44, 0.48], pipes=[(0.17, 0.95, 2.44)],
                    notes=dict(radii=[T_F, T_F, T_R, T_R], wheel_names=["WheelFL", "WheelFR", "WheelRL", "WheelRR"], finish=[0.02, 0.44, 0.35, 0.0], inside=["MoverDash", "RadioLcd", "Straw"], door=[0.0, 0.9], doors=[],
                               boxes=[[0, 1.20, -0.88, 0.62, 0.52, 1.30, 0], [0.71, 1.02, 0.82, 0.46, 1.30, 1.50, 0], [-0.71, 1.02, 0.82, 0.46, 1.30, 1.50, 0], [0, 2.45, 0.48, 1.20, 0.08, 1.44, 0], [0, 1.72, 1.03, 1.0, 1.44, 0.08, 0], [0.17, 1.90, -1.02, 0.12, 1.0, 0.12, 0]],
                               loose={"Canopy": [6.5, 22.0], "Exhaust": [5.0, 6.0], "Grille": [7.0, 6.0], "WheelRL": [15.0, 95.0], "WheelRR": [15.0, 95.0], "WheelFL": [12.5, 30.0], "WheelFR": [12.5, 30.0]})),
    "golf_cart": dict(make=golf_cart, L=2.56, W=1.24, H=1.87, wr=G_R, yf=0.80, yr=-0.74, belt=0.62, paint=PAINT, cab=[1.22, 1.87, 1.62, 0.05], pipes=[],
                      notes=dict(finish=[0.02, 0.36, 0.7, 0.0], inside=["MoverDash", "MoverCup", "RailPaper"], door=[-0.62, 0.05], doors=[],
                                 boxes=[[0, 0.78, -0.96, 1.12, 0.40, 0.34, 0], [0, 1.0, 0.52, 1.06, 0.46, 0.12, 0], [0, 1.83, 0.05, 1.22, 0.08, 1.62, 0], [0, 1.05, 1.0, 0.80, 0.80, 0.26, 0]],
                                 loose={"Canopy": [4.5, 9.0], "WheelRL": [10.0, 9.0], "WheelRR": [10.0, 9.0], "WheelFL": [10.0, 9.0], "WheelFR": [10.0, 9.0]})),
}


if __name__ == "__main__":
    only = [k for k in os.environ.get("ONLY", "").split(",") if k]
    for kind, k in KIND.items():
        if only and kind not in only:
            continue
        t = time.time()
        c = Machine(kind, k)
        c.build()
        save(kind, c.far(), c.notes())
        print("CAR %s took %.1f s" % (kind, time.time() - t))
