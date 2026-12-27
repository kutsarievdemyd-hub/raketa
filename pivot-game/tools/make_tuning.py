"""What BODGE & DODGE screw onto a car: wheels, wings, things for the bonnet, the back and the roof.
    cd pivot-game/tools; blender -b --python make_tuning.py
    cd ../godot; ONLY=tuning godot --headless --script ../tools/car_bake.gd      -> assets/cars/tuning.res
Every one of them is an object of its own, all in the same place. A wheel has its hub at the origin, looks out along +x, is 0.33 m
high and 0.22 m wide (tuning.gd makes it the size it has to be); a wing, a scoop, a crown stands on the origin.
What's in CarPaint2 on a wheel takes the colour one picks for the rims; CarPaint is the car's own."""
import math
import os
import random
import sys

import bpy
from mathutils import Matrix, Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from car_kit import (BLACK, BRAKE, CHROME, HUB, INK, IRON, PAINT, PAINT2, RUBBER, TRIM, beam, boolean, box, cyl, export, finish, join, kill, mat, prism, reset,  # noqa: E402
                     rounded, spin, text, tube)
from quick_kit import sphere  # noqa: E402

R90 = math.pi / 2
R, WIDE = 0.33, 0.22
H = WIDE / 2
BRASS = mat("TuneBrass", "#D9A534", 0.24, 0.95)
STEEL = mat("TuneSteel", "#AEB5BC", 0.32, 0.85)
CARBON = mat("TuneCarbon", "#1B1D21", 0.34, 0.2)
DOUGH = mat("TuneDough", "#D9A25C", 0.75)
CRUST = mat("TuneCrust", "#C98A45", 0.8)
CHEESE = mat("TuneCheese", "#F6C64A", 0.45)
CHEESE2 = mat("TuneCheese2", "#D79B28", 0.7)
SAUCE = mat("TuneSauce", "#B5301F", 0.5)
SALAMI = mat("TuneSalami", "#A8322A", 0.45)
OLIVE = mat("TuneOlive", "#2B2E22", 0.3)
BASIL = mat("TuneBasil", "#4E8B3A", 0.6)
REDP = mat("TuneRed", "#D8323C", 0.35)
YELL = mat("TuneYellow", "#FFC21E", 0.4)
BLUE = mat("TuneBlue", "#2E6FD8", 0.4)
GREEN = mat("TuneGreen", "#3C9A5B", 0.4)
SHARK = mat("TuneShark", "#6F8494", 0.4)
CLOTH = mat("TuneCloth", "#49A79C", 0.9)
DOTS = mat("TuneDots", "#F3EFE2", 0.9)
SPRINKLES = [mat("TuneSpr%d" % i, c, 0.4) for i, c in enumerate(("#F7E05A", "#5CC7E8", "#F4F1E8", "#7ED17A", "#E8463C"))]


def turned(pts, a):
    c, s = math.cos(a), math.sin(a)
    return [(y * c - z * s, y * s + z * c) for y, z in pts]


def tyre_and_barrel(tyre=0.22, wide=WIDE, colour=PAINT2, disc=True):
    """The rubber, the barrel, and what's behind the spokes. -> (parts, where the rim meets the rubber)"""
    h, ri, g = wide / 2, R * (1.0 - tyre), 0.010
    prof = [(ri, -h * 0.86), (ri + (R - ri) * 0.5, -h * 1.02), (R * 0.965, -h * 0.88), (R, -h * 0.66)]
    for k in (-0.34, 0.0, 0.34):
        prof += [(R, h * (k - 0.06)), (R - g, h * (k - 0.045)), (R - g, h * (k + 0.045)), (R, h * (k + 0.06))]
    prof += [(R, h * 0.66), (R * 0.965, h * 0.88), (ri + (R - ri) * 0.5, h * 1.02), (ri, h * 0.86)]
    o = [spin(prof, RUBBER, steps=40, smooth=40),
         spin([(ri * 0.985, -h * 0.8), (ri * 0.92, -h * 0.6), (ri * 0.92, h * 0.55), (ri * 0.955, h * 0.88), (ri * 1.012, h * 0.93), (ri * 1.012, h * 0.8)], colour, steps=40)]
    if disc:
        o += [spin([(ri * 0.92, -h * 0.3), (0.0, -h * 0.3)], BLACK, steps=24), spin([(ri * 0.7, -h * 0.16), (ri * 0.7, h * 0.02), (ri * 0.2, h * 0.02)], STEEL, steps=32),
              box((wide * 0.24, ri * 0.52, ri * 0.24), (h * 0.02, 0.0, ri * 0.6), BRAKE, bevel=0.012)]
    return o, ri


