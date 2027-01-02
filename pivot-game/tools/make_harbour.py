"""The yacht harbour, the ship that took a wrong turn, the fort on the Sore Thumb and the four great men in the rock
(see arch_kit.py; how the spots' names are read: make_hills.py)

    cd pivot-game/tools; ONLY=hy_ship blender -b --python make_harbour.py
"""
import os
import random
import sys

import bpy

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from arch_kit import *  # noqa: E402,F401,F403
from make_country import (CHROME, CONC, DARK, INK, STEEL, STONE, WHITE, YEL)  # noqa: E402,F401
from make_park import place  # noqa: E402
from make_police import flat  # noqa: E402
from make_hills import BLACK, PAVE, WARM, Villa, along  # noqa: E402,F401
from make_shore import BLUE, DECKB, GREYB, PINK, RED, SUN, TEAL  # noqa: E402,F401

TEAK = T("planks", 1.6, "#C89A62", rough=0.7, grime=0.25)
DGL = W("dark")
GELC = F("#F6F7F5", 0.22)
ORANGE = F("#E8662A", 0.5)
LIT = L                                 # (L is how long a boat is, further down)


def hull(L, B, keel, deck, m, low, stripe, deckm, fine=0.45, blunt=2.0, sheer=0.35, rake=1.6, n=16, stern=0.86, full=0.55, bul=0.0):
    """A boat's body: from its stern (y = -L/2) to its bow (y = L/2), waterline at z = 0. Returns [objects], half(t), top(t)."""
    def half(t):
        k = max(0.0, (t - fine) / (1 - fine))
        return B / 2 * (stern + (1 - stern) * min(1.0, t / 0.3)) * max(0.0, 1 - k ** blunt)

    def top(t):
        return deck + sheer * max(0.0, (t - 0.35) / 0.65) ** 2 * 2
    marks = [(keel, 0.12, low), (keel * 0.72, full, low), (0.0, 0.93, low), (0.28 * min(1.0, deck), 0.96, stripe), (None, 1.0, m)]
    o = []
    rows = []
    for i in range(n + 1):
        t = i / n
        y = -L / 2 + L * t
        r = []
        for z, k, _ in marks:
            zz = top(t) + bul if z is None else z
            u = (zz - keel) / (top(t) + bul - keel)
            r.append((half(t) * (k if t < 0.999 else 0.0) + (0.02 if t > 0.999 else 0.0), y - rake * (1 - u) * t ** 6, zz))
        rows.append(r)
    for j in range(len(marks) - 1):
        v, f = [], []
        for r in rows:
            for q in (r[j], r[j + 1]):
                v += [(q[0], q[1], q[2]), (-q[0], q[1], q[2])]
        for i in range(n):
            a, b = i * 4, i * 4 + 4
            f += [(a, b, b + 2, a + 2), (a + 1, a + 3, b + 3, b + 1)]
        # the transom, and the point of the bow
        f += [(0, 2, 3, 1), (n * 4, n * 4 + 1, n * 4 + 3, n * 4 + 2)]
        o.append(raw(v, f, marks[j + 1][2], "Side", smooth=True, angle=30.0, out=False))
    v, f = [], []
    for i in range(n + 1):
        t = i / n
        w = max(half(t) - 0.05, 0.01)
        v += [(w, -L / 2 + L * t, top(t)), (-w, -L / 2 + L * t, top(t))]
    f = [(i * 2, i * 2 + 2, i * 2 + 3, i * 2 + 1) for i in range(n)]
    d = raw(v, f, deckm, "Deck", out=False)
    if d.data.polygons[0].normal.z < 0:
        d.data.flip_normals()
    if bul:
        for s in (0, 1):
            vi, fi = [], []
            for i in range(n + 1):
                x, y, z = v[i * 2 + s]
                vi += [(x, y, z), (x, y, z + bul)]
            fi = [(i * 2, i * 2 + 1, i * 2 + 3, i * 2 + 2) if s == 0 else (i * 2, i * 2 + 2, i * 2 + 3, i * 2 + 1) for i in range(n)]
            o.append(raw(vi, fi, m, "Inner", out=False))
    for q in o:
        # (the sides look outwards)
        p = max(q.data.polygons, key=lambda e: e.area)
        if q.name.startswith("Side") and p.normal.x * p.center.x < 0:
            q.data.flip_normals()
    return o + [d], half, top


def hullbox(L, keel, half, top, n=6, h=None):
    """What's solid about it: boxes, narrower towards the bow."""
    c = []
    for i in range(n):
        t0, t1 = i / n, (i + 1) / n
        w = min(half(t0), half(t1)) * 0.7 + max(half(t0), half(t1)) * 0.3
        z = top((t0 + t1) / 2)
        c.append((0, -L / 2 + L * (t0 + t1) / 2, (keel + z) / 2, 2 * w, L / n, z - keel))
    return c


def motor(name, title, home, m, stripe, L=17.0, B=4.6, fly=True, extra=None):
    """A yacht as they are built for people who get seasick."""
    v = Villa(name, m)
    h, half, top = hull(L, B, -1.1, 1.35, m, F("#8E2F2A", 0.6), stripe, TEAK, bul=0.35)
    y0 = -L / 2
    h += [box((B * 0.8, 1.3, 0.14), (0, y0 - 0.6, 0.35), TEAK, bevel=0.03), box((B * 0.8, 1.3, 0.1), (0, y0 - 0.6, 0.24), WHITE, bevel=0.03)]
    # (windows like slits along the side)
    for s in (-1, 1):
        for k in range(3):
            t = 0.3 + k * 0.11
            x = s * (half(t) * 0.985 + 0.012)
            h.append(quad((x, y0 + L * t, 0.75), (x, y0 + L * (t + 0.08), 0.75), (x, y0 + L * (t + 0.08), 1.02), (x, y0 + L * t, 1.02), DGL))
    v.part("Hull", h, col=hullbox(L, -1.1, half, top) + [(0, y0 - 0.6, 0.3, B * 0.8, 1.3, 0.2)], made="wood", spec=["burst", 6.0, 6500, [2, 4, 2]])
    Z = 1.42

    def cabin(n, a, b, w, z0, z1, on, rake=1.1, back=0.25):
        hw = w / 2
        win = (z0 + (z1 - z0) * 0.36, z0 + (z1 - z0) * 0.80)
        o = []

        def sec(z):
            u = (z - z0) / (z1 - z0)
            return hw - 0.16 * u, a + back * u, b - rake * u
        for lo, hi, mm in ((z0, win[0], GELC), (win[0], win[1], DGL), (win[1], z1, GELC)):
            p, q = sec(lo), sec(hi)
            vv = [(-p[0], p[1], lo), (p[0], p[1], lo), (p[0], p[2], lo), (-p[0], p[2], lo), (-q[0], q[1], hi), (q[0], q[1], hi), (q[0], q[2], hi), (-q[0], q[2], hi)]
            o.append(raw(vv, [(0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)], mm, "Cab"))
        q = sec(z1)
        o.append(bx(-q[0] - 0.12, q[0] + 0.12, q[1] - 0.9, q[2] + 0.25, z1, z1 + 0.09, GELC))
        v.part(n, o, col=[(0, (a + b - rake * 0.5) / 2, (z0 + z1) / 2, w - 0.15, b - a - rake * 0.5, z1 - z0), (0, (q[1] - 0.9 + q[2] + 0.25) / 2, z1 + 0.05, w, q[2] - q[1] + 1.15, 0.1)], made="wood", on=on, spec=["burst", 4.0, 900, [2, 3, 2]])
    cabin("Cabin", y0 + L * 0.24, y0 + L * 0.72, B * 0.74, Z, Z + 2.0, ["Hull"])
    zt = Z + 2.09
    if fly:
        cabin("Fly", y0 + L * 0.36, y0 + L * 0.58, B * 0.56, zt, zt + 1.15, ["Cabin"], rake=0.7)
        zt += 1.24
    ya = y0 + L * 0.42
    v.part("Mast", [beam((s * 0.7, ya, zt), (s * 0.45, ya - 0.5, zt + 1.0), 0.12, GELC) for s in (-1, 1)] + [bx(-0.5, 0.5, ya - 0.62, ya - 0.4, zt + 0.95, zt + 1.05, GELC), cyl(0.3, 0.2, (0, ya - 0.5, zt + 1.2), WHITE, verts=16), cyl(0.012, 1.8, (0.4, ya - 0.5, zt + 1.9), DARK, verts=5)], col=[(0, ya - 0.3, zt + 0.7, 1.3, 0.6, 1.4)], made="metal", on=["Fly" if fly else "Cabin"], spec=["topple", 3.0, 40])
    # rails round the foredeck, cushions, a flag at the stern
    p = []
    for i in range(9):
        t = 0.62 + 0.375 * i / 8
        p.append((max(half(t) - 0.1, 0.03), y0 + L * t, top(t) + 0.35))
    v.part("Rail", bars([(x, y, z) for x, y, z in p], 0.35, 0.55, CHROME, r=0.018, rails=(1.0,), step=0.9) + bars([(-x, y, z) for x, y, z in p], 0.35, 0.55, CHROME, r=0.018, rails=(1.0,), step=0.9), made="metal", on=["Hull"], ghost=True)
    v.part("Seats", [box((B * 0.5, 0.7, 0.42), (0, y0 + L * 0.13, Z + 0.2), stripe, bevel=0.08), box((B * 0.5, 0.16, 0.5), (0, y0 + L * 0.13 - 0.36, Z + 0.55), stripe, bevel=0.06), box((1.7, 2.0, 0.14), (0, y0 + L * 0.80, top(0.8) + 0.1), F("#F2EBDD", 0.8), bevel=0.05)], col=[(0, y0 + L * 0.13, Z + 0.3, B * 0.5, 0.8, 0.6)], made="wood", on=["Hull"], spec=["burst", 2.5, 40, [3, 1, 1]])
    v.part("Flag", [cyl(0.015, 1.3, (0.9, y0 + 0.1, 2.3), CHROME, verts=6), flat([(0.93, 2.4), (1.75, 2.45), (1.75, 2.9), (0.93, 2.92)], RED, y0 + 0.1)], made="metal", on=["Hull"], ghost=True)
    v.part("Name", [letters(title, (0, y0 - 0.015, 1.02), 0.5 if len(title) < 13 else 0.4, INK if m is not BLACK else WHITE, face=(0, -1), extrude=0.008), words(home, (0, y0 - 0.015, 0.66), 0.17, INK if m is not BLACK else WHITE, face=(0, -1))], made="metal", on=["Hull"], ghost=True)
    if extra:
        extra(v, y0, half, top, Z, zt)
    v.save()


