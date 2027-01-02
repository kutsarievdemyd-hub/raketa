"""SMALL BOATS, for anybody who wants one: a speedboat, a bathtub with an outboard, a swan with pedals, and a couch on
a raft. The front is +Y, the waterline z = 0; every floor is above it (or the sea would be seen in there).
See arch_kit.py; how they float and where they're moored: godot/scripts/boat.gd, godot/scripts/boats.gd.

    cd pivot-game/tools; ONLY=bt_tub blender -b --python make_boats.py
"""
import math
import os
import random
import sys

from mathutils import Matrix, Vector  # noqa: E402

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from arch_kit import *  # noqa: E402,F401,F403
from make_country import CHROME, DARK, INK, STEEL, WHITE, YEL  # noqa: E402,F401
from make_harbour import hull  # noqa: E402
from make_market import CREAM, GOLD, OLDWOOD, WOOD, ball, cone, moved  # noqa: E402,F401
from make_shore import BLUE, PINK, RED, SUN, TEAL  # noqa: E402,F401

TEAK = T("planks", 1.4, "#D9A766", grime=0.2)
PALLET = T("planks", 1.6, "#D2B189", grime=0.5)
GEL = F("#F7F6F1", 0.25)
RUBBER = F("#1E2024", 0.8)
BLACK = F("#15171B", 0.35)
ENAMEL = F("#FBFAF5", 0.12)
FOAM = F("#FFFFFF", 0.9)
DRUM = F("#2F7FC1", 0.45)
ORANGE = F("#F2902B", 0.5)
COUCH = T("fabric", 0.8, "#D9584A", grime=0.25)
COUCH2 = T("fabric", 0.8, "#E9725F", grime=0.25)
LEATHER = F("#E8E1D2", 0.55)
RUG = T("rug", 1.6, "#FFFFFF", grime=0.3)
GLASS = W("clear")
SHADE = L("#FFE3A8", 1.2, "#FFF0CF")
CURTAIN = F("#8FD3E8", 0.7, thin=True)


def round_box(size, at, m, r):
    """Something soft: so big, its middle there."""
    (w, d, h), (x, y, z) = size, at
    return bx(x - w / 2, x + w / 2, y - d / 2, y + d / 2, z - h / 2, z + h / 2, m, bevel=min(r, min(size) * 0.48), segments=2)


def pipe(path, r, m, n=6):
    return tube(path, r, m, None, n)


def bent(path, r, m, n):
    """A tube along a path that stays in the plane x = 0 (however steep: `pipe` twists where it goes straight up)."""
    v, f = [], []
    for i, p in enumerate(path):
        a, b = path[max(0, i - 1)], path[min(len(path) - 1, i + 1)]
        ty, tz = b[1] - a[1], b[2] - a[2]
        k = math.hypot(ty, tz)
        ny, nz = -tz / k, ty / k
        for j in range(n):
            q = j * math.tau / n
            v.append((r * math.cos(q), p[1] + r * math.sin(q) * ny, p[2] + r * math.sin(q) * nz))
    for i in range(len(path) - 1):
        for j in range(n):
            f.append((i * n + j, i * n + (j + 1) % n, (i + 1) * n + (j + 1) % n, (i + 1) * n + j))
    f += [tuple(range(n)), tuple((len(path) - 1) * n + j for j in reversed(range(n)))]
    return raw(v, f, m, "Bent", smooth=True, angle=60.0)


def outboard(y, z, k, cowl, text, x=0.0):
    """A motor clamped to the back of whatever will hold one."""
    o = [round_box((0.36 * k, 0.52 * k, 0.40 * k), (x, y - 0.26 * k, z + 0.40 * k), cowl, 0.09 * k),
         bx(x - 0.13 * k, x + 0.13 * k, y - 0.40 * k, y - 0.10 * k, z + 0.02, z + 0.24 * k, BLACK, bevel=0.02),
         bx(x - 0.05 * k, x + 0.05 * k, y - 0.34 * k, y - 0.14 * k, z - 0.85 * k, z + 0.1, BLACK, bevel=0.015),
         bx(x - 0.13 * k, x + 0.13 * k, y - 0.40 * k, y - 0.08 * k, z - 0.52 * k, z - 0.49 * k, BLACK, bevel=0.005),
         cyl(0.065 * k, 0.40 * k, (x, y - 0.24 * k, z - 0.80 * k), BLACK, verts=10, rot=(math.pi / 2, 0, 0)),
         bx(x - 0.12 * k, x + 0.12 * k, y - 0.10 * k, y + 0.06 * k, z - 0.12 * k, z + 0.16 * k, STEEL, bevel=0.01)]
    for i in range(3):
        o += moved([bx(-0.035 * k, 0.035 * k, -0.01, 0.01, 0.02, 0.17 * k, STEEL)], Matrix.Translation((x, y - 0.47 * k, z - 0.80 * k)) @ Matrix.Rotation(i * math.tau / 3, 4, "Y") @ Matrix.Rotation(0.5, 4, "Z"))
    if text:
        o.append(words(text, (x, y - 0.525 * k, z + 0.36 * k), 0.10 * k, CREAM, face=(0, -1)))
    return o


