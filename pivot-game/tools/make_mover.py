"""The movers' own truck: the one you drive, load, crash and live in.

Run (Blender 4.x):
    blender -b --python pivot-game/tools/make_mover.py
Then: ONLY=truck_movers godot --headless --script ../tools/car_bake.gd (from pivot-game/godot).

It's made of the same things as the other big ones (make_big_cars.py), so it folds, burns and falls
apart like them; but it fits scripts/truck.gd to the centimetre: the cargo box is 2.2 x 4.35 x 2.29 m
inside with its floor at 0.81, the ramp hangs on a hinge at the back edge of that floor, the crew's
eyes are at (-0.5 and 0.5, 2.95, 1.75) and the wheels stand where the springs are.
"""
import math
import os
import sys
import time

import bmesh
import bpy
from mathutils import Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from make_big_cars import *  # noqa: E402,F401,F403
from make_big_cars import GAP, R90, Big  # noqa: E402
from rail_kit import BLANKET, BLANKET2, FLOORS, PANELS, PAPER, boards, rivets  # noqa: E402

BLUE = mat("MoverBlue", "#2E6FD8", 0.28, 0.25)          # the paint
PRINT = mat("MoverPrint", "#2E6FD8", 0.4)               # the same colour, printed on the box
SKIN = mat("BigWhite", "#F6F4EE", 0.4)
ALU = mat("BigSteel", "#B9C0C6", 0.35, 0.85)
LINER = mat("MoverLiner", "#D8D4C8", 0.85)
ROOFING = mat("MoverHeadliner", "#BDB7AA", 0.95)
CLOTHM = mat("MoverCloth", "#8A5A4C", 0.95)
MARK_A = mat("MarkerAmber", "#E08A10", 0.3, emit="#FFA020")
MARK_R = mat("MarkerRed", "#C81E28", 0.3, emit="#FF2030")
LCD = mat("RadioLcd", "#2F9F78", 0.4, emit="#58D69A")
DIAL = mat("DialFace", "#A89F86", 0.6, emit="#F7E9C0")
TAPE_R = mat("TapeRed", "#D7263D", 0.35)
TAPE_W = mat("TapeWhite", "#F7F7F2", 0.3)
VISOR = mat("MoverVisor", "#1F2A38", 0.25, 0.2)
CUPM = mat("MoverCup", "#F4F1EA", 0.35)
STAR = mat("MoverStar", "#FFC21E", 0.45)
PALE = mat("MoverPale", "#C9CED6", 0.6)
BALL = mat("MoverBall", "#CFE03A", 0.95)
CABIN = mat("MoverCabin", "#A39C8D", 0.9)               # inside the cab: warm grey above, cloth on the doors, a slate dashboard, rusty red seats
DASHM = mat("MoverDash", "#4E5866", 0.7)
DASHTOP = mat("MoverDashTop", "#363D47", 0.8)
SEATM = mat("MoverSeat", "#A34C38", 0.92)
SEATN = mat("MoverSeat2", "#D8C6A2", 0.92)

W, LB = 2.4, 2.2                    # the box: how wide outside, and half its length
FLOOR, CEIL = 0.81, 3.10
IN = 1.10                           # half its width inside
HINGE = (0.0, -LB, FLOOR)
RAMP = (2.26, 2.4)                  # how wide, how long


# ------------------------------------------------------------------ things printed on it

def glass_icon(h):
    """A wine glass, h metres high, and the crack in it: what's on every box they've ever dropped."""
    k = h / 1.25
    g = [(-0.38, 1.25), (0.38, 1.25), (0.36, 0.98), (0.27, 0.74), (0.14, 0.60), (0.055, 0.54), (0.055, 0.16), (0.28, 0.07), (0.28, 0.0),
         (-0.28, 0.0), (-0.28, 0.07), (-0.055, 0.16), (-0.055, 0.54), (-0.14, 0.60), (-0.27, 0.74), (-0.36, 0.98)]
    c = [(0.0, 1.26), (0.13, 1.26), (0.03, 1.08), (0.13, 0.99), (0.0, 0.76), (0.03, 0.95), (-0.08, 1.05)]
    return [(x * k, y * k) for x, y in g], [(x * k, y * k) for x, y in c]


def face_of(o, way):
    """Keeps the faces of `o` that look that way."""
    bpy.context.view_layer.update()
    n = o.matrix_world.to_3x3()
    bm = bmesh.new()
    bm.from_mesh(o.data)
    bmesh.ops.delete(bm, geom=[f for f in bm.faces if (n @ f.normal).normalized().dot(way) < 0.7], context="FACES")
    bm.to_mesh(o.data)
    bm.free()
    return o


def arrow_icon(h):
    k = h
    return [(-0.09 * k, 0.0), (0.09 * k, 0.0), (0.09 * k, 0.52 * k), (0.26 * k, 0.52 * k), (0.0, 1.0 * k), (-0.26 * k, 0.52 * k), (-0.09 * k, 0.52 * k)]


def star_icon(r):
    return [((r if i % 2 == 0 else r * 0.42) * math.sin(math.pi * i / 5), (r if i % 2 == 0 else r * 0.42) * math.cos(math.pi * i / 5)) for i in range(10)]


def stick(s, part, pts, x, sx, y, z, m, out=0.008):
    """A drawing on the box's side: pts are (towards the reader's right, up)."""
    q = [(y + sx * u, z + v) for u, v in pts]
    a, b = sorted((sx * (x - 0.004), sx * (x + out)))
    s.add(part, face_of(prism(q, "x", a, b, m, "Print"), Vector((sx, 0, 0))))


# ------------------------------------------------------------------ the box