def blade(rows, a, material, bevel=0.006):
    """A spoke along the angle `a`: rows of (how far out, half its width, back x, front x, turned on by)."""
    verts = []
    for r, w, x0, x1, off in rows:
        c, s = math.cos(a + off), math.sin(a + off)
        for e in (-1, 1):
            for x, k in ((x0, 1.0), (x1, 0.74)):
                verts.append((x, c * r - s * w * e * k, s * r + c * w * e * k))
    faces = [(0, 1, 3, 2)]
    n = len(rows)
    for i in range(n - 1):
        b, t = 4 * i, 4 * i + 4
        faces += [(b, t, t + 1, b + 1), (b + 2, b + 3, t + 3, t + 2), (b + 1, t + 1, t + 3, b + 3), (b, b + 2, t + 2, t)]
    e = 4 * (n - 1)
    faces.append((e, e + 2, e + 3, e + 1))
    me = bpy.data.meshes.new("Blade")
    me.from_pydata(verts, [], faces)
    o = bpy.data.objects.new("Blade", me)
    bpy.context.collection.objects.link(o)
    import bmesh
    bm = bmesh.new()
    bm.from_mesh(me)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    bm.to_mesh(me)
    bm.free()
    return finish(o, material, bevel=bevel, segments=2)


def bolts(n, r, x, size=0.008, material=CHROME, a0=0.3):
    return [cyl(size, 0.014, (x, math.cos(2 * math.pi * i / n + a0) * r, math.sin(2 * math.pi * i / n + a0) * r), material, rot=(0, R90, 0), verts=6) for i in range(n)]


# ------------------------------------------------------------------ wheels

def rim_five():
    o, ri = tyre_and_barrel(0.2)
    for i in range(5):
        a = 2 * math.pi * i / 5 + R90
        for e in (-1, 1):      # (split down the middle, each half with a waist)
            o.append(blade([(0.035, 0.026, 0.03, 0.062, e * 0.30), (ri * 0.45, 0.016, 0.022, 0.066, e * 0.165), (ri * 0.8, 0.018, 0.03, 0.082, e * 0.15), (ri * 0.965, 0.030, 0.035, 0.092, e * 0.16)], a, PAINT2))
    o += [spin([(0.062, 0.02), (0.06, 0.066), (0.036, 0.074), (0.034, 0.088), (0.0, 0.092)], PAINT2, steps=28), spin([(0.03, 0.08), (0.026, 0.095), (0.0, 0.098)], CHROME, steps=20)] + bolts(5, 0.047, 0.073)
    return o


def rim_multi():
    o, ri = tyre_and_barrel(0.17)
    for i in range(10):
        a = 2 * math.pi * i / 10 + 0.1
        o.append(blade([(0.04, 0.012, 0.03, 0.070, 0.0), (ri * 0.5, 0.0085, 0.03, 0.076, 0.0)], a, PAINT2, 0.003))
        for e in (-1, 1):
            o.append(blade([(ri * 0.46, 0.0085, 0.03, 0.075, 0.0), (ri * 0.975, 0.0085, 0.045, 0.096, e * 0.13)], a, PAINT2, 0.003))
    o += [spin([(0.056, 0.02), (0.054, 0.072), (0.03, 0.08), (0.0, 0.082)], PAINT2, steps=28), spin([(0.024, 0.07), (0.021, 0.09), (0.0, 0.093)], CARBON, steps=20)] + bolts(5, 0.041, 0.078)
    return o


def rim_star():
    o, ri = tyre_and_barrel(0.2)
    pts = []
    for i in range(10):
        r = ri * (0.965 if i % 2 == 0 else 0.43)
        a = 2 * math.pi * i / 10 + R90
        pts.append((r * math.cos(a), r * math.sin(a)))
    o.append(finish(prism(pts, "x", 0.045, 0.080, PAINT2, "Star"), PAINT2, bevel=0.010, segments=2))
    o.append(finish(prism([(y * 0.52, z * 0.52) for y, z in pts], "x", 0.075, 0.096, CHROME, "Star2"), CHROME, bevel=0.007, segments=2))
    o.append(spin([(ri * 0.95, 0.02), (ri * 0.9, 0.034), (0.0, 0.034)], CARBON, steps=32))
    return o


def rim_dish():
    o, ri = tyre_and_barrel(0.2, disc=False)
    o += [spin([(ri * 1.0, 0.100), (ri * 0.955, 0.104), (ri * 0.90, 0.060), (ri * 0.80, -0.020), (ri * 0.70, -0.034)], CHROME, steps=48, smooth=30),
          spin([(ri * 0.72, -0.036), (ri * 0.70, -0.022), (ri * 0.60, -0.018), (ri * 0.42, 0.006), (ri * 0.30, 0.008), (ri * 0.27, 0.030), (0.0, 0.034)], PAINT2, steps=48, smooth=30)]
    o += bolts(16, ri * 0.755, -0.024, 0.007) + bolts(5, ri * 0.35, 0.010, 0.010)
    for i in range(8):
        a = 2 * math.pi * i / 8
        o.append(cyl(0.017, 0.012, (-0.004, math.cos(a) * ri * 0.53, math.sin(a) * ri * 0.53), BLACK, rot=(0, R90, 0), verts=14))
    return o


