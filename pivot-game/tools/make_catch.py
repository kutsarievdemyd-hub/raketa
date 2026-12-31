"""What bites off the end of Barnacle Row (fishing.gd): a cod, a swordfish, a boot, a lobster pot, a treasure chest, an anchor.

    blender -b --python pivot-game/tools/make_catch.py          (ONLY=cod,old_boot ... for some of them)
Model front is Blender +Y (Godot -Z), the ground is at z = 0.
"""
import math
import os
import sys

import bpy

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from make_farm import beam_  # noqa: E402
from make_models import INK, WHITE, box, cyl, export, finish, mat, reset, sphere, torus  # noqa: E402
from make_rooms import IRON, OAK, OAK_D, R90, STEEL, STEEL_D, rad  # noqa: E402,F401

COD = mat("CatchCod", "#9BA56B", 0.35)
COD_D = mat("CatchCodDark", "#6E7A48", 0.4)
BELLY = mat("CatchBelly", "#EFEBD8", 0.4)
FIN = mat("CatchFin", "#7D8850", 0.5)
BLUE = mat("CatchBlue", "#35618C", 0.3)
BLUE_D = mat("CatchBlueDark", "#264867", 0.35)
SILVER = mat("CatchSilver", "#C9D6DC", 0.3)
MOUTH = mat("CatchMouth", "#B4584E", 0.6)
LEATHER = mat("CatchLeather", "#7A4B2C", 0.75)
LEATHER_D = mat("CatchLeatherDark", "#553220", 0.8)
SOLE = mat("CatchSole", "#2A2420", 0.9)
WEED = mat("CatchWeed", "#4E7F46", 0.7)
GOLD = mat("CatchGold", "#F2C245", 0.25, 0.7)
ROPE = mat("CatchRope", "#CDB48A", 0.95)
NET = mat("CatchNet", "#3F6B5C", 0.9)
RUST = mat("CatchRust", "#8A5238", 0.85)
GEM = mat("CatchGem", "#D8433B", 0.15)
GEM2 = mat("CatchGem2", "#2AA79B", 0.15)


def loft(rows, m, name="Loft", close=True):
    """Rings [(y, z, half width, half height), ...] of 14 points, joined up."""
    n = 14
    v, f = [], []
    for y, z, w, h in rows:
        for k in range(n):
            t = 2 * math.pi * k / n
            v.append((w * math.cos(t), y, z + h * math.sin(t)))
    for i in range(len(rows) - 1):
        for k in range(n):
            a, b = i * n + k, i * n + (k + 1) % n
            f.append((a, b, b + n, a + n))
    if close:
        f += [tuple(range(n))[::-1], tuple(range((len(rows) - 1) * n, len(rows) * n))]
    me = bpy.data.meshes.new(name)
    me.from_pydata(v, [], f)
    me.validate()
    import bmesh
    bm = bmesh.new()
    bm.from_mesh(me)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(me)
    bm.free()
    o = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(o)
    return finish(o, m, smooth=True)


def sheet(pts, m, thick=0.012, axis="x"):
    """A fin: a flat shape [(a, b), ...] of (y, z) (axis x) or (x, y) (axis z), with a little thickness."""
    n = len(pts)

    def p(q, s):
        return (s * thick / 2, q[0], q[1]) if axis == "x" else (q[0], q[1], q[2] + s * thick / 2)
    v = [p(q, -1) for q in pts] + [p(q, 1) for q in pts]
    f = [tuple(range(n))[::-1], tuple(range(n, 2 * n))] + [(i, (i + 1) % n, (i + 1) % n + n, i + n) for i in range(n)]
    me = bpy.data.meshes.new("Fin")
    me.from_pydata(v, [], f)
    me.validate()
    import bmesh
    bm = bmesh.new()
    bm.from_mesh(me)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(me)
    bm.free()
    o = bpy.data.objects.new("Fin", me)
    bpy.context.collection.objects.link(o)
    return finish(o, m, smooth=False)


