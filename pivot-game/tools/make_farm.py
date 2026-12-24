"""What stands about on a farm and in the woods: fences, hay, a scarecrow, churns, boats, tents...

    blender -b --python pivot-game/tools/make_farm.py
    ONLY=rail_fence,hay_round blender -b --python pivot-game/tools/make_farm.py
Model front is Blender +Y (Godot -Z), the ground is at z = 0.
"""
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import make_rooms as R  # noqa: E402
from make_models import INK, RUBBER, WHITE, box, cyl, export, lathe, mat, reset, sphere, torus  # noqa: E402,F401
from make_rooms import CREAM, IRON, OAK, OAK_D, OAK_L, R90, RED, STEEL, STEEL_D, YELLOW, ftext, rad  # noqa: E402,F401

HAY = mat("FarmHay", "#E0BC5C", 1.0)
HAY_D = mat("FarmHayDark", "#C79C3E", 1.0)
RAIL = mat("FarmRail", "#9C8468", 0.95)
RAIL_D = mat("FarmRailDark", "#7E6850", 0.95)
TWINE = mat("FarmTwine", "#C8502E", 0.9)
SHIRT = mat("FarmShirt", "#B8392E", 0.95)
SHIRT_D = mat("FarmShirtDark", "#8E2A24", 0.95)
JEANS = mat("FarmJeans", "#4A6A92", 0.95)
SACK = mat("FarmSack", "#D9B98A", 1.0)
CANVAS = mat("FarmCanvas", "#E9B83A", 0.9)
CANVAS_B = mat("FarmCanvasBlue", "#3F7FB5", 0.9)
CANVAS_G = mat("FarmCanvasGreen", "#5E9A54", 0.9)
CANVAS_D = mat("FarmCanvasDark", "#3A3F48", 0.95)
EMBER = mat("FarmEmber", "#FF8A2A", 0.6, emit="#FF7A1E")
FLAME = mat("FarmFlame", "#FFD36B", 0.5, emit="#FFC24A")
SOOT = mat("FarmSoot", "#241E1A", 1.0)
STONE = mat("FarmStone", "#8E8A84", 0.95)
STONE_L = mat("FarmStoneLight", "#A8A39A", 0.95)
BARK = mat("FarmBark", "#7A5A40", 1.0)
CUT = mat("FarmCut", "#D9B27C", 0.95)
PAINT_R = mat("FarmPaintRed", "#C8352E", 0.45)
PAINT_B = mat("FarmPaintBlue", "#2F6FA8", 0.45)
PAINT_G = mat("FarmPaintGreen", "#3E8E5A", 0.45)
PAINT_W = mat("FarmPaintWhite", "#F4F0E6", 0.5)
rng = random.Random(4)


def beam_(a, b, w, h, m):
    """A square length of wood from a to b."""
    import mathutils
    a, b = mathutils.Vector(a), mathutils.Vector(b)
    d = b - a
    q = d.to_track_quat("X", "Z").to_euler()
    return box((d.length, w, h), tuple((a + b) / 2), m, bevel=0.012, segments=1, rot=tuple(q))


def rail_fence():
    """Three metres of split-rail fence."""
    reset()
    for x in (-1.5, 1.5):
        box((0.13, 0.15, 1.28), (x, 0, 0.56), RAIL_D, bevel=0.02, segments=1, rot=(rng.uniform(-0.03, 0.03), rng.uniform(-0.03, 0.03), 0))
    for i, z in enumerate((0.38, 0.72, 1.04)):
        beam_((-1.56, 0.085, z + rng.uniform(-0.03, 0.03)), (1.56, 0.085, z + rng.uniform(-0.03, 0.03)), 0.05, 0.13, RAIL)
    export("rail_fence.glb")


