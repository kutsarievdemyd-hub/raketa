"""X MARKS THE SPOT: what stands (and lies) where somebody has buried something, and the hole that's left afterwards.
See arch_kit.py; where they are and what's in them: godot/scripts/treasure.gd.

    cd pivot-game/tools; ONLY=tr_x_sand blender -b --python make_treasure.py
"""
import math
import os
import random
import sys

from mathutils import Matrix  # noqa: E402

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from arch_kit import *  # noqa: E402,F401,F403
from make_country import DARK, INK, STEEL  # noqa: E402,F401
from make_market import CREAM, ball, cone, moved  # noqa: E402,F401
from make_shore import RED  # noqa: E402,F401

SAND = T("sand", 2.0, "#F2E2BE", grime=0.2)
WET = T("sand", 2.0, "#C9B184", grime=0.3)
DIRT = T("dirt", 2.0, "#C9B49A", grime=0.3)
DIRT2 = T("dirt", 2.0, "#96806A", grime=0.4)
SNOW = T("snow", 2.0, "#FFFFFF", grime=0.0)
SNOW2 = T("snow", 2.0, "#D3E2F0", grime=0.1)
REDS = T("planks", 1.6, "#E0453A", grime=0.45)
REDS2 = T("planks", 1.6, "#C93A31", grime=0.5)
OLD = T("siding", 2.2, "#DDC79C", grime=0.35)
STICK = T("wood", 1.4, "#B08E62", grime=0.4)
PIT = F("#17110C", 1.0)
SOILS = {"sand": (SAND, WET), "dirt": (DIRT, DIRT2), "snow": (SNOW, SNOW2)}


def heap(r0, r1, h, m, seed, dip=0.0, n=28, wob=0.13):
    """Ground that's been turned over: a low mound, or (dip > 0) a bank round a hole."""
    rnd = random.Random(seed)
    ph = [rnd.uniform(0, 6.28) for _ in range(4)]

    def w(t):
        return 1.0 + wob * (math.sin(t * 2 + ph[0]) * 0.5 + math.sin(t * 3 + ph[1]) * 0.35 + math.sin(t * 5 + ph[2]) * 0.3)
    rows = [(r1, -0.25), (r1 * 0.985, -0.03), (r1 * 0.86, h * 0.42), (r1 * 0.70 if not dip else (r0 + r1) * 0.5 + 0.08, h * 0.95), ((r0 + r1) * 0.5 - 0.10 if dip else r1 * 0.42, h * (0.9 if dip else 1.12))]
    if dip:
        rows += [(r0, h * 0.30), (r0 * 0.86, 0.035)]
    v, f = [], []
    for k, (r, z) in enumerate(rows):
        for i in range(n):
            t = i * math.tau / n
            zz = z + (rnd.uniform(-0.035, 0.05) if 1 < k < 5 else 0.0)
            v.append((math.cos(t) * r * w(t), math.sin(t) * r * w(t), zz))
    for k in range(len(rows) - 1):
        for i in range(n):
            j = (i + 1) % n
            f.append((k * n + i, k * n + j, (k + 1) * n + j, (k + 1) * n + i))
    v.append((0, 0, rows[-1][1]))
    top = (len(rows) - 1) * n
    for i in range(n):
        f.append((top + i, top + (i + 1) % n, len(v) - 1))
    v.append((0, 0, -0.25))
    for i in range(n):
        f.append(((i + 1) % n, i, len(v) - 1))
    return raw(v, f, m, "Heap", smooth=True)


def clods(r0, r1, m, seed, n=14):
    rnd = random.Random(seed)
    o = []
    for _ in range(n):
        t, r, s = rnd.uniform(0, 6.28), rnd.uniform(r0, r1), rnd.uniform(0.05, 0.13)
        o.append(ball(s, (math.cos(t) * r, math.sin(t) * r, s * 0.35), m, sx=rnd.uniform(0.8, 1.3), sz=0.75, seg=7, rings=5))
    return o


def cross(soil, seed):
    a = Arch("tr_x_" + soil)
    m, m2 = SOILS[soil]
    o = [heap(0, 1.35, 0.13, m2, seed)] + clods(1.1, 1.7, m2, seed + 1)
    for i, (ang, z, mm) in enumerate([(math.radians(43), 0.165, REDS), (math.radians(-46), 0.215, REDS2)]):
        L, h, t = 1.02, 0.17, 0.025
        # (one end's broken off, not sawn)
        pts = [(-L, -h), (L - 0.12, -h), (L - 0.02, -h * 0.4), (L - 0.09, 0.0), (L + 0.04, h * 0.5), (L - 0.05, h), (-L, h)]
        p = prism(pts, "z", z - t, z + t, mm, "Plank")
        bits = [p] + [cyl(0.016, 0.03, (x, y, z + t), STEEL, verts=6) for x, y in ((-0.05, 0.07), (0.06, -0.06))]
        o += moved(bits, Matrix.Rotation(ang, 4, "Z") @ Matrix.Rotation(math.radians(2.0 if i else -1.5), 4, "Y"))
    a.part("X", o, made="wood", col=[], ghost=True)
    a.save()