def cod():
    """A cod with a face. 0.95 m of it: they're all that long, ask anybody."""
    reset()
    z = 0.17
    body = [(-0.42, z, 0.022, 0.045), (-0.30, z, 0.045, 0.075), (-0.12, z, 0.082, 0.125), (0.08, z, 0.108, 0.160), (0.24, z, 0.105, 0.155), (0.34, z - 0.005, 0.088, 0.125), (0.42, z - 0.015, 0.060, 0.085), (0.455, z - 0.02, 0.034, 0.050)]
    loft(body, COD, "Body")
    loft([(y, q - h * 0.30, w * 0.90, h * 0.74) for y, q, w, h in body[1:-1]], BELLY, "Belly")
    loft([(y, q + h * 0.52, w * 0.70, h * 0.52) for y, q, w, h in body[1:-1]], COD_D, "Back")
    sheet([(-0.40, z), (-0.56, z + 0.15), (-0.52, z), (-0.56, z - 0.15)], FIN, 0.016)
    for a, b, h in ((0.22, 0.06, 0.10), (0.03, -0.12, 0.08), (-0.15, -0.28, 0.06)):
        sheet([(a, z + 0.13), (a - 0.04, z + 0.14 + h), (b, z + 0.10)], FIN, 0.014)
    for a, b in ((-0.02, -0.14), (-0.16, -0.28)):
        sheet([(a, z - 0.10), (a - 0.05, z - 0.17), (b, z - 0.05)], FIN, 0.014)
    for s in (-1, 1):
        # side fins, eyes that have seen it all, and the little beard
        sheet([(s * 0.10, 0.20, z - 0.03), (s * 0.24, 0.06, z - 0.07), (s * 0.20, 0.02, z - 0.07), (s * 0.095, 0.12, z - 0.05)], FIN, 0.014, axis="z")
        sphere(0.042, (s * 0.066, 0.335, z + 0.055), WHITE, segs=14, rings=10)
        sphere(0.022, (s * 0.098, 0.350, z + 0.058), INK, segs=10, rings=8)
        sheet([(0.25, z + 0.10), (0.235, z), (0.25, z - 0.09), (0.24, z)], COD_D, 0.21)
    cyl(0.008, 0.07, (0, 0.40, z - 0.115), BELLY, verts=6)
    torus(0.034, 0.012, (0, 0.452, z - 0.028), MOUTH, rot=(R90, 0, 0))
    export("cod.glb")


def swordfish():
    """Two metres and a half of opinion."""
    reset()
    z = 0.27
    body = [(-0.98, z, 0.035, 0.05), (-0.75, z, 0.07, 0.10), (-0.35, z, 0.135, 0.20), (0.05, z, 0.165, 0.25), (0.38, z, 0.150, 0.22), (0.62, z, 0.105, 0.155), (0.78, z + 0.01, 0.06, 0.085)]
    loft(body, BLUE, "Body")
    loft([(y, q - h * 0.34, w * 0.92, h * 0.70) for y, q, w, h in body], SILVER, "Belly")
    beam_((0, 0.74, z + 0.02), (0, 1.42, z + 0.05), 0.045, 0.028, BLUE_D)
    beam_((0, 1.38, z + 0.05), (0, 1.60, z + 0.058), 0.022, 0.016, BLUE_D)
    sheet([(-0.94, z), (-1.24, z + 0.36), (-1.07, z), (-1.24, z - 0.26)], BLUE_D, 0.022)
    sheet([(0.40, z + 0.18), (0.22, z + 0.60), (0.12, z + 0.40), (0.0, z + 0.22)], BLUE_D, 0.02)
    sheet([(-0.62, z + 0.10), (-0.72, z + 0.19), (-0.76, z + 0.07)], BLUE_D, 0.018)
    sheet([(-0.42, z - 0.16), (-0.55, z - 0.27), (-0.58, z - 0.10)], BLUE_D, 0.018)
    for s in (-1, 1):
        sheet([(s * 0.14, 0.34, z - 0.08), (s * 0.44, 0.02, z - 0.16), (s * 0.38, -0.02, z - 0.16), (s * 0.15, 0.20, z - 0.10)], BLUE_D, 0.018, axis="z")
        sphere(0.055, (s * 0.088, 0.60, z + 0.055), WHITE, segs=14, rings=10)
        sphere(0.030, (s * 0.128, 0.612, z + 0.058), INK, segs=10, rings=8)
        beam_((s * 0.09, 0.545, z + 0.13), (s * 0.115, 0.665, z + 0.10), 0.03, 0.022, BLUE_D)       # (it isn't pleased)
    export("swordfish.glb")