def rail_gate():
    """A field gate, five bars and one that holds them."""
    reset()
    for x in (-1.72, 1.72):
        cyl(0.11, 1.5, (x, 0, 0.7), RAIL_D, verts=10)
    for z in (0.28, 0.5, 0.72, 0.94, 1.16):
        box((3.2, 0.04, 0.09), (0, 0, z), PAINT_W, bevel=0.0)
    for x in (-1.58, 1.58):
        box((0.09, 0.06, 1.05), (x, 0, 0.72), PAINT_W, bevel=0.0)
    beam_((-1.5, 0.035, 0.3), (1.5, 0.035, 1.14), 0.03, 0.09, PAINT_W)
    box((0.62, 0.02, 0.36), (0.2, 0.06, 0.8), YELLOW, bevel=0.004)
    ftext("SHUT ME", (0.2, 0.072, 0.86), 0.11, INK)
    ftext("(OR DON'T)", (0.2, 0.072, 0.72), 0.075, INK)
    export("rail_gate.glb")


def tin_fence():
    """Three metres of whatever sheet metal there was."""
    reset()
    cols = [mat("FarmTin%d" % i, c, 0.7, 0.3) for i, c in enumerate(("#8E6A50", "#7E8A92", "#A0522E", "#5F7F8C", "#96907F"))]
    x = -1.5
    k = 0
    while x < 1.45:
        w = min((0.72, 0.9, 0.66, 0.8)[k % 4], 1.5 - x)
        h = (2.25, 2.4, 2.1, 2.35)[k % 4]
        n = max(2, int(w / 0.12))
        for i in range(n):
            box((w / n * 0.55, 0.05 if i % 2 else 0.03, h), (x + w * (i + 0.5) / n, 0.02 if i % 2 else 0.0, h / 2), cols[(k * 2 + 1) % 5], bevel=0.0)
        box((w, 0.02, h - 0.02), (x + w / 2, -0.012, h / 2), cols[(k * 2 + 1) % 5], bevel=0.0)
        x += w
        k += 1
    for z in (0.5, 1.8):
        box((3.0, 0.08, 0.1), (0, -0.07, z), RAIL_D, bevel=0.0)
    for px in (-1.45, 1.45):
        box((0.12, 0.12, 2.5), (px, -0.12, 1.2), RAIL_D, bevel=0.0)
    export("tin_fence.glb")


def road_post():
    reset()
    box((0.12, 0.05, 1.05), (0, 0, 0.5), PAINT_W, bevel=0.012, segments=1)
    box((0.124, 0.054, 0.16), (0, 0, 0.86), INK, bevel=0.0)
    for s in (-1, 1):
        box((0.05, 0.004, 0.11), (0, s * 0.029, 0.86), mat("FarmReflector", "#FF8A2A" if s < 0 else "#F4F0E6", 0.2, emit="#FF7A1E" if s < 0 else "#E9E4D8"), bevel=0.0)
    export("road_post.glb")


def hay_round():
    """A big round bale, lying the way they lie in a field."""
    reset()
    cyl(0.78, 1.25, (0, 0, 0.78), HAY, rot=(0, R90, 0), verts=30, bevel=0.07)
    for k in (-0.38, 0.0, 0.38):
        cyl(0.787, 0.05, (k, 0, 0.78), HAY_D, rot=(0, R90, 0), verts=30)
    for s in (-1, 1):
        for i, r in enumerate((0.62, 0.44, 0.26, 0.1)):
            torus(r, 0.02, (s * 0.628, 0, 0.78), HAY_D if i % 2 else HAY, rot=(0, R90, 0))
    export("hay_round.glb")


def hay_bale():
    reset()
    box((1.05, 0.5, 0.42), (0, 0, 0.21), HAY, bevel=0.04, segments=2)
    for k in (-0.28, 0.28):
        box((0.03, 0.515, 0.435), (k, 0, 0.21), TWINE, bevel=0.0)
    for i in range(16):
        a = rng.uniform(0, 6.28)
        box((0.16, 0.012, 0.012), (rng.uniform(-0.5, 0.5), rng.choice((-0.25, 0.25)), rng.uniform(0.05, 0.4)), HAY_D, bevel=0.0, rot=(0.3, 0.4, a))
    export("hay_bale.glb")