def hole(soil, seed):
    a = Arch("tr_hole_" + soil)
    m, m2 = SOILS[soil]
    o = [heap(0.78, 1.65, 0.34, m2, seed, dip=1.0, wob=0.1), cyl(0.80, 0.03, (0, 0, 0.045), PIT, verts=24)]
    o += clods(1.5, 2.3, m2, seed + 1, 18) + clods(0.9, 1.4, m, seed + 2, 6)
    # the two planks, thrown aside
    for x, y, ang, mm in ((1.75, 0.9, 0.5, REDS), (1.55, 1.25, 2.0, REDS2)):
        o += moved([bx(-1.0, 1.0, -0.17, 0.17, -0.025, 0.025, mm, bevel=0.0)], Matrix.Translation((x, y, 0.06 if mm is REDS else 0.12)) @ Matrix.Rotation(ang, 4, "Z") @ Matrix.Rotation(0.04, 4, "Y"))
    a.part("Hole", o, made="stone", col=[], ghost=True)
    a.save()


def sign(name, lines, lean=0.05):
    """A shovel somebody's left, and a board that's no help."""
    a = Arch(name)
    w = max(len(s) for s in lines) * 0.092 + 0.18
    hh = 0.17 * len(lines) + 0.12
    z1 = 1.62
    o = [bx(-0.045, 0.045, -0.045, 0.045, -0.5, z1 + 0.10, STICK, bevel=0.008)]
    o.append(moved([bx(-w / 2, w / 2, 0.045, 0.08, z1 - hh, z1, OLD, bevel=0.006)], Matrix.Translation((0, 0, z1)) @ Matrix.Rotation(lean, 4, "Y") @ Matrix.Translation((0, 0, -z1)))[0])
    for i, s in enumerate(lines):
        o += moved([words(s, (0, 0.082, z1 - 0.205 - 0.17 * i), 0.135, INK)], Matrix.Translation((0, 0, z1)) @ Matrix.Rotation(lean, 4, "Y") @ Matrix.Translation((0, 0, -z1)))
    a.part("Board", o, col=[(0, 0, 0.8, 0.12, 0.12, 1.7), (0, 0.06, z1 - hh / 2, w, 0.06, hh)], made="wood", spec=["topple", 2.0, 12])
    # the shovel: blade in the ground
    s = [cyl(0.018, 1.05, (0, 0, 0.72), STICK, verts=8), cyl(0.028, 0.18, (0, 0, 0.22), STEEL, verts=8)]
    s.append(bx(-0.12, 0.12, -0.012, 0.012, -0.14, 0.17, STEEL, bevel=0.01))
    s += [cyl(0.016, 0.16, (0, 0, 1.31), STICK, verts=8, rot=(0, math.pi / 2, 0)), beam((-0.07, 0, 1.31), (0, 0, 1.2), 0.022, STICK), beam((0.07, 0, 1.31), (0, 0, 1.2), 0.022, STICK)]
    M = Matrix.Translation((w / 2 + 0.45, 0.25, 0.0)) @ Matrix.Rotation(0.16, 4, "Y") @ Matrix.Rotation(-0.1, 4, "X") @ Matrix.Rotation(0.5, 4, "Z")
    a.part("Shovel", moved(s, M), col=[(w / 2 + 0.55, 0.25, 0.65, 0.12, 0.12, 1.3)], made="wood", spec=["topple", 1.4, 3])
    a.save()


SIGNS = {"tr_sign_a": ["NOTHING", "BURIED HERE"], "tr_sign_b": ["DEFINITELY", "NOT TREASURE"], "tr_sign_c": ["DO NOT DIG", "WE JUST FINISHED"],
         "tr_sign_d": ["X = OTHER SPOT"], "tr_sign_e": ["SHH"], "tr_sign_f": ["LOST: 1 CHEST", "PLEASE STOP", "LOOKING"]}

ALL = {}
for _i, _s in enumerate(SOILS):
    ALL["tr_x_" + _s] = (lambda s=_s, i=_i: cross(s, 40 + i))
    ALL["tr_hole_" + _s] = (lambda s=_s, i=_i: hole(s, 60 + i))
for _k, _v in SIGNS.items():
    ALL[_k] = (lambda k=_k, v=_v: sign(k, v))

if __name__ == "__main__":
    main(ALL)