def old_boot():
    """Size 46. The other one's in somebody's garden."""
    reset()
    loft([(-0.155, 0.055, 0.052, 0.04), (-0.12, 0.065, 0.062, 0.05), (0.02, 0.066, 0.058, 0.052), (0.10, 0.062, 0.068, 0.048), (0.17, 0.056, 0.062, 0.042), (0.20, 0.05, 0.03, 0.026)], LEATHER, "Foot")
    n = 14
    rows = [(0.08, 0.062, 0.086, -0.075), (0.17, 0.062, 0.080, -0.082), (0.26, 0.066, 0.082, -0.09), (0.36, 0.076, 0.090, -0.085)]
    v, f = [], []
    for z, w, d, y in rows + [(0.36, 0.064, 0.078, -0.085), (0.20, 0.054, 0.068, -0.085)]:
        for k in range(n):
            t = 2 * math.pi * k / n
            v.append((w * math.cos(t), y + d * math.sin(t), z))
    for i in range(5):
        for k in range(n):
            a, b = i * n + k, i * n + (k + 1) % n
            f.append((a, b, b + n, a + n))
    f.append(tuple(range(5 * n, 6 * n)))
    me = bpy.data.meshes.new("Shaft")
    me.from_pydata(v, [], f)
    me.validate()
    o = bpy.data.objects.new("Shaft", me)
    bpy.context.collection.objects.link(o)
    finish(o, LEATHER_D, smooth=True)
    torus(0.082, 0.012, (0, -0.085, 0.36), LEATHER)
    box((0.135, 0.37, 0.028), (0, 0.022, 0.014), SOLE, bevel=0.012, segments=2)
    box((0.115, 0.10, 0.03), (0, -0.11, 0.018), SOLE, bevel=0.008, segments=1)
    for i in range(4):
        y, z = 0.055 - i * 0.022, 0.108 + i * 0.048
        beam_((-0.045, y, z), (0.045, y + 0.004, z + 0.016), 0.010, 0.010, ROPE)
        beam_((0.045, y, z), (-0.045, y + 0.004, z + 0.016), 0.010, 0.010, ROPE)
    # a hole in the toe, and something that's moved in
    sphere(0.022, (0.02, 0.196, 0.062), INK, scale=(1.2, 0.5, 0.8), segs=10, rings=6)
    for a, b, c in ((-0.05, 0.02, 0.11), (0.055, -0.05, 0.22), (0.03, 0.12, 0.09)):
        beam_((a, b, c), (a * 1.5, b + 0.05, c - 0.07), 0.018, 0.006, WEED)
        beam_((a * 1.5, b + 0.05, c - 0.07), (a * 1.3, b + 0.03, c - 0.10), 0.016, 0.006, WEED)
    export("old_boot.glb")


def lobster_pot():
    """With nobody in it. (There's a note: BACK SOON.)"""
    reset()
    box((0.80, 0.52, 0.035), (0, 0, 0.018), OAK, bevel=0.006, segments=1)
    pts = [(-0.25, 0.03), (-0.25, 0.22), (-0.17, 0.38), (0.0, 0.44), (0.17, 0.38), (0.25, 0.22), (0.25, 0.03)]
    for x in (-0.37, 0.0, 0.37):
        for p, q in zip(pts, pts[1:]):
            beam_((x, p[0], p[1]), (x, q[0], q[1]), 0.034, 0.034, OAK_D)
    for y, z in pts[1:-1]:
        beam_((-0.40, y, z), (0.40, y, z), 0.028, 0.022, OAK)
    for p, q in zip(pts, pts[1:]):
        for i in range(9):
            x = -0.33 + i * 0.0825
            beam_((x, p[0] * 0.97, p[1] * 0.98), (x, q[0] * 0.97, q[1] * 0.98), 0.009, 0.009, NET)
        beam_((-0.37, (p[0] + q[0]) * 0.485, (p[1] + q[1]) * 0.49), (0.37, (p[0] + q[0]) * 0.485, (p[1] + q[1]) * 0.49), 0.009, 0.009, NET)
    for s in (-1, 1):
        torus(0.11, 0.016, (s * 0.38, 0, 0.21), ROPE, rot=(0, R90, 0))
        for k in range(6):
            t = k * math.pi / 3 + 0.3
            beam_((s * 0.38, 0.11 * math.cos(t), 0.21 + 0.11 * math.sin(t)), (s * 0.38, 0.23 * math.cos(t), max(0.05, 0.21 + 0.22 * math.sin(t))), 0.009, 0.009, NET)
    torus(0.10, 0.02, (0.2, 0.0, 0.46), ROPE)
    export("lobster_pot.glb")


