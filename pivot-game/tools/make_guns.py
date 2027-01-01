"""THE ARMY'S LEFTOVERS: guns that throw whoever fires them further than whatever's fired, what comes out of them, the
stall that sells them off, and a cannon for people (see arch_kit.py). What they do: godot/scripts/guns.gd.

A gun's grip is at the origin, its muzzle looks along +y, its top is +z.

    cd pivot-game/tools; ONLY=gn_kickback blender -b --python make_guns.py
"""
import math
import os
import random
import sys

from mathutils import Matrix, Vector  # noqa: E402

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from arch_kit import *  # noqa: E402,F401,F403
from make_country import CHROME, DARK, INK, STEEL, WHITE  # noqa: E402,F401
from make_market import BRONZE, CARD, CREAM, GOLD, OLDWOOD, PINK, WOOD, ball, cone, moved  # noqa: E402,F401
from make_shore import BLUE, RED, SUN, TEAL  # noqa: E402,F401

OLIVE = F("#6B7A3C", 0.7)
OLIVE2 = F("#4C5A2E", 0.75)
KHAKI = F("#B9A677", 0.85)
TICK = F("#F4F1E8", 0.9)
TICKBLUE = F("#6C93C9", 0.9)
RUB = F("#1C1E22", 0.9)
BRASS = F("#E0A83A", 0.25, 0.75)
GLASSG = F("#3E9C5C", 0.2, 0.1)
GREENJUICE = F("#8FD84A", 0.35)
TOAST = F("#C98A45", 0.95)
CRUMB = F("#F0CF94", 0.95)
ROPE = F("#CDB48A", 0.9)
CANVAS = T("fabric", 1.2, "#7C8450", grime=0.5)
CANVAS2 = T("fabric", 1.2, "#A39A63", grime=0.5)
LIGHT = ["shove", 1.0, 4.0]


def yc(r, y0, y1, m, r2=None, x=0.0, z=0.0, verts=18):
    """A round bar along y."""
    return cyl(r, y1 - y0, (x, (y0 + y1) / 2, z), m, rot=(-R90, 0, 0), verts=verts, r2=r2)


def grip(m=OLDWOOD, y=0.0, z=-0.02):
    """What the right hand has hold of, and the trigger in front of it."""
    return [box((0.042, 0.062, 0.17), (0, y - 0.015, z - 0.07), m, bevel=0.014, rot=(rad(-14), 0, 0)),
            torus(0.034, 0.0055, (0, y + 0.062, z - 0.035), INK, rot=(0, R90, 0)), box((0.009, 0.012, 0.035), (0, y + 0.058, z - 0.03), STEEL, bevel=0.0)]


def pillow(at, sx, sy, sz, m=TICK, stripe=TICKBLUE, n=10):
    """Fat in the middle, pointed at its four corners; striped like a mattress."""
    v, f = [], []
    for side in (1, -1):
        for i in range(n + 1):
            for j in range(n + 1):
                u, w = i / n * 2 - 1, j / n * 2 - 1
                fat = ((1 - u ** 4) * (1 - w ** 4)) ** 0.6
                pinch = 1.0 - 0.10 * (1 - abs(u) ** 2) * abs(w) ** 6 - 0.10 * (1 - abs(w) ** 2) * abs(u) ** 6
                v.append((at[0] + u * sx * pinch, at[1] + w * sy * pinch, at[2] + side * (sz * fat + 0.002)))
    k = (n + 1) ** 2
    a, b = [], []
    for side in (0, 1):
        for i in range(n):
            for j in range(n):
                q = [side * k + i * (n + 1) + j, side * k + (i + 1) * (n + 1) + j, side * k + (i + 1) * (n + 1) + j + 1, side * k + i * (n + 1) + j + 1]
                (b if i % 3 == 1 else a).append(tuple(q if side == 0 else q[::-1]))
    rim = [(0, j) for j in range(n)] + [(i, n) for i in range(n)] + [(n, n - j) for j in range(n)] + [(n - i, 0) for i in range(n)]
    for c in range(len(rim)):
        p, q = rim[c], rim[(c + 1) % len(rim)]
        i0, i1 = p[0] * (n + 1) + p[1], q[0] * (n + 1) + q[1]
        a.append((i0, i1, k + i1, k + i0))
    return [raw(v, a, m, "Pillow", smooth=True, angle=60, out=False), raw(v, b, stripe, "Stripes", smooth=True, angle=60, out=False)]


def gun(a, objs):
    a.part("Gun", objs, made="wood", spec=LIGHT)
    a.save()


# ------------------------------------------------------------------ the guns

