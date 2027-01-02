"""CRATE ISLAND'S DOCKS: Box Town, where people live in containers (and one hotel does); the terminal with its gantry crane
and its reach stacker; the Biggest Crate in the World and what's in it; the Claw, which is a claw machine of the size
that suits movers; the Forklift Academy, with the hole in its wall; and two hundred thousand ducks. See arch_kit.py. Where all of it
stands, and how the Claw works: godot/scripts/crates.gd.

    cd pivot-game/tools; ONLY=cr_big blender -b --python make_crates.py
"""
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from arch_kit import *  # noqa: E402,F401,F403
from make_country import (CHROME, CONC, DARK, INK, STEEL, WHITE, YEL)  # noqa: E402,F401
from make_hills import BLACK, WARM  # noqa: E402,F401
from make_market import CARD, CREAM, GOLD, OLDWOOD, WOOD, ball, cone, hue, moved, round_box  # noqa: E402,F401
from make_park import slope  # noqa: E402
from make_piers import tyre  # noqa: E402
from make_shore import BLUE, RED, SUN, TEAL  # noqa: E402,F401

LONG, WIDE, HIGH = 6.1, 2.44, 2.6            # a container
PINE = T("siding", 1.9, "#E6BE84", grime=0.5)
PINE2 = T("cardboard", 1.3, "#FFE7BE", grime=0.4)
STRAW = T("thatch", 1.6, "#E8CF8E", grime=0.2)
LINING = T("plaster", 2.0, "#F0E9DA", grime=0.2)
BOARDS = T("wood", 1.4, "#C79C6A", grime=0.3)
RUBBER = F("#23262B", 0.85)
CRANE = F("#F2B21C", 0.5, 0.2)
CLAWRED = F("#D8433B", 0.4, 0.1)
BULB = L("#FFD08A", 3.0, "#FFF3DA")
NEON = L("#FF5C8A", 3.0, "#FF8FB0")
NEON2 = L("#66E0FF", 2.6, "#A6ECFF")
OUTER = dict(red="#C8402F", blue="#2F6FA8", teal="#2E8C86", yellow="#E0A526", green="#4B8B54", white="#E4E0D6", pink="#E58FA8", navy="#2B4560")


def tin(col):
    return T("metal", 1.2, OUTER.get(col, col), grime=0.7)


def corr(u0, u1, z0, z1, m, holes=(), pitch=0.29, deep=0.05, back=0.05):
    """A sheet of a container's side, standing along x with its ribs towards +y: solid, flat behind. `holes`: (u0, u1, z0, z1)
    of windows and doors."""
    out = []
    us = sorted({u0, u1} | {h[0] for h in holes} | {h[1] for h in holes})
    for a, b in zip(us, us[1:]):
        mid = (a + b) / 2
        gaps = sorted((h[2], h[3]) for h in holes if h[0] < mid < h[1])
        z = z0
        runs = []
        for g0, g1 in gaps:
            if g0 > z + 0.01:
                runs.append((z, g0))
            z = g1
        if z < z1 - 0.01:
            runs.append((z, z1))
        n = max(1, int(round((b - a) / pitch)))
        t = (b - a) / n
        pts = [(a, 0.0)]
        for i in range(n):
            x = a + t * i
            pts += [(x + t * 0.30, 0.0), (x + t * 0.45, deep), (x + t * 0.80, deep), (x + t * 0.95, 0.0)]
        pts += [(b, 0.0), (b, -back), (a, -back)]
        k = len(pts)
        for lo, hi in runs:
            v = [(x, y, lo) for x, y in pts] + [(x, y, hi) for x, y in pts]
            out.append(raw(v, [(i, (i + 1) % k, k + (i + 1) % k, k + i) for i in range(k)] + [tuple(range(k - 1, -1, -1)), tuple(range(k, 2 * k))], m, "Corr"))
    return out


def turn(q, deg=0.0, at=(0, 0, 0)):
    return moved(q, Matrix.Translation(at) @ Matrix.Rotation(rad(deg), 4, "Z"))


def boxed(cols, deg=0.0, at=(0, 0, 0)):
    """The solid boxes of something that was turned (by quarters, or by anything)."""
    out = []
    c, s = math.cos(rad(deg)), math.sin(rad(deg))
    for b in cols:
        out.append((at[0] + c * b[0] - s * b[1], at[1] + s * b[0] + c * b[1], at[2] + b[2], b[3], b[4], b[5], (0, 0, rad(deg))))
    return out


def skeleton(m, dark=None):
    """The posts, the rails and the corner castings of a container, its middle at the origin, its bottom at z = 0."""
    dark = dark or F("#3A3F46", 0.6, 0.4)
    o = []
    x, y = LONG / 2, WIDE / 2
    for sx in (-1, 1):
        for sy in (-1, 1):
            o.append(bx(min(sx * x, sx * (x - 0.14)), max(sx * x, sx * (x - 0.14)), min(sy * y, sy * (y - 0.14)), max(sy * y, sy * (y - 0.14)), 0.12, HIGH - 0.12, m))
            for z in (0.0, HIGH - 0.12):
                o.append(bx(min(sx * (x + 0.012), sx * (x - 0.18)), max(sx * (x + 0.012), sx * (x - 0.18)), min(sy * (y + 0.012), sy * (y - 0.17)), max(sy * (y + 0.012), sy * (y - 0.17)), z, z + 0.12, dark))
    for sy in (-1, 1):
        for z0, z1 in ((0.0, 0.14), (HIGH - 0.10, HIGH)):
            o.append(bx(-x + 0.18, x - 0.18, min(sy * y, sy * (y - 0.1)), max(sy * y, sy * (y - 0.1)), z0, z1, m))
    for sx in (-1, 1):
        for z0, z1 in ((0.0, 0.14), (HIGH - 0.10, HIGH)):
            o.append(bx(min(sx * x, sx * (x - 0.1)), max(sx * x, sx * (x - 0.1)), -y + 0.17, y - 0.17, z0, z1, m))
    return o


def doors(m, wide_open=0.0):
    """The two doors at the +x end, with their rods and handles; `wide_open` degrees."""
    out = []
    for s in (-1, 1):
        y1 = WIDE / 2 - 0.14
        q = [bx(-0.05, 0.0, -y1, 0.0, 0.14, HIGH - 0.10, m)]
        for z in (0.55, 1.05, 1.55, 2.05):
            q.append(bx(0.0, 0.03, -y1 + 0.08, -0.08, z - 0.13, z + 0.13, m))
        for u in (0.3, 0.78):
            q.append(cyl(0.022, HIGH - 0.3, (0.075, -y1 * u, HIGH / 2 + 0.02), STEEL, verts=6))
            q.append(bx(0.06, 0.11, -y1 * u - 0.02, -y1 * u + 0.34 * (1 if u < 0.5 else -1), 1.08, 1.13, STEEL))
            for z in (0.24, HIGH - 0.2):
                q.append(bx(0.03, 0.11, -y1 * u - 0.05, -y1 * u + 0.05, z - 0.05, z + 0.05, STEEL))
        # (hinged at y = -y1: open it the one way, mirror it for the other)
        M = Matrix.Translation((LONG / 2, 0, 0)) @ Matrix.Diagonal((1, -s, 1, 1)) @ Matrix.Translation((0, -y1, 0)) @ Matrix.Rotation(rad(-wide_open), 4, "Z") @ Matrix.Translation((0, y1, 0))
        q = moved(q, M)
        if s > 0:
            for b in q:
                b.data.flip_normals()
        out += q
    return out


def unit(a, tag, col, front="glass", at=(0, 0, 0), deg=0.0, on=None, inside=None, sign=None, ends=("shut", "shut"), kg=260):
    """A container somebody does something in: its floor, back, ends, front (+y) and roof are parts of their own. `front`: "glass", "door",
    "counter", "open"; `ends`: (-x, +x) "shut", "window" or "open"."""
    m = tin(col)
    x, y = LONG / 2, WIDE / 2
    F_ = lambda q: turn(q, deg, at)
    C_ = lambda q: boxed(q, deg, at)
    inn = inside or LINING
    a.part(tag + "Floor", F_([bx(-x + 0.1, x - 0.1, -y + 0.1, y - 0.1, 0.05, 0.16, BOARDS)] + skeleton(m)),
           col=C_([(0, 0, 0.08, LONG, WIDE, 0.16)] + [(sx * (x - 0.07), sy * (y - 0.07), HIGH / 2, 0.14, 0.14, HIGH) for sx in (-1, 1) for sy in (-1, 1)]), made="metal", on=on, spec=["shove", 7.0, 1400])
    base = [tag + "Floor"]

    def sheet(n, holes, extra, cols, how=None):
        q = corr(-x + 0.14, x - 0.14, 0.14, HIGH - 0.1, m, holes)
        return q + extra, cols
    # the back
    a.part(tag + "Back", F_(moved(corr(-x + 0.14, x - 0.14, 0.14, HIGH - 0.1, m) + [bx(-x + 0.14, x - 0.14, -0.09, -0.052, 0.16, HIGH - 0.12, inn)], Matrix.Translation((0, -y + 0.05, 0)) @ Matrix.Rotation(math.pi, 4, "Z"))),
           col=C_([(0, -y + 0.09, HIGH / 2, LONG - 0.28, 0.09, HIGH - 0.24)]), made="metal", on=base, spec=["burst", 5.0, kg, [4, 1, 2]])
    # the ends
    for s, how, n in ((-1, ends[0], "West"), (1, ends[1], "East")):
        if how == "open":
            continue
        ho = [(-0.62, 0.62, 0.95, 2.0)] if how == "window" else []
        q = corr(-y + 0.14, y - 0.14, 0.14, HIGH - 0.1, m, ho)
        if how == "window":
            q += frame("x", -0.02, -0.62, 0.62, 0.95, 2.0, WHITE, w=0.07, deep=0.14, bars_u=1)
            q += [bx(-0.7, 0.7, 0.03, 0.18, 0.88, 0.95, WHITE)]
        else:
            q += [bx(-y + 0.14, y - 0.14, -0.09, -0.052, 0.16, HIGH - 0.12, inn)]
        a.part(tag + n, F_(moved(q, Matrix.Translation((s * (x - 0.05), 0, 0)) @ Matrix.Rotation(-s * math.pi / 2, 4, "Z"))),
               col=C_([(s * (x - 0.09), 0, HIGH / 2, 0.09, WIDE - 0.28, HIGH - 0.24)]), made="metal", on=base, spec=["burst", 5.0, kg * 0.4, [1, 2, 2]])
    # the front
    U = x - 0.14
    q, cols = [], []
    if front == "glass":
        ho = [(-2.35, 0.85, 0.35, 2.3), (1.25, 2.2, 0.16, 2.3)]
        q = corr(-U, U, 0.14, HIGH - 0.1, m, ho) + frame("x", -0.02, -2.35, 0.85, 0.35, 2.3, WHITE, w=0.08, deep=0.14, bars_u=2)
        q += [bx(1.25, 1.33, -0.09, 0.05, 0.16, 2.3, WHITE), bx(2.12, 2.2, -0.09, 0.05, 0.16, 2.3, WHITE), bx(1.33, 2.12, -0.09, 0.05, 2.22, 2.3, WHITE)]
        cols = [(-2.63, 0, HIGH / 2, 0.56, 0.1, HIGH - 0.2), (-0.75, 0, HIGH / 2, 3.2, 0.1, HIGH - 0.2), (1.05, 0, HIGH / 2, 0.4, 0.1, HIGH - 0.2), (2.55, 0, HIGH / 2, 0.7, 0.1, HIGH - 0.2), (1.72, 0, 2.4, 0.94, 0.1, 0.2)]
    elif front == "door":
        ho = [(-2.3, -0.9, 1.0, 2.05), (0.6, 1.55, 0.16, 2.25)]
        q = corr(-U, U, 0.14, HIGH - 0.1, m, ho) + frame("x", -0.02, -2.3, -0.9, 1.0, 2.05, WHITE, w=0.07, deep=0.14, bars_u=1, bars_z=1) + [bx(-2.4, -0.8, 0.04, 0.24, 0.92, 1.0, WHITE)]
        q += [bx(0.6, 0.68, -0.09, 0.05, 0.16, 2.25, WHITE), bx(1.47, 1.55, -0.09, 0.05, 0.16, 2.25, WHITE), bx(0.68, 1.47, -0.09, 0.05, 2.17, 2.25, WHITE)]
        # (a flower box, and the machine that hums)
        q += [bx(-2.35, -0.85, 0.05, 0.3, 0.7, 0.9, WOOD)] + [ball(0.09, (-2.25 + i * 0.18, 0.18, 0.94 + 0.03 * (i % 2)), hue([4, 0, 2][i % 3]), seg=6, rings=4) for i in range(8)]
        cols = [(-2.6, 0, HIGH / 2, 0.6, 0.1, HIGH - 0.2), (-1.6, 0, 0.6, 1.4, 0.1, 0.9), (-1.6, 0, 2.27, 1.4, 0.1, 0.44), (-1.6, 0, 1.5, 1.4, 0.04, 1.05), (-0.15, 0, HIGH / 2, 1.5, 0.1, HIGH - 0.2), (2.23, 0, HIGH / 2, 1.36, 0.1, HIGH - 0.2), (1.07, 0, 2.38, 0.94, 0.1, 0.24)]
    elif front == "counter":
        ho = [(-2.45, 1.35, 1.08, 2.3), (1.75, 2.6, 0.16, 2.3)]
        q = corr(-U, U, 0.14, HIGH - 0.1, m, ho)
        q += [bx(-2.5, 1.4, -0.35, 0.42, 1.04, 1.1, BOARDS), bx(1.75, 1.82, -0.09, 0.05, 0.16, 2.3, WHITE), bx(2.53, 2.6, -0.09, 0.05, 0.16, 2.3, WHITE)]
        # the hatch, propped up over it
        q += [bx(-2.45, 1.35, 0.0, 0.05, 0.0, 1.22, m)]
        moved(q[-1:], Matrix.Translation((0, 0.03, 2.32)) @ Matrix.Rotation(rad(-82), 4, "X"))
        for u in (-2.4, 1.3):
            q.append(beam((u, 0.03, 1.5), (u, 1.05, 2.42), 0.035, STEEL))
        cols = [(-2.68, 0, HIGH / 2, 0.46, 0.1, HIGH - 0.2), (-0.55, 0, 0.6, 3.8, 0.1, 0.92), (-0.55, 0.03, 1.07, 3.9, 0.77, 0.06), (-0.55, 0, 2.4, 3.8, 0.1, 0.2), (1.55, 0, HIGH / 2, 0.4, 0.1, HIGH - 0.2), (2.75, 0, HIGH / 2, 0.3, 0.1, HIGH - 0.2), (-0.55, 0.62, 2.4, 3.8, 1.1, 0.06)]
    if q:
        a.part(tag + "Front", F_(moved(q, Matrix.Translation((0, y - 0.05, 0)))), col=C_([(b[0], b[1] + y - 0.05) + b[2:] for b in cols]), made="metal", on=base, spec=["burst", 5.0, kg, [4, 1, 2]])
    # the roof
    walls = [tag + n for n, how in (("Back", 1), ("West", ends[0] != "open"), ("East", ends[1] != "open"), ("Front", bool(q))) if how]
    a.part(tag + "Roof", F_([bx(-x + 0.1, x - 0.1, -y + 0.1, y - 0.1, HIGH - 0.06, HIGH - 0.02, m), bx(-x + 0.14, x - 0.14, -y + 0.14, y - 0.14, HIGH - 0.09, HIGH - 0.062, inn)]),
           col=C_([(0, 0, HIGH - 0.05, LONG, WIDE, 0.1)]), made="metal", on=walls, spec=["fall", 3.0, kg])
    # a lamp in it
    lamp = moved([cyl(0.13, 0.05, (0, 0, HIGH - 0.13), WARM, verts=12)], Matrix.Identity(4))
    a.part(tag + "Lamp", F_(lamp), made="glass", ghost=True, on=[tag + "Roof"])
    c = Matrix.Translation(at) @ Matrix.Rotation(rad(deg), 4, "Z") @ Vector((0, 0, 1.9))
    a.light(c.x, c.y, c.z, "#FFDFAE", 1.1, 4.5, night=True)
    if sign:
        s, size, sm = sign
        q = [words(s, (0, 0, 0), size, sm, extrude=0.012)]
        bpy.context.view_layer.update()
        half = max(abs((q[0].matrix_world @ v.co).x) for v in q[0].data.vertices) + size * 0.45
        q += [bx(-half, half, -0.09, -0.02, -size * 0.72, size * 0.72, F("#1E2A3A", 0.6)), bx(-half - 0.05, half + 0.05, -0.11, -0.09, -size * 0.72 - 0.05, size * 0.72 + 0.05, m)] + [beam((s_ * half * 0.8, -0.1, size * 0.4), (s_ * half * 0.8, -0.1 - size * 0.8, -size * 0.78), 0.035, STEEL) for s_ in (-1, 1)]
        z_ = HIGH + size * 0.78
        a.part(tag + "Name", F_(moved(q, Matrix.Translation((0, y - 0.05, z_)))), col=C_([(0, y - 0.1, z_, 2 * half, 0.1, size * 1.44)]), made="metal", on=[tag + "Roof"], spec=["fall", 2.5, 25])


