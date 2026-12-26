"""What digs and what lifts: DOUG the excavator, and CHUCK the forklift.

Run (Blender 4.x):
    ONLY=excavator blender -b --python pivot-game/tools/make_machines.py
Then: ONLY=excavator godot --headless --script ../tools/car_bake.gd (from pivot-game/godot).

They go through the cars' pipeline (they fold, burn and fall apart like them), but they're jointed:
notes["movers"] says what moves by itself, and everything in the pose it's modelled in is how it's
parked. scripts/digger.gd moves the arm; the places of its pins are in notes["arm"], in the plane it
moves in: (forward, up), each pin in the frame of what it sits on.
"""
import math
import os
import sys
import time

import bpy
from mathutils import Matrix, Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from make_big_cars import *  # noqa: E402,F401,F403
from make_big_cars import R90, Big  # noqa: E402
from make_mover import CABIN, CUPM, DASHM, LCD, MARK_A, STAR, face_of  # noqa: E402
from rail_kit import PAPER  # noqa: E402
from quick_kit import sphere  # noqa: E402

DARK = mat("DigDark", "#2B2E34", 0.55, 0.3)          # frames, tracks
TREADM = mat("DigTread", "#3B3A38", 0.75, 0.45)       # what's had its paint worn off by gravel
WORN = mat("DigSteel", "#9AA0A6", 0.38, 0.85)         # teeth, pins, the edge of the bucket
ROD = mat("DigRod", "#DDE3E8", 0.12, 1.0)
SOIL = mat("DigSoil", "#5A4431", 0.98)
VEST = mat("DigVest", "#D8F03A", 0.7)
WHITEM = mat("BigWhite", "#F6F4EE", 0.4)
REDM = mat("BigRed", "#D3222A", 0.4)
GASM = mat("GasBottle", "#C9423A", 0.4, 0.2)


def deg(a):
    return math.radians(a)


def rot2(p, a):
    return (p[0] * math.cos(a) - p[1] * math.sin(a), p[0] * math.sin(a) + p[1] * math.cos(a))


def add2(p, q):
    return (p[0] + q[0], p[1] + q[1])


def posed(objs, at, a):
    """Drawn lying along +y with its pin at the origin; put on its pin and turned up by `a`."""
    m = Matrix.Translation(Vector(at)) @ Matrix.Rotation(a, 4, "X")
    for o in objs:
        o.data.transform(m @ o.matrix_basis)
        o.matrix_basis = Matrix()
    return objs


def ram_barrel(length, r, x=0.0):
    """A hydraulic cylinder lying along +y from its pin."""
    return [spin([(0.0, 0.10), (r * 0.9, 0.10), (r, 0.13), (r, length - 0.05), (r * 1.12, length - 0.05), (r * 1.12, length), (0.0, length)], DARK, axis="y", at=(x, 0, 0), steps=18),
            cyl(r * 0.95, r * 1.5, (x, 0, 0), WORN, rot=(0, R90, 0), verts=16), box((r * 0.9, 0.12, r * 1.1), (x, 0.06, 0), DARK, bevel=0.0),
            tube([(x + r * 0.7, 0.2, r * 0.8), (x + r * 0.7, length * 0.6, r * 1.25), (x + r * 0.7, length - 0.08, r * 0.8)], 0.014, BLACK, n=6)]


def ram_rod(length, r, x=0.0):
    """What slides in and out of it, lying along +y from its pin (the other way about)."""
    return [cyl(r, length, (x, length * 0.5, 0), ROD, rot=(R90, 0, 0), verts=14), cyl(r * 1.5, r * 2.4, (x, 0, 0), WORN, rot=(0, R90, 0), verts=16)]


class Machine(Big):
    plain = False

    def words_at(s, part, what, at, size, m, axis, side):
        """Lettering on something flat: only its face, there's nothing to see behind it."""
        rot = (R90, 0, R90 * side) if axis == "x" else (R90, 0, math.pi if side > 0 else 0.0)
        s.add(part, face_of(text(what, at, size, m, rot=rot, extrude=0.001), Vector((side, 0, 0) if axis == "x" else (0, side, 0))))


# ------------------------------------------------------------------ DOUG

TX, TWIDE = 1.10, 0.50                  # its tracks: how far out, how wide
TY, TZ, TR = 1.40, 0.44, 0.40           # the wheels at their ends (round which the links go), half a length off the middle
PITCH = 0.1607                          # from link to link
LINKS = int(round((4 * TY + 2 * math.pi * TR) / PITCH))
SPIN = 0.98                             # how high up the turntable is
BX = 0.05                               # the arm's a hand to the right of the middle (the cab needs the room)
B0 = (0.72, 1.62)                       # the boom's pin: (forward, up)
L1, L2, L3 = 4.30, 2.35, 1.15           # boom, stick, bucket (to its teeth)
REST = (deg(18.5), deg(-100), deg(-176))  # how it's parked: where the three of them point
# the rams' pins, in the frame of what they're on
PINS = dict(boom=[(1.20, 1.24), (1.95, 0.40)], stick=[(1.55, 0.80), (-0.52, 0.06)], bucket=[(0.35, 0.36), None],
            rocker=(1.92, 0.04), rock=0.44, tie=0.42, ear=(-0.06, 0.36))


def track_at(d):
    """The place on a track `d` metres on from the middle of its top (going forward), and which way it runs there: ((y, z), angle)."""
    whole = 4 * TY + 2 * math.pi * TR
    d %= whole
    if d < TY:
        return (d, TZ + TR), 0.0
    d -= TY
    if d < math.pi * TR:
        a = d / TR
        return (TY + math.sin(a) * TR, TZ + math.cos(a) * TR), -a
    d -= math.pi * TR
    if d < 2 * TY:
        return (TY - d, TZ - TR), -math.pi
    d -= 2 * TY
    if d < math.pi * TR:
        a = d / TR
        return (-TY - math.sin(a) * TR, TZ - math.cos(a) * TR), -math.pi - a
    d -= math.pi * TR
    return (-TY + d, TZ + TR), 0.0


def link(x):
    """One link lying flat, its outside up."""
    return [box((TWIDE, PITCH - 0.012, 0.024), (x, 0, 0.0), TREADM, bevel=0.0), box((TWIDE - 0.02, 0.022, 0.038), (x, -0.045, 0.028), TREADM, bevel=0.0),
            box((TWIDE - 0.02, 0.018, 0.022), (x, 0.03, 0.02), TREADM, bevel=0.0), box((0.05, 0.13, 0.055), (x - 0.07, 0, -0.036), DARK, bevel=0.0), box((0.05, 0.13, 0.055), (x + 0.07, 0, -0.036), DARK, bevel=0.0)]


