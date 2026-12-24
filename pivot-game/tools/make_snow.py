"""What stands about on the snow island: skis, slalom gates, nets, racks, sledges, signs of the pistes...

    blender -b --python pivot-game/tools/make_snow.py
    ONLY=ski_red,ski_rack blender -b --python pivot-game/tools/make_snow.py
Model front is Blender +Y (Godot -Z), the ground is at z = 0.
"""
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy  # noqa: E402
from make_models import INK, RUBBER, WHITE, box, cyl, export, lathe, mat, reset, sphere, torus  # noqa: E402,F401
from make_rooms import CREAM, IRON, OAK, OAK_D, OAK_L, R90, RED, STEEL, STEEL_D, YELLOW, ftext, rad  # noqa: E402,F401
from make_farm import RAIL, RAIL_D, beam_  # noqa: E402

SNOW = mat("SnowSnow", "#F6FAFF", 0.95)
S_RED = mat("SnowRed", "#D8362E", 0.4)
S_BLUE = mat("SnowBlue", "#2B6CB0", 0.4)
S_YEL = mat("SnowYellow", "#F2C230", 0.4)
S_GREEN = mat("SnowGreen", "#3E8E5A", 0.4)
S_BLACK = mat("SnowBlack", "#1D2026", 0.5)
S_WHITE = mat("SnowWhite", "#F4F1EA", 0.45)
NET = mat("SnowNet", "#E0483A", 0.8)
ALU = mat("SnowAlu", "#C4CCD2", 0.35, metal=0.6)
WOOD = mat("SnowWood", "#B98A52", 0.8)
rng = random.Random(9)


def mesh_(verts, faces, m, name="M"):
    me = bpy.data.meshes.new(name)
    me.from_pydata([tuple(v) for v in verts], [], faces)
    me.materials.append(m)
    me.update()
    o = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(o)
    return o


def one_ski(x, y0, y1, w, m, edge, z=0.0, tilt=0.0):
    """A ski from its tail to its curled-up tip, flat on the ground; waisted in the middle."""
    n = 18
    v, f = [], []
    for i in range(n + 1):
        t = i / n
        y = y0 + (y1 - y0) * t
        up = 0.0 if t < 0.82 else 0.13 * ((t - 0.82) / 0.18) ** 2
        up += 0.02 * max(0.0, (0.06 - t) / 0.06)
        k = w * (1.0 - 0.22 * math.sin(math.pi * min(1.0, max(0.0, (t - 0.08) / 0.8)))) * (1.0 if t < 0.94 else math.sqrt(max(0.02, 1 - ((t - 0.94) / 0.06) ** 2)))
        h = 0.016 if t < 0.9 else 0.010
        v += [(x - k, y, z + up), (x + k, y, z + up), (x + k, y, z + up + h), (x - k, y, z + up + h)]
    for i in range(n):
        a, b = 4 * i, 4 * i + 4
        f += [(a + 3, a + 2, b + 2, b + 3), (a, b, b + 1, a + 1), (a, a + 3, b + 3, b), (a + 1, b + 1, b + 2, a + 2)]
    f += [(0, 1, 2, 3), (4 * n + 3, 4 * n + 2, 4 * n + 1, 4 * n)]
    mesh_(v, f, m, "Ski")
    # its binding
    box((w * 1.5, 0.11, 0.035), (x, 0.13, z + 0.032), edge, bevel=0.004)
    box((w * 1.6, 0.12, 0.045), (x, -0.17, z + 0.036), edge, bevel=0.004)
    box((w * 1.0, 0.36, 0.012), (x, -0.02, z + 0.021), edge, bevel=0.0)


def pole(a, b, m):
    beam_(a, b, 0.014, 0.014, ALU)
    ax, ay, az = a
    d = [q - p for p, q in zip(a, b)]
    l = math.sqrt(sum(k * k for k in d))
    u = [k / l for k in d]
    beam_(a, (ax + u[0] * 0.13, ay + u[1] * 0.13, az + u[2] * 0.13), 0.03, 0.03, m)
    e = [b[k] - u[k] * 0.07 for k in range(3)]
    torus(0.045, 0.006, tuple(e), m, rot=(R90 + math.atan2(u[2], u[1]), 0, 0))


def kit(name, m, edge):
    """A pair of skis under somebody's feet and the poles in their hands (as in folk.gd's "ski")."""
    reset()
    for s in (-1, 1):
        one_ski(s * 0.125, -0.78, 0.92, 0.047, m, edge)
        pole((s * 0.30, 0.34, 0.99), (s * 0.47, -0.62, 0.12), edge)
    export(name + ".glb")