def spot(a, name, x, y, z=0.0, face=(0, 1), at=(0, 0, 0), deg=0.0):
    c, s = math.cos(rad(deg)), math.sin(rad(deg))
    a.spot(name, at[0] + c * x - s * y, at[1] + s * x + c * y, at[2] + z, (c * face[0] - s * face[1], s * face[0] + c * face[1]))


def deck(a, name, x0, x1, y0, y1, h=0.16, m=BOARDS):
    n = max(2, int(round((y1 - y0) / 0.3)))
    t = (y1 - y0) / n
    a.part(name, [bx(x0, x1, y0 + t * i + 0.012, y0 + t * (i + 1) - 0.012, h - 0.04, h, m) for i in range(n)] + [bx(x + 0.1, x + 0.2, y0, y1, 0.0, h - 0.04, OLDWOOD) for x in (x0, (x0 + x1) / 2, x1 - 0.3)],
           col=[((x0 + x1) / 2, (y0 + y1) / 2, h / 2, x1 - x0, y1 - y0, h)], made="wood", spec=["burst", 6.0, 220, [4, 2, 1]])


def stairs(a, name, x0, x1, y0, y1, z, on=None, m=STEEL):
    """An outside staircase along x or y: up from (x0, y0) at the ground side to height z at the other. Along x: x0 -> x1, `y0`..`y1` its width."""
    n = max(3, int(round(z / 0.2)))
    o = []
    run = (x1 - x0) / n
    for i in range(n):
        o.append(bx(min(x0 + run * i, x0 + run * (i + 1.15)), max(x0 + run * i, x0 + run * (i + 1.15)), y0 + 0.05, y1 - 0.05, z * (i + 1) / n - 0.04, z * (i + 1) / n, m))
    for y in (y0, y1 - 0.05):
        o.append(raw([(x0, y, 0.0), (x0 + run, y, 0.0), (x1, y, z - 0.22), (x1, y, z), (x0, y, 0.16), (x0, y + 0.05, 0.0), (x0 + run, y + 0.05, 0.0), (x1, y + 0.05, z - 0.22), (x1, y + 0.05, z), (x0, y + 0.05, 0.16)],
                     [(0, 1, 2, 3, 4), (9, 8, 7, 6, 5), (0, 5, 6, 1), (1, 6, 7, 2), (2, 7, 8, 3), (3, 8, 9, 4), (4, 9, 5, 0)], m, "Cheek"))
        o += [tube([(x0, y + 0.025, 1.0), (x1, y + 0.025, z + 0.95)], 0.022, YEL, n=6)] + [cyl(0.018, 0.95, (x0 + (x1 - x0) * k, y + 0.025, z * k + 0.48), YEL, verts=6) for k in (0.02, 0.5, 0.98)]
    w = raw([(x0, y0, 0.0), (x0, y1, 0.0), (x1, y1, z), (x1, y0, z)], [(0, 1, 2, 3)], m, "Slope", out=False)
    if w.data.polygons[0].normal.z < 0:
        w.data.flip_normals()
    a.part(name, o, walk=[w], col=[((x0 + x1) / 2, y + 0.02, z / 2 + 0.55, abs(x1 - x0) * 0.98, 0.04, 0.05) for y in (y0,)], made="metal", on=on, spec=["shove", 6.0, 240])


def parasol(a, name, x, y, z, m, m2, r=1.25, on=None):
    o = [cyl(0.03, 2.3, (x, y, z + 1.15), WOOD, verts=8), cyl(0.24, 0.07, (x, y, z + 0.035), CONC, verts=14)]
    k = 8
    for i in range(k):
        t0, t1 = i * 2 * math.pi / k, (i + 1) * 2 * math.pi / k
        p, q = (x + r * math.cos(t0), y + r * math.sin(t0), z + 2.05), (x + r * math.cos(t1), y + r * math.sin(t1), z + 2.05)
        top = (x, y, z + 2.42)
        lo = [(v[0], v[1], v[2] - 0.03) for v in (p, q, top)]
        o.append(raw([p, q, top] + lo, [(0, 1, 2), (5, 4, 3), (0, 3, 4, 1), (1, 4, 5, 2), (2, 5, 3, 0)], m if i % 2 else m2, "Cloth"))
    a.part(name, o, col=[(x, y, z + 1.15, 0.1, 0.1, 2.3), (x, y, z + 2.2, r * 1.5, r * 1.5, 0.3)], made="wood", on=on, spec=["topple", 2.0, 18])


# ------------------------------------------------------------------ Box Town

def cr_home_a():
    """Seven by three. The windows were extra."""
    a = Arch("cr_home_a")
    unit(a, "A", "yellow", "glass", (0, -1.0, 0), ends=("window", "shut"))
    deck(a, "Deck", -3.05, 3.05, 0.25, 3.0)
    a.part("Label", [bx(2.3, 2.95, 0.225, 0.25, 1.25, 1.95, CREAM)] + [words(s, (2.62, 0.254, z), k, INK) for s, z, k in (("7", 1.8, 0.2), ("STUDIO", 1.62, 0.12), ("NOW WITH", 1.49, 0.085), ("WINDOWS", 1.4, 0.1), ("$1,900/mo", 1.3, 0.1))], ghost=True, made="metal", on=["AFront"])
    a.spot("p:bed_single", -2.1, -1.35, 0.17, (0, 1))
    a.spot("p:lava_lamp", -0.95, -1.75, 0.17, (0, 1))
    a.spot("p:armchair", 0.35, -1.6, 0.17, (0, 1))
    a.spot("p:bookshelf", 2.35, -1.85, 0.17, (0, 1))
    a.spot("p:cafe_table", -1.6, 1.7, 0.17, (0, 1))
    a.spot("p:cafe_chair", -2.5, 1.7, 0.17, (1, 0))
    a.spot("p:plant", 2.7, 0.7, 0.17, (0, 1))
    a.spot("p:plant", -2.75, 0.6, 0.17, (0, 1))
    a.spot("sit:ped_student:phone:0.46", -2.5, 1.7, 0.17, (1, 0))
    a.save()


def cr_home_b():
    """Two of them, one across the other: the upstairs neighbours have a terrace, the downstairs ones have the neighbours."""
    a = Arch("cr_home_b")
    unit(a, "A", "teal", "door", (0, -1.0, 0), ends=("shut", "window"))
    unit(a, "B", "red", "glass", (1.84, -0.0, HIGH), deg=-90.0, on=["AFloor", "ARoof", "ABack"], ends=("shut", "window"))
    z = HIGH
    # (what hangs over stands on two posts)
    a.part("Props", [cyl(0.07, z, (x, 2.75, z / 2), STEEL, verts=10) for x in (0.8, 2.9)] + [bx(0.6, 3.1, 2.65, 2.85, z - 0.12, z, STEEL)], col=[(x, 2.75, z / 2, 0.14, 0.14, z) for x in (0.8, 2.9)], made="metal", spec=["shove", 5.0, 90])
    # the terrace, on the first one's roof
    a.part("Terrace", [bx(-3.05, 0.6, -2.2, 0.2, z, z + 0.06, BOARDS)], col=[(-1.2, -1.0, z + 0.03, 3.65, 2.4, 0.06)], made="wood", on=["ARoof"])
    a.part("Rail", bars([(-3.0, 0.16, z + 0.06), (0.55, 0.16, z + 0.06)], 0.02, 1.0, YEL) + bars([(-3.0, -2.16, z + 0.06), (0.55, -2.16, z + 0.06)], 0.02, 1.0, YEL),
           col=[(-1.2, 0.16, z + 0.55, 3.6, 0.05, 1.0), (-1.2, -2.16, z + 0.55, 3.6, 0.05, 1.0)], made="metal", on=["Terrace"], spec=["burst", 3.0, 30, [3, 1, 1]])
    stairs(a, "Stairs", -7.4, -3.05, -1.7, -0.5, z + 0.06)
    parasol(a, "Parasol", -1.7, -1.35, z + 0.06, RED, CREAM, 1.05, on=["Terrace"])
    a.part("Card", [bx(-2.2, 0.5, 0.31, 0.34, 2.28, 2.52, CREAM), words("NO. 12 · UP: NO. 12 AND A HALF", (-0.85, 0.345, 2.4), 0.135, INK)], ghost=True, made="metal", on=["AFront"])
    for x, y, f in ((-2.35, -1.35, (1, 0)), (-1.05, -1.35, (-1, 0))):
        a.spot("p:cafe_chair", x, y, z + 0.07, f)
    a.spot("sit:ped_jogger:sip:0.46", -2.35, -1.35, z + 0.07, (1, 0))
    a.spot("sit:ped_punk:along:0.46", -1.05, -1.35, z + 0.07, (-1, 0))
    a.spot("p:couch", -1.8, -1.55, 0.17, (0, 1))
    a.spot("p:crt_tv", -0.2, -1.8, 0.17, (0, 1))
    a.spot("p:washing_machine", 2.4, -1.8, 0.17, (0, 1))
    a.spot("p:bed", 1.75, -1.9, z + 0.17, (0, 1))
    a.spot("p:drum_kit", 1.7, 1.6, z + 0.17, (0, 1))
    a.save()


def cr_hotel():
    """HOTEL CARTON: six rooms, all of them with a view of the other five."""
    a = Arch("cr_hotel")
    cols = [["navy", "pink"], ["white", "teal"], ["yellow", "red"]]
    W2 = LONG / 2 + 0.02
    for s in range(3):
        for i in range(2):
            on = None if s == 0 else ["U%d%dFloor" % (s - 1, i), "U%d%dBack" % (s - 1, i), "U%d%dRoof" % (s - 1, i)]
            unit(a, "U%d%d" % (s, i), cols[s][i], "door" if (s + i) % 2 or s == 0 else "glass", ((-W2, W2)[i], -1.6, HIGH * s), on=on, ends=(("window", "shut")[i], ("shut", "window")[i]))
    # the galleries in front of the upper ones, and the stairs up to them
    G_ = 1.5
    y0 = -0.38
    for s in (1, 2):
        z = HIGH * s
        a.part("Gallery%d" % s, [bx(-6.1, 6.1, y0, y0 + G_, z + 0.04, z + 0.14, T("metal", 1.0, "#7E868D", grime=0.6)), bx(-6.1, 6.1, y0 + G_ - 0.08, y0 + G_, z - 0.06, z + 0.04, YEL)] + [cyl(0.05, z, (x, y0 + G_ - 0.1, z / 2), STEEL, verts=8) for x in (-6.0, -2.0, 2.0, 6.0)],
               col=[(0, y0 + G_ / 2, z + 0.09, 12.2, G_, 0.1)] + [(x, y0 + G_ - 0.1, z / 2, 0.1, 0.1, z) for x in (-6.0, -2.0, 2.0, 6.0)], made="metal", on=["U%d0Floor" % (s - 1), "U%d1Floor" % (s - 1)], spec=["burst", 6.0, 260, [4, 1, 1]])
        gap = (-6.1, -4.9) if s == 2 else None
        path = [(-6.05, y0 + G_ - 0.04, z + 0.14), (6.05, y0 + G_ - 0.04, z + 0.14)]
        a.part("Rail%d" % s, bars(path, 0.02, 1.0, YEL) + bars([(6.05, y0, z + 0.14), (6.05, y0 + G_ - 0.04, z + 0.14)], 0.02, 1.0, YEL), col=[(0, y0 + G_ - 0.04, z + 0.65, 12.1, 0.05, 1.0), (6.05, y0 + G_ / 2, z + 0.65, 0.05, G_, 1.0)], made="metal", on=["Gallery%d" % s], spec=["burst", 3.0, 40, [5, 1, 1]])
    stairs(a, "Stairs1", -11.0, -6.1, y0 + 0.2, y0 + G_ - 0.1, HIGH + 0.14)
    a.part("Landing", [bx(-7.5, -6.1, y0 - 1.5, y0 + 0.2, HIGH + 0.04, HIGH + 0.14, T("metal", 1.0, "#7E868D", grime=0.6))] + [cyl(0.05, HIGH, (x, y, HIGH / 2), STEEL, verts=8) for x in (-7.4, -6.2) for y in (y0 - 1.4,)], col=[(-6.8, y0 - 0.65, HIGH + 0.09, 1.4, 1.7, 0.1)], made="metal", spec=["shove", 5.0, 90])
    # (the second flight goes back over the first)
    n = 13
    o = []
    x0, x1 = -7.5, -11.6
    ya, yb = y0 - 1.4, y0 + 0.0
    for i in range(n):
        x = x0 + (x1 - x0) * i / n
        o.append(bx(x + (x1 - x0) / n * 1.15, x, ya + 0.05, yb - 0.05, HIGH + 0.14 + HIGH * (i + 1) / n - 0.04, HIGH + 0.14 + HIGH * (i + 1) / n, STEEL))
    for y in (ya + 0.02, yb - 0.02):
        o += [beam((x0, y, HIGH + 0.05), (x1, y, 2 * HIGH + 0.05), 0.09, STEEL), tube([(x0, y, HIGH + 1.1), (x1, y, 2 * HIGH + 1.1)], 0.022, YEL, n=6)] + [cyl(0.018, 1.0, (x0 + (x1 - x0) * k, y, HIGH * (1 + k) + 0.62), YEL, verts=6) for k in (0.02, 0.5, 0.98)]
    w = slope_x(x0, x1, ya, yb, HIGH + 0.14, 2 * HIGH + 0.14)
    a.part("Stairs2", o, walk=[w], col=[((x0 + x1) / 2, ya, HIGH * 1.5 + 0.6, abs(x1 - x0), 0.04, 0.05)], made="metal", on=["Landing"], spec=["shove", 6.0, 240])
    z = 2 * HIGH + 0.14
    a.part("Bridge", [bx(-12.8, -11.5, ya, y0 + G_, z - 0.1, z, STEEL), bx(-11.5, -6.1, y0 + 0.2, y0 + G_, z - 0.1, z, STEEL)] + [cyl(0.05, z - 0.1, (x, y, z / 2), STEEL, verts=8) for x, y in ((-12.7, ya + 0.1), (-12.7, y0 + G_ - 0.1), (-9.0, y0 + G_ - 0.06))]
           + bars([(-12.76, ya + 0.04, z), (-12.76, y0 + G_ - 0.04, z), (-6.1, y0 + G_ - 0.04, z)], 0.02, 1.0, YEL) + bars([(-11.45, y0 + 0.24, z), (-6.15, y0 + 0.24, z)], 0.02, 1.0, YEL),
           col=[(-12.15, (ya + y0 + G_) / 2, z - 0.05, 1.3, y0 + G_ - ya, 0.1), (-8.8, y0 + 0.85, z - 0.05, 5.4, 1.3, 0.1), (-9.4, y0 + G_ - 0.04, z + 0.5, 6.7, 0.05, 1.0), (-12.76, (ya + y0 + G_) / 2, z + 0.5, 0.05, y0 + G_ - ya, 1.0)], made="metal", spec=["shove", 5.0, 220])
    # its name in lights, on the roof
    z = 3 * HIGH
    o = [words("HOTEL CARTON", (0, -0.3, z + 1.05), 1.15, NEON, extrude=0.05), words("ONE STAR (IT'S A STICKER)", (0, -0.3, z + 0.32), 0.3, NEON2, extrude=0.02)]
    a.part("Name", o + [bx(-4.6, 4.6, -0.42, -0.36, z + 0.5, z + 0.56, STEEL), bx(-4.6, 4.6, -0.42, -0.36, z + 1.55, z + 1.61, STEEL)] + [bx(x - 0.04, x + 0.04, -0.44, -0.36, z - 0.03, z + 1.7, STEEL) for x in (-4.4, -1.5, 1.5, 4.4)] + [beam((x, -1.7, z), (x, -0.42, z + 1.3), 0.05, STEEL) for x in (-4.4, 4.4)],
           col=[(0, -0.38, z + 0.9, 9.4, 0.14, 1.7)], made="metal", on=["U20Roof", "U21Roof"], spec=["fall", 3.0, 120])
    # the reception: a desk outdoors, because it wouldn't fit
    a.part("Porch", [bx(1.4, 4.9, 1.6, 1.7, 0.0, 1.02, tin("navy")), bx(1.3, 5.0, 1.45, 1.85, 1.02, 1.08, BOARDS), words("RECEPTION", (3.15, 1.71, 0.62), 0.34, CREAM), words("(IT DIDN'T FIT INSIDE)", (3.15, 1.71, 0.3), 0.14, CREAM), ball(0.07, (4.5, 1.62, 1.1), GOLD, seg=10, rings=6)],
           col=[(3.15, 1.65, 0.54, 3.7, 0.4, 1.08)], made="wood", spec=["burst", 3.5, 70, [4, 1, 2]])
    a.spot("who:ped_steward:clasp", 3.1, 0.95, 0.0, (0, 1))
    a.spot("p:suitcase", 0.6, 2.2, 0.0, (0, 1))
    a.spot("p:suitcase", 0.9, 2.6, 0.0, (1, 1))
    a.spot("p:luggage_cart", -0.6, 2.4, 0.0, (1, 0))
    a.spot("who:ped_tourist|ped_business:akimbo|phone", 2.4, 2.9, 0.0, (0, -1))
    a.spot("who:ped_biker:lean", -2.6, y0 + 0.75, HIGH + 0.14, (0, 1))
    a.spot("who:ped_lady|ped_nun:phone2", 3.2, y0 + 0.8, 2 * HIGH + 0.14, (0, 1))
    for s in range(3):
        for i in range(2):
            x = (-W2, W2)[i]
            a.spot("p:bed_single", x - 1.9, -1.95, HIGH * s + 0.17, (0, 1))
            a.spot(("p:tv_stand", "p:wardrobe", "p:basin")[s % 2 if i else 0], x + 2.2, -2.4, HIGH * s + 0.17, (0, 1))
    a.save()


