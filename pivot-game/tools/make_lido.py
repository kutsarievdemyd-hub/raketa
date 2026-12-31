"""THE DEEP END, the city's lido on the lawn in the north-east: the terrace with its pools, the house one goes in by, the
tower, the slide, the cabins, whoever's in charge of the points (see arch_kit.py, and make_hills.py for how the spots'
names are read). Where all of it stands, and what the water does: godot/scripts/lido.gd.

    cd pivot-game/tools; ONLY=li_tower blender -b --python make_lido.py
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from arch_kit import *  # noqa: E402,F401,F403
from car_kit import _along  # noqa: E402
from make_country import (CHROME, CONC, DARK, INK, STEEL, WHITE, YEL)  # noqa: E402,F401
from make_depot import plate  # noqa: E402
from make_hills import BLACK, DEEP, PAVE, WARM, Villa, along  # noqa: E402,F401
from make_park import slope, steps  # noqa: E402
from make_shore import BLUE, RED, SUN, TEAL  # noqa: E402,F401

T_ = 1.3                                      # how high the terrace is
DECK = (-32.0, 44.0, -17.0, 12.0)
RAMP = (22.4, 27.0)
CHESS = (-24.4, -18.0, 2.6, 9.0)
MAIN = (4.0, 29.0, -13.0, -0.5)               # the big pool
KIDS = (-16.0, -7.0, -11.0, -4.0)             # the small one
WATER_Z = T_ - 0.15
NAVY = F("#1F3D6B", 0.6)
PLA = T("stucco", 2.6, "#F6F3EA", grime=0.25)
STONE_ = T("paving", 2.0, "#E9E2D2", grime=0.35)
LINE = T("bathtile", 1.2, "#1D4E86", rough=0.3, grime=0.1)
LIGHT = T("bathtile", 1.2, "#8FE0EA", rough=0.3, grime=0.1)


def li_deck():
    """The terrace, with two holes in it that hold water. It's concrete: it stays."""
    v = Villa("li_deck", PLA, WHITE)
    x0, x1, y0, y1 = DECK
    o, c = plate(x0, x1, y0, y1, 0.0, T_, STONE_, [MAIN, KIDS])
    # what one sees of it from the lawn: white, with a blue stripe
    for a, b, u, w in ((x0, x1, y1, y1 + 0.03), (x0, x1, y0 - 0.03, y0), (x0 - 0.03, x0, y0, y1), (x1, x1 + 0.03, y0, y1)):
        o += [bx(a, b, u, w, 0.0, T_, PLA), bx(a - 0.01, b + 0.01, u - 0.01, w + 0.01, T_ - 0.42, T_ - 0.22, BLUE)]
    for k, (h, floor) in enumerate(((MAIN, 0.04), (KIDS, T_ - 0.55))):
        a, b, p, q = h
        o += [bx(a, b, p, q, floor - 0.04 if k == 0 else 0.0, floor, DEEP if k == 0 else LIGHT)]
        c.append(((a + b) / 2, (p + q) / 2, floor / 2, b - a, q - p, floor))
        for r in ((a, a + 0.02, p, q), (b - 0.02, b, p, q), (a, b, p, p + 0.02), (a, b, q - 0.02, q)):
            o += [bx(*r, floor, T_, DEEP if k == 0 else LIGHT), bx(r[0] - 0.004, r[1] + 0.004, r[2] - 0.004, r[3] + 0.004, T_ - 0.3, T_ - 0.02, LINE)]
        e = 0.32
        o += [bx(a - e, b + e, p - e, p + 0.04, T_ - 0.01, T_ + 0.045, WHITE), bx(a - e, b + e, q - 0.04, q + e, T_ - 0.01, T_ + 0.045, WHITE), bx(a - e, a + 0.04, p, q, T_ - 0.01, T_ + 0.045, WHITE), bx(b - 0.04, b + e, p, q, T_ - 0.01, T_ + 0.045, WHITE)]
    # lines to keep to, and what it says on the bottom
    a, b, p, q = MAIN
    for i in range(5):
        y = p + 1.25 + 2.5 * i
        o += [bx(a + 1.6, b - 1.6, y - 0.11, y + 0.11, 0.04, 0.05, LINE), bx(a + 1.6, a + 1.82, y - 0.5, y + 0.5, 0.04, 0.052, LINE), bx(b - 1.82, b - 1.6, y - 0.5, y + 0.5, 0.04, 0.052, LINE)]
    for i in (1, 3):
        y = p + 2.5 * i + 0.0
        for k in range(24):
            o.append(cyl(0.065, 0.92, (a + 1.0 + k, y, WATER_Z), RED if k % 2 else WHITE, rot=(0, R90, 0), verts=7))
    # how deep it is, for those who ask
    for x, s in ((a + 3.2, "DEEP END"), ((a + b) / 2, "NO HOLDING BREATH OVER 5 MIN."), (b - 3.2, "ALSO DEEP")):
        for y, f in ((q + 0.75, 1), (p - 0.75, -1)):
            o.append(turned([text(s, (0, 0, 0), 0.42, BLUE, rot=(0, 0, 0), extrude=0.003)], 180.0 if f > 0 else 0.0, at=(x, y, T_ + 0.004))[0])
    o.append(turned([text("KNEE DEEP (GRANDPA'S KNEE)", (0, 0, 0), 0.4, BLUE, rot=(0, 0, 0), extrude=0.003)], 180.0, at=((KIDS[0] + KIDS[1]) / 2, KIDS[3] + 0.8, T_ + 0.004))[0])
    # ladders
    for x, y, s in ((a + 0.9, q, 1), (b - 0.9, q, 1), ((a + b) / 2, q, 1), (a + 0.9, p, -1), ((a + b) / 2, p, -1)):
        for d in (-0.25, 0.25):
            o.append(tube([(x + d, y + s * 0.4, T_), (x + d, y + s * 0.34, T_ + 0.72), (x + d, y - s * 0.06, T_ + 0.8), (x + d, y - s * 0.12, T_ - 0.1), (x + d, y - s * 0.12, 0.45)], 0.022, CHROME, n=6))
        o += [bx(x - 0.25, x + 0.25, y - s * 0.12 - 0.04, y - s * 0.12 + 0.04, z, z + 0.03, CHROME) for z in (0.5, 0.8)]
    w = []
    # steps into the water, in the corner nobody swims in; and the way up from the lawn for prams, trolleys and lorries
    k, e = steps(a, a + 2.2, p, T_, 1, WHITE, n=5, run=0.36)
    o += k
    c += e
    w.append(slope(a, a + 2.2, p, T_, 1, 0.36 * 6, CONC))
    # (straight in from the street. There's a pool behind it, but they'd never put a ramp there if that were dangerous)
    n = 8.0
    rx0, rx1 = RAMP
    o.append(raw([(rx0, y1 + n, 0.0), (rx1, y1 + n, 0.0), (rx1, y1, T_), (rx0, y1, T_), (rx0, y1, 0.0), (rx1, y1, 0.0)], [(0, 1, 2, 3), (0, 3, 4), (1, 5, 2), (0, 4, 5, 1), (4, 3, 2, 5)], T("concrete", 3.0, "#CFCBC0", grime=0.4), "Ramp"))
    for i in range(3):
        for s in (-1, 1):
            u, z = y1 + 6.6 - i * 2.0, T_ * (1.4 + i * 2.0) / n
            q = 0.9 * T_ / n
            m_ = (rx0 + rx1) / 2
            o.append(raw([(m_, u - 0.9, z + q + 0.008), (m_ + s * 1.3, u, z + 0.008), (m_ + s * 1.3, u + 0.4, z - 0.4 * T_ / n + 0.008), (m_, u - 0.5, z + 0.5 * T_ / n + 0.008)], [(0, 1, 2, 3) if s > 0 else (3, 2, 1, 0)], YEL, "Arrow", out=False))
            if o[-1].data.polygons[0].normal.z < 0:
                o[-1].data.flip_normals()
    w.append(raw([(rx0, y1 + n, 0.005), (rx1, y1 + n, 0.005), (rx1, y1, T_ + 0.005), (rx0, y1, T_ + 0.005)], [(0, 1, 2, 3)], CONC, "Way", out=False))
    if w[-1].data.polygons[0].normal.z < 0:
        w[-1].data.flip_normals()
    v.part("Terrace", o, col=c, made="stone", fixed=True, walk=w)
    # railings, in lengths that go one at a time
    def fence(axis, at, u0, u1, gaps=()):
        m = max(1, round((u1 - u0) / 3.8))
        for i in range(m):
            p_, q_ = u0 + (u1 - u0) * i / m, u0 + (u1 - u0) * (i + 1) / m
            v.rail([(p_, at), (q_ - 0.05, at)] if axis == "x" else [(at, p_), (at, q_ - 0.05)], T_, WHITE, None, h=0.95, step=1.2)
    fence("x", y1 - 0.12, x0 + 0.1, -13.1)
    fence("x", y1 - 0.12, 9.1, RAMP[0] - 0.1)
    fence("x", y1 - 0.12, RAMP[1] + 0.1, x1 - 0.1)
    fence("y", x1 - 0.12, y0 + 0.2, y1 - 0.2)
    fence("y", x0 + 0.12, y0 + 0.2, y1 - 0.2)
    fence("x", y0 + 0.12, x0 + 0.2, 5.6)
    fence("x", y0 + 0.12, 28.4, x1 - 0.1)
    v.part("Post", [bx(RAMP[0] - 0.75, RAMP[0] - 0.65, y1 + n - 0.6, y1 + n - 0.5, 0.0, 2.6, STEEL), bx(RAMP[0] - 1.7, RAMP[0] + 0.3, y1 + n - 0.5, y1 + n - 0.45, 1.5, 2.6, BLUE), words("DELIVERIES", (RAMP[0] - 0.7, y1 + n - 0.445, 2.32), 0.27, WHITE), words("STRAIGHT AHEAD", (RAMP[0] - 0.7, y1 + n - 0.445, 2.0), 0.18, WHITE), words("(MIND THE POOL)", (RAMP[0] - 0.7, y1 + n - 0.445, 1.7), 0.13, SUN)],
           col=[(RAMP[0] - 0.7, y1 + n - 0.52, 1.3, 2.0, 0.16, 2.6)], made="metal", spec=["topple", 2.0, 20])
    # a board to play on, for those who'd rather think
    v.part("Chess", [bx(*CHESS, T_, T_ + 0.012, WHITE), bx(CHESS[0] - 0.15, CHESS[1] + 0.15, CHESS[2] - 0.15, CHESS[3] + 0.15, T_ - 0.01, T_ + 0.008, NAVY)] + [bx(CHESS[0] + i * 0.8, CHESS[0] + (i + 1) * 0.8, CHESS[2] + k * 0.8, CHESS[2] + (k + 1) * 0.8, T_ + 0.004, T_ + 0.016, NAVY) for i in range(8) for k in range(8) if (i + k) % 2 == 0], fixed=True)
    v.save()