def gn_kickback():
    """Two fat barrels with a pillow in each, a pillow on the shoulder, and an arrow that lies."""
    a = Arch("gn_kickback")
    o = grip()
    for s in (-1, 1):
        o += [yc(0.062, 0.10, 0.62, STEEL, x=s * 0.064, z=0.055), yc(0.072, 0.58, 0.64, INK, x=s * 0.064, z=0.055), yc(0.066, 0.40, 0.43, SUN, x=s * 0.064, z=0.055)]
        o.append(ball(0.06, (s * 0.064, 0.645, 0.055), TICK, sy=0.7, seg=10, rings=7))
        o.append(ball(0.03, (s * 0.064 + 0.02, 0.69, 0.07), TICKBLUE, sy=0.6, seg=8, rings=5))
    o += [box((0.20, 0.17, 0.10), (0, 0.06, 0.045), OLIVE, bevel=0.02), box((0.15, 0.22, 0.075), (0, 0.33, -0.035), WOOD, bevel=0.025)]
    o += [box((0.055, 0.10, 0.07), (0, -0.07, 0.02), WOOD, bevel=0.015), box((0.06, 0.25, 0.13), (0, -0.22, -0.015), WOOD, bevel=0.03)]
    o += moved(pillow((0, 0, 0), 0.13, 0.13, 0.06, n=8), Matrix.Translation((0, -0.38, -0.01)) @ Matrix.Rotation(R90, 4, "X"))
    o += [torus(0.075, 0.008, (0, -0.30, -0.015), ROPE, rot=(R90, 0, 0))]
    o += [box((0.005, 0.20, 0.06), (0.103, 0.06, 0.045), CREAM, bevel=0.0), letters("YOU  >", (0.107, 0.06, 0.047), 0.05, RED, face=(1, 0), extrude=0.001, res=1)]
    o += [box((0.005, 0.20, 0.06), (-0.103, 0.06, 0.045), CREAM, bevel=0.0), letters("<  YOU", (-0.107, 0.06, 0.047), 0.05, RED, face=(-1, 0), extrude=0.001, res=1)]
    gun(a, o)


def gn_sofa():
    """A drainpipe for couches: on the shoulder, upholstered, with a reading lamp for a sight."""
    a = Arch("gn_sofa")
    o = grip(z=-0.10)
    tube_ = F("#3E6E72", 0.7)
    o += [spin([(0.20, -0.55), (0.235, -0.55), (0.235, 0.72), (0.27, 0.80), (0.27, 0.86), (0.22, 0.86), (0.20, 0.72), (0.20, -0.55)], OLIVE, axis="y", at=(0, 0, 0.16), steps=26, smooth=40)]
    o += [yc(0.20, -0.50, -0.46, INK, z=0.16, verts=26)]
    for y in (-0.42, 0.05, 0.52):
        o.append(torus(0.24, 0.016, (0, y, 0.16), SUN, rot=(R90, 0, 0)))
    # the arm rest it lies on the shoulder with, and another for the other hand
    o += [box((0.28, 0.36, 0.11), (0, -0.25, -0.085), tube_, bevel=0.045), box((0.20, 0.20, 0.10), (0, 0.42, -0.09), tube_, bevel=0.04)]
    for y in (-0.36, -0.14):
        o.append(ball(0.014, (0.142, y, -0.085), GOLD, seg=8, rings=5))
        o.append(ball(0.014, (-0.142, y, -0.085), GOLD, seg=8, rings=5))
    # the lamp
    o += [cyl(0.008, 0.16, (-0.16, 0.25, 0.40), BRASS, verts=8), cone(0.075, 0.045, 0.09, (-0.16, 0.25, 0.49), CREAM), torus(0.075, 0.006, (-0.16, 0.25, 0.445), PINK)]
    o += [box((0.006, 0.36, 0.10), (0.237, 0.28, 0.16), CREAM, bevel=0.0), letters("SEATS 3", (0.242, 0.28, 0.162), 0.085, INK, face=(1, 0), extrude=0.001, res=1)]
    o += [box((0.006, 0.36, 0.10), (-0.237, 0.28, 0.16), CREAM, bevel=0.0), letters("SEATS 3", (-0.242, 0.28, 0.162), 0.085, INK, face=(-1, 0), extrude=0.001, res=1)]
    gun(a, o)