def wheel(x, y, z, r, m=BLACK):
    o = [torus(r, 0.018, (0, 0, 0), m), cyl(0.03, 0.05, (0, 0, 0), STEEL, verts=8)]
    for i in range(3):
        a = i * math.tau / 3 + 0.5
        o.append(beam((0, 0, 0), (math.cos(a) * r, math.sin(a) * r, 0), 0.018, m))
    return moved(o, Matrix.Translation((x, y, z)) @ Matrix.Rotation(math.radians(58), 4, "X"))


def chair(x, y, z, m, back=0.52):
    return [round_box((0.52, 0.50, 0.14), (x, y, z + 0.36), m, 0.05), round_box((0.50, 0.12, back), (x, y - 0.25, z + 0.40 + back / 2), m, 0.05), cyl(0.06, 0.30, (x, y, z + 0.15), CHROME, verts=10), cyl(0.16, 0.03, (x, y, z + 0.015), CHROME, verts=12)]


def bt_speed():
    a = Arch("bt_speed")
    LG, B, fl, bul = 5.7, 2.15, 0.14, 0.60
    o, half, top = hull(LG, B, -0.42, fl, RED, GEL, GEL, TEAK, fine=0.42, blunt=2.2, sheer=0.05, rake=0.9, bul=bul)
    # (its floor and the inside of its sides keep behind the raked bow)
    for q in o:
        if q.name.startswith(("Deck", "Inner")):
            for e in q.data.vertices:
                t = min(1.0, max(0.0, e.co.y / LG + 0.5))
                u = (e.co.z + 0.42) / (top(t) + bul + 0.42)
                e.co.y -= 1.15 * 0.9 * (1 - u) * t ** 6 + 0.05 * t ** 6
                e.co.x *= 1.0 - 0.14 * t ** 4
    # the foredeck, closed, with a hatch and a line of rubber round the edge
    v, f = [], []
    n = 12
    for i in range(n + 1):
        t = 0.56 + 0.435 * i / n
        w = max(half(t) - 0.01, 0.01)
        y, z = -LG / 2 + LG * t, top(t) + bul
        v += [(-w, y, z), (0, y, z + 0.10 * (1 - i / n) + 0.02), (w, y, z)]
    for i in range(n):
        for k in (0, 1):
            f.append((i * 3 + k, i * 3 + k + 1, i * 3 + 3 + k + 1, i * 3 + 3 + k))
    d = raw(v, f, GEL, "Fore", smooth=True, angle=40.0, out=False)
    if d.data.polygons[0].normal.z < 0:
        d.data.flip_normals()
    o.append(d)
    y0 = -LG / 2 + LG * 0.56
    zt = top(0.56) + bul
    w0 = half(0.56) - 0.02
    o.append(bx(-w0, w0, y0 - 0.05, y0 + 0.02, fl, zt + 0.10, GEL, bevel=0.01))
    for s in (-1, 1):
        path = [(s * (half(i / 14) + 0.02), -LG / 2 + LG * i / 14, top(i / 14) + bul - 0.05) for i in range(15)]
        o.append(pipe(path, 0.035, RUBBER, 6))
        # a red flash along the side, and what she's called
        o += moved([words("WAKE ME UP", (0, 0, 0), 0.26, CREAM)], Matrix.Translation((s * (half(0.32) + 0.012), -0.95, 0.27)) @ Matrix.Rotation(-s * math.pi / 2, 4, "Z"))
    o.append(bx(-B / 2 * 0.86, B / 2 * 0.86, -LG / 2 - 0.05, -LG / 2 + 0.05, -0.1, top(0) + bul, GEL, bevel=0.02))
    # the dashboard: high enough to sit behind; on it the windscreen, in its frame
    yd, zd = -0.06, 0.98
    w1 = w0 - 0.04
    v = [(-w1, y0 + 0.5, zt + 0.02), (w1, y0 + 0.5, zt + 0.02), (w1, y0 - 0.02, zd + 0.03), (-w1, y0 - 0.02, zd + 0.03), (w1, yd, zd), (-w1, yd, zd), (w1, yd + 0.10, zd - 0.34), (-w1, yd + 0.10, zd - 0.34), (w1, y0, fl), (-w1, y0, fl)]
    o.append(raw(v, [(0, 1, 2, 3), (3, 2, 4, 5), (5, 4, 6, 7), (7, 6, 8, 9), (1, 8, 6, 4, 2), (0, 3, 5, 7, 9), (0, 9, 8, 1)], GEL, "Cowl"))
    o.append(bx(-w1 + 0.06, w1 - 0.06, yd - 0.012, yd + 0.06, zd - 0.24, zd - 0.05, BLACK, bevel=0.01))
    zs = zd + 0.02
    q = [(-w1 + 0.04, y0 - 0.02, zs), (w1 - 0.04, y0 - 0.02, zs), (w1 - 0.16, y0 - 0.30, zs + 0.40), (-w1 + 0.16, y0 - 0.30, zs + 0.40)]
    e = [(-w1 + 0.01, y0 - 0.86, zs - 0.02), (w1 - 0.01, y0 - 0.86, zs - 0.02)]
    o.append(raw(q + [(x, y - 0.012, z) for x, y, z in q], [(0, 1, 2, 3), (7, 6, 5, 4)], GLASS, "Glass", out=False))
    o += [beam(q[0], q[1], 0.03, CHROME), beam(q[2], q[3], 0.03, CHROME)]
    for s in (0, 1):
        t = (q[0], q[3], e[0]) if s == 0 else (q[1], q[2], e[1])
        o += [beam(t[0], t[1], 0.03, CHROME), beam(t[1], t[2], 0.026, CHROME), beam(t[0], t[2], 0.026, CHROME)]
        o.append(raw(list(t) + [(x * 0.985, y, z) for x, y, z in t], [(0, 1, 2), (3, 5, 4)], GLASS, "Side glass", out=False))
        # (what that stands on)
        x = (-w1, w1)[s]
        o.append(bx(min(x, x * 0.96), max(x, x * 0.96), y0 - 0.88, y0, zt - 0.1, zs - 0.03, GEL, bevel=0.008))
    for x, m in ((-0.72, WHITE), (-0.18, WHITE), (0.02, SUN), (0.5, WHITE)):
        o.append(cyl(0.05, 0.02, (x, yd - 0.015, zd - 0.14), m, verts=14, rot=(math.pi / 2, 0, 0)))
    o += wheel(-0.45, yd - 0.12, zd - 0.03, 0.205)
    for x in (-0.45, 0.45):
        o += chair(x, -0.60, fl - 0.08, LEATHER)
    # rails, cleats, a light at the front; a pole with a flag at the back
    for s in (-1, 1):
        o.append(pipe([(s * 0.80, 1.05, zt + 0.02), (s * 0.70, 1.30, zt + 0.20), (s * 0.34, 2.20, zt + 0.24), (s * 0.06, 2.56, zt + 0.22)], 0.014, CHROME, 6))
        o.append(bx(s * 0.86 - 0.03, s * 0.86 + 0.03, -2.3, -2.12, top(0) + bul, top(0) + bul + 0.05, CHROME))
        o.append(cyl(0.05, 0.04, (s * 0.30, 2.34, zt + 0.06), L("#FF5A4A" if s < 0 else "#4BE08A", 2.0, "#FFFFFF"), verts=10))
    o += [cyl(0.014, 1.0, (0.78, -2.72, 1.10), CHROME, verts=6), bx(0.785, 0.80, -3.16, -2.72, 1.32, 1.58, RED)]
    o += outboard(-LG / 2 - 0.05, 0.42, 1.25, BLACK, "250 LBS")
    # a lifebuoy, a cool box: the back's for cargo
    o += moved([torus(0.22, 0.055, (0, 0, 0), ORANGE)], Matrix.Translation((-0.86, -1.7, 0.45)) @ Matrix.Rotation(math.pi / 2, 4, "Y"))
    a.part("Boat", o, made="metal", col=[(0, 0, 0.2, 2.1, 5.6, 0.9)])
    a.save()