def rim_wire():
    o, ri = tyre_and_barrel(0.24, colour=CHROME)
    for i in range(22):
        for lay, (x, e) in enumerate(((0.080, 1), (0.080, -1), (0.030, 1), (0.030, -1))):
            a = 2 * math.pi * (i + lay * 0.25) / 22
            b = a + e * 0.42
            o.append(beam((0.074 if lay < 2 else 0.05, math.cos(a) * 0.045, math.sin(a) * 0.045), (x, math.cos(b) * ri * 0.94, math.sin(b) * ri * 0.94), 0.0042, PAINT2))
    o += [spin([(0.052, 0.0), (0.05, 0.078), (0.034, 0.088), (0.03, 0.104), (0.0, 0.112)], PAINT2, steps=28)]
    for i in range(3):         # the thing you hit with a hammer
        a = 2 * math.pi * i / 3 + 0.5
        o.append(blade([(0.012, 0.016, 0.098, 0.112, 0.0), (0.066, 0.011, 0.090, 0.108, 0.1)], a, CHROME, 0.003))
    return o


def rim_turbine():
    o, ri = tyre_and_barrel(0.17)
    for i in range(15):
        a = 2 * math.pi * i / 15
        o.append(blade([(0.052, 0.012, 0.030, 0.074, 0.0), (ri * 0.4, 0.014, 0.030, 0.080, 0.10), (ri * 0.68, 0.017, 0.032, 0.088, 0.26), (ri * 0.975, 0.020, 0.040, 0.096, 0.48)], a, PAINT2, 0.004))
    o += [spin([(0.064, 0.02), (0.062, 0.078), (0.045, 0.098), (0.02, 0.116), (0.0, 0.120)], PAINT2, steps=30, smooth=60), spin([(ri * 0.9, 0.018), (0.0, 0.018)], CARBON, steps=32)]
    return o


def rim_pizza():
    rnd = random.Random(8)
    o, ri = tyre_and_barrel(0.2, colour=STEEL, disc=False)
    r0 = ri * 0.965
    o += [spin([(r0, 0.03), (r0 * 1.0, 0.075), (r0 * 0.975, 0.097), (r0 * 0.92, 0.103), (r0 * 0.875, 0.094), (r0 * 0.86, 0.080), (0.0, 0.080)], CRUST, steps=44, smooth=60)]
    n = 44
    pts = [((r0 * 0.835 + 0.007 * math.sin(i * 1.9) + 0.004 * math.sin(i * 4.3)) * math.cos(2 * math.pi * i / n), (r0 * 0.835 + 0.007 * math.sin(i * 1.9) + 0.004 * math.sin(i * 4.3)) * math.sin(2 * math.pi * i / n)) for i in range(n)]
    o.append(spin([(r0 * 0.88, 0.078), (r0 * 0.87, 0.084), (0.0, 0.084)], SAUCE, steps=40))
    o.append(finish(prism(pts, "x", 0.080, 0.090, CHEESE, "Cheese"), CHEESE, bevel=0.003, segments=2))
    for i in range(8):         # cut in eight, and nobody's taken a slice yet
        a = 2 * math.pi * i / 8 + 0.2
        o.append(box((0.004, r0 * 0.87, 0.0045), (0.0895, math.cos(a) * r0 * 0.435, math.sin(a) * r0 * 0.435), SAUCE, bevel=0.0, rot=(a, 0, 0)))
    for i in range(8):
        a = 2 * math.pi * (i + 0.5) / 8 + 0.2 + rnd.uniform(-0.08, 0.08)
        for r in ((0.66, 0.30) if i % 2 else (0.58,)):
            y, z = math.cos(a) * r0 * r, math.sin(a) * r0 * r
            o += [spin([(0.026, 0.088), (0.0255, 0.0945), (0.021, 0.0955), (0.0, 0.0935)], SALAMI, at=(0, y, z), steps=18)]
        b = a + 0.30
        y, z = math.cos(b) * r0 * 0.72, math.sin(b) * r0 * 0.72
        if i % 2:
            o.append(tube([(0.093, y + 0.010 * math.cos(k), z + 0.010 * math.sin(k)) for k in [j * math.pi / 5 for j in range(10)]], 0.0045, OLIVE, n=6, closed=True))
        else:
            o.append(box((0.004, 0.030, 0.016), (0.093, y, z), BASIL, bevel=0.0018, rot=(b * 2.0, 0.12, 0), segments=1))
    return o