def gn_sender():
    """A letter box with a handle. Its flag's up: there's post."""
    a = Arch("gn_sender")
    blue = F("#2F5FA8", 0.5)
    o = grip()
    o += [box((0.20, 0.42, 0.15), (0, 0.22, 0.07), blue, bevel=0.01)]
    half = [(0.10 * math.cos(math.pi * i / 14), 0.145 + 0.10 * math.sin(math.pi * i / 14)) for i in range(15)]
    o += [prism([(x, z) for x, z in half], "y", 0.01, 0.43, blue)]
    o += [box((0.15, 0.012, 0.045), (0, 0.433, 0.11), INK, bevel=0.0), box((0.17, 0.03, 0.012), (0, 0.44, 0.145), CHROME, bevel=0.004), box((0.13, 0.05, 0.010), (0.0, 0.445, 0.105), CARD, bevel=0.0, rot=(rad(8), 0, 0))]
    o += [box((0.008, 0.02, 0.17), (0.106, 0.10, 0.19), CHROME, bevel=0.0), box((0.008, 0.10, 0.06), (0.106, 0.145, 0.25), RED, bevel=0.0)]
    for s in (-1, 1):
        o += [letters("SNAIL MAIL", (s * 0.1005, 0.24, 0.10), 0.062, WHITE, face=(s, 0), extrude=0.001, res=1), letters("(it comes back)", (s * 0.1005, 0.24, 0.045), 0.036, SUN, face=(s, 0), extrude=0.001, res=1)]
    o += [box((0.05, 0.20, 0.07), (0, -0.14, 0.03), OLDWOOD, bevel=0.02), box((0.055, 0.03, 0.13), (0, -0.25, 0.01), RUB, bevel=0.01)]
    gun(a, o)


def gn_hiccup():
    """A bottle of something green, shaken, with a bulb horn on the end."""
    a = Arch("gn_hiccup")
    o = grip(RUB)
    prof = [(0.0, -0.20), (0.075, -0.20), (0.088, -0.17), (0.088, 0.10), (0.07, 0.17), (0.034, 0.23), (0.032, 0.34), (0.0, 0.34)]
    o += [spin(prof, GLASSG, axis="y", at=(0, 0, 0.07), steps=20, smooth=45), yc(0.0895, -0.10, 0.06, CREAM, z=0.07, verts=20)]
    for s in (-1, 1):
        o += [letters("HIC!", (s * 0.0925, -0.02, 0.072), 0.085, RED, face=(s, 0), extrude=0.001, res=1)]
    # a coil of pipe that has no reason to be there, and the bell
    o.append(tube([(0.075 * math.cos(t * 0.5), 0.30 + 0.0075 * t, 0.07 + 0.075 * math.sin(t * 0.5)) for t in range(0, 26)], 0.011, BRASS, n=7))
    o += [spin([(0.03, 0.33), (0.034, 0.40), (0.05, 0.50), (0.105, 0.58), (0.112, 0.585), (0.098, 0.575), (0.045, 0.50), (0.0, 0.48)], BRASS, axis="y", at=(0, 0, 0.07), steps=22, smooth=60)]
    for i, (x, y, z, r) in enumerate([(0.03, 0.60, 0.10, 0.028), (-0.035, 0.62, 0.08, 0.02), (0.01, 0.65, 0.045, 0.016), (-0.01, 0.59, 0.13, 0.014)]):
        o.append(ball(r, (x, y, z), GREENJUICE, seg=10, rings=7))
    o += [ball(0.055, (0, -0.26, 0.07), RED, sy=1.25, seg=14, rings=9), yc(0.022, -0.24, -0.18, BRASS, z=0.07, verts=10)]
    gun(a, o)


def head(y, m=RED):
    return [spin([(0.022, 0.0), (0.03, 0.02), (0.045, 0.045), (0.078, 0.075), (0.082, 0.12), (0.074, 0.12), (0.066, 0.085), (0.0, 0.06)], m, axis="y", at=(0, y, 0.06), steps=20, smooth=50)]


def gn_plunger():
    """A crossbow with a plunger in it, and sixty metres of washing line."""
    a = Arch("gn_plunger")
    o = grip()
    o += [box((0.055, 0.62, 0.05), (0, 0.14, 0.015), WOOD, bevel=0.014), box((0.055, 0.20, 0.12), (0, -0.24, -0.02), WOOD, bevel=0.03)]
    o += [tube([(-0.34, 0.25, 0.03), (-0.24, 0.36, 0.03), (-0.10, 0.42, 0.03), (0.10, 0.42, 0.03), (0.24, 0.36, 0.03), (0.34, 0.25, 0.03)], 0.016, STEEL, n=8)]
    o += [tube([(-0.34, 0.25, 0.035), (0, 0.06, 0.06), (0.34, 0.25, 0.035)], 0.004, CREAM, n=5)]
    o += [cyl(0.085, 0.09, (0, 0.06, -0.085), ROPE, rot=(0, R90, 0), verts=18), cyl(0.10, 0.012, (0.052, 0.06, -0.085), OLIVE, rot=(0, R90, 0), verts=18), cyl(0.10, 0.012, (-0.052, 0.06, -0.085), OLIVE, rot=(0, R90, 0), verts=18),
          beam((0.06, 0.06, -0.085), (0.10, 0.06, -0.085), 0.014, CHROME), beam((0.10, 0.06, -0.085), (0.10, 0.13, -0.085), 0.014, CHROME), ball(0.02, (0.115, 0.13, -0.085), RED, seg=8, rings=6)]
    o += [torus(0.02, 0.005, (0, 0.44, 0.065), BRASS, rot=(R90, 0, 0))]
    gun(a, o)