def scarecrow():
    """He's outstanding in his field."""
    reset()
    cyl(0.045, 2.2, (0, 0, 1.0), OAK_D, verts=8)
    cyl(0.04, 1.75, (0, 0, 1.45), OAK_D, rot=(0, R90, 0), verts=8)
    box((0.5, 0.26, 0.62), (0, 0, 1.24), SHIRT, bevel=0.09, segments=3)
    for s in (-1, 1):
        box((0.56, 0.19, 0.2), (s * 0.45, 0, 1.45), SHIRT, bevel=0.07, segments=2, rot=(0, s * 0.08, 0))
        for k in range(6):
            a = k * 1.05
            cyl(0.012, 0.22, (s * 0.8, 0.05 * math.cos(a), 1.43 + 0.05 * math.sin(a)), HAY, rot=(0.2 * math.sin(a), R90 + 0.2 * math.cos(a), 0), verts=5)
        box((0.2, 0.22, 0.62), (s * 0.12, 0, 0.72), JEANS, bevel=0.06, segments=2, rot=(0, s * 0.07, 0))
        for k in range(5):
            cyl(0.012, 0.2, (s * 0.15 + rng.uniform(-0.06, 0.06), rng.uniform(-0.06, 0.06), 0.36), HAY, rot=(rng.uniform(-0.3, 0.3), rng.uniform(-0.3, 0.3), 0), verts=5)
        box((0.1, 0.012, 0.1), (s * 0.14, 0.135, 1.3), SHIRT_D, bevel=0.0)
    sphere(0.19, (0, 0, 1.78), SACK, scale=(0.95, 0.95, 1.08), segs=20, rings=12)
    for s in (-1, 1):
        cyl(0.032, 0.015, (s * 0.075, 0.175, 1.82), INK, rot=(R90, 0, 0), verts=12)
    for k in range(7):
        x = -0.09 + k * 0.03
        box((0.012, 0.012, 0.05), (x, 0.178, 1.70 - 0.02 * math.cos(x * 16)), INK, bevel=0.0)
    cyl(0.03, 0.12, (0, 0.21, 1.77), mat("FarmCarrot", "#E9862E", 0.8), rot=(-R90, 0, 0), verts=8, r2=0.004)
    cyl(0.36, 0.03, (0, 0, 1.92), HAY_D, verts=24, bevel=0.01)
    cyl(0.2, 0.2, (0, 0, 2.02), HAY_D, verts=20, r2=0.15, bevel=0.02)
    cyl(0.205, 0.05, (0, 0, 1.96), SHIRT, verts=20)
    box((0.42, 0.02, 0.26), (0, 0.16, 1.12), CREAM, bevel=0.004, rot=(0.05, 0, 0.06))
    ftext("NOT A", (0, 0.175, 1.17), 0.075, INK)
    ftext("MOVER", (0, 0.172, 1.07), 0.075, INK)
    export("scarecrow.glb")


def milk_churn():
    reset()
    lathe([(0.0, 0.0), (0.2, 0.0), (0.215, 0.03), (0.215, 0.42), (0.2, 0.5), (0.12, 0.6), (0.115, 0.68), (0.15, 0.7), (0.15, 0.735), (0.06, 0.76), (0.0, 0.765)], STEEL, steps=24)
    for s in (-1, 1):
        torus(0.05, 0.012, (s * 0.2, 0, 0.5), STEEL_D, rot=(0, R90, 0))
    export("milk_churn.glb")


def log_pile():
    """Logs, stacked."""
    reset()
    r = 0.26
    for lay in range(4):
        for i in range(6 - lay):
            x = (i - (5 - lay) / 2) * 2 * r * 1.01
            z = r + lay * r * 1.74
            l = 4.2 + rng.uniform(-0.15, 0.15)
            y = rng.uniform(-0.12, 0.12)
            rr = r * rng.uniform(0.86, 1.0)
            cyl(rr, l, (x, y, z), BARK, rot=(R90, 0, 0), verts=12)
            for s in (-1, 1):
                cyl(rr * 0.88, 0.015, (x, y + s * l / 2, z), CUT, rot=(R90, 0, 0), verts=12)
                cyl(rr * 0.4, 0.02, (x + 0.02, y + s * l / 2, z), mat("FarmCutDark", "#B98A54", 0.95), rot=(R90, 0, 0), verts=10)
    for s in (-1, 1):
        for y in (-1.3, 1.3):
            box((0.12, 0.12, 1.5), (s * 1.74, y, 0.7), OAK_D, bevel=0.015, segments=1, rot=(0, s * 0.1, 0))
    export("log_pile.glb")