def rim_doughnut(hub=True):
    rnd = random.Random(3)
    rc, rr = 0.225, 0.105
    ring = [(rc + rr * math.cos(t), H * 0.98 * math.sin(t)) for t in [2 * math.pi * i / 20 for i in range(21)]]
    o = [spin(ring, DOUGH, steps=48, smooth=80)]
    # the icing: over the side one sees, with a wavy edge
    n, m = 72, 9
    verts, faces = [], []
    for i in range(n):
        a = 2 * math.pi * i / n
        out = 0.10 + 0.13 * math.sin(a * 7.0 + 0.6) + 0.07 * math.sin(a * 11.0)
        inn = 0.05 + 0.10 * math.sin(a * 5.0 + 2.0)
        for j in range(m):
            t = (math.pi - inn) + ((out) - (math.pi - inn)) * j / (m - 1)
            k = 1.0 + (0.055 if 0 < j < m - 1 else 0.004)
            verts.append((H * 0.98 * k * math.sin(t), (rc + rr * k * math.cos(t)) * math.cos(a), (rc + rr * k * math.cos(t)) * math.sin(a)))
    for i in range(n):
        for j in range(m - 1):
            q = (i * m + j, ((i + 1) % n) * m + j, ((i + 1) % n) * m + j + 1, i * m + j + 1)
            faces.append(q)
    me = bpy.data.meshes.new("Icing")
    me.from_pydata(verts, [], faces)
    ic = bpy.data.objects.new("Icing", me)
    bpy.context.collection.objects.link(ic)
    for p in me.polygons:
        p.use_smooth = True
    ic.data.materials.append(PAINT2)
    me.update()
    if sum(p.normal.x for p in me.polygons) < 0:
        me.flip_normals()
    o.append(ic)
    for i in range(46):
        a, t = rnd.uniform(0, 2 * math.pi), rnd.uniform(0.62, 2.5)
        c = Vector((H * 1.04 * math.sin(t) + 0.001, (rc + rr * 1.06 * math.cos(t)) * math.cos(a), (rc + rr * 1.06 * math.cos(t)) * math.sin(a)))
        nx = Vector((math.sin(t) / H, math.cos(t) * math.cos(a) / rr, math.cos(t) * math.sin(a) / rr)).normalized()
        d = nx.cross(Vector((rnd.uniform(-1, 1), rnd.uniform(-1, 1), rnd.uniform(-1, 1)))).normalized() * 0.011
        o.append(tube([tuple(c - d), tuple(c + d)], 0.0042, SPRINKLES[i % 5], n=6))
    if hub:
        o += [spin([(0.125, -0.06), (0.125, 0.0), (0.0, 0.0)], BLACK, steps=24), spin([(0.05, 0.0), (0.045, 0.02), (0.0, 0.024)], CHROME, steps=20)]
    return o


def rim_cheese():
    rnd = random.Random(12)
    rim = finish(cyl(R, WIDE * 0.96, (0, 0, 0), PAINT2, rot=(0, R90, 0), verts=48), PAINT2, bevel=0.018, segments=2)
    o = [rim, spin([(R - 0.030, H * 0.9), (R - 0.034, H * 0.985), (0.0, H * 0.985)], CHEESE, steps=48)]
    spots = []
    while len(spots) < 15:
        r, a, s = rnd.uniform(0.05, 0.27), rnd.uniform(0, 2 * math.pi), rnd.uniform(0.013, 0.040)
        y, z = r * math.cos(a), r * math.sin(a)
        if r + s < 0.285 and all(math.hypot(y - q[0], z - q[1]) > s + q[2] + 0.008 for q in spots):
            spots.append((y, z, s))
            o.append(spin([(s, H * 0.992), (s * 0.9, H * 1.0), (s * 0.55, H * 0.994), (0.0, H * 0.99)], CHEESE2, at=(0, y, z), steps=18))
    o.append(text_on("GOUDA GRIP", 0.036, H * 1.0, REDP, 0.0))
    return o


def text_on(s, size, x, material, z):
    t = text(s, (0, 0, 0), size, material, rot=(0, 0, 0), extrude=0.001)
    t.matrix_world = Matrix.Translation((x, 0, z)) @ Matrix(((0, 0, 1, 0), (1, 0, 0, 0), (0, 1, 0, 0), (0, 0, 0, 1)))
    return t