def slope_x(x0, x1, y0, y1, z0, z1):
    w = raw([(x0, y0, z0), (x0, y1, z0), (x1, y1, z1), (x1, y0, z1)], [(0, 1, 2, 3)], STEEL, "Slope", out=False)
    if w.data.polygons[0].normal.z < 0:
        w.data.flip_normals()
    return w


def food(name, col, title, tm, menu, who, extra=None):
    a = Arch(name)
    unit(a, "A", col, "counter", (0, -1.0, 0), sign=(title, 0.62, tm), inside=T("bathtile", 1.2, "#FFFFFF", rough=0.6, grime=0.2))
    a.part("Menu", [bx(1.42, 1.72, 0.29, 0.32, 1.1, 2.2, BLACK)] + [words(s, (1.57, 0.325, 2.1 - i * 0.12), 0.055, CREAM if i else SUN) for i, s in enumerate(menu)], ghost=True, made="wood", on=["AFront"])
    rng = random.Random(name)
    o = []
    for i in range(9):
        x = -2.2 + i * 0.4
        o.append(cyl(0.045, 0.13, (x, 0.36, 1.165), hue(rng.randrange(9)), verts=9))
    if extra:
        o += extra()
    a.part("Things", o, made="glass", on=["AFront"], ghost=True)
    a.part("Shelf", [bx(-2.6, 2.4, -2.05, -1.75, 1.5, 1.54, BOARDS)] + [round_box(-2.5 + i * 0.5, -2.15 + i * 0.5, -2.0, -1.8, 1.54, 1.54 + rng.uniform(0.15, 0.4), hue(rng.randrange(9))) for i in range(10)], col=[(-0.1, -1.9, 1.65, 5.0, 0.3, 0.3)], made="wood", on=["ABack"])
    a.spot("who:%s:till|reach|akimbo" % who, -0.6, -0.95, 0.17, (0, 1))
    a.spot("p:coffee_machine", -2.2, -0.2, 1.11, (0, 1))
    a.save()


def cr_food_a():
    def roll():
        return [cyl(0.2, 0.7, (0.95, 0.12, 1.3), F("#CFE6EE", 0.25), rot=(0, R90, 0), verts=16), cyl(0.05, 0.72, (0.95, 0.12, 1.3), CARD, rot=(0, R90, 0), verts=8)]
    food("cr_food_a", "red", "WRAP STAR", SUN, ("WRAPS", "", "CHICKEN", "BEAN", "BUBBLE", "", "(DON'T", "EAT THE", "BUBBLE)"), "ped_chef", roll)


def cr_food_b():
    def cup():
        return [cone(0.13, 0.19, 0.42, (0.9, 0.12, 1.31), CREAM, verts=16), cyl(0.2, 0.03, (0.9, 0.12, 1.53), BLACK, verts=16)]
    food("cr_food_b", "navy", "THINK OUTSIDE", CREAM, ("COFFEE", "", "BLACK", "WHITE", "CARDBOARD", "", "YOU CAN'T", "SIT IN IT", "SO THINK"), "ped_barista", cup)


def cr_stage():
    """The long side's gone: what's left is a stage."""
    a = Arch("cr_stage")
    unit(a, "A", "green", "open", (0, -1.0, 0.45), inside=F("#2A2F38", 0.8), sign=("BOX SET", 0.7, NEON))
    a.part("Lip", [bx(-3.05, 3.05, 0.22, 1.5, 0.45, 0.6, BOARDS), bx(-3.05, 3.05, 1.42, 1.5, 0.0, 0.45, F("#2A2F38", 0.8))] + [bx(x - 0.1, x + 0.1, -2.1, 1.4, 0.0, 0.45, OLDWOOD) for x in (-2.8, 0.0, 2.8)], col=[(0, -0.35, 0.3, 6.1, 3.7, 0.6)], made="wood", spec=["burst", 6.0, 200, [4, 2, 1]])
    a.part("Steps", [bx(-4.0, -3.07, 0.1, 1.3, 0.0, 0.3, BOARDS)], col="box", made="wood")
    for i, c in enumerate(("#FF7A59", "#66E0FF", "#FFD24A", "#8AF07A")):
        x = -2.4 + i * 1.6
        a.part("Spot%d" % i, [cyl(0.09, 0.2, (x, 0.1, HIGH + 0.3), BLACK, rot=(rad(-40), 0, 0), verts=10), cyl(0.075, 0.02, (x, 0.03, HIGH + 0.21), L(c, 3.0, c), rot=(rad(-40), 0, 0), verts=10)], made="metal", on=["ARoof"], ghost=True)
    a.part("Bill", [bx(3.3, 4.3, 0.9, 0.95, 0.0, 1.7, OLDWOOD), bx(3.35, 4.25, 0.95, 0.96, 0.1, 1.65, CREAM)] + [words(s, (3.8, 0.965, z), k, m) for s, z, k, m in (("TONIGHT", 1.5, 0.13, INK), ("THE CARD-", 1.28, 0.16, RED), ("BOARDERS", 1.12, 0.16, RED), ("support:", 0.9, 0.09, INK), ("PACKING TAPE", 0.76, 0.12, INK), ("(acoustic, foldable)", 0.5, 0.07, INK))],
           col=[(3.8, 0.92, 0.85, 1.0, 0.1, 1.7)], made="wood", spec=["topple", 2.5, 16])
    a.spot("p:drum_kit", 0.0, -1.35, 0.62, (0, 1))
    a.spot("p:amp", -2.3, -1.4, 0.62, (0, 1))
    a.spot("p:amp", 2.3, -1.4, 0.62, (0, 1))
    a.spot("p:guitar", 1.4, -1.0, 0.62, (0, 1))
    a.spot("who:ped_punk:cheer", -1.2, 0.3, 0.61, (0, 1))
    a.spot("who:ped_grandpa:cheer|clasp", 1.0, 0.5, 0.61, (0, 1))
    a.save()


def cr_arch():
    """The way into Box Town: two of them on their heads, one across."""
    a = Arch("cr_arch")
    for s, col, n in ((-1, "blue", "Left"), (1, "yellow", "Right")):
        m = tin(col)
        q = skeleton(m) + moved(corr(-LONG / 2 + 0.14, LONG / 2 - 0.14, 0.14, HIGH - 0.1, m), Matrix.Translation((0, WIDE / 2 - 0.05, 0))) \
            + moved(corr(-LONG / 2 + 0.14, LONG / 2 - 0.14, 0.14, HIGH - 0.1, m), Matrix.Translation((0, -WIDE / 2 + 0.05, 0)) @ Matrix.Rotation(math.pi, 4, "Z")) \
            + [bx(-LONG / 2 + 0.05, LONG / 2 - 0.05, -WIDE / 2 + 0.05, WIDE / 2 - 0.05, HIGH - 0.06, HIGH - 0.03, m), bx(-LONG / 2 + 0.05, LONG / 2 - 0.05, -WIDE / 2 + 0.05, WIDE / 2 - 0.05, 0.04, 0.08, m), bx(-LONG / 2 + 0.03, -LONG / 2 + 0.08, -WIDE / 2 + 0.05, WIDE / 2 - 0.05, 0.1, HIGH - 0.1, m)] + doors(m)
        # (standing on its doors: its bottom towards the way through)
        M = Matrix.Translation((s * 6.0, 0, LONG / 2)) @ Matrix.Rotation(rad(90), 4, "Y") @ Matrix.Translation((0, 0, -HIGH / 2))
        if s < 0:
            M = Matrix.Translation((s * 6.0, 0, LONG / 2)) @ Matrix.Rotation(math.pi, 4, "Z") @ Matrix.Rotation(rad(90), 4, "Y") @ Matrix.Translation((0, 0, -HIGH / 2))
        a.part(n, moved(q, M), col=[(s * 6.0, 0, LONG / 2, HIGH, WIDE, LONG)], made="metal", spec=["topple", 8.0, 2400])
    big = []
    for i in range(3):
        m = tin(("pink", "teal", "red")[i])
        x = (i - 1) * 4.9
        q = [bx(-2.42, 2.42, -1.2, 1.2, 0.0, 0.1, m), bx(-2.42, 2.42, -1.2, 1.2, 2.3, 2.4, m)] + moved(corr(-2.42, 2.42, 0.1, 2.3, m), Matrix.Translation((0, 1.15, 0))) + moved(corr(-2.42, 2.42, 0.1, 2.3, m), Matrix.Translation((0, -1.15, 0)) @ Matrix.Rotation(math.pi, 4, "Z"))
        if i != 1:
            s = i - 1
            q += [bx(min(s * 2.42, s * 2.36), max(s * 2.42, s * 2.36), -1.15, 1.15, 0.1, 2.3, m)]
        big += moved(q, Matrix.Translation((x, 0, LONG)))
    for s in (1, -1):
        big += [letters("BOX TOWN", (0, s * 1.27, LONG + 1.35), 1.5, CREAM, face=(0, s), extrude=0.06), words("pop. 41 · please break down your boxes (not the houses)", (0, s * 1.27, LONG + 0.4), 0.34, CREAM, face=(0, s), extrude=0.02)]
    a.part("Across", big, col=[(0, 0, LONG + 1.2, 14.7, 2.4, 2.4)], made="metal", on=["Left", "Right"], spec=["fall", 6.0, 3000])
    a.part("Bulbs", [ball(0.07, (-7.2 + i * 0.6, s * 1.3, LONG + 2.3), BULB, seg=8, rings=5) for i in range(25) for s in (-1, 1)], ghost=True, made="glass", on=["Across"])
    for s in (-1, 1):
        a.light(s * 2.6, 0, LONG - 0.3, "#FFDFAE", 1.4, 8.0, night=True)
    a.save()


def cr_planter():
    a = Arch("cr_planter")
    o = [bx(-0.8, 0.8, -0.8, 0.8, 0.05, 0.72, PINE), bx(-0.74, 0.74, -0.74, 0.74, 0.72, 0.78, T("dirt", 1.4, "#6B4A35", grime=0.3))]
    for sx in (-1, 1):
        for sy in (-1, 1):
            o.append(bx(sx * 0.8 - 0.06, sx * 0.8 + 0.06, sy * 0.8 - 0.06, sy * 0.8 + 0.06, 0.0, 0.86, PINE2))
    for s in (-1, 1):
        o += [bx(-0.86, 0.86, min(s * 0.8, s * 0.86), max(s * 0.8, s * 0.86), 0.68, 0.84, PINE2), bx(min(s * 0.8, s * 0.86), max(s * 0.8, s * 0.86), -0.8, 0.8, 0.68, 0.84, PINE2),
              words("FRAGILE" if s > 0 else "ALIVE", (0, s * 0.805, 0.38), 0.3, RED, face=(0, s))]
    a.part("Box", o, col=[(0, 0, 0.42, 1.72, 1.72, 0.84)], made="wood", spec=["burst", 6.0, 420, [2, 2, 1]])
    a.save()


# ------------------------------------------------------------------ the terminal

def wheel(r, w, at, m2=None, rot=(0, R90, 0)):
    return [cyl(r, w, at, RUBBER, rot=rot, verts=20), cyl(r * 0.55, w + 0.04, at, m2 or CREAM, rot=rot, verts=14), cyl(r * 0.2, w + 0.1, at, STEEL, rot=rot, verts=8)]


def spreader(x, y, z, m=YEL):
    """What holds a container by its four corners; its underside at z."""
    o = [bx(x - 1.6, x + 1.6, y - 0.5, y + 0.5, z + 0.12, z + 0.5, m)]
    for sy in (-0.45, 0.45):
        o.append(bx(x - LONG / 2, x + LONG / 2, y + sy - 0.09, y + sy + 0.09, z + 0.1, z + 0.32, m))
    for sx in (-1, 1):
        o.append(bx(x + sx * LONG / 2 - 0.12, x + sx * LONG / 2 + 0.12, y - WIDE / 2, y + WIDE / 2, z, z + 0.26, m))
    return o


def closed(col, txt=None, tm=CREAM):
    """A shut container, its bottom at z = 0, for hanging from things."""
    m = tin(col)
    x, y = LONG / 2, WIDE / 2
    q = skeleton(m) + [bx(-x + 0.05, x - 0.05, -y + 0.05, y - 0.05, HIGH - 0.06, HIGH - 0.03, m), bx(-x + 0.05, x - 0.05, -y + 0.05, y - 0.05, 0.05, 0.1, OLDWOOD)] + doors(m)
    q += moved(corr(-x + 0.14, x - 0.14, 0.14, HIGH - 0.1, m), Matrix.Translation((0, y - 0.05, 0))) + moved(corr(-x + 0.14, x - 0.14, 0.14, HIGH - 0.1, m), Matrix.Translation((0, -y + 0.05, 0)) @ Matrix.Rotation(math.pi, 4, "Z"))
    q += moved(corr(-y + 0.14, y - 0.14, 0.14, HIGH - 0.1, m), Matrix.Translation((-x + 0.05, 0, 0)) @ Matrix.Rotation(math.pi / 2, 4, "Z"))
    if txt:
        for s in (-1, 1):
            q.append(letters(txt, (0, s * (y + 0.012), HIGH * 0.52), min(0.9, 6.4 / len(txt)), tm, face=(0, s), extrude=0.006))
    return q