def gn_plunger_dart():
    """What it shoots: the stick at the origin's back, its rubber towards +y."""
    a = Arch("gn_plunger_dart")
    gun(a, [yc(0.014, -0.34, 0.02, WOOD, z=0.06, verts=10)] + head(0.0))


def gn_balloon():
    """A bottle of helium with a balloon pulled over its nose."""
    a = Arch("gn_balloon")
    o = grip(RUB)
    o += [spin([(0.0, -0.30), (0.06, -0.30), (0.088, -0.27), (0.088, 0.12), (0.06, 0.18), (0.03, 0.20), (0.03, 0.24), (0.0, 0.24)], F("#E4574F", 0.35, 0.2), axis="y", at=(0, 0, 0.08), steps=22, smooth=45)]
    o += [yc(0.090, -0.02, 0.02, CREAM, z=0.08, verts=22), yc(0.090, -0.20, -0.18, CREAM, z=0.08, verts=22)]
    o += [cyl(0.034, 0.02, (0, 0.10, 0.20), CHROME, verts=16), cyl(0.008, 0.05, (0, 0.10, 0.18), CHROME, verts=8), cyl(0.028, 0.004, (0, 0.10, 0.211), CREAM, verts=16), box((0.004, 0.02, 0.004), (0.004, 0.108, 0.214), RED, bevel=0.0)]
    pink = F("#FF7FB0", 0.3)
    o += [spin([(0.030, 0.22), (0.040, 0.23), (0.033, 0.245), (0.036, 0.28), (0.075, 0.36), (0.115, 0.47), (0.118, 0.56), (0.085, 0.64), (0.0, 0.675)], pink, axis="y", at=(0, 0, 0.08), steps=24, smooth=80)]
    for s in (-1, 1):
        o += [letters("He", (s * 0.0895, -0.09, 0.083), 0.10, WHITE, face=(s, 0), extrude=0.001, res=1), ball(0.013, (s * 0.05, 0.615, 0.13), INK, seg=8, rings=6), ball(0.006, (s * 0.052, 0.626, 0.137), WHITE, seg=6, rings=4)]
    o.append(tube([(-0.035, 0.648, 0.075), (-0.018, 0.664, 0.058), (0.0, 0.670, 0.052), (0.018, 0.664, 0.058), (0.035, 0.648, 0.075)], 0.005, INK, n=5))
    gun(a, o)


def gn_toaster():
    """A toaster, on a rifle's stock. Four slices, straight up."""
    a = Arch("gn_toaster")
    o = grip()
    o += [box((0.06, 0.30, 0.10), (0, -0.20, -0.005), OLDWOOD, bevel=0.028), box((0.07, 0.34, 0.05), (0, 0.15, 0.0), OLDWOOD, bevel=0.018)]
    o += [box((0.20, 0.34, 0.20), (0, 0.18, 0.13), CHROME, bevel=0.045), box((0.205, 0.345, 0.03), (0, 0.18, 0.035), INK, bevel=0.01)]
    for s in (-1, 1):
        o.append(box((0.035, 0.26, 0.012), (s * 0.045, 0.18, 0.226), INK, bevel=0.0))
        o += slice_((s * 0.045, 0.11, 0.245), 0.0) + slice_((s * 0.045, 0.25, 0.236), 0.0)
        o += [letters("TOASTY", (s * 0.1008, 0.18, 0.145), 0.062, RED, face=(s, 0), extrude=0.001, res=1)]
    o += [box((0.05, 0.03, 0.02), (0, 0.365, 0.15), RED, bevel=0.006), cyl(0.022, 0.018, (0.05, 0.355, 0.085), CREAM, rot=(R90, 0, 0), verts=12)]
    o += [tube([(0, 0.01, 0.05), (0, -0.10, 0.09), (0.03, -0.26, 0.07), (0.05, -0.36, -0.05), (0.03, -0.40, -0.22)], 0.007, INK, n=6), box((0.03, 0.035, 0.05), (0.03, -0.40, -0.245), INK, bevel=0.006)]
    gun(a, o)


def slice_(at, turn=0.0, k=1.0):
    """A slice of toast, standing along y."""
    pts = [(-0.052, -0.055), (0.052, -0.055), (0.052, 0.02), (0.064, 0.035), (0.060, 0.060), (0.035, 0.070), (-0.035, 0.070), (-0.060, 0.060), (-0.064, 0.035), (-0.052, 0.02)]
    a = prism([(y * k, z * k) for y, z in pts], "x", -0.012 * k, 0.012 * k, TOAST)
    b = prism([(y * k * 0.84, z * k * 0.84) for y, z in pts], "x", -0.0135 * k, 0.0135 * k, CRUMB)
    return moved([a, b], Matrix.Translation(at) @ Matrix.Rotation(turn, 4, "Z"))


