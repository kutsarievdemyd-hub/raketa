"""CLAMSHELL COVE OUTSIDE ITS TOWN: fishermen's cottages along the roads, Stoolhenge up on the western hill, the foghorn
at the end of Foghorn Path (it blows things out to sea), and what's left of the galleon THE UNINSURED on the south beach.
See arch_kit.py; where all of it stands, and what the horn does: godot/scripts/headland.gd.

    cd pivot-game/tools; ONLY=hd_wreck blender -b --python make_headland.py
"""
import math
import os
import random
import sys

from mathutils import Matrix, Vector  # noqa: E402

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from arch_kit import *  # noqa: E402,F401,F403
from make_cove import OAK, ROPE, SHIN, SHIN2, TAR, BOARDS, BOARDS2, lifebuoy, planks, rope  # noqa: E402,F401
from make_country import CHROME, CONC, DARK, INK, STEEL, WHITE, YEL  # noqa: E402,F401
from make_hills import BLACK, WARM, Villa, gabled  # noqa: E402,F401
from make_market import CREAM, GOLD, ball, cone, moved  # noqa: E402,F401
from make_shore import BLUE, PINK, RED, SUN, TEAL  # noqa: E402,F401

THATCH = T("thatch", 2.0, "#E3DAC2", grime=0.4)
SLATE = T("shingles", 1.4, "#7F8D9C", grime=0.4)
ROCK = T("stone", 1.8, "#C9C3B6", grime=0.5)
MOSSY = T("concrete", 3.0, "#A9AC9C", grime=0.7)
MOSS2 = T("concrete", 3.0, "#C0BFB0", grime=0.6)
MOSS = F("#7E9A54", 0.95)
LEAF = F("#5C8B4A", 0.9)
BONE = F("#EFE6D0", 0.7)
OLD = T("planks", 2.2, "#AD9880", grime=0.6)
OLD2 = T("planks", 2.2, "#C0A98D", grime=0.6)
OLD3 = T("planks", 2.2, "#93806E", grime=0.65)
OCHRE = T("planks", 2.2, "#D9A54A", grime=0.5)
SAIL = F("#EDE3CB", 0.95, thin=True)
FIRE = L("#FF9A3C", 2.4, "#FFB057")
LAMP = L("#FFD08A", 2.6, "#FFF3D8")
SOOT = F("#2A2624", 0.95)


# ------------------------------------------------------------------ cottages

def flowers(x0, x1, y, z, seed=1):
    """A box of them under a window."""
    r = random.Random(seed)
    o = [bx(x0, x1, y - 0.1, y + 0.1, z - 0.18, z, OAK, bevel=0.01)]
    n = int((x1 - x0) / 0.13)
    for i in range(n):
        x = x0 + (x1 - x0) * (i + 0.5) / n
        o.append(ball(0.075, (x, y + r.uniform(-0.04, 0.05), z + 0.02), LEAF, seg=6, rings=4))
        o.append(ball(0.05, (x + r.uniform(-0.04, 0.04), y + r.uniform(-0.02, 0.09), z + r.uniform(0.07, 0.15)), r.choice([RED, PINK, SUN, WHITE]), seg=6, rings=4))
    return o


def drystone(p, q, h, seed=1, thick=0.42):
    """A wall somebody's grandfather put up: big ones below, a row on edge along the top."""
    r = random.Random(seed)
    d = Vector((q[0] - p[0], q[1] - p[1], 0))
    long = d.length
    d /= long
    a = math.atan2(d.y, d.x)
    o = []
    z = -0.25
    for row, hh in enumerate((0.45, 0.24, 0.2)):
        x = 0.0
        while x < long - 0.02:
            w = min(long - x, r.uniform(0.4, 0.8) * (1.0 if row else 1.3))
            if long - x - w < 0.18:
                w = long - x
            c = Vector((p[0], p[1], 0)) + d * (x + w / 2)
            k = box((w - 0.015, thick - 0.05 * row + r.uniform(-0.04, 0.03), hh - 0.012), (c.x, c.y, z + hh / 2), r.choice([ROCK, ROCK, MOSS2]), bevel=0.035, segments=1, rot=(0, 0, a))
            o.append(k)
            x += w
        z += hh
    x = 0.0
    while x < long - 0.05:
        w = min(long - x, r.uniform(0.12, 0.2))
        c = Vector((p[0], p[1], 0)) + d * (x + w / 2)
        o.append(box((w - 0.01, thick - 0.12, r.uniform(0.18, 0.27) + h - 0.86), (c.x, c.y, z + 0.09), r.choice([ROCK, MOSS2]), bevel=0.03, segments=1, rot=(0, r.uniform(-0.2, 0.2), a)))
        x += w
    return o