def undercarriage(s):
    # the frame between the tracks, and the ring everything turns on
    s.add("Body", box((1.24, 1.5, 0.34), (0, 0, 0.60), DARK, bevel=0.05, segments=1), cyl(0.60, 0.20, (0, 0, 0.86), IRON, verts=36), cyl(0.66, 0.05, (0, 0, 0.80), DARK, verts=36),
          box((0.5, 0.5, 0.05), (0, 0, 0.42), IRON, bevel=0.01, segments=1))
    for i in range(20):
        a = 2 * math.pi * i / 20
        s.add("Body", cyl(0.018, 0.02, (0.63 * math.cos(a), 0.63 * math.sin(a), 0.835), WORN, verts=6))
    for y in (-0.52, 0.52):
        s.add("Body", box((1.9, 0.30, 0.26), (0, y, 0.52), DARK, bevel=0.03, segments=1))
    s.blocks.append(((1.5, 1.5, 0.5), (0, 0, 0.72), DARK))
    for sx, sd in ((1, "R"), (-1, "L")):
        x = sx * TX
        # the frame the rollers sit in
        s.add("Body", box((0.27, 2.36, 0.24), (x, 0, 0.42), s.paint, bevel=0.035, segments=2), box((0.31, 1.7, 0.05), (x, 0, 0.55), DARK, bevel=0.0),
              box((0.02, 1.2, 0.10), (x + sx * 0.142, 0, 0.42), DARK, bevel=0.006, segments=1))
        for i in range(7):
            y = -1.02 + i * 0.34
            s.add("Body", finish(spin([(0.0, -0.13), (0.10, -0.13), (0.10, -0.10), (0.082, -0.09), (0.082, 0.09), (0.10, 0.10), (0.10, 0.13), (0.0, 0.13)], WORN, axis="x", at=(x, y, 0.185), steps=14)))
        for y in (-0.55, 0.55):
            s.add("Body", cyl(0.075, 0.2, (x, y, 0.705), WORN, rot=(0, R90, 0), verts=12), box((0.08, 0.08, 0.16), (x, y, 0.60), DARK, bevel=0.0))
        # the wheel at the front runs along, the one at the back does the pulling
        idle = [spin([(0.0, -0.10), (0.10, -0.10), (0.13, -0.05), (0.27, -0.05), (0.29, -0.10), (0.345, -0.10), (0.345, 0.10), (0.29, 0.10), (0.27, 0.05), (0.13, 0.05), (0.10, 0.10), (0.06, 0.125), (0.0, 0.125)],
                     WORN, at=(x, TY, TZ), sx=sx, steps=24)]
        for i in range(6):
            a = 2 * math.pi * i / 6
            idle.append(cyl(0.04, 0.02, (x + sx * 0.05, TY + 0.2 * math.cos(a), TZ + 0.2 * math.sin(a)), BLACK, rot=(0, R90, 0), verts=10))
        s.add("WheelF" + sd, *idle)
        s.hinge["WheelF" + sd] = Vector((x, TY, TZ))
        pull = [spin([(0.0, -0.05), (0.30, -0.05), (0.30, 0.05), (0.21, 0.05), (0.20, 0.13), (0.14, 0.17), (0.0, 0.17)], WORN, at=(x, -TY, TZ), sx=sx, steps=26)]
        for i in range(13):
            a = 2 * math.pi * i / 13
            c, d = math.cos(a), math.sin(a)
            pull.append(box((0.055, 0.09, 0.075), (x, -TY + 0.325 * c, TZ + 0.325 * d), WORN, bevel=0.012, segments=1, rot=(a, 0, 0)))
        for i in range(8):
            a = 2 * math.pi * i / 8
            pull.append(cyl(0.014, 0.02, (x + sx * 0.055, -TY + 0.25 * math.cos(a), TZ + 0.25 * math.sin(a)), DARK, rot=(0, R90, 0), verts=6))
        s.add("WheelR" + sd, *pull)
        s.hinge["WheelR" + sd] = Vector((x, -TY, TZ))
        # all its links, where they are when it's parked
        for i in range(LINKS):
            (y, z), a = track_at(i * (4 * TY + 2 * math.pi * TR) / LINKS)
            s.add("Track" + sd, *posed(link(x), (0, y, z), a))
        s.hinge["Track" + sd] = Vector((x, 0, TZ))
        s.blocks.append(((TWIDE, 2 * TY + 0.42, 0.84), (x, 0, 0.44), TREADM))
        # what it's picked up on the way
        for y, z, w in ((0.3, 0.665, 0.2), (-0.8, 0.662, 0.14), (0.95, 0.66, 0.16)):
            s.add("Body", sphere(0.09, (x + sx * 0.05, y, z - 0.03), SOIL, scale=(1.2, w / 0.09, 0.42), segs=10, rings=6))
    # (one link by itself: the game makes both tracks out of it once they run)
    s.add("Link", *posed(link(0.0), (0, 0, 0.60), 0.0))
    s.hinge["Link"] = Vector((0, 0, 0.60))


def cab_shell(s):
    """Its glass house: a rounded box with the panes really cut out of it."""
    x0, x1 = -1.24, -0.30
    xm = (x0 + x1) / 2
    prof = [(-0.46, 1.07), (1.06, 1.07), (1.16, 1.22), (1.16, 1.86), (0.86, 2.68), (0.74, 2.78), (-0.36, 2.78), (-0.46, 2.68)]
    out = rounded(prof, 0.07, 3)
    shell = finish(prism(out, "x", x0, x1, s.paint, "Cab"), None, bevel=0.035, segments=2, smooth=True)
    shell = bake(shell)
    cut(shell, prism(rounded(grow(prof, -0.05), 0.05, 2), "x", x0 + 0.045, x1 - 0.045, CABIN))
    g = 0.012

    def pane(name, axis, pts, lo, hi, at, r=0.05):
        """A hole through the wall, the seal round it, and the pane in it."""
        cut(shell, prism(rounded(pts, r, 3), axis, lo, hi, BLACK))
        s.add(name, prism(rounded(grow(pts, 0.014), r, 3), axis, at - 0.006, at + 0.006, GLASS, name))
        ring = prism(rounded(grow(pts, 0.022), r, 3), axis, at - g, at + g, BLACK)
        cut(ring, prism(rounded(grow(pts, -0.012), r, 3), axis, at - 0.1, at + 0.1, BLACK))
        s.add("House", ring)
        s.child[name] = "House"

    # the windscreen: a leaning upper half and an upright lower one, between two posts
    xa, xb = x0 + 0.075, x1 - 0.075

    def lean(name, lo, hi):
        """A pane across the front between two points (y, z) of its outline."""
        c = [Vector((xa, *lo)), Vector((xb, *lo)), Vector((xb, *hi)), Vector((xa, *hi))]
        cut(shell, slab(c, 0.12, BLACK))
        d = Vector((0, hi[1] - lo[1], -(hi[0] - lo[0]))).normalized()
        q = [p - d * 0.02 for p in c]
        s.add(name, slab([q[0] + (q[1] - q[0]).normalized() * -0.012, q[1] + (q[1] - q[0]).normalized() * 0.012, q[2] + (q[1] - q[0]).normalized() * 0.012, q[3] + (q[1] - q[0]).normalized() * -0.012],
                         0.006, GLASS, name))
        for a, b in ((q[0], q[1]), (q[1], q[2]), (q[2], q[3]), (q[3], q[0])):
            s.add("House", beam(a, b, 0.022, BLACK))
        s.child[name] = "House"
    lean("PaneF", (1.142, 1.93), (0.885, 2.63))
    lean("PaneF2", (1.16, 1.24), (1.16, 1.84))
    # the door on the left (with its own window), a pane behind it, one on the boom's side, one at the back, a hatch
    dy0, dy1, dz0, dz1 = -0.02, 0.98, 1.13, 2.66
    door = [(dy0, dz0), (dy1 + 0.03, dz0), (dy1 + 0.03, 1.86), (0.76, dz1), (dy0, dz1)]
    leaf_ = both(shell, prism(rounded(grow(door, -0.008), 0.05, 3), "x", x0 - 0.1, x0 + 0.06, BLACK), name="Leaf")
    cut(shell, prism(rounded(door, 0.05, 3), "x", x0 - 0.1, x0 + 0.06, BLACK))
    win = [(dy0 + 0.07, 1.72), (dy1 - 0.04, 1.72), (dy1 - 0.04, 1.90), (0.70, dz1 - 0.07), (dy0 + 0.07, dz1 - 0.07)]
    low = [(dy0 + 0.07, 1.22), (dy1 - 0.05, 1.22), (dy1 - 0.05, 1.62), (dy0 + 0.07, 1.62)]
    for n, w in (("PaneFL", win), ("PaneFLb", low)):
        cut(leaf_, prism(rounded(w, 0.04, 3), "x", x0 - 0.1, x0 + 0.1, BLACK))
        s.add(n, prism(rounded(grow(w, 0.012), 0.04, 3), "x", x0 + 0.016, x0 + 0.028, GLASS, n))
        s.child[n] = "DoorFL"
    s.add("DoorFL", leaf_, box((0.02, 0.14, 0.05), (x0 - 0.004, 0.08, 1.67), BLACK, bevel=0.005, segments=1),
          sweep([(x0, 0.03, 1.67), (x0 - 0.03, 0.05, 1.67), (x0 - 0.03, 0.13, 1.67), (x0, 0.15, 1.67)], 0.02, 0.016, CHROME))
    s.words_at("DoorFL", "DOUG", (x0 - 0.004, 0.62, 1.67), 0.10, INK, "x", -1)
    s.hinge["DoorFL"] = Vector((x0 + 0.02, dy1, 1.9))
    s.child["DoorFL"] = "House"
    pane("PaneL", "x", [(-0.36, 1.72), (-0.09, 1.72), (-0.09, 2.60), (-0.36, 2.60)], x0 - 0.1, x0 + 0.1, x0 + 0.022)
    pane("PaneR", "x", [(-0.32, 1.55), (1.0, 1.55), (1.0, 1.90), (0.72, 2.60), (-0.32, 2.60)], x1 - 0.1, x1 + 0.1, x1 - 0.022)
    pane("PaneB", "y", [(x0 + 0.10, 2.05), (x1 - 0.10, 2.05), (x1 - 0.10, 2.62), (x0 + 0.10, 2.62)], -0.6, -0.36, -0.438)
    s.add("House", shell)
    # up on the roof: a hatch, lamps, the light that goes round and round
    s.add("House", box((0.56, 0.52, 0.03), (xm, 0.12, 2.79), DARK, bevel=0.01, segments=1), box((0.62, 0.30, 0.02), (xm, 0.90, 2.765), DARK, bevel=0.006, segments=1, rot=(-0.12, 0, 0)))
    for x in (x0 + 0.17, x1 - 0.17):
        s.add("House", box((0.17, 0.09, 0.11), (x, 0.70, 2.85), DARK, bevel=0.02, segments=1), box((0.14, 0.01, 0.08), (x, 0.747, 2.85), HEAD, bevel=0.0))
        s.blocks.append(((0.15, 0.10, 0.10), (x, 0.70, 2.85), HEAD))
    s.add("House", cyl(0.075, 0.03, (xm, -0.30, 2.795), BLACK, verts=16), finish(spin([(0.0, 0.0), (0.062, 0.0), (0.060, 0.09), (0.042, 0.125), (0.0, 0.13)], MARK_A, axis="z", at=(xm, -0.30, 2.81), steps=14)))
    s.blocks.append(((0.13, 0.13, 0.14), (xm, -0.30, 2.87), MARK_A))
    # a wiper, two mirrors
    s.add("House", sweep([(xm - 0.05, 1.150, 1.95), (xm - 0.22, 0.965, 2.46)], 0.014, 0.02, BLACK), box((0.05, 0.05, 0.05), (xm - 0.05, 1.150, 1.95), BLACK, bevel=0.01, segments=1))
    s.add("House", tube([(x0 + 0.02, 1.12, 2.1), (x0 - 0.14, 1.20, 2.12), (x0 - 0.16, 1.20, 2.20)], 0.012, BLACK, n=6), box((0.17, 0.03, 0.27), (x0 - 0.16, 1.20, 2.30), BLACK, bevel=0.012, segments=1),
          box((0.15, 0.004, 0.25), (x0 - 0.16, 1.183, 2.30), MIRROR, bevel=0.0))
    s.blocks.append(((0.94, 1.62, 1.68), (xm, 0.34, 1.92), s.paint))
    glass_ = mat("CarGlass", "#8FB8D6")
    for size, at, r in (((0.96, 1.0, 0.72), (xm, 0.22, 2.28), 0.0), ((0.80, 0.02, 0.58), (xm, 1.155, 1.55), 0.0), ((0.80, 0.02, 0.74), (xm, 1.02, 2.28), 0.35)):
        s.blocks.append((size, at, FARGLASS, (r, 0, 0)))