def hy_m1():
    motor("hy_m1", "KNOT WORKING", "PIVOT  -  SINCE THE DIVORCE", GELC, F("#1F3E66", 0.4))


def hy_m2():
    def more(v, y0, half, top, Z, zt):
        # rods, rods and one very small fish
        o = [beam((s * (0.4 + k * 0.5), y0 + 0.6, Z + 0.4), (s * (0.8 + k * 0.9), y0 - 1.6, Z + 3.4), 0.03, DARK) for s in (-1, 1) for k in range(3)]
        v.part("Rods", o + [tube([(0.8, y0 - 1.6, Z + 3.4), (0.8, y0 - 1.62, Z + 0.9)], 0.006, WHITE, n=4), sphere(0.09, (0.8, y0 - 1.62, Z + 0.8), F("#7FB0C8", 0.3, 0.4), scale=(0.4, 1, 1.6), segs=8, rings=6)], made="wood", on=["Hull"], ghost=True)
    motor("hy_m2", "REEL EXPENSIVE", "ONE FISH. NINE YEARS. $480,000", F("#DCE9EE", 0.25), TEAL, L=15.0, B=4.4, extra=more)


def hy_m3():
    def more(v, y0, halfw, top, Z, zt):
        L = 21.0
        o = []
        for s in (-1, 1):
            for k in range(9):
                t = 0.79 + k * 0.021
                x0, x1 = s * (halfw(t) * 0.99 + 0.03), s * (halfw(t + 0.021) * 0.99 + 0.03)
                y, y1 = y0 + L * t, y0 + L * (t + 0.021)
                for up in (True, False):
                    z = 1.15 if up else 0.5
                    q = raw([(x0, y, z), (x1, y1, z), ((x0 + x1) / 2, (y + y1) / 2, z + (-0.34 if up else 0.3))], [(0, 1, 2), (0, 2, 1)], WHITE, "Tooth", out=False)
                    o.append(q)
            t = 0.86
            o += [sphere(0.17, (s * (halfw(t) + 0.02), y0 + L * t, 1.55), WHITE, scale=(0.4, 1, 0.8), segs=12, rings=8), sphere(0.08, (s * (halfw(t) + 0.07), y0 + L * t + 0.03, 1.55), RED, scale=(0.5, 1, 1), segs=8, rings=6)]
        v.part("Teeth", o, made="metal", on=["Hull"], ghost=True)
        v.part("Fin", [prism([(y0 + 7.6, zt), (y0 + 10.2, zt), (y0 + 7.8, zt + 1.9)], "x", -0.08, 0.08, F("#23262B", 0.3), "Fin")], col=[(0, y0 + 8.6, zt + 0.7, 0.2, 1.6, 1.4)], made="metal", on=["Fly"], spec=["fall", 3.0, 50])
    motor("hy_m3", "LOAN SHARK", "34.9% APR", F("#23262B", 0.25), RED, L=21.0, B=5.4, extra=more)


def sail(name, title, m, stripe, L=10.5, sails=None):
    v = Villa(name, m)
    B = L * 0.3
    h, half, top = hull(L, B, -0.9, 0.95, m, F("#2B4A5C", 0.6), stripe, TEAK, fine=0.30, blunt=1.8, sheer=0.18, rake=1.2, stern=0.62, full=0.4, n=14)
    y0 = -L / 2
    h += [prism([(y0 + L * 0.36, -0.7), (y0 + L * 0.56, -0.7), (y0 + L * 0.50, -2.0), (y0 + L * 0.38, -2.0)], "x", -0.08, 0.08, DARK, "Keel"), box((B * 0.56, L * 0.34, 0.5), (0, y0 + L * 0.52, 1.16), GELC, bevel=0.14, segments=2)]
    h += [quad(*[(s * (B * 0.28 + 0.004), y0 + L * (0.40 + k * 0.08) + a, 1.14 + b) for a, b in ((0, 0), (0.5, 0), (0.5, 0.18), (0, 0.18))], DGL) for s in (-1, 1) for k in range(3)]
    v.part("Hull", h, col=hullbox(L, -0.9, half, top, 5) + [(0, y0 + L * 0.52, 1.16, B * 0.56, L * 0.34, 0.5)], made="wood", spec=["burst", 5.0, 2400, [2, 4, 2]])
    ym, H = y0 + L * 0.60, L * 1.28
    AL = F("#D8DDE0", 0.35, 0.5)
    o = [cyl(0.07, H, (0, ym, 1.0 + H / 2), AL, verts=10), beam((0, ym, 2.0), (0, y0 + L * 0.12, 1.9), 0.1, AL), beam((-0.6, ym, 1 + H * 0.62), (0.6, ym, 1 + H * 0.62), 0.05, AL)]
    o += [tube([(x, y, z), (0, ym, 1 + H * 0.985)], 0.009, DARK, n=4) for x, y, z in ((0, y0 + L - 0.1, 1.2), (0, y0 + 0.1, 1.0), (-B * 0.42, ym, 1.0), (B * 0.42, ym, 1.0))]
    # (rolled up, the way they always are)
    o += [cyl(0.15, L * 0.44, (0, (ym + y0 + L * 0.14) / 2, 2.13), sails or F("#2E6FD8", 0.8), rot=(R90, 0, 0), verts=10)]
    v.part("Mast", o, col=[(0, ym, 1 + H / 2, 0.16, 0.16, H), (0, (ym + y0 + L * 0.12) / 2, 2.0, 0.2, L * 0.46, 0.36)], made="metal", on=["Hull"], spec=["topple", 3.0, 120])
    v.part("Name", [words(title, (0, y0 - 0.02, 0.62), 0.3, INK, face=(0, -1))], made="metal", on=["Hull"], ghost=True)
    v.part("Helm", [torus(0.36, 0.022, (0, y0 + L * 0.2, 1.6), CHROME, rot=(R90, 0, 0)), cyl(0.05, 0.7, (0, y0 + L * 0.2 + 0.06, 1.25), WHITE, verts=8)], made="metal", on=["Hull"], ghost=True)
    v.save()


def hy_s1():
    sail("hy_s1", "SEAS THE DAY", GELC, BLUE)


def hy_s2():
    sail("hy_s2", "AQUAHOLIC", F("#E9D9B4", 0.4), F("#7A3B2A", 0.5), 12.5, F("#C8433A", 0.8))