def gn_toast():
    a = Arch("gn_toast")
    gun(a, slice_((0, 0, 0), 0.0, 2.6))


def gn_dip():
    """A lucky dip with a barrel: whatever's in there comes out."""
    a = Arch("gn_dip")
    o = grip()
    paper, band = F("#D8433B", 0.5), F("#FFD23F", 0.4, 0.2)
    o += [box((0.25, 0.25, 0.23), (0, 0.11, 0.115), paper, bevel=0.012), box((0.255, 0.05, 0.235), (0, 0.11, 0.115), band, bevel=0.0), box((0.05, 0.255, 0.235), (0, 0.11, 0.115), band, bevel=0.0)]
    for s in (-1, 1):
        o.append(moved([torus(0.045, 0.014, (0, 0, 0), band, rot=(0, R90, 0))], Matrix.Translation((s * 0.045, 0.11, 0.265)) @ Matrix.Rotation(s * rad(35), 4, "Z") @ Matrix.Rotation(R90, 4, "Z"))[0])
        o += [cyl(0.055, 0.006, (s * 0.1275, 0.055, 0.17), CREAM, rot=(0, R90, 0), verts=18), letters("?", (s * 0.132, 0.055, 0.172), 0.10, INK, face=(s, 0), extrude=0.001, res=1)]
    o.append(ball(0.022, (0, 0.11, 0.245), band, seg=8, rings=6))
    for i in range(5):
        o.append(yc(0.07 + 0.010 * i, 0.235 + 0.06 * i, 0.295 + 0.06 * i, WHITE if i % 2 else BLUE, r2=0.08 + 0.010 * i, z=0.12, verts=20))
    o += [torus(0.122, 0.014, (0, 0.535, 0.12), band, rot=(R90, 0, 0)), yc(0.112, 0.52, 0.538, INK, z=0.12, verts=20)]
    o += [box((0.05, 0.20, 0.10), (0, -0.15, 0.02), OLDWOOD, bevel=0.025)]
    gun(a, o)


def gn_trombone():
    """The bell in front of you, and the one behind you that nobody mentions."""
    a = Arch("gn_trombone")
    o = []
    z = 0.10
    bell = [(0.018, 0.0), (0.022, 0.18), (0.035, 0.30), (0.065, 0.39), (0.135, 0.455), (0.142, 0.458), (0.13, 0.448), (0.055, 0.38), (0.0, 0.34)]
    o += [spin(bell, BRASS, axis="y", at=(0.07, 0.12, z), steps=26, smooth=60), spin([(r * 0.8, -h * 0.8) for r, h in bell], BRASS, axis="y", at=(0.07, -0.18, z), steps=24, smooth=60)]
    o += [yc(0.018, -0.20, 0.14, BRASS, x=0.07, z=z, verts=12)]
    # the slide
    for zz in (0.0, 0.09):
        o += [yc(0.010, -0.06, 0.62, CHROME, x=-0.05, z=zz - 0.01, verts=10), yc(0.0135, 0.20, 0.72, BRASS, x=-0.05, z=zz - 0.01, verts=10)]
    o += [tube([(-0.05, 0.72, 0.08)] + [(-0.05, 0.72 + 0.045 * math.sin(math.pi * i / 8), 0.035 + 0.045 * math.cos(math.pi * i / 8)) for i in range(9)] + [(-0.05, 0.72, -0.01)], 0.0135, BRASS, n=8)]
    for y in (-0.02, 0.24):
        o.append(beam((-0.05, y, 0.0), (-0.05, y, 0.085), 0.012, CHROME))
    o += [beam((-0.05, 0.02, 0.08), (0.07, 0.02, z), 0.014, CHROME), beam((-0.05, -0.05, 0.08), (0.07, -0.05, z), 0.014, CHROME)]
    o += [spin([(0.010, -0.06), (0.012, -0.10), (0.026, -0.135), (0.018, -0.138), (0.0, -0.12)], CHROME, axis="y", at=(-0.05, 0, 0.08), steps=14, smooth=60)]
    gun(a, o)


# ------------------------------------------------------------------ what comes out

def gn_pillow():
    a = Arch("gn_pillow")
    gun(a, pillow((0, 0, 0), 0.24, 0.34, 0.12))


def gn_parcel():
    a = Arch("gn_parcel")
    o = [box((0.42, 0.34, 0.28), (0, 0, 0), CARD, bevel=0.008), box((0.43, 0.02, 0.29), (0, 0, 0), ROPE, bevel=0.0), box((0.02, 0.35, 0.29), (0, 0, 0), ROPE, bevel=0.0)]
    for s in (-1, 1):
        o += [letters("RETURN", (0.10 * s, s * 0.172, 0.03), 0.075, RED, face=(0, s), extrude=0.001, res=1), letters("TO SENDER", (0.0, s * 0.172, -0.06), 0.062, RED, face=(0, s), extrude=0.001, res=1)]
    o += [box((0.10, 0.08, 0.006), (0.12, 0.08, 0.142), BLUE, bevel=0.0)]
    gun(a, o)