FARGLASS = GLASS


def cab_inside(s):
    x, zf = -0.77, 1.11
    p = seat(x, 0.36, 1.62, 0.5, 0.62, SEAT, SEAT2)
    p += [box((0.40, 0.42, 0.34), (x, 0.13, 1.30), DASHM, bevel=0.03, segments=1), box((0.86, 1.50, 0.03), (x, 0.34, zf), BLACK, bevel=0.0)]
    # a console with a joystick on either side of the seat, two levers for the tracks in front
    for sx in (-1, 1):
        cx = x + sx * 0.335
        p += [box((0.13, 0.52, 0.10), (cx, 0.26, 1.72), DASHM, bevel=0.025, segments=2), box((0.09, 0.40, 0.36), (cx, 0.16, 1.50), DASHM, bevel=0.0),
              finish(spin([(0.040, 0.0), (0.032, 0.02), (0.034, 0.03), (0.020, 0.05), (0.0, 0.05)], RUBBER, axis="z", at=(cx, 0.44, 1.765), steps=12)),
              tube([(cx, 0.44, 1.80), (cx, 0.445, 1.87)], 0.010, CHROME, n=6),
              finish(spin([(0.0, 0.0), (0.020, 0.0), (0.024, 0.03), (0.021, 0.07), (0.028, 0.10), (0.022, 0.125), (0.0, 0.13)], INK, axis="z", at=(cx, 0.446, 1.865), steps=12, smooth=80)),
              box((0.012, 0.008, 0.012), (cx + 0.008, 0.424, 1.965), REDM, bevel=0.0)]
        p += [tube([(x + sx * 0.075, 0.86, zf + 0.02), (x + sx * 0.075, 0.84, 1.55), (x + sx * 0.075, 0.76, 1.80)], 0.012, IRON, n=6), cyl(0.02, 0.10, (x + sx * 0.075, 0.755, 1.82), INK, rot=(0.35, 0, 0), verts=10),
              box((0.11, 0.24, 0.02), (x + sx * 0.10, 0.90, zf + 0.09), IRON, bevel=0.004, segments=1, rot=(0.45, 0, 0))]
    # a screen that says it's all fine, a fan, a cup, a note, a picture of a shovel he had once
    p += [box((0.20, 0.03, 0.15), (-0.40, 1.03, 1.98), BLACK, bevel=0.01, segments=1, rot=(-0.15, 0, 0.35)), box((0.17, 0.004, 0.12), (-0.406, 1.013, 1.985), LCD, bevel=0.0, rot=(-0.15, 0, 0.35)),
          cyl(0.012, 0.35, (-0.385, 1.05, 1.80), IRON, verts=8),
          cyl(0.055, 0.03, (-1.12, 0.98, 2.05), BLACK, rot=(R90, 0, 0), verts=18), cyl(0.05, 0.035, (-1.12, 0.975, 2.05), HUB, rot=(R90, 0, 0), verts=6), cyl(0.008, 0.1, (-1.13, 1.0, 1.98), IRON, verts=6),
          finish(spin([(0.0, 0.0), (0.030, 0.0), (0.040, 0.10), (0.043, 0.103), (0.043, 0.112), (0.0, 0.112)], CUPM, axis="z", at=(-0.42, 0.62, 1.60), steps=16)), box((0.16, 0.34, 0.03), (-0.40, 0.62, 1.585), DASHM, bevel=0.01, segments=1),
          box((0.10, 0.002, 0.13), (-0.98, 1.128, 1.52), PAPER, bevel=0.0), box((0.012, 0.003, 0.08), (-0.98, 1.126, 1.525), DARK, bevel=0.0), box((0.035, 0.003, 0.035), (-0.98, 1.126, 1.48), WORN, bevel=0.0),
          # his vest over the back of the seat, his lunch behind it
          box((0.46, 0.17, 0.40), (x, -0.165, 1.97), VEST, bevel=0.05, segments=2, rot=(deg(13), 0, 0)), box((0.47, 0.18, 0.035), (x, -0.163, 1.90), WHITEM, bevel=0.012, segments=1, rot=(deg(13), 0, 0)),
          box((0.30, 0.16, 0.18), (x + 0.12, -0.33, 1.24), REDM, bevel=0.02, segments=2), box((0.30, 0.165, 0.02), (x + 0.12, -0.33, 1.28), WHITEM, bevel=0.0)]
    s.add("House", *p)
    s.seats = [(x, 0.10, 1.62)]
    s.dash = [1.0, 1.9]