def cargo_box(s):
    B = Loft(-LB, LB, wid=W / 2, bot=0.735, top=3.20, mid=2.0, low=1.0, high=1.0, crown=0.012, r=0.035, nose=0.035, tail=0.02, nosev=0.035, tailv=0.02, rb=0.02, step=0.27, deck=6)
    f = s.skin(B, inner=LINER, paint=SKIN, deep=0.05)
    cut(f["o"], prism(rect(-IN, IN, FLOOR, CEIL), "y", -LB - 0.5, -LB + 0.3, ALU))
    # the roof comes off when it blows up
    lid = both(f["o"], prism(rect(-LB + 0.06, LB - 0.06, 3.135, 3.5), "x", -1.5, 1.5, BLACK))
    cut(f["o"], prism(rect(-LB + 0.06, LB - 0.06, 3.135, 3.5), "x", -1.5, 1.5, BLACK))
    s.add("BoxRoof", lid, box((0.5, 0.42, 0.09), (0, 1.2, 3.25), ALU, bevel=0.03, segments=1), box((0.42, 0.34, 0.03), (0, 1.2, 3.305), PALE, bevel=0.01, segments=1))
    for y in (-1.65, -1.1, -0.55, 0.0, 0.55, 1.65):
        s.add("BoxRoof", box((2.26, 0.03, 0.014), (0, y, 3.212), ALU, bevel=0.0))
    s.hinge["BoxRoof"] = Vector((0, 0, 3.17))

    # over the cab: the attic
    prof = [(LB - 0.03, 2.47), (3.12, 2.47), (3.27, 2.52), (3.345, 2.64), (3.36, 2.80), (3.36, 3.02), (3.335, 3.13), (3.26, 3.19), (3.14, 3.205), (LB - 0.03, 3.205)]
    s.add("Attic", finish(prism(prof, "x", -W / 2, W / 2, SKIN, "Attic"), None, bevel=0.03, segments=2, smooth=True))
    s.blocks.append(((W, 1.16, 0.73), (0, LB + 0.57, 2.84), SKIN))
    s.add("Attic", box((W - 0.1, 0.02, 0.03), (0, 3.365, 2.70), ALU, bevel=0.0))
    s.words_at("Attic", "CAREFUL-ISH", (0, 3.369, 2.90), 0.26, PRINT, "y", 1)
    for x in (-0.98, -0.22, 0.0, 0.22, 0.98):
        s.add("Attic", box((0.11, 0.035, 0.05), (x, 3.315, 3.165), MARK_A, bevel=0.012, segments=1))

    for sx in (1, -1):
        X = W / 2
        # a rail along the bottom with its lamps, one along the top, the seams between the panels
        s.add("Body", box((0.035, 2 * LB - 0.02, 0.10), (sx * (X + 0.012), 0, 0.80), ALU, bevel=0.012, segments=1),
              box((0.02, 2 * LB - 0.02, 0.055), (sx * (X + 0.004), 0, 3.135), ALU, bevel=0.008, segments=1),
              box((0.02, 0.05, 2.36), (sx * (X + 0.004), LB - 0.03, 1.97), ALU, bevel=0.008, segments=1))
        for y in (-1.1, 0.0, 1.1):
            s.add("Body", box((0.005, 0.035, 2.26), (sx * (X + 0.0015), y, 1.98), PALE, bevel=0.0))
            rivets(s, "Body", [(sx * (X + 0.003), y + d, 0.95 + i * 0.27) for i in range(9) for d in (-0.011, 0.011)], (sx, 0, 0), ALU, r=0.006, h=0.004)
        for z in (0.80, 3.135):
            rivets(s, "Body", [(sx * (X + (0.029 if z < 1 else 0.013)), -2.08 + i * 0.26, z) for i in range(17)], (sx, 0, 0), PALE, r=0.011, h=0.007)
        for y, m in ((-2.06, MARK_R), (0.13, MARK_A), (2.06, MARK_A)):
            s.add("Body", box((0.02, 0.11, 0.045), (sx * (X + 0.036), y, 0.80), m, bevel=0.012, segments=1))
        n = 14
        for i in range(n):
            wide = (2 * LB - 0.3) / n
            s.add("Body", box((0.004, wide - 0.012, 0.05), (sx * (X + 0.006), -LB + 0.15 + wide * (i + 0.5), 0.895), TAPE_R if i % 2 == 0 else TAPE_W, bevel=0.0))
        # the paint job
        up = [(-2.16, 0.94), (2.16, 0.94), (2.16, 1.62), (1.2, 1.46), (0.0, 1.32), (-1.2, 1.22), (-2.16, 1.17)]
        stick(s, "Body", [(y * sx, z) for y, z in up], X, sx, 0, 0, PRINT, 0.0055)
        edge = [(2.16, 1.62), (1.2, 1.46), (0.0, 1.32), (-1.2, 1.22), (-2.16, 1.17)]
        lo, hi = [(y, z + 0.03) for y, z in edge], [(y, z + 0.075) for y, z in edge]
        stick(s, "Body", [(y * sx, z) for y, z in lo + hi[::-1]], X, sx, 0, 0, STAR, 0.0075)
        s.seen.append([B, up, "x", sx, PRINT])
        s.words_at("Body", "FRAGILE", (sx * (X + 0.010), 0.18, 2.62), 0.72, PRINT, "x", sx)
        s.words_at("Body", "MOVERS INC.", (sx * (X + 0.010), 0.18, 2.06), 0.44, PRINT, "x", sx)
        s.seen.append([B, [(-1.5, 2.34), (1.86, 2.34), (1.86, 2.92), (-1.5, 2.92)], "x", sx, mat("MoverFarPrint", "#8FB0E6", 0.5)])
        # what the customers say
        for i in range(5):
            stick(s, "Body", star_icon(0.085), X, sx, 0.18 + sx * (-1.18 + i * 0.19), 1.76, STAR if i == 0 else PALE, 0.009)
        s.words_at("Body", "1.2 STARS AND CLIMBING", (sx * (X + 0.010), 0.18 + sx * 0.60, 1.755), 0.125, INK, "x", sx)
        s.words_at("Body", "555-OOPS", (sx * (X + 0.010), 1.32, 1.13), 0.26, WHITE, "x", sx)
        # this side up (it says)
        g, c = glass_icon(0.44)
        stick(s, "Attic", g, X, sx, LB + 0.76, 2.60, PRINT)
        stick(s, "Attic", c, X, sx, LB + 0.76, 2.60, SKIN, 0.011)
        for d in (-0.13, 0.13):
            stick(s, "Attic", arrow_icon(0.36), X, sx, LB + 0.28 + d, 2.66, PRINT)
        stick(s, "Attic", rect(-0.24, 0.24, 0.0, 0.035), X, sx, LB + 0.28, 2.60, PRINT)

    # the frame round the way in, its lamps, and what the ramp hangs on
    for sx in (1, -1):
        s.add("Body", box((0.105, 0.05, 2.42), (sx * 1.152, -LB - 0.018, 1.975), ALU, bevel=0.01, segments=1))
        for i in range(8):
            s.add("Body", box((0.05, 0.004, 0.22), (sx * 1.158, -LB - 0.044, 1.02 + i * 0.25), TAPE_R if i % 2 == 0 else TAPE_W, bevel=0.0))
        s.add("Body", box((0.12, 0.05, 0.035), (sx * 1.08, -LB + 0.012, 3.226), MARK_R, bevel=0.012, segments=1))
    s.add("Body", box((2.4, 0.05, 0.105), (0, -LB - 0.018, 3.152), ALU, bevel=0.01, segments=1), box((2.4, 0.07, 0.075), (0, -LB - 0.01, 0.762), ALU, bevel=0.01, segments=1))
    for x in (-0.2, 0.0, 0.2):
        s.add("Body", box((0.12, 0.05, 0.035), (x, -LB + 0.012, 3.226), MARK_R, bevel=0.012, segments=1))
    return B