def plank_pile():
    reset()
    for lay in range(7):
        z = 0.12 + lay * 0.16
        for i in range(5):
            box((0.24, 3.4 + rng.uniform(-0.1, 0.1), 0.07), ((i - 2) * 0.26, rng.uniform(-0.05, 0.05), z + 0.05), (OAK_L, CUT, OAK)[(lay * 3 + i) % 3], bevel=0.004, segments=1)
        for y in (-1.2, 0, 1.2):
            box((1.3, 0.07, 0.08), (0, y, z - 0.03), OAK_D, bevel=0.0)
    export("plank_pile.glb")


def _tent(name, a, b):
    """A two-man tent with one mover's worth of room."""
    reset()
    import bpy
    import mathutils
    from make_models import finish
    prof = [(-1.05, 0.0), (-0.92, 0.42), (-0.62, 0.86), (0.0, 1.18), (0.62, 0.86), (0.92, 0.42), (1.05, 0.0)]
    rows = [(-1.55, 0.62), (-1.2, 0.86), (-0.4, 1.0), (0.5, 1.0), (1.15, 0.95), (1.3, 0.9)]
    v = [(x * s, y, z * s) for y, s in rows for x, z in prof]
    k = len(prof)
    f = [(i * k + j, i * k + j + 1, (i + 1) * k + j + 1, (i + 1) * k + j) for i in range(len(rows) - 1) for j in range(k - 1)]
    f.append(tuple(range(k)))
    me = bpy.data.meshes.new("Tent")
    me.from_pydata(v, [], f)
    me.validate()
    o = bpy.data.objects.new("Tent", me)
    bpy.context.collection.objects.link(o)
    s = o.modifiers.new("t", "SOLIDIFY")
    s.thickness = 0.02
    bpy.context.view_layer.objects.active = o
    o.select_set(True)
    bpy.ops.object.modifier_apply(modifier="t")
    finish(o, a, smooth=True)
    # the fly over the top, the doorway, pegs and lines
    for y in (-0.8, 0.35, 1.18):
        pts = [mathutils.Vector((x * 1.01, y, z * 1.01 + 0.012)) for x, z in prof]
        for p, q in zip(pts, pts[1:]):
            beam_(tuple(p), tuple(q), 0.035, 0.02, b)
    box((1.7, 2.6, 0.04), (0, -0.1, 0.02), CANVAS_D, bevel=0.0)
    box((0.62, 1.7, 0.1), (-0.32, -0.25, 0.09), mat("FarmBag", "#D8584A", 0.95), bevel=0.04, segments=2)
    box((0.4, 0.26, 0.12), (-0.32, -0.95, 0.14), CREAM, bevel=0.05, segments=2)
    for s in (-1, 1):
        for y in (-1.5, 1.5):
            beam_((s * 0.7, y * 0.75, 0.75), (s * 1.55, y * 1.15, 0.02), 0.01, 0.01, WHITE)
            cyl(0.02, 0.14, (s * 1.55, y * 1.15, 0.03), STEEL, verts=6)
        beam_((s * 0.12, 1.27, 1.02), (s * 0.78, 1.32, 0.05), 0.12, 0.03, b)
    export(name + ".glb")


def tent_yellow():
    _tent("tent_yellow", CANVAS, CANVAS_D)


def tent_blue():
    _tent("tent_blue", CANVAS_B, PAINT_W)


def tent_green():
    _tent("tent_green", CANVAS_G, CANVAS)