def house(s):
    s.hinge["House"] = Vector((0, 0, SPIN))
    H = "House"
    # the deck, the weight at the back that keeps it from falling on its nose
    deck = [(-1.24, -1.30), (1.24, -1.30), (1.24, 0.92), (1.10, 1.02), (0.42, 1.02), (0.42, 1.18), (-0.30, 1.18), (-1.24, 1.18)]
    s.add(H, finish(prism(deck, "z", 1.00, 1.10, DARK, "Deck"), None, bevel=0.012, segments=1), cyl(0.58, 0.06, (0, 0, 0.99), IRON, verts=32))
    r = 1.95
    arc = [(r * math.sin(a), -r * math.cos(a)) for a in (deg(-39.5 + 79.0 * i / 16) for i in range(17))]
    w = finish(prism([(-1.24, -1.22)] + arc + [(1.24, -1.22)], "z", 1.02, 1.98, s.paint, "Weight"), None, bevel=0.07, segments=3, smooth=True)
    s.add(H, w)
    s.blocks.append(((2.44, 0.62, 0.94), (0, -1.52, 1.50), s.paint))
    # hazard stripes and what it says on the back (it follows the curve)
    for i in range(13):
        a = deg(-36 + 6 * i)
        s.add(H, box((0.095, 0.008, 0.16), ((r + 0.002) * math.sin(a), -(r + 0.002) * math.cos(a), 1.16), INK if i % 2 else HAZARD, bevel=0.0, rot=(0, 0, a)))
    for i, c in enumerate("KEEP BACK. I DO."):
        a = deg(-26.5 + 3.52 * i)
        if c != " ":
            o = text(c, ((r + 0.003) * math.sin(a), -(r + 0.003) * math.cos(a), 1.62), 0.17, INK, rot=(R90, 0, a), extrude=0.002)
            s.add(H, o)
    s.blocks.append(((2.2, 0.012, 0.16), (0, -1.90, 1.16), HAZARD))
    for sx in (-1, 1):
        s.add(H, box((0.18, 0.05, 0.10), (sx * 0.86, -1.755, 1.36), BLACK, bevel=0.012, segments=1, rot=(0, 0, sx * 0.46)), box((0.15, 0.02, 0.07), (sx * 0.868, -1.785, 1.36), TAIL, bevel=0.0, rot=(0, 0, sx * 0.46)))
        s.add(H, cyl(0.05, 0.05, (sx * 0.55, -1.60, 1.99), WORN, verts=12), torus_(0.055, 0.014, (sx * 0.55, -1.60, 2.045), WORN))
    # the engine's under this: doors with gills on both sides, a grille on top, a pipe with a flap
    s.add(H, finish(box((2.44, 0.88, 0.86), (0, -0.80, 1.53), s.paint, bevel=0.0), None, bevel=0.06, segments=3, smooth=True))
    s.blocks.append(((2.44, 0.88, 0.86), (0, -0.80, 1.53), s.paint))
    for sx in (-1, 1):
        s.add(H, box((0.012, 0.74, 0.62), (sx * 1.222, -0.80, 1.50), s.paint, bevel=0.004, segments=1), box((0.014, 0.03, 0.11), (sx * 1.232, -0.50, 1.50), BLACK, bevel=0.004, segments=1))
        for i in range(6):
            s.add(H, box((0.016, 0.42, 0.022), (sx * 1.230, -0.88, 1.30 + i * 0.055), BLACK, bevel=0.0, rot=(0, sx * 0.4, 0)))
    s.words_at(H, "14 TONS OF REGRET", (1.231, -0.80, 1.71), 0.075, INK, "x", 1)
    s.words_at(H, "14 TONS OF REGRET", (-1.231, -0.80, 1.71), 0.075, INK, "x", -1)
    s.add(H, box((1.0, 0.56, 0.02), (-0.36, -0.80, 1.965), BLACK, bevel=0.0))
    for i in range(12):
        s.add(H, box((0.045, 0.56, 0.02), (-0.82 + i * 0.084, -0.80, 1.975), DARK, bevel=0.0, rot=(0, 0.5, 0)))
    s.add(H, cyl(0.085, 0.14, (0.72, -0.82, 2.02), DARK, verts=18), tube([(0.72, -0.82, 2.02), (0.72, -0.82, 2.46), (0.72, -0.90, 2.56)], 0.052, WORN, n=12),
          cyl(0.06, 0.012, (0.72, -0.935, 2.592), DARK, rot=(deg(50), 0, 0), verts=14), cyl(0.10, 0.10, (0.36, -1.0, 2.03), BLACK, verts=20, bevel=0.02), cyl(0.045, 0.14, (0.36, -1.0, 1.98), DARK, verts=12))
    s.blocks.append(((0.12, 0.12, 0.6), (0.72, -0.85, 2.25), WORN))
    s.pipes_ = [(0.72, -0.95, 2.62)]
    # on the other side from the cab: the tank, a way up, somewhere to hold on
    s.add(H, finish(box((0.80, 1.30, 0.62), (0.83, 0.27, 1.41), s.paint, bevel=0.0), None, bevel=0.05, segments=3, smooth=True), box((0.66, 0.96, 0.012), (0.83, 0.26, 1.725), DARK, bevel=0.0),
          cyl(0.07, 0.05, (1.02, -0.20, 1.74), BLACK, verts=16, bevel=0.01), box((0.30, 0.012, 0.30), (0.83, 0.924, 1.45), DARK, bevel=0.0))
    s.blocks.append(((0.80, 1.30, 0.62), (0.83, 0.27, 1.41), s.paint))
    for i in range(7):
        for j in range(5):
            s.add(H, box((0.05, 0.012, 0.005), (0.58 + j * 0.125, -0.10 + i * 0.13, 1.733), WORN, bevel=0.0, rot=(0, 0, 0.8 if (i + j) % 2 else -0.8)))
    for y, z in ((0.99, 1.25), (0.98, 1.50)):
        s.add(H, box((0.42, 0.14, 0.03), (0.86, y, z), DARK, bevel=0.006, segments=1))
    s.add(H, tube([(1.17, 0.86, 1.70), (1.17, 0.88, 2.08), (1.17, 0.80, 2.14), (1.17, -0.28, 2.14), (1.17, -0.36, 2.06), (1.17, -0.36, 1.90)], 0.017, INK, n=8), tube([(1.17, 0.25, 1.70), (1.17, 0.25, 2.14)], 0.014, INK, n=8),
          box((0.012, 0.40, 0.26), (1.236, 0.30, 1.40), WHITEM, bevel=0.0))
    s.words_at(H, "CALL BEFORE\nYOU DIG.\nWE DON'T.", (1.244, 0.30, 1.40), 0.058, INK, "x", 1)
    # what the arm hangs on: two cheeks with the pin through them, the rams' pin in front
    for sx in (-1, 1):
        x = BX + sx * 0.235
        s.add(H, finish(prism(rounded([(0.26, 1.08), (1.30, 1.08), (1.30, 1.30), (1.12, 1.38), (0.92, 1.76), (0.72, 1.82), (0.54, 1.74)], 0.05, 3), "x", x - 0.028, x + 0.028, s.paint, "Cheek"), None, bevel=0.008, segments=1),
              cyl(0.085, 0.05, (x + sx * 0.03, B0[0], B0[1]), WORN, rot=(0, R90, 0), verts=18), cyl(0.05, 0.02, (x + sx * 0.055, B0[0], B0[1]), DARK, rot=(0, R90, 0), verts=6))
    s.add(H, cyl(0.045, 0.86, (BX, PINS["boom"][0][0], PINS["boom"][0][1]), WORN, rot=(0, R90, 0), verts=14), box((0.46, 0.16, 0.20), (BX, 1.12, 1.16), DARK, bevel=0.0))
    for x in (-0.02, 0.05, 0.12):
        s.add(H, tube([(x, 0.40, 1.12), (x, 0.44, 1.60), (x + 0.02, 0.62, 1.92), (x + 0.02, 0.86, 1.98)], 0.018, BLACK, n=6))


def torus_(R, r, at, m):
    """A ring to hang it from."""
    return tube([(at[0] + R * math.cos(2 * math.pi * i / 14), at[1], at[2] + R * math.sin(2 * math.pi * i / 14)) for i in range(14)], r, m, n=6, closed=True, up=Vector((0, 1, 0)))