def hy_m4():
    motor("hy_m4", "LIQUID ASSET", "BOUGHT WITH OTHER PEOPLE'S", F("#F3EBD6", 0.25), F("#B08D3A", 0.3, 0.4), L=18.0, B=4.8)


def hy_s4():
    sail("hy_s4", "FRAYED KNOT", F("#C8433A", 0.35), WHITE, 9.8, F("#F4F1E6", 0.8))


def hy_s3():
    sail("hy_s3", "PIER REVIEWED", F("#BFE3DA", 0.4), WHITE, 9.0, SUN)


def hy_sunk():
    """SINK OR SWIM. It sank. (Its berth's paid until March.)"""
    v = Villa("hy_sunk", GELC)
    L, B = 11.0, 3.4
    h, half, top = hull(L, B, -0.9, 1.0, GELC, F("#8E2F2A", 0.6), RED, TEAK, n=14)
    h += [letters("SINK OR SWIM", (s * (B / 2 * 0.93), 0.6, 0.62), 0.4, INK, face=(s, 0), extrude=0.006) for s in (-1, 1)]
    h += [quad(*[(s * (half(t) + 0.012), -L / 2 + L * t + a, 0.35 + b) for t in (0.86,) for a, b in ((0, 0), (0.4, 0), (0.4, 0.3), (0, 0.3))], SUN) for s in (-1, 1)]
    M = Matrix.Translation((0, 0.4, -0.7)) @ Matrix.Rotation(rad(33), 4, "X") @ Matrix.Rotation(rad(9), 4, "Y")
    place(h, M)
    v.part("Hull", h, col=[(0, 2.6, 0.75, 2.2, 5.4, 1.7, (rad(33), 0, 0))], made="wood", spec=["shove", 5.0, 2600])
    v.part("Buoy", [torus(0.4, 0.12, (2.6, -3.0, 0.05), RED), cyl(0.012, 1.2, (2.6, -3.0, 0.6), DARK, verts=5), box((0.9, 0.03, 0.4), (2.6, -3.0, 1.2), WHITE, bevel=0.0), words("I MEANT TO", (2.6, -3.02, 1.24), 0.13, INK, face=(0, -1)), words("DO THAT", (2.6, -3.02, 1.09), 0.13, INK, face=(0, -1)), words("I MEANT TO", (2.6, -2.98, 1.24), 0.13, INK), words("DO THAT", (2.6, -2.98, 1.09), 0.13, INK)], made="wood", ghost=True)
    v.save()


def buoy(name, m, glow, tall):
    """Something round that floats, with a light on it, so that ships know where the gap is."""
    v = Villa(name, m)
    o = [spin([(0.0, -0.75), (0.55, -0.7), (0.98, -0.3), (1.02, 0.12), (0.9, 0.34), (0.5, 0.42), (0.0, 0.42)], m, axis="z", steps=26, smooth=50), torus(1.02, 0.07, (0, 0, -0.02), DARK), torus(0.98, 0.05, (0, 0, 0.2), WHITE)]
    for i in range(4):
        a = math.pi / 4 + i * math.pi / 2
        o.append(beam((0.62 * math.cos(a), 0.62 * math.sin(a), 0.36), (0.2 * math.cos(a), 0.2 * math.sin(a), 2.5), 0.05, m))
    for z, r in ((1.1, 0.47), (1.8, 0.33)):
        o.append(torus(r, 0.022, (0, 0, z), m))
    o += [cyl(0.28, 0.06, (0, 0, 2.52), m, verts=16), cyl(0.07, 0.16, (0, 0, 2.63), DARK, verts=12), sphere(0.15, (0, 0, 2.80), glow, segs=14, rings=10)]
    # what it's shaped like at the top tells them which side it's on
    o += [cyl(0.2, 0.44, (0, 0, 3.24), m, verts=16)] if tall else [cyl(0.24, 0.46, (0, 0, 3.24), m, verts=16, r2=0.0)]
    o.append(cyl(0.025, 0.3, (0, 0, 3.0), DARK, verts=8))
    for s in (-1, 1):
        o += [box((0.62, 0.02, 0.3), (0, s * 0.43, 1.45), WHITE, bevel=0.0), words("KEEP LEFT" if tall else "NOT THAT LEFT", (0, s * 0.442, 1.45), 0.105 if tall else 0.075, INK, face=(0, s))]
    v.part("Buoy", o, col=[(0, 0, -0.1, 1.8, 1.8, 1.1), (0, 0, 1.6, 0.7, 0.7, 2.4)], made="metal", spec=["shove", 1.5, 420])
    v.save()


def hy_buoy_r():
    buoy("hy_buoy_r", RED, L("#FF3B30", 3.0, "#D8402F"), True)


def hy_buoy_g():
    buoy("hy_buoy_g", F("#2C8F57", 0.4), L("#3BFF8A", 3.0, "#37B56A"), False)