def campfire():
    reset()
    for i in range(9):
        a = i * math.tau / 9
        sphere(0.13, (0.52 * math.cos(a), 0.52 * math.sin(a), 0.06), STONE if i % 2 else STONE_L, scale=(1.0, 0.85, 0.75), segs=9, rings=6)
    cyl(0.42, 0.04, (0, 0, 0.02), SOOT, verts=18)
    for i in range(5):
        a = i * math.tau / 5
        beam_((0.36 * math.cos(a), 0.36 * math.sin(a), 0.06), (-0.05 * math.cos(a), -0.05 * math.sin(a), 0.42), 0.09, 0.09, BARK)
    sphere(0.16, (0, 0, 0.12), EMBER, scale=(1.4, 1.4, 0.5), segs=10, rings=6)
    for i in range(6):
        a = i * 1.05
        cyl(0.085, 0.42 + 0.12 * (i % 3), (0.1 * math.cos(a), 0.1 * math.sin(a), 0.3 + 0.05 * (i % 3)), FLAME if i % 2 else EMBER, rot=(0.25 * math.sin(a), -0.25 * math.cos(a), 0), verts=7, r2=0.004)
    export("campfire.glb")


def log_seat():
    reset()
    cyl(0.22, 1.7, (0, 0, 0.24), BARK, rot=(0, R90, 0), verts=14)
    for s in (-1, 1):
        cyl(0.195, 0.012, (s * 0.853, 0, 0.24), CUT, rot=(0, R90, 0), verts=14)
        box((0.16, 0.4, 0.1), (s * 0.55, 0, 0.05), OAK_D, bevel=0.01, segments=1)
    export("log_seat.glb")


def _boat(name, m, stripe):
    """A rowing boat."""
    reset()
    import bpy
    from make_models import finish
    st = [(-1.7, 0.46, 0.0), (-1.2, 0.60, -0.02), (-0.4, 0.68, -0.03), (0.5, 0.66, -0.02), (1.2, 0.46, 0.03), (1.75, 0.17, 0.12), (1.95, 0.02, 0.2)]
    v, f = [], []
    n = 9
    for y, w, up in st:
        for j in range(n):
            a = math.pi * j / (n - 1)
            x = -w * math.cos(a)
            z = 0.52 + up - (0.52 - 0.1) * math.sin(a) ** 0.55
            v.append((x, y, z))
    for i in range(len(st) - 1):
        for j in range(n - 1):
            f.append((i * n + j, (i + 1) * n + j, (i + 1) * n + j + 1, i * n + j + 1))
    f.append(tuple(range(n)))
    me = bpy.data.meshes.new("Hull")
    me.from_pydata(v, [], f)
    me.validate()
    o = bpy.data.objects.new("Hull", me)
    bpy.context.collection.objects.link(o)
    s = o.modifiers.new("t", "SOLIDIFY")
    s.thickness = 0.045
    s.offset = 1.0
    bpy.context.view_layer.objects.active = o
    o.select_set(True)
    bpy.ops.object.modifier_apply(modifier="t")
    finish(o, m, smooth=True)
    for sd in (-1, 1):
        for (y0, w0, u0), (y1, w1, u1) in zip(st, st[1:]):
            beam_((sd * w0, y0, 0.53 + u0), (sd * w1, y1, 0.53 + u1), 0.07, 0.05, stripe)
        beam_((sd * 0.35, -0.9, 0.5), (sd * 0.5, 1.1, 0.56), 0.035, 0.035, OAK_L)
        box((0.14, 0.5, 0.02), (sd * 0.53, 1.3, 0.57), OAK_L, bevel=0.0, rot=(0.03, 0, sd * -0.08))
    for y, w in ((-1.15, 1.05), (-0.1, 1.25), (0.9, 1.0)):
        box((w, 0.24, 0.035), (0, y, 0.42), OAK, bevel=0.006, segments=1)
    box((0.8, 0.02, 0.2), (0, -1.735, 0.36), stripe, bevel=0.0)
    export(name + ".glb")