def cottage(name, skin, roof, trim, door, title, dorm=False, lean=None, seed=1, who="ped_granny", extra=None):
    """Two rooms' worth of cottage in one: the door in the middle, a chimney at one end, a garden with a wall round it."""
    r_ = random.Random(seed)
    v = Villa(name, skin, trim, inner=T("plaster", 2.0, "#F3E9D6", grime=0.2), thick=0.36)
    a = v.a
    H = 2.35
    z0 = 0.16
    r = (-3.9, 3.9, -2.7, 2.7)
    v.base((-4.05, 4.05, -2.85, 2.85), z0, T("planks", 2.0, "#C9A97E", grime=0.3), front=[(-0.8, 0.8, 2.85, 1)])
    w = v.walls("W", r, z0, H, [("f", -0.52, 0.52, 0.0, 2.02, "d"), ("f", -2.9, -1.6, 0.8, 1.75, "w", 2, 1), ("f", 1.6, 2.9, 0.8, 1.75, "w", 2, 1), ("b", 1.0, 2.2, 0.8, 1.75, "w", 2, 1), ("r", -0.6, 0.6, 0.8, 1.75, "w", 2, 1)], made="stone", mass=190.0, extra=None)
    rise = 2.5
    gabled(v, "Roof", r, z0 + H, rise, 0.42, roof, w, skin, axis="x", trim=None, win=None, thick=0.34 if roof is THATCH else 0.18)
    # its ridge: a thatcher's scallops, or a row of tiles
    top = z0 + H + rise
    if roof is THATCH:
        a.part("Ridge", [prism([(-0.42, top - 0.32), (0.0, top + 0.13), (0.42, top - 0.32), (0.3, top - 0.42), (0.0, top - 0.1), (-0.3, top - 0.42)], "x", -4.3, 4.3, T("thatch", 1.4, "#BDB094", grime=0.5), "Cap")] + [beam((x, s * 0.36, top - 0.26), (x + 0.3, s * 0.08, top + 0.07), 0.03, OAK) for x in [-4.1 + 0.6 * i for i in range(14)] for s in (-1, 1)], on=w, ghost=True, made="wood")
    else:
        a.part("Ridge", [cyl(0.11, 0.5, (-4.05 + i * 0.52, 0, top + 0.02), F("#8A5A48", 0.8), rot=(0, R90, 0), verts=8) for i in range(17)], on=w, ghost=True, made="stone")
    # the chimney, and the fire under it
    a.part("Chimney", [bx(-4.35, -3.45, -0.62, 0.62, 0.0, top + 0.55, ROCK, bevel=0.02), bx(-4.42, -3.38, -0.69, 0.69, top + 0.5, top + 0.66, MOSS2, bevel=0.02), cyl(0.14, 0.4, (-3.9, -0.25, top + 0.84), F("#C46A48", 0.8), r2=0.11, verts=10), cyl(0.14, 0.4, (-3.9, 0.25, top + 0.84), F("#C46A48", 0.8), r2=0.11, verts=10)],
           col=[(-3.9, 0, (top + 0.66) / 2, 0.95, 1.3, top + 0.66)], made="stone", spec=["burst", 5.0, 1400, [2, 2, 5]])
    a.spot("smoke", -3.9, 0.25, top + 1.1, (0, 1))
    a.part("Hearth", [bx(-3.45, -2.95, -1.0, -0.55, z0, 1.25, ROCK, bevel=0.03), bx(-3.45, -2.95, 0.55, 1.0, z0, 1.25, ROCK, bevel=0.03), bx(-3.5, -2.8, -1.15, 1.15, 1.25, 1.42, OAK, bevel=0.02), bx(-3.45, -3.36, -0.55, 0.55, z0, 1.25, SOOT), bx(-3.45, -2.75, -0.9, 0.9, z0, z0 + 0.05, MOSS2)]
           + [cyl(0.07, 0.7, (-3.15, 0.0, z0 + 0.14), SOOT, rot=(R90, 0, 0.3 * k), verts=7) for k in (-1, 1)] + [cone(0.11, 0.01, 0.34, (-3.15, y, z0 + 0.34), FIRE, verts=7) for y in (-0.2, 0.0, 0.17)]
           + [ball(0.09, (-3.12, -0.7, 1.51), CREAM, seg=8, rings=6), cyl(0.06, 0.2, (-3.12, 0.6, 1.52), BLUE, verts=8), bx(-3.2, -3.06, 0.05, 0.3, 1.42, 1.66, OAK)], col=[(-3.15, 0, 0.8, 0.6, 2.2, 1.3)], made="stone", spec=["burst", 4.0, 500, [1, 3, 2]])
    a.light(-2.5, 0.0, 0.75, "#FF9A4A", 1.4, 5.5)
    a.part("Lamp", [cyl(0.01, 0.4, (0.7, 0, z0 + H - 0.2), DARK, verts=4), cone(0.2, 0.06, 0.16, (0.7, 0, z0 + H - 0.42), trim, verts=12), ball(0.07, (0.7, 0, z0 + H - 0.5), LAMP, seg=8, rings=6)], on=w[:1], ghost=True, made="glass")
    a.light(0.7, 0.0, z0 + H - 0.6, "#FFDFAE", 1.1, 6.0, night=True)
    # the door stands open (it doesn't shut), shutters, a lantern, a name
    a.part("Door", [bx(-0.56, -0.5, 2.7, 3.62, z0 + 0.02, z0 + 1.95, door, bevel=0.01), bx(-0.585, -0.475, 2.75, 3.57, z0 + 0.4, z0 + 0.52, trim), bx(-0.585, -0.475, 2.75, 3.57, z0 + 1.45, z0 + 1.57, trim), ball(0.04, (-0.6, 3.5, z0 + 1.0), GOLD, seg=8, rings=6), ball(0.04, (-0.46, 3.5, z0 + 1.0), GOLD, seg=8, rings=6)], col=[(-0.53, 3.16, z0 + 1.0, 0.09, 0.92, 1.95)], made="wood", on=[w[0]], spec=["fall", 2.5, 25])
    sh = []
    for x0, x1 in ((-2.9, -1.6), (1.6, 2.9)):
        for x in (x0 - 0.3, x1 + 0.3):
            sh += [bx(x - 0.24, x + 0.24, 2.71, 2.76, z0 + 0.78, z0 + 1.77, door, bevel=0.008)] + [bx(x - 0.18, x + 0.18, 2.76, 2.775, z0 + 0.9 + k * 0.12, z0 + 0.95 + k * 0.12, trim) for k in range(7)]
        sh += flowers(x0 - 0.05, x1 + 0.05, 2.88, z0 + 0.74, seed + int(x0 * 10))
    a.part("Shutters", sh, on=[w[0]], ghost=True, made="wood")
    a.part("Name", [bx(1.25, 1.35 + 0.118 * len(title), 7.4, 7.47, 0.16, 0.5, F("#2B3A46", 0.6), bevel=0.012), words(title, (1.3 + 0.059 * len(title), 7.475, 0.27), 0.17, CREAM)], on=[w[0]], ghost=True, made="wood")
    a.part("Lantern", [beam((0.75, 2.7, z0 + 1.85), (0.75, 2.95, z0 + 1.85), 0.03, BLACK), cyl(0.07, 0.17, (0.75, 2.95, z0 + 1.7), LAMP, verts=8), cone(0.1, 0.02, 0.08, (0.75, 2.95, z0 + 1.82), BLACK, verts=8)], on=[w[0]], ghost=True, made="metal")
    a.light(0.75, 3.2, z0 + 1.6, "#FFD29A", 0.9, 6.0, night=True)
    if dorm:
        for x in (-2.0, 2.0):
            k = rise / 2.7
            yf, zb = 1.95, z0 + H + rise - 1.95 * k
            zt = zb + 0.95
            yb = (z0 + H + rise - zt) / k
            o = [prism([(yb, zt), (yf, zt), (yf, zb), ], "x", x - 0.62, x + 0.62, skin, "Cheeks")]
            o += [prism([(x - 0.8, zt - 0.05), (x, zt + 0.55), (x + 0.8, zt - 0.05), (x + 0.68, zt - 0.05), (x, zt + 0.4), (x - 0.68, zt - 0.05)], "y", 0.45, yf + 0.18, roof, "Hood"), prism([(x - 0.62, zt - 0.02), (x, zt + 0.42), (x + 0.62, zt - 0.02)], "y", yf - 0.1, yf, skin, "Front")]
            o += frame("x", yf + 0.01, x - 0.42, x + 0.42, zb + 0.14, zt - 0.04, trim, w=0.07, deep=0.1, glass=W("dark"), bars_u=1, bars_z=1)
            a.part("Dorm%d" % (x > 0), o, col=[(x, 1.3, zb + 0.5, 1.3, 1.3, 1.0)], made="wood", on=w, spec=["burst", 4.0, 220, [2, 2, 2]])
    if lean:
        # a shed against the end of it, for everything that smells
        a.part("Shed", [bx(3.95, 6.1, -2.3, -2.2, 0.0, 2.0, lean), bx(3.95, 6.1, 1.0, 1.1, 0.0, 2.0, lean), bx(6.0, 6.1, -2.3, 1.1, 0.0, 1.9, lean), raw([(3.95, -2.45, 2.55), (6.35, -2.45, 1.85), (6.35, 1.25, 1.85), (3.95, 1.25, 2.55), (3.95, -2.45, 2.45), (6.35, -2.45, 1.75), (6.35, 1.25, 1.75), (3.95, 1.25, 2.45)], [(0, 1, 2, 3), (7, 6, 5, 4), (0, 4, 5, 1), (1, 5, 6, 2), (2, 6, 7, 3), (3, 7, 4, 0)], SLATE, "ShedRoof"),
                        bx(4.5, 5.5, 1.1, 1.14, 0.05, 1.75, door, bevel=0.01), beam((4.55, 1.16, 0.2), (5.45, 1.16, 1.6), 0.09, trim)], col=[(5.0, -0.6, 1.0, 2.15, 3.4, 2.1)], made="wood", spec=["burst", 3.5, 420, [3, 4, 2]])
    # the garden: a wall with a gap in it, a bench by the door, cabbages, something on the line
    for n, p, q in (("Wall0", (-7.0, 7.2), (-1.0, 7.2)), ("Wall1", (1.0, 7.2), (7.0, 7.2)), ("Wall2", (-7.0, 7.4), (-7.0, 0.6)), ("Wall3", (7.0, 7.4), (7.0, 0.6))):
        l = math.hypot(q[0] - p[0], q[1] - p[1])
        a.part(n, drystone(p, q, 0.86, seed * 7 + len(n) + int(p[0] * 3 + q[1])), col=[((p[0] + q[0]) / 2, (p[1] + q[1]) / 2, 0.33, abs(p[0] - q[0]) + 0.4, abs(p[1] - q[1]) + 0.4, 1.0)], made="stone", spec=["burst", 4.0, 260.0 * l, [max(1, round(abs(p[0] - q[0]) / 0.9)), max(1, round(abs(p[1] - q[1]) / 0.9)), 2]])
    a.part("Path", [box((r_.uniform(0.55, 0.75), 0.5, 0.1), (r_.uniform(-0.12, 0.12), 3.75 + i * 0.6, 0.0), MOSS2, bevel=0.04, segments=1, rot=(0, 0, r_.uniform(-0.2, 0.2))) for i in range(6)], ghost=True, made="stone")
    a.part("Bench", [bx(1.5, 3.1, 3.35, 3.75, 0.4, 0.47, door, bevel=0.01), bx(1.5, 3.1, 3.33, 3.39, 0.5, 0.95, door, bevel=0.01)] + [bx(x - 0.05, x + 0.05, 3.33, 3.73, 0.0, 0.4, OAK) for x in (1.65, 2.95)], col=[(2.3, 3.55, 0.24, 1.6, 0.42, 0.48), (2.3, 3.36, 0.72, 1.6, 0.08, 0.48)], made="wood", spec=["shove", 2.0, 30])
    veg = [bx(-6.4, -2.4, 4.2 + k * 0.9, 4.65 + k * 0.9, -0.1, 0.08, F("#5A4433", 1.0), bevel=0.04) for k in range(3)]
    for k in range(3):
        for i in range(8):
            x, y = -6.1 + i * 0.5, 4.42 + k * 0.9
            veg += [ball(0.15 if k != 1 else 0.09, (x, y, 0.16), [F("#86B16A", 0.8), LEAF, F("#6F9E8C", 0.8)][k], seg=7, rings=5)] + ([beam((x, y, 0.1), (x + 0.02, y, 0.75), 0.02, OAK), ball(0.05, (x + 0.05, y + 0.05, 0.42), RED, seg=6, rings=4)] if k == 1 else [])
    a.part("Veg", veg, ghost=True, made="wood")
    line = [cyl(0.05, 2.1, (x, 5.4, 1.0), OAK, verts=6) for x in (3.2, 6.2)] + [rope((3.2, 5.4, 1.95), (6.2, 5.4, 1.95), 0.14, 0.012)]
    for i, m in enumerate(r_.sample([RED, WHITE, BLUE, SUN, TEAL, PINK], 4)):
        x = 3.65 + i * 0.7
        if i % 2:
            line += [bx(x - 0.24, x + 0.24, 5.39, 5.41, 1.1, 1.82, m), bx(x - 0.36, x - 0.24, 5.39, 5.41, 1.5, 1.8, m), bx(x + 0.24, x + 0.36, 5.39, 5.41, 1.5, 1.8, m)]
        else:
            line += [bx(x - 0.2, x - 0.03, 5.39, 5.41, 0.98, 1.82, m), bx(x + 0.03, x + 0.2, 5.39, 5.41, 0.98, 1.82, m), bx(x - 0.2, x + 0.2, 5.39, 5.41, 1.66, 1.84, m)]
    a.part("Line", line, col=[(3.2, 5.4, 1.0, 0.1, 0.1, 2.0), (6.2, 5.4, 1.0, 0.1, 0.1, 2.0)], made="wood", spec=["topple", 2.0, 20])
    # who lives there, and with what
    a.spot("p:bed_single", 2.7, -1.4, z0, (-1, 0))
    a.spot("p:rocking_chair", -1.7, 0.75, z0, (-1, 0))
    a.spot("p:stove", -0.6, -2.0, z0, (0, 1))
    a.spot("p:bookshelf", 0.35, -2.2, z0, (0, 1))
    a.spot("p:cat_bed", -2.2, -0.9, z0, (1, 0))
    a.spot("p:dining_table", 2.0, 0.95, z0, (0, 1))
    a.spot("p:dining_chair", 2.0, 1.85, z0, (0, -1))
    a.spot("p:dining_chair", 2.0, 0.05, z0, (0, 1))
    a.spot("p:grandfather_clock", -1.7, -2.25, z0, (0, 1))
    a.spot("who:%s:%s" % (who, "till|lean|akimbo"), 0.6, 0.4, z0, (0, 1))
    if extra:
        extra(a, w)
    a.save()


