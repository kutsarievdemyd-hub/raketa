"""CLAMSHELL COVE'S FISHING VILLAGE, Barnacle Row: a pier off the end of the quay, huts on tarred stilts along it (a bait
shop, a museum with one exhibit that isn't there, a smokehouse, a net loft, the weather station with its stone), boats,
pots, nets, and at the end of it rods for everybody: what bites here is furniture. See arch_kit.py; where all of it
stands: godot/scripts/fishing.gd.

    cd pivot-game/tools; ONLY=fv_end blender -b --python make_cove.py
"""
import math
import os
import random
import sys

from mathutils import Matrix, Vector  # noqa: E402

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from arch_kit import *  # noqa: E402,F401,F403
from make_country import (CHROME, CONC, DARK, INK, STEEL, WHITE, YEL)  # noqa: E402,F401
from make_harbour import hull, hullbox  # noqa: E402
from make_hills import BLACK, WARM, Villa, gabled  # noqa: E402,F401
from make_market import CREAM, GOLD, ball, cone, moved  # noqa: E402,F401
from make_shore import BLUE, PINK, RED, SUN, TEAL  # noqa: E402,F401

TAR = T("planks", 2.2, "#5A524B", grime=0.5)
BOARDS = T("planks", 2.4, "#C6BBA8", grime=0.55)
BOARDS2 = T("planks", 2.4, "#B4A894", grime=0.6)
OAK = T("wood", 1.2, "#C9A87C", grime=0.4)
INNER = T("siding", 0.9, "#EADFCB", grime=0.2)
SHIN = T("shingles", 1.5, "#A79F98", grime=0.35)
SHIN2 = T("shingles", 1.5, "#8C98A3", grime=0.35)
TIN = T("siding", 0.5, "#9C5A44", grime=0.6)
ROPE = F("#CDB48A", 0.9)
NET = F("#3F6B5C", 0.9, thin=True)
NET2 = F("#C97B3C", 0.9, thin=True)
RUB = F("#1C1E22", 0.9)
SILVER = F("#A9BDC6", 0.35, 0.35)
PALE = F("#E9EDEB", 0.45)
SMOKED = F("#B5702F", 0.5)
ICE = F("#DDF1F7", 0.2)
LAMP = L("#FFD08A", 2.6, "#FFF3D8")
DEEP = 9.6                                   # how far down the piles go under the boards
W0 = 1.7                                     # half as wide as the pier is


def pile(x, y, top=0.0, r=0.16, deep=DEEP):
    return cyl(r, deep + top, (x, y, (top - deep) / 2), TAR, verts=10)


def rope(p, q, sag=0.16, r=0.02, n=6, m=ROPE):
    pts = []
    for i in range(n + 1):
        t = i / n
        pts.append(tuple(p[k] + (q[k] - p[k]) * t for k in (0, 1)) + (p[2] + (q[2] - p[2]) * t - sag * 4 * t * (1 - t),))
    return tube(pts, r, m, n=5)


def planks(x0, x1, y0, y1, along="x", m=BOARDS, z=0.0, seed=1):
    """Boards that have seen weather: each its own length and height, some of them newer."""
    rng = random.Random(seed)
    o = []
    u0, u1 = (y0, y1) if along == "x" else (x0, x1)
    n = max(2, int(round((u1 - u0) / 0.3)))
    t = (u1 - u0) / n
    for i in range(n):
        a, b, d, h = u0 + t * i + 0.01, u0 + t * (i + 1) - 0.01, rng.uniform(-0.03, 0.05), rng.uniform(-0.008, 0.0)
        mm = OAK if rng.random() < 0.07 else BOARDS2 if rng.random() < 0.35 else m
        o.append(bx(x0 - d, x1 + d, a, b, z - 0.06 + h, z + h, mm) if along == "x" else bx(a, b, y0 - d, y1 + d, z - 0.06 + h, z + h, mm))
    return o


def lamp_post(a, name, x, y, on, h=2.6, to=(-1, 0)):
    dx, dy = to
    a.part(name, [cyl(0.07, h, (x, y, h / 2), TAR, verts=8), beam((x, y, h - 0.1), (x + dx * 0.55, y + dy * 0.55, h - 0.1), 0.06, TAR), beam((x, y, h - 0.55), (x + dx * 0.36, y + dy * 0.36, h - 0.12), 0.045, TAR),
                  cone(0.2, 0.05, 0.14, (x + dx * 0.5, y + dy * 0.5, h - 0.2), RED, verts=14), cyl(0.09, 0.18, (x + dx * 0.5, y + dy * 0.5, h - 0.34), LAMP, verts=10)], col=[(x, y, h / 2, 0.16, 0.16, h)], made="wood", on=on, spec=["topple", 2.5, 40])
    a.light(x + dx * 0.5, y + dy * 0.5, h - 0.45, "#FFD29A", 1.1, 8.0, night=True)


def fv_pier():
    """9.6 m of Barnacle Row, from y = 0 out along +y; boards at z = 0. Huts go on the left, boats on the right."""
    a = Arch("fv_pier")
    for i in range(2):
        y0, y1 = i * 4.8, i * 4.8 + 4.8
        d = "Deck%d" % i
        a.part(d, planks(-W0, W0, y0, y1, seed=3 + i) + [bx(x - 0.09, x + 0.09, y0, y1, -0.28, -0.06, TAR) for x in (-1.45, 0.0, 1.45)] + [bx(-W0 - 0.05, W0 + 0.05, y0 + 0.5, y0 + 0.74, -0.52, -0.28, TAR)]
               + [pile(s * 1.55, y0 + 0.62, -0.28) for s in (-1, 1)] + [beam((-1.5, y0 + 0.62, -0.6), (1.5, y0 + 0.62, -3.4), 0.12, TAR), beam((1.5, y0 + 0.5, -0.6), (-1.5, y0 + 0.5, -3.4), 0.12, TAR)],
               col=[(0, (y0 + y1) / 2, -0.14, 2 * W0, 4.8, 0.28)], made="wood", spec=["burst", 6.0, 1100, [2, 4, 1]])
        # the side where one falls in: a beam to trip over, a bollard to stub one's toe on
        a.part("Kerb%d" % i, [bx(W0 - 0.2, W0 + 0.02, y0 + 0.06, y1 - 0.06, 0.05, 0.22, TAR)] + [bx(W0 - 0.18, W0, y0 + q, y0 + q + 0.24, -0.01, 0.06, TAR) for q in (0.3, 2.3, 4.2)], col=[(W0 - 0.09, (y0 + y1) / 2, 0.11, 0.22, 4.68, 0.22)], made="wood", on=[d], spec=["burst", 3.0, 60, [1, 3, 1]])
    a.part("Bollard", [cyl(0.11, 0.42, (1.34, 2.4, 0.21), BLACK, verts=12), cyl(0.17, 0.07, (1.34, 2.4, 0.43), BLACK, verts=14), torus(0.15, 0.032, (1.34, 2.4, 0.09), ROPE), torus(0.14, 0.032, (1.35, 2.41, 0.15), ROPE)], col=[(1.34, 2.4, 0.23, 0.3, 0.3, 0.46)], made="metal", on=["Deck0"], spec=["shove", 5.0, 60])
    a.part("Tyres", [torus(0.3, 0.11, (W0 + 0.16, y, -0.55), RUB, rot=(0, R90, 0)) for y in (1.6, 6.2, 8.4)] + [rope((W0 + 0.12, y, 0.1), (W0 + 0.12, y, -0.3), 0.0) for y in (1.6, 6.2, 8.4)], made="wood", on=["Deck0"], ghost=True)
    # (a ladder, for whoever has fallen in)
    a.part("Ladder", [cyl(0.03, 2.3, (W0 + 0.1, 4.0 + s * 0.22, -0.75), STEEL, verts=6) for s in (-1, 1)] + [beam((W0 + 0.1, 3.78, -1.7 + k * 0.32), (W0 + 0.1, 4.22, -1.7 + k * 0.32), 0.035, STEEL) for k in range(6)], made="metal", on=["Deck0"], ghost=True)
    lamp_post(a, "Lamp", 1.42, 7.4, ["Deck1"])
    a.save()


def lifebuoy(x, y, z, r=0.36):
    o = [torus(r, 0.085, (x, y, z), WHITE, rot=(R90, 0, 0))]
    for k in range(4):
        o.append(tube([(x + r * math.cos(rad(k * 90 + 45 + d)), y, z + r * math.sin(rad(k * 90 + 45 + d))) for d in (-20, -10, 0, 10, 20)], 0.094, RED, n=8))
    return o