def inside_box(s):
    """What you look at while you're strapping things down."""
    s.add("Body", box((2.34, 2 * LB - 0.06, 0.05), (0, 0, 0.772), IRON, bevel=0.0))
    boards(s, "Body", (-IN, -LB - 0.005, FLOOR - 0.016), (1, 0, 0), (0, 1, 0), (0, 0, 1), 2 * IN, 2 * LB - 0.03, 0.147, FLOORS, seed=5, t=0.016, c=0.006)
    for x in (-0.55, 0.0, 0.55):
        s.add("Body", box((0.045, 2 * LB - 0.1, 0.004), (x, -0.03, FLOOR + 0.001), ALU, bevel=0.0))
        for i in range(16):
            s.add("Body", box((0.014, 0.09, 0.002), (x, -2.0 + i * 0.265, FLOOR + 0.0035), INK, bevel=0.0))
    s.add("Body", box((2 * IN + 0.02, 0.02, CEIL - FLOOR), (0, LB - 0.04, (CEIL + FLOOR) / 2), LINER, bevel=0.0), box((2 * IN, 2 * LB - 0.08, 0.02), (0, 0, CEIL + 0.012), LINER, bevel=0.0))
    for i in range(7):
        s.add("Body", box((2 * IN, 0.045, 0.035), (0, -1.9 + i * 0.63, CEIL - 0.012), ALU, bevel=0.0))
    for sx in (1, -1):
        s.add("Body", box((0.02, 2 * LB - 0.04, CEIL - FLOOR), (sx * (IN + 0.022), 0, (CEIL + FLOOR) / 2), LINER, bevel=0.0))
        for k in range(4):
            s.add("Body", box((0.026, 2 * LB - 0.1, 0.15), (sx * (IN - 0.002), -0.02, FLOOR + 0.3 + k * 0.42), PANELS[(k * 3 + (sx > 0)) % 4], bevel=0.007, segments=1))
            for y in (-1.95, -0.98, 0.0, 0.98, 1.95):
                rivets(s, "Body", [(sx * (IN - 0.015), y, FLOOR + 0.26 + k * 0.42 + d) for d in (0.0, 0.08)], (-sx, 0, 0), ALU, r=0.009, h=0.005)
        s.add("Body", box((0.024, 2 * LB - 0.1, 0.11), (sx * (IN - 0.002), -0.02, FLOOR + 1.98), ALU, bevel=0.006, segments=1))
        for i in range(17):
            s.add("Body", box((0.006, 0.09, 0.045), (sx * (IN - 0.014), -2.02 + i * 0.25, FLOOR + 1.98), INK, bevel=0.0))
    for k in range(4):
        s.add("Body", box((2 * IN - 0.04, 0.026, 0.15), (0, LB - 0.062, FLOOR + 0.3 + k * 0.42), PANELS[(k * 5 + 2) % 4], bevel=0.007, segments=1))
    # the lamp, and some advice
    s.add("Body", box((0.40, 0.24, 0.03), (0, -0.2, CEIL - 0.03), ALU, bevel=0.012, segments=1), box((0.34, 0.18, 0.03), (0, -0.2, CEIL - 0.045), mat("TaxiSign", "#FFE7BE", 0.3, emit="#FFE2B0"), bevel=0.012, segments=1))
    s.add("Body", box((0.66, 0.008, 0.40), (0.42, LB - 0.057, 2.62), PAPER, bevel=0.004, segments=1), text("LIFT WITH YOUR LEGS.\nBLAME YOUR BACK.", (0.42, LB - 0.062, 2.64), 0.062, INK, rot=(R90, 0, 0), extrude=0.001),
          text("the management", (0.42, LB - 0.062, 2.49), 0.036, TAPE_R, rot=(R90, 0, 0), extrude=0.001))
    # blankets nobody folds properly, a roll of paper, two straps on their hooks
    turn, lie = (0.09, -0.07, 0.11, -0.04), ((0.0, 0.0), (0.02, -0.015), (-0.025, 0.01), (0.015, 0.02))
    for b in range(4):
        x, y = -IN + 0.44 + lie[b][0], LB - 0.40 + lie[b][1]
        for half in (0, 1):
            s.add("Junk", box((0.75 - half * 0.02, 0.55 - half * 0.015, 0.044), (x, y, FLOOR + 0.028 + b * 0.09 + half * 0.043), [BLANKET, BLANKET, BLANKET2, BLANKET][b], bevel=0.018, segments=2, rot=(0, 0, turn[b])))
    s.add("Junk", cyl(0.06, 1.6, (IN - 0.16, LB - 0.2, FLOOR + 0.8), PANELS[0], rot=(0.0, 0.1, 0.0), verts=16), cyl(0.045, 1.61, (IN - 0.16, LB - 0.2, FLOOR + 0.8), INK, rot=(0.0, 0.1, 0.0), verts=12))
    for i, (x, m) in enumerate(((-0.62, HAZARD), (-0.40, TAPE_R))):
        s.add("Junk", box((0.02, 0.06, 0.02), (x, LB - 0.09, 2.68), CHROME, bevel=0.0))
        for j in range(3):
            q = 0.05 + 0.018 * j
            s.add("Junk", sweep([(x - q, LB - 0.095 - 0.008 * j, 2.64), (x, LB - 0.10 - 0.008 * j, 2.695), (x + q, LB - 0.095 - 0.008 * j, 2.64), (x + q * 0.9, LB - 0.09 - 0.008 * j, 2.34 - 0.03 * j), (x, LB - 0.085 - 0.008 * j, 2.28 - 0.03 * j), (x - q * 0.9, LB - 0.09 - 0.008 * j, 2.34 - 0.03 * j)],
                                0.005, 0.045, m, closed=True, up=Vector((0, 1, 0)), bev=0.0))