def arm(s):
    b, k, c = REST
    P0 = (BX, B0[0], B0[1])
    S = add2(B0, rot2((L1, 0), b))
    K = add2(S, rot2((L2, 0), k))
    # ---- the boom: a bent box of plate, thickest at the bend
    top = [(-0.16, 0.10), (0.35, 0.34), (1.15, 0.72), (1.75, 0.86), (2.25, 0.80), (3.2, 0.42), (4.18, 0.14)]
    low = [(4.36, 0.02), (4.30, -0.13), (4.12, -0.14), (3.1, 0.06), (2.2, 0.28), (1.7, 0.28), (1.0, 0.10), (0.3, -0.14), (-0.10, -0.15), (-0.19, 0.0)]
    pts = rounded(top + low, 0.10, 3)
    o = [finish(prism(pts, "x", -0.165, 0.165, s.paint, "Plate"), None, bevel=0.012, segments=1)]
    for sx in (-1, 1):
        # (the side plates stand proud of it all round; the pins' bosses)
        o += [cyl(0.15, 0.05, (sx * 0.17, 0, 0), s.paint, rot=(0, R90, 0), verts=20), cyl(0.13, 0.05, (sx * 0.17, L1, 0), s.paint, rot=(0, R90, 0), verts=20), cyl(0.06, 0.03, (sx * 0.20, L1, 0), WORN, rot=(0, R90, 0), verts=14),
              cyl(0.12, 0.05, (sx * 0.17, *PINS["boom"][1]), s.paint, rot=(0, R90, 0), verts=18), prism(rounded([(1.36, 0.62), (1.74, 0.72), (1.66, 0.88), (1.55, 0.92), (1.44, 0.86)], 0.04, 2), "x", *sorted((sx * 0.075, sx * 0.115)), s.paint, "Lug"),
              tube([(sx * 0.10, 0.25, 0.34), (sx * 0.10, 1.15, 0.77), (sx * 0.10, 1.75, 0.91), (sx * 0.10, 2.25, 0.845), (sx * 0.10, 3.2, 0.465), (sx * 0.10, 4.0, 0.24)], 0.016, BLACK, n=6)]
        for q in ((0.6, 0.12), (1.15, 0.42), (4.05, -0.02)):
            o.append(cyl(0.018, 0.008, (sx * 0.168, *q), DARK, rot=(0, R90, 0), verts=8))
    o += [cyl(0.05, 0.62, (0, *PINS["boom"][1]), WORN, rot=(0, R90, 0), verts=14), cyl(0.04, 0.28, (0, *PINS["stick"][0]), WORN, rot=(0, R90, 0), verts=14),
          box((0.16, 0.08, 0.10), (-0.24, 2.05, 0.60), DARK, bevel=0.015, segments=1), box((0.13, 0.01, 0.075), (-0.24, 2.094, 0.60), HEAD, bevel=0.0)]
    for sx in (-1, 1):
        t = face_of(text("HOLE LOTTA CO.", (sx * 0.1665, 2.95, 0.265), 0.20, INK, rot=(R90, sx * deg(12.3), R90 * sx), extrude=0.001), Vector((sx, 0, 0)))
        o.append(t)
    s.add("Boom", *posed(o, P0, b))
    s.hinge["Boom"] = Vector(P0)
    s.child["Boom"] = "House"
    # ---- the stick
    q = rounded([(-0.62, 0.02), (-0.50, 0.17), (-0.10, 0.23), (0.35, 0.27), (0.9, 0.20), (2.2, 0.10), (2.42, 0.06), (2.46, -0.04), (2.36, -0.11), (1.6, -0.12), (0.5, -0.17), (-0.05, -0.20), (-0.45, -0.10)], 0.06, 3)
    o = [finish(prism(q, "x", -0.125, 0.125, s.paint, "Stick"), None, bevel=0.012, segments=1)]
    for sx in (-1, 1):
        o += [cyl(0.12, 0.05, (sx * 0.135, 0, 0), s.paint, rot=(0, R90, 0), verts=18), cyl(0.09, 0.05, (sx * 0.135, L2, 0), s.paint, rot=(0, R90, 0), verts=16), cyl(0.075, 0.04, (sx * 0.135, *PINS["rocker"]), s.paint, rot=(0, R90, 0), verts=14),
              prism(rounded([(0.18, 0.22), (0.52, 0.22), (0.44, 0.40), (0.35, 0.44), (0.26, 0.40)], 0.03, 2), "x", *sorted((sx * 0.055, sx * 0.09)), s.paint, "Lug"),
              cyl(0.085, 0.05, (sx * 0.12, *PINS["stick"][1]), s.paint, rot=(0, R90, 0), verts=14)]
    o += [cyl(0.05, 0.42, (0, 0, 0), WORN, rot=(0, R90, 0), verts=14), cyl(0.04, 0.24, (0, *PINS["bucket"][0]), WORN, rot=(0, R90, 0), verts=14), cyl(0.04, 0.32, (0, *PINS["stick"][1]), WORN, rot=(0, R90, 0), verts=14),
          cyl(0.04, 0.36, (0, *PINS["rocker"]), WORN, rot=(0, R90, 0), verts=14)]
    for sx in (-1, 1):
        o.append(face_of(text("MIND YOUR HEAD", (sx * 0.1265, 1.15, 0.02), 0.115, INK, rot=(R90, 0, R90 * sx), extrude=0.001), Vector((sx, 0, 0))))
    s.add("Stick", *posed(o, (BX, *S), k))
    s.hinge["Stick"] = Vector((BX, *S))
    s.child["Stick"] = "Boom"
    # ---- the bucket: a bent plate between two sides, open towards the cab
    half = 0.50
    out = [(1.05, -0.03), (0.90, 0.22), (0.70, 0.44), (0.46, 0.58), (0.20, 0.60), (-0.02, 0.50), (-0.15, 0.30), (-0.17, 0.10)]
    inn = [(-0.13, 0.10), (-0.11, 0.28), (0.01, 0.46), (0.21, 0.555), (0.45, 0.535), (0.67, 0.405), (0.865, 0.195), (1.03, -0.03)]
    o = [finish(prism(out + inn, "x", -half, half, s.paint, "Shell"), None, bevel=0.0, smooth=False)]
    side = out + [(-0.13, -0.02), (0.05, -0.05), (0.55, -0.02), (0.98, -0.06)]
    for sx in (-1, 1):
        o += [finish(prism(rounded(side, 0.03, 2), "x", *sorted((sx * half, sx * (half - 0.028))), s.paint, "Side"), None, bevel=0.006, segments=1),
              prism([(0.50, -0.045), (1.02, -0.075), (1.09, -0.02), (0.95, 0.10), (0.55, 0.03)], "x", *sorted((sx * (half + 0.012), sx * (half - 0.034))), WORN, "Wear")]
        x = sx * 0.165
        o += [finish(prism(rounded([(-0.13, 0.02), (0.0, -0.10), (0.13, 0.0), (0.22, 0.56), (-0.02, 0.50), (-0.14, 0.44)], 0.05, 3), "x", x - 0.02, x + 0.02, s.paint, "Ear"), None, bevel=0.005, segments=1)]
    o += [cyl(0.045, 0.42, (0, 0, 0), WORN, rot=(0, R90, 0), verts=14), cyl(0.04, 0.40, (0, *PINS["ear"]), WORN, rot=(0, R90, 0), verts=14), box((2 * half + 0.02, 0.10, 0.05), (0, 1.035, -0.012), WORN, bevel=0.0, rot=(deg(-52), 0, 0))]
    for i in range(5):
        x = -0.42 + i * 0.21
        o += [prism([(1.00, 0.055), (1.03, -0.055), (1.23, -0.10), (1.10, 0.03)], "x", x - 0.038, x + 0.038, WORN, "Tooth"), prism([(0.94, 0.09), (0.99, -0.03), (1.10, -0.06), (1.05, 0.05)], "x", x - 0.05, x + 0.05, DARK, "Shoe")]
    o += [sphere(0.24, (0.05, 0.42, 0.40), SOIL, scale=(1.5, 1.05, 0.42), segs=14, rings=8), sphere(0.11, (-0.20, 0.62, 0.32), SOIL, scale=(1.4, 1.0, 0.6), segs=10, rings=6)]
    s.add("Bucket", *posed(o, (BX, *K), c))
    s.hinge["Bucket"] = Vector((BX, *K))
    s.child["Bucket"] = "Stick"
    # ---- the rams, and the link that turns the bucket
    J = linkage(k, c)
    R0 = add2(S, rot2(PINS["rocker"], k))
    E = add2(S, rot2(J, k))
    Q = add2(K, rot2(PINS["ear"], c))

    def ram(name, up, a, b, long, rod, r, xs, holds):
        """Two halves: the barrel on `up` at a, the rod on `holds` at b (both in the plane, as it's parked)."""
        d = math.atan2(b[1] - a[1], b[0] - a[0])
        for x in xs:
            s.add(name + "A", *posed(ram_barrel(long, r, x), (BX, *a), d))
            s.add(name + "B", *posed(ram_rod(rod, r * 0.55, x), (BX, *b), d + math.pi))
        s.hinge[name + "A"] = Vector((BX, *a))
        s.hinge[name + "B"] = Vector((BX, *b))
        s.child[name + "A"] = up
        s.child[name + "B"] = holds
        m = ((a[0] + b[0]) / 2, (a[1] + b[1]) / 2)
        s.blocks.append(((0.12, math.hypot(b[0] - a[0], b[1] - a[1]), 0.12), (BX, *m), DARK, (d, 0, 0)))
    ram("RamBoom", "House", PINS["boom"][0], add2(B0, rot2(PINS["boom"][1], b)), 1.24, 1.16, 0.075, (-0.26, 0.26), "Boom")
    ram("RamStick", "Boom", add2(B0, rot2(PINS["stick"][0], b)), add2(S, rot2(PINS["stick"][1], k)), 1.95, 1.50, 0.08, (0.0,), "Stick")
    ram("RamBucket", "Stick", add2(S, rot2(PINS["bucket"][0], k)), E, 1.12, 1.0, 0.062, (0.0,), "Rocker")
    a = math.atan2(E[1] - R0[1], E[0] - R0[0])
    s.add("Rocker", *posed([prism(rounded([(-0.05, -0.045), (0.49, -0.035), (0.49, 0.035), (-0.05, 0.045)], 0.03, 2), "x", x - 0.014, x + 0.014, DARK, "Rocker") for x in (-0.175, 0.175)]
                           + [cyl(0.035, 0.40, (0, PINS["rock"], 0), WORN, rot=(0, R90, 0), verts=12)], (BX, *R0), a))
    s.hinge["Rocker"] = Vector((BX, *R0))
    s.child["Rocker"] = "Stick"
    a = math.atan2(E[1] - Q[1], E[0] - Q[0])
    s.add("Tie", *posed([prism(rounded([(-0.06, -0.05), (0.48, -0.04), (0.48, 0.04), (-0.06, 0.05)], 0.035, 2), "x", -0.10, 0.10, s.paint, "Tie")], (BX, *Q), a))
    s.hinge["Tie"] = Vector((BX, *Q))
    s.child["Tie"] = "Bucket"
    # ---- the same from afar
    m = add2(B0, rot2((2.1, 0.40), b))
    for u0, u1, h in (((-0.05, 0.0), (1.95, 0.56), 0.42), ((1.75, 0.58), (4.35, 0.02), 0.36)):
        p, q = add2(B0, rot2(u0, b)), add2(B0, rot2(u1, b))
        s.blocks.append(((0.33, math.hypot(q[0] - p[0], q[1] - p[1]), h), (BX, (p[0] + q[0]) / 2, (p[1] + q[1]) / 2), s.paint, (math.atan2(q[1] - p[1], q[0] - p[0]), 0, 0)))
    p, q = add2(S, rot2((-0.55, 0.0), k)), add2(S, rot2((L2, 0.0), k))
    s.blocks.append(((0.25, math.hypot(q[0] - p[0], q[1] - p[1]), 0.30), (BX, (p[0] + q[0]) / 2, (p[1] + q[1]) / 2), s.paint, (k, 0, 0)))
    m = add2(K, rot2((0.45, 0.27), c))
    s.blocks.append(((2 * half, 1.15, 0.58), (BX, *m), s.paint, (c, 0, 0)))