def rowboat():
    _boat("rowboat", PAINT_R, PAINT_W)


def rowboat_blue():
    _boat("rowboat_blue", PAINT_B, YELLOW)


def rowboat_green():
    _boat("rowboat_green", PAINT_G, CREAM)


def mailbox_farm():
    reset()
    box((0.1, 0.1, 1.05), (0, 0, 0.5), RAIL_D, bevel=0.012, segments=1)
    box((0.22, 0.5, 0.18), (0, 0, 1.13), PAINT_W, bevel=0.0)
    cyl(0.11, 0.5, (0, 0, 1.22), PAINT_W, rot=(R90, 0, 0), verts=18)
    box((0.02, 0.03, 0.16), (0.12, -0.05, 1.3), PAINT_R, bevel=0.0)
    box((0.02, 0.1, 0.07), (0.12, -0.01, 1.36), PAINT_R, bevel=0.0)
    ftext("BILLS", (0, 0.252, 1.18), 0.075, INK)
    export("mailbox_farm.glb")


def wheelbarrow():
    reset()
    box((0.62, 0.8, 0.05), (0, 0.05, 0.42), PAINT_G, bevel=0.01, segments=1)
    for s in (-1, 1):
        box((0.04, 0.95, 0.3), (s * 0.34, 0.08, 0.56), PAINT_G, bevel=0.01, segments=1, rot=(0, s * 0.3, 0))
        beam_((s * 0.2, 0.7, 0.3), (s * 0.3, -1.0, 0.62), 0.045, 0.045, OAK_L)
        beam_((s * 0.26, -0.3, 0.42), (s * 0.28, -0.38, 0.0), 0.04, 0.04, IRON)
    box((0.66, 0.04, 0.3), (0, 0.52, 0.57), PAINT_G, bevel=0.01, segments=1, rot=(-0.35, 0, 0))
    box((0.64, 0.04, 0.26), (0, -0.36, 0.55), PAINT_G, bevel=0.01, segments=1, rot=(0.2, 0, 0))
    cyl(0.19, 0.08, (0, 0.78, 0.19), RUBBER, rot=(0, R90, 0), verts=18, bevel=0.02)
    cyl(0.1, 0.09, (0, 0.78, 0.19), STEEL, rot=(0, R90, 0), verts=14)
    sphere(0.3, (0, 0.05, 0.5), mat("FarmMuck", "#5A4432", 1.0), scale=(0.95, 1.2, 0.6), segs=12, rings=7)
    export("wheelbarrow.glb")


def bbq():
    reset()
    lathe([(0.0, 0.62), (0.16, 0.64), (0.27, 0.72), (0.31, 0.84), (0.31, 0.86), (0.0, 0.86)], INK, steps=22)
    cyl(0.29, 0.012, (0, 0, 0.87), STEEL, verts=22)
    for i in range(3):
        a = i * math.tau / 3
        beam_((0.12 * math.cos(a), 0.12 * math.sin(a), 0.68), (0.34 * math.cos(a), 0.34 * math.sin(a), 0.0), 0.025, 0.025, STEEL)
    for i, m in enumerate(("#8A4A2E", "#A85A34", "#C8502E", "#8A4A2E", "#A85A34")):
        cyl(0.03, 0.16, (-0.16 + i * 0.08, 0.02 * (i % 2), 0.9), mat("FarmSausage%d" % i, m, 0.6), rot=(R90, 0, 0.1 * i), verts=8, bevel=0.012)
    export("bbq.glb")


ALL = [tin_fence, road_post, rail_fence, rail_gate, hay_round, hay_bale, scarecrow, milk_churn, log_pile, plank_pile, tent_yellow, tent_blue, tent_green, campfire, log_seat, rowboat, rowboat_blue, rowboat_green, mailbox_farm, wheelbarrow, bbq]

if __name__ == "__main__":
    only = [s for s in os.environ.get("ONLY", "").split(",") if s]
    for f in ALL:
        if only and f.__name__ not in only:
            continue
        rng.seed(4)
        f()