def bt_tub():
    a = Arch("bt_tub")
    o = []
    # the tub: an oval, thick at the rim, with its bottom well under water and its inside full of foam
    n = 28

    def ring(rx, ry, z):
        return [(math.cos(i * math.tau / n) * rx, math.copysign(abs(math.sin(i * math.tau / n)) ** 0.86, math.sin(i * math.tau / n)) * ry, z + 0.10 * max(0.0, -math.sin(i * math.tau / n)) ** 2 * (1 if z > 0.3 else 0)) for i in range(n)]
    rows = [ring(0.24, 0.60, -0.30), ring(0.36, 0.78, -0.24), ring(0.44, 0.90, 0.0), ring(0.47, 0.95, 0.44), ring(0.54, 1.02, 0.47), ring(0.54, 1.02, 0.52), ring(0.47, 0.95, 0.53), ring(0.43, 0.90, 0.46), ring(0.40, 0.84, 0.14)]
    v = [p for r in rows for p in r]
    f = [(k * n + i, k * n + (i + 1) % n, (k + 1) * n + (i + 1) % n, (k + 1) * n + i) for k in range(len(rows) - 1) for i in range(n)]
    v += [(0, 0, -0.30), (0, 0, 0.14)]
    f += [((i + 1) % n, i, len(v) - 2) for i in range(n)] + [((len(rows) - 1) * n + i, (len(rows) - 1) * n + (i + 1) % n, len(v) - 1) for i in range(n)]
    o.append(raw(v, f, ENAMEL, "Tub", smooth=True, angle=50.0))
    r = random.Random(5)
    for i in range(46):
        t, q = r.uniform(0, math.tau), r.uniform(0.35, 1.0) ** 0.6
        x, y = math.cos(t) * 0.36 * q, math.sin(t) * 0.78 * q
        o.append(ball(r.uniform(0.05, 0.12), (x, y, 0.19 + r.uniform(0, 0.06)), FOAM, seg=8, rings=5))
    # gold feet, still on it
    for sx in (-1, 1):
        for sy in (-1, 1):
            o.append(ball(0.09, (sx * 0.33, sy * 0.58, -0.32), GOLD, seg=10, rings=6))
    # taps at the front, a shower over all of it, a duck
    o += [pipe([(0, 0.98, 0.50), (0, 0.98, 0.74), (0, 0.86, 0.80), (0, 0.76, 0.74)], 0.028, GOLD, 8)]
    for s in (-1, 1):
        o += [cyl(0.02, 0.10, (s * 0.13, 0.98, 0.57), GOLD, verts=8), cyl(0.05, 0.03, (s * 0.13, 0.98, 0.63), GOLD, verts=8)]
        for i in range(4):
            o.append(ball(0.016, (s * 0.13 + math.cos(i * math.pi / 2) * 0.05, 0.98 + math.sin(i * math.pi / 2) * 0.05, 0.63), WHITE, seg=6, rings=4))
    pole = [(0.47, 0.55, 0.50), (0.50, 0.55, 1.95), (0.42, 0.50, 2.10), (0.12, 0.34, 2.12)]
    o += [pipe(pole, 0.02, CHROME, 7), cone(0.11, 0.035, 0.07, (0.12, 0.34, 2.07), CHROME, verts=14)]
    # (the curtain's her sail)
    v, f = [], []
    m = 12
    for i in range(m + 1):
        y = 0.50 - 0.95 * i / m
        x = 0.50 + 0.035 * math.sin(i * 1.9)
        v += [(x + 0.03 * i / m, y, 0.66), (x, y, 1.84)]
    f = [(i * 2, i * 2 + 1, i * 2 + 3, i * 2 + 2) for i in range(m)]
    k = len(v)
    o.append(raw(v + [(x + 0.006, y, z) for x, y, z in v], f + [tuple(reversed([q + k for q in g])) for g in f], CURTAIN, "Curtain", out=False))
    o += [pipe([(0.50, 0.55, 1.88), (0.50, -0.47, 1.88)], 0.012, CHROME, 6), beam((0.50, -0.46, 1.88), (0.44, -0.80, 0.55), 0.02, CHROME)]
    for i, (y, z) in enumerate(((0.3, 1.5), (0.05, 1.05), (-0.2, 1.6), (0.32, 0.9), (-0.25, 0.95), (0.05, 1.45))):
        o.append(cyl(0.06, 0.012, (0.545, y, z), SUN if i % 2 else WHITE, verts=12, rot=(0, math.pi / 2, 0)))
    o += [ball(0.085, (-0.49, 0.42, 0.60), SUN, sy=1.2, seg=12, rings=8), ball(0.055, (-0.49, 0.50, 0.71), SUN, seg=10, rings=7), cone(0.028, 0.008, 0.05, (-0.49, 0.565, 0.70), ORANGE, verts=8, rot=(-math.pi / 2, 0, 0))]
    for s in (-1, 1):
        o += moved([words("SOAP OPERA", (0, 0, 0), 0.135, BLUE)], Matrix.Translation((s * 0.468, 0, 0.22)) @ Matrix.Rotation(-s * math.pi / 2, 4, "Z") @ Matrix.Rotation(0.05, 4, "X"))
    o += outboard(-1.00, 0.50, 0.72, RED, "5 HP")
    a.part("Boat", o, made="metal", col=[(0, 0, 0.1, 0.95, 1.95, 0.8)])
    a.save()