def fv_gate():
    """Where Barnacle Row begins: up a plank from the quay, under the sign."""
    a = Arch("fv_gate")
    a.part("Ramp", [prism([(-1.5, -0.15), (0.0, -0.15), (0.0, 0.0), (-1.5, -0.13)], "x", -W0, W0, BOARDS, "Ramp")], fixed=True, walk=[raw([(-W0, -1.6, -0.15), (W0, -1.6, -0.15), (W0, 0.1, 0.0), (-W0, 0.1, 0.0)], [(0, 1, 2, 3)], CONC, "Slope", out=False)])
    for s in (-1, 1):
        a.part("Post" + "lr"[s > 0], [cyl(0.15, 4.4, (s * 1.95, 0.3, 1.6), TAR, verts=10), cyl(0.19, 0.08, (s * 1.95, 0.3, 3.84), ROPE, verts=12)] + [torus(0.165, 0.035, (s * 1.95, 0.3, 0.9 + 0.07 * k), ROPE) for k in range(4)]
               + lifebuoy(s * 1.95, 0.06, 1.9), col=[(s * 1.95, 0.3, 1.6, 0.3, 0.3, 4.4)], made="wood", spec=["topple", 4.0, 160])
    a.part("Sign", [bx(-2.3, 2.3, 0.1, 0.16, 2.82, 3.72, BOARDS, bevel=0.02), bx(-2.3, 2.3, 0.44, 0.5, 2.82, 3.72, BOARDS, bevel=0.02), beam((-2.35, 0.3, 3.76), (2.35, 0.3, 3.76), 0.12, TAR), beam((-2.35, 0.3, 2.78), (2.35, 0.3, 2.78), 0.1, TAR), letters("BARNACLE ROW", (0, 0.085, 3.26), 0.5, WHITE, face=(0, -1), extrude=0.02),
                    words("POPULATION 11     SMELL: YES", (0, 0.092, 2.94), 0.2, SUN, face=(0, -1)), letters("MIND THE SEA", (0, 0.515, 3.26), 0.5, WHITE, extrude=0.02), words("(IT ISN'T GOING TO MIND YOU)", (0, 0.508, 2.94), 0.19, SUN)]
           + [ball(0.13, (x, 0.3, 2.62 - 0.02 * abs(x)), m, seg=12, rings=8) for x, m in ((-1.5, RED), (-1.1, SUN), (1.0, TEAL), (1.45, RED))] + [rope((x, 0.3, 2.8), (x, 0.3, 2.7), 0.0, 0.012) for x in (-1.5, -1.1, 1.0, 1.45)],
           col=[(0, 0.3, 3.27, 4.6, 0.16, 0.95)], made="wood", on=["Postl", "Postr"], spec=["fall", 3.0, 90])
    a.save()


# ------------------------------------------------------------------ the huts

def hut(name, skin, trim, title, sub, roof=SHIN, axis="y", size=0.44, inside=None, col=WHITE, ink=INK):
    """A fisherman's hut on its own stilts: the porch's edge (towards the pier) at y = 1.7, the sea behind it."""
    v = Villa(name, skin, trim, inner=INNER, thick=0.16)
    a = v.a
    H = 2.5
    ds = v.slab("Deck", (-4.3, 4.3, -6.4, 1.7), -0.16, 0.0, BOARDS, made="wood", mass=110.0, split=4.4)
    ps = [(x, y) for x in (-4.0, 0.0, 4.0) for y in (-6.1, -2.3, 1.3)]
    a.part("Piles", [pile(x, y, -0.16, 0.15) for x, y in ps] + [beam((-4.25, y, -0.28), (4.25, y, -0.28), 0.22, TAR) for y in (-6.1, -2.3, 1.3)] + [beam((-4.0, y, -0.6), (0.0, y, -3.6), 0.12, TAR) for y in (-6.1, 1.3)] + [beam((4.0, y, -0.6), (0.0, y, -3.6), 0.12, TAR) for y in (-6.1, 1.3)],
           col=[(x, y, -DEEP / 2 - 0.2, 0.3, 0.3, DEEP - 0.4) for x, y in ps], fixed=True)
    r = (-3.2, 3.2, -5.3, -0.1)
    w = v.walls("W", r, 0.0, H, [("f", -0.55, 0.55, 0.0, 2.1, "d"), ("f", -2.6, -1.3, 0.85, 1.95, "w", 2, 1), ("f", 1.3, 2.6, 0.85, 1.95, "w", 2, 1), ("b", -0.9, 0.9, 0.85, 1.95, "w", 3, 1), ("l", -3.4, -2.0, 0.85, 1.95, "w", 2, 1), ("r", -3.4, -2.0, 0.85, 1.95, "w", 2, 1)], made="wood", mass=60.0, on=ds)
    # white corners, as everywhere where it rains sideways
    a.part("Corners", [bx(x * 3.2 - 0.09 + x * 0.03, x * 3.2 + 0.09 + x * 0.03, y - 0.09, y + 0.09, 0.0, H, trim) for x in (-1, 1) for y in (-5.32, -0.08)], on=w, ghost=True, made="wood")
    gabled(v, "Roof", r, H, 2.3 if axis == "y" else 2.0, 0.42, roof, w, skin, axis=axis, trim=trim, win=None)
    # the name goes where everybody sees it: on the gable, or on a board along the eaves
    if axis == "y":
        o = [bx(-1.55, 1.55, 0.02, 0.1, H - 0.02, H + 0.98, col, bevel=0.02)]
        y, z = 0.105, H + 0.5
    else:
        o = [bx(-2.5, 2.5, 0.42, 0.5, H - 0.32, H + 0.62, col, bevel=0.02)] + [beam((s * 2.0, 0.1, H - 0.2), (s * 2.0, 0.44, H + 0.2), 0.06, trim) for s in (-1, 1)]
        y, z = 0.505, H + 0.16
    n = title.split("|")
    if len(n) == 2:
        o += [letters(n[0], (0, y, z + 0.17), size, ink, extrude=0.012), letters(n[1], (0, y, z - 0.17), size, ink, extrude=0.012)]
        z -= 0.13
    else:
        o += [letters(n[0], (0, y, z), size, ink, extrude=0.012)]
    o.append(words(sub, (0, y + 0.002, z - 0.29), 0.145, RED if col is not RED else CREAM))
    a.part("Name", o, col=[(0, y - 0.05, H + 0.4, 3.1, 0.12, 1.0)], made="wood", on=[w[0]], spec=["fall", 2.5, 30])
    a.part("Lantern", [beam((0.9, -0.1, 2.28), (0.9, 0.22, 2.28), 0.04, BLACK), cyl(0.09, 0.2, (0.9, 0.22, 2.1), LAMP, verts=10), cone(0.14, 0.03, 0.1, (0.9, 0.22, 2.24), BLACK, verts=10)], on=[w[0]], ghost=True, made="metal")
    a.light(0.9, 0.5, 1.95, "#FFD29A", 0.9, 6.0, night=True)
    a.part("Bulb", [cyl(0.012, 0.5, (0, -2.6, 2.25), DARK, verts=5), ball(0.09, (0, -2.6, 1.95), LAMP, seg=10, rings=7)], on=w[:1], ghost=True, made="glass")
    a.light(0, -2.6, 1.85, "#FFDFAE", 1.2, 6.5)
    v.rail([(-4.2, -6.3), (4.2, -6.3)], 0.0, TAR, ds, h=0.9, step=1.4)
    v.rail([(-4.2, -6.2), (-4.2, 1.0)], 0.0, TAR, ds, h=0.9, step=1.4)
    v.rail([(4.2, -6.2), (4.2, 1.0)], 0.0, TAR, ds, h=0.9, step=1.4)
    if inside:
        inside(v, a, ds, w)
    a.save()


def fish(at, m, long=0.5, turn=(0, 0, 0), eye=True):
    """One fish, its nose to +y before it's turned."""
    o = [sphere(0.5, (0, 0, 0), m, scale=(0.2, 1.0, 0.36), segs=10, rings=7), raw([(0.0, -0.40, 0.0), (0.02, -0.78, 0.24), (0.02, -0.66, 0.0), (0.02, -0.78, -0.24), (-0.02, -0.78, 0.24), (-0.02, -0.66, 0.0), (-0.02, -0.78, -0.24)], [(0, 1, 2), (0, 2, 3), (0, 5, 4), (0, 6, 5), (1, 4, 5, 2), (2, 5, 6, 3)], m, "Tail", out=False)]
    if eye:
        o += [sphere(0.045, (s * 0.075, 0.3, 0.05), INK, segs=6, rings=4) for s in (-1, 1)]
    M = Matrix.Translation(at) @ Matrix.Rotation(turn[2], 4, "Z") @ Matrix.Rotation(turn[1], 4, "Y") @ Matrix.Rotation(turn[0], 4, "X") @ Matrix.Scale(long, 4)
    return moved(o, M)


