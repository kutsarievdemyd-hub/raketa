"""What's let into the streets: manhole lids, drains, a water valve's little lid (scripts/tarmac.gd).

Run (Blender 4.x):
    blender -b --python pivot-game/tools/make_street.py
The road's surface is z = 0. Everything stands out of it by a centimetre at most.
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import make_rooms as R  # noqa: E402
from make_models import box, cyl, export, mat, reset, torus  # noqa: E402
from make_rooms import toptext  # noqa: E402

IRON = mat("StreetIron", "#43464C", 0.5, 0.75)
WORN = mat("StreetIronWorn", "#6B6E74", 0.36, 0.85)
HOLE = mat("StreetHole", "#08090A", 1.0)
MORTAR = mat("StreetMortar", "#5E5E5F", 0.95)


def lid(r):
    cyl(r + 0.13, 0.006, (0, 0, 0.0025), MORTAR, verts=28)
    cyl(r + 0.055, 0.012, (0, 0, 0.004), IRON, verts=40)
    cyl(r + 0.012, 0.0125, (0, 0, 0.0043), HOLE, verts=40)
    cyl(r, 0.014, (0, 0, 0.0045), IRON, verts=40)


def manhole():
    reset()
    lid(0.36)
    # a waffle, polished by the traffic
    n = 9
    for i in range(n):
        for j in range(n):
            x, y = (i - (n - 1) / 2) * 0.066, (j - (n - 1) / 2) * 0.066
            if math.hypot(x, y) < 0.3 and not (abs(y) < 0.05 and abs(x) < 0.22):
                box((0.04, 0.04, 0.006), (x, y, 0.0125), WORN, bevel=0.0)
    box((0.42, 0.085, 0.004), (0, 0, 0.0125), IRON, bevel=0.0)
    toptext("PIVOT  WATER", (0, -0.012, 0.0145), 0.052, WORN)
    for s in (-1, 1):
        cyl(0.018, 0.004, (s * 0.31, 0, 0.0125), HOLE, verts=10)
    export("manhole")


def manhole_round():
    reset()
    lid(0.34)
    for r in (0.3, 0.225, 0.15):
        torus(r, 0.007, (0, 0, 0.0105), WORN)
    for k in range(16):
        a = k / 16 * 2 * math.pi
        for r in (0.262, 0.188):
            box((0.05, 0.016, 0.006), (math.cos(a) * r, math.sin(a) * r, 0.0125), WORN, rot=(0, 0, a), bevel=0.0)
    toptext("SEWER", (0, -0.018, 0.0125), 0.062, WORN)
    for s in (-1, 1):
        cyl(0.016, 0.004, (0, s * 0.11, 0.0118), HOLE, verts=10)
    export("manhole_round")


def valve_lid():
    reset()
    box((0.26, 0.26, 0.006), (0, 0, 0.0025), MORTAR, bevel=0.0)
    cyl(0.088, 0.013, (0, 0, 0.004), IRON, verts=24)
    cyl(0.07, 0.014, (0, 0, 0.0046), WORN, verts=24)
    toptext("W", (0, -0.022, 0.0118), 0.07, IRON)
    export("valve_lid")


def drain():
    """At the kerb: a grate, and the slot in the kerbstone behind it."""
    reset()
    w, d = 0.62, 0.42
    box((w + 0.2, d + 0.12, 0.006), (0, -0.02, 0.0025), MORTAR, bevel=0.0)
    box((w, d, 0.008), (0, 0, 0.0035), HOLE, bevel=0.0)
    for s in (-1, 1):
        box((w + 0.06, 0.035, 0.014), (0, s * d / 2, 0.005), IRON, bevel=0.0)
        box((0.035, d, 0.014), (s * w / 2, 0, 0.005), IRON, bevel=0.0)
    for k in range(9):
        box((0.026, d, 0.012), ((k - 4) * 0.066, 0, 0.0055), WORN, bevel=0.0)
    box((w, 0.03, 0.012), (0, 0, 0.005), IRON, bevel=0.0)
    export("drain")


ALL = [manhole, manhole_round, valve_lid, drain]
if __name__ == "__main__":
    only = [s for s in os.environ.get("ONLY", "").split(",") if s]
    for f in ALL:
        if not only or f.__name__ in only:
            f()