def cr_rtg():
    """The crane on tyres that straddles four rows of them. What it's holding has been up there since Tuesday."""
    a = Arch("cr_rtg")
    X, Y, H = 9.2, 3.6, 15.5
    for sx, n in ((-1, "West"), (1, "East")):
        o, c = [], []
        for sy in (-1, 1):
            o += [bx(sx * X - 0.4, sx * X + 0.4, sy * Y - 0.35, sy * Y + 0.35, 1.7, H, CRANE), bx(sx * X - 0.55, sx * X + 0.55, sy * Y - 1.2, sy * Y + 1.2, 1.25, 1.75, CRANE)]
            c += [(sx * X, sy * Y, H / 2 + 0.85, 0.8, 0.7, H - 1.7), (sx * X, sy * Y, 0.85, 0.9, 2.6, 1.7)]
            for k in (-0.75, 0.75):
                o += wheel(0.72, 0.55, (sx * X, sy * Y + k, 0.72))
            for i in range(6):
                o.append(bx(sx * X - 0.42, sx * X + 0.42, sy * Y - 0.37, sy * Y + 0.37, 1.8 + i * 0.5, 2.05 + i * 0.5, BLACK))
        o += [bx(sx * X - 0.3, sx * X + 0.3, -Y, Y, 1.75, 2.25, CRANE), bx(sx * X - 0.35, sx * X + 0.35, -Y, Y, H - 0.9, H, CRANE), beam((sx * X, -Y, 2.4), (sx * X, Y, H - 1.0), 0.3, CRANE)]
        c.append((sx * X, 0, 2.0, 0.6, 2 * Y, 0.5))
        # (its engine on one side, the ladder on the other)
        if sx > 0:
            o += [bx(X + 0.4, X + 1.7, -1.9, 1.9, 1.9, 3.7, WHITE), bx(X + 1.7, X + 1.74, -1.5, 1.5, 2.3, 3.3, BLACK), cyl(0.1, 1.2, (X + 1.1, 1.2, 4.2), BLACK, verts=8)]
            c.append((X + 1.05, 0, 2.8, 1.3, 3.8, 1.8))
        else:
            for k in (-0.22, 0.22):
                o.append(cyl(0.03, H - 1.8, (-X - 0.5, Y + k, H / 2 + 0.9), YEL, verts=6))
            for i in range(32):
                o.append(bx(-X - 0.52, -X - 0.48, Y - 0.22, Y + 0.22, 2.2 + i * 0.42, 2.24 + i * 0.42, YEL))
        a.part("Leg" + n, o, col=c, made="metal", spec=["topple", 9.0, 9000])
    legs = ["LegWest", "LegEast"]
    o = []
    for sy in (-1, 1):
        o += [bx(-X - 0.8, X + 0.8, sy * 2.6 - 0.35, sy * 2.6 + 0.35, H, H + 1.5, CRANE), bx(-X - 0.8, X + 0.8, sy * 2.6 - 0.08, sy * 2.6 + 0.08, H + 1.5, H + 1.6, STEEL)]
        o += bars([(-X - 0.8, sy * 3.05, H + 1.5), (X + 0.8, sy * 3.05, H + 1.5)], 0.025, 1.0, YEL, step=2.6)
        for s in (-1, 1):
            o.append(letters("PORT OF CRATE" if sy > 0 else "MIND YOUR HEAD", (0, sy * 2.96, H + 0.75), 0.85, INK, face=(0, sy), extrude=0.01) if s > 0 else bx(-X - 0.8, X + 0.8, min(sy * 2.95, sy * 3.1), max(sy * 2.95, sy * 3.1), H + 1.44, H + 1.5, YEL))
    a.part("Girders", o, col=[(0, sy * 2.6, H + 0.75, 2 * X + 1.6, 0.7, 1.5) for sy in (-1, 1)], made="metal", on=legs, spec=["fall", 8.0, 7000])
    # the trolley, the cab under it, the ropes and what hangs from them
    x = -2.6
    o = [bx(x - 1.8, x + 1.8, -2.9, 2.9, H + 1.6, H + 2.0, F("#3A3F46", 0.6, 0.4)), bx(x - 1.2, x + 1.2, -1.2, 1.2, H + 2.0, H + 3.1, WHITE), cyl(0.4, 2.0, (x, 0, H + 1.4), STEEL, rot=(R90, 0, 0), verts=14)]
    o += [bx(x + 1.9, x + 3.3, 0.9, 2.2, H - 2.2, H - 2.1, F("#3A3F46", 0.6, 0.4)), bx(x + 1.9, x + 3.3, 0.9, 2.2, H - 0.3, H - 0.1, CRANE), bx(x + 1.95, x + 3.25, 0.95, 2.15, H - 2.1, H - 0.3, W("dark")), bx(x + 1.8, x + 2.6, 1.3, 1.8, H - 0.1, H + 1.6, CRANE)]
    a.part("Trolley", o, col=[(x, 0, H + 1.8, 3.6, 5.8, 0.4), (x + 2.6, 1.55, H - 1.15, 1.4, 1.3, 2.1)], made="metal", on=["Girders"], spec=["fall", 7.0, 1800])
    zc = 8.4
    ropes = [cyl(0.03, H + 1.4 - zc - HIGH - 0.4, (x + sx * 1.3, sy * 0.4, (H + 1.4 + zc + HIGH + 0.4) / 2), BLACK, verts=5) for sx in (-1, 1) for sy in (-1, 1)]
    a.part("Ropes", ropes + spreader(x, 0, zc + HIGH), col=[(x, 0, zc + HIGH + 0.25, LONG, WIDE, 0.4)], made="metal", on=["Trolley"], spec=["fall", 7.0, 900])
    a.part("Load", moved(closed("pink", "PIANOS?"), Matrix.Translation((x, 0, zc)) @ Matrix.Rotation(rad(7), 4, "Z")), col=[(x, 0, zc + HIGH / 2, LONG, WIDE, HIGH, (0, 0, rad(7)))], made="metal", on=["Ropes"], spec=["fall", 6.0, 2200])
    a.part("Beacons", [cyl(0.12, 0.2, (sx * X, sy * Y, H + 0.1 if abs(sy) < 1 else H + 1.7), B("#FF8A1E", 4.0, "blink", 0.5 * (sx > 0)), verts=10) for sx in (-1, 1) for sy in (-0.72, 0.72)], ghost=True, made="glass", on=["Girders"])
    a.save()


def cr_reach():
    """A reach stacker: a forklift that's been eating."""
    a = Arch("cr_reach")
    Rd = F("#D8432F", 0.45, 0.1)
    G_ = F("#3A3F46", 0.6, 0.3)
    o = [bx(-1.25, 1.25, -3.4, 2.4, 0.9, 1.7, Rd), bx(-1.7, 1.7, -4.3, -2.6, 0.8, 2.3, Rd), bx(-1.75, 1.75, -4.42, -4.3, 0.95, 1.35, BLACK), bx(-1.5, 1.5, 2.0, 2.9, 0.7, 1.5, G_)]
    for s in (-1, 1):
        for y, r in ((1.9, 0.85), (-3.0, 0.75)):
            o += wheel(r, 0.62, (s * 1.65, y, r))
        o += [bx(min(s * 1.25, s * 1.95), max(s * 1.25, s * 1.95), -1.6, 0.6, 1.3, 1.42, G_), bx(s * 1.2 - 0.35, s * 1.2 + 0.35, -4.44, -4.4, 1.6, 1.85, B("#FF4030", 1.5, "blink", 0.0) if s > 0 else F("#8E2A20", 0.4))]
    a.part("Body", o, col=[(0, -0.5, 1.3, 3.9, 6.0, 1.6), (0, -3.6, 1.5, 3.5, 1.7, 1.6)], made="metal", spec=["shove", 6.0, 6000])
    o = [bx(-0.75, 0.75, -1.1, 0.7, 1.7, 1.85, G_), bx(-0.75, 0.75, -1.1, 0.7, 3.35, 3.45, Rd), bx(-0.7, 0.7, -1.05, 0.65, 1.85, 3.35, W("dark"))] + [bx(sx * 0.75 - 0.05, sx * 0.75 + 0.05, y - 0.05, y + 0.05, 1.85, 3.35, Rd) for sx in (-1, 1) for y in (-1.05, 0.65)]
    o += [cyl(0.1, 0.16, (0.4, -0.6, 3.53), B("#FF8A1E", 4.0, "blink", 0.3), verts=10)]
    a.part("Cab", moved(o, Matrix.Translation((-0.9, 0, 0))), col=[(-0.9, -0.2, 2.6, 1.5, 1.8, 1.8)], made="metal", on=["Body"], spec=["fall", 5.0, 350])
    p0, p1 = Vector((0.55, -3.6, 2.6)), Vector((0.55, 4.4, 6.6))
    d = (p1 - p0).normalized()
    o = [beam(p0, p0 + d * 5.8, 0.72, Rd), beam(p0 + d * 1.0, p1, 0.56, F("#E8E2D4", 0.5)), beam((0.05, 0.4, 1.8), p0 + d * 4.6 + Vector((-0.45, 0, -0.2)), 0.2, STEEL), beam((1.05, 0.4, 1.8), p0 + d * 4.6 + Vector((0.45, 0, -0.2)), 0.2, STEEL), bx(0.25, 0.85, 4.1, 4.7, 5.5, 6.7, G_)]
    a.part("Boom", o, col=[(0.55, 0.4, 4.6, 0.75, 8.9, 0.8, (math.atan2(4.0, 8.0), 0, 0))], made="metal", on=["Body"], spec=["fall", 6.0, 1500])
    z = 2.7
    a.part("Hold", moved(spreader(0, 0, 0), Matrix.Translation((0.55, 4.5, z + HIGH))), col=[(0.55, 4.5, z + HIGH + 0.2, LONG, WIDE, 0.4)], made="metal", on=["Boom"], spec=["fall", 6.0, 700])
    a.part("Load", moved(closed("blue", "NOT YOURS"), Matrix.Translation((0.55, 4.5, z))), col=[(0.55, 4.5, z + HIGH / 2, LONG, WIDE, HIGH)], made="metal", on=["Hold"], spec=["fall", 6.0, 2200])
    a.save()


def cr_gate():
    """The way into the terminal: a canopy, a booth between two lanes, a barrier that's had enough."""
    a = Arch("cr_gate")
    for s in (-1, 1):
        a.part("Post%d" % (s > 0), [bx(s * 7.0 - 0.3, s * 7.0 + 0.3, -0.3, 0.3, 0.0, 6.0, CRANE)] + [bx(s * 7.0 - 0.32, s * 7.0 + 0.32, -0.32, 0.32, 0.2 + i * 0.5, 0.45 + i * 0.5, BLACK) for i in range(4)], col=[(s * 7.0, 0, 3.0, 0.6, 0.6, 6.0)], made="metal", spec=["topple", 6.5, 700])
    o = [bx(-7.8, 7.8, -1.6, 1.6, 6.0, 6.35, F("#3A3F46", 0.6, 0.3)), bx(-7.8, 7.8, 1.6, 1.72, 6.0, 7.5, TEAL), bx(-7.8, 7.8, -1.72, -1.6, 6.0, 7.5, TEAL)]
    for s in (-1, 1):
        o += [letters("CRATE ISLAND CONTAINER TERMINAL", (0, s * 1.73, 6.95), 0.66, CREAM, face=(0, s), extrude=0.03), words("ANYTHING TO DECLARE?  PIANOS COUNT." if s > 0 else "THANK YOU FOR NOT COUNTING THE CRATES.", (0, s * 1.73, 6.32), 0.34, SUN, face=(0, s), extrude=0.02)]
        o += [cyl(0.2, 0.06, (s * 3.6, k, 5.98), WARM, verts=14) for k in (-0.8, 0.8)]
    a.part("Canopy", o, col=[(0, 0, 6.7, 15.6, 3.4, 1.5)], made="metal", on=["Post0", "Post1"], spec=["fall", 6.0, 1600])
    B_ = T("siding", 1.6, "#F0EADB", grime=0.5)
    o = [bx(-1.1, 1.1, -1.4, 1.4, 0.0, 0.16, CONC), bx(-0.95, 0.95, -1.2, 1.2, 0.16, 1.1, B_), bx(-0.95, 0.95, -1.2, 1.2, 2.3, 2.45, F("#B4483C", 0.5)), bx(-0.88, 0.88, -1.13, 1.13, 1.1, 2.3, W("dark"))] + [bx(sx * 0.9 - 0.06, sx * 0.9 + 0.06, sy * 1.15 - 0.06, sy * 1.15 + 0.06, 1.1, 2.3, WHITE) for sx in (-1, 1) for sy in (-1, 1)]
    a.part("Booth", o, col=[(0, 0, 1.22, 1.9, 2.4, 2.45), (0, 0, 0.08, 2.2, 2.8, 0.16)], made="wood", spec=["burst", 5.0, 420, [2, 2, 2]])
    for s, ang, n in ((1, 0.0, "Shut"), (-1, 74.0, "Up")):
        x0 = s * 1.45
        a.part("Stump" + n, [bx(x0 - 0.16, x0 + 0.16, 0.9, 1.22, 0.0, 1.05, YEL)], col="box", made="metal", spec=["topple", 4.0, 40])
        o = []
        for i in range(8):
            o.append(bx(0.1 + i * 0.6, 0.7 + i * 0.6, -0.04, 0.04, -0.06, 0.06, RED if i % 2 else CREAM))
        M = Matrix.Translation((x0, 1.28, 0.95)) @ (Matrix.Rotation(math.pi, 4, "Z") if s < 0 else Matrix.Identity(4)) @ Matrix.Rotation(rad(-ang), 4, "Y")
        t = rad(ang)
        a.part("Arm" + n, moved(o, M), col=[(x0 + s * 2.5 * math.cos(t), 1.28, 0.95 + 2.5 * math.sin(t), 4.8 * math.cos(t) + 0.1, 0.08, 4.8 * math.sin(t) + 0.12)] if ang < 1 else None, made="wood", on=["Stump" + n], spec=["burst", 1.2, 7, [4, 1, 1]], ghost=ang > 1)
    a.spot("who:ped_guard|ped_fisher:slouch|cross", 1.45, -0.6, 0.0, (0, 1))
    a.save()


def cr_mast():
    a = Arch("cr_mast")
    H = 17.0
    a.part("Foot", [box((1.1, 1.1, 0.9), (0, 0, 0.45), T("concrete", 2.0, "#D8D2C4"), bevel=0.05, segments=1), bx(-0.56, 0.56, -0.56, 0.56, 0.55, 0.7, YEL)], col=[(0, 0, 0.45, 1.1, 1.1, 0.9)], made="stone", fixed=True)
    o = [cyl(0.2, H - 0.9, (0, 0, H / 2 + 0.45), STEEL, verts=12, r2=0.1), cyl(0.9, 0.12, (0, 0, H - 0.3), STEEL, verts=16)]
    for i in range(6):
        t = i * math.pi / 3
        q = [bx(-0.28, 0.28, 0.0, 0.16, -0.2, 0.2, BLACK), quad((-0.24, 0.165, -0.16), (-0.24, 0.165, 0.16), (0.24, 0.165, 0.16), (0.24, 0.165, -0.16), L("#FFF1D0", 5.0, "#E9EDF0"))]
        o += moved(q, Matrix.Translation((math.cos(t) * 0.95, math.sin(t) * 0.95, H - 0.3)) @ Matrix.Rotation(t - math.pi / 2, 4, "Z") @ Matrix.Rotation(rad(-38), 4, "X"))
    a.part("Mast", o, col=[(0, 0, H / 2 + 0.45, 0.36, 0.36, H - 0.9)], made="metal", on=["Foot"], spec=["topple", 6.0, 500])
    a.light(0, 0, H - 1.2, "#FFEFD0", 3.2, 26.0, night=True, spot=((0, 0, -1), 62))
    a.save()