def fv_hut_a():
    """BAIT & SWITCH: worms and sandwiches, from the same fridge."""
    def more(v, a, ds, w):
        a.part("Counter", [bx(-2.9, 1.2, -3.35, -2.75, 0.0, 0.95, T("siding", 0.8, "#7FB3C2", grime=0.3)), bx(-3.0, 1.3, -3.45, -2.65, 0.95, 1.02, OAK, bevel=0.01)], col=[(-0.85, -3.05, 0.5, 4.2, 0.75, 1.02)], made="wood", on=ds, spec=["burst", 3.0, 90, [4, 1, 2]])
        jars = []
        for i in range(5):
            x = -2.6 + i * 0.42
            jars += [cyl(0.13, 0.28, (x, -3.0, 1.17), [PINK, SMOKED, PINK, F("#7B9B4E", 0.7), SMOKED][i], verts=10), cyl(0.14, 0.05, (x, -3.0, 1.33), DARK, verts=10)]
        a.part("Jars", jars + [bx(0.0, 0.9, -2.78, -2.74, 0.3, 0.72, CREAM), words("WORMS $2", (0.45, -2.735, 0.58), 0.13, INK), words("SANDWICH $2", (0.45, -2.735, 0.38), 0.13, INK)], col=[(-1.76, -3.0, 1.18, 2.0, 0.3, 0.34)], made="glass", on=["Counter"], spec=["burst", 1.6, 8, [4, 1, 1]])
        o = [bx(-3.0, 1.9, -5.1, -4.8, z, z + 0.04, OAK) for z in (0.4, 0.9, 1.4, 1.9)] + [bx(x - 0.03, x + 0.03, -5.1, -4.8, 0.0, 2.1, OAK) for x in (-3.0, -0.6, 1.9)]
        rng = random.Random(5)
        for z in (0.44, 0.94, 1.44):
            for k in range(9):
                x = -2.75 + k * 0.52
                if abs(x + 0.6) < 0.12:
                    continue
                h = rng.uniform(0.16, 0.34)
                o.append(bx(x - 0.15, x + 0.15, -5.05, -4.85, z, z + h, rng.choice([RED, BLUE, SUN, TEAL, CREAM, OAK])))
        a.part("Shelf", o, col=[(-0.55, -4.95, 1.05, 5.0, 0.32, 2.1)], made="wood", on=ds, spec=["burst", 2.5, 70, [4, 1, 3]])
        # rods against the wall, for sale (they've all been used once)
        o = []
        for k in range(6):
            x = 2.85 + 0.03 * (k % 2)
            y = -4.9 + k * 0.17
            o += [beam((x - 0.35, y, 0.05), (x + 0.12, y + 0.05, 2.35), 0.028, [RED, BLUE, OAK, TEAL, DARK, SUN][k]), beam((x - 0.35, y, 0.05), (x - 0.25, y + 0.01, 0.5), 0.05, DARK)]
        a.part("Rods", o, col=[(2.8, -4.5, 1.2, 0.4, 1.0, 2.3)], made="wood", on=ds, spec=["fall", 2.0, 10])
        a.part("Offer", [bx(-3.75, -2.55, 0.5, 0.54, 0.35, 1.2, CREAM, bevel=0.01), bx(-3.68, -3.6, 0.4, 0.5, 0.0, 1.2, OAK), bx(-2.7, -2.62, 0.4, 0.5, 0.0, 1.2, OAK), words("CATCH OF", (-3.15, 0.545, 1.02), 0.17, INK), words("THE DAY:", (-3.15, 0.545, 0.84), 0.17, INK), words("A SOFA", (-3.15, 0.545, 0.6), 0.2, RED)], col=[(-3.15, 0.5, 0.6, 1.2, 0.16, 1.2)], made="wood", on=ds, spec=["topple", 1.5, 9])
        a.spot("p:drinks_fridge", 2.3, -2.4, 0.0, (-1, 0))
        a.spot("p:aquarium", -2.7, -1.0, 0.0, (1, 0))
        a.spot("p:umbrella_stand", 2.9, -0.5, 0.0, (0, 1))
        a.spot("who:ped_fisher:till|lean", -0.6, -4.1, 0.0, (0, 1))
        a.spot("who:ped_tourist|ped_beach:sip|coffee", 0.6, -1.7, 0.0, (0, -1))
        a.spot("who:ped_grandpa:lean", 3.4, 0.6, 0.0, (0, 1))
    hut("fv_hut_a", T("siding", 1.0, "#D8574A", grime=0.35), WHITE, "BAIT & SWITCH", "WORMS   SANDWICHES   (LABELS EXTRA)", size=0.36, inside=more)


def fv_hut_b():
    """The smallest museum in the world: The One That Got Away. It did."""
    def more(v, a, ds, w):
        rng = random.Random(8)
        # the wall it would have hung on: a brass plate, a board, and the shape of it
        o = [bx(-2.7, 2.7, -5.12, -5.06, 0.72, 2.16, OAK, bevel=0.02)]
        pts = []
        for i in range(29):
            t = i / 28 * 2 * math.pi
            x, z = 1.55 * math.cos(t) + 0.35, 0.46 * math.sin(t) * (1 - 0.25 * math.cos(t)) + 1.46
            pts.append((x, z))
        for i in range(0, 28, 2):
            if abs(pts[i][0] + 1.2) > 0.12:
                o.append(beam((pts[i][0], -5.05, pts[i][1]), (pts[i + 1][0], -5.05, pts[i + 1][1]), 0.035, WHITE))
        for p, q in (((-1.2, 1.5), (-1.62, 1.78)), ((-1.75, 1.86), (-2.2, 2.05)), ((-2.2, 1.98), (-1.95, 1.46)), ((-1.95, 1.42), (-2.2, 0.92)), ((-2.2, 0.86), (-1.7, 1.08)), ((-1.6, 1.12), (-1.2, 1.4))):
            o.append(beam((p[0], -5.05, p[1]), (q[0], -5.05, q[1]), 0.035, WHITE))
        o += [torus(0.09, 0.02, (1.35, -5.05, 1.62), WHITE, rot=(R90, 0, 0)), bx(-0.9, 1.5, -5.06, -5.03, 0.78, 0.98, GOLD), words("ACTUAL SIZE. HONESTLY.", (0.3, -5.028, 0.88), 0.14, INK)]
        a.part("Exhibit", o, col=[(0, -5.08, 1.44, 5.4, 0.12, 1.5)], made="wood", on=[w[1] if len(w) > 1 else w[0]], spec=["fall", 3.0, 60])
        a.part("Plinth", [box((0.7, 0.7, 0.95), (1.9, -2.2, 0.475), CREAM, bevel=0.03), bx(1.6, 2.2, -2.5, -1.9, 0.95, 0.98, OAK), tube([(1.75, -2.2, 0.99), (1.9, -2.05, 1.0), (2.05, -2.25, 1.0), (1.86, -2.3, 1.02), (1.8, -2.12, 1.2)], 0.012, ROPE, n=10), words("THE LINE", (1.9, -1.845, 0.7), 0.13, INK), words("IT BROKE", (1.9, -1.845, 0.55), 0.13, INK)],
               col=[(1.9, -2.2, 0.48, 0.7, 0.7, 0.96)], made="wood", on=ds, spec=["topple", 2.0, 30])
        a.part("Fee", [bx(-3.7, -2.5, 0.5, 0.54, 0.35, 1.2, CREAM, bevel=0.01), bx(-3.62, -3.54, 0.4, 0.5, 0.0, 1.2, OAK), bx(-2.66, -2.58, 0.4, 0.5, 0.0, 1.2, OAK), words("ADMISSION", (-3.1, 0.545, 1.02), 0.17, INK), words("FREE", (-3.1, 0.545, 0.82), 0.2, RED), words("LEAVING: $5", (-3.1, 0.545, 0.55), 0.16, INK)], col=[(-3.1, 0.5, 0.6, 1.2, 0.16, 1.2)], made="wood", on=ds, spec=["topple", 1.5, 9])
        a.spot("p:rope_post", -1.4, -3.6, 0.0, (0, 1))
        a.spot("p:rope_post", 0.0, -3.6, 0.0, (0, 1))
        a.spot("p:rope_post", 1.4, -3.6, 0.0, (0, 1))
        a.spot("p:stool", -2.6, -0.8, 0.0, (1, 0))
        a.spot("sit:ped_granny:sit|phone:0.46", -2.6, -0.8, 0.0, (1, 0))
        a.spot("who:ped_mayor|ped_business:behind", 0.4, -2.7, 0.0, (0, -1))
        a.spot("who:ped_student|ped_tourist:film|cross", -0.7, -2.6, 0.0, (0, -1))
        a.spot("who:ped_kid:point", 1.0, -2.0, 0.0, (0, -1))
    hut("fv_hut_b", T("siding", 1.0, "#EDEFEA", grime=0.3), F("#2F4F75", 0.6), "THE ONE THAT|GOT AWAY", "THE WORLD'S SMALLEST MUSEUM", roof=SHIN2, size=0.34, inside=more)