def ramp(s):
    """Lying down, as it is when it's open: its top is the floor's height at the hinge. Shut, it's the
    back door, and what's underneath is what everybody behind them looks at."""
    w, l = RAMP
    y0, z = -LB, FLOOR
    p = "Ramp"
    s.hinge[p] = Vector(HINGE)
    s.add(p, box((w - 0.10, l - 0.03, 0.03), (0, y0 - l / 2, z - 0.026), ALU, bevel=0.0))
    for sx in (1, -1):
        s.add(p, box((0.055, l, 0.085), (sx * (w / 2 - 0.028), y0 - l / 2, z - 0.040), ALU, bevel=0.012, segments=1))
    for i in range(15):
        s.add(p, box((w - 0.13, 0.03, 0.012), (0, y0 - 0.14 - i * 0.152, z - 0.007), IRON if i % 2 else HUB, bevel=0.0))
    s.add(p, box((w, 0.10, 0.045), (0, y0 - l + 0.045, z - 0.055), IRON, bevel=0.012, segments=1), cyl(0.028, w, (0, y0 - 0.0, z - 0.04), IRON, rot=(0, R90, 0), verts=10))
    for i in range(12):
        s.add(p, box((w / 12 - 0.004, 0.05, 0.004), (-w / 2 + (i + 0.5) * w / 12, y0 - l + 0.055, z - 0.002), HAZARD if i % 2 else INK, bevel=0.0))
    # underneath: a white panel with ribs, a frame, latches, tape
    under = z - 0.044
    s.add(p, box((w - 0.14, l - 0.12, 0.012), (0, y0 - l / 2, under), SKIN, bevel=0.0))
    for y in (0.10, 0.62, 1.78, 2.28):
        s.add(p, box((w - 0.14, 0.05, 0.03), (0, y0 - y, under - 0.014), ALU, bevel=0.010, segments=1))
    face = under - 0.006

    def put(pts, x, up, m, out=0.008):
        s.add(p, face_of(prism([(x + u, y0 - (up + v)) for u, v in pts], "z", face - out, face + 0.003, m, "Print"), Vector((0, 0, -1))))
    g, c = glass_icon(0.82)
    put(g, -0.42, 0.78, PRINT)
    put(c, -0.42, 0.78, SKIN, 0.011)
    for d in (0.18, 0.62):
        put(arrow_icon(0.70), d + 0.06, 0.88, PRINT)
    put(rect(-0.46, 0.46, 0.0, 0.055), 0.46, 0.78, PRINT)
    for sx in (1, -1):
        s.add(p, box((0.05, 0.26, 0.05), (sx * 0.98, y0 - 1.2, under - 0.03), IRON, bevel=0.01, segments=1), box((0.03, 0.30, 0.03), (sx * 0.98, y0 - 1.27, under - 0.065), CHROME, bevel=0.01, segments=1))
        for i in range(6):
            s.add(p, box((0.16, 0.05, 0.004), (sx * (0.16 + i * 0.17), y0 - 0.36, face - 0.002), TAPE_R if i % 2 == 0 else TAPE_W, bevel=0.0))
    s.blocks.append(((w, 0.07, l), (0, -LB - 0.04, FLOOR + l / 2), SKIN))


# ------------------------------------------------------------------ the cab