def duck(x, y, z, s, yaw, tip, rng):
    D, Bk = F("#FFD02E", 0.35), F("#F07A22", 0.4)
    q = [ball(0.1, (0, 0, 0.08), D, sx=0.85, sy=1.2, sz=0.78, seg=8, rings=5), ball(0.066, (0, 0.085, 0.19), D, seg=7, rings=5), cone(0.03, 0.012, 0.05, (0, 0.165, 0.185), Bk, verts=5, rot=(-R90, 0, 0)), cone(0.035, 0.005, 0.07, (0, -0.125, 0.12), D, verts=5, rot=(rad(50), 0, 0))]
    q += [ball(0.011, (k * 0.036, 0.135, 0.212), INK, seg=4, rings=3) for k in (-1, 1)]
    return moved(q, Matrix.Translation((x, y, z)) @ Matrix.Rotation(yaw, 4, "Z") @ Matrix.Rotation(tip, 4, "X") @ Matrix.Diagonal((s, s, s, 1.0)))


def cr_ducks():
    """One of them fell off the crane. It was the one with the ducks."""
    a = Arch("cr_ducks")
    m = tin("white")
    x, y = LONG / 2, WIDE / 2
    q = skeleton(m) + [bx(-x + 0.05, x - 0.05, -y + 0.05, y - 0.05, HIGH - 0.06, HIGH - 0.03, m), bx(-x + 0.05, x - 0.05, -y + 0.05, y - 0.05, 0.05, 0.1, OLDWOOD)] + doors(m, 118.0)
    q += moved(corr(-x + 0.14, x - 0.14, 0.14, HIGH - 0.1, m), Matrix.Translation((0, y - 0.05, 0))) + moved(corr(-x + 0.14, x - 0.14, 0.14, HIGH - 0.1, m), Matrix.Translation((0, -y + 0.05, 0)) @ Matrix.Rotation(math.pi, 4, "Z"))
    q += moved(corr(-y + 0.14, y - 0.14, 0.14, HIGH - 0.1, m), Matrix.Translation((-x + 0.05, 0, 0)) @ Matrix.Rotation(math.pi / 2, 4, "Z"))
    for s in (-1, 1):
        q.append(letters("DUCKS", (-0.6, s * (y + 0.012), 1.5), 0.95, INK, face=(0, s), extrude=0.006))
        q.append(words("200,000 pcs · do not drop", (-0.6, s * (y + 0.012), 0.75), 0.24, INK, face=(0, s)))
    # (lying as it landed: tipped forward, a corner in the concrete)
    M = Matrix.Translation((-2.6, 0, 0.42)) @ Matrix.Rotation(rad(9), 4, "Y") @ Matrix.Rotation(rad(14), 4, "X")
    e = (rad(14), rad(9), 0)
    a.part("Can", moved(q, M), col=[tuple(M @ Vector(c)) + d + (e,) for c, d in (((0, 0, 0.08), (LONG, WIDE, 0.14)), ((0, 0, HIGH - 0.06), (LONG, WIDE, 0.1)), ((0, y - 0.05, HIGH / 2), (LONG, 0.1, HIGH)), ((0, -y + 0.05, HIGH / 2), (LONG, 0.1, HIGH)), ((-x + 0.05, 0, HIGH / 2), (0.1, WIDE, HIGH)))], made="metal", spec=["shove", 7.0, 2600])
    a.part("Crack", [cyl(0.03, 0.02, (-2.6 + 2.6 * math.cos(t), 1.6 * math.sin(t), 0.012), BLACK, verts=5) for t in (0.2, 2.2, 4.1)], ghost=True, fixed=True, made="stone")
    rng = random.Random(200000)
    heaps = [[] for _ in range(6)]
    for i in range(230):
        r = 5.4 * rng.random() ** 0.72
        t = rng.gauss(0.0, 0.62)
        px, py = 0.1 + r * math.cos(t), r * math.sin(t) * 1.05
        h = max(0.0, 0.95 * math.exp(-((r - 0.4) / 1.5) ** 2) * rng.random() ** 0.5)
        k = 0 if r < 1.5 else 1 + min(4, int((t + 1.25) / 0.5)) if t > -1.25 else 1
        heaps[max(0, min(5, k))].append(duck(px, py, h, rng.uniform(0.9, 1.15), rng.random() * 6.28, rng.choice((0, 0, 0, 1.2, 2.6, -1.0)) if h > 0.05 or rng.random() < 0.25 else 0.0, rng))
    cores = [ball(0.9, (0.5, 0, 0.0), F("#E8B81E", 0.5), sx=1.35, sy=1.3, sz=0.85, seg=12, rings=8)]
    for i, h in enumerate(heaps):
        o = [b for d in h for b in d] + (cores if i == 0 else [])
        if not o:
            continue
        bpy.context.view_layer.update()
        xs = [v.co.x for b in o for v in b.data.vertices]
        ys = [v.co.y for b in o for v in b.data.vertices]
        a.part("Heap%d" % i, o, col=[((min(xs) + max(xs)) / 2, (min(ys) + max(ys)) / 2, 0.35 if i == 0 else 0.07, (max(xs) - min(xs)) * 0.7, (max(ys) - min(ys)) * 0.7, 0.7 if i == 0 else 0.14)], made="wood", spec=["burst", 0.8, 9, [5, 5, 1]])
    a.spot("who:ped_fisher|ped_worker:shock|scared", 3.0, 4.2, 0.0, (-0.4, -1))
    a.spot("who:ped_mechanic:akimbo", 4.6, -4.0, 0.0, (-0.8, 1))
    a.spot("who:ped_kid:cheer", 6.4, 1.2, 0.0, (-1, 0))
    a.save()


def cr_raft():
    """The ones that got away."""
    a = Arch("cr_raft")
    rng = random.Random(9)
    o = []
    for i in range(70):
        r, t = 4.6 * math.sqrt(rng.random()), rng.random() * 6.283
        o += duck(r * math.cos(t) * 1.7, r * math.sin(t), -0.03, rng.uniform(0.95, 1.2), rng.random() * 6.28, 0.0, rng)
    a.part("Ducks", o, ghost=True, fixed=True, made="wood")
    a.save()


# ------------------------------------------------------------------ the biggest crate in the world

def crate(a, tag, W_, D_, H_, op_w, op_h, t, at=(0, 0, 0), deg=0.0, board=0.8, on=None, roof=True, stencils=(), kg=900, panels=3):
    """A crate one can walk into: planks, boards round every edge, a diagonal on every side. Its front (+y) has an opening."""
    x, y = W_ / 2, D_ / 2
    F_, C_ = (lambda q: turn(q, deg, at)), (lambda q: boxed(q, deg, at))
    k = t * 0.45                          # how far the boards stand out
    nail = F("#6D6257", 0.5, 0.4)

    def side(n, u, high, M, cu, holes=None, texts=()):
        """One side, made flat along x with its outside towards +y, then put where it goes: in `panels` pieces across."""
        names = []
        edges = [-u + 2 * u * i / panels for i in range(panels + 1)] if not holes else [-u, -op_w / 2, op_w / 2, u]
        for i, (p, q_) in enumerate(zip(edges, edges[1:])):
            z0 = op_h if holes and i == 1 else 0.0
            o = [bx(p, q_, -t, 0.0, z0, high, PINE)]
            o += [bx(p, q_, 0.0, k, z0, z0 + board * (0.6 if z0 else 1.0), PINE2), bx(p, q_, 0.0, k, high - board, high, PINE2)]
            lo, hi = z0 + board * (0.6 if z0 else 1.0), high - board
            if i == 0:
                o.append(bx(p, p + board, 0.0, k, lo, hi, PINE2))
            if i == len(edges) - 2:
                o.append(bx(q_ - board, q_, 0.0, k, lo, hi, PINE2))
            if holes and i != 1:
                e = q_ if i == 0 else p
                o.append(bx(e - board * 0.5 if i == 0 else e, e if i == 0 else e + board * 0.5, 0.0, k, lo, hi, PINE2))
            if not holes:
                # the diagonal: each piece has its part of it
                f = lambda v: lo + (hi - lo) * (v + u - board) / (2 * u - 2 * board)
                a0, a1 = max(p, -u + board), min(q_, u - board)
                wz = board * 0.75
                o.append(raw([(a0, 0.0, max(lo, f(a0) - wz)), (a1, 0.0, max(lo, f(a1) - wz)), (a1, 0.0, min(hi, f(a1) + wz)), (a0, 0.0, min(hi, f(a0) + wz))] + [(a0, k, max(lo, f(a0) - wz)), (a1, k, max(lo, f(a1) - wz)), (a1, k, min(hi, f(a1) + wz)), (a0, k, min(hi, f(a0) + wz))],
                             [(3, 2, 1, 0), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)], PINE2, "Diagonal"))
            m_ = max(1, int((q_ - p) / (board * 1.6)))
            for j in range(m_):
                nx = p + (q_ - p) * (j + 0.5) / m_
                for nz in ((high - board * 0.3, high - board * 0.7) + (() if z0 else (board * 0.3, board * 0.7))):
                    o.append(cyl(board * 0.05, 0.03, (nx, k + 0.01, nz), nail, rot=(R90, 0, 0), verts=6))
            for tx in texts:
                if p <= tx[0] < q_:
                    w_ = letters(tx[1], (0, 0, 0), tx[3], tx[4] if len(tx) > 4 else INK, extrude=0.004)
                    o += moved([w_], Matrix.Translation((tx[0], k * (1.0 if len(tx) > 6 else 0.0) + 0.008, tx[2])) @ Matrix.Rotation(rad(tx[5] if len(tx) > 5 else 0), 4, "Y"))
            nm = "%s%s%d" % (tag, n, i)
            c = Matrix.Translation(at) @ Matrix.Rotation(rad(deg), 4, "Z") @ M @ Vector(((p + q_) / 2, -t / 2, (z0 + high) / 2))
            along = q_ - p
            box_ = (c.x, c.y, c.z) + ((along, t, high - z0) if cu == "x" else (t, along, high - z0)) + ((0, 0, rad(deg)),)
            hold = [names[0]] if holes and i == 1 else on
            nz_ = max(2, int(round(high / 2.6)))
            a.part(nm, F_(moved(o, M)), col=[box_], made="wood", on=hold, spec=["burst", 6.0, kg / panels, [2 if cu == "x" else 1, 1 if cu == "x" else 2, nz_]])
            names.append(nm)
        return names
    R_ = lambda d, p: Matrix.Translation(p) @ Matrix.Rotation(rad(d), 4, "Z")
    s_ = dict(stencils)
    walls = side("F", x, H_, R_(0, (0, y, 0)), "x", True, s_.get("F", ())) + side("K", x, H_, R_(180, (0, -y, 0)), "x", None, s_.get("K", ()))
    walls += side("L", y - t, H_, R_(90, (-x, 0, 0)), "y", None, s_.get("L", ())) + side("R", y - t, H_, R_(-90, (x, 0, 0)), "y", None, s_.get("R", ()))
    if roof:
        n = 3
        for i in range(n):
            p, q_ = -x + 2 * x * i / n, -x + 2 * x * (i + 1) / n
            o = [bx(p, q_, -y, y, H_, H_ + t * 0.8, PINE), bx(p, q_, -y, -y + board, H_ + t * 0.8, H_ + t * 0.8 + k, PINE2), bx(p, q_, y - board, y, H_ + t * 0.8, H_ + t * 0.8 + k, PINE2)]
            if i != 1:
                e = p if i == 0 else q_ - board
                o.append(bx(e, e + board, -y + board, y - board, H_ + t * 0.8, H_ + t * 0.8 + k, PINE2))
            a.part("%sTop%d" % (tag, i), F_(o), col=C_([((p + q_) / 2, 0, H_ + t * 0.4, q_ - p, D_, t * 0.8)]), made="wood", on=[w for w in walls if w[len(tag)] in "FK" and w[-1] == str(i)] + ([tag + "L1"] if i == 0 else [tag + "R1"] if i == 2 else []), spec=["fall", 4.0, kg / 4])
    return walls