def hd_cot_a():
    def more(a, w):
        a.spot("sit:ped_grandpa:sit:0.47", 2.7, 3.6, 0.0, (0, 1))
        a.spot("p:lobster_pot", -1.6, 3.6, 0.0, (0.3, 1))
    cottage("hd_cot_a", T("plaster", 2.0, "#F7F3EA", grime=0.35), THATCH, WHITE, F("#2F6FA8", 0.5), "THE KIPPER'S REST", seed=3, extra=more)


def hd_cot_b():
    def more(a, w):
        a.spot("who:ped_grandpa:akimbo", -1.6, 3.7, 0.0, (0, 1))
        a.spot("p:suitcase", -2.4, 3.4, 0.0, (0, 1))
    cottage("hd_cot_b", T("plaster", 2.0, "#F3D58A", grime=0.35), SLATE, WHITE, F("#C8352E", 0.5), "DUNMOVIN", dorm=True, seed=5, who="ped_lady", extra=more)


def hd_cot_c():
    def more(a, w):
        a.spot("sit:ped_granny:phone:0.47", 1.95, 3.6, 0.0, (0, 1))
        a.spot("p:gnome", -1.7, 6.5, 0.0, (0, 1))
        a.spot("p:gnome", 1.7, 6.5, 0.0, (0, 1))
    cottage("hd_cot_c", T("plaster", 2.0, "#F2B8AC", grime=0.35), THATCH, WHITE, F("#3E8E5A", 0.5), "MOVED IN, NEVER OUT", seed=8, who="ped_fisher", extra=more)


def hd_cot_d():
    def more(a, w):
        a.spot("p:old_boot", 1.4, 3.3, 0.0, (0, 1))
        a.spot("who:ped_farmer|ped_fisher:work", -4.2, 6.6, 0.0, (0, -1))
    cottage("hd_cot_d", ROCK, SLATE, WHITE, F("#2AA79B", 0.5), "SEA VIEW (USE CHAIR)", dorm=True, lean=T("planks", 2.0, "#8FA7A0", grime=0.5), seed=11, who="ped_teacher", extra=more)


def hd_cot_e():
    def more(a, w):
        a.spot("sit:ped_woolly:sit:0.47", 2.3, 3.6, 0.0, (0, 1))
        a.spot("p:anchor", 4.8, 3.0, 0.0, (0, 1))
    cottage("hd_cot_e", T("plaster", 2.0, "#A9CFE0", grime=0.35), THATCH, WHITE, F("#E9B83A", 0.5), "HULL & HEARTH", lean=T("planks", 2.0, "#C7B79C", grime=0.5), seed=14, who="ped_grandpa", extra=more)


# ------------------------------------------------------------------ Stoolhenge

def stool(x, y, deg, h=3.3, r=1.0, m=MOSSY, seed=1):
    """A bar stool. For whom, nobody knows."""
    q = random.Random(seed)
    o = []
    for k in range(4):
        t = rad(deg + 45 + 90 * k)
        p0 = (x + math.cos(t) * r * 0.98, y + math.sin(t) * r * 0.98, -0.5)
        p1 = (x + math.cos(t) * r * 0.55, y + math.sin(t) * r * 0.55, h - 0.3)
        o.append(tube([p0, tuple((p0[i] + p1[i]) / 2 + (0.0 if i == 2 else q.uniform(-0.03, 0.03)) for i in range(3)), p1], 0.2, m, n=8))
    o.append(torus(r * 0.80, 0.1, (x, y, h * 0.36), m))
    o += [cyl(r * 1.02, 0.34, (x, y, h - 0.17), m, verts=20), torus(r * 0.94, 0.15, (x, y, h - 0.15), MOSS2)]
    o.append(ball(0.5, (x + 0.25, y + 0.2, h - 0.03), MOSS, sz=0.2, sy=0.8, seg=10, rings=6))
    return o


def stool_col(x, y, deg, h=3.3, r=1.0):
    c = [(x, y, h - 0.17, 1.9 * r, 1.9 * r, 0.36)]
    for k in range(4):
        t = rad(deg + 45 + 90 * k)
        c.append((x + math.cos(t) * r * 0.78, y + math.sin(t) * r * 0.78, h / 2 - 0.3, 0.38, 0.38, h - 0.2))
    return c


def hd_stools():
    """STOOLHENGE. Five pairs with a slab across, some that have fallen over, and the table in the middle."""
    a = Arch("hd_stools")
    R = 9.5
    for i in range(6):
        t = 60 * i + 30
        ps = [(R * math.cos(rad(t + d)), R * math.sin(rad(t + d))) for d in (-10.5, 10.5)]
        ns = []
        for k, (x, y) in enumerate(ps):
            if i == 4 and k == 1:
                # (this one's had enough)
                o = moved(stool(0, 0, 20, seed=40), Matrix.Translation((x + 1.2, y - 1.6, 0.82)) @ Matrix.Rotation(rad(40), 4, "Z") @ Matrix.Rotation(rad(93), 4, "X"))
                a.part("Fallen", o, col=[(x + 1.2 + 1.0, y - 1.6 - 1.2, 0.85, 2.0, 3.4, 1.7, (0, 0, rad(40)))], made="stone", spec=["burst", 6.0, 2600, [2, 3, 2]])
                continue
            n = "Stool%d%d" % (i, k)
            a.part(n, stool(x, y, t, seed=i * 2 + k), col=stool_col(x, y, t), made="stone", spec=["burst", 6.0, 2600, [2, 2, 3]])
            ns.append(n)
        if i == 4:
            continue
        c = Vector(((ps[0][0] + ps[1][0]) / 2, (ps[0][1] + ps[1][1]) / 2, 3.3 + 0.24))
        al = math.atan2(ps[1][1] - ps[0][1], ps[1][0] - ps[0][0])
        a.part("Slab%d" % i, [box((5.0, 1.35, 0.5), tuple(c), MOSS2, bevel=0.1, segments=2, rot=(0, rad([1, -1, 0.5, 0, 0, -0.7][i]), al))] + [box((1.6, 0.8, 0.06), (c.x + 0.6 * math.cos(al), c.y + 0.6 * math.sin(al), c.z + 0.25), MOSS, bevel=0.02, segments=1, rot=(0, 0, al))], col=[(c.x, c.y, c.z, 5.0, 1.35, 0.5, (0, 0, al))], made="stone", on=ns, spec=["fall", 5.0, 1900])
    # the table, a mug on its coaster
    a.part("Table", [cyl(1.75, 0.32, (0, 0, 1.24), MOSS2, verts=28), torus(1.7, 0.16, (0, 0, 1.24), MOSS2), cyl(0.55, 1.6, (0, 0, 0.35), MOSSY, r2=0.4, verts=12), cyl(1.0, 0.3, (0, 0, 0.02), MOSSY, verts=16)], col=[(0, 0, 1.24, 3.2, 3.2, 0.34), (0, 0, 0.5, 1.0, 1.0, 1.4)], made="stone", spec=["burst", 6.0, 3000, [3, 3, 2]])
    a.part("Mug", [cyl(0.62, 0.05, (0.35, 0.1, 1.43), OAK, verts=20), lathe_shell([(0.0, 1.46), (0.44, 1.46), (0.47, 1.52), (0.46, 2.4), (0.40, 2.4), (0.39, 1.62), (0.0, 1.62)], MOSS2, steps=22, at=(0.35, 0.1, 0)), torus(0.27, 0.075, (0.35, 0.68, 1.95), MOSS2, rot=(0, R90, 0)), cyl(0.39, 0.02, (0.35, 0.1, 2.24), F("#3F6E8C", 0.15), verts=18)], col=[(0.35, 0.1, 1.95, 0.95, 0.95, 1.0)], made="stone", on=["Table"], spec=["fall", 4.0, 400])
    # loose bits in the grass
    r = random.Random(4)
    a.part("Bits", [box((r.uniform(0.4, 1.1), r.uniform(0.4, 0.8), r.uniform(0.25, 0.5)), (q[0], q[1], 0.05), r.choice([MOSSY, MOSS2]), bevel=0.1, segments=1, rot=(r.uniform(-0.3, 0.3), r.uniform(-0.3, 0.3), r.uniform(0, 3))) for q in [(R * k * math.cos(rad(t)), R * k * math.sin(rad(t))) for k, t in ((0.55, 20), (0.62, 160), (1.28, 95), (1.2, 210), (0.5, 285), (1.3, 330), (0.75, 65))]], ghost=True, made="stone")
    # what's known about it
    a.part("Board", [cyl(0.07, 1.7, (x, 12.2, 0.55), TAR, verts=7) for x in (-1.0, 1.0)] + [box((2.7, 0.07, 1.25), (0, 12.42, 1.35), F("#3D5A46", 0.6), bevel=0.02, rot=(-0.2, 0, 0))]
           + [turned_words(s, z, q, m) for s, z, q, m in (("STOOLHENGE", 1.75, 0.27, SUN), ("BUILT c. 3000 BC BY PERSONS UNKNOWN", 1.52, 0.115, WHITE), ("WHO SAT HERE?  WHY SO HIGH?", 1.36, 0.115, WHITE), ("WHERE IS THE BAR?", 1.2, 0.115, WHITE), ("PLEASE DO NOT ASSEMBLE THE STONES", 0.99, 0.10, SUN))], col=[(0, 12.42, 0.9, 2.6, 0.3, 1.9)], made="wood", spec=["topple", 2.5, 50])
    a.spot("who:ped_tourist:film", 2.2, 13.6, 0.0, (-0.3, -1))
    a.spot("who:ped_teacher:point", -4.2, 3.8, 0.0, (0.8, -1))
    a.spot("who:ped_student:cross|phone", -5.4, 2.6, 0.0, (1, 0.6))
    a.spot("who:ped_woolly:cheer|reach", 3.4, -2.2, 0.0, (-1, 0.6))
    a.spot("who:ped_nun:clasp", 2.9, 3.0, 0.0, (-1, -1))
    a.spot("p:stool", 0.0, 3.0, 0.0, (0, 1))
    a.save()