def cab(s):
    e, L = cab_over(s, 2.42, 4.12, 2.40, [("F", 2.60, 3.76, 1.04)], (0.93, 1.36, 2.10), 1.36, wid=1.10, bot=0.44, arch=False, inner=CABIN, step=0.2)
    s.arches(e, s.yf, r=s.wr + 0.085, deep=0.34, lips=BLACK, out=0.03)
    s.bumper(e, True, 3.74, 0.74, 0.54)
    repaint(s.parts["BumperF"][-1], s.paint, HUB)
    s.blocks.append(((2.06, 0.3, 0.2), (0, 4.0, 0.64), HUB))
    s.grille_on(L, [dict(pts=[(-0.56, 0.82), (0.56, 0.82), (0.60, 1.20), (-0.60, 1.20)], bars=5, frame=0.016, bar_h=0.024)])
    s.words("Grille", "FRAGILE", L, "y", 1, (0, 1.265), 0.085, CHROME, off=0.004)
    s.lamps_on(L, [("Headlight", True, HEAD, ("round", 0.80, 1.02, 0.115), dict(rim=0.03, deep=0.45)),
                   ("Headlight", True, AMBER, ("poly", [(0.70, 0.80), (0.96, 0.80), (0.96, 0.855), (0.70, 0.855)], 0.02), dict(rim=0.012, deep=0.5)),
                   ("BumperF", True, HEAD, ("round", 0.66, 0.60, 0.052), dict(rim=0.02, deep=0.5))])
    s.add("BumperF", *plate("OOPS 1", 0, L.end(0, 0.62, True) + 0.016, 0.62, True, w=0.44))
    s.blocks.append(((0.44, 0.012, 0.12), (0, L.end(0, 0.62, True) + 0.03, 0.62), PLATE))
    for x in (-0.42, 0.42):
        s.add("BumperF", tube([(x, 4.10, 0.52), (x, 4.21, 0.52), (x, 4.22, 0.57), (x, 4.11, 0.58)], 0.014, BRAKE, n=6))
    s.arm_mirror((1.0, 3.86, 1.98), (1.33, 3.99, 2.02), 0.20, 0.38)
    s.wipers(L, [((-0.10, 1.40), (-0.74, 1.86)), ((0.70, 1.40), (0.10, 1.90))])
    # a peak over the windscreen, horns, five lamps, an aerial with a tennis ball on it
    pk = [(x, L.end(x * 0.97, 2.10, True) + 0.10 - 0.05 * abs(x) ** 3, 2.235) for x in (-1.0, -0.8, -0.5, 0.0, 0.5, 0.8, 1.0)]
    s.add("Visor", sweep([(-1.06, 3.70, 2.22)] + pk + [(1.06, 3.70, 2.22)], 0.24, 0.018, VISOR, up=Vector((0, 0.32, 1)), bev=0.0))
    s.blocks.append(((2.1, 0.24, 0.02), (0, 4.14, 2.235), VISOR, (-0.3, 0, 0)))
    for x in (-0.72, -0.36, 0.0, 0.36, 0.72):
        z = L.over(x, 3.86)
        s.add("Body", box((0.12, 0.07, 0.045), (x, 3.86, z + 0.012), MARK_A, bevel=0.016, segments=2))
    for i, x in enumerate((-0.52, -0.37)):
        z = L.over(x, 3.5) + 0.055
        s.add("Horns", finish(spin([(0.0, -0.22), (0.022, -0.22), (0.026, -0.05), (0.034, 0.08 + i * 0.05), (0.062, 0.17 + i * 0.07), (0.056, 0.17 + i * 0.07), (0.0, 0.05)], CHROME, axis="y", at=(x, 3.58, z), steps=14, smooth=60)),
              box((0.03, 0.05, 0.07), (x, 3.46, z - 0.04), IRON, bevel=0.0))
    z = L.over(0.86, 3.44)
    s.add("Antenna", cyl(0.022, 0.05, (0.86, 3.44, z + 0.02), INK, verts=10), tube([(0.86, 3.44, z), (0.862, 3.40, z + 0.42), (0.868, 3.31, z + 0.80)], 0.0055, INK, n=5),
          finish(spin([(0.033 * math.sin(math.pi * i / 8), -0.033 * math.cos(math.pi * i / 8)) for i in range(9)], BALL, axis="z", at=(0.868, 3.30, z + 0.83), steps=12, smooth=80)))
    for sx, sd in ((1, "R"), (-1, "L")):
        # up you get: a step, a bar to hold on to, and who's coming
        for o in s.parts["DoorF" + sd]:
            repaint(o, INNER, CLOTHM)
        d = L.side(3.18, 1.10, sx) - sx * 0.098
        s.add("DoorF" + sd, box((0.035, 0.44, 0.045), (d - sx * 0.012, 3.10, 1.135), DASHM, bevel=0.012, segments=1),
              box((0.010, 0.10, 0.034), (d - sx * 0.002, 3.40, 1.16), BLACK, bevel=0.0), box((0.016, 0.075, 0.016), (d - sx * 0.012, 3.395, 1.16), CHROME, bevel=0.004, segments=1),
              cyl(0.028, 0.014, (d - sx * 0.006, 3.34, 1.04), BLACK, rot=(0, R90, 0), verts=14), beam((d - sx * 0.016, 3.34, 1.04), (d - sx * 0.020, 3.245, 1.075), 0.012, CHROME),
              cyl(0.013, 0.03, (d - sx * 0.034, 3.245, 1.075), BLACK, rot=(0, R90, 0), verts=10))
        s.add("Arches", box((0.20, 0.24, 0.03), (sx * 1.0, 2.55, 0.40), ALU, bevel=0.008, segments=1), box((0.02, 0.05, 0.12), (sx * 0.93, 2.55, 0.46), IRON, bevel=0.0))
        x = L.side(2.535, 1.5, sx)
        s.add("Body", tube([(x, 2.535, 1.22), (x + sx * 0.045, 2.535, 1.25), (x + sx * 0.045, 2.535, 1.86), (x - sx * 0.01, 2.535, 1.89)], 0.013, CHROME, n=8))
        s.words("DoorF" + sd, "FRAGILE MOVERS INC.", L, "x", sx, (3.14, 1.175), 0.072, WHITE, off=0.006)
        s.words("DoorF" + sd, "driver carries less than $20 worth of skill", L, "x", sx, (3.14, 1.105), 0.034, WHITE, off=0.006)
    return e, L