def bt_swan():
    a = Arch("bt_swan")
    L, B, fl, bul = 3.0, 1.75, 0.13, 0.42
    o, half, top = hull(L, B, -0.34, fl, GEL, GEL, GEL, TEAL, fine=0.36, blunt=2.0, sheer=0.10, rake=0.25, stern=0.55, bul=bul)
    # feathers down both sides, a tail, and all of the neck
    for s in (-1, 1):
        for i in range(5):
            o += moved([ball(0.34, (0, 0, 0), WHITE if i % 2 else GEL, sx=0.22, sy=1.45 - 0.12 * i, sz=0.62, seg=14, rings=8)], Matrix.Translation((s * (0.88 + 0.025 * i), 0.42 - 0.30 * i, 0.44 + 0.055 * i)) @ Matrix.Rotation(-0.30 - 0.05 * i, 4, "X"))
    for i in (-1, 0, 1):
        o += moved([ball(0.30, (0, 0, 0), WHITE, sx=0.45, sy=1.2, sz=0.35, seg=12, rings=8)], Matrix.Translation((i * 0.22, -1.52, 0.62 + 0.08 * (1 - abs(i)))) @ Matrix.Rotation(-0.75, 4, "X"))
    neck = []
    for i in range(15):
        t = i / 14
        neck.append((0, 1.18 + 0.32 * math.sin(t * math.pi) - 0.16 * t + 0.18 * max(0, t - 0.8) * 5 * 0.6, 0.38 + 1.42 * t))
    o += [bent(neck, 0.15, GEL, 14), ball(0.30, (0, 1.12, 0.50), GEL, sy=1.1, seg=16, rings=10)]
    hy, hz = neck[-1][1], neck[-1][2]
    o += [ball(0.19, (0, hy + 0.06, hz + 0.05), GEL, sy=1.25, seg=16, rings=10), cone(0.085, 0.03, 0.30, (0, hy + 0.40, hz), ORANGE, verts=10, rot=(-math.pi / 2 - 0.15, 0, 0)), ball(0.06, (0, hy + 0.27, hz + 0.09), BLACK, seg=8, rings=6)]
    for s in (-1, 1):
        o += [ball(0.034, (s * 0.155, hy + 0.16, hz + 0.10), BLACK, seg=8, rings=6), beam((s * 0.12, hy + 0.10, hz + 0.20), (s * 0.18, hy + 0.24, hz + 0.155), 0.022, BLACK)]
    # a bench for two, pedals, a tiller between them
    o += [round_box((1.30, 0.46, 0.14), (0, -0.30, fl + 0.30), PINK, 0.05), round_box((1.30, 0.12, 0.50), (0, -0.56, fl + 0.58), PINK, 0.05), bx(-0.6, 0.6, -0.5, -0.12, fl, fl + 0.24, GEL, bevel=0.02)]
    for x in (-0.38, 0.38):
        o += [cyl(0.02, 0.42, (x, 0.44, fl + 0.18), STEEL, verts=8, rot=(0, math.pi / 2, 0)), bx(x - 0.17, x - 0.05, 0.34, 0.44, fl + 0.24, fl + 0.27, BLACK), bx(x + 0.05, x + 0.17, 0.44, 0.54, fl + 0.09, fl + 0.12, BLACK)]
    o += [cyl(0.022, 0.55, (0, 0.14, fl + 0.30), CHROME, verts=8), ball(0.05, (0, 0.14, fl + 0.60), RED, seg=10, rings=7)]
    o += [words("SWAN SONG", (0, -0.628, fl + 0.60), 0.19, CREAM, face=(0, -1)), words("SWAN SONG", (0, -L / 2 - 0.012, 0.22), 0.15, PINK, face=(0, -1))]
    a.part("Boat", o, made="wood", col=[(0, 0, 0.2, 1.75, 3.0, 0.8)])
    a.save()