def turned_words(s, z, size, m):
    """On a board that leans back a little (towards -y above)."""
    o = words(s, (0, 0, 0), size, m, face=(0, 1))
    d = z - 1.35
    return moved([o], Matrix.Translation((0, 12.42 + 0.2 * d + 0.042, 1.35 + d)) @ Matrix.Rotation(-0.2, 4, "X"))[0]


# ------------------------------------------------------------------ the foghorn

def hd_horn():
    """THE FOGHORN. Mouth towards +y; pull the lever behind it. What stands on the plate leaves."""
    v = Villa("hd_horn", T("plaster", 2.0, "#F4F1E8", grime=0.4), WHITE, inner=T("plaster", 2.0, "#DDE3DF"), thick=0.25)
    a = v.a
    r = (-2.4, 2.4, -7.6, -3.4)
    v.base((-2.6, 2.6, -7.8, -3.2), 0.14, CONC, front=[])
    w = v.walls("W", r, 0.14, 2.76, [("r", -6.0, -4.9, 0.0, 2.05, "d"), ("b", -0.7, 0.7, 0.95, 1.85, "w", 2, 1), ("l", -6.2, -5.0, 0.95, 1.85, "w", 2, 1)], made="stone", mass=170.0)
    a.part("Top", [bx(-2.65, 2.65, -7.85, -3.15, 2.84, 3.05, WHITE, bevel=0.03), bx(-2.5, 2.5, -7.7, -3.3, 3.05, 3.16, RED, bevel=0.02), cyl(0.05, 2.2, (-1.9, -7.2, 4.1), WHITE, verts=6), bx(-1.88, -0.9, -7.21, -7.19, 4.6, 5.15, RED)], col=[(0, -5.5, 2.98, 5.3, 4.7, 0.34)], made="stone", on=w, spec=["burst", 5.0, 2600, [3, 3, 1]])
    a.part("Band", [bx(s * 2.41 - 0.02, s * 2.41 + 0.02, -7.6, -6.05 if s > 0 else -3.4, 0.5, 1.0, RED) for s in (-1, 1)] + [bx(-2.42, 2.42, -7.63, -7.6, 0.5, 0.95, RED)], on=w, ghost=True, made="stone")
    # the horn itself: five metres of it, on a cradle
    prof = [(0.26, -3.4), (0.26, -2.6), (0.34, -1.4), (0.50, -0.2), (0.78, 0.9), (1.14, 1.7), (1.55, 2.2), (1.86, 2.42), (1.92, 2.5), (1.84, 2.52), (1.50, 2.32), (1.06, 1.78), (0.70, 0.95), (0.42, -0.2), (0.24, -1.4), (0.0, -1.6)]
    h = lathe_shell([(q, y) for q, y in prof], RED, steps=36)
    moved([h], Matrix.Translation((0, 0, 2.05)) @ Matrix.Rotation(-R90, 4, "X"))
    ring_ = torus(1.9, 0.075, (0, 2.48, 2.05), GOLD, rot=(R90, 0, 0))
    dark = cyl(0.42, 0.03, (0, -0.25, 2.05), BLACK, rot=(R90, 0, 0), verts=20)
    a.part("Horn", [h, ring_, dark] + [torus(q, 0.05, (0, y, 2.05), GOLD, rot=(R90, 0, 0)) for q, y in ((0.29, -2.4), (0.38, -1.1), (0.62, 0.35))], col=[(0, -1.6, 2.05, 0.8, 3.6, 0.8), (0, 1.0, 3.05, 1.6, 1.8, 0.25), (0, 2.1, 3.75, 2.6, 0.7, 0.3), (-1.0, 1.5, 2.05, 0.25, 1.4, 1.6), (1.0, 1.5, 2.05, 0.25, 1.4, 1.6), (-1.7, 2.2, 2.05, 0.3, 0.5, 2.6), (1.7, 2.2, 2.05, 0.3, 0.5, 2.6)], made="metal", spec=["fall", 7.0, 1300], on=["Cradle"])
    a.part("Cradle", [beam((s * 0.85, y, 0.0), (s * 0.3, y, 1.8 if y < 0 else 1.45), 0.16, STEEL) for s in (-1, 1) for y in (-1.6, 0.8)] + [beam((-0.8, y, 0.5), (0.8, y, 0.5), 0.1, STEEL) for y in (-1.6, 0.8)] + [bx(-1.1, 1.1, y - 0.3, y + 0.3, -0.3, 0.08, CONC) for y in (-1.6, 0.8)], col=[(0, y, 0.8, 1.7, 0.3, 1.7) for y in (-1.6, 0.8)], made="metal", spec=["topple", 6.0, 900])
    # what fills it
    a.part("Tanks", [cyl(0.55, 2.6, (-1.55, -1.75 + 0.0, 0.85), TEAL, rot=(R90, 0, 0), verts=20), ball(0.55, (-1.55, -0.45, 0.85), TEAL, seg=20, rings=10), ball(0.55, (-1.55, -3.05, 0.85), TEAL, seg=20, rings=10), bx(-2.0, -1.1, -2.7, -2.5, 0.0, 0.5, STEEL), bx(-2.0, -1.1, -1.0, -0.8, 0.0, 0.5, STEEL), tube([(-1.55, -1.7, 1.35), (-1.55, -1.7, 1.75), (-1.2, -1.7, 2.05), (-0.3, -1.7, 2.05)], 0.09, CHROME, n=8),
                        cyl(0.24, 0.07, (-1.55, -1.1, 1.62), WHITE, rot=(R90, 0, 0), verts=18), torus(0.24, 0.03, (-1.55, -1.12, 1.62), BLACK, rot=(R90, 0, 0)), beam((-1.55, -1.17, 1.62), (-1.4, -1.17, 1.76), 0.03, RED), cyl(0.04, 0.3, (-1.55, -1.1, 1.42), CHROME, verts=6)], col=[(-1.55, -1.75, 0.8, 1.1, 3.6, 1.4)], made="metal", spec=["shove", 5.0, 700])
    # the lever, where everybody can reach it, and no other instructions
    a.part("Post", [bx(1.75, 2.45, -2.7, -2.2, 0.0, 1.0, F("#3A4650", 0.5), bevel=0.03), bx(1.8, 2.4, -2.72, -2.7, 0.62, 0.92, SUN), words("PULL", (2.1, -2.725, 0.68), 0.2, INK, face=(0, -1)), beam((2.1, -2.45, 1.0), (2.1, -2.85, 1.55), 0.06, CHROME), ball(0.11, (2.1, -2.9, 1.6), RED, seg=12, rings=8)], col=[(2.1, -2.45, 0.6, 0.75, 0.6, 1.25)], made="metal", spec=["topple", 4.0, 120])
    a.spot("lever", 2.1, -3.0, 0.0, (0, 1))
    sg = [cyl(0.06, 2.2, (x, 0.05, 1.0), TAR, verts=7) for x in (-0.95, 0.95)] + [bx(-1.2, 1.2, -0.03, 0.03, 1.1, 2.25, WHITE, bevel=0.015), letters("FOGHORN", (0, -0.035, 1.93), 0.32, RED, face=(0, -1), extrude=0.008), words("IN CASE OF FOG: PULL", (0, -0.035, 1.70), 0.13, INK, face=(0, -1)), words("IN CASE OF NO FOG:", (0, -0.035, 1.50), 0.13, INK, face=(0, -1)), words("OH, GO ON THEN", (0, -0.035, 1.31), 0.13, INK, face=(0, -1))]
    moved(sg, Matrix.Translation((5.7, -1.7, 0)) @ Matrix.Rotation(rad(42), 4, "Z"))
    a.part("Sign", sg, col=[(5.7, -1.7, 1.2, 2.4, 0.14, 2.2, (0, 0, rad(42)))], made="wood", spec=["topple", 2.5, 40])
    # the plate: whatever stands on it is about to travel
    p = [bx(-1.9, 1.9, 3.1, 6.6, -0.2, 0.06, STEEL, bevel=0.02)] + [ring(q0, q1, 0.06, 0.075, m, n=36) for q0, q1, m in ((1.15, 1.45, RED), (0.55, 0.85, RED), (0.0, 0.22, RED))]
    for q in p[1:]:
        moved([q], Matrix.Translation((0, 4.85, 0)))
    p += [words("STAND HERE", (0, 0, 0), 0.3, SUN)]
    moved([p[-1]], Matrix.Translation((0, 3.25, 0.078)) @ Matrix.Rotation(math.pi, 4, "Z") @ Matrix.Rotation(-R90, 4, "X"))
    a.part("Plate", p, col=[(0, 4.85, -0.07, 3.8, 3.5, 0.26)], fixed=True)
    a.spot("plate", 0, 4.85, 0.06, (0, 1))
    a.spot("mouth", 0, 2.5, 1.7, (0, 1))
    # how far the last lot went
    a.part("Meter", [cyl(0.08, 3.4, (x, 3.4, 1.6), TAR, verts=7) for x in (2.75, 5.25)] + [bx(2.45, 5.55, 3.26, 3.34, 1.5, 3.25, F("#24405C", 0.6), bevel=0.02), bx(2.6, 5.4, 3.24, 3.26, 1.6, 2.68, F("#16202B", 0.7)), letters("BLOW-O-METER", (4.0, 3.255, 2.92), 0.27, SUN, face=(0, -1), extrude=0.008)], col=[(4.0, 3.35, 1.8, 3.0, 0.2, 3.1)], made="wood", spec=["topple", 3.0, 70])
    a.spot("meter", 4.0, 3.22, 2.16, (0, -1))
    a.light(0, 3.4, 2.4, "#FFD9A0", 1.2, 9.0, night=True)
    v.rail([(-3.6, 9.6), (-1.95, 9.6)], 0.0, TAR, [], h=1.0, step=0.9)
    v.rail([(1.95, 9.6), (3.6, 9.6)], 0.0, TAR, [], h=1.0, step=0.9)
    a.part("Way", [bx(-3.4, -3.35 + 1.2, 9.5, 9.54, 0.25, 0.85, CREAM, bevel=0.01), words("BON VOYAGE", (-2.77, 9.495, 0.52), 0.15, RED, face=(0, -1))], ghost=True, made="wood")
    # inside: a chair, a kettle, a man who can't hear you
    a.spot("p:stool", 0.9, -4.3, 0.14, (0, -1))
    a.spot("p:rocking_chair", -1.3, -6.4, 0.14, (1, 0))
    a.spot("p:stove", -1.6, -4.2, 0.14, (1, 0))
    a.spot("keeper", 3.3, -4.4, 0.0, (0.3, -1))
    a.save()