def rim_monster():
    o, ri = tyre_and_barrel(0.42, 0.30, disc=False)
    for i in range(20):
        a = 2 * math.pi * i / 20
        for e in (-1, 1):
            b = a + (0.157 if e > 0 else 0.0)
            o.append(box((0.125, 0.050, 0.040), (e * 0.068, math.cos(b) * R * 1.0, math.sin(b) * R * 1.0), RUBBER, bevel=0.008, segments=1, rot=(b + R90, 0, 0)))
            o.append(box((0.030, 0.036, 0.060), (e * 0.146, math.cos(b) * R * 0.93, math.sin(b) * R * 0.93), RUBBER, bevel=0.006, segments=1, rot=(b + R90, 0, 0)))
    o += [spin([(ri, 0.120), (ri * 0.92, 0.126), (ri * 0.80, 0.030), (ri * 0.52, 0.020), (ri * 0.44, 0.062), (ri * 0.2, 0.070), (0.0, 0.074)], PAINT2, steps=40, smooth=30)]
    o += bolts(10, ri * 0.90, 0.118, 0.007) + bolts(6, ri * 0.33, 0.070, 0.009)
    for i in range(6):
        a = 2 * math.pi * i / 6
        o.append(cyl(0.020, 0.010, (0.024, math.cos(a) * ri * 0.66, math.sin(a) * ri * 0.66), BLACK, rot=(0, R90, 0), verts=14))
    return o


# ------------------------------------------------------------------ at the back

def foil(y, z, chord, half, material, lift=0.0, thick=0.022):
    """A wing's board, right across: its section is (y, z), thick in front."""
    pts = [(0.5, 0.0), (0.42, 0.6), (0.2, 1.0), (-0.15, 0.75), (-0.5, 0.12), (-0.5, -0.05), (-0.1, -0.35), (0.3, -0.5), (0.46, -0.35)]
    c, s = math.cos(lift), math.sin(lift)
    q = []
    for u, v in pts:
        a, b = u * chord, v * thick
        q.append((y + a * c - b * s, z - a * s + b * c))
    return finish(prism(q, "x", -half, half, material, "Foil"), material, bevel=0.004, segments=2)


def wing_lip():
    pts = [(0.15, -0.06), (0.15, 0.004), (0.06, 0.018), (-0.02, 0.060), (-0.085, 0.098), (-0.100, 0.092), (-0.095, -0.06)]
    return [finish(prism(pts, "x", -0.72, 0.72, PAINT, "Lip"), PAINT, bevel=0.010, segments=2)]


def wing_gt():
    o = [foil(-0.02, 0.36, 0.30, 0.78, CARBON, 0.14, 0.034), foil(-0.17, 0.435, 0.12, 0.78, CARBON, 0.42, 0.018)]
    for e in (-1, 1):
        pl = rounded([(0.18, 0.26), (0.18, 0.40), (-0.10, 0.52), (-0.25, 0.52), (-0.25, 0.30), (-0.12, 0.26)], 0.03)
        o.append(finish(prism(pl, "x", e * 0.785 - 0.008, e * 0.785 + 0.008, PAINT, "End"), PAINT, bevel=0.003, segments=1))
        neck = [(0.17, -0.08), (0.17, 0.02), (0.13, 0.10), (0.105, 0.30), (0.06, 0.385), (0.0, 0.392), (0.0, 0.372), (0.045, 0.345), (0.06, 0.28), (0.07, 0.10), (0.06, 0.02), (0.06, -0.08)]
        o.append(finish(prism(neck, "x", e * 0.46 - 0.008, e * 0.46 + 0.008, STEEL, "Neck"), STEEL, bevel=0.002, segments=1))
        o.append(box((0.10, 0.17, 0.014), (e * 0.46, 0.115, 0.004), STEEL, bevel=0.004, segments=1))
    return o


def wing_board():
    """Somebody's ironing board, legs, cover and all. The iron's still on it."""
    n = 14
    pts = [(-0.76, -0.17), (0.40, -0.17)] + [(0.40 + 0.38 * math.sin(R90 * i / n), -0.17 * math.cos(R90 * i / n) ** 0.8) for i in range(1, n)] + [(0.785, 0.0)]
    pts += [(x, -y) for x, y in reversed(pts[:-1])]
    top = prism([(x, y) for x, y in pts], "z", 0.40, 0.432, CLOTH, "Board")
    o = [finish(top, CLOTH, bevel=0.012, segments=2)]
    rnd = random.Random(5)
    for i in range(34):
        x, y = -0.72 + (i % 17) * 0.088 + (0.044 if i >= 17 else 0.0), (-0.075 if i < 17 else 0.075) + rnd.uniform(-0.01, 0.01)
        if x < 0.60:
            o.append(cyl(0.013, 0.004, (x, y, 0.4328), DOTS, verts=10))
    for e in (-1, 1):
        o += [tube([(-0.52, 0.10 * e, -0.06), (0.36, 0.10 * e, 0.40)], 0.011, STEEL, n=8), tube([(0.52, 0.07 * e, -0.06), (-0.36, 0.07 * e, 0.40)], 0.011, STEEL, n=8)]
    o += [tube([(-0.52, -0.13, -0.03), (-0.52, 0.13, -0.03)], 0.012, STEEL, n=8), tube([(0.52, -0.13, -0.03), (0.52, 0.13, -0.03)], 0.012, STEEL, n=8)]
    sole = [(-0.12, -0.055), (0.03, -0.058), (0.09, -0.035), (0.125, 0.0), (0.09, 0.035), (0.03, 0.058), (-0.12, 0.055)]
    at = -0.42
    o += [finish(prism([(at + x, y) for x, y in sole], "z", 0.434, 0.446, CHROME, "Sole"), CHROME, bevel=0.002, segments=1),
          finish(prism([(at + x * 0.92, y * 0.9) for x, y in sole], "z", 0.446, 0.486, REDP, "Iron"), REDP, bevel=0.012, segments=2),
          tube([(at - 0.095, 0, 0.480), (at - 0.095, 0, 0.545), (at + 0.03, 0, 0.560), (at + 0.055, 0, 0.485)], 0.014, INK, n=8), cyl(0.012, 0.012, (at + 0.01, 0, 0.492), CHROME, verts=12)]
    return o