def bt_raft():
    a = Arch("bt_raft")
    o = []
    W, L, fl = 2.4, 3.7, 0.26
    # six drums, two beams, the boards of three pallets
    for x in (-0.78, 0.78):
        for y in (-1.22, 0.0, 1.22):
            o.append(cyl(0.29, 0.94, (x, y, -0.08), DRUM, verts=18, rot=(math.pi / 2, 0, 0)))
            for q in (-0.3, 0.3):
                o += moved([torus(0.292, 0.014, (0, 0, 0), DRUM)], Matrix.Translation((x, y + q, -0.08)) @ Matrix.Rotation(math.pi / 2, 4, "X"))
    for y in (-1.6, -0.6, 0.6, 1.6):
        o.append(bx(-W / 2 + 0.05, W / 2 - 0.05, y - 0.05, y + 0.05, 0.14, 0.215, OLDWOOD, bevel=0.008))
    n = 15
    for i in range(n):
        x0 = -W / 2 + i * W / n
        j = random.Random(i).uniform(-0.05, 0.05)
        o.append(bx(x0 + 0.008, x0 + W / n - 0.008, -L / 2 + j, L / 2 + j, 0.215, fl, PALLET, bevel=0.006))
    # what the crew sits on
    y = 0.05
    o += [round_box((1.86, 0.80, 0.24), (0, y, fl + 0.22), COUCH, 0.06), round_box((1.86, 0.24, 0.62), (0, y - 0.36, fl + 0.52), COUCH, 0.08)]
    for s in (-1, 1):
        o += [round_box((0.24, 0.84, 0.50), (s * 0.86, y, fl + 0.30), COUCH, 0.08), round_box((0.72, 0.58, 0.16), (s * 0.375, y + 0.10, fl + 0.40), COUCH2, 0.05), round_box((0.72, 0.16, 0.44), (s * 0.375, y - 0.21, fl + 0.68), COUCH2, 0.06)]
        for q in (-0.3, 0.3):
            o.append(cyl(0.03, 0.10, (s * 0.82, y + q, fl + 0.05), WOOD, verts=8))
    o.append(moved([round_box((0.40, 0.12, 0.34), (0, 0, 0), SUN, 0.05)], Matrix.Translation((0.50, y + 0.0, fl + 0.64)) @ Matrix.Rotation(0.35, 4, "X") @ Matrix.Rotation(0.3, 4, "Z"))[0])
    # a rug, a lamp that's on, a steering wheel on what was a coffee table
    o.append(bx(-0.8, 0.8, 0.52, 1.62, fl, fl + 0.012, RUG))
    o += [bx(-0.72, -0.10, 0.66, 1.00, fl + 0.40, fl + 0.44, WOOD, bevel=0.01)]
    for x in (-0.68, -0.14):
        for q in (0.70, 0.96):
            o.append(bx(x - 0.02, x + 0.02, q - 0.02, q + 0.02, fl, fl + 0.40, WOOD))
    o += wheel(-0.375, 0.52, fl + 0.84, 0.225, OLDWOOD) + [beam((-0.375, 0.80, fl + 0.42), (-0.375, 0.53, fl + 0.83), 0.03, STEEL)]
    o += [cyl(0.15, 0.03, (0.98, 0.62, fl + 0.015), BLACK, verts=16), cyl(0.016, 1.45, (0.98, 0.62, fl + 0.74), GOLD, verts=8), cone(0.23, 0.14, 0.26, (0.98, 0.62, fl + 1.52), SHADE, verts=18)]
    a.light(0.98, 0.62, fl + 1.45, "#FFD9A0", 0.9, 5.0, True)
    # her name, on a board along each side
    for s in (-1, 1):
        o.append(bx(s * 1.22 - 0.02, s * 1.22 + 0.02, -0.85, 0.85, 0.10, 0.34, CREAM, bevel=0.006))
        o += moved([words("SOFA SO GOOD", (0, 0, 0), 0.165, RED)], Matrix.Translation((s * 1.243, 0, 0.16)) @ Matrix.Rotation(-s * math.pi / 2, 4, "Z"))
    o += moved([torus(0.24, 0.06, (0, 0, 0), ORANGE)], Matrix.Translation((-0.62, y - 0.55, fl + 0.50)) @ Matrix.Rotation(math.pi / 2 + 0.15, 4, "X"))
    o.append(bx(-0.3, 0.3, -L / 2 - 0.06, -L / 2 + 0.03, -0.1, 0.42, OLDWOOD, bevel=0.01))
    o += outboard(-L / 2 - 0.05, 0.36, 0.95, YEL, "STAIR LIFT")
    a.part("Boat", o, made="wood", col=[(0, 0, 0.2, 2.4, 3.7, 0.5)])
    a.save()