def cr_big():
    """THE BIGGEST CRATE IN THE WORLD (contents: a crate)."""
    a = Arch("cr_big")
    W_, D_, H_ = 17.0, 15.0, 12.0
    st = {"F": [(-5.6, "FRAGILE", 8.0, 1.05, RED), (5.7, "1 PCS", 8.3, 1.1), (5.7, "CRATE", 7.1, 1.1), (0.0, "THIS WAY UP", 9.6, 0.66, INK, 180)],
          "K": [(-5.2, "NOT A DOOR", 6.0, 0.62), (0.0, "OTHER WAY UP", 9.7, 0.58), (5.4, "(NOR IS THIS)", 2.6, 0.4)],
          "L": [(-3.6, "FRAGILE", 8.9, 0.95, RED), (3.2, "ISH", 3.0, 0.95, RED)],
          "R": [(-3.4, "DO NOT", 9.0, 0.9), (3.4, "CRATE", 2.6, 0.9)]}
    crate(a, "A", W_, D_, H_, 5.6, 6.6, 0.36, stencils=st.items(), kg=2600, board=0.95)
    a.part("Floor", [bx(-W_ / 2 + 0.36, W_ / 2 - 0.36, -D_ / 2 + 0.36, D_ / 2 - 0.02, 0.0, 0.05, STRAW)], col=[(0, 0, 0.025, W_ - 0.7, D_ - 0.4, 0.05)], made="wood", fixed=True)
    # what they prised off to get in lies in front; the tool's still there
    o = [bx(-2.7, 2.7, D_ / 2 + 0.7, D_ / 2 + 7.0, 0.0, 0.14, PINE), bx(-2.7, 2.7, D_ / 2 + 0.7, D_ / 2 + 1.5, 0.14, 0.2, PINE2), bx(-2.7, 2.7, D_ / 2 + 6.2, D_ / 2 + 7.0, 0.14, 0.2, PINE2), bx(-2.7, -1.9, D_ / 2 + 1.5, D_ / 2 + 6.2, 0.14, 0.2, PINE2), bx(1.9, 2.7, D_ / 2 + 1.5, D_ / 2 + 6.2, 0.14, 0.2, PINE2)]
    for i, (s, k) in enumerate((("WELCOME", 0.85), ("MIND THE NAILS", 0.4))):
        t = words(s, (0, 0, 0), k, INK)
        o += moved([t], Matrix.Translation((0, D_ / 2 + 3.5 + i * 0.95, 0.147)) @ Matrix.Rotation(-R90, 4, "X"))
    for i in range(6):
        px, py = (-2.5 + i, D_ / 2 + 0.62) if i % 2 else (-2.4 + i * 0.96, D_ / 2 + 7.08)
        o.append(cyl(0.045, 0.7, (px, py, 0.1), STEEL, rot=(R90, 0, rad(20 * (i - 2))), verts=6))
    a.part("Lid", o, col=[(0, D_ / 2 + 3.85, 0.08, 5.4, 6.3, 0.16)], made="wood", spec=["burst", 9.0, 500, [3, 3, 1]])
    path = [Vector((6.2, D_ / 2 + 2.9, 0.2)), Vector((6.05, D_ / 2 + 0.75, 8.6)), Vector((6.0, D_ / 2 + 0.42, 9.6)), Vector((6.0, D_ / 2 + 0.62, 10.2)), Vector((6.0, D_ / 2 + 1.25, 10.35))]
    a.part("Crowbar", [tube(path, 0.2, CLAWRED, n=8), cone(0.2, 0.05, 0.5, (6.2, D_ / 2 + 3.02, 0.12), CLAWRED, verts=8, rot=(rad(-75), 0, 0))], col=[(6.1, D_ / 2 + 1.75, 4.6, 0.4, 0.4, 9.2, (rad(13), 0, 0))], made="metal", spec=["topple", 5.0, 900])
    # the second one, not quite straight; and the third in the second; and what's in the third
    crate(a, "B", 9.0, 8.4, 7.2, 3.2, 4.2, 0.22, at=(0.4, -2.0, 0.05), deg=7.0, board=0.6, stencils={"F": [(-3.05, "ALSO", 5.6, 0.5), (-3.05, "FRAGILE", 5.0, 0.42, RED), (3.1, "1 PCS", 5.5, 0.5)], "K": [(0, "STILL A CRATE", 4.4, 0.4)], "L": [(-1.6, "SEE INSIDE", 5.2, 0.45)], "R": [(-1.6, "SEE OUTSIDE", 5.2, 0.42)]}.items(), kg=900, panels=3)
    crate(a, "C", 4.4, 4.0, 3.9, 1.7, 2.6, 0.14, at=(0.5, -2.9, 0.05), deg=-5.0, board=0.36, stencils={"F": [(-1.45, "GETTING", 3.05, 0.2), (-1.45, "CLOSE", 2.8, 0.24)], "R": [(-1.0, "WARMER", 2.6, 0.3)]}.items(), kg=300, panels=3)
    px, py = 0.52, -3.4
    a.part("Plinth", [box((0.7, 0.7, 1.0), (px, py, 0.55), T("marble", 1.2, "#FFFFFF", rough=0.6, grime=0.1), bevel=0.02, segments=1), bx(px - 0.3, px + 0.3, py + 0.35, py + 0.36, 0.5, 0.85, GOLD), words("THE FIRST CRATE", (px, py + 0.363, 0.75), 0.06, INK), words("1911", (px, py + 0.363, 0.66), 0.07, INK), words("NOBODY'S DARED", (px, py + 0.363, 0.57), 0.05, INK)], col=[(px, py, 0.55, 0.7, 0.7, 1.0)], made="stone", spec=["topple", 4.0, 120])
    k = 0.17
    o = [bx(px - k, px + k, py - k, py + k, 1.06, 1.06 + 2 * k, PINE)]
    for sx in (-1, 1):
        for sy in (-1, 1):
            o.append(bx(px + sx * k - 0.022, px + sx * k + 0.022, py + sy * k - 0.022, py + sy * k + 0.022, 1.055, 1.065 + 2 * k, PINE2))
    o += [words("?", (px, py + k + 0.004, 1.06 + k), 0.24, RED)]
    a.part("First", o, col=[(px, py, 1.06 + k, 0.36, 0.36, 0.36)], made="wood", on=["Plinth"], spec=["fall", 2.0, 6])
    g = 0.3
    a.part("Bell", frame("x", py + g, px - g, px + g, 1.05, 1.62, GOLD, w=0.02, deep=0.02) + frame("x", py - g, px - g, px + g, 1.05, 1.62, GOLD, w=0.02, deep=0.02) + frame("y", px - g, py - g, py + g, 1.05, 1.62, GOLD, w=0.02, deep=0.02) + frame("y", px + g, py - g, py + g, 1.05, 1.62, GOLD, w=0.02, deep=0.02) + [bx(px - g, px + g, py - g, py + g, 1.62, 1.64, GOLD)],
           col=[(px, py, 1.34, 0.62, 0.62, 0.6)], made="glass", on=["Plinth"], spec=["burst", 1.5, 4, [2, 2, 2]])
    # lamps on long cords, and boards that tell one how far it still is
    for i, (x, y, z, top, own) in enumerate(((-6.3, 3.4, 6.0, 12.0, "ATop0"), (6.2, 3.0, 6.0, 12.0, "ATop2"), (0.3, 4.6, 7.6, 12.0, "ATop1"), (0.0, 0.7, 5.3, 7.25, "BTop1"), (0.5, -2.4, 3.15, 3.95, "CTop1"))):
        a.part("Lamp%d" % i, [cyl(0.012, top - z, (x, y, (top + z) / 2), BLACK, verts=5), cone(0.32, 0.06, 0.26, (x, y, z), TEAL, verts=14), ball(0.12, (x, y, z - 0.12), G("#FFE2B0", 3.0), seg=10, rings=6)], ghost=True, made="metal", on=[own])
        if i in (2, 3, 4):
            a.light(x, y, z - 0.35, "#FFDDA8", 2.2 if i == 2 else 1.6, 11.0 if i == 2 else 6.0)
    for i, (x, y, f, l) in enumerate(((-4.6, 5.0, (0.3, 1), ("CRATE 1", "OF 4", "", "PLEASE KEEP", "LOOKING")), (2.7, 1.2, (-0.2, 1), ("CRATE 2", "OF 4", "", "(IT IS WORTH", "IT)")), (-1.9, 13.2, (-0.3, 1), ("THE BIGGEST CRATE", "IN THE WORLD", "", "CONTENTS: A CRATE", "ADULTS $0 CRATES $4")))):
        q = [bx(-0.62, 0.62, -0.03, 0.03, 0.75, 1.75, F("#23405E", 0.6)), bx(-0.05, 0.05, -0.05, 0.0, 0.0, 0.75, STEEL), cyl(0.24, 0.04, (0, 0, 0.02), STEEL, verts=14)]
        for j, s in enumerate(l):
            if s:
                q.append(words(s, (0, 0.034, 1.62 - j * 0.17), min(0.17, 1.9 / max(len(s), 1)), CREAM if j < 2 else SUN))
        t = math.degrees(math.atan2(-f[0], f[1]))
        a.part("Told%d" % i, turn(q, t, (x, y, 0.05 if i < 2 else 0.0)), col=[(x, y, 0.9, 0.9, 0.3, 1.7)], made="metal", spec=["topple", 2.5, 14])
    a.spot("who:ped_tourist:film|phone", -3.6, 6.2, 0.05, (0.6, -1))
    a.spot("who:ped_grandpa:behind", 2.8, 4.6, 0.05, (-0.3, -1))
    a.spot("who:ped_teacher:point", -1.6, 3.0, 0.05, (0.4, 1))
    a.spot("who:ped_student:phone2|cross", -2.4, 4.4, 0.05, (0.4, -1))
    a.spot("who:ped_nun:clasp", 0.9, -1.75, 0.05, (0, -1))
    a.spot("p:rope_post", -0.5, -2.75, 0.05)
    a.spot("p:rope_post", 1.4, -2.75, 0.05)
    a.save()


def cr_gift():
    a = Arch("cr_gift")
    unit(a, "A", "blue", "counter", (0, -1.0, 0), sign=("EXIT THROUGH THE GIFT CRATE", 0.36, SUN))
    rng = random.Random(4)
    o = []
    for r, z in enumerate((0.9, 1.45, 2.0)):
        o.append(bx(-2.7, 2.5, -2.05, -1.72, z, z + 0.03, BOARDS))
        for i in range(11):
            s = rng.uniform(0.1, 0.16)
            x = -2.5 + i * 0.47
            o += [bx(x - s, x + s, -1.88 - s, -1.88 + s, z + 0.03, z + 0.03 + 2 * s, PINE)] + [bx(x + k * s - 0.012, x + k * s + 0.012, -1.88 + s, -1.88 + s + 0.012, z + 0.03, z + 0.03 + 2 * s, PINE2) for k in (-1, 1)]
    a.part("Shelves", o, col=[(-0.1, -1.88, 1.5, 5.2, 0.34, 1.3)], made="wood", on=["ABack"], spec=["burst", 2.5, 40, [4, 1, 2]])
    a.part("Tags", [round_box(-2.2 + i * 0.7, -1.75 + i * 0.7, 0.2, 0.52, 1.1, 1.38, PINE) for i in range(5)] + [words("$%d" % p, (-1.975 + i * 0.7, 0.525, 1.24), 0.14, RED) for i, p in enumerate((9, 19, 29, 39, 4))], made="wood", on=["AFront"], ghost=True)
    a.spot("who:ped_shop|ped_mime:till|clasp", -0.6, -0.95, 0.17, (0, 1))
    a.spot("who:ped_lady|ped_beach:bag", -1.0, 1.6, 0.0, (0, -1))
    a.spot("who:ped_kid:point", 0.5, 1.5, 0.0, (0, -1))
    a.save()


# ------------------------------------------------------------------ the Claw

CX, CY0, CY1, CH = 7.0, -9.0, 0.0, 8.6       # half as wide as it is, its back, its front, how high its rails are
CHUTE = (3.9, 6.6, -3.2, -0.2)               # where the claw lets go (x0, x1, y0, y1)


def arrow(d, r, m):
    """A flat arrow lying on the ground, pointing to d degrees from +y, its middle at the origin."""
    p = [(0, r), (r * 0.8, 0.1 * r), (r * 0.32, 0.1 * r), (r * 0.32, -r * 0.8), (-r * 0.32, -r * 0.8), (-r * 0.32, 0.1 * r), (-r * 0.8, 0.1 * r)]
    n = len(p)
    o = raw([(x, y, 0.0) for x, y in p] + [(x, y, 0.012) for x, y in p], [tuple(range(n - 1, -1, -1)), tuple(range(n, 2 * n))] + [(i, (i + 1) % n, n + (i + 1) % n, n + i) for i in range(n)], m, "Arrow")
    return moved([o], Matrix.Rotation(rad(d), 4, "Z"))


def cr_claw():
    """THE CLAW: a claw machine, the size for movers. Two hands on the buttons is cheating; two movers is the idea."""
    a = Arch("cr_claw")
    WH = F("#F4EFE2", 0.5)
    corners = []
    for sx in (-1, 1):
        for y, n in ((CY0, "B"), (CY1, "F")):
            nm = "Col%s%d" % (n, sx > 0)
            corners.append(nm)
            o = [box((0.7, 0.7, CH + 0.2), (sx * CX, y, CH / 2 + 0.1), CLAWRED, bevel=0.08, segments=2)]
            o += [bx(sx * CX - 0.37, sx * CX + 0.37, y - 0.37, y + 0.37, 0.0, 0.5, BLACK)]
            for i in range(9):
                o += [ball(0.075, (sx * CX + kx * 0.37, y + ky * 0.37, 1.0 + i * 0.85), BULB, seg=7, rings=5) for kx, ky in ((0, 1 if n == "F" else -1), (sx, 0))]
            a.part(nm, o, col=[(sx * CX, y, CH / 2 + 0.1, 0.7, 0.7, CH + 0.2)], made="metal", spec=["topple", 8.0, 900])
    # the floor of it, soft
    a.part("Pit", [bx(-CX + 0.35, CX - 0.35, CY0 + 0.1, CY1 - 0.1, 0.0, 0.06, T("fabric", 1.4, "#A9D3E6", grime=0.15))], col=[(0, -4.5, 0.03, 2 * CX - 0.7, 8.8, 0.06)], made="wood", fixed=True)
    # glass, on a skirting board
    GH = 3.3

    def pane(n, axis, at, u0, u1):
        o = frame(axis, at, u0, u1, 0.55, GH, WH, w=0.09, deep=0.12)
        o += [bx(u0, u1, at - 0.09, at + 0.09, 0.0, 0.55, CLAWRED)] if axis == "x" else [bx(at - 0.09, at + 0.09, u0, u1, 0.0, 0.55, CLAWRED)]
        c = ((u0 + u1) / 2, at, GH / 2, u1 - u0, 0.1, GH) if axis == "x" else (at, (u0 + u1) / 2, GH / 2, 0.1, u1 - u0, GH)
        a.part(n, o, col=[c], made="glass", spec=["burst", 3.0, 60, [3, 1, 3] if axis == "x" else [1, 3, 3]])
    x0, x1 = -CX + 0.35, CHUTE[0] - 0.12
    for i in range(3):
        pane("Front%d" % i, "x", CY1, x0 + (x1 - x0) * i / 3, x0 + (x1 - x0) * (i + 1) / 3)
    for i in range(4):               # (the first of these is missing: that's how the staff get in)
        if i:
            b0, b1 = -CX + 0.35, CX - 0.35
            pane("Rear%d" % i, "x", CY0, b0 + (b1 - b0) * i / 4, b0 + (b1 - b0) * (i + 1) / 4)
    for sx in (-1, 1):
        for i in range(2):
            pane("Side%d%d" % (sx > 0, i), "y", sx * CX, CY0 + 0.35 + 4.15 * i, CY0 + 0.35 + 4.15 * (i + 1))
    # the chute: a slide in a corner, out through the front
    cx0, cx1, cy0, cy1 = CHUTE
    ZT = 1.7
    M_ = T("metal", 1.2, "#C9CFD3", grime=0.4)
    yo = 1.5
    sl = raw([(cx0, cy0, ZT - 0.1), (cx1, cy0, ZT - 0.1), (cx1, yo, 0.02), (cx0, yo, 0.02), (cx0, cy0, ZT), (cx1, cy0, ZT), (cx1, yo, 0.12), (cx0, yo, 0.12)], [(3, 2, 1, 0), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)], M_, "Slide")
    w = raw([(cx0, cy0, ZT), (cx1, cy0, ZT), (cx1, yo, 0.12), (cx0, yo, 0.12)], [(0, 1, 2, 3)], M_, "Slope", out=False)
    if w.data.polygons[0].normal.z < 0:
        w.data.flip_normals()
    a.part("Slide", [sl], walk=[w], made="metal", fixed=True)
    o = [bx(cx0 - 0.08, cx0 + 0.02, cy0, cy1 + 0.2, 0.06, ZT + 0.35, CLAWRED), bx(cx0 - 0.08, cx1, cy0 - 0.1, cy0, 0.06, ZT + 0.35, CLAWRED)]
    a.part("Cheeks", o, col=[(cx0 - 0.03, (cy0 + cy1 + 0.2) / 2, (ZT + 0.4) / 2, 0.1, cy1 + 0.2 - cy0, ZT + 0.3), ((cx0 + cx1) / 2, cy0 - 0.05, (ZT + 0.4) / 2, cx1 - cx0, 0.1, ZT + 0.3)], made="metal", spec=["shove", 7.0, 260])
    o = [bx(cx0 - 0.12, cx1 + 0.05, CY1 - 0.1, CY1 + 0.1, 3.35, 4.2, CLAWRED), words("PRIZES", ((cx0 + cx1) / 2, CY1 + 0.105, 3.87), 0.5, SUN, extrude=0.01), words("(YOURS NOW. SORRY.)", ((cx0 + cx1) / 2, CY1 + 0.105, 3.52), 0.17, CREAM)]
    n = 9
    for i in range(n):
        u = cx0 + (cx1 - cx0) * i / n
        o.append(bx(u + 0.01, u + (cx1 - cx0) / n - 0.01, CY1 - 0.02, CY1 + 0.0, 2.3 + 0.12 * (i % 2), 3.35, F("#E8D9A0", 0.4)))
    a.part("Flap", o, col=[((cx0 + cx1) / 2, CY1, 3.77, cx1 - cx0, 0.2, 0.85)], made="metal", on=["ColF1"], spec=["fall", 4.0, 60])
    # the rails, the frame on top, the name
    for y, n in ((CY0, "Back"), (CY1, "Front")):
        s = 1 if n == "Front" else -1
        a.part("Rail" + n, [bx(-CX - 0.35, CX + 0.35, y - 0.3, y + 0.3, CH + 0.2, CH + 0.8, CLAWRED), bx(-CX + 0.35, CX - 0.35, y - s * 0.5 - 0.1, y - s * 0.5 + 0.1, CH + 0.1, CH + 0.3, STEEL), bx(-CX + 0.35, CX - 0.35, min(y, y - s * 0.55), max(y, y - s * 0.55), CH + 0.3, CH + 0.36, STEEL)],
               col=[(0, y, CH + 0.5, 2 * CX + 0.7, 0.6, 0.6)], made="metal", on=[c for c in corners if c[3] == n[0]], spec=["fall", 6.0, 700])
    for sx in (-1, 1):
        a.part("Beam%d" % (sx > 0), [bx(sx * CX - 0.3, sx * CX + 0.3, CY0 + 0.3, CY1 - 0.3, CH + 0.2, CH + 0.8, CLAWRED)], col="box", made="metal", on=[c for c in corners if c[4] == str(int(sx > 0))], spec=["fall", 6.0, 400])
    for s, y, on in ((1, CY1, "RailFront"), (-1, CY0, "RailBack")):
        z = CH + 0.8
        o = [box((11.0, 0.5, 2.5), (0, y, z + 1.25), F("#23405E", 0.5), bevel=0.15, segments=2), box((10.5, 0.54, 2.0), (0, y, z + 1.25), F("#F5EEDC", 0.6), bevel=0.1, segments=1)]
        o += [letters("THE CLAW", (0, y + s * 0.28, z + 1.4), 1.6, RED, face=(0, s), extrude=0.05), words("YOU VERY NEARLY HAD IT", (0, y + s * 0.275, z + 0.5), 0.34, INK, face=(0, s), extrude=0.01)]
        for i in range(22):
            o += [ball(0.08, (-5.25 + i * 0.5, y + s * 0.27, z + zz), BULB, seg=7, rings=5) for zz in (0.14, 2.36)]
        a.part("Name" + ("F" if s > 0 else "B"), o, col=[(0, y, z + 1.25, 11.0, 0.5, 2.5)], made="metal", on=[on], spec=["fall", 5.0, 260])
    # the console: arrows to stand on. (Looking at the glass from in front, your left is +x.)
    P = 0.72
    pads = {"left": (0.6, 3.4, -90), "right": (-3.0, 3.4, 90), "far": (-1.2, 2.45, 180), "near": (-1.2, 4.35, 0)}
    o = [bx(-6.6, 2.0, 1.2, 5.6, 0.0, 0.05, T("metal", 1.2, "#5E676E", grime=0.5))] + [bx(-6.6, 2.0, y - 0.05, y + 0.05, 0.05, 0.056, YEL) for y in (1.3, 5.5)] + [bx(x - 0.05, x + 0.05, 1.35, 5.45, 0.05, 0.056, YEL) for x in (-6.5, 1.9)]
    a.part("Dance", o, col=[(-2.3, 3.4, 0.025, 8.6, 4.4, 0.05)], made="metal", fixed=True)
    for n, (x, y, d) in pads.items():
        q = [box((2 * P, 2 * P, 0.07), (x, y, 0.085), F("#2F7FB8", 0.4), bevel=0.02, segments=1)] + moved(arrow(d, 0.55, CREAM), Matrix.Translation((x, y, 0.118)))
        a.part("Pad_" + n, q, col=[(x, y, 0.085, 2 * P, 2 * P, 0.07)], made="metal", fixed=True)
        a.spot("pad:" + n, x, y, 0.12)
    x, y = -5.2, 3.4
    q = [cyl(0.95, 0.09, (x, y, 0.095), RED, verts=28), cyl(1.05, 0.06, (x, y, 0.08), CREAM, verts=28)]
    t = words("DROP", (0, 0, 0), 0.6, CREAM)
    q += moved([t], Matrix.Translation((x, y, 0.143)) @ Matrix.Rotation(-R90, 4, "X"))
    a.part("Pad_drop", q, col=[(x, y, 0.09, 1.7, 1.7, 0.1)], made="metal", fixed=True)
    a.spot("pad:drop", x, y, 0.15)
    # how it's done
    o = [bx(-0.9, 0.9, -0.06, 0.0, 0.5, 2.5, F("#23405E", 0.6)), bx(-0.05, 0.05, -0.12, -0.06, 0.0, 2.4, STEEL), bx(-0.4, 0.4, -0.3, 0.2, 0.0, 0.05, STEEL)]
    for j, (s, k, m) in enumerate((("HOW TO WIN", 0.26, SUN), ("1. STAND ON AN ARROW", 0.145, CREAM), ("2. PANIC", 0.145, CREAM), ("3. STAND ON DROP", 0.145, CREAM), ("4. BLAME THE OTHERS", 0.145, CREAM), ("COIN SLOT JAMMED", 0.13, SUN), ("SINCE 2009: FREE PLAY", 0.13, SUN))):
        o.append(words(s, (0, 0.004, 2.28 - j * 0.24 - (0.06 if j else 0)), k, m))
    a.part("Rules", turn(o, -25.0, (2.9, 4.6, 0.0)), col=[(2.9, 4.6, 1.3, 1.6, 0.4, 2.5)], made="metal", spec=["topple", 3.0, 40])
    a.part("Staff", [bx(-6.4, -5.0, CY0 - 0.42, CY0 - 0.38, 2.4, 3.1, CREAM), words("STAFF ONLY", (-5.7, CY0 - 0.425, 2.86), 0.2, RED, face=(0, -1)), words("(AND PRIZES)", (-5.7, CY0 - 0.425, 2.58), 0.15, INK, face=(0, -1)), bx(-6.6, -4.8, CY0 - 0.38, CY0 - 0.3, 3.1, 3.2, STEEL)], made="metal", on=["ColB0"], ghost=True)
    for sx in (-1, 1):
        a.light(sx * 3.4, -4.5, CH - 0.4, "#FFE9C4", 2.4, 11.0, night=True)
    a.spot("who:ped_parent:akimbo|cross", 3.4, 6.6, 0.0, (0.1, -1))
    a.spot("who:ped_girl:cheer", 2.4, 7.2, 0.0, (0.0, -1))
    a.spot("who:ped_worker:lean", -7.6, 2.0, 0.0, (1, 0.2))
    a.save()