def linkage(k, c):
    """Where the rocker's end is (in the stick's frame), with the stick and the bucket pointing that way."""
    q = add2((L2, 0.0), rot2(PINS["ear"], c - k))
    r = PINS["rocker"]
    dx, dy = q[0] - r[0], q[1] - r[1]
    d = math.hypot(dx, dy)
    a, b = PINS["rock"], PINS["tie"]
    x = (a * a - b * b + d * d) / (2 * d)
    h = math.sqrt(max(a * a - x * x, 0.0))
    ux, uy = dx / d, dy / d
    return (r[0] + ux * x - uy * h, r[1] + uy * x + ux * h)


def excavator(s):
    undercarriage(s)
    house(s)
    cab_shell(s)
    cab_inside(s)
    arm(s)
    s.engine_at(-0.80, 1.45, 0.7, 0.6, 0.4)
    s.hinge["Engine"] = Vector((0, -0.80, 1.45))
    s.child["Engine"] = "House"


DIG_MOVES = ["House", "Boom", "Stick", "Bucket", "RamBoomA", "RamBoomB", "RamStickA", "RamStickB", "RamBucketA", "RamBucketB", "Rocker", "Tie", "TrackL", "TrackR"]
DIG_PANES = ["DoorFL", "PaneFL", "PaneFLb", "PaneF", "PaneF2", "PaneL", "PaneR", "PaneB"]
DIG_WHEELS = ["WheelFL", "WheelFR", "WheelRL", "WheelRR"]


def boxes_of_arm():
    """Plain boxes round the arm as it's parked: [centre x, y, z, size x, y, z, how it's tipped], in the game's axes."""
    b, k, c = REST
    S = add2(B0, rot2((L1, 0), b))
    K = add2(S, rot2((L2, 0), k))
    # (what stands on the turntable: the engine and the weight behind it, the cab)
    out = [[0, 1.49, 0.40, 2.46, 0.98, 3.10, 0], [-0.77, 2.38, -0.35, 0.94, 0.80, 1.62, 0]]
    for at, a, u, half in ((B0, b, (1.0, 0.36), (1.15, 0.30, 0.17)), (B0, b, (3.15, 0.27), (1.2, 0.27, 0.17)), (S, k, (0.9, 0.02), (1.5, 0.22, 0.14)), (K, c, (0.48, 0.27), (0.62, 0.36, 0.52))):
        m = add2(at, rot2(u, a))
        out.append([BX, m[1], -m[0], half[2] * 2, half[1] * 2, half[0] * 2, a])
    return out


# ------------------------------------------------------------------ CHUCK

CX = 0.53                                # how far out its uprights and wheels are
MAST = (0.84, 0.24)                      # what the mast tips on: (forward, up)
FORKS = 0.055                            # how high the forks are when they're down
REACHES = (1.13, 2.20)                   # where they begin and end
DUCK = mat("DuckYellow", "#FFD21F", 0.35)
BEAK = mat("DuckBeak", "#F2762E", 0.4)