def cab_inside(s, L):
    zf, dash, top = 0.56, 3.72, 1.32
    s.seats = [(-0.5, 2.95, 0.93), (0.5, 2.95, 0.93)]
    s.driver(-0.5, 3.17, zf, 0.93, dash, top, (-1.0, 1.0), tilt=38.0, r=0.2)
    for o in s.parts["Interior"]:
        for a, b in ((TRIM, DASHTOP), (INNER, DASHM), (SEAT, SEATM), (SEAT2, SEATN)):
            repaint(o, a, b)
    p = []
    f = dash - 0.150        # the face of the dash
    p += seat(0.5, 3.17, 0.93, 0.52, 0.62, SEATM, SEATN) + [box((0.3, 0.34, 0.2), (0.5, 2.97, 0.66), DASHM, bevel=0.03, segments=1)]
    p += [box((2.04, 1.56, 0.03), (0, 3.26, zf - 0.015), BLACK, bevel=0.0), box((2.0, 0.02, 1.66), (0, 2.50, 1.40), ROOFING, bevel=0.0), box((1.86, 1.28, 0.02), (0, 3.12, 2.335), ROOFING, bevel=0.0),
          # the engine's under there, and it's warm: somebody's jacket, the gear stick, the handbrake
          box((0.40, 0.98, 0.30), (0, 3.02, zf + 0.15), DASHM, bevel=0.06, segments=2), box((0.34, 0.5, 0.03), (0, 2.86, zf + 0.315), CLOTHM, bevel=0.012, segments=1, rot=(0, 0, 0.12)),
          finish(spin([(0.075, 0.0), (0.06, 0.02), (0.064, 0.03), (0.045, 0.05), (0.048, 0.06), (0.024, 0.085), (0.0, 0.085)], RUBBER, axis="z", at=(0.02, 3.34, zf + 0.29), steps=14)),
          tube([(0.02, 3.34, zf + 0.34), (0.02, 3.30, zf + 0.58), (0.02, 3.22, zf + 0.70)], 0.011, CHROME, n=6),
          finish(spin([(0.0, -0.034), (0.026, -0.024), (0.036, 0.0), (0.026, 0.026), (0.0, 0.034)], INK, axis="z", at=(0.02, 3.21, zf + 0.72), steps=12, smooth=80)),
          tube([(-0.16, 2.78, zf + 0.28), (-0.16, 3.02, zf + 0.46)], 0.016, INNER, n=7), cyl(0.013, 0.03, (-0.16, 3.03, zf + 0.468), BRAKE, rot=(math.radians(-53), 0, 0), verts=8)]
    # air vents, the radio, the glove box
    for vx in (-0.90, -0.14, 0.42, 0.90):
        p.append(box((0.14, 0.012, 0.075), (vx, f - 0.055, top - 0.10), BLACK, bevel=0.004, segments=1))
        for i in range(4):
            p.append(box((0.125, 0.014, 0.006), (vx, f - 0.061, top - 0.126 + i * 0.0175), HUB, bevel=0.0, rot=(0.4, 0, 0)))
    q = f - 0.055
    p += [box((0.27, 0.014, 0.090), (0.14, q, top - 0.10), BLACK, bevel=0.005, segments=1), box((0.12, 0.006, 0.036), (0.14, q - 0.008, top - 0.085), LCD, bevel=0.0),
          text("FM 99.PIVOT", (0.14, q - 0.0115, top - 0.085), 0.017, INK, rot=(R90, 0, 0), extrude=0.0005),
          box((0.36, 0.012, 0.13), (0.66, q + 0.004, top - 0.21), DASHM, bevel=0.004, segments=1), box((0.06, 0.014, 0.018), (0.66, q - 0.006, top - 0.165), CHROME, bevel=0.004, segments=1),
          box((0.17, 0.002, 0.045), (0.66, q - 0.004, top - 0.225), STAR, bevel=0.0, rot=(0, 0.05, 0)), text("NAPKINS ONLY", (0.66, q - 0.0058, top - 0.225), 0.019, INK, rot=(R90, 0.05, 0), extrude=0.0005)]
    for sx in (-1, 1):
        p.append(cyl(0.016, 0.022, (0.14 + sx * 0.102, q - 0.014, top - 0.10), CHROME, rot=(R90, 0, 0), verts=14))
    for i in range(5):
        p.append(box((0.018, 0.008, 0.010), (0.092 + i * 0.024, q - 0.009, top - 0.122), HUB, bevel=0.0))
    # on the dash: the job sheet, yesterday's coffee, a parking ticket or two
    p += [box((0.17, 0.24, 0.008), (0.34, 3.80, top + 0.006), CLOTHM, bevel=0.002, segments=1, rot=(0, 0, -0.25)), box((0.15, 0.20, 0.004), (0.343, 3.79, top + 0.012), PAPER, bevel=0.0, rot=(0, 0, -0.25)),
          box((0.06, 0.02, 0.012), (0.318, 3.895, top + 0.015), CHROME, bevel=0.003, segments=1, rot=(0, 0, -0.25)),
          finish(spin([(0.0, 0.0), (0.030, 0.0), (0.040, 0.10), (0.043, 0.103), (0.043, 0.112), (0.0, 0.112)], CUPM, axis="z", at=(0.05, 3.72, top), steps=16)),
          finish(spin([(0.0345, 0.03), (0.0395, 0.075)], CLOTHM, axis="z", at=(0.05, 3.72, top), steps=16)),
          box((0.10, 0.06, 0.002), (0.60, 3.90, top + 0.002), STAR, bevel=0.0, rot=(0, 0, 0.4)), box((0.10, 0.06, 0.002), (0.66, 3.87, top + 0.004), STAR, bevel=0.0, rot=(0, 0, -0.2))]
    # sun visors, the CB radio the boss calls on, its curly cord, a pair of furry dice
    for sx in (-1, 1):
        p.append(box((0.60, 0.17, 0.02), (sx * 0.56, 3.74, 2.245), ROOFING, bevel=0.008, segments=1, rot=(0.42, 0, 0)))
    p += [box((0.24, 0.15, 0.06), (0, 3.66, 2.285), BLACK, bevel=0.01, segments=1), box((0.07, 0.004, 0.028), (-0.05, 3.583, 2.286), LCD, bevel=0.0), text("19", (-0.05, 3.5805, 2.286), 0.026, INK, rot=(R90, 0, 0), extrude=0.0005),
          box((0.05, 0.034, 0.075), (0.155, 3.63, 2.21), BLACK, bevel=0.012, segments=2), cyl(0.015, 0.004, (0.155, 3.611, 2.22), CHROME, rot=(R90, 0, 0), verts=12)]
    for ox in (0.03, 0.075):
        p.append(cyl(0.011, 0.014, (ox, 3.579, 2.285), CHROME, rot=(R90, 0, 0), verts=10))
    curl = []
    for i in range(89):
        t = i / 88.0
        a = t * 2 * math.pi * 11
        curl.append((0.155 - 0.11 * t + math.cos(a) * 0.009, 3.63 + math.sin(a) * 0.009, 2.17 - 0.1 * math.sin(math.pi * t) + 0.085 * t))
    p.append(tube(curl, 0.0028, INK, n=4))
    for i, (x, y, z) in enumerate(((-0.10, 3.86, 1.99), (-0.05, 3.88, 1.94))):
        rot = (0.3 + i, 0.5, 0.2 + i * 0.7)
        p.append(box((0.055, 0.055, 0.055), (x, y, z), [TAPE_R, CUPM][i], bevel=0.012, segments=2, rot=rot))
        p.append(tube([(x, y, z + 0.03), (-0.075, 3.87, 2.24)], 0.0018, CUPM, n=3))
    s.add("Interior", *p)