def wing_double():
    o = [foil(0.0, 0.30, 0.34, 0.86, PAINT, 0.10, 0.036), foil(-0.05, 0.68, 0.36, 0.86, PAINT, 0.20, 0.036), foil(-0.24, 0.79, 0.14, 0.86, PAINT2, 0.5, 0.02)]
    for e in (-1, 1):
        pl = rounded([(0.22, 0.22), (0.20, 0.70), (0.08, 0.84), (-0.33, 0.88), (-0.33, 0.36), (-0.20, 0.22)], 0.04)
        o.append(finish(prism(pl, "x", e * 0.868 - 0.009, e * 0.868 + 0.009, PAINT2, "End"), PAINT2, bevel=0.003, segments=1))
        o.append(finish(prism([(0.14, -0.10), (0.10, 0.30), (-0.10, 0.30), (-0.03, -0.10)], "x", e * 0.42 - 0.012, e * 0.42 + 0.012, STEEL, "Post"), STEEL, bevel=0.003, segments=1))
        o.append(finish(prism([(0.07, 0.30), (0.03, 0.69), (-0.10, 0.69), (-0.08, 0.30)], "x", e * 0.42 - 0.009, e * 0.42 + 0.009, STEEL, "Post2"), STEEL, bevel=0.003, segments=1))
        t = text("FM", (0, 0, 0), 0.26, REDP, extrude=0.002)
        t.matrix_world = Matrix.Translation((e * 0.880, -0.05, 0.56)) @ Matrix(((0, 0, e, 0), (e, 0, 0, 0), (0, 1, 0, 0), (0, 0, 0, 1)))
        o.append(t)
    return o


def pipes():
    o = []
    for e in (-1, 1):
        for k, r in ((0, 0.058), (1, 0.058)):
            x = e * (0.12 + k * 0.135)
            o += [spin([(r * 0.86, -0.16), (r * 0.86, 0.10), (r, 0.12), (r, 0.0), (r * 1.10, -0.13), (r * 1.10, -0.165), (r * 0.94, -0.17), (r * 0.86, -0.16)], CHROME, axis="y", at=(x, 0, 0), steps=24, smooth=40),
                  spin([(r * 0.87, -0.02), (0.0, -0.02)], BLACK, axis="y", at=(x, 0, 0), steps=18)]
        o.append(box((0.30, 0.03, 0.02), (e * 0.19, 0.05, 0.062), IRON, bevel=0.004, segments=1))
    return o


# ------------------------------------------------------------------ on the bonnet

def scoop():
    pts = [(-0.34, -0.05), (-0.34, 0.004), (-0.22, 0.045), (0.02, 0.105), (0.17, 0.118), (0.23, 0.095), (0.215, 0.030), (0.215, -0.05)]
    a = finish(prism(pts, "x", -0.24, 0.24, PAINT, "Scoop"), PAINT, bevel=0.022, segments=3)
    return [a, box((0.40, 0.03, 0.056), (0, 0.214, 0.062), BLACK, bevel=0.012, segments=2)] + [box((0.40, 0.012, 0.006), (0, 0.232, 0.045 + 0.017 * i), STEEL, bevel=0.0) for i in range(3)]