def hy_jetty():
    """Boards over the water, fingers either side for the boats (between them, at y = 12.5, 21.5, 30.5 ...)."""
    v = Villa("hy_jetty", GREYB)
    n = 7
    for i in range(n):
        a, b = i * 8.0, (i + 1) * 8.0
        o = [bx(-1.6, 1.6, a, b - 0.02, -0.14, 0.0, GREYB), bx(-1.68, -1.52, a, b, -0.34, 0.02, GREYB), bx(1.52, 1.68, a, b, -0.34, 0.02, GREYB)] + [cyl(0.15, 8.6, (s * 1.75, a + 0.4, -3.4), DARK, verts=9) for s in (-1, 1)] + [cyl(0.17, 0.12, (s * 1.75, a + 0.4, 0.94), WHITE, verts=9) for s in (-1, 1)]
        v.part("Deck%d" % i, o, col=[(0, (a + b) / 2, -0.12, 3.3, 8.0, 0.24)] + [(s * 1.75, a + 0.4, -3.4, 0.3, 0.3, 8.6) for s in (-1, 1)], made="wood", spec=["burst", 5.0, 900, [3, 4, 1]])
        if i % 2 == 1:
            v.part(v.new("Lamp"), [cyl(0.05, 1.1, (1.35, a + 4.0, 0.55), WHITE, verts=8), sphere(0.13, (1.35, a + 4.0, 1.16), WARM, segs=9, rings=6)], col=[(1.35, a + 4.0, 0.6, 0.14, 0.14, 1.2)], made="metal", on=["Deck%d" % i], spec=["topple", 2.0, 14])
            v.light(1.0, a + 4.0, 1.3, "#FFE2B0", 0.8, 7.0, night=True)
            v.part(v.new("Ring"), [bx(-1.4, -1.3, a + 3.95, a + 4.05, 0, 1.2, WHITE), torus(0.3, 0.08, (-1.35, a + 4.0, 0.95), RED, rot=(0, R90, 0))], col=[(-1.35, a + 4.0, 0.65, 0.2, 0.7, 1.3)], made="wood", on=["Deck%d" % i], spec=["topple", 2.0, 12])
    for i, y in enumerate((8.0, 17.0, 26.0, 35.0, 44.0, 53.0)):
        for s in (-1, 1):
            x0, x1 = sorted((s * 1.6, s * 10.5))
            v.part(v.new("Finger"), [bx(x0, x1, y - 0.55, y + 0.55, -0.12, 0.0, GREYB), bx(x0, x1, y - 0.6, y - 0.5, -0.3, 0.02, GREYB), bx(x0, x1, y + 0.5, y + 0.6, -0.3, 0.02, GREYB), cyl(0.13, 8.4, (s * 10.3, y + 0.7, -3.4), DARK, verts=9), cyl(0.15, 0.1, (s * 10.3, y + 0.7, 0.84), WHITE, verts=9)], col=[((x0 + x1) / 2, y, -0.1, 8.9, 1.15, 0.22), (s * 10.3, y + 0.7, -3.4, 0.26, 0.26, 8.4)], made="wood", on=["Deck%d" % min(int(y // 8), n - 1)], spec=["burst", 4.0, 300, [4, 1, 1]])
    v.part("Board", [bx(-1.45, -1.35, 0.5, 0.6, 0, 2.0, WHITE), box((1.7, 0.06, 1.0), (-1.4, 0.45, 1.75), BLUE, bevel=0.02), words("PRIVATE JETTY", (-1.4, 0.41, 2.02), 0.17, WHITE, face=(0, -1)), words("TRESPASSERS WILL BE", (-1.4, 0.41, 1.76), 0.12, WHITE, face=(0, -1)), words("OFFERED A SHARE IN A BOAT", (-1.4, 0.41, 1.56), 0.105, WHITE, face=(0, -1))], col=[(-1.4, 0.5, 1.1, 1.7, 0.16, 2.2)], made="wood", on=["Deck0"], spec=["topple", 2.0, 15])
    v.put("who:ped_fisher|ped_grandpa:cane", 0.6, 55.0, 0.0, (0, 1))
    v.put("who:ped_mayor|ped_business|ped_lady:coffee|phone|akimbo", -0.7, 24.0, 0.0, (1, 0.3))
    v.save()


def hy_club():
    """THE YACHT SEA CLUB. No boat, no entry; no boat, no trouble."""
    v = Villa("hy_club", T("stucco", 2.4, "#F6F5F0", grime=0.25), F("#1F3E66", 0.4), thick=0.26)
    Z, H = 0.4, 3.2
    r = (-7.5, 7.5, -4.5, 3.5)
    v.base((-7.7, 7.7, -4.7, 7.0), Z, DECKB, front=[(-1.2, 1.2, 7.0, 1)])
    g = v.walls("G", r, Z, H, [("f", -0.9, 0.9, 0.0, 2.5, "d"), ("f", -6.6, -1.8, 0.4, 2.6, "w", 4, 1), ("f", 1.8, 6.6, 0.4, 2.6, "w", 4, 1), ("l", -2.6, 1.6, 0.8, 2.4, "w", 3, 1), ("r", -2.6, 1.6, 0.8, 2.4, "w", 3, 1), ("b", 3.0, 4.2, 0.0, 2.3, "d")])
    rf = v.slab("Roof", (-7.9, 7.9, -4.9, 4.9), Z + H, Z + H + 0.24, F("#F6F5F0", 0.6), on=g, edge=F("#1F3E66", 0.4))
    zr = Z + H + 0.24
    v.rail([(-7.7, -4.7), (-7.7, 4.7), (7.7, 4.7), (7.7, -4.7)], zr, CHROME, rf, h=1.0)
    # a bridge on the roof, so that somebody can stand on it
    v.part("Bridge", [bx(-2.2, 2.2, -3.6, -0.4, zr, zr + 0.9, v.skin), bx(-2.1, 2.1, -3.5, -0.5, zr + 0.9, zr + 1.9, DGL), bx(-2.5, 2.5, -3.9, -0.1, zr + 1.9, zr + 2.08, F("#1F3E66", 0.4))], col=[(0, -2.0, zr + 1.0, 4.4, 3.2, 2.1)], made="wood", on=rf, spec=["burst", 4.0, 500, [3, 2, 2]])
    v.part("Mast", [cyl(0.07, 7.0, (5.4, -2.0, zr + 3.5), WHITE, verts=10), beam((3.6, -2.0, zr + 4.6), (7.2, -2.0, zr + 4.6), 0.08, WHITE)] + [flat([(x + d * 0.0, zr + 4.5), (x + 0.5, zr + 4.5), (x + 0.25, zr + 3.9)], c, -1.98) for d, x, c in ((0, 3.7, RED), (0, 4.35, SUN), (0, 5.6, BLUE), (0, 6.3, TEAL))] + [flat([(5.45, zr + 6.0), (6.7, zr + 6.4), (5.45, zr + 6.9)], RED, -1.98)], col=[(5.4, -2.0, zr + 3.5, 0.16, 0.16, 7.0)], made="metal", on=rf, spec=["topple", 3.0, 60])
    v.part("Name", [box((9.4, 0.14, 1.0), (0, 5.0, Z + H + 0.1), F("#1F3E66", 0.4), bevel=0.04), letters("THE YACHT SEA CLUB", (0, 5.08, Z + H + 0.18), 0.66, L("#FFF3D6", 1.6, "#FFF6E2"), extrude=0.02), words("MEMBERS ONLY. WALLETS WELCOME", (0, 5.08, Z + H - 0.24), 0.2, SUN)], col=[(0, 5.0, Z + H + 0.1, 9.4, 0.18, 1.0)], made="wood", on=rf, spec=["fall", 3.0, 80])
    WD = T("wood", 1.4, "#7A4E34", grime=0.3)
    v.part("Bar", [bx(-6.6, -2.8, -2.6, -2.0, Z, Z + 1.05, WD), bx(-6.7, -2.7, -2.7, -1.85, Z + 1.05, Z + 1.12, BLACK)], col=[(-4.7, -2.3, Z + 0.55, 4.0, 0.8, 1.12)], made="wood", spec=["burst", 3.0, 200, [4, 1, 2]])
    v.put("who:ped_steward|ped_waiter:tray|till", -4.7, -3.5, Z, (0, 1))
    v.put("who:ped_mayor|ped_lady:coffee|lean", -4.0, -0.9, Z, (0.4, -1))
    for x, y in ((-5.0, 1.6), (3.6, 1.6), (4.6, -2.4)):
        v.put("p:cafe_table", x, y, Z)
        v.put("p:cafe_chair", x - 0.9, y, Z, (1, 0))
        v.put("p:cafe_chair", x + 0.9, y, Z, (-1, 0))
    v.put("p:globe", 1.6, -3.8, Z)
    v.put("p:aquarium", -0.4, -3.9, Z, (0, 1))
    v.put("p:cafe_table", -4.8, 5.9, Z)
    v.put("p:cafe_chair", -5.7, 5.9, Z, (1, 0))
    v.put("sit:ped_mayor|ped_business:slouch|coffee:0.46", -5.7, 5.9, Z, (1, 0))
    v.put("who:ped_guard|ped_steward:guard|cross", 1.8, 5.9, Z, (0, 1))
    for x in (-3.8, 3.8):
        v.lamp(x, -0.6, Z + H, 0.6, rf, r=0.26, energy=1.1)
    v.light(0, 6.0, Z + 2.8, "#FFE2B0", 0.9, 8.0, night=True)
    v.save()


def hy_ship():
    """EVER GIVEN UP, 84 m of it. Waterline at z = 0, bow towards +y; a flap at the stern lets people on."""
    v = Villa("hy_ship", WHITE)
    L, B, D = 84.0, 14.0, 5.2
    GRN = T("metal", 3.0, "#2F6B54", rough=0.9, grime=0.6)
    DK = T("metal", 2.0, "#8A4A3E", rough=1.0, grime=0.7)
    h, half, top = hull(L, B, -5.6, D, GRN, T("metal", 3.0, "#8E3A30", rough=1.0, grime=0.8), F("#E8E4D8", 0.7), DK, fine=0.72, blunt=2.2, sheer=1.1, rake=5.0, n=24, stern=0.94, full=0.92)
    y0 = -L / 2
    h += [letters("MAYBE TOMORROW LINE", (s * (B / 2 + 0.02), -4.0, 2.0), 3.0, F("#F2EEDF", 0.7), face=(s, 0), extrude=0.01) for s in (-1, 1)]
    h += [sphere(1.5, (0, L / 2 - 4.2, -3.4), T("metal", 3.0, "#8E3A30", rough=1.0, grime=0.8), scale=(0.8, 2.0, 1.0), segs=16, rings=10)]
    v.part("Hull", h, col=hullbox(L, -5.6, half, top, 14), fixed=True)
    # her name, either side of the bow and across the stern
    nm = []
    for s in (-1, 1):
        t = 0.855
        x, dx = half(t), (half(t + 0.04) - half(t - 0.04)) / (0.08 * L)
        q = letters("EVER GIVEN UP", (0, 0, 0), 1.25, F("#F2EEDF", 0.7), face=(s, 0), extrude=0.01)
        q.matrix_world = Matrix.Translation((s * (x + 0.10), y0 + L * t, D - 0.55)) @ Matrix.Rotation(-s * math.atan(dx), 4, "Z") @ q.matrix_world
        nm.append(q)
    nm += [letters("EVER GIVEN UP", (0, y0 - 0.03, 3.6), 1.1, F("#F2EEDF", 0.7), face=(0, -1), extrude=0.01), words("PORT OF REGRET", (0, y0 - 0.03, 2.5), 0.5, F("#F2EEDF", 0.7), face=(0, -1))]
    v.part("Names", nm, fixed=True)
    # the flap: down onto the quay (which lies 1.2 m above the water)
    k = raw([(-5.4, y0 - 9.6, 1.2), (-1.4, y0 - 9.6, 1.2), (-1.4, y0, D), (-5.4, y0, D)], [(0, 1, 2, 3)], DK, "Slope", out=False)
    if k.data.polygons[0].normal.z < 0:
        k.data.flip_normals()
    v.part("Flap", [prism([(y0 - 9.8, 1.2), (y0, D), (y0, D - 0.3), (y0 - 9.4, 1.1)], "x", -5.4, -1.4, DK, "Flap")] + bars([(-1.45, y0 - 9.4, 1.25), (-1.45, y0, D)], 0.02, 1.0, YEL, r=0.03, rails=(1.0, 0.5), step=1.6) + bars([(-5.35, y0 - 9.4, 1.25), (-5.35, y0, D)], 0.02, 1.0, YEL, r=0.03, rails=(1.0, 0.5), step=1.6), walk=[k], fixed=True)
    # rails round the deck
    pts = [(half(t) - 0.15, y0 + L * t, top(t)) for t in [i / 26 for i in range(26)]] + [(0.3, L / 2 - 0.6, top(0.99))]
    for i in range(0, len(pts) - 1, 2):
        q = pts[i:i + 3]
        for s in (-1, 1):
            c = []
            for a, b in zip(q, q[1:]):
                ln = math.hypot(b[0] - a[0], b[1] - a[1])
                c.append((s * (a[0] + b[0]) / 2, (a[1] + b[1]) / 2, (a[2] + b[2]) / 2 + 0.55, 0.08, ln, 1.1, (0, 0, s * math.atan2(a[0] - b[0], b[1] - a[1]))))
            v.part(v.new("Rail"), bars([(s * x, y, z) for x, y, z in q], 0.02, 1.05, WHITE, r=0.03, rails=(1.0, 0.5), step=1.7), col=c, made="metal", spec=["shove", 3.0, 60])
    # the house aft, the bridge with its wings, the funnel
    yh, zz = y0 + 11.0, D
    WHT = T("metal", 3.0, "#EFEDE4", rough=0.8, grime=0.6)
    for f in range(4):
        w, d = 11.0 - f * 0.3, 8.4 - f * 0.5
        o = [bx(-w / 2, w / 2, yh - d / 2, yh + d / 2, zz, zz + 2.7, WHT), bx(-w / 2 - 0.5, w / 2 + 0.5, yh - d / 2 - 0.5, yh + d / 2 + 0.7, zz + 2.7, zz + 2.82, WHT)]
        o += [box((0.62, 0.05, 0.75), (-w / 2 + 1.0 + i * (w - 2.0) / 6, yh + s * (d / 2 + 0.01), zz + 1.6), DGL, bevel=0.0) for i in range(7) for s in (-1, 1)] + [box((0.05, 0.62, 0.75), (s * (w / 2 + 0.01), yh - d / 2 + 1.0 + i * (d - 2.0) / 3, zz + 1.6), DGL, bevel=0.0) for i in range(4) for s in (-1, 1)]
        v.part("House%d" % f, o, col=[(0, yh, zz + 1.35, w, d, 2.7), (0, yh + 0.1, zz + 2.76, w + 1.0, d + 1.2, 0.12)], made="metal", on=(["House%d" % (f - 1)] if f else None), spec=["burst", 6.0, 5200, [4, 3, 2]])
        zz += 2.82
    o = [bx(-7.6, 7.6, yh - 1.2, yh + 3.2, zz, zz + 0.14, WHT), bx(-4.6, 4.6, yh - 2.6, yh + 2.4, zz, zz + 0.9, WHT), bx(-4.55, 4.55, yh - 2.5, yh + 2.35, zz + 0.9, zz + 2.0, DGL), bx(-5.0, 5.0, yh - 2.9, yh + 3.0, zz + 2.0, zz + 2.2, WHT)] + bars([(-7.5, yh + 3.1, zz + 0.14), (-7.5, yh - 1.1, zz + 0.14), (-4.7, yh - 1.1, zz + 0.14)], 0.02, 1.0, WHITE, r=0.03) + bars([(7.5, yh + 3.1, zz + 0.14), (7.5, yh - 1.1, zz + 0.14), (4.7, yh - 1.1, zz + 0.14)], 0.02, 1.0, WHITE, r=0.03)
    v.part("Bridge", o, col=[(0, yh, zz + 1.1, 9.2, 5.0, 2.2), (0, yh + 1.0, zz + 0.07, 15.2, 4.4, 0.14)], made="metal", on=["House3"], spec=["burst", 5.0, 2600, [4, 2, 2]])
    v.part("Banner", [bx(-4.4, 4.4, yh + 4.62, yh + 4.68, D + 1.0, D + 4.2, F("#F4F1E6", 0.9)), letters("WE'RE FINE", (0, yh + 4.70, D + 3.2), 1.25, RED, extrude=0.01), words("(SEND SNACKS)", (0, yh + 4.70, D + 1.8), 0.7, INK)], made="wood", on=["House0"], ghost=True)
    v.part("Funnel", [cyl(1.5, 5.4, (0, yh - 5.0, D + 9.6), F("#1C2C44", 0.6), verts=20), cyl(1.53, 1.3, (0, yh - 5.0, D + 10.6), YEL, verts=20), cyl(1.2, 0.06, (0, yh - 5.0, D + 12.31), BLACK, verts=20), bx(-1.9, 1.9, yh - 6.6, yh - 3.9, D, D + 7.0, WHT)], col=[(0, yh - 5.0, D + 9.6, 2.7, 2.7, 5.4), (0, yh - 5.2, D + 3.5, 3.8, 2.6, 7.0)], made="metal", on=["House0"], spec=["topple", 5.0, 1800])
    v.part("Mast", [beam((0, yh - 1.0, zz + 2.2), (0, yh - 1.0, zz + 6.4), 0.22, WHT), bx(-1.6, 1.6, yh - 1.1, yh - 0.9, zz + 4.8, zz + 5.0, WHT), bx(-1.4, 1.4, yh - 0.75, yh - 0.6, zz + 5.3, zz + 5.5, WHITE), sphere(0.12, (0, yh - 1.0, zz + 6.5), LIT("#FF3B30", 3.0, "#C8302C"), segs=8, rings=5)], col=[(0, yh - 1.0, zz + 4.3, 0.3, 0.3, 4.2)], made="metal", on=["Bridge"], spec=["topple", 3.0, 90])
    for s in (-1, 1):
        v.part(v.new("Boat"), [sphere(1.0, (s * 6.3, yh, D + 7.2), ORANGE, scale=(0.95, 2.6, 0.95), segs=16, rings=10), beam((s * 5.4, yh - 1.8, D + 5.7), (s * 6.4, yh - 1.8, D + 8.6), 0.12, WHT), beam((s * 5.4, yh + 1.8, D + 5.7), (s * 6.4, yh + 1.8, D + 8.6), 0.12, WHT)], col=[(s * 6.3, yh, D + 7.2, 1.7, 4.6, 1.7)], made="wood", on=["House1"], spec=["fall", 3.5, 700])
    # the cargo. Nobody's seen the list
    rng = random.Random(77)
    CC = ["#C8433A", "#2E6FA8", "#3E7D5A", "#D8A23A", "#8A8F96", "#7A4A8A", "#D8D3C4", "#2A9D8F", "#B8652F"]
    CC = [c for c in CC if c not in ("#7A4A8A", "#B8652F")]
    SAY = ["LATE", "VERY LATE", "SORRY", "FRAGILE", "WHOSE?", "NOT MINE", "EMPTY (HEAVY)", "BEES", "PIVOT", "RETURNS", "IKNOWEA", "MORE BEES"]
    DOOR = F("#C9CDD0", 0.5, 0.4)
    said = 0
    for b, y in enumerate((-22.6, -9.6, 3.4, 16.4)):
        over = 5 if b < 3 else 4
        for x_ in range(over):
            x = (x_ - (over - 1) / 2) * 2.56
            high = rng.choice([2, 3, 3, 4]) if b < 2 else rng.choice([1, 2, 2, 3])
            if (b, x_) == (1, 2):
                high = 1
            below = None
            for k in range(high):
                z0 = top((y - y0) / L) + 0.15 + k * 2.62
                m = T("metal", 2.0, rng.choice(CC), rough=0.9, grime=0.6)
                ex = 0.0 if k < high - 1 else rng.uniform(-0.08, 0.08)
                X0, X1, Y0, Y1 = x - 1.22 + ex, x + 1.22 + ex, y - 6.05, y + 6.05
                o = [bx(X0 + 0.05, X1 - 0.05, Y0 + 0.04, Y1 - 0.04, z0, z0 + 2.58, m)]
                for s, xx in ((-1, X0), (1, X1)):
                    if x_ in (0, over - 1) or k >= 2:
                        q = ribbed((xx, Y0 + 0.1), (xx, Y1 - 0.1), z0 + 0.16, z0 + 2.44, m, pitch=0.66, deep=0.05)
                        o += q if isinstance(q, list) else [q]
                    o += [bx(xx - 0.05, xx + 0.05, Y0, Y1, z, z + 0.16, m) for z in (z0, z0 + 2.42)] + [bx(xx - 0.07, xx + 0.07, yy - 0.08, yy + 0.08, z0, z0 + 2.58, m) for yy in (Y0 + 0.08, Y1 - 0.08)]
                    if (x_ == 0 and s < 0) or (x_ == over - 1 and s > 0):
                        o.append(letters(SAY[said % len(SAY)], (xx + s * 0.075, y, z0 + 1.3), 1.0, F("#F2EEDF", 0.7), face=(s, 0), extrude=0.0, res=1))
                        said += 1
                o += [cyl(0.03, 2.3, (x + ex + d, Y1 + 0.01, z0 + 1.29), DOOR, verts=6) for d in (-0.8, -0.35, 0.35, 0.8)]
                n = "C%d%d%d" % (b, x_, k)
                v.part(n, o, col=[(x + ex, y, z0 + 1.29, 2.44, 12.1, 2.58)], made="metal", on=[below] if below else None, spec=["shove", 5.0, 2600])
                below = n
    # one that's had enough, hanging over the side
    o = [bx(-1.2, 1.2, -6.0, 6.0, -1.29, 1.29, T("metal", 2.0, "#D8A23A", rough=0.9, grime=0.6))] + [letters("OVERBOARD", (s * 1.215, 0, 0), 1.2, F("#1C2C44", 0.7), face=(s, 0), extrude=0.0, res=1) for s in (-1, 1)]
    place(o, Matrix.Translation((7.4, 28.0, D + 1.9)) @ Matrix.Rotation(rad(38), 4, "Z") @ Matrix.Rotation(rad(24), 4, "X"))
    v.part("Loose", o, col=[(7.4, 28.0, D + 1.9, 2.4, 12.0, 2.58, (rad(24), 0, rad(38)))], made="metal", spec=["shove", 2.5, 2400])
    # anchors that didn't help, winches
    for s in (-1, 1):
        v.part(v.new("Winch"), [cyl(0.6, 1.4, (s * 1.8, 34.0, top(0.9) + 0.75), DARK, rot=(0, R90, 0), verts=16), bx(s * 1.8 - 0.9, s * 1.8 + 0.9, 33.5, 34.5, top(0.9), top(0.9) + 0.4, YEL)], col=[(s * 1.8, 34.0, top(0.9) + 0.7, 1.8, 1.3, 1.4)], made="metal", spec=["shove", 4.0, 900])
    v.put("who:ped_steward|ped_fisher:film|akimbo", 7.0, yh + 2.4, zz + 0.14, (1, 0.5))
    v.put("who:ped_worker:phone|cross", -2.0, y0 + 2.4, D, (0, -1))
    v.put("who:ped_steward:map", 3.6, y0 + 3.4, D, (0.3, 1))
    v.put("p:cafe_table", -4.4, y0 + 2.2, D)
    v.put("p:cafe_chair", -5.2, y0 + 2.2, D, (1, 0))
    v.put("p:bbq", 5.4, y0 + 4.6, D, (-1, 0))
    v.save()


def hf_fort():
    """FORT NIGHTLY. Open every other week. Not this one."""
    v = Villa("hf_fort", T("stone", 1.8, "#CDBFA2", grime=0.6), STONE, thick=1.0)
    ST, CAP = v.skin, T("stone", 1.4, "#DCD0B6", grime=0.5)
    X, Y, H = 11.0, 10.0, 3.8
    PV = T("cobble", 2.0, "#C9BFAC", grime=0.6)
    v.part("Yard", [bx(-X, X, -Y, Y, -1.0, 0.06, PV)], col=[(0, 0, -0.47, 2 * X, 2 * Y, 1.06)], fixed=True)
    WALLW = 1.1

    def curtain(axis, at, u0, u1, holes=()):
        q = max(1, int(round((u1 - u0) / 4.4)))
        for i in range(q):
            a, b = u0 + (u1 - u0) * i / q, u0 + (u1 - u0) * (i + 1) / q
            if any(a < h1 - 0.05 and b > h0 + 0.05 for h0, h1 in holes):
                continue
            o = [along(axis, a, b, at - WALLW / 2, at + WALLW / 2, -0.6, H, ST), along(axis, a, b, at - WALLW / 2 - 0.1, at + WALLW / 2 + 0.1, H - 0.5, H - 0.32, CAP)]
            n = max(1, int((b - a) / 1.45))
            for j in range(n):
                u = a + (b - a) * (j + 0.5) / n
                o.append(along(axis, u - 0.42, u + 0.42, at - WALLW / 2, at + WALLW / 2, H, H + 0.75, ST))
                o.append(along(axis, u - 0.46, u + 0.46, at - WALLW / 2 - 0.04, at + WALLW / 2 + 0.04, H + 0.75, H + 0.83, CAP))
            c = ((a + b) / 2, at) if axis == "x" else (at, (a + b) / 2)
            s = (b - a, WALLW) if axis == "x" else (WALLW, b - a)
            v.part(v.new("Wall"), o, col=[c + (H / 2 - 0.2,) + s + (H + 0.8,)], made="stone", spec=["burst", 6.0, 3800, [3, 2, 3] if axis == "x" else [2, 3, 3]])
    curtain("x", Y, -X + 2.0, -2.2)
    curtain("x", Y, 2.2, X - 2.0)
    # (1742: they came through here. It was a removal van)
    curtain("x", -Y, -X + 2.0, X - 2.0, holes=[(-2.4, 2.0)])
    curtain("y", -X, -Y + 2.0, Y - 2.0)
    curtain("y", X, -Y + 2.0, Y - 2.0)
    rng = random.Random(4)
    v.part("Rubble", [box((rng.uniform(0.3, 0.9), rng.uniform(0.3, 0.8), rng.uniform(0.25, 0.6)), (rng.uniform(-2.6, 2.4), -Y + rng.uniform(-1.6, 1.4), rng.uniform(0.1, 0.35)), ST, bevel=0.06, rot=(rng.uniform(-0.4, 0.4), rng.uniform(-0.4, 0.4), rng.uniform(0, 3))) for _ in range(17)], col=[(-1.6, -Y - 0.2, 0.25, 1.6, 1.8, 0.5), (1.6, -Y + 0.3, 0.25, 1.2, 1.6, 0.5)], made="stone", spec=["burst", 2.5, 600, [3, 2, 1]])
    v.part("Plaque", [box((1.7, 0.08, 0.9), (4.0, -Y + WALLW / 2 + 0.05, 1.7), F("#7A6A3A", 0.4, 0.5), bevel=0.02), words("THE BREACH OF 1742", (4.0, -Y + WALLW / 2 + 0.10, 1.96), 0.14, WHITE), words("MADE BY A SOFA.", (4.0, -Y + WALLW / 2 + 0.10, 1.70), 0.13, WHITE), words("IT DIDN'T FIT THE GATE", (4.0, -Y + WALLW / 2 + 0.10, 1.48), 0.12, WHITE)], made="metal", on=["Wall8"], ghost=True)
    for i, (sx, sy) in enumerate(((-1, 1), (1, 1), (-1, -1), (1, -1))):
        x, y = sx * (X - 0.6), sy * (Y - 0.6)
        o = [cyl(2.2, H + 2.6, (x, y, (H + 1.4) / 2), ST, verts=20, r2=2.0), cyl(2.35, 0.3, (x, y, H + 1.9), CAP, verts=20)] + [box((0.5, 0.9, 0.7), (x + 2.0 * math.cos(rad(a)), y + 2.0 * math.sin(rad(a)), H + 2.35), ST, bevel=0.0, rot=(0, 0, rad(a))) for a in range(0, 360, 45)]
        v.part("Tower%d" % i, o, col=[(x, y, H / 2 + 0.7, 3.6, 3.6, H + 3.6), (x, y, H / 2 + 0.7, 2.6, 4.2, H + 3.4), (x, y, H / 2 + 0.7, 4.2, 2.6, H + 3.4)], made="stone", spec=["burst", 7.0, 9000, [3, 3, 4]])
    # the gate
    o = [bx(s * 2.75 - 0.75, s * 2.75 + 0.75, Y - 1.0, Y + 1.0, -0.6, 5.0, ST) for s in (-1, 1)] + [bx(-3.5, 3.5, Y - 1.0, Y + 1.0, 4.2, 5.6, ST), bx(-3.65, 3.65, Y - 1.1, Y + 1.1, 5.6, 5.8, CAP)] + [box((0.8, 2.0, 0.7), (-3.1 + k * 1.55, Y, 6.15), ST, bevel=0.0) for k in range(5)]
    v.part("Gate", o, col=[(s * 2.75, Y, 2.2, 1.5, 2.0, 5.6) for s in (-1, 1)] + [(0, Y, 5.1, 7.0, 2.0, 1.9)], made="stone", spec=["burst", 7.0, 8000, [4, 2, 4]])
    v.part("Name", [box((5.4, 0.1, 1.15), (0, Y + 1.05, 4.92), T("planks", 2.4, "#6A4A30", grime=0.4), bevel=0.03), letters("FORT NIGHTLY", (0, Y + 1.11, 5.08), 0.66, F("#FFE9B8", 0.5), extrude=0.02), words("OPEN EVERY OTHER WEEK. NOT THIS ONE", (0, Y + 1.11, 4.56), 0.2, F("#FFE9B8", 0.5))], made="wood", on=["Gate"], ghost=True)
    WD = T("planks", 2.4, "#7A5334", grime=0.5)
    # (one leaf of it open, somebody's always late)
    lf = [bx(0, 1.95, -0.08, 0.08, 0.1, 4.1, WD)] + [bx(0, 1.95, 0.08, 0.12, z, z + 0.16, DARK) for z in (0.7, 2.0, 3.4)]
    v.part("LeafA", place(lf, Matrix.Translation((-1.98, Y - 0.3, 0)) @ Matrix.Rotation(rad(-82), 4, "Z")) or lf, col=[(-1.85, Y - 1.25, 2.1, 0.2, 1.95, 4.0)], made="wood", on=["Gate"], spec=["burst", 4.0, 160, [2, 1, 3]])
    # cannons: they fire at four, at pigeons
    IR = F("#2A2D31", 0.45, 0.6)
    for i, (x, y, a) in enumerate(((-7.6, 4.4, 90), (-7.6, -2.6, 90), (7.6, 4.4, -90), (7.6, -2.6, -90))):
        q = [cyl(0.27, 2.3, (0, 0.55, 1.02), IR, rot=(-R90 + 0.10, 0, 0), verts=16, r2=0.19), cyl(0.31, 0.22, (0, -0.55, 0.92), IR, rot=(-R90 + 0.10, 0, 0), verts=16), sphere(0.13, (0, -0.76, 0.9), IR, segs=10, rings=7), cyl(0.25, 0.12, (0, 1.68, 1.13), IR, rot=(-R90 + 0.10, 0, 0), verts=16)]
        q += [prism([(-1.0, 0.3), (0.7, 0.62), (0.7, 0.9), (-0.2, 0.86), (-1.0, 0.52)], "x", s * 0.36 - 0.06, s * 0.36 + 0.06, WD, "Cheek") for s in (-1, 1)]
        q += [cyl(0.42, 0.1, (s * 0.52, 0.34, 0.42), WD, rot=(0, R90, 0), verts=18) for s in (-1, 1)] + [cyl(0.24, 0.1, (s * 0.52, -0.72, 0.24), WD, rot=(0, R90, 0), verts=14) for s in (-1, 1)]
        place(q, Matrix.Translation((x, y, 0.06)) @ Matrix.Rotation(rad(a), 4, "Z"))
        v.part("Cannon%d" % i, q, col=[(x, y, 0.65, 2.6, 1.2, 1.2)], made="metal", spec=["shove", 3.5, 520])
        v.part("Balls%d" % i, [sphere(0.14, (x + dx, y + 1.5 + dy, 0.2 + dz), IR, segs=9, rings=6) for dx, dy, dz in ((0, 0, 0), (0.28, 0, 0), (0.14, 0.24, 0), (0.14, 0.08, 0.23))], col=[(x + 0.14, y + 1.6, 0.25, 0.5, 0.5, 0.45)], made="metal", spec=["burst", 2.0, 40, [2, 2, 1]])
    # the flag they never surrendered, only washed
    v.part("Flag", [cyl(0.07, 9.0, (0, 0.8, 4.5), WHITE, verts=10), cyl(0.5, 0.3, (0, 0.8, 0.15), CAP, verts=16), raw([(-0.08, 0.8, 7.0), (-2.7, 0.8, 7.1), (-2.7, 0.8, 8.6), (-0.08, 0.8, 8.7)], [(0, 1, 2, 3), (3, 2, 1, 0)], F("#F6F3EA", 0.8), "Cloth", out=False), words("NO", (-1.4, 0.83, 7.95), 0.7, RED), words("NO", (-1.4, 0.77, 7.95), 0.7, RED, face=(0, -1))], col=[(0, 0.8, 4.5, 0.2, 0.2, 9.0)], made="metal", spec=["topple", 3.5, 90])
    # the shop: the only part of it that was ever defended
    o = [bx(-1.6, 1.6, -5.6, -4.8, 0.06, 1.0, WD), bx(-1.7, 1.7, -5.7, -4.6, 1.0, 1.08, WD)] + [bx(s * 1.6 - 0.05, s * 1.6 + 0.05, y - 0.05, y + 0.05, 0.06, 2.5 + (0.3 if y < -6 else 0), WD) for s in (-1, 1) for y in (-6.8, -4.8)]
    STR = [F("#C8433A", 0.8), F("#F4F1E6", 0.8)]
    o += [raw([(-1.9 + k * 0.475, -7.1, 2.95), (-1.9 + (k + 1) * 0.475, -7.1, 2.95), (-1.9 + (k + 1) * 0.475, -4.2, 2.35), (-1.9 + k * 0.475, -4.2, 2.35)], [(0, 1, 2, 3), (3, 2, 1, 0)], STR[k % 2], "Awning", out=False) for k in range(8)]
    o += [box((3.0, 0.06, 0.5), (0, -4.22, 2.6), F("#1C2C44", 0.6), bevel=0.0), words("SIEGE THE DAY  -  GIFTS", (0, -4.18, 2.6), 0.23, WHITE)] + [box((0.3, 0.3, 0.3), (-1.2 + i * 0.4, -5.15, 1.24), [RED, BLUE, SUN, TEAL][i % 4], bevel=0.03) for i in range(7)]
    v.part("Shop", o, col=[(0, -5.2, 0.55, 3.4, 1.1, 1.1), (0, -5.6, 2.65, 3.8, 2.9, 0.2)], made="wood", spec=["burst", 3.0, 160, [3, 2, 2]])
    v.put("who:ped_clerk|ped_teacher:till|wave", 0.0, -6.2, 0.06, (0, 1))
    v.put("who:ped_guard:guard", -3.0, Y + 1.9, 0.0, (0, 1))
    v.put("who:ped_guard:guard|sleep", 3.2, Y + 1.9, 0.0, (0, 1))
    v.put("who:ped_tourist:film|map", 2.6, 2.6, 0.06, (-0.6, -0.5))
    v.put("who:ped_teacher:point", -3.4, 0.0, 0.06, (1, 0.2))
    v.put("who:ped_kid|ped_girl:cheer|wave", -5.6, 4.4, 0.06, (-1, 0))
    v.put("p:bench", 6.0, -7.4, 0.06, (0, 1))
    for x in (-8.0, 8.0):
        v.light(x, 0.8, 3.2, "#FFD9A0", 0.9, 9.0, night=True)
    v.light(0, Y + 2.4, 3.6, "#FFD9A0", 0.8, 8.0, night=True)
    v.save()


def hm_mount():
    """MOUNT RETURNMORE: four who said it would fit."""
    v = Villa("hm_mount", STONE)
    RK = T("rock", 5.0, "#CFC6B6", rough=1.0, grime=0.5)
    M0 = F("#C8BEAE", 0.9)

    def head(x, y, z, kind):
        P = Matrix.Translation((x, y, z))
        s = lambda r, at, k=(1, 1, 1): sphere(r, at, M0, scale=k, segs=24, rings=16)
        o = []
        if kind != "box":
            o += [s(3.6, (0, 0, 0), (0.92, 0.95, 1.2)), s(2.6, (0, 0.6, -2.6), (0.95, 1.0, 0.85))]                         # skull, jaw
            o += [s(1.0, (0, 3.6, -0.7), (0.62, 0.9, 0.9)), beam((0, 3.2, 1.0), (0, 4.1, -0.7), 0.8, M0)]                     # nose
            o += [box((2.3, 1.3, 0.62), (k * 1.45, 3.0, 1.1), M0, bevel=0.2, rot=(0, k * 0.16, 0)) for k in (-1, 1)]       # brows
            o += [s(0.72, (k * 1.4, 2.95, 0.25), (1, 0.7, 0.72)) for k in (-1, 1)]                                        # eyes
            o += [s(0.95, (k * 3.3, -0.1, -0.2), (0.4, 0.8, 1.2)) for k in (-1, 1)]                                       # ears
        if kind == "mover":
            o += [s(3.75, (0, -0.1, 1.5), (0.98, 1.0, 0.95)), box((5.4, 3.4, 0.45), (0, 4.0, 2.0), M0, bevel=0.2, rot=(-0.12, 0, 0)), box((1.9, 0.5, 1.3), (0, 3.55, 3.3), M0, bevel=0.1)]
            o += [s(0.85, (k * 0.95, 3.6, -1.75), (1.5, 0.7, 0.62)) for k in (-1, 1)]
        elif kind == "granny":
            o += [s(3.9, (0, -0.8, 1.2), (1.02, 0.95, 1.05)), s(1.9, (0, -0.8, 5.4))] + [s(1.0, (math.cos(rad(a)) * 3.2, 1.3 + math.sin(rad(a)) * 0.4, 2.0 + math.sin(rad(a)) * 2.0)) for a in range(20, 161, 28)]
            o += [torus(1.15, 0.24, (k * 1.45, 3.7, 0.2), M0, rot=(R90, 0, 0)) for k in (-1, 1)] + [beam((-0.5, 3.8, 0.3), (0.5, 3.8, 0.3), 0.35, M0), box((2.2, 0.8, 0.4), (0, 3.1, -2.5), M0, bevel=0.15)]
        elif kind == "boss":
            o += [s(1.6, (k * 1.5, 2.2, -3.2), (1.0, 0.9, 1.2)) for k in (-1, 1)] + [s(2.3, (0, 1.6, -4.6), (1.1, 0.9, 1.1)), box((5.2, 2.6, 0.7), (0, 1.8, 2.7), M0, bevel=0.3, rot=(0.1, 0, 0)), s(3.5, (0, -0.4, 2.6), (1.15, 1.1, 0.6))]
            o += [box((2.6, 0.8, 0.5), (0, 3.2, -2.2), M0, bevel=0.2)]
        else:
            # the fourth: a box. He was very well wrapped
            o += [box((7.2, 7.0, 7.6), (0, -0.3, -0.4), M0, bevel=0.25), box((1.3, 7.2, 7.8), (0, -0.25, -0.4), M0, bevel=0.1), box((7.3, 3.2, 0.5), (0, 3.6, 4.4), M0, bevel=0.1, rot=(0.5, 0, 0))]
            o += [s(0.55, (k * 1.5, 3.3, 0.5), (0.8, 0.7, 1.4)) for k in (-1, 1)] + [s(0.42, (math.sin(rad(a)) * 1.9, 3.3, -1.2 - math.cos(rad(a)) * 1.3)) for a in range(-66, 67, 12)]
        return place(o, P)
    rng = random.Random(9)
    o = head(13.6, 0.0, 9.0, "mover") + head(4.6, -0.6, 9.6, "granny") + head(-4.6, -0.8, 9.2, "boss") + head(-13.6, 0.2, 8.8, "box")
    # the mountain they come out of
    for i in range(46):
        x = rng.uniform(-22, 22)
        r = rng.uniform(3.4, 5.4)
        o.append(sphere(r, (x, rng.uniform(-7.5, -4.2), rng.uniform(-1.0, 8.6) * (1.0 - (abs(x) / 27) ** 3)), M0, scale=(1.2, 0.8, 1.1), segs=14, rings=10))
    for i in range(30):
        x = rng.uniform(-21, 21)
        o.append(sphere(rng.uniform(2.2, 3.6), (x, rng.uniform(-2.0, 2.2), rng.uniform(-3.0, 1.6)), M0, scale=(1.2, 0.9, 0.9), segs=12, rings=8))
    bpy.ops.object.select_all(action="DESELECT")
    for q in o:
        q.select_set(True)
    bpy.context.view_layer.objects.active = o[0]
    bpy.ops.object.join()
    q = bpy.context.view_layer.objects.active
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    for kind, name, put in (("REMESH", "R", {"mode": "VOXEL", "voxel_size": 0.27}), ("SMOOTH", "S", {"iterations": 2, "factor": 0.5}), ("DISPLACE", "D", {"strength": 0.9}), ("DECIMATE", "C", {"ratio": 0.075})):
        mod = q.modifiers.new(name, kind)
        for k, val in put.items():
            setattr(mod, k, val)
        if kind == "DISPLACE":
            tex = bpy.data.textures.new("Chips", "VORONOI")
            tex.noise_scale = 1.5
            tex.noise_intensity = 0.6
            mod.texture = tex
            mod.mid_level = 0.35
            mod.strength = 0.42
            mod.texture_coords = "GLOBAL"
        bpy.ops.object.modifier_apply(modifier=name)
    q.data.materials.clear()
    q.data.materials.append(RK)
    for p in q.data.polygons:
        p.material_index = 0
        p.use_smooth = False
    # (nobody sees it from underneath or from inside the hill)
    import bmesh
    bm = bmesh.new()
    bm.from_mesh(q.data)
    bmesh.ops.delete(bm, geom=[f for f in bm.faces if all(w.co.z < -4.5 or w.co.y < -8.8 for w in f.verts)], context="FACES")
    bm.to_mesh(q.data)
    bm.free()
    v.part("Rock", [q], col=[(0, -5.6, 3.0, 42.0, 5.5, 16.0)] + [(x, -0.4, 8.8, 6.6, 6.4, 9.6) for x in (13.6, 4.6, -4.6, -13.6)] + [(0, 0.4, -0.6, 40.0, 6.0, 6.0)], fixed=True)
    # they haven't quite finished the last one
    SC = F("#C9A227", 0.6, 0.3)
    p = [cyl(0.06, 15.0, (x, y, 6.4), SC, verts=7) for x in (-19.0, -16.6, -14.2) for y in (5.2, 6.8)] + [beam((-19.2, y, z), (-14.0, y, z), 0.09, SC) for y in (5.2, 6.8) for z in (2.0, 5.0, 8.0, 11.0)] + [bx(-19.2, -14.0, 5.1, 6.9, z + 0.05, z + 0.12, DECKB) for z in (2.0, 5.0, 8.0, 11.0)] + [beam((-19.0, 6.85, 2.0 + k * 3.0), (-14.2, 6.85, 5.0 + k * 3.0), 0.06, SC) for k in range(3)]
    v.part("Scaffold", p, col=[(-16.6, 6.0, z, 5.2, 1.8, 0.16) for z in (2.08, 5.08, 8.08, 11.08)] + [(x, 6.0, 6.4, 0.12, 1.7, 15.0) for x in (-19.0, -14.2)], made="metal", spec=["topple", 3.5, 700])
    v.part("Board", [bx(s * 3.2 - 0.12, s * 3.2 + 0.12, 13.9, 14.1, -6.0, 0.6, DECKB) for s in (-1, 1)] + [box((8.2, 0.14, 2.4), (0, 14.12, 0.4), DECKB, bevel=0.03), letters("MOUNT RETURNMORE", (0, 14.2, 0.85), 0.75, WHITE, extrude=0.015), words("FOUR WHO SAID IT WOULD FIT", (0, 14.2, 0.05), 0.36, SUN), words("(THE FOURTH IS A BOX. HE STARTED IT)", (0, 14.2, -0.45), 0.24, WHITE)], col=[(0, 14.0, -1.6, 8.2, 0.3, 6.4)], made="wood", spec=["topple", 3.0, 160])
    v.put("who:ped_worker:drill|carry", -16.4, 6.0, 11.13, (0, -1))
    v.light(-6.0, 13.0, 1.0, "#FFF2D8", 2.2, 24.0, night=True, spot=None)
    v.light(8.0, 13.0, 1.0, "#FFF2D8", 2.2, 24.0, night=True)
    v.save()


ALL = {"hy_buoy_r": hy_buoy_r, "hy_buoy_g": hy_buoy_g, "hy_m1": hy_m1, "hy_m2": hy_m2, "hy_m3": hy_m3, "hy_s1": hy_s1, "hy_s2": hy_s2, "hy_s3": hy_s3, "hy_s4": hy_s4, "hy_m4": hy_m4, "hy_sunk": hy_sunk, "hy_jetty": hy_jetty, "hy_club": hy_club, "hy_ship": hy_ship, "hf_fort": hf_fort, "hm_mount": hm_mount}

if __name__ == "__main__":
    main(ALL)