def cr_bridge():
    """The beam that runs on the rails (along y; its middle under z = 0)."""
    a = Arch("cr_bridge")
    L_ = 8.0
    o = [bx(-0.55, -0.3, -L_ / 2, L_ / 2, -0.25, 0.1, YEL), bx(0.3, 0.55, -L_ / 2, L_ / 2, -0.25, 0.1, YEL)]
    for s in (-1, 1):
        o += [bx(-0.75, 0.75, s * L_ / 2 - 0.2, s * L_ / 2 + 0.2, -0.3, 0.15, BLACK)] + [cyl(0.14, 0.1, (x, s * (L_ / 2 + 0.02), 0.05), STEEL, rot=(R90, 0, 0), verts=12) for x in (-0.5, 0.5)]
    a.part("Bridge", o, made="metal", ghost=True, fixed=True)
    a.save()


def cr_trolley():
    a = Arch("cr_trolley")
    o = [bx(-0.62, 0.62, -0.55, 0.55, 0.1, 0.22, BLACK), box((0.9, 0.8, 0.5), (0, 0, 0.45), CLAWRED, bevel=0.06, segments=2), cyl(0.16, 0.5, (0, 0, -0.08), STEEL, rot=(0, R90, 0), verts=14), cyl(0.07, 0.12, (0, 0, 0.76), B("#FFB02E", 4.0, "blink", 0.0), verts=10)]
    a.part("Trolley", o, made="metal", ghost=True, fixed=True)
    a.save()


def cr_head():
    """What the fingers hang from; the rope's end at the origin."""
    a = Arch("cr_head")
    o = [cyl(0.05, 0.2, (0, 0, -0.1), STEEL, verts=10), cone(0.34, 0.16, 0.24, (0, 0, -0.3), YEL, verts=18), cyl(0.36, 0.22, (0, 0, -0.53), CLAWRED, verts=18), cyl(0.2, 0.16, (0, 0, -0.7), STEEL, verts=14)]
    for i in range(4):
        t = i * math.pi / 2 + math.pi / 4
        o += moved([bx(0.3, 0.44, -0.07, 0.07, -0.64, -0.46, STEEL)], Matrix.Rotation(t, 4, "Z"))
    a.part("Head", o, made="metal", ghost=True, fixed=True)
    a.save()


def cr_finger():
    """One finger, hinged at the origin, hanging out along +x and back in."""
    a = Arch("cr_finger")
    pts = [Vector((0, 0, 0)), Vector((0.26, 0, -0.16)), Vector((0.40, 0, -0.44)), Vector((0.40, 0, -0.76)), Vector((0.24, 0, -1.02)), Vector((0.02, 0, -1.14))]
    o = [beam(p, q, 0.1 if i < 4 else 0.075, STEEL if i % 2 else F("#B9C1C7", 0.35, 0.6)) for i, (p, q) in enumerate(zip(pts, pts[1:]))]
    o += [cyl(0.075, 0.16, tuple(p), CLAWRED if i == 0 else STEEL, rot=(R90, 0, 0), verts=10) for i, p in enumerate(pts[:-1])] + [ball(0.07, tuple(pts[-1]), RUBBER, seg=8, rings=5)]
    a.part("Finger", o, made="metal", ghost=True, fixed=True)
    a.save()


# ------------------------------------------------------------------ the Forklift Academy

def cr_academy():
    """A classroom. The hole in its wall is the final exam."""
    a = Arch("cr_academy")
    S_ = T("siding", 1.8, "#F0C95A", grime=0.4)
    W_, D_, H_ = 11.0, 6.4, 3.4
    x, y = W_ / 2, D_ / 2
    a.part("Floor", [bx(-x, x, -y, y, 0.0, 0.1, T("concrete", 3.0, "#CFC8BA", grime=0.4))], col="box", made="stone", fixed=True)
    a.part("Back", wall("x", -y + 0.08, 0.16, -x, x, 0.1, H_, S_, inner=LINING)[0], col=[(0, -y + 0.08, H_ / 2, W_, 0.16, H_)], made="wood", spec=["burst", 5.0, 420, [5, 1, 2]])
    for s, n in ((-1, "West"), (1, "East")):
        o = [bx(min(s * x, s * (x - 0.16)), max(s * x, s * (x - 0.16)), -y + 0.16, y - 0.16, 0.1, H_, S_)]
        a.part(n, o, col="box", made="wood", spec=["burst", 5.0, 240, [1, 3, 2]])
    # the front: a door, a window, and a forklift-shaped hole (its outline, slice by slice: from the forks to the counterweight)
    prof = [(-3.6, 0.16, 0.32), (-3.1, 0.16, 0.34), (-2.65, 0.16, 0.36), (-2.62, 0.14, 2.62), (-2.28, 0.14, 2.62), (-2.25, 0.14, 1.05), (-1.95, 0.12, 1.15), (-1.82, 0.12, 2.25), (-1.6, 0.12, 2.42), (-0.75, 0.12, 2.42), (-0.62, 0.12, 2.3), (-0.5, 0.12, 1.45), (0.1, 0.13, 1.38), (0.25, 0.2, 1.2), (0.3, 0.3, 1.0)]
    o, c = [], []
    Y = y - 0.08

    def slab_(p, zs):
        """A piece of the wall between two slices: (u0, u1, bottom0, top0, bottom1, top1)."""
        u0, u1, b0, t0, b1, t1 = p
        v = [(u0, Y - 0.08, b0), (u1, Y - 0.08, b1), (u1, Y - 0.08, t1), (u0, Y - 0.08, t0), (u0, Y + 0.08, b0), (u1, Y + 0.08, b1), (u1, Y + 0.08, t1), (u0, Y + 0.08, t0)]
        return raw(v, [(3, 2, 1, 0), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)], S_, "Slab")
    for (u0, a0, b0), (u1, a1, b1) in zip(prof, prof[1:]):
        o.append(slab_((u0, u1, b0, H_, b1, H_), 0))
    o += [bx(-x, prof[0][0], Y - 0.08, Y + 0.08, 0.1, H_, S_), bx(prof[-1][0], 1.0, Y - 0.08, Y + 0.08, 0.1, H_, S_)]
    c = [((-x + prof[0][0]) / 2, Y, H_ / 2, x + prof[0][0], 0.16, H_), (0.65, Y, H_ / 2, 0.7, 0.16, H_), (-3.1, Y, 1.9, 1.0, 0.16, 3.0), (-1.1, Y, 3.0, 2.8, 0.16, 0.8), (-0.1, Y, 2.4, 0.7, 0.16, 2.0)]
    a.part("FrontHole", o, col=c, made="wood", spec=["burst", 5.0, 240, [4, 1, 2]])
    ho = [(1.4, 2.35, 0.1, 2.3), (3.0, 4.8, 1.0, 2.3)]
    o = [bx(1.0, 1.4, Y - 0.08, Y + 0.08, 0.1, H_, S_), bx(1.4, 2.35, Y - 0.08, Y + 0.08, 2.3, H_, S_), bx(2.35, 3.0, Y - 0.08, Y + 0.08, 0.1, H_, S_), bx(3.0, 4.8, Y - 0.08, Y + 0.08, 0.1, 1.0, S_), bx(3.0, 4.8, Y - 0.08, Y + 0.08, 2.3, H_, S_), bx(4.8, x, Y - 0.08, Y + 0.08, 0.1, H_, S_)]
    o += frame("x", Y, 3.0, 4.8, 1.0, 2.3, WHITE, w=0.08, deep=0.2, bars_u=1) + [bx(1.36, 1.44, Y - 0.11, Y + 0.11, 0.1, 2.3, WHITE), bx(2.31, 2.39, Y - 0.11, Y + 0.11, 0.1, 2.3, WHITE), bx(1.44, 2.31, Y - 0.11, Y + 0.11, 2.22, 2.3, WHITE)]
    a.part("FrontDoor", o, col=[(1.2, Y, H_ / 2, 0.4, 0.16, H_), (1.87, Y, 2.85, 0.95, 0.16, 1.1), (2.67, Y, H_ / 2, 0.65, 0.16, H_), (3.9, Y, 0.55, 1.8, 0.16, 0.9), (3.9, Y, 2.85, 1.8, 0.16, 1.1), (3.9, Y, 1.65, 1.8, 0.04, 1.3), (5.15, Y, H_ / 2, 0.7, 0.16, H_)], made="wood", spec=["burst", 5.0, 240, [4, 1, 2]])
    walls = ["Back", "West", "East", "FrontHole", "FrontDoor"]
    for i in range(2):
        a.part("Roof%d" % i, [bx(-x - 0.3 if i == 0 else 0.0, 0.0 if i == 0 else x + 0.3, -y - 0.3, y + 0.5, H_, H_ + 0.18, T("metal", 1.4, "#5E676E", grime=0.6))], col="box", made="metal", on=["Back", "West", "FrontHole"] if i == 0 else ["Back", "East", "FrontDoor"], spec=["fall", 3.5, 400])
    z = H_ + 0.18
    o = [bx(-4.6, 4.6, y + 0.3, y + 0.42, z, z + 1.9, F("#23405E", 0.6)), letters("FORKLIFT ACADEMY", (0, y + 0.425, z + 1.3), 0.82, SUN, extrude=0.03), words("EVERYBODY PASSES. EVENTUALLY. THROUGH SOMETHING.", (0, y + 0.425, z + 0.5), 0.28, CREAM, extrude=0.01)] + [beam((k, y - 1.2, z), (k, y + 0.3, z + 1.5), 0.06, STEEL) for k in (-4.0, 0.0, 4.0)]
    a.part("Name", o, col=[(0, y + 0.36, z + 0.95, 9.2, 0.14, 1.9)], made="wood", on=["Roof0", "Roof1"], spec=["fall", 3.0, 90])
    # inside: what's taught
    o = [bx(-2.4, 2.0, -y + 0.17, -y + 0.22, 0.9, 2.5, F("#2F4A3E", 0.8)), bx(-2.5, 2.1, -y + 0.17, -y + 0.27, 0.82, 0.9, WOOD)]
    for j, (s, k) in enumerate((("LESSON 1: THE PEDAL THAT STOPS IT", 0.17), ("LESSON 2: WHY YOU NEED LESSON 1", 0.17), ("LESSON 3: INSURANCE", 0.17), ("(door is on the RIGHT, Kevin)", 0.15))):
        o.append(words(s, (-0.2, -y + 0.226, 2.25 - j * 0.33), k, CREAM))
    a.part("Blackboard", o, col=[(-0.2, -y + 0.22, 1.66, 4.6, 0.1, 1.68)], made="wood", on=["Back"], spec=["fall", 3.0, 30])
    rng = random.Random(3)
    a.part("Rubble", [box((rng.uniform(0.1, 0.35), rng.uniform(0.08, 0.2), rng.uniform(0.03, 0.08)), (rng.uniform(-3.6, 0.4), y + rng.uniform(0.2, 1.6), 0.04), S_, rot=(0, 0, rng.random() * 3)) for _ in range(22)], ghost=True, made="wood", fixed=True)
    a.light(0, 0, 3.0, "#FFF1DC", 1.4, 7.5, night=True)
    for i in range(3):
        a.spot("p:school_desk", -3.4 + i * 1.9, 0.2, 0.1, (0, 1))
    a.spot("sit:ped_worker:slouch:0.44", -1.5, 0.75, 0.1, (0, -1))
    a.spot("who:ped_teacher:cross", 2.8, -1.9, 0.1, (-0.5, 1))
    a.spot("p:filing_cabinet", 4.7, -2.6, 0.1, (0, 1))
    a.spot("p:trophy", 4.7, -0.5, 0.1, (0, 1))
    a.save()