def li_gate():
    """The house at the front: straight through between the two changing rooms, and up."""
    v = Villa("li_gate", PLA, WHITE, inner=T("bathtile", 1.4, "#DDF1EE", grime=0.2), thick=0.24)
    Z, H = 0.1, 3.3
    FL = T("bathtile", 1.4, "#B9DDDA", rough=0.4, grime=0.3)
    o, c = plate(-11.1, 11.1, -3.0, 3.1, 0.0, Z, FL)
    k, e = steps(-1.9, 1.9, -3.0, T_, 1, WHITE, n=5, run=0.36)
    v.part("Floor", o + k + [bx(-1.9, 1.9, 3.1, 3.5, 0.0, 0.05, CONC)], col=c + e, fixed=True, walk=[slope(-1.9, 1.9, -3.0, T_, 1, 0.36 * 6, CONC)])
    left = v.walls("L", (-11.0, -2.0, -3.0, 3.0), Z, H, [("f", -10.0, -7.4, 2.0, 2.8, "w", 3, 0), ("f", -5.8, -3.2, 2.0, 2.8, "w", 3, 0), ("b", -8.6, -4.6, 2.0, 2.8, "w", 4, 0), ("l", -1.3, 1.3, 2.0, 2.8, "w", 3, 0), ("r", -0.55, 0.5, 0.0, 2.2, "o"), ("r", 1.0, 2.4, 0.95, 2.1, "o")])
    right = v.walls("R", (2.0, 11.0, -3.0, 3.0), Z, H, [("f", 3.2, 5.8, 2.0, 2.8, "w", 3, 0), ("f", 7.4, 10.0, 2.0, 2.8, "w", 3, 0), ("b", 4.6, 8.6, 2.0, 2.8, "w", 4, 0), ("r", -1.3, 1.3, 2.0, 2.8, "w", 3, 0), ("l", -0.55, 0.5, 0.0, 2.2, "o")])
    zr = Z + H
    rf = v.slab("Roof", (-11.5, 11.5, -3.4, 4.6), zr, zr + 0.24, T("concrete", 3.0, "#C9C6BC"), under=WHITE, on=left + right, edge=BLUE)
    zt = zr + 0.24
    # the middle goes up, the way they built them when swimming was the future
    v.part("Fin", [bx(-2.6, 2.6, -1.4, 1.4, zt, zt + 2.9, PLA), cyl(1.4, 2.9, (-2.6, 0, zt + 1.45), PLA, verts=24), cyl(1.4, 2.9, (2.6, 0, zt + 1.45), PLA, verts=24)] +
           [q for z in (0.5, 0.95, 1.4) for q in (bx(-2.6, 2.6, -1.44, 1.44, zt + z, zt + z + 0.12, BLUE), cyl(1.44, 0.12, (-2.6, 0, zt + z + 0.06), BLUE, verts=24), cyl(1.44, 0.12, (2.6, 0, zt + z + 0.06), BLUE, verts=24))] +
           [cyl(0.72, 0.08, (0, 1.42, zt + 2.2), WHITE, rot=(R90, 0, 0), verts=28), torus(0.72, 0.06, (0, 1.46, zt + 2.2), NAVY, rot=(R90, 0, 0)), beam((0, 1.49, zt + 2.2), (0, 1.49, zt + 2.72), 0.06, BLACK), beam((0, 1.49, zt + 2.2), (0.36, 1.49, zt + 2.05), 0.07, BLACK), words("HALF PAST WET", (0, 1.445, zt + 1.24), 0.24, NAVY)],
           col=[(0, 0, zt + 1.45, 7.6, 2.6, 2.9)], made="stone", on=rf, spec=["burst", 4.5, 900, [4, 2, 3]])
    v.part("Pole", [cyl(0.07, 5.0, (0, 0, zt + 5.4), WHITE, verts=10), sphere(0.2, (0, 0, zt + 7.95), SUN, segs=12, rings=8)] + [bx(-0.9 + i * 0.6 - 0.24, -0.9 + i * 0.6 + 0.24, -0.02, 0.02, zt + 7.0 - 0.1 * i, zt + 7.5 - 0.1 * i, [RED, WHITE, BLUE, SUN][i]) for i in range(4) if i != 1], col=[(0, 0, zt + 5.4, 0.2, 0.2, 5.0)], made="metal", on=["Fin"], spec=["topple", 5.0, 60])
    big = L("#8FE8FF", 2.2, "#2C6FBF")
    v.part("Word", [letters("THE DEEP END", (-6.0, 4.5, zt + 0.62), 1.05, big, extrude=0.06, align="CENTER"), bx(-10.4, -1.6, 4.46, 4.5, zt + 0.1, zt + 0.18, STEEL)] + [bx(x - 0.03, x + 0.03, 4.42, 4.48, zt, zt + 0.9, STEEL) for x in (-10.2, -7.4, -4.6, -1.8)], col=[(-6.0, 4.48, zt + 0.6, 8.8, 0.2, 1.0)], made="metal", on=rf, spec=["fall", 3.0, 60])
    v.part("Sub", [bx(2.2, 11.3, 4.58, 4.66, zt - 0.02, zt + 0.5, NAVY), words("MUNICIPAL LIDO.  PLEASE DRY OFF BEFORE SWIMMING.", (6.75, 4.67, zt + 0.24), 0.3, WHITE)], made="wood", on=rf, ghost=True)
    for s, t in ((-1, "MOVERS"), (1, "EVERYBODY ELSE")):
        v.part("Door%d" % (s + 1), [bx(s * 1.98, s * 1.94, -1.0, 0.95, Z + 2.3, Z + 2.7, NAVY), words(t, (s * 1.935, -0.03, Z + 2.5), 0.24, WHITE, face=(-s, 0))], made="wood", on=left if s < 0 else right, ghost=True)
    v.part("Price", [bx(-1.96, -1.92, 0.95, 2.45, Z + 2.25, Z + 2.75, NAVY), words("SWIM $2. FLOAT $3.", (-1.915, 1.7, Z + 2.58), 0.14, WHITE, face=(1, 0)), words("SINK: ASK INSIDE.", (-1.915, 1.7, Z + 2.38), 0.13, SUN, face=(1, 0))], made="wood", on=left, ghost=True)
    v.part("Counter", [bx(-2.3, -1.7, 1.0, 2.4, Z + 0.9, Z + 0.96, CHROME)], col=[(-2.0, 1.7, Z + 0.93, 0.6, 1.4, 0.08)], made="metal", on=left, spec=["fall", 2.5, 12])
    # the turnstile that turns whoever's behind you
    for i, x in enumerate((-0.95, 0.95)):
        v.part("Stile%d" % i, [bx(x - 0.16, x + 0.16, 1.2, 2.2, Z, Z + 1.0, STEEL, bevel=0.03), sphere(0.09, (x, 1.7, Z + 1.06), G("#5BE07A", 1.6), segs=8, rings=6)] + [beam((x - 0.16, 1.7, Z + 0.85), (x - 0.62, 1.7 + 0.2 * d, Z + 0.85 + 0.25 * e), 0.035, CHROME) for d, e in ((0, 1), (0.8, -0.6), (-0.8, -0.6))], col=[(x, 1.7, Z + 0.5, 0.34, 1.0, 1.0)], made="metal", spec=["topple", 3.0, 60])
    # the rooms
    v.put("who:ped_steward|ped_clerk:till|phone2", -3.0, 1.7, Z, (1, 0))
    for x in (-9.6, -7.7):
        v.put("fix:lockers", x, -2.45, Z, (0, 1))
    for x in (5.6, 7.5):
        v.put("fix:lockers", x, -2.45, Z, (0, 1))
    v.put("p:bench", -7.6, 0.2, Z, (0, -1))
    v.put("p:bench", 6.4, 0.2, Z, (0, -1))
    v.put("fix:shower", -10.2, 2.2, Z, (1, 0))
    v.put("fix:shower", 10.2, 2.2, Z, (-1, 0))
    v.put("p:towel_rail", -5.2, 2.5, Z, (0, -1))
    v.put("p:laundry_basket", 9.6, -2.2, Z)
    v.put("p:mirror", 10.5, -0.8, Z, (-1, 0))
    v.put("p:wet_floor", 0.3, -0.2, Z, (0, 1))
    v.put("p:flamingo", 4.2, 1.6, Z, (0.4, 1))
    v.put("who:ped_business:phone", -8.6, 0.9, Z, (0, 1))
    v.put("who:ped_mime:reach", 8.9, 2.0, Z, (-1, 0))
    v.put("who:ped_granny:akimbo", 3.4, -1.0, Z, (-1, 0))
    for x in (-6.5, 6.5):
        v.lamp(x, 0.0, zr, 0.3, rf, r=0.26, energy=1.2)
    v.light(0, 1.0, Z + 2.8, "#D8F2FF", 1.0, 8.0, night=True)
    v.light(-6, 6.5, zt + 0.8, "#8FE8FF", 1.4, 12.0, night=True)
    v.save()