def bt_jetty():
    """Where they're tied up: from the beach (its foot's at 0, on the sand) down a little and out along +Y, 44 m."""
    a = Arch("bt_jetty")
    PLANK = T("planks", 1.5, "#DCC7A2", grime=0.45)
    POST = T("wood", 1.2, "#8B6B4A", grime=0.6)
    W, D, LONG, HEAD, R = 1.35, -0.60, 44.0, 39.0, 2.6
    slope = [(-3.0, -0.62), (0.0, 0.05), (8.0, D)]
    o, up = [], []
    # the boards, one by one down the slope and with a gap here and there on the flat
    for (y0, z0), (y1, z1) in zip(slope, slope[1:]):
        up.append(raw([(-W, y0, z0), (W, y0, z0), (W, y1, z1), (-W, y1, z1)], [(0, 1, 2, 3)], PLANK, "Slope", out=False))
        if up[-1].data.polygons[0].normal.z < 0:
            up[-1].data.flip_normals()
        o.append(prism([(y0, z0 - 0.09), (y0, z0), (y1, z1), (y1, z1 - 0.09)], "x", -W, W, PLANK, "Down"))
    rng = random.Random(5)
    y = 8.02
    while y < LONG - 0.1:
        w = W if y < HEAD else R
        d = min(0.96, (HEAD if y < HEAD else LONG) - y)
        k = 0.05 * rng.random()
        o.append(bx(-w - k, w + 0.05 - k, y, y + d - 0.03, D - 0.09, D, PLANK))
        y += d
    for x in (-W + 0.2, W - 0.2):
        o += [bx(x - 0.08, x + 0.08, 8.0, LONG - 0.1, D - 0.28, D - 0.09, POST), beam((x, 0.0, -0.14), (x, 8.0, D - 0.18), 0.16, POST)]
    cols = [(0, (8.0 + HEAD) / 2, D - 0.15, 2 * W, HEAD - 8.0, 0.3), (0, (HEAD + LONG) / 2, D - 0.15, 2 * R, LONG - HEAD, 0.3)]
    for i, y in enumerate((4.0, 9.0, 13.5, 18.0, 22.5, 27.0, 31.5, 36.0, HEAD + 0.4, LONG - 0.5)):
        x = W - 0.02 if y < HEAD else R - 0.1
        for s in (-1, 1):
            top = D + (0.62 if i % 2 else 0.95) if y > 5 else -0.02
            o += [cyl(0.115, top + 5.6, (s * x, y, (top - 5.6) / 2), POST, verts=9)]
            if y > 5:
                o += [cyl(0.13, 0.05, (s * x, y, top - 0.06), WHITE, verts=9)]
                cols.append((s * x, y, (top - 5.6) / 2, 0.22, 0.22, top + 5.6))
        o.append(bx(-x, x, y - 0.06, y + 0.06, D - 0.42, D - 0.28, POST))
    a.part("Deck", o, col=cols, fixed=True, walk=up)
    # rope from post to post along the head, tyres for whoever comes in too fast
    for s in (-1, 1):
        r = [Vector((s * 2.5, HEAD + 0.4 + 4.1 * k / 8, D + 0.52 - 0.22 * math.sin(math.pi * k / 8))) for k in range(9)]
        a.part("Rope%d" % (s > 0), [pipe(r, 0.022, CREAM, 6)], col=[], made="wood", spec=["burst", 2.0, 2], ghost=True)
        for y in (16.0, 24.7, 33.6):
            a.part(a.new("Tyre") if hasattr(a, "new") else "Tyre%d%d" % (s > 0, y), [torus(0.26, 0.10, (s * (W + 0.14), y, D - 0.22), RUBBER, rot=(0, math.pi / 2, 0))], col=[], made="wood", spec=["burst", 3.0, 9], ghost=True)
    # what it says
    P = 1.42
    sign = [bx(-P - 0.05, -P + 0.05, 1.0, 1.1, 0, 2.1, POST), bx(P - 0.05, P + 0.05, 1.0, 1.1, 0, 2.1, POST), bx(-P - 0.1, P + 0.1, 1.02, 1.08, 1.98, 2.62, F("#1F6F8B", 0.55)),
            words("BOATS. TAKE ONE.", (0, 1.01, 2.40), 0.235, CREAM, face=(0, -1)), words("(everyone else did)", (0, 1.01, 2.13), 0.15, SUN, face=(0, -1)),
            words("BOATS. TAKE ONE.", (0, 1.09, 2.40), 0.235, CREAM, face=(0, 1)), words("(bring back most of it)", (0, 1.09, 2.13), 0.15, SUN, face=(0, 1))]
    a.part("Sign", sign, col=[(-P, 1.05, 1.0, 0.12, 0.12, 2.0), (P, 1.05, 1.0, 0.12, 0.12, 2.0), (0, 1.05, 2.3, 2 * P, 0.08, 0.64)], made="wood", spec=["burst", 5.0, 40])
    # a light at the end, a box of life jackets nobody's opened, a lifebuoy
    lamp = [cyl(0.05, 2.5, (-1.9, LONG - 0.6, D + 1.25), POST, verts=8), box((0.26, 0.26, 0.05), (-1.9, LONG - 0.6, D + 2.74), BLACK), box((0.20, 0.20, 0.24), (-1.9, LONG - 0.6, D + 2.60), SHADE), box((0.24, 0.24, 0.04), (-1.9, LONG - 0.6, D + 2.46), BLACK)]
    a.part("Lamp", lamp, col=[(-1.9, LONG - 0.6, D + 1.35, 0.16, 0.16, 2.7)], made="wood", spec=["topple", 5.0, 30])
    a.light(-1.9, LONG - 0.6, D + 2.6, "#FFD79A", 1.1, 9.0, True)
    E = LONG - 1.1
    chest = [bx(1.1, 2.25, E, E + 0.5, D, D + 0.46, F("#F3F1E6", 0.6), bevel=0.02), bx(1.06, 2.29, E - 0.04, E + 0.54, D + 0.46, D + 0.54, F("#D9423A", 0.5), bevel=0.02), words("LIFE JACKETS", (1.675, E - 0.01, D + 0.28), 0.13, RED, face=(0, -1)), words("(size S)", (1.675, E - 0.01, D + 0.12), 0.09, INK, face=(0, -1))]
    a.part("Chest", chest, col=[(1.675, E + 0.25, D + 0.27, 1.23, 0.58, 0.54)], made="wood", spec=["burst", 4.0, 35])
    ring_ = [torus(0.27, 0.07, (0, 0, 0), WHITE, rot=(math.pi / 2, 0, 0))] + [box((0.17, 0.16, 0.17), (0.27 * math.cos(k * math.pi / 2), 0, 0.27 * math.sin(k * math.pi / 2)), RED) for k in range(4)]
    a.part("Buoy", moved(ring_, Matrix.Translation((2.5, HEAD + 0.4, D + 0.52)) @ Matrix.Rotation(0.2, 4, "Y")), col=[], made="wood", spec=["burst", 2.0, 4], ghost=True)
    for k in range(3):
        a.spot("p:mop_bucket" if k == 0 else "p:laundry_basket" if k == 1 else "who:ped_fisher|ped_grandpa|ped_beach|ped_mayor:cane|wave|akimbo", (-0.9, 0.9, 1.4)[k], (HEAD + 2.0, HEAD + 1.4, HEAD + 2.6)[k], D, (1, 0))
    a.save()