def gn_hic():
    a = Arch("gn_hic")
    gun(a, [ball(0.20, (0, 0, 0), GREENJUICE, seg=18, rings=12), ball(0.05, (-0.07, 0.10, 0.13), WHITE, seg=8, rings=6), ball(0.03, (0.04, 0.16, 0.10), F("#C9F29A", 0.3), seg=8, rings=5)])


# ------------------------------------------------------------------ where one gets them

def gn_stall():
    """ARMY SURPLUS: a lorry's tarpaulin over four poles, two racks and a counter of crates."""
    a = Arch("gn_stall")
    hx, hy = 2.3, 1.15
    a.part("Poles", [cyl(0.045, 2.6, (x, y, 1.3), OLDWOOD, verts=10) for x in (-hx, hx) for y in (-hy, hy)], col=[(x, y, 1.3, 0.1, 0.1, 2.6) for x in (-hx, hx) for y in (-hy, hy)], made="wood", spec=["topple", 3.0, 60])
    # the tarpaulin: it sags, and hangs down all round
    n, m = 18, 10
    v, f, g = [], [], []
    for i in range(n + 1):
        for j in range(m + 1):
            u, w = i / n * 2 - 1, j / m * 2 - 1
            v.append((u * (hx + 0.25), w * (hy + 0.25), 2.62 + 0.24 * (1 - abs(w)) - 0.10 * (1 - u * u) * abs(w) - 0.05 * math.cos(u * 9.0)))
    for i in range(n):
        for j in range(m):
            q = (i * (m + 1) + j, (i + 1) * (m + 1) + j, (i + 1) * (m + 1) + j + 1, i * (m + 1) + j + 1)
            (f if (i * 3 + j * 5 + (i * j) % 4) % 7 < 4 else g).append(q)
    low = [(x, y, z - 0.012) for x, y, z in v]
    sheet = [raw(v, f, CANVAS, "Tarp", smooth=True, out=False), raw(v, g, CANVAS2, "Tarp2", smooth=True, out=False), raw(low, [q[::-1] for q in f + g], CANVAS, "Under", smooth=True, out=False)]
    skirt, sf = [], []
    rim = [(-1 + 2 * i / 24, 1.0) for i in range(25)]
    for s in (-1, 1):
        k0 = len(skirt)
        for i, (u, _) in enumerate(rim):
            x, y = u * (hx + 0.25), s * (hy + 0.25)
            z = 2.52 - 0.05 * math.cos(u * 9.0) + (0.0 if abs(u) > 0.98 else -0.10 * (1 - u * u) + 0.10)
            skirt += [(x, y, z), (x, y + s * 0.02, z - (0.16 if i % 2 else 0.27))]
        for i in range(24):
            sf.append((k0 + i * 2, k0 + i * 2 + 1, k0 + i * 2 + 3, k0 + i * 2 + 2))
    thin = T("fabric", 1.2, "#7C8450", thin=True, grime=0.5)
    sheet.append(raw(skirt, sf, thin, "Skirt", out=False))
    a.part("Roof", sheet, col=[(0, 0, 2.68, 2 * hx + 0.4, 2 * hy + 0.4, 0.2)], made="wood", on=["Poles"], spec=["shove", 3.0, 30])
    # the sign, on top, seen from both sides
    s = [bx(-1.9, 1.9, 0.0, 0.06, 2.95, 3.62, OLIVE2, 0.01), bx(-1.84, 1.84, -0.006, 0.066, 3.01, 3.56, OLIVE, 0.0)]
    for d in (-1, 1):
        y = 0.080 if d > 0 else -0.020
        s += [letters("ARMY SURPLUS", (0, y, 3.36), 0.40, SUN, face=(0, d), extrude=0.012, res=1), letters("EVERYTHING MUST GO OFF", (0, y, 3.11), 0.155, CREAM, face=(0, d), extrude=0.010, res=1)]
    s += [cyl(0.03, 0.5, (x, 0.03, 2.9), STEEL, verts=8) for x in (-1.5, 1.5)]
    a.part("Sign", s, col=[(0, 0.03, 3.28, 3.8, 0.1, 0.68)], made="wood", on=["Poles"], spec=["topple", 3.0, 40])
    # the racks: a board at the back with pegs, guns hang on it (facing +y, where one stands)
    rk = [bx(-2.1, 2.1, -0.98, -0.92, 0.55, 2.2, T("planks", 1.6, "#8C7B55", grime=0.5), 0.0)]
    for x in (-2.0, 2.0):
        rk.append(bx(x - 0.05, x + 0.05, -1.06, -0.98, 0.0, 2.25, OLDWOOD, 0.01))
    k = 0
    for z in (1.78, 1.28):
        for x in (-1.55, -0.52, 0.52, 1.55):
            rk += [beam((x - 0.16, -0.92, z - 0.05), (x - 0.16, -0.78, z - 0.02), 0.028, STEEL), beam((x + 0.16, -0.92, z - 0.05), (x + 0.16, -0.78, z - 0.02), 0.028, STEEL)]
            a.spot("peg", x, -0.82, z, (0, 1))
            k += 1
    a.part("Rack", rk, col=[(0, -0.96, 1.3, 4.2, 0.16, 1.9)], made="wood", spec=["topple", 3.0, 90])
    # the counter: crates, and what else there was
    ct = []
    crate = T("planks", 1.2, "#7E8250", grime=0.45)
    for i, (x, w, h) in enumerate([(-1.45, 1.1, 0.72), (-0.3, 1.0, 0.72), (0.85, 1.15, 0.72)]):
        ct += [bx(x - w / 2, x + w / 2, 0.35, 0.95, 0.03, h, crate, 0.008)]
        for zz in (0.12, h - 0.1):
            ct.append(bx(x - w / 2 - 0.012, x + w / 2 + 0.012, 0.338, 0.962, zz - 0.035, zz + 0.035, OLDWOOD, 0.0))
    ct += [letters("THIS WAY UP", (-1.45, 0.966, 0.42), 0.12, CREAM, res=1, extrude=0.001), letters("NOT A TOY", (-0.3, 0.966, 0.42), 0.12, CREAM, res=1, extrude=0.001), letters("A TOY", (0.85, 0.966, 0.42), 0.14, CREAM, res=1, extrude=0.001)]
    a.part("Crates", ct, col=[(-0.3, 0.65, 0.37, 3.4, 0.62, 0.72)], made="wood", spec=["burst", 4.0, 130, [3, 1, 1]])
    top = [spin([(0.0, 0.14), (0.07, 0.135), (0.13, 0.09), (0.15, 0.02), (0.165, 0.0), (0.14, 0.0), (0.0, 0.0)], OLIVE, axis="z", at=(-1.6, 0.62, 0.72), steps=18, smooth=50),
           spin([(0.0, 0.14), (0.07, 0.135), (0.13, 0.09), (0.15, 0.02), (0.165, 0.0), (0.14, 0.0), (0.0, 0.0)], OLIVE, axis="z", at=(-1.6, 0.62, 0.79), steps=18, smooth=50),
           box((0.30, 0.03, 0.22), (-0.95, 0.62, 0.84), CREAM, bevel=0.0, rot=(rad(-12), 0, 0)), letters("NO REFUNDS", (-0.95, 0.643, 0.875), 0.045, RED, res=1, extrude=0.001), letters("NO SURVIVORS", (-0.95, 0.633, 0.825), 0.036, INK, res=1, extrude=0.001),
           cyl(0.10, 0.12, (0.1, 0.62, 0.78), GOLD, verts=20), ball(0.03, (0.1, 0.62, 0.86), RED, seg=8, rings=6)]
    top += [cyl(0.035, 0.15, (0.55 + 0.11 * i, 0.60 + 0.03 * (i % 2), 0.80), [RED, TEAL, SUN][i % 3], verts=10) for i in range(5)]
    a.part("Wares", top, made="metal", on=["Crates"], ghost=True)
    a.spot("keeper", 1.75, 0.15, 0.0, (0, 1))
    a.spot("stand", 0.0, 2.4, 0.0, (0, -1))
    a.save()