# ------------------------------------------------------------------ the tower

LEVELS = (3.3, 6.65, 10.0)


def li_tower():
    """Three boards and a winding stair. Its foot is on the terrace; the water's on its -x side, the edge at x = -6."""
    a = Arch("li_tower")
    R0, R1, A0 = 0.55, 1.95, 180.0
    top = LEVELS[2]
    per = 18
    n = per * 3
    a.part("Column", [cyl(R0 - 0.02, top + 1.4, (0, 0, (top + 1.4) / 2), PLA, verts=20), cyl(R0 + 0.14, 0.16, (0, 0, top + 1.45), BLUE, verts=20)], col=[(0, 0, top / 2 + 0.7, 0.8, 0.8, top + 1.4)], made="stone", fixed=True)
    for k in range(3):
        z0, z1 = (0.0 if k == 0 else LEVELS[k - 1]), LEVELS[k]
        o = []
        for i in range(per):
            b = A0 + 360.0 * i / per
            h = z0 + (z1 - z0) * (i + 1) / per
            o.append(ring(R0 - 0.03, R1, h - 0.24, h, WHITE, b, b + 360.0 / per + 1.5, n=2, name="Step"))
        # the rail on its outer side
        pts = [arcp(R1 - 0.05, A0 + 14 + 332.0 * i / 24, z0 + (z1 - z0) * (14 + 332.0 * i / 24) / 360.0 + 1.0) for i in range(25)]
        o.append(tube(pts, 0.028, BLUE, n=6))
        for i in range(0, 25, 2):
            o.append(tube([pts[i] - Vector((0, 0, 1.05)), pts[i]], 0.018, BLUE, n=5))
        c = []
        for i in range(12):
            b = A0 + 30.0 * i + 15.0
            if 20 < (b - A0) < 340:
                p = arcp(R1 + 0.02, b)
                c.append((p.x, p.y, z0 + (z1 - z0) * (b - A0) / 360.0 + 0.45, 0.06, 1.0, 1.3, (0, 0, rad(b))))
        a.part("Stair%d" % k, o, col=c, made="stone", fixed=True, walk=[helix(R0 - 0.05, R1, A0 - 2, A0 + 362, z0 + 0.0, z1 + 0.02, CONC, n=8)])
    ends = (-7.6, -9.0, -10.6)
    for k, z in enumerate(LEVELS):
        x1, x0, hw = -1.93, ends[k], 1.15
        o = [bx(x0, x1, -hw, hw, z - 0.3, z, PLA, bevel=0.03), bx(x0 - 0.01, x0 + 0.9, -hw - 0.01, hw + 0.01, z - 0.12, z + 0.006, BLUE), bx(x0 + 0.05, x1, -0.3, 0.3, z - 0.62, z - 0.3, PLA)]
        c = [((x0 + x1) / 2, 0, z - 0.15, x1 - x0, 2 * hw, 0.3)]
        for s in (-1, 1):
            o += bars([(-2.05, s * (hw - 0.06), z), (x0 + 1.3, s * (hw - 0.06), z)], 0.03, 1.0, CHROME, r=0.026, rails=(1.0, 0.5), step=1.3)
            c.append(((x0 + 1.3 - 1.9) / 2, s * (hw - 0.05), z + 0.5, -1.9 - x0 - 1.3, 0.06, 1.0))
        # (what holds it up, off to the sides)
        o += [bx(-5.6, -5.2, -hw - 0.02, -hw + 0.3, 0.0, z - 0.1, PLA), bx(-5.6, -5.2, hw - 0.3, hw + 0.02, 0.0, z - 0.1, PLA)] if k == 2 else []
        if k == 2:
            c += [(-5.4, -hw + 0.14, z / 2, 0.4, 0.32, z - 0.2), (-5.4, hw - 0.14, z / 2, 0.4, 0.32, z - 0.2)]
        a.part("Board%d" % k, o, col=c, made="stone", fixed=True)
        s = ("3 M", "6 M (AND A BIT)", "10 M.  GOOD LUCK.")[k]
        a.part("Sign%d" % k, [bx(-4.6 - 0.1, -2.0, hw + 0.0, hw + 0.05, z - 0.02, z + 0.62, NAVY)] + [words(s, (-3.35, hw + 0.055, z + 0.3), (0.5, 0.26, 0.24)[k], WHITE, face=(0, 1))], made="wood", ghost=True, on=[])
        a.part("Sine%d" % k, [bx(-4.6 - 0.1, -2.0, -hw - 0.05, -hw, z - 0.02, z + 0.62, NAVY)] + [words(s, (-3.35, -hw - 0.055, z + 0.3), (0.5, 0.26, 0.24)[k], WHITE, face=(0, -1))], made="wood", ghost=True, on=[])
        a.spot("board", x0 + 1.4, 0.0, z, face=(-1, 0))
    # a plank with a mind of its own, beside it
    a.part("Spring", [bx(-7.7, -2.6, 3.0, 3.5, 0.92, 0.98, F("#5AA9E6", 0.8)), bx(-4.5, -4.2, 2.95, 3.55, 0.0, 0.9, STEEL), bx(-2.9, -2.6, 2.95, 3.55, 0.0, 0.92, STEEL), bx(-2.6, -2.2, 2.9, 3.6, 0.0, 0.5, STEEL)], col=[(-5.15, 3.25, 0.95, 5.1, 0.5, 0.08), (-4.35, 3.25, 0.45, 0.3, 0.6, 0.9), (-2.6, 3.25, 0.3, 0.8, 0.7, 0.6)], made="metal", spec=["shove", 4.0, 90])
    a.light(-6.0, 0, 7.5, "#FFF0D0", 1.6, 18.0, night=True)
    a.save()