def treasure_chest():
    """It was worth all the sofas."""
    reset()
    w, d, h = 0.92, 0.58, 0.40
    for i in range(4):
        z = 0.03 + (i + 0.5) * h / 4
        m = OAK if i % 2 else OAK_D
        box((w, 0.05, h / 4 - 0.006), (0, d / 2 - 0.025, z), m, bevel=0.006, segments=1)
        box((w, 0.05, h / 4 - 0.006), (0, -d / 2 + 0.025, z), m, bevel=0.006, segments=1)
        for s in (-1, 1):
            box((0.05, d - 0.1, h / 4 - 0.006), (s * (w / 2 - 0.025), 0, z), m, bevel=0.006, segments=1)
    box((w - 0.04, d - 0.04, 0.05), (0, 0, 0.035), OAK_D, bevel=0.0, segments=1)
    # what's in it, and the lid, pushed up by it
    sphere(0.4, (0, 0, 0.32), GOLD, scale=(0.98, 0.58, 0.46), segs=20, rings=10)
    import random
    r = random.Random(3)
    for i in range(34):
        a, q = r.uniform(0, 6.28), r.uniform(0.0, 0.92)
        x, y = 0.37 * q * math.cos(a), 0.21 * q * math.sin(a)
        z = 0.32 + 0.184 * math.sqrt(max(0.0, 1 - q * q)) + 0.006
        cyl(0.035, 0.010, (x, y, z), GOLD, rot=(r.uniform(-0.6, 0.6), r.uniform(-0.6, 0.6), 0), verts=12)
    for x, y, m in ((-0.2, 0.1, GEM), (0.16, 0.12, GEM2), (0.02, 0.14, GEM), (0.26, -0.02, WHITE)):
        sphere(0.036, (x, y, 0.32 + 0.17 * math.sqrt(max(0.1, 1 - (x / 0.39) ** 2 - (y / 0.23) ** 2)) + 0.02), m, segs=8, rings=5)
    n = 7
    for i in range(n):
        t0, t1 = math.pi * i / n, math.pi * (i + 1) / n
        a, b = 0.29 * math.cos((t0 + t1) / 2), 0.20 * math.sin((t0 + t1) / 2)
        # (hinged at the back, open by a third)
        ang = 0.62
        y0, z0 = a + 0.29, b
        y, z = -0.29 + y0 * math.cos(ang) - z0 * math.sin(ang), h + 0.04 + y0 * math.sin(ang) + z0 * math.cos(ang)
        box((w, 0.135, 0.04), (0, y, z), OAK if i % 2 else OAK_D, bevel=0.008, segments=1, rot=(ang + math.atan2(0.20 * math.cos((t0 + t1) / 2), -0.29 * math.sin((t0 + t1) / 2)) + math.pi, 0, 0))
        for x in (-0.33, 0.33):
            box((0.07, 0.14, 0.052), (x, y, z), IRON, bevel=0.004, segments=1, rot=(ang + math.atan2(0.20 * math.cos((t0 + t1) / 2), -0.29 * math.sin((t0 + t1) / 2)) + math.pi, 0, 0))
    for x in (-0.33, 0.33):
        for s in (-1, 1):
            box((0.07, 0.014, h + 0.01), (x, s * (d / 2 + 0.004), 0.03 + h / 2), IRON, bevel=0.004, segments=1)
    box((0.13, 0.03, 0.15), (0, d / 2 + 0.012, h - 0.05), GOLD, bevel=0.01, segments=1)
    cyl(0.016, 0.01, (0, d / 2 + 0.03, h - 0.04), INK, rot=(R90, 0, 0), verts=10)
    for s in (-1, 1):
        torus(0.06, 0.012, (s * (w / 2 + 0.015), 0, 0.26), IRON, rot=(0, R90, 0))
        box((0.012, 0.02, 0.10), (s * 0.30, d / 2 + 0.018, 0.1), WEED, bevel=0.0, segments=1, rot=(0, 0.3 * s, 0))
    export("treasure_chest.glb")


def anchor():
    """Somebody will be needing that."""
    reset()
    box((0.09, 0.09, 1.0), (0, 0, 0.62), RUST, bevel=0.02, segments=1)
    torus(0.10, 0.024, (0, 0, 1.20), RUST, rot=(R90, 0, 0))
    cyl(0.035, 0.70, (0, 0, 0.98), RUST, rot=(0, R90, 0), verts=10)
    for s in (-1, 1):
        sphere(0.05, (s * 0.35, 0, 0.98), RUST, segs=10, rings=7)
        p = [(0.0, 0.13), (0.16, 0.10), (0.31, 0.17), (0.42, 0.30), (0.47, 0.44)]
        for a, b in zip(p, p[1:]):
            beam_((s * a[0], 0, a[1]), (s * b[0], 0, b[1]), 0.085, 0.085, RUST)
        beam_((s * 0.36, 0, 0.40), (s * 0.56, 0, 0.56), 0.16, 0.05, RUST)
        beam_((s * 0.50, 0, 0.36), (s * 0.50, 0, 0.62), 0.12, 0.045, RUST)
    sphere(0.075, (0, 0, 0.12), RUST, segs=10, rings=7)
    for i in range(7):
        t = i / 7
        torus(0.036, 0.011, (0.055 * math.sin(i * 1.1), 0.06, 1.12 - i * 0.075), STEEL_D, rot=(R90 if i % 2 else 0.4, 0.5 * (i % 2), 0))
    beam_((0.04, 0.05, 0.7), (0.07, 0.06, 0.35), 0.03, 0.008, WEED)
    beam_((-0.2, 0.03, 0.98), (-0.23, 0.05, 0.72), 0.03, 0.008, WEED)
    # (it lies about, as a rule)
    export("anchor.glb")


ALL = [cod, swordfish, old_boot, lobster_pot, treasure_chest, anchor]

if __name__ == "__main__":
    only = [s for s in os.environ.get("ONLY", "").split(",") if s]
    for f in ALL:
        if only and f.__name__ not in only:
            continue
        f()