def gn_cannon():
    """The carriage of the human cannon; its barrel (gn_barrel) turns on the trunnions at (0, 0, 1.25)."""
    a = Arch("gn_cannon")
    red, star = F("#C9302C", 0.45), F("#FFD23F", 0.4)
    o = []
    for s in (-1, 1):
        o += [prism([(-1.15, 0.28), (0.75, 0.28), (0.60, 0.95), (0.16, 1.42), (-0.16, 1.42), (-0.45, 0.95), (-1.15, 0.50)], "x", s * 0.56 - 0.05, s * 0.56 + 0.05, red)]
        for y, r in ((0.45, 0.42), (-0.85, 0.34)):
            o += [cyl(r, 0.10, (s * 0.70, y, r), F("#F1E6C8", 0.7), rot=(0, R90, 0), verts=24), torus(r, 0.045, (s * 0.70, y, r), RUB, rot=(0, R90, 0)), cyl(r * 0.28, 0.14, (s * 0.71, y, r), star, rot=(0, R90, 0), verts=14)]
            for k in range(6):
                t = k * math.tau / 6
                o.append(beam((s * 0.757, y, r), (s * 0.757, y + math.cos(t) * r * 0.86, r + math.sin(t) * r * 0.86), 0.05, red))
        o += [cyl(0.11, 0.14, (s * 0.60, 0, 1.25), star, rot=(0, R90, 0), verts=16)]
        o += [letters("HUMAN CANNON", (s * 0.612, -0.22, 0.80), 0.17, star, face=(s, 0), extrude=0.004, res=1), letters("NO NET. NO REFUNDS.", (s * 0.612, -0.22, 0.60), 0.10, CREAM, face=(s, 0), extrude=0.003, res=1)]
    o += [bx(-0.56, 0.56, -1.10, -0.95, 0.30, 0.46, red, 0.01), bx(-0.56, 0.56, 0.55, 0.70, 0.30, 0.46, red, 0.01), cyl(0.05, 1.5, (0, 0.45, 0.42), STEEL, rot=(0, R90, 0), verts=10), cyl(0.05, 1.5, (0, -0.85, 0.34), STEEL, rot=(0, R90, 0), verts=10)]
    a.part("Carriage", o, col=[(0, -0.2, 0.75, 1.5, 2.1, 1.5)], fixed=True, made="metal")
    # steps up to the mouth's height, and a sign that has seen it all
    st = []
    for i in range(3):
        st.append(bx(0.95, 1.65, -0.9 + 0.42 * i, -0.48 + 0.42 * i, 0.0, 0.22 + 0.22 * i, F("#2F7FB8", 0.6) if i % 2 == 0 else CREAM, 0.01))
    a.part("Steps", st, col=[(1.3, -0.69 + 0.42 * i, (0.22 + 0.22 * i) / 2, 0.7, 0.42, 0.22 + 0.22 * i) for i in range(3)], made="wood", spec=["shove", 3.0, 60])
    sg = [cyl(0.035, 2.3, (-1.45, 0.2, 1.15), OLDWOOD, verts=8), bx(-2.15, -0.75, 0.24, 0.30, 1.45, 2.25, CREAM, 0.01), bx(-2.19, -0.71, 0.22, 0.24, 1.41, 2.29, red, 0.01)]
    sg += [letters(t, (-1.45, 0.306, z), h, c, res=1, extrude=0.002) for t, z, h, c in (("DAYS SINCE", 2.10, 0.15, INK), ("LAST LANDING", 1.95, 0.15, INK), ("STILL UP", 1.68, 0.23, F("#C9302C", 0.45)))]
    a.part("Board", sg, col=[(-1.45, 0.26, 1.2, 0.3, 0.1, 2.3)], made="wood", spec=["topple", 3.0, 20])
    a.spot("climb", 1.3, -0.3, 0.0, (-1, 0))
    a.save()


