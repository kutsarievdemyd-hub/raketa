"""When somebody of the crew comes apart (godot/scripts/parts.gd): the spring and the stuffing that show where something's
missing, bandages to put it back on with, and the FIRST AID-ISH box.

    cd pivot-game/tools; ONLY=pt_kit blender -b --python make_patches.py
"""
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from arch_kit import *  # noqa: E402,F401,F403
from make_country import CHROME, INK, STEEL, WHITE  # noqa: E402,F401
from make_market import CREAM, GOLD, OLDWOOD, ball  # noqa: E402,F401
from make_shore import BLUE, RED, SUN, TEAL  # noqa: E402,F401

COTTON = F("#F7F3EA", 0.95)
GAUZE = F("#F1E9D8", 0.95)
GAUZE2 = F("#DCD0B8", 0.95)
GREEN = F("#2F9E5B", 0.55)
GREEN2 = F("#237A46", 0.6)
PLASTER = F("#E2A77C", 0.85)
LIGHT = ["shove", 1.0, 4.0]


def coil(r, z0, z1, turns, thick, m, n=14, k=6):
    """A spring, upright."""
    v, f = [], []
    steps = int(turns * n)
    for i in range(steps + 1):
        t = i / steps
        a = t * turns * 2 * math.pi
        z = z0 + (z1 - z0) * t
        c = (math.cos(a), math.sin(a))
        for j in range(k):
            b = j / k * 2 * math.pi
            rr = r + math.cos(b) * thick
            v.append((c[0] * rr, c[1] * rr, z + math.sin(b) * thick))
    for i in range(steps):
        for j in range(k):
            p, q = i * k + j, i * k + (j + 1) % k
            f.append((p, p + k, q + k, q))
    f.append(tuple(range(k)))
    f.append(tuple(steps * k + j for j in range(k))[::-1])
    return raw(v, f, m, "Coil", smooth=True, angle=60, out=False)


def tuft(at, r, seed, n=9):
    """A handful of stuffing."""
    rng = random.Random(seed)
    o = [ball(r * 0.72, (at[0], at[1], at[2]), COTTON, seg=10, rings=7)]
    for i in range(n):
        a, h = i / n * 2 * math.pi + rng.uniform(-0.3, 0.3), rng.uniform(-0.2, 0.75)
        k = rng.uniform(0.34, 0.5)
        o.append(ball(r * k, (at[0] + math.cos(a) * r * 0.62, at[1] + math.sin(a) * r * 0.62, at[2] + h * r * 0.6), COTTON, seg=8, rings=6))
    return o


def pt_spring():
    """On what's left: stuffing, and a spring with nothing on it. Up is out."""
    a = Arch("pt_spring")
    a.part("Spring", tuft((0, 0, 0.0), 0.085, 3) + [coil(0.040, 0.03, 0.21, 4.5, 0.0075, STEEL)], made="metal", spec=LIGHT)
    a.save()


def pt_stuff():
    """On what's come off."""
    a = Arch("pt_stuff")
    a.part("Stuffing", tuft((0, 0, 0.0), 0.080, 8, 8), made="wood", spec=LIGHT)
    a.save()


def pt_band():
    """Round the joint afterwards: a good deal of gauze, a safety pin, and the end of it hanging down. Radius 0.1."""
    a = Arch("pt_band")
    rng = random.Random(5)
    o = []
    for i in range(6):
        z = -0.055 + i * 0.022
        tx, ty = rng.uniform(-9, 9), rng.uniform(-9, 9)
        o.append(torus(0.094 + rng.uniform(-0.003, 0.006), 0.0125, (0, 0, z), GAUZE if i % 2 else GAUZE2, rot=(rad(tx), rad(ty), 0)))
    o.append(cyl(0.094, 0.125, (0, 0, 0), GAUZE, verts=20))
    # the knot, and its two ends
    o += [ball(0.019, (0.02, 0.108, 0.012), GAUZE, seg=8, rings=6), box((0.060, 0.008, 0.026), (0.055, 0.108, 0.030), GAUZE, bevel=0.003, rot=(0, rad(-28), rad(-14))),
          box((0.060, 0.008, 0.026), (-0.015, 0.110, 0.034), GAUZE2, bevel=0.003, rot=(0, rad(28), rad(14))), box((0.024, 0.006, 0.110), (0.040, 0.106, -0.050), GAUZE, bevel=0.002, rot=(0, rad(14), 0))]
    # a pin, and a plaster for luck
    o += [torus(0.016, 0.003, (-0.050, 0.092, -0.010), STEEL, rot=(R90, 0, rad(28))), box((0.075, 0.006, 0.026), (0.0, -0.106, 0.004), PLASTER, bevel=0.003, rot=(0, rad(24), 0)),
          box((0.026, 0.0085, 0.022), (0.0, -0.106, 0.004), COTTON, bevel=0.002, rot=(0, rad(24), 0))]
    a.part("Bandage", o, made="wood", spec=LIGHT)
    a.save()