def ski_red():
    kit("ski_red", S_RED, S_BLACK)


def ski_blue():
    kit("ski_blue", S_BLUE, S_YEL)


def ski_yellow():
    kit("ski_yellow", S_YEL, S_BLACK)


def gate(name, m):
    """A slalom gate: a bendy pole with a flag of cloth between it and its thin neighbour."""
    reset()
    cyl(0.02, 1.75, (-0.32, 0, 0.87), m, verts=8)
    cyl(0.014, 1.75, (0.32, 0, 0.87), m, verts=8)
    mesh_([(-0.31, 0.0, 1.66), (0.31, 0.0, 1.66), (0.31, 0.02, 1.12), (-0.31, 0.02, 1.12)], [(0, 1, 2, 3)], m, "Flag")
    mesh_([(-0.31, -0.004, 1.66), (0.31, -0.004, 1.66), (0.31, 0.016, 1.12), (-0.31, 0.016, 1.12)], [(3, 2, 1, 0)], m, "FlagB")
    for x in (-0.32, 0.32):
        cyl(0.05, 0.05, (x, 0, 0.02), SNOW, verts=8)
    export(name + ".glb")


def slalom_red():
    gate("slalom_red", S_RED)


def slalom_blue():
    gate("slalom_blue", S_BLUE)


def snow_net():
    """Three metres of safety net along a piste."""
    reset()
    for x in (-1.5, 1.5):
        cyl(0.03, 1.5, (x, 0, 0.7), S_YEL, verts=8)
        cyl(0.034, 0.12, (x, 0, 1.4), S_BLACK, verts=8)
    for i in range(6):
        z = 0.12 + i * 0.22
        beam_((-1.5, 0, z), (1.5, 0, z - 0.03 * math.sin(i)), 0.012, 0.018, NET)
    for i in range(15):
        x = -1.4 + i * 0.2
        beam_((x, 0.004, 0.1), (x + 0.03, 0.004, 1.24), 0.008, 0.014, NET)
    export("snow_net.glb")


def ski_rack():
    """A wooden rack with a row of skis leaning in it."""
    reset()
    for x in (-1.35, 1.35):
        beam_((x, -0.35, 0.0), (x, 0.05, 1.25), 0.09, 0.07, OAK_D)
        beam_((x, 0.35, 0.0), (x, -0.05, 1.25), 0.09, 0.07, OAK_D)
    box((2.9, 0.09, 0.09), (0, 0.0, 1.22), OAK, bevel=0.008)
    box((2.9, 0.06, 0.1), (0, 0.27, 0.28), OAK, bevel=0.008)
    cols = [S_RED, S_BLUE, S_YEL, S_GREEN, S_WHITE, S_BLACK]
    for i in range(8):
        x = -1.15 + i * 0.33 + rng.uniform(-0.03, 0.03)
        if i == 5:
            continue
        for k in (-1, 1):
            xx = x + k * 0.055
            m = cols[i % 6]
            beam_((xx, 0.36, 0.02), (xx + rng.uniform(-0.02, 0.02), 0.02, 1.62), 0.03, 0.085, m)
            beam_((xx, 0.02, 1.60), (xx, -0.055, 1.78), 0.022, 0.08, m)
            box((0.07, 0.05, 0.2), (xx, 0.235, 0.78), S_BLACK, bevel=0.004)
    box((1.5, 0.03, 0.26), (0, 0.06, 1.38 + 0.62), OAK_D, bevel=0.006)
    ftext("SKIS (LEFT ONES)", (0, 0.078, 2.0), 0.13, WHITE)
    for x in (-0.7, 0.7):
        box((0.05, 0.05, 0.9), (x, 0.02, 1.65), OAK_D, bevel=0.0)
    export("ski_rack.glb")