# ------------------------------------------------------------------ the wreck

LONG, BEAM = 25.0, 6.8


def half(s):
    return BEAM / 2 * (0.80 + 0.20 * min(1.0, s / 0.28)) * max(0.0, 1.0 - max(0.0, (s - 0.52) / 0.48) ** 2.3)


def keel(s):
    return -1.9 + 2.2 * max(0.0, (s - 0.78) / 0.22) ** 2


def top(s):
    return 2.75 + (2.55 if s < 0.245 else 0.0) + 1.2 * max(0.0, (s - 0.62) / 0.38) ** 1.4


def skinpt(s, u, side):
    """A point of the hull: s from the stern (0) to the bow (1), u from the keel (0) to the top (1)."""
    z = keel(s) + (top(s) - keel(s)) * u
    w = half(s) * min(1.0, math.sin(min(1.0, u / 0.52) * R90) ** 0.62) * (1.0 - 0.16 * max(0.0, (u - 0.6) / 0.4))
    return Vector((side * w, -LONG / 2 + LONG * s + 1.4 * max(0.0, s - 0.85) / 0.15 * u, z))


def slab_between(p, thick, m, n):
    """A piece of plank between four corners (outside), `thick` deep on the side of -n."""
    q = [c - n * thick for c in p]
    return raw([tuple(c) for c in list(p) + q], [(0, 1, 2, 3), (7, 6, 5, 4), (0, 4, 5, 1), (1, 5, 6, 2), (2, 6, 7, 3), (3, 7, 4, 0)], m, "Plank")


def side_of(a, name, s0, s1, side, M, rng, hurt, ns=6, nu=11, on=None, gap=None):
    """One side of a piece of the ship: planks (some gone, more of them near the break at `hurt`), ribs behind them.
    `gap`: (from, to, above what height) there's nothing, for whoever comes aboard."""
    o, ribs, cols = [], [], []
    for i in range(ns):
        a0, a1 = s0 + (s1 - s0) * i / ns, s0 + (s1 - s0) * (i + 1) / ns
        for j in range(nu):
            u0, u1 = j / nu, (j + 1) / nu
            mid = skinpt((a0 + a1) / 2, (u0 + u1) / 2, side)
            if mid.z < -1.0:
                continue
            near = max(0.0, 1.0 - abs((a0 + a1) / 2 - hurt) / 0.11)
            if rng.random() < 0.05 + 0.62 * near or gap and a1 > gap[0] and a0 < gap[1] and mid.z > gap[2]:
                continue
            # (planks split, too: they don't all end at the same rib)
            e0 = a0
            e1 = a1 - (rng.uniform(0.0, 0.6) * (a1 - a0) if near > 0.3 else 0.0)
            p = [skinpt(e0, u0 + 0.004, side), skinpt(e1, u0 + 0.004, side), skinpt(e1, u1 - 0.004, side), skinpt(e0, u1 - 0.004, side)]
            if (p[0] - p[1]).length < 0.1 or (p[1] - p[2]).length < 0.02:
                continue
            n = (p[1] - p[0]).cross(p[3] - p[0]).normalized()
            if n.x * side < 0:
                n = -n
            m = OCHRE if j == 7 else rng.choice([OLD, OLD, OLD2, OLD3])
            o.append(slab_between([c + n * rng.uniform(0.0, 0.03) for c in p], 0.09, m, n))
        # solid: a board or two a bay
        for u0, u1 in ((0.30, 0.62), (0.62, 1.0)):
            near = max(0.0, 1.0 - abs((a0 + a1) / 2 - hurt) / 0.075)
            if near > 0.15:
                continue
            p = [skinpt(a0, u0, side), skinpt(a1, u0, side), skinpt(a1, u1, side), skinpt(a0, u1, side)]
            c = (p[0] + p[1] + p[2] + p[3]) / 4
            ex = ((p[1] - p[0]) + (p[2] - p[3])).normalized()
            ez = ((p[3] - p[0]) + (p[2] - p[1]))
            ez = (ez - ex * ez.dot(ex)).normalized()
            ey = ez.cross(ex)
            R = Matrix((ex, ey, ez)).transposed().to_4x4()
            e = (M @ R).to_euler()
            c = M @ (c - ey * (0.05 if ey.dot(Vector((side, 0, 0))) > 0 else -0.05))
            cols.append((c.x, c.y, c.z, max((p[1] - p[0]).length, (p[2] - p[3]).length), 0.16, max((p[3] - p[0]).length, (p[2] - p[1]).length), tuple(e)))
    for i in range(ns * 2 + 1):
        s = s0 + (s1 - s0) * i / (ns * 2)
        near = max(0.0, 1.0 - abs(s - hurt) / 0.11)
        umax = 1.0 if near < 0.3 else rng.uniform(0.72, 1.0)
        if gap and gap[0] < s < gap[1]:
            umax = min(umax, (gap[2] - keel(s)) / (top(s) - keel(s)))
        pts = [skinpt(s, u * umax, side) - Vector((side * 0.15, 0, 0)) for u in [k / 8 for k in range(9)]]
        for p, q in zip(pts, pts[1:]):
            if q.z > -1.0:
                ribs.append(beam(tuple(p), tuple(q), 0.17, OLD3))
    moved(o, M)
    moved(ribs, M)
    a.part(name, o, col=cols, made="wood", on=on, spec=["burst", 6.0, 900, [1, 5, 3]])
    a.part(name + "Ribs", ribs, made="wood", fixed=True)


def deckplate(s0, s1, z, rng, hurt=None, inset=0.12, m=None):
    """A deck between two frames, its boards running fore and aft; those at the break are of all lengths."""
    o = []
    w = max(half(s0), half(s1))
    n = int(2 * w / 0.34)
    for i in range(n):
        x0, x1 = -w + 2 * w * i / n, -w + 2 * w * (i + 1) / n
        xm = max(abs(x0), abs(x1))
        # as far forward as the ship's wide enough
        e = s1
        while e > s0 and half(e) * 0.98 - inset < xm:
            e -= 0.01
        b = s0
        while b < e and half(b) * 0.98 - inset < xm:
            b += 0.01
        if hurt is not None:
            if abs(hurt - s1) < 0.01:
                e = min(e, s1 - rng.uniform(0.0, 0.05))
            else:
                b = max(b, s0 + rng.uniform(0.0, 0.05))
        if e - b < 0.02:
            continue
        o.append(bx(x0 + 0.01, x1 - 0.01, -LONG / 2 + LONG * b, -LONG / 2 + LONG * e, z - 0.09, z + rng.uniform(-0.012, 0.0), m or rng.choice([BOARDS2, BOARDS2, OLD2, BOARDS])))
    return o