def pt_roll():
    """What one does it with."""
    a = Arch("pt_roll")
    o = [cyl(0.045, 0.075, (0, 0, 0), GAUZE, rot=(0, R90, 0), verts=20), cyl(0.015, 0.079, (0, 0, 0), GAUZE2, rot=(0, R90, 0), verts=12),
         box((0.072, 0.004, 0.16), (0, 0.045, -0.075), GAUZE, bevel=0.001, rot=(rad(7), 0, 0))]
    a.part("Roll", o, made="wood", spec=LIGHT)
    a.save()


def cross(x, y, z, s, m, d=0.006, face="y"):
    w = s * 0.34
    if face == "y":
        return [box((s, d, w), (x, y, z), m, bevel=0.0), box((w, d * 1.02, s), (x, y, z), m, bevel=0.0)]
    return [box((s, w, d), (x, y, z), m, bevel=0.0), box((w, s, d * 1.02), (x, y, z), m, bevel=0.0)]


def pt_kit():
    """FIRST AID-ISH: everything but what a doctor would bring."""
    a = Arch("pt_kit")
    o = [box((0.56, 0.34, 0.30), (0, 0, 0.15), GREEN, bevel=0.03), box((0.575, 0.355, 0.03), (0, 0, 0.215), GREEN2, bevel=0.008)]
    # the lid's half open: what's in there doesn't fit
    o += [box((0.56, 0.34, 0.06), (0, -0.045, 0.375), GREEN, bevel=0.025, rot=(rad(-17), 0, 0))]
    for sx in (-1, 1):
        o += [box((0.035, 0.02, 0.05), (sx * 0.17, 0.182, 0.215), CHROME, bevel=0.005)]
    o += [torus(0.055, 0.010, (0, 0.185, 0.215), INK, rot=(R90, 0, 0))]
    o += cross(-0.185, 0.1735, 0.105, 0.11, WHITE)
    o += [letters("FIRST AID", (0.055, 0.171, 0.125), 0.072, WHITE, face=(0, 1), extrude=0.003, res=1), letters("-ish", (0.10, 0.171, 0.055), 0.062, SUN, face=(0, 1), extrude=0.003, res=1)]
    # a hammer, a roll of tape, a tube of glue, somebody's glove
    o += [box((0.035, 0.34, 0.035), (-0.12, 0.10, 0.335), OLDWOOD, bevel=0.01, rot=(rad(12), 0, rad(8))), box((0.13, 0.055, 0.055), (-0.145, 0.255, 0.372), STEEL, bevel=0.01, rot=(0, 0, rad(8)))]
    o += [torus(0.055, 0.022, (0.06, 0.125, 0.345), F("#B9BEC6", 0.4, 0.2), rot=(rad(28), 0, 0))]
    o += [cyl(0.024, 0.15, (0.19, 0.12, 0.35), SUN, rot=(rad(-70), 0, rad(-20)), verts=12), cyl(0.011, 0.04, (0.222, 0.205, 0.383), RED, rot=(rad(-70), 0, rad(-20)), verts=10)]
    a.part("Kit", o, made="wood", spec=LIGHT)
    a.save()


ALL = {f.__name__: f for f in (pt_spring, pt_stuff, pt_band, pt_roll, pt_kit)}

if __name__ == "__main__":
    main(ALL)