# ------------------------------------------------------------------ underneath

def below(s):
    frame(s, -2.12, 3.45, 0.62)
    for y, x, w, r in ((s.yf, 1.05 - 0.02, 0.27, s.wr), (-0.55, 1.0, 0.34, 0.36), (-1.55, 1.0, 0.34, 0.36)):
        t = "F" if y > 0 else "M" if y > -1.0 else "R"
        for sx, sd in ((1, "R"), (-1, "L")):
            s.add("Wheel" + t + sd, wheel(r, sx * x, y, "W", "steel", w, tyre=0.36, colour=HUB))
            s.hinge["Wheel" + t + sd] = None

            def drum(sx=sx, x=x, y=y, w=w, r=r):
                h = w / 2
                a = spin([(0.0, -h), (r, -h), (r, h * 0.9), (r * 0.66, h)], RUBBER, at=(sx * x, y, r), sx=sx, steps=12)
                return join([a, spin([(r * 0.66, h), (r * 0.3, h * 0.8), (0.0, h * 0.95)], HUB, at=(sx * x, y, r), sx=sx, steps=12)], "Drum")
            s.blocks.append(("obj", drum))
        s.add("Arches", tube([(-x, y, r), (x, y, r)], 0.055, IRON, n=8))
        if y < 0:
            s.add("Arches", finish(spin([(0.0, -0.15), (0.11, -0.11), (0.14, 0.0), (0.11, 0.11), (0.0, 0.15)], IRON, axis="y", at=(0, y, r), steps=14)))
            for sx in (1, -1):
                s.add("Arches", box((0.07, 0.86, 0.05), (sx * 0.62, y, r + 0.12), IRON, bevel=0.0))
    for sx, sd in ((1, "R"), (-1, "L")):
        s.add("Flap" + sd, box((0.38, 0.012, 0.40), (sx * 1.0, -2.02, 0.42), BLACK, bevel=0.0), box((0.40, 0.03, 0.04), (sx * 1.0, -2.02, 0.64), IRON, bevel=0.0),
              text("SORRY", (sx * 1.0, -2.028, 0.36), 0.085, WHITE, rot=(R90, 0, 0), extrude=0.001))
        s.hinge["Flap" + sd] = Vector((sx * 1.0, -2.02, 0.62))
    # the tank on the left, the batteries on the right, a rail between the wheels on both sides
    s.add("Arches", finish(spin([(0.0, -0.47), (0.20, -0.47), (0.235, -0.44), (0.235, 0.44), (0.20, 0.47), (0.0, 0.47)], CHROME, axis="y", at=(-0.84, 1.45, 0.47), steps=22)),
          cyl(0.05, 0.05, (-0.95, 1.72, 0.68), INK, rot=(0, -0.5, 0), verts=14), box((0.42, 0.62, 0.36), (0.86, 1.62, 0.47), IRON, bevel=0.03, segments=2), box((0.44, 0.64, 0.04), (0.86, 1.62, 0.665), BLACK, bevel=0.012, segments=1),
          cyl(0.11, 0.62, (0.80, 0.72, 0.50), TRIM, rot=(R90, 0, 0), verts=16, bevel=0.03))
    s.blocks.append(((0.44, 0.94, 0.44), (-0.84, 1.45, 0.47), CHROME))
    s.blocks.append(((0.42, 0.62, 0.40), (0.86, 1.62, 0.48), IRON))
    for y in (1.16, 1.74):
        s.add("Arches", finish(spin([(0.238, -0.02), (0.246, -0.02), (0.246, 0.02), (0.238, 0.02)], BLACK, axis="y", at=(-0.84, y, 0.47), steps=22)))
    for sx in (1, -1):
        for z in (0.38, 0.60):
            s.add("Arches", box((0.03, 2.15, 0.06), (sx * 1.13, 1.18, z), ALU, bevel=0.008, segments=1))
        for y in (0.2, 1.18, 2.16):
            s.add("Arches", box((0.03, 0.05, 0.42), (sx * 1.11, y, 0.56), IRON, bevel=0.0))
        s.blocks.append(((0.03, 2.15, 0.28), (sx * 1.13, 1.18, 0.49), ALU))
    # the back: a step you hit your shin on, a plate, lamps
    s.add("BumperR", box((2.2, 0.26, 0.04), (0, -2.33, 0.455), ALU, bevel=0.0), box((2.24, 0.05, 0.13), (0, -2.46, 0.44), INK, bevel=0.012, segments=1), *plate("OOPS 1", 0.0, -2.495, 0.44, False, w=0.42, h=0.105))
    for i in range(12):
        if 4 <= i <= 7:
            continue
        x = -1.03 + i * 0.187
        s.add("BumperR", prism([(x - 0.055, 0.378), (x + 0.005, 0.378), (x + 0.055, 0.502), (x - 0.005, 0.502)], "y", -2.489, -2.482, HAZARD, "Hazard"))
    for x in (-0.6, 0.6):
        s.add("BumperR", box((0.07, 0.4, 0.09), (x, -2.2, 0.50), IRON, bevel=0.0))
    s.blocks.append(((2.24, 0.3, 0.13), (0, -2.33, 0.44), HAZARD))
    for x, w, m in ((1.02, 0.20, TAIL), (0.84, 0.13, AMBER), (0.71, 0.10, HEAD)):
        lamp_box(s, "TailLight", x, -2.245, 0.62, w, 0.12, m)
    for sx, sd in ((1, "R"), (-1, "L")):
        s.add("TailLight" + sd, box((0.50, 0.03, 0.15), (sx * 0.895, -2.215, 0.62), BLACK, bevel=0.012, segments=1))
    s.add("Exhaust", tube([(-0.5, 1.0, 0.44), (-0.5, -0.1, 0.44), (-0.46, -1.8, 0.44), (-0.50, -2.15, 0.36), (-0.52, -2.42, 0.34)], 0.042, IRON, n=8), cyl(0.10, 0.7, (-0.5, 0.45, 0.44), ALU, rot=(R90, 0, 0), verts=16, bevel=0.03))
    # a ladder up the back corner, on the driver's side
    for y in (-1.96, -1.60):
        s.add("Ladder", tube([(-1.22, y, 0.92), (-1.295, y, 0.95), (-1.295, y, 3.05), (-1.30, y, 3.24), (-1.22, y, 3.28)], 0.017, CHROME, n=7))
        for z in (1.05, 2.95):
            s.add("Ladder", box((0.08, 0.025, 0.025), (-1.25, y, z), IRON, bevel=0.0))
    for k in range(7):
        s.add("Ladder", cyl(0.013, 0.36, (-1.295, -1.78, 1.12 + k * 0.30), CHROME, rot=(R90, 0, 0), verts=7))
    s.blocks.append(((0.02, 0.38, 2.2), (-1.295, -1.78, 2.05), HUB))
    s.engine_at(3.1, 0.58, 0.44, 0.7, 0.24)