def rot_col(M, c):
    """A box (x, y, z, sx, sy, sz) taken along with M."""
    p = M @ Vector(c[:3])
    return (p.x, p.y, p.z, c[3], c[4], c[5], tuple(M.to_euler()))


def y_of(s):
    return -LONG / 2 + LONG * s


def hd_wreck():
    """THE UNINSURED: a galleon that met the Cove at night, in two halves. The ground's at z = 0, its bow points to +y."""
    a = Arch("hd_wreck")
    rng = random.Random(12)
    A = Matrix.Translation((0, 0, 0)) @ Matrix.Rotation(rad(7), 4, "Y") @ Matrix.Rotation(rad(-1.5), 4, "X")
    B = Matrix.Translation((1.2, 2.6, -0.2)) @ Matrix.Rotation(rad(-9), 4, "Z") @ Matrix.Rotation(rad(-15), 4, "Y") @ Matrix.Rotation(rad(3), 4, "X")
    # ---- the stern half
    side_of(a, "SternPort", 0.0, 0.46, -1, A, rng, 0.46, gap=(0.384, 0.459, 1.5))
    side_of(a, "SternStar", 0.0, 0.46, 1, A, rng, 0.46)
    # its back: windows where the captain waved goodbye, the name
    w0 = half(0) * 0.98
    t = [bx(-w0 + 0.05, w0 - 0.05, y_of(0) - 0.02, y_of(0) + 0.1, -1.0 + 0.36 * j, -1.0 + 0.36 * (j + 1) - 0.012, OCHRE if j in (9, 13) else rng.choice([OLD, OLD2, OLD3])) for j in range(17)]
    for k in range(4):
        x = -2.0 + k * 1.33
        t += [bx(x - 0.42, x + 0.42, y_of(0) - 0.08, y_of(0) - 0.02, 3.15, 4.15, OCHRE), bx(x - 0.34, x + 0.34, y_of(0) - 0.1, y_of(0) - 0.07, 3.23, 4.07, W("dark")), bx(x - 0.02, x + 0.02, y_of(0) - 0.12, y_of(0) - 0.08, 3.2, 4.1, OCHRE), bx(x - 0.36, x + 0.36, y_of(0) - 0.12, y_of(0) - 0.08, 3.62, 3.67, OCHRE)]
    t += [letters("THE UNINSURED", (0, y_of(0) - 0.05, 2.35), 0.52, GOLD, face=(0, -1), extrude=0.03), words("LONDON - PIVOT CITY (NEARLY)", (0, y_of(0) - 0.045, 1.98), 0.2, CREAM, face=(0, -1))]
    for s in (-1, 1):
        t += [beam((s * 2.6, y_of(0) - 0.1, 5.2), (s * 2.6, y_of(0) - 0.35, 5.75), 0.07, BLACK), cyl(0.16, 0.36, (s * 2.6, y_of(0) - 0.38, 5.95), LAMP, verts=8), cone(0.22, 0.02, 0.18, (s * 2.6, y_of(0) - 0.38, 6.2), GOLD, verts=8)]
    moved(t, A)
    a.part("Transom", t, col=[rot_col(A, (0, y_of(0) + 0.04, 2.0, 2 * w0 - 0.1, 0.2, 6.4))], made="wood", spec=["burst", 6.0, 900, [4, 1, 4]])
    zd, zp = 1.55, 4.3
    d = deckplate(0.0, 0.455, zd, rng, hurt=0.455)
    d += [bx(-half(s) + 0.2, half(s) - 0.2, y_of(s) - 0.09, y_of(s) + 0.09, zd - 0.3, zd - 0.09, OLD3) for s in (0.02, 0.1, 0.18, 0.26, 0.34, 0.41)]
    moved(d, A)
    a.part("Deck", d, col=[rot_col(A, (0, y_of(0.215), zd - 0.08, BEAM - 0.55, LONG * 0.43, 0.16))], made="wood", spec=["burst", 7.0, 1200, [4, 5, 1]], fixed=False)
    # the captain's cabin under the poop
    p = deckplate(0.0, 0.245, zp, rng)
    wb = half(0.245) * 0.86
    p += [bx(-wb, -0.55, y_of(0.243) - 0.05, y_of(0.243) + 0.05, zd, zp - 0.09, OLD2), bx(0.55, wb, y_of(0.243) - 0.05, y_of(0.243) + 0.05, zd, zp - 0.09, OLD2), bx(-0.55, 0.55, y_of(0.243) - 0.05, y_of(0.243) + 0.05, zd + 2.05, zp - 0.09, OLD2), bx(-0.65, -0.52, y_of(0.243) + 0.04, y_of(0.243) + 0.09, zd, zd + 2.15, OCHRE), bx(0.52, 0.65, y_of(0.243) + 0.04, y_of(0.243) + 0.09, zd, zd + 2.15, OCHRE), bx(-0.65, 0.65, y_of(0.243) + 0.04, y_of(0.243) + 0.09, zd + 2.05, zd + 2.2, OCHRE)]
    for x0, x1 in ((-wb, 1.62), (2.78, wb)):
        p += bars([(x0, y_of(0.24), zp), (x1, y_of(0.24), zp)], 0.05, 0.85, OCHRE, r=0.045, rails=(1.0, 0.1), step=0.55 if x0 < 0 else 0.2)
    moved(p, A)
    a.part("Poop", p, col=[rot_col(A, (0, y_of(0.122), zp - 0.06, BEAM * 0.84, LONG * 0.245, 0.14)), rot_col(A, (-(wb + 0.55) / 2, y_of(0.243), (zd + zp) / 2, wb - 0.55, 0.12, zp - zd)), rot_col(A, ((wb + 0.55) / 2, y_of(0.243), (zd + zp) / 2, wb - 0.55, 0.12, zp - zd)), rot_col(A, ((1.62 - wb) / 2, y_of(0.24), zp + 0.45, 1.62 + wb, 0.1, 0.9))], made="wood", on=["SternPort", "SternStar"], spec=["burst", 6.0, 1100, [4, 3, 1]])
    # up to it, on both sides of the door
    st = []
    run = 3.3
    for k in range(11):
        st.append(bx(1.75, 2.65, y_of(0.245) + run * (10 - k) / 11, y_of(0.245) + run * (11 - k) / 11 + 0.03, zd + (zp - zd) * (k + 1) / 11 - 0.07, zd + (zp - zd) * (k + 1) / 11, OAK))
    st += [beam((x, y_of(0.245) + run, zd + 0.05), (x, y_of(0.245) + 0.05, zp - 0.1), 0.09, OLD3) for x in (1.75, 2.65)]
    moved(st, A)
    ang = math.atan2(zp - zd, run)
    M = A @ Matrix.Translation((2.2, y_of(0.245) + run / 2, (zd + zp) / 2 + 0.03)) @ Matrix.Rotation(-ang, 4, "X")
    a.part("Steps", st, col=[(M.translation.x, M.translation.y, M.translation.z, 0.95, math.hypot(zp - zd, run) + 0.1, 0.12, tuple(M.to_euler()))], made="wood", spec=["burst", 4.0, 120, [1, 4, 1]])
    # the wheel, and the mast that's still thinking about it
    wh = [cyl(0.07, 0.9, (0, y_of(0.17), zp + 0.4), OAK, verts=8), torus(0.5, 0.045, (0, y_of(0.17) - 0.12, zp + 0.95), OAK, rot=(R90, 0, 0)), torus(0.16, 0.05, (0, y_of(0.17) - 0.12, zp + 0.95), GOLD, rot=(R90, 0, 0))] + [beam((0, y_of(0.17) - 0.12, zp + 0.95), (0.7 * math.cos(rad(k * 45)), y_of(0.17) - 0.12, zp + 0.95 + 0.7 * math.sin(rad(k * 45))), 0.05, OAK) for k in range(8)]
    moved(wh, A)
    a.part("Wheel", wh, col=[rot_col(A, (0, y_of(0.17) - 0.05, zp + 0.7, 0.9, 0.3, 1.4))], made="wood", on=["Poop"], spec=["burst", 3.0, 60, [3, 1, 3]])
    ms = [cyl(0.36, 6.2, (0, y_of(0.36), 3.0), OLD2, r2=0.31, verts=14), torus(0.38, 0.06, (0, y_of(0.36), 2.4), BLACK), torus(0.37, 0.06, (0, y_of(0.36), 4.2), BLACK)] + [cone(0.12, 0.0, 0.7, (0.2 * math.cos(k * 1.3), y_of(0.36) + 0.2 * math.sin(k * 1.3), 6.3), OLD2, verts=5) for k in range(5)]
    moved(ms, A)
    a.part("Stump", ms, col=[rot_col(A, (0, y_of(0.36), 3.0, 0.62, 0.62, 6.2))], made="wood", spec=["topple", 7.0, 900])
    # the rest of it, over the side, with the crow's nest and what's left of the sail
    p0, p1 = Vector((1.2, y_of(0.36) + 1.5, 3.35)), Vector((13.6, y_of(0.36) + 5.2, 0.35))
    dd = p1 - p0
    fm = [tube([tuple(p0), tuple(p0 + dd * 0.5), tuple(p1)], 0.27, OLD2, n=12)]
    c = p0 + dd * 0.74
    fm += [cone(0.6, 0.85, 0.75, (c.x, c.y, c.z + 0.1), OAK, verts=14, rot=(0, rad(76), math.atan2(dd.y, dd.x)))]
    q = p0 + dd * 0.45
    side = Vector((-dd.y, dd.x, 0)).normalized()
    y0, y1 = q - side * 3.6 + Vector((0, 0, -0.9)), q + side * 3.4 + Vector((0, 0, 0.35))
    fm += [tube([tuple(y0), tuple(q + Vector((0, 0, 0.32))), tuple(y1)], 0.12, OAK, n=8)]
    alpha = math.asin((p0.z - p1.z) / dd.length)
    M = Matrix.Translation((p0 + p1) / 2) @ Matrix.Rotation(math.atan2(dd.y, dd.x), 4, "Z") @ Matrix.Rotation(alpha, 4, "Y")
    a.part("Mast", fm, col=[(M.translation.x, M.translation.y, M.translation.z, dd.length, 0.5, 0.5, tuple(M.to_euler())), (c.x, c.y, c.z, 0.9, 1.5, 1.5)], made="wood", spec=["shove", 6.0, 1500])
    # the sail hangs off the yard and lies on the sand
    n1, n2 = 14, 9
    v, f = [], []
    for i in range(n1 + 1):
        for j in range(n2 + 1):
            u, k = i / n1, j / n2
            b = y0.lerp(y1, u) + dd.normalized() * (k * 4.2)
            z = max(0.06 + 0.10 * math.sin(i * 1.3 + j * 0.9) + 0.08 * math.sin(j * 2.1), b.z * (1 - k) ** 1.6 + 0.12 * math.sin(i * 1.1 + j))
            v.append((b.x + 0.15 * math.sin(j * 1.7 + i), b.y + 0.12 * math.cos(i * 1.4), max(z, 0.05)))
    for i in range(n1):
        for j in range(n2):
            hole = (i in (3, 4) and j in (3, 4, 5)) or (i in (9, 10) and j in (1, 2)) or (j == n2 - 1 and i % 3 == 0) or (j >= n2 - 2 and i in (6, 7, 11))
            if not hole:
                f.append((i * (n2 + 1) + j, (i + 1) * (n2 + 1) + j, (i + 1) * (n2 + 1) + j + 1, i * (n2 + 1) + j + 1))
    s1 = raw(v, f, SAIL, "Sail", smooth=True, out=False)
    s2 = raw([(x, y, z - 0.012) for x, y, z in v], [g[::-1] for g in f], SAIL, "Sail2", smooth=True, out=False)
    a.part("Sail", [s1, s2], ghost=True, made="wood", on=["Mast"])
    # ---- the bow half, a few metres on, leaning the other way
    side_of(a, "BowPort", 0.56, 1.0, -1, B, rng, 0.56)
    side_of(a, "BowStar", 0.56, 1.0, 1, B, rng, 0.56)
    d = deckplate(0.565, 0.97, zd + 0.15, rng, hurt=0.565)
    d += [bx(-half(s) + 0.2, half(s) - 0.2, y_of(s) - 0.09, y_of(s) + 0.09, zd - 0.15, zd + 0.06, OLD3) for s in (0.61, 0.69, 0.77, 0.84)]
    moved(d, B)
    a.part("BowDeck", d, col=[rot_col(B, (0, y_of(0.68), zd + 0.07, BEAM * 0.86, LONG * 0.19, 0.16)), rot_col(B, (0, y_of(0.83), zd + 0.07, BEAM * 0.55, LONG * 0.12, 0.16))], made="wood", spec=["burst", 7.0, 1000, [4, 4, 1]])
    st = [beam((0, y_of(1.0) + 0.3, keel(1.0) - 0.3), (0, y_of(1.0) + 1.75, top(1.0) + 0.2), 0.3, OLD3), tube([(0, y_of(0.9), 3.4), (0, y_of(1.0) + 1.6, 4.5), (0, y_of(1.0) + 6.2, 6.0)], 0.2, OLD2, n=10)]
    # the figurehead: a duck, gilded. It was that or a mermaid, and there was a sale on
    f0 = Vector((0, y_of(1.0) + 2.35, 3.1))
    st += [ball(0.62, tuple(f0), GOLD, seg=20, rings=12), ball(0.4, tuple(f0 + Vector((0, 0.42, 0.72))), GOLD, seg=18, rings=10), cone(0.2, 0.05, 0.34, tuple(f0 + Vector((0, 0.95, 0.68))), RED, verts=12, rot=(-R90, 0, 0)), ball(0.07, tuple(f0 + Vector((-0.24, 0.68, 0.86))), INK, seg=8, rings=6), ball(0.07, tuple(f0 + Vector((0.24, 0.68, 0.86))), INK, seg=8, rings=6), cone(0.26, 0.02, 0.5, tuple(f0 + Vector((0, -0.65, 0.3))), GOLD, verts=10)]
    moved(st, B)
    ce = B @ Vector((0, y_of(1.0) + 2.35, 3.3))
    a.part("Stem", st, col=[(ce.x, ce.y, ce.z, 1.2, 1.5, 1.7), rot_col(B, (0, y_of(1.0) + 1.0, 1.0, 0.35, 1.4, 5.0))], made="wood", spec=["burst", 6.0, 700, [1, 3, 3]])
    # ---- the way in: a gangplank somebody's put there, boards all over the place
    q0, q1 = Vector((-7.4, y_of(0.42), -0.12)), A @ Vector((-3.05, y_of(0.42), zd + 0.05))
    dd = q1 - q0
    M = Matrix.Translation((q0 + q1) / 2) @ Matrix.Rotation(math.atan2(dd.y, dd.x), 4, "Z") @ Matrix.Rotation(-math.asin(dd.z / dd.length), 4, "Y")
    gp = [box((dd.length + 0.6, 0.42, 0.06), (0, y, 0), OAK if y else BOARDS, bevel=0.01) for y in (-0.44, 0.0, 0.44)] + [box((0.09, 1.34, 0.05), (-dd.length / 2 + 0.3 + k * 0.42, 0, 0.05), OLD2, bevel=0.0) for k in range(int(dd.length / 0.42))]
    moved(gp, M)
    a.part("Gangway", gp, col=[(M.translation.x, M.translation.y, M.translation.z, dd.length + 0.6, 1.3, 0.1, tuple(M.to_euler()))], made="wood", spec=["shove", 3.0, 80])
    db = []
    for k in range(16):
        x, y = rng.uniform(-5.0, 6.5), y_of(0.5) + rng.uniform(-1.6, 3.2)
        db.append(box((rng.uniform(1.0, 2.6), 0.3, 0.07), (x, y, rng.uniform(0.0, 0.14)), rng.choice([OLD, OLD2, OLD3]), bevel=0.005, segments=1, rot=(rng.uniform(-0.1, 0.1), rng.uniform(-0.14, 0.14), rng.uniform(0, 3.1))))
    a.part("Debris", db, ghost=True, made="wood")
    # what they were carrying: it says so on the crates
    for k, (x, y, r, z) in enumerate(((-1.4, y_of(0.33), 0.2, zd + 0.42), (-1.2, y_of(0.33) - 1.0, -0.15, zd + 0.42), (4.9, y_of(0.52), 0.5, 0.36), (-4.6, y_of(0.58), 1.1, 0.34))):
        o = [box((0.9, 0.9, 0.84), (0, 0, 0), BOARDS, bevel=0.02, segments=1)] + [box((0.96, 0.96, 0.1), (0, 0, h), OAK, bevel=0.01, segments=1) for h in (-0.36, 0.36)] + [words("FRAGILE", (0, s * 0.462, -0.06), 0.2, RED, face=(0, s)) for s in (-1, 1)]
        M = (A if k < 2 else Matrix.Identity(4)) @ Matrix.Translation((x, y, z)) @ Matrix.Rotation(r, 4, "Z")
        moved(o, M)
        a.part("Crate%d" % k, o, col=[(M.translation.x, M.translation.y, M.translation.z, 0.92, 0.92, 0.86, tuple(M.to_euler()))], made="wood", on=["Deck"] if k < 2 else None, spec=["burst", 2.5, 60, [2, 2, 2]])
    # the flag's a sofa, crossed bones and all
    fl = [cyl(0.05, 3.2, (-2.2, y_of(0.015), 6.6), OLD3, verts=6), bx(-2.18, -0.2, y_of(0.015) - 0.012, y_of(0.015) + 0.012, 6.9, 8.1, F("#15171B", 0.9))]
    for s in (-1, 1):
        y = y_of(0.015) + s * 0.016
        fl += [bx(-1.65, -0.75, y - 0.004, y + 0.004, 7.45, 7.6, BONE), bx(-1.6, -0.8, y - 0.004, y + 0.004, 7.6, 7.85, BONE), bx(-1.78, -1.62, y - 0.004, y + 0.004, 7.45, 7.75, BONE), bx(-0.78, -0.62, y - 0.004, y + 0.004, 7.45, 7.75, BONE), beam((-1.7, y, 7.05), (-0.7, y, 7.38), 0.05, BONE), beam((-1.7, y, 7.38), (-0.7, y, 7.05), 0.05, BONE)]
    moved(fl, A)
    a.part("Flag", fl, ghost=True, on=["Transom"], made="wood")

    def sp(n, M, x, y, z, d=(0, 1)):
        p = M @ Vector((x, y, z))
        a.spot(n, p.x, p.y, p.z, d)
    sp("p:treasure_chest", A, 1.6, y_of(0.07), zd + 0.05, (0, 1))
    sp("p:globe", A, -1.9, y_of(0.05), zd + 0.05, (0, 1))
    sp("p:armchair", A, 0.0, y_of(0.09), zd + 0.05, (0, 1))
    sp("p:lobster_pot", B, 0.4, y_of(0.66), zd + 0.3, (0, 1))
    a.spot("p:old_boot", 5.8, y_of(0.60), 0.05, (1, 0))
    a.spot("p:campfire", -8.6, 1.2, 0.0, (0, 1))
    a.spot("p:log_seat", -10.2, 1.2, 0.0, (1, 0))
    a.spot("p:suitcase", -8.4, 3.6, 0.0, (1, 0))
    a.spot("p:suitcase", -7.9, 4.0, 0.0, (0.4, 1))
    a.spot("p:lamp", -10.4, 3.0, 0.0, (0, 1))
    a.spot("castaway", -9.6, 3.2, 0.0, (-1, -0.2))
    a.spot("who:ped_tourist|ped_student:film", -8.5, -7.0, 0.0, (1, 0.3))
    a.light(-8.6, 1.2, 0.8, "#FF9A4A", 1.6, 9.0, night=True)
    ca = A @ Vector((0, y_of(0.12), zp - 0.5))
    a.light(ca.x, ca.y, ca.z, "#FFCF8A", 1.1, 6.0)
    a.save()