def torso(s):
    B = "Body"
    # the weight that keeps its back wheels on the ground, as heavy as a grand piano
    w = finish(prism(rounded([(-1.13, 0.34), (-1.17, 0.62), (-1.13, 0.96), (-0.98, 1.06), (-0.60, 1.06), (-0.60, 0.52), (-0.40, 0.52), (-0.40, 0.34)], 0.05, 3), "x", -0.55, 0.55, s.paint, "Weight"), None, bevel=0.07, segments=4, smooth=True)
    for sx in (-1, 1):       # (room for the back wheels)
        cut(w, cyl(0.31, 0.26, (sx * 0.50, s.yr, 0.25), DARK, rot=(0, R90, 0), verts=36))
    s.add(B, w, box((0.78, 0.66, 0.30), (0, -0.72, 0.42), DARK, bevel=0.03, segments=1))
    for i in range(11):
        s.add(B, box((0.080, 0.010, 0.10), (-0.40 + i * 0.08, -1.150, 0.44), INK if i % 2 else HAZARD, bevel=0.0, rot=(0.14, 0, 0)))
    s.words_at(B, "CHUCK", (0, -1.171, 0.76), 0.24, INK, "y", -1)
    s.add(B, cyl(0.035, 0.05, (0, -1.13, 0.99), WORN, verts=12), torus_(0.04, 0.012, (0, -1.13, 1.045), WORN))
    # the frame, and what's under the seat
    s.add(B, box((0.94, 1.24, 0.24), (0, 0.14, 0.38), DARK, bevel=0.03, segments=1), finish(box((0.98, 0.70, 0.50), (0, -0.29, 0.77), s.paint, bevel=0.0), None, bevel=0.055, segments=3, smooth=True))
    for sx in (-1, 1):
        s.add(B, box((0.012, 0.46, 0.26), (sx * 0.492, -0.29, 0.76), DARK, bevel=0.004, segments=1))
        for i in range(5):
            s.add(B, box((0.014, 0.40, 0.022), (sx * 0.499, -0.29, 0.67 + i * 0.045), BLACK, bevel=0.0, rot=(0, sx * 0.5, 0)))
    s.words_at(B, "LIFT? SURE.", (0.4995, -0.29, 0.945), 0.075, INK, "x", 1)
    s.words_at(B, "LIFT? SURE.", (-0.4995, -0.29, 0.945), 0.075, INK, "x", -1)
    # the floor, a step on either side, the guards over the front wheels
    s.add(B, box((0.98, 0.72, 0.03), (0, 0.40, 0.505), DARK, bevel=0.006, segments=1))
    for i in range(5):
        for j in range(6):
            s.add(B, box((0.05, 0.012, 0.005), (-0.32 + j * 0.128, 0.13 + i * 0.10, 0.523), WORN, bevel=0.0, rot=(0, 0, 0.8 if (i + j) % 2 else -0.8)))
    for sx in (-1, 1):
        s.add(B, box((0.16, 0.34, 0.03), (sx * 0.54, 0.02, 0.33), DARK, bevel=0.008, segments=1), box((0.03, 0.30, 0.17), (sx * 0.48, 0.02, 0.41), DARK, bevel=0.0))
        arc = [(s.yf + 0.375 * math.cos(a), 0.32 + 0.375 * math.sin(a)) for a in (deg(8 + 150.0 * i / 12) for i in range(13))]
        inn = [(s.yf + 0.352 * math.cos(a), 0.32 + 0.352 * math.sin(a)) for a in (deg(158 - 150.0 * i / 12) for i in range(13))]
        s.add(B, finish(prism(arc + inn, "x", *sorted((sx * 0.40, sx * 0.615)), s.paint, "Guard"), None, bevel=0.006, segments=1))
    # the front: a dash with a wheel, levers, a key somebody's left in, and a duck
    cowl = [(0.60, 0.50), (0.78, 0.50), (0.78, 1.04), (0.70, 1.16), (0.60, 1.10)]
    s.add(B, finish(prism(rounded(cowl, 0.03, 2), "x", -0.50, 0.50, s.paint, "Cowl"), None, bevel=0.03, segments=2, smooth=True))
    s.add(B, box((0.62, 0.012, 0.12), (-0.05, 0.598, 1.04), DASHM, bevel=0.004, segments=1), tube([(0, 0.60, 0.98), (0, 0.44, 1.18)], 0.035, DASHM, n=10))
    for i, (x, m) in enumerate(((-0.24, LCD), (-0.12, HUB))):
        s.add(B, cyl(0.038, 0.012, (x, 0.590, 1.045), BLACK, rot=(R90, 0, 0), verts=18), cyl(0.032, 0.014, (x, 0.589, 1.045), m, rot=(R90, 0, 0), verts=18))
    s.add(B, box((0.012, 0.010, 0.030), (0.10, 0.585, 1.03), CHROME, bevel=0.0), cyl(0.012, 0.02, (0.10, 0.59, 1.045), CHROME, rot=(R90, 0, 0), verts=10))
    for i in range(3):
        x = 0.24 + i * 0.07
        s.add(B, tube([(x, 0.62, 1.05), (x, 0.54, 1.18), (x, 0.52, 1.24)], 0.008, CHROME, n=6), sphere(0.020, (x, 0.518, 1.252), [REDM, INK, INK][i], segs=10, rings=6))
    dx, dy, dz = -0.36, 0.70, 1.155
    s.add(B, sphere(0.050, (dx, dy, dz + 0.035), DUCK, scale=(0.85, 1.15, 0.75), segs=14, rings=8), sphere(0.031, (dx, dy + 0.030, dz + 0.088), DUCK, segs=12, rings=8), sphere(0.026, (dx, dy - 0.052, dz + 0.056), DUCK, scale=(0.7, 0.8, 0.55), segs=8, rings=6),
          box((0.026, 0.026, 0.010), (dx, dy + 0.064, dz + 0.083), BEAK, bevel=0.003, segments=1), sphere(0.005, (dx - 0.015, dy + 0.055, dz + 0.098), INK, segs=6, rings=4), sphere(0.005, (dx + 0.015, dy + 0.055, dz + 0.098), INK, segs=6, rings=4))
    s.add("SteeringWheel", steering(0, 0.41, 1.215, 0.165, 38.0))
    s.hinge["SteeringWheel"] = None
    s.add(B, *seat(0, -0.06, 1.12, 0.50, 0.50, SEAT, SEAT2, head=False), box((0.44, 0.42, 0.05), (0, -0.26, 1.02), DARK, bevel=0.01, segments=1))
    for sx in (-1, 1):
        s.add(B, box((0.05, 0.34, 0.03), (sx * 0.29, -0.24, 1.24), BLACK, bevel=0.012, segments=1), box((0.03, 0.05, 0.16), (sx * 0.29, -0.36, 1.15), DARK, bevel=0.0))
    s.seats = [(0, -0.26, 1.12)]
    s.dash = [0.60, 1.05]
    # what it runs on, strapped down behind
    y, z = -0.86, 1.235
    s.add(B, finish(spin([(0.0, -0.36), (0.07, -0.355), (0.135, -0.31), (0.15, -0.26), (0.15, 0.26), (0.135, 0.31), (0.07, 0.355), (0.0, 0.36)], GASM, axis="x", at=(0, y, z), steps=26, smooth=60)),
          cyl(0.028, 0.07, (0.385, y, z), BRASS_, rot=(0, R90, 0), verts=12), cyl(0.034, 0.02, (0.40, y, z + 0.05), REDM, verts=12), tube([(0.40, y, z), (0.47, y + 0.02, z - 0.02), (0.46, y + 0.12, z - 0.14), (0.40, y + 0.20, z - 0.20)], 0.012, BLACK, n=6))
    for x in (-0.18, 0.18):
        s.add(B, finish(spin([(0.1505, -0.02), (0.156, -0.02), (0.156, 0.02), (0.1505, 0.02)], DARK, axis="x", at=(x, y, z), steps=26)), box((0.05, 0.36, 0.05), (x, y, 1.075), DARK, bevel=0.006, segments=1))
    s.words_at(B, "NOT A PILLOW", (0, y - 0.1525, z), 0.038, WHITEM, "y", -1)
    # the cage: four posts, bars across the top (a fridge has been through one of them), lamps, the light that goes round
    for sx in (-1, 1):
        a, b, d, e = (sx * 0.47, 0.72, 1.06), (sx * 0.45, 0.42, 2.10), (sx * 0.45, -0.66, 2.12), (sx * 0.47, -0.66, 1.04)
        s.add(B, sweep([a, b, d, e], 0.055, 0.055, DARK, "Cage", bev=0.010))
        s.blocks += [((0.055, 1.09, 0.055), (sx * 0.46, 0.57, 1.58), DARK, (deg(106), 0, 0)), ((0.055, 1.10, 0.055), (sx * 0.45, -0.12, 2.11), DARK), ((0.055, 0.055, 1.08), (sx * 0.46, -0.66, 1.58), DARK)]
        s.add(B, box((0.13, 0.08, 0.11), (sx * 0.40, 0.49, 2.045), BLACK, bevel=0.02, segments=1), box((0.11, 0.012, 0.085), (sx * 0.40, 0.534, 2.045), HEAD, bevel=0.0), box((0.07, 0.03, 0.12), (sx * 0.455, -0.70, 1.22), BLACK, bevel=0.008, segments=1),
              box((0.055, 0.012, 0.09), (sx * 0.455, -0.718, 1.22), TAIL, bevel=0.0))
        s.blocks.append(((0.11, 0.06, 0.085), (sx * 0.40, 0.50, 2.045), HEAD))
    for y0 in (0.42, -0.66):
        s.add(B, box((0.88, 0.05, 0.05), (0, y0, 2.11), DARK, bevel=0.008, segments=1))
    for i in range(6):
        x = -0.32 + i * 0.128
        s.add(B, sweep([(x, 0.42, 2.115), (x + (0.02 if i == 3 else 0.0), -0.12, 2.120 - (0.055 if i == 3 else 0.0)), (x, -0.66, 2.115)], 0.028, 0.028, DARK, "Bar"))
    s.blocks.append(((0.74, 1.05, 0.02), (0, -0.12, 2.115), DARK))
    s.add(B, cyl(0.055, 0.03, (0.30, -0.66, 2.15), BLACK, verts=14), finish(spin([(0.0, 0.0), (0.048, 0.0), (0.046, 0.075), (0.030, 0.10), (0.0, 0.104)], MARK_A, axis="z", at=(0.30, -0.66, 2.163), steps=14)))
    s.blocks.append(((0.10, 0.10, 0.11), (0.30, -0.66, 2.21), MARK_A))
    s.words_at(B, "LAST ACCIDENT:\nEARLIER TODAY", (0, -0.692, 1.76), 0.070, INK, "y", -1)
    s.add(B, box((0.62, 0.012, 0.24), (0, -0.684, 1.76), WHITEM, bevel=0.0), box((0.90, 0.02, 0.02), (0, -0.672, 1.76), DARK, bevel=0.0))
    s.add(B, tube([(0.40, -0.70, 0.60), (0.40, -1.02, 0.42), (0.40, -1.18, 0.40)], 0.030, WORN, n=10))
    s.blocks += [((1.08, 0.60, 0.72), (0, -0.86, 0.70), s.paint), ((0.96, 0.72, 0.70), (0, -0.26, 0.66), s.paint), ((0.96, 0.60, 0.24), (0, 0.42, 0.40), DARK), ((1.0, 0.18, 0.62), (0, 0.69, 0.80), s.paint),
                 ((0.50, 0.46, 0.10), (0, -0.26, 1.08), SEAT), ((0.48, 0.12, 0.50), (0, -0.50, 1.35), SEAT, (0.22, 0, 0)), ((0.68, 0.28, 0.28), (0, -0.86, 1.235), GASM)]