class Mover(Big):
    plain = False        # (the train's kit asks)

    def words_at(s, part, what, at, size, m, axis, side):
        """Lettering on something flat: only its face, there's nothing to see behind it."""
        rot = (R90, 0, R90 * side) if axis == "x" else (R90, 0, math.pi if side > 0 else 0.0)
        s.add(part, face_of(text(what, at, size, m, rot=rot, extrude=0.001), Vector((side, 0, 0) if axis == "x" else (0, side, 0))))


def truck_movers(s):
    cargo_box(s)
    inside_box(s)
    ramp(s)
    e, L = cab(s)
    cab_inside(s, L)
    below(s)


WHEELS = ["WheelFL", "WheelFR", "WheelRL", "WheelRR", "WheelML", "WheelMR"]
MOVER = {"truck_movers": dict(make=truck_movers, L=6.75, W=2.42, H=3.21, wr=0.42, yf=3.2, yr=-1.05, belt=1.3, paint=BLUE, cab=[2.1, 2.40, 1.7, -3.27], pipes=[(-0.52, -2.44, 0.34)],
                              notes=dict(moving=WHEELS + ["SteeringWheel", "Ramp"], wheel_names=WHEELS, radii=[0.42, 0.42, 0.36, 0.36, 0.36, 0.36], mid=-0.95, under=0.5, finish=[0.22, 0.3, 1.0, 0.0],
                                         # (it can lose a wheel at the back and still get home; not one it steers with)
                                         loose={"WheelFL": [99.0, 40.0], "WheelFR": [99.0, 40.0], "WheelRL": [11.0, 34.0], "WheelRR": [11.0, 34.0], "WheelML": [11.0, 34.0], "WheelMR": [11.0, 34.0]}))}


if __name__ == "__main__":
    for kind, k in MOVER.items():
        t = time.time()
        c = Mover(kind, k)
        c.build()
        save(kind, c.far(), c.notes())
        print("CAR %s took %.1f s" % (kind, time.time() - t))