# ------------------------------------------------------------------ the slide

TURN = [(-0.9, -9.7, 5.0), (-0.9, -7.6, 4.78), (-1.6, -4.6, 4.4), (-4.0, -1.6, 3.95), (-5.3, 1.8, 3.5), (-3.6, 5.4, 3.05), (0.0, 7.2, 2.65), (3.8, 6.3, 2.2), (5.8, 3.6, 1.7), (6.0, 1.2, 1.1), (6.0, -0.9, 0.55), (6.0, -2.3, 0.42)]


def course(n=72):
    """The way down, in even steps."""
    p = [Vector(q) for q in TURN]
    out = []
    for i in range(len(p) - 1):
        a, b, c, d = p[max(i - 1, 0)], p[i], p[i + 1], p[min(i + 2, len(p) - 1)]
        for k in range(24):
            t = k / 24.0
            out.append(0.5 * ((2 * b) + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t * t * t))
    out.append(p[-1])
    s = [0.0]
    for a, b in zip(out, out[1:]):
        s.append(s[-1] + (b - a).length)
    pts, j = [], 0
    for i in range(n + 1):
        w = s[-1] * i / n
        while j < len(s) - 2 and s[j + 1] < w:
            j += 1
        pts.append(out[j].lerp(out[j + 1], (w - s[j]) / max(1e-6, s[j + 1] - s[j])))
    return pts, s[-1]