def gn_barrel():
    """Its middle on the trunnions at the origin; the mouth at +y."""
    a = Arch("gn_barrel")
    white, red, star = F("#F6F1E4", 0.45), F("#C9302C", 0.45), F("#FFD23F", 0.4)
    o = []
    rs = [(-1.0, 0.40), (-0.6, 0.44), (-0.1, 0.43), (0.4, 0.41), (0.9, 0.39), (1.4, 0.38)]
    for i in range(len(rs) - 1):
        o.append(spin([(rs[i][1], rs[i][0]), (rs[i + 1][1], rs[i + 1][0])], white if i % 2 else red, axis="y", steps=28, smooth=60))
    o += [spin([(0.0, -1.22), (0.12, -1.20), (0.28, -1.12), (0.40, -1.0)], star, axis="y", steps=28, smooth=60), ball(0.10, (0, -1.30, 0), red, seg=12, rings=8)]
    o += [spin([(0.38, 1.40), (0.47, 1.42), (0.49, 1.50), (0.47, 1.58), (0.38, 1.60), (0.34, 1.58), (0.33, 1.0), (0.0, 0.95)], star, axis="y", steps=28, smooth=50)]
    o += [torus(0.44, 0.03, (0, y, 0), star, rot=(R90, 0, 0)) for y in (-0.6, 0.4)]
    for k in range(5):
        t = k * math.tau / 5 + 0.3
        o.append(ball(0.06, (0.42 * math.cos(t), 0.15, 0.42 * math.sin(t)), star, seg=8, rings=5))
    o.append(tube([(0, -0.95, 0.38), (0.02, -1.0, 0.50), (-0.03, -1.06, 0.58), (0.02, -1.12, 0.66)], 0.014, ROPE, n=6))
    a.part("Barrel", o, fixed=True, made="metal")
    a.save()


ALL = {f.__name__: f for f in (gn_kickback, gn_sofa, gn_sender, gn_hiccup, gn_plunger, gn_plunger_dart, gn_balloon, gn_toaster, gn_toast, gn_dip, gn_trombone, gn_pillow, gn_parcel, gn_hic, gn_stall, gn_cannon, gn_barrel)}

if __name__ == "__main__":
    main(ALL)
