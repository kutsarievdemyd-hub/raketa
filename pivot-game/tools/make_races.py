"""What stands at the start of every race (godot/scripts/races.gd): a board, a flag, and the fan in the feet of the man
of cloth who dances above it. On a road, on a float out at sea, beside a runway. The front (towards whoever comes to
read it) is +Y; the fan's opening is the spot "fan", the bare place on the board "name".
See arch_kit.py.

    cd pivot-game/tools; ONLY=ra_road blender -b --python make_races.py
"""
import math
import os
import random
import sys

from mathutils import Matrix, Vector  # noqa: E402,F401

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from arch_kit import *  # noqa: E402,F401,F403
from make_country import CHROME, DARK, INK, STEEL, WHITE, YEL  # noqa: E402,F401
from make_market import CREAM, GOLD, ball, moved  # noqa: E402,F401
from make_shore import BLUE, RED, SUN, TEAL  # noqa: E402,F401

BLACK = F("#15171B", 0.35)
FAN = F("#FFC93C", 0.4)
RUBBER = F("#1E2024", 0.8)
FRAME = F("#F3F1E6", 0.6)
BOARD = F("#1F2A44", 0.6)
HEAD = F("#2BB3A3", 0.55)
SACK = T("fabric", 0.6, "#C9B184", grime=0.4)
PLANK = T("planks", 1.5, "#DCC7A2", grime=0.45)
DRUM = F("#2F7FC1", 0.45)
CLOTH_W = F("#F7F6F1", 0.8, thin=True)
CLOTH_B = F("#17181C", 0.8, thin=True)


def fan(x, y, z):
    """The blower he stands on: a drum on its feet with a collar on top and a grille on its side."""
    o = [cyl(0.40, 0.52, (x, y, z + 0.40), FAN, verts=22, bevel=0.02), cyl(0.33, 0.12, (x, y, z + 0.70), BLACK, verts=22), torus(0.335, 0.03, (x, y, z + 0.76), FAN)]
    for k in range(4):
        t = math.pi / 4 + k * math.pi / 2
        o.append(beam((x + 0.34 * math.cos(t), y + 0.34 * math.sin(t), z + 0.2), (x + 0.46 * math.cos(t), y + 0.46 * math.sin(t), z), 0.05, BLACK))
    # the grille, with the blades behind it
    o += [cyl(0.21, 0.07, (x, y + 0.39, z + 0.40), BLACK, verts=18, rot=(math.pi / 2, 0, 0)), torus(0.215, 0.018, (x, y + 0.43, z + 0.40), CHROME, rot=(math.pi / 2, 0, 0))]
    for r in (0.07, 0.14):
        o.append(torus(r, 0.008, (x, y + 0.432, z + 0.40), CHROME, rot=(math.pi / 2, 0, 0)))
    for k in range(3):
        t = k * math.pi / 3
        o.append(beam((x - 0.2 * math.cos(t), y + 0.435, z + 0.4 - 0.2 * math.sin(t)), (x + 0.2 * math.cos(t), y + 0.435, z + 0.4 + 0.2 * math.sin(t)), 0.012, CHROME))
    o.append(words("DO NOT HUG", (x, y - 0.415, z + 0.42), 0.085, INK, face=(0, -1)))
    return o


def flag(x, y, z, side):
    """Chequered, and stiff with starch."""
    o = [cyl(0.022, 2.5, (x, y, z + 1.25), FRAME, verts=8), ball(0.045, (x, y, z + 2.53), GOLD, seg=10, rings=6)]
    nx, nz, s = 6, 4, 0.15

    def at(i, k):
        u = i * s
        return (x + side * (0.02 + u), y + 0.07 * math.sin(u * 5.0) * min(1.0, u * 3), z + 2.45 - k * s - 0.10 * u)
    for i in range(nx):
        for k in range(nz):
            q = [at(i, k), at(i + 1, k), at(i + 1, k + 1), at(i, k + 1)]
            o.append(raw(q, [(0, 1, 2, 3)], CLOTH_W if (i + k) % 2 else CLOTH_B, "Cloth", out=False))
    return o