def li_slide():
    """Yellow, thirty metres, and it ends where the lane swimmers are. Stands on the terrace, in the terrace's own measures."""
    a = Arch("li_slide")
    pts, long = course()
    r = 0.62
    prof = [(r * math.sin(rad(t)), r * (1 - math.cos(rad(t)))) for t in range(-84, 85, 21)]
    prof = [(u, v) for u, v in prof] + [(u * 1.1, v * 1.02 - 0.06) for u, v in reversed(prof)]
    k = 6
    for i in range(k):
        i0, i1 = len(pts) // k * i, len(pts) - 1 if i == k - 1 else len(pts) // k * (i + 1)
        seg = pts[i0:i1 + 1]
        o = [_along(seg, prof, SUN if i % 2 == 0 else F("#FFB020", 0.35), "Chute", False, Vector((0, 0, 1)), True)]
        c = []
        for q in range(0, len(seg) - 1, 3):
            p0, p1 = seg[q], seg[min(q + 3, len(seg) - 1)]
            d = p1 - p0
            m = (p0 + p1) / 2
            c.append((m.x, m.y, m.z - 0.04, d.length + 0.05, 1.0, 0.1, (0, -math.asin(d.z / d.length), math.atan2(d.y, d.x))))
        # a leg or two for each piece
        for q in (len(seg) // 2,):
            p = seg[q]
            if p.z > 1.0:
                o += [cyl(0.08, p.z - 0.05, (p.x, p.y, (p.z - 0.05) / 2), WHITE, verts=10), cyl(0.18, 0.05, (p.x, p.y, 0.025), STEEL, verts=12)]
                c.append((p.x, p.y, p.z / 2, 0.2, 0.2, p.z - 0.1))
        a.part("Chute%d" % i, o, col=c, made="metal", spec=["burst", 4.0, 90, [2, 2, 1]])
    # up there: a winding stair again, half a turn more than anybody likes
    cx, cy, A0 = -0.9, -13.6, 90.0
    R0, R1, top = 0.4, 1.75, 5.0
    turn = 1.5
    per = 27
    o = [cyl(R0 - 0.02, top + 1.1, (cx, cy, (top + 1.1) / 2), BLUE, verts=16)]
    for i in range(per):
        b = A0 - 360.0 * turn + 360.0 * turn * i / per
        h = top * (i + 1) / per
        q = ring(R0 - 0.03, R1, h - 0.1, h, WHITE, b, b + 360.0 * turn / per + 1.0, n=2, name="Step")
        o += turned([q], 0.0, at=(cx, cy, 0))
    rail = [arcp(R1 - 0.05, A0 - 360.0 * turn + 12 + (360.0 * turn - 26) * i / 30, 0) + Vector((cx, cy, top * (12 + (360.0 * turn - 26) * i / 30) / (360.0 * turn) + 1.0)) for i in range(31)]
    o.append(tube(rail, 0.028, CHROME, n=6))
    o += [tube([rail[i] - Vector((0, 0, 1.05)), rail[i]], 0.018, CHROME, n=5) for i in range(0, 31, 2)]
    way = helix(R0 - 0.05, R1, A0 - 360.0 * turn - 2, A0 + 2, 0.0, top + 0.02, CONC, n=8)
    a.part("Stair", o, col=[(cx, cy, top / 2, 0.7, 0.7, top)], made="stone", fixed=True, walk=turned([way], 0.0, at=(cx, cy, 0)))
    o = [bx(-2.1, 0.3, -12.3, -9.7, top - 0.2, top, PLA, bevel=0.02), bx(-2.1, -1.9, -10.0, -9.75, 0.0, top - 0.1, PLA), bx(0.1, 0.3, -10.0, -9.75, 0.0, top - 0.1, PLA)]
    c = [(-0.9, -11.0, top - 0.1, 2.4, 2.6, 0.2), (-2.0, -9.9, top / 2, 0.2, 0.25, top - 0.2), (0.2, -9.9, top / 2, 0.2, 0.25, top - 0.2)]
    for x in (-2.05, 0.25):
        o += bars([(x, -12.1, top), (x, -9.75, top)], 0.03, 1.0, CHROME, r=0.026, rails=(1.0, 0.5), step=1.1)
        c.append((x, -10.9, top + 0.5, 0.06, 2.4, 1.0))
    # an arch to go in by
    o += [tube([(-0.9 + 0.95 * math.cos(rad(t)), -9.75, top + 1.0 + 0.95 * math.sin(rad(t))) for t in range(0, 181, 15)], 0.07, RED, n=8), bx(-1.88, -1.82, -9.8, -9.7, top, top + 1.0, RED), bx(0.02, 0.08, -9.8, -9.7, top, top + 1.0, RED)]
    o += [bx(-1.9, 0.1, -9.9, -9.84, top + 2.0, top + 2.5, NAVY), words("FEET FIRST. COUCHES LAST.", (-0.9, -9.905, top + 2.25), 0.13, WHITE, face=(0, -1))]
    a.part("Top", o, col=c, made="stone", fixed=True)
    for p in pts:
        a.spot("slide", p.x, p.y, p.z)
    a.save()
    print("SLIDE %.1f m" % long)


# ------------------------------------------------------------------ what stands about

def li_cabins():
    """Seven doors, behind each of which somebody's stuck in a wet suit."""
    v = Villa("li_cabins", WHITE, thick=0.1)
    COL = [("#E63946", WHITE), ("#FFFFFF", BLUE), ("#FFC93C", WHITE), ("#2A9D8F", WHITE), ("#5AA9E6", WHITE), ("#F2799B", WHITE), ("#8BC34A", WHITE)]
    TXT = ["OCCUPIED", "OCCUPIED", "GO AWAY", "STUCK", "FREE (LIE)", "OCCUPIED", "SHY"]
    for i, ((c, m2), s) in enumerate(zip(COL, TXT)):
        x = 4.8 - i * 1.6
        m = T("siding", 1.6, c, grime=0.3)
        w, d, h = 0.78, 0.62, 2.25
        o = [bx(x - w, x + w, -d, -d + 0.06, 0, h, m), bx(x - w, x - w + 0.05, -d, d, 0, h, m), bx(x + w - 0.05, x + w, -d, d, 0, h, m), bx(x - w, x - 0.42, d - 0.06, d, 0, h, m), bx(x + 0.42, x + w, d - 0.06, d, 0, h, m), bx(x - 0.42, x + 0.42, d - 0.06, d, 2.02, h, m),
             bx(x - w - 0.04, x + w + 0.04, -d - 0.06, d + 0.1, h, h + 0.06, m2 if c != "#FFFFFF" else BLUE)]
        for q in range(7):
            u = x - 0.41 + 0.82 * q / 7
            o.append(bx(u, u + 0.82 / 7, d - 0.045, d - 0.01, 0.28, 1.98, m if q % 2 == 0 else (WHITE if c != "#FFFFFF" else BLUE)))
        o += [bx(x - 0.36, x + 0.36, d - 0.008, d + 0.005, 1.55, 1.74, WHITE), words(s, (x, d + 0.008, 1.64), 0.12, RED if s != "FREE (LIE)" else F("#2E8B57", 0.6)), sphere(0.03, (x + 0.33, d + 0.02, 1.1), CHROME, segs=8, rings=5)]
        if i in (0, 3, 5):       # (feet)
            o += [bx(x + k * 0.13 - 0.05, x + k * 0.13 + 0.05, -0.05 + 0.06 * (k > 0), 0.2 + 0.06 * (k > 0), 0.0, 0.07, F("#E8B48C", 0.8), bevel=0.02) for k in (-1, 1)] + [cyl(0.045, 0.6, (x + k * 0.13, 0.0, 0.35), F("#E8B48C", 0.8), verts=8) for k in (-1, 1)]
        v.part("Cabin%d" % i, o, col=[(x, -d + 0.05, h / 2, 2 * w, 0.1, h), (x - w + 0.05, 0, h / 2, 0.1, 2 * d, h), (x + w - 0.05, 0, h / 2, 0.1, 2 * d, h), (x, d - 0.04, h / 2, 2 * w, 0.08, h), (x, 0, h + 0.03, 2 * w, 2 * d, 0.08)], made="wood", spec=["burst", 3.0, 110, [2, 1, 3]])
    v.save()


def lounger(name, col, towel=None):
    a = Arch(name)
    m = F(col, 0.9)
    o = [bx(-0.34, 0.34, -0.55, 0.95, 0.28, 0.33, WHITE, bevel=0.02), bx(-0.31, 0.31, -0.52, 0.92, 0.33, 0.4, m, bevel=0.03)]
    back = [bx(-0.34, 0.34, -0.78, 0.0, 0.0, 0.05, WHITE, bevel=0.02), bx(-0.31, 0.31, -0.75, 0.0, 0.05, 0.12, m, bevel=0.03)]
    for q in back:
        q.data.transform(Matrix.Translation((0, -0.53, 0.28)) @ Matrix.Rotation(rad(-48), 4, "X") @ q.matrix_world)
        q.matrix_world = Matrix.Identity(4)
    o += back + [bx(p - 0.025, p + 0.025, k - 0.025, k + 0.025, 0.0, 0.28, WHITE) for p in (-0.29, 0.29) for k in (-0.5, 0.85)]
    if towel:
        o.append(bx(-0.335, 0.335, 0.1, 0.6, 0.27, 0.408, F(towel, 0.95), bevel=0.01))
    a.part("Bed", o, col=[(0, 0.2, 0.2, 0.7, 1.5, 0.4), (0, -0.78, 0.56, 0.7, 0.5, 0.5)], made="wood", spec=["shove", 2.0, 14])
    a.spot("lie", 0.0, -0.12, 0.0, face=(0, 1))
    a.save()


def li_bed():
    lounger("li_bed", "#F4F1E6", "#2F7FD0")


def shade(name, c1, c2):
    a = Arch(name)
    m1, m2 = F(c1, 0.9, 0.0, True), F(c2, 0.9, 0.0, True)
    n, r, z, h = 8, 1.55, 2.05, 0.5
    o = [cyl(0.03, 2.6, (0, 0, 1.3), WHITE, verts=8), cyl(0.28, 0.1, (0, 0, 0.05), CONC, verts=14), sphere(0.05, (0, 0, 2.62), WHITE, segs=8, rings=5)]
    for i in range(n):
        t0, t1 = 2 * math.pi * i / n, 2 * math.pi * (i + 1) / n
        p, q = (r * math.cos(t0), r * math.sin(t0)), (r * math.cos(t1), r * math.sin(t1))
        m = m1 if i % 2 else m2
        o += [raw([(0, 0, z + h), (p[0], p[1], z), (q[0], q[1], z)], [(0, 1, 2)], m, "Slice", out=False), raw([(p[0], p[1], z), (q[0], q[1], z), (q[0] * 1.01, q[1] * 1.01, z - 0.18), (p[0] * 1.01, p[1] * 1.01, z - 0.18)], [(0, 3, 2, 1)], m, "Hem", out=False)]
    a.part("Shade", o, col=[(0, 0, 1.0, 0.1, 0.1, 2.0), (0, 0, z + 0.15, 2.2, 2.2, 0.4)], made="wood", spec=["topple", 2.0, 16])
    a.save()


def li_shade_a():
    shade("li_shade_a", "#D8322E", "#FFFFFF")


def li_shade_b():
    shade("li_shade_b", "#2F7FD0", "#FFE27A")


def li_chair():
    """The highest seat in the house, for whoever has the whistle."""
    a = Arch("li_chair")
    W_ = WHITE
    o = []
    for sx in (-1, 1):
        o += [beam((sx * 0.62, 0.55, 0), (sx * 0.36, 0.3, 2.3), 0.09, W_), beam((sx * 0.62, -0.55, 0), (sx * 0.36, -0.3, 3.1), 0.09, W_), beam((sx * 0.5, 0.42, 1.1), (sx * 0.5, -0.42, 1.1), 0.06, W_), beam((sx * 0.36, 0.3, 2.62), (sx * 0.36, -0.32, 2.62), 0.07, RED)]
    o += [beam((-0.6 + 0.12 * i, 0.55 - 0.115 * i, 0.4 + 0.44 * i), (0.6 - 0.12 * i, 0.55 - 0.115 * i, 0.4 + 0.44 * i), 0.055, W_) for i in range(4)]
    o += [bx(-0.42, 0.42, -0.34, 0.36, 2.24, 2.3, RED), bx(-0.4, 0.4, -0.38, -0.32, 2.4, 3.1, RED), words("NO", (0, -0.385, 2.75), 0.34, WHITE, face=(0, -1))]
    ring_ = [torus(0.32, 0.075, (0.0, 0.62, 1.35), WHITE, rot=(R90 - 0.5, 0, 0))]
    a.part("Chair", o + ring_, col=[(0, 0, 1.15, 1.0, 0.9, 2.3), (0, -0.35, 2.7, 0.8, 0.08, 0.8)], made="wood", spec=["topple", 4.0, 70])
    a.spot("sit:ped_beach:point|cross:2.30", 0.0, 0.0, 0.0, face=(0, 1))
    a.save()


def li_judges():
    """Three people behind a table, who have never got wet themselves."""
    a = Arch("li_judges")
    CL = F("#23405E", 0.9)
    a.part("Table", [bx(-2.3, 2.3, -0.35, 0.35, 0.72, 0.78, WHITE, bevel=0.01), bx(-2.32, 2.32, 0.34, 0.37, 0.08, 0.79, CL), words("JURY.  ALL SPLASHES ARE FINAL.", (0, 0.375, 0.44), 0.26, WHITE)] + [bx(x - 0.03, x + 0.03, y - 0.03, y + 0.03, 0, 0.72, STEEL) for x in (-2.2, 2.2) for y in (-0.3, 0.3)] + [cyl(0.04, 0.16, (x, 0.1, 0.86), F("#9ED7E8", 0.2), verts=8) for x in (-1.0, 0.5, 2.0)], col=[(0, 0, 0.4, 4.6, 0.74, 0.8)], made="wood", spec=["burst", 2.5, 45, [4, 1, 1]])
    for i, x in enumerate((-1.5, 0.0, 1.5)):
        a.part("Chair%d" % i, [bx(x - 0.24, x + 0.24, -1.0, -0.54, 0.42, 0.47, WHITE), bx(x - 0.24, x + 0.24, -1.04, -1.0, 0.42, 0.95, WHITE)] + [bx(x + p - 0.02, x + p + 0.02, q - 0.02, q + 0.02, 0, 0.42, WHITE) for p in (-0.21, 0.21) for q in (-0.98, -0.57)], col=[(x, -0.78, 0.25, 0.5, 0.5, 0.45)], made="wood", spec=["shove", 2.0, 6])
        a.part("Card%d" % i, [bx(x + 0.18, x + 0.82, 0.12, 0.15, 0.95, 1.45, WHITE, bevel=0.01), bx(x + 0.47, x + 0.53, 0.1, 0.17, 0.78, 1.0, F("#B98A5A", 0.8))], made="wood", on=["Table"], ghost=True)
        a.spot("card", x + 0.5, 0.155, 1.2, face=(0, 1))
        a.spot("judge", x, -0.72, 0.0, face=(0, 1))
    a.save()


def li_kiosk():
    """Ices, and what floats."""
    v = Villa("li_kiosk", T("siding", 1.8, "#F2799B", grime=0.25), WHITE, inner=WHITE, thick=0.14)
    Z, H = 0.06, 2.6
    r = (-1.9, 1.9, -1.3, 1.3)
    v.base((-2.0, 2.0, -1.4, 1.4), Z, T("checker", 1.2, "#EDE8DE"))
    g = v.walls("G", r, Z, H, [("f", -1.5, 1.5, 1.0, 2.2, "o"), ("b", -1.4, -0.5, 0.0, 2.1, "o")], made="wood", mass=90)
    rf = v.slab("Roof", (-2.2, 2.2, -1.6, 1.9), Z + H, Z + H + 0.14, WHITE, under=WHITE, on=g, edge=F("#F2799B", 0.6), made="wood", mass=60)
    zt = Z + H + 0.14
    n = 9
    v.part("Awning", [raw([(-1.7 + 3.4 * i / n, 1.29, Z + 2.5), (-1.7 + 3.4 * (i + 1) / n, 1.29, Z + 2.5), (-1.7 + 3.4 * (i + 1) / n, 2.3, Z + 2.2), (-1.7 + 3.4 * i / n, 2.3, Z + 2.2), (-1.7 + 3.4 * (i + 1) / n, 2.3, Z + 2.02), (-1.7 + 3.4 * i / n, 2.3, Z + 2.02), (-1.7 + 3.4 * i / n, 1.29, Z + 2.46), (-1.7 + 3.4 * (i + 1) / n, 1.29, Z + 2.46), (-1.7 + 3.4 * (i + 1) / n, 2.28, Z + 2.16), (-1.7 + 3.4 * i / n, 2.28, Z + 2.16)], [(3, 2, 1, 0), (5, 4, 2, 3), (6, 7, 8, 9)], F("#F2799B", 0.8) if i % 2 == 0 else WHITE, "Stripe") for i in range(n)], col=[(0, 1.8, Z + 2.34, 3.4, 1.0, 0.08, (-0.29, 0, 0))], made="wood", on=g, spec=["fall", 2.5, 18])
    v.part("Bar", [bx(-1.6, 1.6, 1.1, 1.6, Z + 0.95, Z + 1.0, CHROME)], col=[(0, 1.35, Z + 0.98, 3.2, 0.5, 0.08)], made="metal", on=g, spec=["fall", 2.5, 14])
    v.part("Name", [bx(-1.9, 1.9, 1.88, 1.96, zt - 0.1, zt + 0.55, NAVY), words("ICE. ALSO CREAM.", (0, 1.965, zt + 0.22), 0.36, WHITE)], col=[(0, 1.92, zt + 0.22, 3.8, 0.12, 0.65)], made="wood", on=rf, spec=["fall", 2.5, 20])
    # the pride of the house
    CONE = T("shingles", 0.5, "#D9A05B", grime=0.2)
    v.part("Cone", [cyl(0.06, 1.5, (0, 0, zt + 0.75), CONE, verts=16, r2=0.62), sphere(0.66, (0, 0, zt + 1.75), F("#F7E3C0", 0.7), segs=18, rings=12), sphere(0.52, (0.08, 0.05, zt + 2.4), F("#F2799B", 0.7), segs=16, rings=10), sphere(0.12, (0.1, 0.05, zt + 2.98), RED, segs=10, rings=8)], col=[(0, 0, zt + 0.7, 0.9, 0.9, 1.4), (0, 0, zt + 2.0, 1.2, 1.2, 1.7)], made="wood", on=rf, spec=["topple", 3.0, 60])
    v.put("p:drinks_fridge", 1.3, -0.9, Z, (0, 1))
    v.put("who:ped_barista|ped_girl:till|wave", 0.2, 0.5, Z, (0, 1))
    v.light(0, 2.4, Z + 2.3, "#FFE2EA", 1.0, 7.0, night=True)
    v.save()


def li_shroom():
    """What rains on the children (and on whoever sits under it with a newspaper)."""
    a = Arch("li_shroom")
    o = [cyl(0.16, 2.0, (0, 0, 1.0), WHITE, verts=14), lathe_shell([(0.05, 2.75), (0.7, 2.62), (1.25, 2.3), (1.45, 1.95), (1.38, 1.93), (1.1, 2.15), (0.6, 2.4), (0.05, 2.5)], RED, steps=28)]
    for t, r, z, q in ((20, 0.75, 2.6, 0.17), (95, 0.95, 2.5, 0.14), (160, 0.6, 2.65, 0.15), (230, 1.0, 2.46, 0.17), (300, 0.8, 2.57, 0.13), (350, 1.25, 2.24, 0.12), (60, 1.28, 2.2, 0.12), (195, 1.26, 2.22, 0.12)):
        o.append(sphere(q, (r * math.cos(rad(t)), r * math.sin(rad(t)), z), WHITE, scale=(1, 1, 0.45), segs=10, rings=6))
    # (water, all round its edge)
    for i in range(40):
        t = 2 * math.pi * i / 40
        o.append(bx(-0.012, 0.012, -0.012, 0.012, 0.1, 1.94, F("#CFEFFA", 0.15)))
        o[-1].data.transform(Matrix.Translation((1.42 * math.cos(t), 1.42 * math.sin(t), 0)) @ o[-1].matrix_world)
        o[-1].matrix_world = Matrix.Identity(4)
    a.part("Shroom", o, col=[(0, 0, 1.0, 0.34, 0.34, 2.0), (0, 0, 2.3, 2.0, 2.0, 0.6)], made="stone", spec=["topple", 5.0, 400])
    a.save()


def li_tub():
    """A tub for a palm that would rather be on Palm."""
    a = Arch("li_tub")
    a.part("Tub", [lathe_shell([(0.62, 0.0), (0.82, 0.62), (0.88, 0.62), (0.88, 0.72), (0.74, 0.72), (0.66, 0.5), (0.05, 0.5), (0.05, 0.02)], WHITE, steps=24), cyl(0.7, 0.04, (0, 0, 0.6), T("dirt", 1.0, "#8A6A4A"), verts=20), torus(0.775, 0.035, (0, 0, 0.42), BLUE)] +
           [bx(-1.15, 1.15, -1.15, -0.95, 0.36, 0.42, F("#B98A5A", 0.8)), bx(-1.15, 1.15, 0.95, 1.15, 0.36, 0.42, F("#B98A5A", 0.8)), bx(-1.15, -0.95, -0.95, 0.95, 0.36, 0.42, F("#B98A5A", 0.8)), bx(0.95, 1.15, -0.95, 0.95, 0.36, 0.42, F("#B98A5A", 0.8))] + [bx(x - 0.05, x + 0.05, y - 0.05, y + 0.05, 0, 0.36, WHITE) for x in (-1.05, 1.05) for y in (-1.05, 1.05)],
           col=[(0, 0, 0.36, 1.5, 1.5, 0.72), (0, 0, 0.2, 2.3, 2.3, 0.4)], made="stone", spec=["burst", 4.5, 500, [2, 2, 1]])
    a.save()


def li_rules():
    a = Arch("li_rules")
    o = [bx(x - 0.05, x + 0.05, -0.05, 0.05, 0, 2.5, STEEL) for x in (-1.0, 1.0)] + [bx(-1.2, 1.2, 0.05, 0.1, 0.75, 2.5, WHITE), bx(-1.2, 1.2, 0.05, 0.11, 2.1, 2.5, RED), words("NO", (0, 0.115, 2.3), 0.34, WHITE)]
    for i, s in enumerate(("RUNNING", "PUSHING", "PIANOS", "WHAT KEVIN DID", "SMILING")):
        o.append(words(s, (0, 0.105, 1.9 - i * 0.24), 0.2, INK))
    a.part("Rules", o, col=[(0, 0.05, 1.3, 2.4, 0.16, 2.5)], made="metal", spec=["topple", 3.0, 30])
    a.save()


def li_court():
    """A tennis court. The net's been stolen; what's there instead comes with lido.gd."""
    a = Arch("li_court")
    G1, G2 = T("concrete", 3.0, "#3F8F6A", grime=0.3), T("concrete", 3.0, "#2F6E9E", grime=0.3)
    o = [bx(-15.0, 15.0, -7.2, 7.2, 0.0, 0.03, G1), bx(-11.9, 11.9, -5.5, 5.5, 0.03, 0.035, G2)]
    w = 0.06
    for x in (-11.9, 11.9, -6.4, 6.4):
        o.append(bx(x - w / 2, x + w / 2, -5.5 if abs(x) > 7 else -4.12, 5.5 if abs(x) > 7 else 4.12, 0.035, 0.04, WHITE))
    for y in (-5.5, 5.5, -4.12, 4.12):
        o.append(bx(-11.9, 11.9, y - w / 2, y + w / 2, 0.035, 0.04, WHITE))
    o.append(bx(-6.4, 6.4, -w / 2, w / 2, 0.035, 0.04, WHITE))
    a.part("Court", o, col=[(0, 0, 0.015, 30.0, 14.4, 0.03)], made="stone", fixed=True)
    # wire behind each end
    for i, x in enumerate((-14.9, 14.9)):
        for k in range(4):
            y0 = -7.0 + 3.5 * k
            m = F("#2F5D46", 0.5)
            q = [bx(x - 0.03, x + 0.03, y - 0.03, y + 0.03, 0, 2.8, m) for y in (y0, y0 + 3.44)] + [bx(x - 0.02, x + 0.02, y0, y0 + 3.5, z, z + 0.04, m) for z in (0.1, 1.45, 2.76)]
            q += [bx(x - 0.006, x + 0.006, y0 + 0.25 * j, y0 + 0.25 * j + 0.014, 0.1, 2.78, m) for j in range(1, 14)] + [bx(x - 0.006, x + 0.006, y0, y0 + 3.5, 0.1 + 0.25 * j, 0.114 + 0.25 * j, m) for j in range(1, 11)]
            a.part("Wire%d%d" % (i, k), q, col=[(x, y0 + 1.75, 1.4, 0.08, 3.5, 2.8)], made="metal", spec=["topple", 2.0, 30])
    a.save()


ALL = {"li_deck": li_deck, "li_gate": li_gate, "li_tower": li_tower, "li_slide": li_slide, "li_cabins": li_cabins, "li_bed": li_bed, "li_shade_a": li_shade_a, "li_shade_b": li_shade_b, "li_chair": li_chair,
       "li_judges": li_judges, "li_kiosk": li_kiosk, "li_shroom": li_shroom, "li_rules": li_rules, "li_tub": li_tub, "li_court": li_court}

if __name__ == "__main__":
    main(ALL)