def mast(s):
    """What goes up: the outer pair of rails (they lean), the inner pair, and the forks on their carriage."""
    y = 0.98
    o = []
    for sx in (-1, 1):
        x = sx * 0.36
        o += [finish(prism([(-0.055, -0.07), (0.055, -0.07), (0.055, -0.045), (-0.025, -0.045), (-0.025, 0.045), (0.055, 0.045), (0.055, 0.07), (-0.055, 0.07)] if sx < 0 else
                           [(-0.055, -0.07), (0.055, -0.07), (0.055, 0.07), (-0.055, 0.07), (-0.055, 0.045), (0.025, 0.045), (0.025, -0.045), (-0.055, -0.045)], "z", 0.08, 2.06, DARK, "Rail"), None, bevel=0.004, segments=1)]
        o[-1].location = (x, y, 0)
        # (the rams that lean it)
        o += [tube([(sx * 0.44, 0.74, 0.60), (sx * 0.42, 0.92, 0.66)], 0.022, ROD, n=10), box((0.05, 0.10, 0.10), (sx * 0.42, 0.92, 0.66), DARK, bevel=0.01, segments=1), box((0.10, 0.18, 0.12), (sx * 0.36, 0.88, 0.24), DARK, bevel=0.015, segments=1)]
        # (what pushes the inner ones up)
        o += [cyl(0.036, 0.98, (sx * 0.17, y - 0.02, 0.60), DARK, verts=14), cyl(0.042, 0.03, (sx * 0.17, y - 0.02, 1.095), WORN, verts=14)]
    o += [box((0.66, 0.03, 0.12), (0, y - 0.06, 1.98), DARK, bevel=0.008, segments=1), box((0.66, 0.05, 0.12), (0, y - 0.05, 0.16), DARK, bevel=0.008, segments=1), box((0.66, 0.03, 0.07), (0, y - 0.06, 1.18), DARK, bevel=0.008, segments=1)]
    s.add("Mast", *o)
    s.hinge["Mast"] = Vector((0, *MAST))
    s.words_at("Mast", "NO RIDING ON FORKS", (0, y - 0.0765, 1.98), 0.060, HAZARD, "y", -1)
    s.words_at("Mast", "(YOU WILL.)", (0, y - 0.0765, 1.18), 0.050, HAZARD, "y", -1)
    o = []
    for sx in (-1, 1):
        x = sx * 0.268
        o += [box((0.055, 0.10, 1.90), (x, y + 0.005, 1.06), IRON, bevel=0.006, segments=1), cyl(0.020, 0.95, (sx * 0.17, y - 0.02, 1.52), ROD, verts=12), cyl(0.045, 0.035, (sx * 0.17, y + 0.005, 1.94), WORN, rot=(0, R90, 0), verts=16),
              box((0.030, 0.006, 1.78), (sx * 0.17, y + 0.050, 1.06), TREADM, bevel=0.0)]
        for i in range(29):       # (a chain)
            o.append(box((0.040, 0.012, 0.030), (sx * 0.17, y + 0.052, 0.20 + i * 0.061), IRON, bevel=0.0))
    o += [box((0.50, 0.04, 0.09), (0, y - 0.02, 1.985), IRON, bevel=0.008, segments=1), box((0.50, 0.04, 0.08), (0, y - 0.02, 0.17), IRON, bevel=0.008, segments=1)]
    s.add("MastIn", *o)
    s.hinge["MastIn"] = Vector((0, y, 0.10))
    s.child["MastIn"] = "Mast"
    f0, f1 = REACHES
    o = []
    for z in (0.17, 0.56):
        o.append(box((1.04, 0.045, 0.10), (0, f0 - 0.035, z), DARK, bevel=0.010, segments=1))
    for sx in (-1, 1):
        o += [box((0.045, 0.05, 0.44), (sx * 0.17, f0 - 0.055, 0.365), DARK, bevel=0.0), cyl(0.040, 0.05, (sx * 0.225, y + 0.005, 0.26), WORN, rot=(0, R90, 0), verts=12), cyl(0.040, 0.05, (sx * 0.225, y + 0.005, 0.50), WORN, rot=(0, R90, 0), verts=12)]
        # a fork: down from the bar and out, thin at its end, its paint long gone
        z = FORKS
        blade = rounded([(f0, 0.62), (f0 + 0.045, 0.62), (f0 + 0.045, z), (f0 + 0.10, z), (f1 - 0.10, z - 0.012), (f1, z - 0.034), (f1 - 0.02, z - 0.045), (f0, z - 0.045)], 0.012, 2)
        o.append(finish(prism(blade, "x", *sorted((sx * 0.25, sx * 0.37)), WORN, "Fork"), None, bevel=0.006, segments=1))
        o.append(finish(prism([(f0, 0.623), (f0 + 0.045, 0.623), (f0 + 0.045, 0.30), (f0, 0.30)], "x", *sorted((sx * 0.246, sx * 0.374)), s.paint, "Shank"), None, bevel=0.006, segments=1))
        o.append(sweep([(sx * 0.50, f0 - 0.035, 0.56), (sx * 0.50, f0 - 0.035, 1.20), (0, f0 - 0.035, 1.20)], 0.035, 0.035, s.paint, "Rest"))
    for x in (-0.33, -0.165, 0.0, 0.165, 0.33):
        o.append(box((0.022, 0.022, 0.62), (x, f0 - 0.035, 0.89), s.paint, bevel=0.0))
    o += [box((0.40, 0.012, 0.16), (0, f0 - 0.012, 1.10), WHITEM, bevel=0.0)]
    s.add("Carriage", *o)
    s.words_at("Carriage", "MAX. LOAD:\n1 PIANO", (0, f0 - 0.0055, 1.10), 0.058, INK, "y", 1)
    s.hinge["Carriage"] = Vector((0, f0, FORKS))
    s.child["Carriage"] = "Mast"
    for sx in (-1, 1):
        s.blocks += [((0.11, 0.14, 1.98), (sx * 0.36, y, 1.07), DARK), ((0.12, 1.07, 0.04), (sx * 0.31, (f0 + f1) / 2, FORKS - 0.02), WORN), ((0.12, 0.045, 0.58), (sx * 0.31, f0 + 0.02, 0.33), s.paint)]
    s.blocks += [((1.0, 0.04, 0.10), (0, f0 - 0.035, 0.56), DARK), ((1.0, 0.03, 0.03), (0, f0 - 0.035, 1.20), s.paint)]


def forklift(s):
    torso(s)
    mast(s)
    for sx, sd in ((1, "R"), (-1, "L")):
        for t, y, r, w in (("F", s.yf, 0.32, 0.20), ("R", s.yr, 0.25, 0.16)):
            x = sx * (0.50 if t == "F" else 0.47)
            s.add("Wheel" + t + sd, wheel(r, x, y, "W", "steel", w, tyre=0.36, colour=WHITEM))
            s.hinge["Wheel" + t + sd] = None
            s.blocks.append(("obj", lambda r=r, x=x, y=y, sx=sx, w=w: spin([(0.0, -w / 2), (r, -w / 2), (r, w / 2), (r * 0.6, w / 2), (0.0, w * 0.3)], RUBBER, at=(x, y, r), sx=sx, steps=12)))
        s.add("Body", cyl(0.05, 0.30, (sx * 0.30, s.yf, 0.32), DARK, rot=(0, R90, 0), verts=10), cyl(0.04, 0.24, (sx * 0.30, s.yr, 0.25), DARK, rot=(0, R90, 0), verts=10))
    s.engine_at(-0.28, 0.72, 0.6, 0.5, 0.3)


BRASS_ = mat("Brass", "#C9A24B", 0.3, 0.9)
LIFT_MOVES = ["Mast", "MastIn", "Carriage"]

MACHINES = {
    "forklift": dict(make=forklift, L=2.4, W=1.24, H=2.15, wr=0.32, yf=0.55, yr=-0.72, belt=1.06, paint=PAINT, cab=[1.0, 2.15, 1.16, -0.03], pipes=[(0.40, -1.2, 0.40)],
                     notes=dict(moving=LIFT_MOVES + DIG_WHEELS + ["SteeringWheel"], movers=LIFT_MOVES, finish=[0.02, 0.50, 0.14, 0.0], wheel_names=DIG_WHEELS, radii=[0.32, 0.32, 0.25, 0.25], inside=["MoverDash", "RadioLcd", "DuckYellow", "DuckBeak"],
                                door=[-1.0, 0.1], doors=[], lift=dict(pivot=MAST, forks=FORKS, reach=REACHES, wide=0.40),
                                # (as it's parked: the cage, the mast, what's behind the forks, the forks)
                                boxes=[[0, 1.55, 0.12, 0.98, 1.15, 1.16, 0], [0, 1.07, -0.98, 0.84, 2.0, 0.18, 0], [0, 0.68, -1.12, 1.04, 1.10, 0.10, 0], [-0.31, 0.035, -1.67, 0.12, 0.045, 1.06, 0], [0.31, 0.035, -1.67, 0.12, 0.045, 1.06, 0]],
                                loose={"Carriage": [16.0, 180.0]})),
    "excavator": dict(make=excavator, L=3.9, W=2.72, H=2.85, wr=TR, yf=TY, yr=-TY, belt=1.0, paint=PAINT, cab=[2.48, 2.8, 3.1, 0.35], pipes=[(0.72, -0.95, 2.62)],
                      notes=dict(moving=DIG_MOVES + DIG_PANES + DIG_WHEELS, movers=DIG_MOVES, finish=[0.02, 0.50, 0.12, 0.0], hides=["Link"],
                                 inside=["MoverCabin", "MoverDash", "MoverCup", "MoverStar", "RadioLcd", "DigVest", "DigSoil", "RailPaper", "BigRed"],
                                 door=[-1.95, -0.4], doors=[["DoorFL"]], boxes=boxes_of_arm(),
                                 arm=dict(x=BX, pivot=B0, long=[L1, L2, L3], rest=list(REST), spin=SPIN, pins=PINS, track=[TX, TY, TZ, TR, LINKS]),
                                 loose={"DoorFL": [9.0, 30.0], "Bucket": [22.0, 300.0], "Link": [99.0, 20.0], "WheelFL": [99.0, 90.0], "WheelFR": [99.0, 90.0], "WheelRL": [99.0, 90.0], "WheelRR": [99.0, 90.0]})),
}


if __name__ == "__main__":
    only = [k for k in os.environ.get("ONLY", "").split(",") if k]
    for kind, k in MACHINES.items():
        if only and kind not in only:
            continue
        t = time.time()
        c = Machine(kind, k)
        c.build()
        save(kind, c.far(), c.notes())
        print("CAR %s took %.1f s" % (kind, time.time() - t))