def bt_ramp():
    """Something to jump off, anchored out where there's room for it: up along +Y. The waterline's at 0."""
    a = Arch("bt_ramp")
    PLANK = T("planks", 1.6, "#E2CDA6", grime=0.4)
    W, Y0, Z0, Y1, Z1 = 2.9, -5.6, -0.75, 5.0, 1.95
    n = 12
    o = []
    for i in range(n):
        y0, y1 = Y0 + (Y1 - Y0) * i / n, Y0 + (Y1 - Y0) * (i + 1) / n - 0.03
        z0, z1 = Z0 + (Z1 - Z0) * i / n, Z0 + (Z1 - Z0) * (i + 1) / n - 0.008
        o.append(prism([(y0, z0 - 0.1), (y0, z0), (y1, z1), (y1, z1 - 0.1)], "x", -W, W, PLANK if i < n - 2 else RED if i % 2 else WHITE, "Up%d" % i))
    for s in (-1, 1):
        x = s * (W - 0.15)
        o += [beam((x, Y0 + 0.3, Z0 - 0.12), (x, Y1 - 0.1, Z1 - 0.20), 0.18, STEEL), bx(x - 0.09, x + 0.09, Y1 - 0.35, Y1 - 0.17, -0.5, Z1 - 0.2, STEEL), bx(x - 0.09, x + 0.09, 0.9, 1.08, -0.5, 0.8, STEEL),
              beam((x, 1.0, -0.1), (x, Y1 - 0.3, Z1 - 0.4), 0.1, STEEL)]
        for y in (-2.4, 0.6, 3.6):
            o += [cyl(0.42, 1.9, (s * (W - 0.55), y, -0.28), DRUM, verts=16, rot=(math.pi / 2, 0, 0)), cyl(0.435, 0.07, (s * (W - 0.55), y - 0.45, -0.28), DARK, verts=16, rot=(math.pi / 2, 0, 0)), cyl(0.435, 0.07, (s * (W - 0.55), y + 0.45, -0.28), DARK, verts=16, rot=(math.pi / 2, 0, 0))]
        # an arrow up each side
        for k in range(3):
            y = -2.6 + 2.6 * k
            z = Z0 + (Z1 - Z0) * (y - Y0) / (Y1 - Y0) + 0.012
            g = (Z1 - Z0) / (Y1 - Y0)
            q = [(0, 0.55), (0.55, -0.1), (0.55, -0.5), (0, 0.15), (-0.55, -0.5), (-0.55, -0.1)]
            if s > 0:
                o.append(raw([(px * 1.6, y + py * 1.5, z + py * 1.5 * g) for px, py in q], [(0, 5, 4, 3), (0, 3, 2, 1)], SUN, "Arrow", out=False))
                me = o[-1].data
                if me.polygons[0].normal.z < 0:
                    me.flip_normals()
    o += [bx(-W + 0.1, W - 0.1, Y1 - 0.33, Y1 - 0.21, 0.55, 1.35, F("#1F6F8B", 0.55)), words("NOT A RAMP", (0, Y1 - 0.345, 0.95), 0.0001, CREAM, face=(0, -1))][:1]
    o.append(words("YOU DIDN'T STOP", (0, Y1 - 0.195, 1.05), 0.42, CREAM, face=(0, 1)))
    ang = math.atan2(Z1 - Z0, Y1 - Y0)
    long = math.hypot(Z1 - Z0, Y1 - Y0)
    a.part("Ramp", o, col=[(0, (Y0 + Y1) / 2 + 0.2 * math.sin(ang), (Z0 + Z1) / 2 - 0.2 * math.cos(ang), 2 * W, long, 0.4, (ang, 0, 0)), (0, Y1 - 0.6, 0.3, 2 * W - 0.2, 0.9, 2.0)], fixed=True)
    # flags, so that one sees it from far off
    for s in (-1, 1):
        x = s * (W + 0.02)
        a.part("Flag%d" % (s > 0), [cyl(0.03, 2.2, (x, Y1 - 0.2, Z1 + 0.9), WHITE, verts=8), prism([(Y1 - 0.2, Z1 + 1.95), (Y1 - 1.15, Z1 + 1.65), (Y1 - 0.2, Z1 + 1.35)], "x", x - 0.012, x + 0.012, RED if s > 0 else SUN, "Flag")], col=[(x, Y1 - 0.2, Z1 + 0.9, 0.12, 0.12, 2.2)], made="wood", spec=["burst", 3.0, 4])
    a.save()


ALL = {f.__name__: f for f in (bt_speed, bt_tub, bt_swan, bt_raft, bt_jetty, bt_ramp)}

if __name__ == "__main__":
    main(ALL)