def hd_seals():
    """Three of them on a rock. They pay no rent."""
    a = Arch("hd_seals")
    r = random.Random(9)
    o = [box((r.uniform(1.4, 2.4), r.uniform(1.2, 2.0), r.uniform(1.6, 2.4)), (x, y, z), MOSSY, bevel=0.35, segments=2, rot=(r.uniform(-0.2, 0.2), r.uniform(-0.2, 0.2), r.uniform(0, 3))) for x, y, z in ((0, 0, -0.75), (1.4, 0.5, -0.95), (-1.5, 0.3, -0.9), (0.3, -1.2, -1.0), (0.2, 1.4, -1.05))]
    a.part("Rock", o, col=[(0, 0.1, -0.9, 4.2, 3.4, 2.0)], fixed=True)
    for k, (x, y, z, d, m) in enumerate(((0.1, 0.1, 0.28, 20, F("#7F8791", 0.35)), (1.5, 0.6, 0.0, 130, F("#A99C88", 0.35)), (-1.5, 0.2, 0.05, -70, F("#5E666F", 0.35)))):
        o = []
        path = [(0, -0.95, 0.12), (0, -0.55, 0.2), (0, 0.0, 0.32), (0, 0.42, 0.45), (0, 0.62, 0.75), (0, 0.7, 0.98)]
        for (p, q), (r0, r1) in zip(zip(path, path[1:]), ((0.10, 0.22), (0.22, 0.33), (0.33, 0.30), (0.30, 0.22), (0.22, 0.2))):
            for t in [q_ / 7 for q_ in range(7)]:
                o.append(ball(r0 + (r1 - r0) * t, tuple(p[i] + (q[i] - p[i]) * t for i in range(3)), m, seg=12, rings=8))
        o += [ball(0.21, (0, 0.74, 1.02), m, seg=14, rings=9), ball(0.12, (0, 0.92, 0.97), CREAM, seg=10, rings=7), ball(0.045, (0, 1.03, 1.01), INK, seg=8, rings=5), ball(0.04, (-0.1, 0.89, 1.1), INK, seg=7, rings=5), ball(0.04, (0.1, 0.89, 1.1), INK, seg=7, rings=5)]
        for s in (-1, 1):
            o += [beam((s * 0.26, 0.3, 0.3), (s * 0.58, 0.42, 0.04), 0.13, m), beam((s * 0.03, -0.95, 0.12), (s * 0.24, -1.28, 0.1), 0.12, m), beam((s * 0.05, 0.98, 0.98), (s * 0.24, 1.0, 1.0), 0.012, WHITE)]
        moved(o, Matrix.Translation((x, y, z)) @ Matrix.Rotation(rad(d), 4, "Z"))
        a.part("Seal%d" % k, o, ghost=True, made="wood", on=["Rock"])
    a.save()