def blower():
    """It doesn't have to be connected to anything."""
    o = [box((0.42, 0.52, 0.10), (0, 0.0, 0.0), IRON, bevel=0.01, segments=1), box((0.34, 0.46, 0.15), (0, -0.01, 0.12), STEEL, bevel=0.035, segments=3)]
    for i in range(9):
        o.append(box((0.352, 0.014, 0.11), (0, -0.19 + i * 0.045, 0.125), STEEL, bevel=0.003, segments=1))
    o += [box((0.36, 0.34, 0.03), (0, -0.01, 0.210), IRON, bevel=0.004, segments=1)]
    # the hat on top, with three red flaps
    hat = [(-0.17, 0.222), (-0.17, 0.30), (-0.05, 0.36), (0.16, 0.37), (0.205, 0.35), (0.205, 0.245), (0.14, 0.222)]
    o.append(finish(prism(hat, "x", -0.20, 0.20, CHROME, "Hat"), CHROME, bevel=0.014, segments=2))
    o.append(box((0.36, 0.02, 0.098), (0, 0.200, 0.298), BLACK, bevel=0.006, segments=1))
    for i in range(3):
        o.append(cyl(0.050, 0.008, (-0.112 + i * 0.112, 0.214, 0.298), REDP, rot=(R90 - 0.5, 0, 0), verts=22))
    o.append(cyl(0.006, 0.36, (0, 0.215, 0.298), CHROME, rot=(0, R90, 0), verts=8))
    # the belt
    for x, z, r in ((0.0, 0.12, 0.062), (0.07, 0.0, 0.05)):
        o += [cyl(r, 0.05, (x, 0.285, z), IRON, rot=(R90, 0, 0), verts=22), cyl(r * 0.6, 0.056, (x, 0.286, z), CHROME, rot=(R90, 0, 0), verts=16)]
    o.append(tube([(-0.063, 0.285, 0.125), (-0.03, 0.285, 0.18), (0.04, 0.285, 0.172), (0.068, 0.285, 0.115), (0.123, 0.285, -0.01), (0.09, 0.285, -0.05), (0.03, 0.285, -0.035)], 0.008, RUBBER, n=6, closed=True))
    for e in (-1, 1):          # the headers
        for i in range(4):
            y = -0.19 + i * 0.12
            o.append(tube([(e * 0.17, y, 0.02), (e * 0.27, y, 0.055), (e * 0.33, y - 0.03, 0.12), (e * 0.36, y - 0.08, 0.20)], 0.020, CHROME, n=10))
    return o


# ------------------------------------------------------------------ on the roof

def key():
    """What makes it go."""
    o = [cyl(0.045, 0.34, (0, 0, 0.13), BRASS, verts=20), cyl(0.075, 0.05, (0, 0, 0.0), BRASS, verts=24, bevel=0.01), cyl(0.085, 0.10, (0, 0, 0.33), BRASS, verts=24, bevel=0.02)]
    for e in (-1, 1):
        loop = [(e * (0.20 + 0.155 * math.cos(t)), 0.0, 0.40 + 0.175 * math.sin(t)) for t in [2 * math.pi * i / 22 for i in range(22)]]
        o.append(tube(loop, 0.040, BRASS, n=10, closed=True))
    return o


def fin():
    pts = [(0.42, -0.06), (0.40, 0.02), (0.22, 0.24), (0.02, 0.44), (-0.16, 0.54), (-0.22, 0.535), (-0.18, 0.44), (-0.17, 0.33), (-0.125, 0.30), (-0.165, 0.26), (-0.17, 0.14), (-0.14, 0.02), (-0.14, -0.06)]
    a = prism(pts, "x", -0.05, 0.05, SHARK, "Fin")
    # (thin at the top and at the back)
    for v in a.data.vertices:
        v.co.x *= max(0.18, 1.0 - max(v.co.z, 0.0) / 0.62) * (0.45 if v.co.y < -0.1 else 1.0)
    return [finish(a, SHARK, bevel=0.016, segments=3), spin([(0.0, 0.0), (0.10, 0.0), (0.09, 0.02), (0.0, 0.022)], SHARK, axis="z", at=(0.0, 0.12, 0.0), steps=20)]