def cr_zero():
    """How long it's been."""
    a = Arch("cr_zero")
    for s in (-1, 1):
        a.part("Leg%d" % (s > 0), [bx(s * 1.9 - 0.08, s * 1.9 + 0.08, -0.08, 0.08, 0.0, 3.6, STEEL)], col="box", made="metal", spec=["topple", 5.0, 60])
    o = [bx(-2.3, 2.3, -0.05, 0.05, 1.2, 3.8, F("#3F8F5B", 0.6)), bx(-2.2, 2.2, 0.05, 0.055, 1.3, 3.7, CREAM), words("THIS YARD HAS WORKED", (0, 0.06, 3.42), 0.28, INK), bx(-1.7, -0.45, 0.055, 0.075, 1.95, 3.15, BLACK), letters("0", (-1.08, 0.08, 2.55), 1.1, SUN, extrude=0.01), words("DAYS", (0.75, 0.06, 2.75), 0.55, RED), words("WITHOUT AN", (0.75, 0.06, 2.32), 0.26, INK), words("ACCIDENT.  RECORD: 1 (A SUNDAY)", (0, 0.06, 1.62), 0.215, INK)]
    a.part("Board", o, col=[(0, 0, 2.5, 4.6, 0.12, 2.6)], made="metal", on=["Leg0", "Leg1"], spec=["fall", 4.0, 90])
    a.save()


def cr_over():
    """The way onto the bridge: BRIDGE OVER TROUBLED CARGO, and some of that."""
    a = Arch("cr_over")
    BL, SG = F("#2F6FA8", 0.5, 0.3), T("siding", 2.4, "#24507C", grime=0.4)
    for s in (-1, 1):
        x = s * 5.35
        o = [bx(x - 0.42, x + 0.42, -0.5, 0.5, -3.0, 0.5, CONC)] + [bx(x + u - 0.09, x + u + 0.09, v - 0.09, v + 0.09, 0.5, 6.5, BL) for u in (-0.26, 0.26) for v in (-0.3, 0.3)]
        for i in range(6):
            z = 0.7 + i
            o += [beam((x - 0.26, v, z), (x + 0.26, v, z + 0.9), 0.05, BL) for v in (-0.3, 0.3)] + [beam((x + u, -0.3, z + 0.9), (x + u, 0.3, z), 0.05, BL) for u in (-0.26, 0.26)]
        o += [bx(x - 0.44, x + 0.44, -0.52, 0.52, 0.5 + i * 0.36, 0.68 + i * 0.36, YEL if i % 2 == 0 else BLACK) for i in range(3)]
        a.part("Post%d" % (s > 0), o, col=[(x, 0, 1.75, 0.84, 1.0, 9.5)], made="metal", spec=["topple", 9.0, 900])
    o = [bx(-6.1, 6.1, -0.36, 0.36, 6.5, 6.64, BL), bx(-6.1, 6.1, -0.36, 0.36, 5.3, 5.42, BL), bx(-5.9, 5.9, 0.36, 0.44, 5.1, 6.9, SG), bx(-5.9, 5.9, -0.44, -0.36, 5.1, 6.9, SG)]
    for s in (-1, 1):
        o += [bx(-5.98, 5.98, min(s * 0.36, s * 0.48), max(s * 0.36, s * 0.48), z, z + 0.09, CREAM) for z in (5.03, 6.88)]
    o += [words("BRIDGE OVER", (0, 0.445, 6.56), 0.42, SUN, face=(0, 1), extrude=0.02), letters("TROUBLED CARGO", (0, 0.445, 5.98), 0.92, CREAM, face=(0, 1), extrude=0.05), words("please hold on to your couch", (0, 0.445, 5.36), 0.27, CREAM, face=(0, 1), extrude=0.01),
          letters("GOODBYE, CRATE ISLAND", (0, -0.445, 6.2), 0.72, CREAM, face=(0, -1), extrude=0.04), words("you've been unpacked", (0, -0.445, 5.52), 0.34, SUN, face=(0, -1), extrude=0.02)]
    a.part("Sign", o, col=[(0, 0, 5.95, 12.2, 0.9, 1.9)], made="metal", on=["Post0", "Post1"], spec=["fall", 5.0, 1300])

    def small(s, at, tilt, m, txt):
        q = [bx(-s / 2, s / 2, -s / 2, s / 2, 0.02, s, m)] + [bx(x - 0.05, x + 0.05, y - 0.05, y + 0.05, 0.0, s + 0.02, PINE2) for x in (-s / 2, s / 2) for y in (-s / 2, s / 2)]
        q += [bx(-s / 2 - 0.04, s / 2 + 0.04, min(k * s / 2, k * (s / 2 + 0.05)), max(k * s / 2, k * (s / 2 + 0.05)), z, z + 0.12, PINE2) for k in (-1, 1) for z in (0.0, s - 0.12)] + [words(txt, (0, k * (s / 2 + 0.012), s / 2), s * 0.24, RED, face=(0, k)) for k in (-1, 1)]
        return moved(q, Matrix.Translation(at) @ Matrix.Rotation(rad(tilt[1]), 4, "Y") @ Matrix.Rotation(rad(tilt[0]), 4, "Z"))
    for n, s, at, tilt, m, txt in (("A", 1.0, (-4.3, 0, 6.97), (8, 0), PINE, "FRAGILE"), ("B", 0.8, (-3.2, 0, 6.97), (-14, 0), PINE, "THIS WAY UP"), ("C", 0.72, (-3.9, 0.05, 7.99), (24, 0), PINE, "OOPS"), ("D", 1.1, (4.9, 0, 6.97), (-6, 7), PINE, "PIANO")):
        a.part("Box" + n, small(s, at, tilt, m, txt), col=[(at[0], at[1], at[2] + s / 2, s, s, s)], made="wood", on=["BoxA"] if n == "C" else ["Sign"], spec=["burst", 4.0, 30 + 90 * (n == "D"), [2, 2, 2]])
    # (and one that didn't make it)
    a.part("Rope", [beam((2.2, 0.2, 5.1), (2.2, 0.2, 4.35), 0.03, OLDWOOD)] + small(0.5, (2.2, 0.2, 3.84), (30, 12), PINE, "HELP"), ghost=True, made="wood", on=["Sign"])
    for s in (-1, 1):
        a.light(s * 3.0, 1.6, 6.0, "#FFE9C4", 1.6, 7.0, night=True)
    a.save()


def cr_toll():
    """The toll booth at the end of the bridge. The toll is one couch. They have a few by now."""
    a = Arch("cr_toll")
    WL, RF = T("siding", 1.6, "#F0EADB", grime=0.4), F("#C8433A", 0.5)
    a.part("Floor", [bx(-1.6, 1.6, -1.5, 1.5, 0.0, 0.14, CONC)] + [bx(-1.6 + i * 0.4, -1.2 + i * 0.4, 1.5, 1.52, 0.0, 0.14, YEL if i % 2 else BLACK) for i in range(8)], col=[(0, 0, 0.07, 3.2, 3.0, 0.14)], made="stone", fixed=True)
    o = [bx(-1.2, 1.2, 0.9, 1.0, 0.14, 1.05, WL), bx(-1.2, -1.1, -1.0, 0.9, 0.14, 1.05, WL), bx(1.1, 1.2, -1.0, 0.9, 0.14, 1.05, WL), bx(-1.2, 0.1, -1.1, -1.0, 0.14, 2.4, WL)]
    o += [bx(x - 0.06, x + 0.06, y - 0.06, y + 0.06, 0.14, 2.4, RF) for x in (-1.15, 1.15) for y in (-1.05, 0.95)] + [bx(-1.3, 1.3, 0.85, 1.3, 1.05, 1.11, BOARDS)]
    o += [words("EXACT COUCH ONLY", (0, 1.005, 0.62), 0.26, RED, face=(0, 1), extrude=0.01)]
    a.part("Booth", o, col=[(0, 0.95, 0.6, 2.4, 0.12, 0.92), (-1.15, -0.05, 0.6, 0.12, 2.0, 0.92), (1.15, -0.05, 0.6, 0.12, 2.0, 0.92), (-0.55, -1.05, 1.27, 1.3, 0.12, 2.26), (0, 1.08, 1.08, 2.6, 0.45, 0.06)], made="wood", spec=["burst", 4.5, 260, [3, 2, 2]])
    r = [bx(-1.7 + i * 0.4, -1.3 + i * 0.4, -1.5, 1.6, 2.4, 2.5, RF if i % 2 == 0 else CREAM) for i in range(9)] + [cyl(0.2, 0.42, (-1.5 + i * 0.4 + 0.0, 1.6, 2.4), RF if i % 2 == 0 else CREAM, verts=12, rot=(0, R90, 0)) for i in range(9)]
    r += [bx(-1.6, 1.6, 0.3, 0.42, 2.5, 3.5, WL), bx(-1.66, 1.66, 0.28, 0.44, 2.5, 2.56, RF), bx(-1.66, 1.66, 0.28, 0.44, 3.46, 3.52, RF),
          letters("TOLL: 1 COUCH", (0, 0.425, 3.1), 0.42, INK, face=(0, 1), extrude=0.02), words("armchairs half price", (0, 0.425, 2.74), 0.2, RED, face=(0, 1)), words("NO CHANGE GIVEN", (0, 0.295, 3.0), 0.3, INK, face=(0, -1))]
    a.part("Roof", r, col=[(0, 0.05, 2.48, 3.6, 3.2, 0.22), (0, 0.36, 3.0, 3.2, 0.14, 1.0)], made="wood", on=["Booth"], spec=["burst", 3.5, 120, [3, 2, 1]])
    a.part("Bell", [cyl(0.09, 0.05, (0.7, 1.1, 1.14), CHROME, verts=14, r2=0.03), cyl(0.02, 0.05, (0.7, 1.1, 1.18), CHROME, verts=8)], ghost=True, made="metal", on=["Booth"])
    # the barrier. It's up. It's been up since the first lorry
    x0 = 2.0
    a.part("Stump", [bx(x0 - 0.17, x0 + 0.17, 1.05, 1.4, 0.0, 1.05, YEL)], col=[(x0, 1.22, 0.52, 0.34, 0.35, 1.05)], made="metal", spec=["topple", 4.0, 40])
    M = Matrix.Translation((x0, 1.46, 0.95)) @ Matrix.Rotation(rad(78), 4, "X")
    a.part("Arm", moved([bx(-0.06, 0.06, 0.1 + i * 0.6, 0.7 + i * 0.6, -0.04, 0.04, RED if i % 2 else CREAM) for i in range(7)], M), made="wood", on=["Stump"], spec=["burst", 1.2, 7, [1, 3, 1]], ghost=True)
    a.light(0, 0, 2.2, "#FFE2B0", 1.3, 5.0, night=True)
    a.spot("who:ped_guard|ped_grandpa:slouch|cross", 0.0, 0.35, 0.14, (0, 1))
    a.save()


def cr_pallets():
    """The leaning tower of pallets. Nobody remembers who put down the first one."""
    a = Arch("cr_pallets")
    rng = random.Random(77)
    M2 = T("cardboard", 1.2, "#F4DDB4", grime=0.6)
    def pallet(z, dx, dy, t, m):
        q = [bx(-0.6, 0.6, -0.5 + i * 0.215, -0.5 + i * 0.215 + 0.14, 0.125, 0.15, m) for i in range(5)] + [bx(-0.6, 0.6, -0.5 + k * 0.44, -0.38 + k * 0.44, 0.025, 0.125, m) for k in range(3)] + [bx(-0.6 + k * 0.54, -0.48 + k * 0.54, -0.5, 0.5, 0.0, 0.025, m) for k in range(3)]
        return moved(q, Matrix.Translation((dx, dy, z)) @ Matrix.Rotation(t, 4, "Z"))
    z, dx, dy = 0.0, 0.0, 0.0
    last = None
    ms = [M2, T("cardboard", 1.2, "#D8BE96", grime=0.6), T("siding", 1.2, "#6FA0B8", grime=0.6)]
    for g in range(10):
        o = []
        z0, x0, y0 = z, dx, dy
        for i in range(5):
            o += pallet(z, dx, dy, rng.gauss(0, 0.09) + (0.8 if rng.random() < 0.06 else 0), ms[rng.choice((0, 0, 1, 1, 2))])
            z += 0.152
            dx += 0.017 + rng.uniform(-0.03, 0.03)
            dy += rng.uniform(-0.03, 0.03)
        a.part("Lot%d" % g, o, col=[((x0 + dx) / 2, (y0 + dy) / 2, (z0 + z) / 2, 1.2, 1.0, z - z0 - 0.004)], made="wood", on=[last] if last else None, spec=["fall", 2.5, 90] if last else ["burst", 3.0, 90, [2, 2, 3]])
        last = "Lot%d" % g
    a.part("Flag", [cyl(0.02, 1.1, (dx, dy, z + 0.55), STEEL, verts=6), raw([(dx, dy - 0.01, z + 1.1), (dx, dy - 0.01, z + 0.72), (dx + 0.6, dy - 0.01, z + 0.9), (dx, dy + 0.01, z + 1.1), (dx, dy + 0.01, z + 0.72), (dx + 0.6, dy + 0.01, z + 0.9)], [(0, 1, 2), (5, 4, 3), (0, 3, 4, 1), (1, 4, 5, 2), (2, 5, 3, 0)], RED, "Flag")], ghost=True, made="metal", on=[last])
    a.save()


def cr_den():
    """At the end of a row, door ajar: somebody has made themselves comfortable."""
    a = Arch("cr_den")
    unit(a, "A", "green", "open", (0, 0, 0), ends=("shut", "open"))
    m = tin("green")
    # (its front's there after all, in one piece)
    a.part("Side", moved(corr(-LONG / 2 + 0.14, LONG / 2 - 0.14, 0.14, HIGH - 0.1, m) + [bx(-LONG / 2 + 0.14, LONG / 2 - 0.14, -0.09, -0.052, 0.16, HIGH - 0.12, LINING)], Matrix.Translation((0, WIDE / 2 - 0.05, 0))), col=[(0, WIDE / 2 - 0.09, HIGH / 2, LONG - 0.28, 0.09, HIGH - 0.24)], made="metal", on=["AFloor"], spec=["burst", 5.0, 260, [4, 1, 2]])
    a.part("Doors", doors(m, 108.0), made="metal", on=["AFloor"], ghost=True)
    a.part("Note", [bx(1.4, 2.6, WIDE / 2 + 0.005, WIDE / 2 + 0.02, 1.0, 1.7, CARD), words("EMPTY", (2.0, WIDE / 2 + 0.022, 1.45), 0.26, INK), words("(HONEST)", (2.0, WIDE / 2 + 0.022, 1.18), 0.16, INK)], ghost=True, made="wood", on=["Side"])
    a.spot("p:couch", -0.9, -0.62, 0.17, (0, 1))
    a.spot("p:crt_tv", -0.9, 0.85, 0.17, (0, -1))
    a.spot("p:lamp", -2.6, -0.8, 0.17, (0, 1))
    a.spot("p:fridge", -2.5, 0.75, 0.17, (1, 0))
    a.spot("p:pizza_boxes", 0.9, 0.7, 0.17, (0, 1))
    a.spot("sit:ped_biker:slouch:0.42", -0.9, -0.6, 0.17, (0, 1))
    a.save()


ALL = {f.__name__: f for f in (cr_home_a, cr_home_b, cr_hotel, cr_food_a, cr_food_b, cr_stage, cr_arch, cr_planter, cr_rtg, cr_reach, cr_gate, cr_mast, cr_ducks, cr_raft, cr_big, cr_gift, cr_claw, cr_bridge, cr_over, cr_toll, cr_trolley, cr_head, cr_finger,
                               cr_academy, cr_zero, cr_pallets, cr_den)}

if __name__ == "__main__":
    main(ALL)