def finger(name, boards):
    a = Arch(name)
    o = [cyl(0.09, 2.9, (0, 0, 1.2), TAR, verts=8), cone(0.13, 0.0, 0.16, (0, 0, 2.72), TAR, verts=8)]
    for i, (s, side, m) in enumerate(boards):
        z = 2.35 - i * 0.36
        long = 0.42 + 0.155 * len(s)
        x0, x1 = (0.0, long) if side > 0 else (-long, 0.0)
        tip = x1 + 0.2 if side > 0 else x0 - 0.2
        pts = [(x0, z - 0.14), (x1, z - 0.14), (tip, z), (x1, z + 0.14), (x0, z + 0.14)] if side > 0 else [(x1, z - 0.14), (x1, z + 0.14), (x0, z + 0.14), (tip, z), (x0, z - 0.14)]
        o.append(prism(pts, "y", 0.09, 0.13, m, "Board"))
        o += [words(s, ((x0 + x1) / 2 + side * 0.06, 0.135, z - 0.07), 0.2, INK), words(s, ((x0 + x1) / 2 + side * 0.06, 0.085, z - 0.07), 0.2, INK, face=(0, -1))]
    a.part("Post", o, col=[(0, 0, 1.2, 0.2, 0.2, 2.8)], made="wood", spec=["topple", 2.5, 40])
    a.save()


def hd_sign_a():
    finger("hd_sign_a", [("STOOLHENGE", 1, CREAM), ("BAR STOOL (REGULAR)", -1, SUN)])


def hd_sign_b():
    finger("hd_sign_b", [("FOGHORN", 1, CREAM), ("WHAT?", 1, SUN), ("PEACE & QUIET", -1, CREAM)])


def hd_sign_c():
    finger("hd_sign_c", [("THE UNINSURED", 1, CREAM), ("FINDERS KEEPERS", 1, SUN), ("INSURANCE", -1, CREAM)])


def hd_cot_f():
    def more(a, w):
        a.spot("sit:ped_grandpa:coffee|sit:0.47", 2.0, 3.6, 0.0, (0, 1))
        a.spot("p:lobster_pot", -1.6, 3.5, 0.0, (0, 1))
        a.spot("p:lobster_pot", -2.6, 3.6, 0.0, (0.2, 1))
    cottage("hd_cot_f", T("plaster", 2.0, "#F6F1E4", grime=0.35), SLATE, WHITE, F("#24507E", 0.5), "BUOY OH BUOY", dorm=True, lean=T("planks", 2.0, "#7FA3B8", grime=0.5), seed=21, who="ped_granny", extra=more)


def hd_cot_g():
    def more(a, w):
        a.spot("who:ped_jogger:lean", -1.7, 3.6, 0.0, (0, 1))
        a.spot("p:umbrella_stand", 1.2, 3.2, 0.0, (0, 1))
    cottage("hd_cot_g", T("plaster", 2.0, "#BFD9A6", grime=0.35), THATCH, WHITE, F("#B8392E", 0.5), "KNOT FOR SALE", seed=24, who="ped_biker", extra=more)


def hd_cot_h():
    def more(a, w):
        a.spot("sit:ped_teacher:sit:0.47", 2.5, 3.6, 0.0, (0, 1))
        a.spot("p:flamingo", -4.6, 6.6, 0.0, (0, 1))
        a.spot("p:flamingo", 4.6, 6.6, 0.0, (0, 1))
    cottage("hd_cot_h", T("plaster", 2.0, "#F4C27C", grime=0.35), SLATE, WHITE, F("#2AA79B", 0.5), "SHORE THING", seed=27, who="ped_lady", extra=more)


def hd_cot_i():
    def more(a, w):
        a.spot("who:ped_fisher:work", 3.6, 6.4, 0.0, (0, -1))
        a.spot("p:cod", 1.6, 3.4, 0.0, (1, 0))
    cottage("hd_cot_i", ROCK, THATCH, WHITE, F("#C8352E", 0.5), "THE PLAICE TO BE", lean=T("planks", 2.0, "#B98A72", grime=0.5), seed=30, who="ped_grandpa", extra=more)


ALL = {f.__name__: f for f in (hd_cot_a, hd_cot_b, hd_cot_c, hd_cot_d, hd_cot_e, hd_stools, hd_horn, hd_wreck, hd_seals, hd_sign_a, hd_sign_b, hd_sign_c, hd_cot_f, hd_cot_g, hd_cot_h, hd_cot_i)}

if __name__ == "__main__":
    main(ALL)