def stand(name, z0, says, hint):
    """The board, the flag, the fan and what holds it all down."""
    a = Arch(name)
    W, H0, H1 = 1.05, 0.75, 2.05
    b = []
    for s in (-1, 1):
        b += [bx(s * W - 0.04, s * W + 0.04, -0.04, 0.04, z0, z0 + H1 + 0.06, FRAME, bevel=0.008), beam((s * W, -0.02, z0 + 1.4), (s * W, -0.75, z0), 0.05, FRAME)]
    b += [bx(-W + 0.04, W - 0.04, -0.02, 0.02, z0 + H0, z0 + H1, BOARD), bx(-W - 0.08, W + 0.08, -0.045, 0.045, z0 + H1, z0 + H1 + 0.36, HEAD, bevel=0.012),
          words("BEAT DASH", (0, 0.05, z0 + H1 + 0.18), 0.27, CREAM, face=(0, 1)), words("BEAT DASH", (0, -0.05, z0 + H1 + 0.18), 0.27, CREAM, face=(0, -1)),
          bx(-W + 0.04, W - 0.04, 0.02, 0.03, z0 + H0, z0 + H0 + 0.30, SUN), words(says, (0, 0.034, z0 + H0 + 0.15), 0.165, INK, face=(0, 1)),
          words(hint, (0, -0.024, z0 + (H0 + H1) / 2), 0.13, CREAM, face=(0, -1)), words("dash & dent removals", (0, -0.024, z0 + (H0 + H1) / 2 - 0.22), 0.10, SUN, face=(0, -1))]
    a.part("Board", b, col=[(0, 0, z0 + (H0 + H1 + 0.36) / 2 + 0.2, 2 * W + 0.1, 0.10, H1 + 0.36 - H0 + 0.4), (-W, -0.35, z0 + 0.4, 0.08, 0.75, 0.8), (W, -0.35, z0 + 0.4, 0.08, 0.75, 0.8)], made="wood", spec=["burst", 3.5, 45])
    X, Y = 2.15, -0.35
    a.part("Fan", fan(X, Y, z0), col=[(X, Y, z0 + 0.4, 0.8, 0.8, 0.8)], made="metal", spec=["shove", 3.0, 40])
    for k, (sx, sy, r) in enumerate(((X - 0.62, Y - 0.15, 0.3), (X + 0.62, Y + 0.1, -0.4), (-W + 0.05, -0.80, 0.1), (W - 0.05, -0.80, -0.2))):
        a.part("Sack%d" % k, [bx(-0.24, 0.24, -0.15, 0.15, 0, 0.17, SACK, bevel=0.07, segments=2)] and moved([bx(-0.24, 0.24, -0.15, 0.15, 0, 0.17, SACK, bevel=0.07, segments=2)], Matrix.Translation((sx, sy, z0)) @ Matrix.Rotation(r, 4, "Z")),
               col=[(sx, sy, z0 + 0.085, 0.48, 0.32, 0.17)], made="wood", spec=["shove", 2.0, 18])
    a.part("Flag", flag(-W - 0.35, 0.05, z0, -1), col=[(-W - 0.35, 0.05, z0 + 1.25, 0.1, 0.1, 2.5)], made="wood", spec=["topple", 2.0, 6])
    a.spot("name", 0, 0.04, z0 + 1.62, (0, 1))
    a.spot("best", 0, 0.04, z0 + 1.23, (0, 1))
    a.spot("fan", X, Y, z0 + 0.74, (0, 1))
    return a


def ra_road():
    a = stand("ra_road", 0.0, "HONK TO START", "WRONG SIDE. SO IS DASH.")
    a.spot("who:ped_mechanic|ped_punk|ped_student|ped_kid|ped_teacher:wave|cheer|clasp", -2.2, 0.4, 0, (0.3, 1))
    a.save()


def ra_sky():
    a = stand("ra_sky", 0.0, "FLY THROUGH THE RING", "THE RING IS UP. LOOK UP.")
    a.spot("who:ped_pilot|ped_steward|ped_tourist:wave|film|cheer", -2.2, 0.4, 0, (0.3, 1))
    a.save()


def ra_sea():
    """The same on a float: the waterline's at 0."""
    D = 0.42
    a = stand("ra_sea", D, "HONK TO START", "THE SEA BED IS THAT WAY")
    o = []
    for i in range(12):
        x = -2.4 + i * 0.5
        o.append(bx(x + 0.01, x + 0.48, -1.55, 1.15, D - 0.07, D, PLANK))
    for y in (-1.3, 0.9):
        o.append(bx(-2.4, 3.6, y - 0.07, y + 0.07, D - 0.24, D - 0.07, PLANK))
        for x in (-1.6, 0.6, 2.8):
            o += [cyl(0.36, 1.5, (x, y, -0.18), DRUM, verts=16, rot=(0, math.pi / 2, 0)), cyl(0.372, 0.06, (x - 0.35, y, -0.18), DARK, verts=16, rot=(0, math.pi / 2, 0)), cyl(0.372, 0.06, (x + 0.35, y, -0.18), DARK, verts=16, rot=(0, math.pi / 2, 0))]
    a.part("Float", o, col=[(0.6, -0.2, D - 0.35, 6.0, 2.7, 0.7)], fixed=True)
    a.spot("who:ped_fisher|ped_beach|ped_tourist:wave|cheer|film", -2.0, 0.75, D, (0.2, 1))
    a.save()


ALL = {f.__name__: f for f in (ra_road, ra_sky, ra_sea)}

if __name__ == "__main__":
    main(ALL)