def sledge():
    """An old wooden sledge."""
    reset()
    for s in (-1, 1):
        pts = [(s * 0.22, -0.55, 0.02), (s * 0.22, 0.38, 0.02), (s * 0.22, 0.54, 0.08), (s * 0.21, 0.6, 0.2), (s * 0.2, 0.53, 0.3), (s * 0.2, 0.42, 0.3)]
        for a, b in zip(pts, pts[1:]):
            beam_(a, b, 0.035, 0.03, WOOD)
        for y in (-0.42, 0.0, 0.36):
            beam_((s * 0.22, y, 0.02), (s * 0.17, y, 0.26), 0.03, 0.04, WOOD)
    for i in range(5):
        box((0.075, 1.02, 0.018), (-0.18 + i * 0.09, -0.04, 0.275), WOOD if i % 2 else S_RED, bevel=0.004)
    for y in (-0.42, 0.0, 0.36):
        box((0.46, 0.05, 0.03), (0, y, 0.25), OAK_D, bevel=0.003)
    beam_((-0.2, 0.53, 0.3), (0.0, 0.95, 0.03), 0.012, 0.012, S_WHITE)
    beam_((0.2, 0.53, 0.3), (0.0, 0.95, 0.03), 0.012, 0.012, S_WHITE)
    export("sledge.glb")


def piste_sign(name, m, num, words_):
    reset()
    for x in (-0.42, 0.42):
        box((0.07, 0.07, 2.2), (x, 0, 1.05), RAIL_D, bevel=0.008)
    box((1.15, 0.05, 1.0), (0, 0.05, 1.62), S_WHITE, bevel=0.02)
    cyl(0.36, 0.03, (0, 0.08, 1.72), m, rot=(R90, 0, 0), verts=36)
    ftext(num, (0, 0.098, 1.72), 0.42, WHITE)
    ftext(words_, (0, 0.078, 1.24), 0.15, INK)
    box((1.2, 0.16, 0.06), (0, 0.03, 2.17), SNOW, bevel=0.02)
    export(name + ".glb")


def piste_black():
    piste_sign("piste_black", S_BLACK, "1", "REGRET RUN")


def piste_blue():
    piste_sign("piste_blue", S_BLUE, "2", "GRANNY SLOPE")


def fire_bowl():
    """An iron bowl on legs with a fire in it: where hands are warmed."""
    reset()
    lathe([(0.02, 0.42), (0.30, 0.46), (0.46, 0.60), (0.52, 0.74), (0.49, 0.74), (0.42, 0.62), (0.26, 0.52), (0.02, 0.50)], S_BLACK, "Bowl", (0, 0, 0), 26)
    for i in range(3):
        a = i * 2 * math.pi / 3
        beam_((0.36 * math.cos(a), 0.36 * math.sin(a), 0.0), (0.26 * math.cos(a), 0.26 * math.sin(a), 0.52), 0.045, 0.045, S_BLACK)
    log = mat("SnowLog", "#5E4430", 1.0)
    ember = mat("SnowEmber", "#FF7A2A", 0.6, emit="#FF6A1E")
    flame = mat("SnowFlame", "#FFD36B", 0.5, emit="#FFC24A")
    for i in range(6):
        a = i * math.pi / 3 + 0.3
        beam_((0.3 * math.cos(a), 0.3 * math.sin(a), 0.66), (0.05 * math.cos(a + 0.5), 0.05 * math.sin(a + 0.5), 0.92), 0.075, 0.075, log)
    sphere(0.24, (0, 0, 0.64), ember, scale=(1.2, 1.2, 0.4))
    for i, (x, y, h) in enumerate(((0, 0, 0.62), (0.13, 0.05, 0.42), (-0.12, 0.08, 0.46), (0.03, -0.14, 0.38))):
        lathe([(0.0, 0.70), (0.09, 0.78), (0.075, 0.70 + h * 0.5), (0.03, 0.70 + h * 0.85), (0.0, 0.70 + h)], flame, "Flame%d" % i, (x, y, 0), 9)
    export("fire_bowl.glb")


def snow_heap():
    """What the plough leaves at the side of the road."""
    reset()
    for i in range(9):
        x = rng.uniform(-1.0, 1.0)
        r = rng.uniform(0.35, 0.62) * (1.15 - abs(x) * 0.45)
        sphere(r, (x, rng.uniform(-0.25, 0.25), r * 0.25), SNOW, scale=(1.15, 0.95, 0.75), segs=14, rings=8)
    export("snow_heap.glb")


ALL = [ski_red, ski_blue, ski_yellow, slalom_red, slalom_blue, snow_net, ski_rack, sledge, piste_black, piste_blue, fire_bowl, snow_heap]

if __name__ == "__main__":
    only = [s for s in os.environ.get("ONLY", "").split(",") if s]
    for f in ALL:
        if only and f.__name__ not in only:
            continue
        rng.seed(9)
        f()