def fv_hut_c():
    """HOLY SMOKE: whatever's hung up in here comes out brown."""
    def more(v, a, ds, w):
        for k in range(3):
            y = -4.4 + k * 1.1
            o = [beam((-2.9, y, 1.95), (0.6, y, 1.95), 0.05, OAK)]
            for i in range(9):
                x = -2.7 + i * 0.4
                if (i * 7 + k * 3) % 8 == 0:
                    o += [beam((x - 0.12, y, 1.5), (x + 0.12, y, 1.5), 0.03, SMOKED), beam((x, y, 1.92), (x, y, 1.5), 0.01, ROPE), bx(x - 0.15, x + 0.13, y - 0.05, y + 0.05, 1.32, 1.5, SMOKED), bx(x - 0.15, x - 0.02, y - 0.05, y + 0.05, 1.5, 1.72, SMOKED)]       # (a boot)
                else:
                    o += fish((x, y, 1.6), SMOKED, 0.46, (-R90, 0, 0.3 * ((i + k) % 3 - 1)), eye=False)
            a.part("Rack%d" % k, o, col=[(-1.15, y, 1.68, 3.5, 0.2, 0.6)], made="wood", on=w[:1], spec=["fall", 2.0, 25])
        a.part("Oven", [box((1.3, 1.1, 1.1), (2.3, -4.4, 0.55), T("brick", 0.8, "#D8A08A", grime=0.5), bevel=0.02), bx(1.63, 1.66, -4.7, -4.1, 0.2, 0.7, BLACK), bx(1.62, 1.645, -4.62, -4.18, 0.26, 0.6, L("#FF7A2A", 2.6)), cyl(0.2, 4.9, (2.5, -4.6, 3.0), BLACK, verts=12), cyl(0.27, 0.12, (2.5, -4.6, 5.45), BLACK, verts=12)],
               col=[(2.3, -4.4, 0.55, 1.3, 1.1, 1.1), (2.5, -4.6, 3.2, 0.4, 0.4, 4.4)], made="stone", on=ds, spec=["burst", 4.5, 500, [2, 2, 3]])
        a.light(1.4, -4.4, 0.6, "#FF8A3C", 1.0, 4.0)
        a.spot("smoke", 2.5, -4.6, 5.6)
        a.part("Logs", [cyl(0.09, 0.7, (3.75, -3.2 + 0.2 * (i % 5) + 0.1 * (i // 5 % 2), 0.1 + 0.17 * (i // 5)), OAK, rot=(0, R90, 0), verts=8) for i in range(14)], col=[(3.75, -2.75, 0.25, 0.7, 1.1, 0.5)], made="wood", on=ds, spec=["burst", 2.0, 50, [1, 4, 2]])
        a.part("Menu", [bx(2.5, 3.8, 0.5, 0.54, 0.35, 1.35, INK, bevel=0.01), bx(2.56, 2.64, 0.4, 0.5, 0.0, 1.3, OAK), bx(3.66, 3.74, 0.4, 0.5, 0.0, 1.3, OAK), words("SMOKED FISH", (3.15, 0.545, 1.18), 0.15, WHITE), words("SMOKED BOOT", (3.15, 0.545, 0.98), 0.15, WHITE), words("SMOKED DOOR", (3.15, 0.545, 0.78), 0.15, WHITE), words("NO SMOKING", (3.15, 0.545, 0.52), 0.17, SUN)], col=[(3.15, 0.5, 0.68, 1.3, 0.16, 1.36)], made="wood", on=ds, spec=["topple", 1.5, 10])
        a.spot("p:stool", 1.8, -1.0, 0.0, (0, -1))
        a.spot("who:ped_chef:scared|eek", 1.0, -3.4, 0.0, (1, 0))
        a.spot("who:ped_nun|ped_worker:cross", 1.4, 0.7, 0.0, (0, 1))
    hut("fv_hut_c", T("planks", 1.8, "#7A6A5C", grime=0.6), F("#C9A24A", 0.6), "HOLY SMOKE", "SMOKED EVERYTHING", roof=TIN, axis="x", size=0.5, inside=more)


def netting(x0, x1, z0, z1, y, m, sag=0.25, nx=16, nz=8):
    """A net that hangs from its top corners at `y`."""
    o = []

    def p(i, k):
        u, w = i / nx, k / nz
        s = sag * 4 * u * (1 - u) * (1 - w * 0.6)
        return (x0 + (x1 - x0) * u, y + 0.06 * math.sin(u * 9 + w * 4), z1 - (z1 - z0) * w - s * 0.55)
    for i in range(nx + 1):
        o.append(tube([p(i, k) for k in range(0, nz + 1, 2)], 0.007, m, n=3))
    for k in range(nz + 1):
        o.append(tube([p(i, k) for i in range(0, nx + 1, 2)], 0.007 if k else 0.02, m if k else ROPE, n=3))
    return o


def fv_hut_d():
    """NET WORTH: a loft full of nets, and whoever mends them lives in it."""
    def more(v, a, ds, w):
        a.part("Nets", netting(-2.9, 0.4, 0.5, 2.35, -4.95, NET, 0.3) + netting(-2.9, 0.4, 0.7, 2.35, -4.6, NET2, 0.4), made="wood", on=w[:1], ghost=True)
        a.part("Worth", [bx(-3.75, -2.45, 0.5, 0.54, 0.35, 1.25, CREAM, bevel=0.01), bx(-3.68, -3.6, 0.4, 0.5, 0.0, 1.2, OAK), bx(-2.6, -2.52, 0.4, 0.5, 0.0, 1.2, OAK), words("NETS MENDED", (-3.1, 0.545, 1.08), 0.15, INK), words("HOLES: FREE", (-3.1, 0.545, 0.86), 0.16, RED), words("(YOU PAY FOR", (-3.1, 0.545, 0.66), 0.13, INK), words("THE STRING)", (-3.1, 0.545, 0.5), 0.13, INK)], col=[(-3.1, 0.5, 0.6, 1.3, 0.16, 1.25)], made="wood", on=ds, spec=["topple", 1.5, 9])
        # floats on the wall outside
        o = []
        for i in range(9):
            x = 1.2 + (i % 5) * 0.42 + (0.2 if i > 4 else 0)
            z = 2.0 if i < 5 else 0.55
            o += [ball(0.15, (x, 0.06, z - 0.3), [RED, SUN, TEAL, WHITE, PINK, SUN, RED, BLUE, WHITE][i], sz=1.35, seg=12, rings=8), beam((x, 0.02, z), (x, 0.05, z - 0.12), 0.015, ROPE)]
        a.part("Floats", o, made="wood", on=[w[0]], ghost=True)
        a.spot("p:bed_single", 2.6, -4.2, 0.0, (0, 1))
        a.spot("p:stove", 2.8, -1.9, 0.0, (-1, 0))
        a.spot("p:rocking_chair", -1.6, -2.6, 0.0, (0, 1))
        a.spot("p:knitting_basket", -0.7, -2.4, 0.0, (0, 1))
        a.spot("p:lamp", -2.8, -0.7, 0.0, (1, 0))
        a.spot("p:cat_bed", 1.6, -0.7, 0.0, (0, 1))
        a.spot("sit:ped_granny:sit:0.42", -1.6, -2.6, 0.0, (0, 1))
        a.spot("who:ped_fisher|ped_worker:work|clasp", 2.6, 0.7, 0.0, (0, 1))
    hut("fv_hut_d", T("siding", 1.0, "#E8B64A", grime=0.35), WHITE, "NET WORTH", "$0 AND PROUD OF IT", roof=SHIN, size=0.44, inside=more)


def fv_hut_e():
    """The weather station. It's a stone on a string, and it's never been wrong."""
    def more(v, a, ds, w):
        x, y = -3.1, 0.75
        a.part("Stone", [cyl(0.05, 2.3, (x - 0.75, y, 1.15), OAK, verts=8), cyl(0.05, 2.3, (x + 0.75, y, 1.15), OAK, verts=8), beam((x - 0.85, y, 2.25), (x + 0.85, y, 2.25), 0.09, OAK), rope((x, y, 2.2), (x, y, 1.05), 0.0, 0.014), sphere(0.17, (x, y, 0.95), T("basalt", 0.5, "#C9C6C0"), scale=(1.1, 0.9, 0.85), segs=12, rings=8)],
               col=[(x - 0.75, y, 1.15, 0.12, 0.12, 2.3), (x + 0.75, y, 1.15, 0.12, 0.12, 2.3), (x, y, 2.25, 1.7, 0.1, 0.1)], made="wood", on=ds, spec=["topple", 2.0, 25])
        t = [("WEATHER STATION", 0.17, RED), ("STONE WET: RAIN", 0.12, INK), ("STONE SWINGS: WIND", 0.12, INK), ("CAN'T SEE STONE: FOG", 0.12, INK), ("STONE WHITE: SNOW", 0.12, INK), ("STONE GONE: HURRICANE", 0.12, INK), ("STONE BITTEN: SHARK", 0.12, INK)]
        z = 1.86
        o = [bx(1.35, 3.25, 0.62, 0.67, 0.6, 2.05, CREAM, bevel=0.01), bx(1.42, 1.5, 0.54, 0.62, 0.0, 2.0, OAK), bx(3.1, 3.18, 0.54, 0.62, 0.0, 2.0, OAK)]
        for s, size, m in t:
            o.append(words(s, (2.3, 0.675, z), size, m))
            z -= size + 0.06
        a.part("Table", o, col=[(2.3, 0.63, 1.1, 1.9, 0.14, 1.9)], made="wood", on=ds, spec=["topple", 2.0, 20])
        # what's needed for it indoors: a barometer that's been told off, a chart of the sea (blue)
        a.part("Desk", [bx(-2.9, -0.9, -5.0, -4.2, 0.78, 0.84, OAK, bevel=0.01)] + [bx(px, px + 0.08, py, py + 0.08, 0.0, 0.78, OAK) for px in (-2.85, -1.03) for py in (-4.95, -4.33)] + [box((0.7, 0.5, 0.012), (-1.9, -4.55, 0.85), F("#7FB9D6", 0.8), bevel=0.0), box((0.34, 0.2, 0.28), (-2.6, -4.75, 0.98), DARK, bevel=0.02), cyl(0.09, 0.02, (-2.6, -4.64, 0.98), GOLD, rot=(R90, 0, 0), verts=12)],
               col=[(-1.9, -4.6, 0.42, 2.0, 0.8, 0.84)], made="wood", on=ds, spec=["burst", 2.5, 35, [3, 1, 2]])
        a.part("Glass", [cyl(0.03, 1.1, (2.0, -4.3, 0.55), OAK, verts=6), beam((2.0, -4.0, 1.12), (2.0, -4.85, 1.3), 0.1, GOLD), beam((2.0, -3.8, 1.08), (2.0, -4.05, 1.13), 0.07, DARK)], col=[(2.0, -4.3, 0.65, 0.3, 0.9, 1.3)], made="metal", on=ds, spec=["topple", 1.8, 12])
        a.part("Vane", [cyl(0.03, 1.4, (0, -2.7, 5.2), BLACK, verts=6), beam((-0.5, -2.7, 5.6), (0.5, -2.7, 5.6), 0.03, BLACK), beam((0, -3.2, 5.6), (0, -2.2, 5.6), 0.03, BLACK)] + fish((0, -2.7, 5.95), GOLD, 0.9, (0, 0, 0.7)), made="metal", on=["Roof0"], spec=["fall", 2.0, 8], col=[(0, -2.7, 5.5, 0.6, 0.6, 1.2)])
        a.spot("p:office_chair", -1.9, -3.7, 0.0, (0, -1))
        a.spot("p:bookshelf", 2.9, -1.2, 0.0, (-1, 0))
        a.spot("p:umbrella_stand", -2.8, -0.5, 0.0, (0, 1))
        a.spot("p:globe", 0.9, -4.9, 0.0, (0, 1))
        a.spot("sit:ped_pilot|ped_office:desk:0.5", -1.9, -3.7, 0.0, (0, -1))
        a.spot("who:ped_teacher|ped_doctor:point", -2.2, 1.2, 0.0, (-0.8, -0.4))
    hut("fv_hut_e", T("siding", 1.0, "#5FA3B8", grime=0.35), WHITE, "HARBOUR|MASTER", "BACK IN 5 MINUTES (SINCE MAY)", roof=SHIN2, size=0.36, inside=more)


# ------------------------------------------------------------------ who buys it, and where it's caught

def fv_buyer():
    """Scales, a dial, and somebody who gives money for what the sea didn't want. The plate: 3.7 m square round (0, -2.6)."""
    v = Villa("fv_buyer", T("siding", 1.0, "#6FA98C", grime=0.35), WHITE, inner=INNER, thick=0.14)
    a = v.a
    ds = v.slab("Deck", (-4.3, 4.3, -7.6, 1.7), -0.16, 0.0, BOARDS, made="wood", mass=110.0, split=4.4)
    ps = [(x, y) for x in (-4.0, 0.0, 4.0) for y in (-7.3, -3.0, 1.3)]
    a.part("Piles", [pile(x, y, -0.16, 0.15) for x, y in ps] + [beam((-4.25, y, -0.28), (4.25, y, -0.28), 0.22, TAR) for y in (-7.3, -3.0, 1.3)], col=[(x, y, -DEEP / 2 - 0.2, 0.3, 0.3, DEEP - 0.4) for x, y in ps], fixed=True)
    a.part("Plate", [bx(-1.85, 1.85, -3.35, 0.35, 0.0, 0.05, STEEL), bx(-1.78, 1.78, -3.28, 0.28, 0.05, 0.075, T("metal", 1.2, "#C6CED2", 0.4))] + [bx(x - 0.03, x + 0.03, -3.25, 0.25, 0.075, 0.082, YEL) for x in (-1.72, 1.72)] + [bx(-1.72, 1.72, y - 0.03, y + 0.03, 0.075, 0.082, YEL) for y in (-3.2, 0.2)], col=[(0, -1.5, 0.04, 3.7, 3.7, 0.075)], fixed=True)
    a.spot("plate", 0.0, -1.5, 0.08)
    # the stall behind it
    r = (-3.4, 3.4, -7.0, -4.3)
    w = v.walls("W", r, 0.0, 2.6, [("f", -3.1, 1.7, 0.95, 2.35, "o"), ("f", 2.0, 3.0, 0.0, 2.1, "d")], made="wood", mass=50.0, on=ds)
    gabled(v, "Roof", r, 2.6, 1.3, 0.5, SHIN, w, T("siding", 1.0, "#6FA98C", grime=0.35), axis="x", trim=WHITE)
    a.part("Sill", [bx(-3.2, 1.8, -4.36, -3.9, 0.9, 0.97, OAK, bevel=0.01)], col=[(-0.7, -4.12, 0.93, 5.0, 0.46, 0.08)], made="wood", on=[w[0]], spec=["fall", 2.5, 25])
    a.part("Name", [bx(-3.3, 3.3, -3.86, -3.78, 2.42, 3.34, F("#24405C", 0.6), bevel=0.02), letters("SCALES OF THE SEA", (0, -3.77, 2.98), 0.5, WHITE, extrude=0.012), words("WE BUY WHAT IT DIDN'T WANT EITHER", (0, -3.774, 2.62), 0.21, SUN)] + [beam((s * 2.8, -4.3, 2.5), (s * 2.8, -3.84, 2.9), 0.07, WHITE) for s in (-1, 1)], col=[(0, -3.82, 2.88, 6.6, 0.12, 0.95)], made="wood", on=[w[0]], spec=["fall", 2.5, 40])
    # the dial hangs from a gallows
    a.part("Dial", [cyl(0.09, 3.0, (2.75, -3.3, 1.5), TAR, verts=8), beam((2.75, -3.3, 2.9), (2.75, -2.5, 2.9), 0.1, TAR), cyl(0.62, 0.16, (2.75, -2.45, 2.0), CREAM, rot=(R90, 0, 0), verts=30), torus(0.62, 0.05, (2.75, -2.38, 2.0), RED, rot=(R90, 0, 0)), beam((2.75, -2.45, 2.85), (2.75, -2.45, 2.6), 0.05, BLACK)]
           + [words(s, (2.75 + 0.44 * math.sin(rad(d)), -2.366, 2.0 + 0.44 * math.cos(rad(d)) - 0.03), 0.12, INK) for s, d in (("0", -130), ("$10", -78), ("$50", -26), ("$100", 26), ("$500", 78), ("!!!", 130))], col=[(2.75, -3.3, 1.5, 0.2, 0.2, 3.0), (2.75, -2.45, 2.0, 1.2, 0.2, 1.2)], made="metal", on=ds, spec=["topple", 3.0, 90])
    a.spot("dial", 2.75, -2.35, 2.0, (0, 1))
    a.light(0, -3.4, 2.5, "#FFE0B0", 1.1, 7.0, night=True)
    a.spot("buyer", -0.6, -4.8, 0.0, (0, 1))
    a.part("Ice", [box((1.1, 0.7, 0.5), (-2.6, -3.4, 0.25), F("#2E6FA8", 0.6), bevel=0.03), box((0.98, 0.58, 0.06), (-2.6, -3.4, 0.5), ICE, bevel=0.02)] + sum([fish((-2.95 + 0.17 * i, -3.4 + 0.05 * (i % 2), 0.56), SILVER, 0.46, (0.15, 0.6, 0.2 * (i % 3) - 0.2)) for i in range(5)], []), col=[(-2.6, -3.4, 0.3, 1.1, 0.7, 0.6)], made="wood", on=ds, spec=["shove", 2.0, 40])
    v.rail([(-4.2, -7.5), (4.2, -7.5)], 0.0, TAR, ds, h=0.9, step=1.4)
    v.rail([(-4.2, -7.4), (-4.2, 1.0)], 0.0, TAR, ds, h=0.9, step=1.4)
    v.rail([(4.2, -7.4), (4.2, 1.0)], 0.0, TAR, ds, h=0.9, step=1.4)
    a.save()


def holder(o, x, y, d):
    """What a rod leans in, on the rail."""
    o += [cyl(0.05, 0.34, (x + d[0] * 0.06, y + d[1] * 0.06, 0.95), RED, r2=0.065, rot=(-d[1] * 0.6, d[0] * 0.6, 0), verts=10)]


def fv_end():
    """The end of the pier: fourteen metres by nine, rods all round. What one catches: see fishing.gd."""
    v = Villa("fv_end", TAR, WHITE, thick=0.14)
    a = v.a
    ds = []
    for i, (x0, x1) in enumerate(((-7.0, -2.4), (-2.4, 2.4), (2.4, 7.0))):
        for j, (y0, y1) in enumerate(((0.0, 4.5), (4.5, 9.0))):
            n = "Deck%d%d" % (i, j)
            a.part(n, planks(x0, x1, y0, y1, "y", seed=11 + i * 2 + j) + [bx(x0, x1, y - 0.1, y + 0.1, -0.3, -0.06, TAR) for y in (y0 + 0.6, y1 - 0.6)] + [pile(x, y, -0.3) for x in ((x0 + 0.4, x1 - 0.4) if i != 1 else ()) for y in (y0 + 0.6, y1 - 0.6)], col=[((x0 + x1) / 2, (y0 + y1) / 2, -0.15, x1 - x0, y1 - y0, 0.3)], made="wood", spec=["burst", 6.0, 1300, [3, 3, 1]])
            ds.append(n)
    rods = [(-4.6, 8.86, 0, 1), (-1.55, 8.86, 0, 1), (1.55, 8.86, 0, 1), (4.6, 8.86, 0, 1), (-6.86, 4.8, -1, 0), (6.86, 4.8, 1, 0)]
    for n, p, q in (("Rail0", (-6.9, 8.9), (0.0, 8.9)), ("Rail1", (0.0, 8.9), (6.9, 8.9)), ("Rail2", (-6.9, 0.3), (-6.9, 8.9)), ("Rail3", (6.9, 0.3), (6.9, 8.9)), ("Rail4", (-6.9, 0.1), (-2.0, 0.1)), ("Rail5", (2.0, 0.1), (6.9, 0.1))):
        long = math.hypot(q[0] - p[0], q[1] - p[1])
        k = max(2, int(round(long / 1.7)))
        o = [beam((p[0], p[1], 0.9), (q[0], q[1], 0.9), 0.11, BOARDS2), beam((p[0], p[1], 0.45), (q[0], q[1], 0.45), 0.07, TAR)]
        o += [cyl(0.07, 1.05, (p[0] + (q[0] - p[0]) * i / k, p[1] + (q[1] - p[1]) * i / k, 0.5), TAR, verts=8) for i in range(k + 1)]
        for x, y, dx, dy in rods:
            if abs((x - p[0]) * (q[1] - p[1]) - (y - p[1]) * (q[0] - p[0])) / long < 0.1 and min(p[0], q[0]) - 0.1 < x < max(p[0], q[0]) + 0.1 and min(p[1], q[1]) - 0.1 < y < max(p[1], q[1]) + 0.1:
                holder(o, x, y, (dx, dy))
        a.part(n, o, col=[((p[0] + q[0]) / 2, (p[1] + q[1]) / 2, 0.5, abs(p[0] - q[0]) + 0.1, abs(p[1] - q[1]) + 0.1, 1.0)], made="wood", on=ds, spec=["burst", 3.0, 50, [4, 1, 2] if p[1] == q[1] else [1, 4, 2]])
    for x, y, dx, dy in rods:
        a.spot("rod", x - dx * 0.7, y - dy * 0.7, 0.0, (dx, dy))
    # benches back to back, a table where fish are cleaned and sandwiches eaten
    for s in (-1, 1):
        a.part("Bench%d" % (s > 0), [bx(-1.3, 1.3, 4.3 + s * 0.28 - 0.2, 4.3 + s * 0.28 + 0.2, 0.4, 0.46, OAK, bevel=0.01), bx(-1.3, 1.3, 4.3 + s * 0.05 - 0.03, 4.3 + s * 0.05 + 0.03, 0.5, 0.95, OAK, bevel=0.01)] + [bx(x - 0.05, x + 0.05, 4.3 + s * 0.28 - 0.18, 4.3 + s * 0.28 + 0.18, 0.0, 0.4, TAR) for x in (-1.1, 1.1)], col=[(0, 4.3 + s * 0.28, 0.23, 2.6, 0.42, 0.46), (0, 4.3 + s * 0.05, 0.7, 2.6, 0.08, 0.5)], made="wood", on=ds, spec=["shove", 2.2, 40])
    a.part("Table", [bx(-6.3, -4.5, 0.6, 1.4, 0.82, 0.9, STEEL, bevel=0.01)] + [cyl(0.04, 0.82, (x, y, 0.41), STEEL, verts=6) for x in (-6.2, -4.6) for y in (0.7, 1.3)] + fish((-5.6, 1.0, 0.98), SILVER, 0.7, (0, 0.1, R90)) + [bx(-5.0, -4.7, 0.8, 1.2, 0.9, 0.93, OAK), bx(-4.96, -4.74, 0.9, 1.12, 0.93, 0.96, CREAM), bx(-4.96, -4.74, 0.9, 1.12, 0.99, 1.02, CREAM), bx(-4.94, -4.76, 0.92, 1.1, 0.96, 0.99, F("#6B9A3E", 0.8))], col=[(-5.4, 1.0, 0.45, 1.8, 0.8, 0.9)], made="metal", on=ds, spec=["shove", 2.5, 45])
    # the record
    a.part("Record", [bx(3.4, 6.2, 0.5, 0.58, 0.9, 2.55, F("#24405C", 0.6), bevel=0.02), bx(3.5, 6.1, 0.58, 0.6, 1.0, 1.95, F("#16202B", 0.7)), cyl(0.07, 2.6, (3.5, 0.44, 1.3), TAR, verts=8), cyl(0.07, 2.6, (6.1, 0.44, 1.3), TAR, verts=8), letters("BIGGEST CATCH", (4.8, 0.585, 2.32), 0.3, SUN, extrude=0.008), words("ANYTHING THAT BITES COUNTS", (4.8, 0.586, 2.06), 0.14, WHITE)], col=[(4.8, 0.52, 1.4, 2.8, 0.2, 2.5)], made="wood", on=ds, spec=["topple", 2.5, 60])
    a.spot("record", 4.8, 0.62, 1.48, (0, 1))
    a.part("Rules", [bx(-3.0, -0.0 - 2.05, 8.78, 8.82, 1.05, 1.75, CREAM, bevel=0.01), bx(-2.9, -2.84, 8.82, 8.88, 0.9, 1.7, OAK), bx(-2.2, -2.14, 8.82, 8.88, 0.9, 1.7, OAK), words("NO DIVING", (-2.52, 8.775, 1.6), 0.13, RED, face=(0, -1)), words("NO SWIMMING", (-2.52, 8.775, 1.43), 0.13, RED, face=(0, -1)), words("NO THROWING BACK", (-2.52, 8.775, 1.27), 0.1, INK, face=(0, -1)), words("PIANOS", (-2.52, 8.775, 1.13), 0.12, INK, face=(0, -1))], made="wood", on=["Rail0"], ghost=True)
    a.part("Buckets", [cyl(0.17, 0.3, (x, y, 0.15), m, r2=0.21, verts=14) for x, y, m in ((-3.7, 8.2, BLUE), (0.0, 8.1, RED), (3.4, 8.3, TEAL), (5.9, 5.6, SUN))] + sum([fish((x, y, 0.36), SILVER, 0.36, (R90 * 0.8, 0, q)) for x, y, q in ((-3.7, 8.2, 0.4), (3.4, 8.3, 2.0))], []), col=[(x, y, 0.17, 0.4, 0.4, 0.34) for x, y in ((-3.7, 8.2), (0.0, 8.1), (3.4, 8.3), (5.9, 5.6))], made="metal", on=ds, spec=["shove", 1.5, 6])
    lamp_post(a, "Lamp0", -6.75, 8.75, ds, to=(0.7, -0.7))
    lamp_post(a, "Lamp1", 6.75, 8.75, ds, to=(-0.7, -0.7))
    # who's here already
    a.spot("sit:ped_grandpa:sit:0.46", -0.7, 4.62, 0.0, (0, 1))
    a.spot("sit:ped_kid:sit:0.46", 0.6, 4.62, 0.0, (0, 1))
    a.spot("sit:ped_woolly:slouch:0.46", 0.1, 3.98, 0.0, (0, -1))
    a.spot("who:ped_lady:phone", 5.4, 2.6, 0.0, (0, -1))
    a.spot("who:ped_fisher:work", -5.4, 1.75, 0.0, (0, -1))
    a.save()


def fv_rod():
    """The rod, its handle at the origin, its tip at (0, 2.6, 0)."""
    a = Arch("fv_rod")
    a.part("Rod", [cyl(0.026, 0.42, (0, 0.06, 0), F("#C9A06A", 0.8), rot=(R90, 0, 0), verts=8), cyl(0.032, 0.05, (0, -0.16, 0), INK, rot=(R90, 0, 0), verts=8), cyl(0.017, 1.1, (0, 0.8, 0), RED, r2=0.011, rot=(-R90, 0, 0), verts=7), cyl(0.011, 1.26, (0, 1.97, 0), SUN, r2=0.005, rot=(-R90, 0, 0), verts=6)]
           + [torus(0.022, 0.004, (0, y, -0.026), CHROME, rot=(R90, 0, 0)) for y in (0.7, 1.3, 1.9, 2.55)]
           + [cyl(0.055, 0.09, (0, 0.2, -0.075), BLACK, rot=(0, R90, 0), verts=14), cyl(0.045, 0.1, (0, 0.2, -0.075), ROPE, rot=(0, R90, 0), verts=12), beam((0.05, 0.2, -0.075), (0.1, 0.26, -0.075), 0.016, CHROME), ball(0.02, (0.12, 0.27, -0.075), INK, seg=8, rings=5)], made="wood", spec=["shove", 1.0, 1.5])
    a.save()


def fv_float():
    a = Arch("fv_float")
    a.part("Float", [spin([(0.0, -0.15), (0.09, -0.12), (0.145, -0.04), (0.15, 0.0)], WHITE, axis="z", steps=16, smooth=50), spin([(0.15, 0.0), (0.145, 0.04), (0.09, 0.12), (0.03, 0.15), (0.0, 0.15)], RED, axis="z", steps=16, smooth=50), cyl(0.016, 0.3, (0, 0, 0.28), RED, verts=6), ball(0.035, (0, 0, 0.44), SUN, seg=8, rings=5)], made="wood", spec=["shove", 1.0, 0.3])
    a.save()


# ------------------------------------------------------------------ boats, and what lies about

def trawler(name, title, home, m, stripe, L=11.5, B=3.9, aft=False, extra=None):
    v = Villa(name, m)
    a = v.a
    h, half, top = hull(L, B, -1.1, 0.95, m, F("#7E2B26", 0.7), stripe, BOARDS, fine=0.42, blunt=2.2, sheer=0.55, rake=1.0, stern=0.8, full=0.7, n=14, bul=0.5)
    y0 = -L / 2
    h += [torus(0.27, 0.1, (s * (half(t) + 0.08), y0 + L * t, 0.75), RUB, rot=(0, R90, 0)) for s in (-1, 1) for t in (0.2, 0.42)]
    a.part("Hull", h, col=hullbox(L, -1.1, half, top) + [(s * (half(0.35) - 0.06), y0 + L * 0.33, 1.2, 0.12, L * 0.62, 0.5) for s in (-1, 1)], made="wood", spec=["burst", 6.0, 5200, [2, 4, 2]])
    # the wheelhouse: at the back or in front, a window all round
    c = y0 + L * (0.20 if aft else 0.62)
    d, wd, z0 = L * 0.10, B * 0.29, 1.0
    zt = z0 + 2.15
    cab = PALE if m is not PALE else F("#D8574A", 0.5)
    o = [bx(-wd, wd, c - d, c + d, z0, z0 + 1.0, cab, bevel=0.02), bx(-wd - 0.16, wd + 0.16, c - d - 0.2, c + d + 0.3, zt, zt + 0.1, stripe, bevel=0.02)]
    o += [bx(sx * wd - 0.05 - 0.02 * sx, sx * wd + 0.05 - 0.02 * sx, y - 0.05, y + 0.05, z0 + 1.0, zt, cab) for sx in (-1, 1) for y in (c - d + 0.05, c + d - 0.05)] + [bx(-0.04, 0.04, c + d - 0.09, c + d - 0.01, z0 + 1.0, zt, cab)]
    o += [quad((-wd + 0.03, c + d - 0.05, z0 + 1.0), (wd - 0.03, c + d - 0.05, z0 + 1.0), (wd - 0.03, c + d - 0.05, zt), (-wd + 0.03, c + d - 0.05, zt), W("dark"))] + [quad((sx * (wd - 0.02), c - d + 0.05, z0 + 1.0), (sx * (wd - 0.02), c + d - 0.05, z0 + 1.0), (sx * (wd - 0.02), c + d - 0.05, zt), (sx * (wd - 0.02), c - d + 0.05, zt), W("dark")) for sx in (-1, 1)]
    o += [quad((-wd + 0.03, c - d + 0.05, z0 + 1.0), (wd - 0.03, c - d + 0.05, z0 + 1.0), (wd - 0.03, c - d + 0.05, zt), (-wd + 0.03, c - d + 0.05, zt), W("dark"))]
    o += [cyl(0.1, 0.7, (wd * 0.5, c - d * 0.4, zt + 0.4), BLACK, verts=10), cyl(0.03, 0.9, (-wd * 0.6, c, zt + 0.5), CHROME, verts=6), bx(-wd * 0.6 - 0.45, -wd * 0.6 + 0.45, c - 0.05, c + 0.05, zt + 0.9, zt + 1.0, WHITE), torus(0.26, 0.07, (wd + 0.06, c, z0 + 0.6), RED, rot=(0, R90, 0))]
    a.part("House", o, col=[(0, c, z0 + 1.1, 2 * wd, 2 * d, 2.3)], made="wood", on=["Hull"], spec=["burst", 4.0, 420, [2, 2, 2]])
    # the gear: a gantry over the stern, a drum with the net on it, a boom
    g = y0 + L * (0.42 if aft else 0.12)
    gw = half(0.42 if aft else 0.12) - 0.15
    o = [cyl(0.07, 3.0, (s * gw, g, 2.3), stripe, verts=8) for s in (-1, 1)] + [beam((-gw, g, 3.75), (gw, g, 3.75), 0.13, stripe), cyl(0.34, gw * 1.5, (0, g + 0.7, 1.55), NET, rot=(0, R90, 0), verts=16), cyl(0.44, 0.06, (gw * 0.78, g + 0.7, 1.55), stripe, rot=(0, R90, 0), verts=16), cyl(0.44, 0.06, (-gw * 0.78, g + 0.7, 1.55), stripe, rot=(0, R90, 0), verts=16)]
    o += [rope((0, g, 3.7), (0.2, g + 0.7, 1.9), 0.1, 0.014)] + [ball(0.11, (-0.6 + 0.3 * i, g + 0.7 + 0.32 * math.sin(i), 1.92), [RED, SUN][i % 2], seg=8, rings=6) for i in range(5)]
    a.part("Gantry", o, col=[(s * gw, g, 2.3, 0.16, 0.16, 3.0) for s in (-1, 1)] + [(0, g, 3.75, 2 * gw, 0.16, 0.16), (0, g + 0.7, 1.55, gw * 1.6, 0.8, 0.8)], made="metal", on=["Hull"], spec=["topple", 4.0, 260])
    my = c + d + 0.35 if not aft else y0 + L * 0.72
    a.part("Mast", [cyl(0.07, 4.2, (0, my, 3.1), OAK, r2=0.05, verts=8), beam((0, my, 2.2), (0, my - 2.6 if not aft else my - 2.2, 3.9), 0.08, OAK), tube([(0, my, 5.1), (0, y0 + L - 0.15, top(1.0) + 0.4)], 0.01, DARK, n=4), tube([(0, my, 5.1), (0, y0 + 0.2, 3.7 if not aft else 2.0)], 0.01, DARK, n=4), ball(0.09, (0, my, 5.22), LAMP, seg=8, rings=6)]
           + [prism([(0.02, 4.55), (0.62, 4.68), (0.02, 4.82)], "y", my - 0.01, my + 0.01, RED, "Flag")], col=[(0, my, 3.1, 0.16, 0.16, 4.2)], made="wood", on=["Hull"], spec=["topple", 3.0, 70])
    a.light(0, my, 5.0, "#FFE0B0", 0.8, 7.0, night=True)
    a.part("Name", [letters(title, (0, y0 - 0.03, 1.12), 0.36 if len(title) < 13 else 0.29, WHITE if m is not PALE else INK, face=(0, -1), extrude=0.012), words(home, (0, y0 - 0.03, 0.78), 0.16, WHITE if m is not PALE else INK, face=(0, -1))], made="metal", on=["Hull"], ghost=True)
    # pots and boxes on deck
    y = y0 + L * (0.60 if aft else 0.32)
    o = []
    for i in range(3):
        o += pot((-0.8 + 0.8 * (i % 2), y + 0.5 * (i // 2), 1.0 + 0.0), 0.0, [ROPE, NET, NET2][i])
    a.part("Pots", o + [box((0.9, 0.55, 0.34), (0.75, y + 0.6, 1.18), BLUE, bevel=0.03), box((0.8, 0.46, 0.05), (0.75, y + 0.6, 1.36), ICE, bevel=0.01)] + fish((0.6, y + 0.6, 1.42), SILVER, 0.5, (0, 0.7, 0.3)) + fish((0.95, y + 0.62, 1.42), SILVER, 0.5, (0, 0.8, -0.2)), col=[(0, y + 0.3, 1.2, 2.4, 1.1, 0.5)], made="wood", on=["Hull"], spec=["shove", 2.5, 60])
    if extra:
        extra(a, y0, half, top)
    a.save()


def pot(at, deg=0.0, m=NET):
    """One lobster pot: 0.72 x 0.5 x 0.42, rounded on top."""
    o = [bx(-0.36, 0.36, -0.25, 0.25, 0.0, 0.035, OAK)]
    for x in (-0.34, 0.0, 0.34):
        o.append(tube([(x, -0.24, 0.02), (x, -0.24, 0.2), (x, -0.16, 0.36), (x, 0.0, 0.42), (x, 0.16, 0.36), (x, 0.24, 0.2), (x, 0.24, 0.02)], 0.016, OAK, n=5))
    for y, z in ((-0.24, 0.16), (-0.18, 0.34), (0.0, 0.42), (0.18, 0.34), (0.24, 0.16)):
        o.append(beam((-0.36, y, z), (0.36, y, z), 0.022, OAK))
    q = []
    for y, z, y1, z1 in ((-0.23, 0.04, -0.23, 0.2), (-0.23, 0.2, -0.15, 0.35), (-0.15, 0.35, 0.0, 0.41), (0.0, 0.41, 0.15, 0.35), (0.15, 0.35, 0.23, 0.2), (0.23, 0.2, 0.23, 0.04)):
        for i in range(8):
            x = -0.32 + i * 0.0915
            q.append(beam((x, y, z), (x, y1, z1), 0.009, m))
        q.append(beam((-0.34, (y + y1) / 2, (z + z1) / 2), (0.34, (y + y1) / 2, (z + z1) / 2), 0.009, m))
    q += [torus(0.1, 0.012, (s * 0.35, 0, 0.2), m, rot=(0, R90, 0)) for s in (-1, 1)]
    return moved(o + q, Matrix.Translation(at) @ Matrix.Rotation(rad(deg), 4, "Z"))


def fv_boat_a():
    trawler("fv_boat_a", "FOR COD'S SAKE", "CLAMSHELL COVE", F("#2C6E8F", 0.45), WHITE)


def fv_boat_b():
    trawler("fv_boat_b", "SOLE MATE", "DIVORCED, STILL AFLOAT", F("#C8433A", 0.45), F("#F4F1E6", 0.5), L=9.4, B=3.4, aft=True)


def fv_boat_c():
    trawler("fv_boat_c", "SHELLFISH REASONS", "CLAMSHELL COVE", PALE, F("#2E7D5B", 0.5), L=10.4, B=3.6)


def small(name, title, m, stripe, seat=OAK, cabin=False):
    """An open boat of five and a half metres, with an engine on it that starts on Thursdays."""
    a = Arch(name)
    L, B = 5.6, 2.1
    h, half, top = hull(L, B, -0.45, 0.42, m, F("#7E2B26", 0.7), stripe, BOARDS2, fine=0.36, blunt=2.0, sheer=0.3, rake=0.7, stern=0.8, full=0.7, n=12, bul=0.28)
    y0 = -L / 2
    h += [bx(-half(t) + 0.08, half(t) - 0.08, y0 + L * t - 0.14, y0 + L * t + 0.14, 0.62, 0.68, seat) for t in (0.24, 0.48, 0.7)]
    h += [box((0.34, 0.26, 0.5), (0, y0 - 0.1, 0.86), DARK, bevel=0.06), beam((0, y0 - 0.12, 0.7), (0, y0 - 0.2, -0.5), 0.1, STEEL), beam((0, y0, 1.0), (0.1, y0 + 0.55, 1.05), 0.04, BLACK)]
    a.part("Hull", h, col=hullbox(L, -0.45, half, top, 5) + [(0, y0 - 0.1, 0.8, 0.34, 0.3, 0.6)], made="wood", spec=["burst", 5.0, 900, [2, 3, 1]])
    a.part("Bits", [beam((-0.55, y0 + 1.0, 0.72), (-0.35, y0 + 3.9, 0.75), 0.05, OAK), beam((0.55, y0 + 0.9, 0.72), (0.42, y0 + 3.8, 0.76), 0.05, OAK), cyl(0.15, 0.26, (0.3, y0 + 2.0, 0.55), BLUE, r2=0.18, verts=12), torus(0.2, 0.04, (0, y0 + 4.5, 0.62), ROPE), torus(0.17, 0.04, (0.02, y0 + 4.5, 0.69), ROPE)], made="wood", on=["Hull"], ghost=True)
    if title:
        a.part("Name", [words(title, (s * (half(0.35) + 0.03), y0 + L * 0.36, 0.42), 0.2, WHITE if m is not PALE else INK, face=(s, 0)) for s in (-1, 1)], made="metal", on=["Hull"], ghost=True)
    if cabin:
        a.part("Cuddy", [bx(-0.6, 0.6, y0 + 3.3, y0 + 4.5, 0.6, 1.5, PALE, bevel=0.04), bx(-0.68, 0.68, y0 + 3.15, y0 + 4.6, 1.5, 1.57, stripe, bevel=0.02), quad((-0.5, y0 + 4.51, 1.05), (0.5, y0 + 4.51, 1.05), (0.5, y0 + 4.51, 1.42), (-0.5, y0 + 4.51, 1.42), W("dark"))], col=[(0, y0 + 3.9, 1.05, 1.3, 1.3, 1.0)], made="wood", on=["Hull"], spec=["burst", 3.0, 80, [2, 2, 1]])
    a.save()


def fv_skiff_a():
    small("fv_skiff_a", "OH BUOY", F("#D8574A", 0.45), WHITE)


def fv_skiff_b():
    small("fv_skiff_b", "KNOT NOW", F("#2A7F93", 0.45), SUN, cabin=True)


def fv_skiff_c():
    small("fv_skiff_c", "PIER PRESSURE", PALE, F("#24405C", 0.5))


def fv_pots():
    """Lobster pots, stacked by somebody with patience."""
    a = Arch("fv_pots")
    o = []
    k = 0
    for z, xs in ((0.0, (-0.8, 0.0, 0.8)), (0.43, (-0.42, 0.4)), (0.86, (0.02,))):
        for x in xs:
            o += pot((x, 0.02 * (k % 3), z), [2, -3, 1, 4, -2, 6][k % 6], [NET, NET2, ROPE, NET, ROPE, NET2][k % 6])
            k += 1
    a.part("Pots", o + [ball(0.13, (-1.05, 0.38, 0.13), RED, seg=10, rings=7), ball(0.13, (-0.75, 0.42, 0.13), SUN, seg=10, rings=7), torus(0.18, 0.04, (0.5, 0.42, 0.04), ROPE), torus(0.15, 0.04, (0.52, 0.42, 0.1), ROPE)], col=[(0, 0, 0.21, 2.4, 0.52, 0.42), (0, 0, 0.75, 1.4, 0.5, 0.9)], made="wood", spec=["burst", 2.2, 60, [3, 1, 3]])
    a.save()


def fv_nets():
    """A net hung up to dry between three posts, four metres long."""
    a = Arch("fv_nets")
    for i, x in enumerate((-2.0, 0.0, 2.0)):
        a.part("Post%d" % i, [cyl(0.06, 2.1, (x, 0, 1.05), OAK, verts=8)], col=[(x, 0, 1.05, 0.12, 0.12, 2.1)], made="wood", spec=["topple", 2.0, 14])
    a.part("Net", [beam((-2.0, 0, 2.05), (2.0, 0, 2.05), 0.05, OAK)] + netting(-1.95, -0.05, 0.35, 2.0, 0.03, NET, 0.35, 12, 8) + netting(0.05, 1.95, 0.5, 2.0, -0.03, NET2, 0.3, 12, 8) + [ball(0.09, (-1.8 + 0.4 * i, 0.05, 1.95 - 0.12 * math.sin(math.pi * ((i * 0.4 + 0.2) % 2) / 2)), [RED, WHITE, SUN][i % 3], seg=8, rings=6) for i in range(10)], col=[(0, 0, 1.9, 4.0, 0.12, 0.3)], made="wood", on=["Post0", "Post1", "Post2"], spec=["fall", 2.0, 20])
    a.save()


def fv_catch():
    """Boxes of fish on ice; the topmost one's looking at you."""
    a = Arch("fv_catch")
    rng = random.Random(4)
    for i, (x, y, z, m, t) in enumerate(((-0.6, 0, 0, BLUE, 4), (0.55, 0.05, 0, TEAL, -6), (-0.05, 0.02, 0.36, RED, 9))):
        o = [box((1.0, 0.62, 0.32), (0, 0, 0.17), m, bevel=0.03), box((0.9, 0.52, 0.05), (0, 0, 0.33), ICE, bevel=0.01)]
        if i != 0:
            o += sum([fish((-0.32 + 0.16 * k, rng.uniform(-0.05, 0.05), 0.4), SILVER if k != 2 else F("#D98C6A", 0.4, 0.2), 0.44, (0.1, 0.7 + 0.1 * k, rng.uniform(-0.25, 0.25) + (math.pi if k % 2 else 0))) for k in range(5)], [])
        a.part("Box%d" % i, moved(o, Matrix.Translation((x, y, z)) @ Matrix.Rotation(rad(t), 4, "Z")), col=[(x, y, z + 0.18, 1.0, 0.64, 0.38)], made="wood", on=["Box0", "Box1"] if i == 2 else None, spec=["shove", 2.0, 28])
    a.save()


ALL = {f.__name__: f for f in (fv_pier, fv_gate, fv_hut_a, fv_hut_b, fv_hut_c, fv_hut_d, fv_hut_e, fv_buyer, fv_end, fv_rod, fv_float, fv_boat_a, fv_boat_b, fv_boat_c, fv_skiff_a, fv_skiff_b, fv_skiff_c, fv_pots, fv_nets, fv_catch)}

if __name__ == "__main__":
    main(ALL)