def beanie():
    o = []
    cols = (REDP, YELL, BLUE, GREEN)
    n = 48
    for s in range(8):
        verts, faces = [], []
        for i in range(n // 8 + 1):
            a = 2 * math.pi * (s / 8 + i / n)
            for j in range(9):
                t = R90 * j / 8
                verts.append((0.40 * math.cos(t) * math.cos(a), 0.40 * math.cos(t) * math.sin(a), 0.34 * math.sin(t)))
        for i in range(n // 8):
            for j in range(8):
                b, c = i * 9 + j, (i + 1) * 9 + j
                faces.append((b, c, c + 1, b + 1) if j < 7 else (b, c, b + 1))
        me = bpy.data.meshes.new("Cap")
        me.from_pydata(verts, [], faces)
        q = bpy.data.objects.new("Cap", me)
        bpy.context.collection.objects.link(q)
        me.materials.append(cols[s % 4])
        for p in me.polygons:
            p.use_smooth = True
        o.append(q)
    o += [spin([(0.405, -0.03), (0.418, 0.0), (0.405, 0.035), (0.385, 0.035), (0.385, -0.03)], REDP, axis="z", steps=48, smooth=60), cyl(0.012, 0.16, (0, 0, 0.41), STEEL, verts=10), sphere(0.035, (0, 0, 0.345), YELL, segs=14, rings=8)]
    return o


def ball():
    """A mirror ball on a stick: little flat mirrors, a hair apart, on something dark."""
    o = [sphere(0.262, (0, 0, 0.36), CARBON, segs=20, rings=12), cyl(0.03, 0.16, (0, 0, 0.05), STEEL, verts=12), cyl(0.13, 0.03, (0, 0, 0.0), STEEL, verts=20, bevel=0.006)]
    verts, faces = [], []
    rows = 13
    for j in range(rows):
        t0, t1 = math.pi * (j + 0.06) / rows, math.pi * (j + 0.94) / rows
        n = max(5, int(round(26 * math.sin((t0 + t1) / 2))))
        for i in range(n):
            a0, a1 = 2 * math.pi * (i + 0.05 + 0.5 * (j % 2)) / n, 2 * math.pi * (i + 0.95 + 0.5 * (j % 2)) / n
            b = len(verts)
            verts += [(0.275 * math.sin(t) * math.cos(a), 0.275 * math.sin(t) * math.sin(a), 0.36 + 0.275 * math.cos(t)) for t, a in ((t0, a0), (t1, a0), (t1, a1), (t0, a1))]
            faces.append((b, b + 1, b + 2, b + 3))
    me = bpy.data.meshes.new("Mirrors")
    me.from_pydata(verts, [], faces)
    q = bpy.data.objects.new("Mirrors", me)
    bpy.context.collection.objects.link(q)
    me.materials.append(mat("TuneMirror", "#DDE6EC", 0.05, 1.0))
    return o + [q]


def blades():
    o = [sphere(0.036, (0, 0, 0.0), REDP, segs=14, rings=8)]
    for e in (0, 1):
        q = box((0.36, 0.085, 0.014), (0.20, 0, 0), YELL, bevel=0.006, segments=2, rot=(0.42, 0, 0))
        q.matrix_world = Matrix.Rotation(math.pi * e, 4, "Z") @ q.matrix_world
        o.append(q)
    return o


def crown():
    n = 64
    verts, faces = [], []
    for i in range(n):
        a = 2 * math.pi * i / n
        k = abs(((i % 8) / 4.0) - 1.0)       # a point every eighth of the way round
        for r, z in ((0.33, -0.03), (0.36, 0.17 + 0.21 * k), (0.345, 0.165 + 0.21 * k), (0.315, -0.03)):
            verts.append((r * math.cos(a), r * math.sin(a), z))
    for i in range(n):
        for j in range(4):
            faces.append((i * 4 + j, ((i + 1) % n) * 4 + j, ((i + 1) % n) * 4 + (j + 1) % 4, i * 4 + (j + 1) % 4))
    me = bpy.data.meshes.new("Crown")
    me.from_pydata(verts, [], faces)
    q = bpy.data.objects.new("Crown", me)
    bpy.context.collection.objects.link(q)
    o = [finish(q, BRASS), spin([(0.325, -0.035), (0.352, -0.03), (0.358, 0.02), (0.338, 0.032)], BRASS, axis="z", steps=48), sphere(0.30, (0, 0, 0.02), REDP, scale=(1, 1, 0.72), segs=28, rings=12)]
    for i in range(8):
        a = 2 * math.pi * (i * 8) / n
        o += [sphere(0.030, (0.362 * math.cos(a), 0.362 * math.sin(a), 0.395), BRASS, segs=12, rings=8), sphere(0.026, (0.346 * math.cos(a), 0.346 * math.sin(a), 0.115), (REDP, BLUE, GREEN)[i % 3], segs=10, rings=6)]
    return o


ALL = {"RimFive": rim_five, "RimMulti": rim_multi, "RimStar": rim_star, "RimDish": rim_dish, "RimWire": rim_wire, "RimTurbine": rim_turbine, "RimPizza": rim_pizza, "RimDoughnut": rim_doughnut,
       "RimCheese": rim_cheese, "RimMonster": rim_monster, "WingLip": wing_lip, "WingGT": wing_gt, "WingBoard": wing_board, "WingDouble": wing_double, "Pipes": pipes, "Scoop": scoop, "Blower": blower,
       "Doughnut": lambda: rim_doughnut(False), "Ball": ball, "Key": key, "Fin": fin, "Beanie": beanie, "Blades": blades, "Crown": crown}


def main():
    reset()
    made = []
    for n, f in ALL.items():
        q = join(f(), n, origin=(0, 0, 0))
        made.append(q)
        print("TUNE %-12s %6d triangles" % (n, sum(len(p.vertices) - 2 for p in q.data.polygons)))
        q.hide_set(True)
    for q in made:
        q.hide_set(False)
    out = os.path.join(os.path.dirname(os.path.abspath(__file__)), "car_raw")
    os.makedirs(out, exist_ok=True)
    export(os.path.join(out, "tuning.glb"))


if __name__ == "__main__":
    main()
