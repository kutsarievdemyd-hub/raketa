"""THE FLEA MARKET on the lawn between the city and the harbour: the Unknown Mover on his plinth, the stalls with what's
on them, the gate, the strings of bulbs, and whoever buys anything and asks nothing (see arch_kit.py). Where all of it
stands, and what's paid for what: godot/scripts/market.gd.

    cd pivot-game/tools; ONLY=fm_mover blender -b --python make_market.py
"""
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from arch_kit import *  # noqa: E402,F401,F403
from make_country import (CHROME, CONC, DARK, INK, STEEL, WHITE, YEL)  # noqa: E402,F401
from make_hills import BLACK, WARM  # noqa: E402,F401
from make_shore import BLUE, RED, SUN, TEAL  # noqa: E402,F401

BRONZE = F("#7A5426", 0.42, 0.55)
BRONZE2 = F("#5C4224", 0.45, 0.55)
PATINA = F("#4F7F6A", 0.7, 0.2)
GRANITE = T("basalt", 1.6, "#C9BFB2", rough=0.6, grime=0.25)
SLAB = T("paving", 1.8, "#D9D1C2", grime=0.35)
WOOD = T("wood", 1.4, "#B98A5A", grime=0.35)
OLDWOOD = T("wood", 1.4, "#8A6A4A", grime=0.6)
CREAM = F("#F5EEDC", 0.75)
GREEN = F("#3F8F5B", 0.6)
PINK = F("#E88BA6", 0.65)
GOLD = F("#D9A63A", 0.35, 0.6)
CARD = T("cardboard", 1.0, "#E3C79A", grime=0.2)
HUES = ["#D8433B", "#2F7FB8", "#F2B21C", "#3F8F5B", "#E88BA6", "#23405E", "#EFE4CC", "#6FB7B0", "#9C4A2F"]


def hue(i, r=0.6):
    return F(HUES[i % len(HUES)], r)


def ball(r, at, m, sx=1.0, sy=1.0, sz=1.0, seg=12, rings=8):
    o = sphere(r, (0, 0, 0), m, segs=seg, rings=rings)
    o.data.transform(Matrix.Translation(at) @ Matrix.Diagonal((sx, sy, sz, 1.0)))
    return o


def moved(q, M):
    """These objects, taken somewhere else as they are."""
    bpy.context.view_layer.update()
    for b in q:
        b.data.transform(M @ b.matrix_world)
        b.location, b.rotation_euler, b.scale = (0, 0, 0), (0, 0, 0), (1, 1, 1)
    bpy.context.view_layer.update()
    return q


def cone(r0, r1, h, at, m, verts=14, rot=(0, 0, 0)):
    return cyl(r0, h, at, m, verts=verts, r2=r1, rot=rot)


def round_box(x0, x1, y0, y1, z0, z1, m):
    return bx(x0, x1, y0, y1, z0, z1, m, bevel=0.012, segments=1)


# ------------------------------------------------------------------ the monument

def grand(m, m2):
    """A grand piano, as such: its middle at the origin, its keys towards +y, its legs down to z = -0.7."""
    # its outline from above: straight on the left, the curve on the right
    pts = [(-0.74, 0.86), (0.74, 0.86), (0.74, 0.35)]
    for i in range(1, 12):
        t = i / 12
        pts.append((0.74 - 0.62 * (3 * t * t - 2 * t ** 3) - 0.10 * math.sin(math.pi * t), 0.35 - 1.15 * t))
    pts += [(0.02, -0.92), (-0.12, -1.02), (-0.36, -1.08), (-0.58, -1.04), (-0.72, -0.9), (-0.74, -0.7)]
    n = len(pts)

    def slab(p, z0, z1, mm):
        v = [(x, y, z0) for x, y in p] + [(x, y, z1) for x, y in p]
        k = len(p)
        return raw(v, [tuple(range(k - 1, -1, -1)), tuple(range(k, 2 * k))] + [(i, (i + 1) % k, k + (i + 1) % k, k + i) for i in range(k)], mm, "Slab")
    o = [slab(pts, 0.0, 0.32, m)]
    lid = slab([(x * 1.01, y * 1.01 if y < 0.5 else y - 0.3) for x, y in pts], 0.0, 0.025, m2)
    M = Matrix.Translation((-0.74, 0, 0.32)) @ Matrix.Rotation(rad(-38), 4, "Y") @ Matrix.Translation((0.74, 0, 0))
    lid.data.transform(M)
    o += [lid, beam((0.52, 0.0, 0.3), (0.28, 0.0, 1.08), 0.03, m2), bx(-0.7, 0.7, 0.4, 0.44, 0.32, 0.62, m2)]
    o += [bx(-0.72, 0.72, 0.84, 1.06, 0.04, 0.12, m), bx(-0.66, 0.66, 0.86, 1.04, 0.12, 0.145, F("#D9B777", 0.35, 0.5))]
    for i in range(18):
        x = -0.62 + i * 0.072
        if i % 7 not in (2, 6):
            o.append(bx(x, x + 0.032, 0.86, 0.96, 0.145, 0.165, m2))
    for x, y in ((-0.6, 0.7), (0.6, 0.7), (-0.42, -0.85)):
        o += [cone(0.05, 0.085, 0.62, (x, y, -0.31), m2, verts=10), ball(0.055, (x, y, -0.65), m, seg=10, rings=6)]
    o += [bx(-0.1, 0.1, 0.52, 0.56, -0.5, 0.0, m2), bx(-0.12, 0.12, 0.46, 0.72, -0.52, -0.48, m2)]
    return o


def cast(name, m, ratio):
    """A model of the game's, cast in bronze."""
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "godot", "assets", "models", name + ".glb"))
    got = [o for o in bpy.data.objects if o not in before]
    out = []
    for o in got:
        if o.type != "MESH":
            continue
        o.data = o.data.copy()
        o.data.transform(o.matrix_world)
        out.append((o.data, len(o.data.polygons)))
    v, f = [], []
    for me, _n in out:
        k = len(v)
        v += [tuple(p.co) for p in me.vertices]
        f += [tuple(k + i for i in p.vertices) for p in me.polygons]
    for o in got:
        bpy.data.objects.remove(o, do_unlink=True)
    o = raw(v, f, m, "Cast", smooth=True, angle=35.0, out=False)
    if ratio < 1.0:
        bpy.context.view_layer.objects.active = o
        o.select_set(True)
        bpy.ops.object.mode_set(mode="EDIT")
        bpy.ops.mesh.select_all(action="SELECT")
        bpy.ops.mesh.remove_doubles(threshold=0.0008)
        bpy.ops.object.mode_set(mode="OBJECT")
        d = o.modifiers.new("d", "DECIMATE")
        d.ratio = ratio
        bpy.ops.object.modifier_apply(modifier="d")
    return o


def fm_mover():
    """He's got it. One and a half times as big as he was, and so is the piano."""
    import numpy as np
    a = Arch("fm_mover")
    K = 1.55
    a.part("Step0", [cyl(3.0, 0.16, (0, 0, 0.08), SLAB, verts=48)], col=[(0, 0, 0.08, 4.25, 4.25, 0.16), (0, 0, 0.08, 5.5, 2.3, 0.16), (0, 0, 0.08, 2.3, 5.5, 0.16)], made="stone", fixed=True)
    a.part("Step1", [cyl(2.2, 0.16, (0, 0, 0.24), SLAB, verts=48)], col=[(0, 0, 0.24, 3.1, 3.1, 0.16), (0, 0, 0.24, 4.0, 1.7, 0.16), (0, 0, 0.24, 1.7, 4.0, 0.16)], made="stone", fixed=True)
    z0, z1 = 0.32, 2.0
    o = [bx(-0.95, 0.95, -0.95, 0.95, z0, z0 + 0.22, GRANITE, bevel=0.03), bx(-0.8, 0.8, -0.8, 0.8, z0 + 0.22, z1 - 0.16, GRANITE), bx(-0.92, 0.92, -0.92, 0.92, z1 - 0.16, z1, GRANITE, bevel=0.03)]
    for s, lines in ((1, (("THE UNKNOWN MOVER", 0.122), ("\"ONE TRIP,\" HE SAID.", 0.115), ("IT WAS.", 0.115))), (-1, (("LIFT WITH", 0.2), ("YOUR KNEES", 0.2)))):
        y = 0.8 * s
        o.append(bx(-0.68, 0.68, min(y, y + 0.03 * s), max(y, y + 0.03 * s), 0.74, 1.62, BRONZE2, bevel=0.01))
        for i, (t, h) in enumerate(lines):
            o.append(words(t, (0, y + 0.035 * s, 1.43 - i * 0.25 - (0.1 if s < 0 else 0.0)), h, F("#E7C98A", 0.4, 0.4), face=(0, s)))
    a.part("Plinth", o, col=[(0, 0, (z0 + z1) / 2, 1.8, 1.8, z1 - z0)], made="stone", spec=["burst", 9.0, 2600, [2, 2, 3]])
    d = np.load(os.path.join(os.path.dirname(os.path.abspath(__file__)), "statue_mover.npz"))
    v = d["v"].astype(float) / 4000.0 * K
    v[:, 2] += z1
    man = raw([tuple(p) for p in v], [tuple(int(i) for i in t) for t in d["f"]], BRONZE, "Man", smooth=True, angle=60.0, out=False)
    # the box his foot's on
    b = [bx(-0.42 * K, 0.10 * K, 0.10 * K, 0.52 * K, z1, z1 + 0.225 * K, BRONZE2, bevel=0.012), bx(-0.42 * K - 0.004, 0.10 * K + 0.004, 0.27 * K, 0.35 * K, z1, z1 + 0.225 * K + 0.004, PATINA)]
    # on the palm of his hand, a little askew, its legs in the air round his head
    M = Matrix.Translation((0.25 * K, 0.0, z1 + 1.735 * K)) @ Matrix.Rotation(rad(-6), 4, "Y") @ Matrix.Rotation(rad(5), 4, "X") @ Matrix.Rotation(rad(52), 4, "Z") @ Matrix.Scale(1.5, 4)
    piano = grand(BRONZE2, BRONZE)
    moved(piano, M)
    a.part("Man", [man] + b, col=[(0, 0.05, z1 + 0.82 * K, 0.75, 0.75, 1.64 * K)], made="metal", on=["Plinth"], spec=["fall", 6.0, 700])
    a.part("Piano", piano, col=[(0.25 * K, 0.0, z1 + 1.735 * K + 0.3, 2.2, 2.6, 0.6, (0, 0, rad(52)))], made="metal", on=["Man"], spec=["fall", 5.0, 900])
    # what one leaves for him
    for i, (x, y) in enumerate(((-1.3, 1.15), (1.25, 1.2), (0.2, 1.45))):
        q = []
        for k in range(5):
            t = k * 1.256 + i
            q += [tube([(x, y, 0.33), (x + 0.05 * math.cos(t), y + 0.05 * math.sin(t), 0.5), (x + 0.13 * math.cos(t), y + 0.13 * math.sin(t), 0.62)], 0.006, GREEN, n=4),
                  ball(0.045, (x + 0.13 * math.cos(t), y + 0.13 * math.sin(t), 0.64), hue((0, 2, 4)[i]), seg=8, rings=5)]
        a.part("Flowers%d" % i, q + [cone(0.075, 0.05, 0.2, (x, y, 0.42), hue(6 + i), verts=10)], made="glass", col=[(x, y, 0.5, 0.2, 0.2, 0.36)], spec=["fall", 1.0, 2])
    a.light(0, 4.6, 0.5, "#FFE3B0", 2.0, 11.0, night=True)
    a.light(0, -3.6, 0.5, "#FFE3B0", 1.2, 9.0, night=True)
    a.save()


# ------------------------------------------------------------------ the stalls

W, D = 3.0, 2.0                # what one of them takes up
TOP = 0.80                     # its table


def stall(name, c1, c2, title, goods, cloth=0, small=None):
    """Four posts, a striped roof, a table with a cloth; its front (+y) is where one haggles."""
    a = Arch(name)
    m1, m2 = F(c1, 0.8), F(c2, 0.8)
    posts = []
    for i, (x, y) in enumerate(((-W / 2, 0.75), (W / 2, 0.75), (-W / 2, -0.95), (W / 2, -0.95))):
        h = 2.36 if y > 0 else 2.72
        a.part("Post%d" % i, [bx(x - 0.03, x + 0.03, y - 0.03, y + 0.03, 0.0, h, WOOD), bx(x - 0.09, x + 0.09, y - 0.09, y + 0.09, 0.0, 0.05, STEEL)], col=[(x, y, h / 2, 0.09, 0.09, h)], made="wood", spec=["topple", 2.0, 9])
        posts.append("Post%d" % i)
    # the roof: stripes, each of them a solid slab; the scallops hang down in front
    n = 10
    o = []
    y0, y1, z0, z1 = -1.12, 1.22, 2.76, 2.27
    for i in range(n):
        x0 = -W / 2 - 0.16 + (W + 0.32) * i / n
        x1 = x0 + (W + 0.32) / n
        m = m1 if i % 2 == 0 else m2
        t = 0.022
        o.append(raw([(x0, y0, z0), (x1, y0, z0), (x1, y1, z1), (x0, y1, z1), (x0, y0, z0 + t), (x1, y0, z0 + t), (x1, y1, z1 + t), (x0, y1, z1 + t)],
                     [(0, 1, 2, 3), (7, 6, 5, 4), (0, 4, 5, 1), (1, 5, 6, 2), (2, 6, 7, 3), (3, 7, 4, 0)], m, "Stripe"))
        # (the end of a stripe: rounded, hanging)
        k = 6
        c = (x0 + x1) / 2
        r = (x1 - x0) / 2
        p = [(x0, z1 + 0.01)] + [(c - r * math.cos(math.pi * q / k), z1 - 0.14 - r * math.sin(math.pi * q / k)) for q in range(k + 1)] + [(x1, z1 + 0.01)]
        v = [(x, y1 - 0.004, z) for x, z in p] + [(x, y1 + 0.016, z) for x, z in p]
        q = len(p)
        o.append(raw(v, [tuple(range(q - 1, -1, -1)), tuple(range(q, 2 * q))] + [(i_, (i_ + 1) % q, q + (i_ + 1) % q, q + i_) for i_ in range(q)], m, "Scallop"))
    a.part("Roof", o, col=[(0, 0.05, 2.53, W + 0.3, 2.42, 0.06, (-math.atan2(z0 - z1, y1 - y0), 0, 0))], made="wood", on=posts, spec=["fall", 2.0, 16])
    cl = hue(cloth, 0.9)
    a.part("Table", [bx(-W / 2 + 0.12, W / 2 - 0.12, -0.05, 0.72, TOP - 0.03, TOP, cl), bx(-W / 2 + 0.12, W / 2 - 0.12, 0.695, 0.725, 0.08, TOP, cl), bx(-W / 2 + 0.12, -W / 2 + 0.15, -0.05, 0.72, 0.08, TOP, cl),
                     bx(W / 2 - 0.15, W / 2 - 0.12, -0.05, 0.72, 0.08, TOP, cl), bx(-1.2, 1.2, 0.0, 0.05, 0.0, TOP - 0.03, OLDWOOD)],
           col=[(0, 0.335, TOP / 2, W - 0.24, 0.78, TOP)], made="wood", spec=["burst", 2.6, 34, [3, 1, 2]])
    z = 0.47 if small else 0.43
    o = [bx(-1.3, 1.3, 0.73, 0.75, 0.2, 0.68, F("#2B2F36", 0.8)), words(title, (0, 0.754, z), min(0.33, 4.3 / max(len(title), 1)), CREAM)]
    if small:
        o.append(words(small, (0, 0.754, 0.27), min(0.12, 3.6 / len(small)), F("#F2B21C", 0.8)))
    a.part("Sign", o, col=[(0, 0.74, 0.44, 2.6, 0.03, 0.48)], made="wood", on=["Table"], spec=["fall", 2.0, 6])
    goods(a, random.Random(name))
    a.light(0, 0.1, 2.2, "#FFD79A", 1.1, 5.5, night=True)
    a.part("Bulb", [cyl(0.008, 0.28, (0, 0.1, 2.42), BLACK, verts=5), ball(0.045, (0, 0.1, 2.25), L("#FFD08A", 3.0, "#FFF3DA"), seg=10, rings=6)], on=["Roof"], ghost=True, made="glass")
    a.spot("who", 0.0, -0.62, 0.0, (0, 1))
    a.spot("ask", 0.0, 1.45, 0.0, (0, -1))
    a.save()


def on_table(a, name, o, kg=8, how="burst", bits=(3, 1, 2), made="glass"):
    a.part(name, o, made=made, on=["Table"], spec=[how, 1.6, kg, list(bits)], col=[(0, 0.35, TOP + 0.2, W - 0.4, 0.6, 0.4)])


def china(a, rng):
    P, B_ = F("#F4F6F8", 0.25), F("#3C6FB0", 0.3)
    o = []
    for i in range(6):
        x = -1.2 + i * 0.34
        o += [cyl(0.13, 0.014, (x, 0.14, TOP + 0.145), P, rot=(R90 - 0.25, 0, 0), verts=20), ringed(x, 0.152, TOP + 0.147, 0.115, B_)]
    for i in range(3):
        for k in range(4 + i):
            o.append(cyl(0.12 - 0.002 * k, 0.012, (0.98, 0.18 + i * 0.0 + 0.0, TOP + 0.008 + 0.0), P, verts=18)) if False else None
        x, y = -0.95 + i * 0.32, 0.47
        for k in range(4 + 2 * i):
            o.append(cyl(0.11 + 0.004 * math.sin(k * 2.1), 0.011, (x + 0.004 * math.cos(k * 3.0), y, TOP + 0.007 + k * 0.016), P if k % 3 else B_, verts=16))
    # teapots, cups, a tureen
    for x, y, r, m in ((0.15, 0.45, 0.10, P), (0.95, 0.42, 0.12, B_)):
        o += [ball(r, (x, y, TOP + r * 0.86), m, sz=0.86), ball(r * 0.18, (x, y, TOP + r * 1.86), GOLD, seg=8, rings=5), tube([(x + r * 0.8, y, TOP + r * 0.7), (x + r * 1.35, y, TOP + r * 1.0), (x + r * 1.6, y, TOP + r * 1.5)], r * 0.15, m, n=6),
              tube([(x - r * 0.75, y, TOP + r * 1.35), (x - r * 1.5, y, TOP + r * 1.25), (x - r * 1.45, y, TOP + r * 0.5), (x - r * 0.8, y, TOP + r * 0.4)], r * 0.1, m, n=6)]
    for i in range(6):
        x, y = 0.42 + (i % 3) * 0.13, 0.52 + (i // 3) * 0.12
        o += [cone(0.03, 0.042, 0.055, (x, y, TOP + 0.034), P if i % 2 else hue(4, 0.3), verts=12), cyl(0.055, 0.006, (x, y, TOP + 0.004), P, verts=14)]
    on_table(a, "China", o)


def ringed(x, y, z, r, m):
    """A thin hoop on a plate that leans."""
    q = spin([(r, -0.004), (r + 0.01, -0.004), (r + 0.01, 0.004), (r, 0.004), (r, -0.004)], m, axis="z", steps=20)
    q.data.transform(Matrix.Translation((x, y + 0.002, z)) @ Matrix.Rotation(R90 - 0.25, 4, "X"))
    return q


def face_clock(x, y, z, r, m, h, mi):
    o = [cyl(r, 0.05, (x, y, z), m, rot=(R90, 0, 0), verts=20), cyl(r * 0.84, 0.056, (x, y + 0.002, z), CREAM, rot=(R90, 0, 0), verts=20)]
    for ang, ln, w in ((h * 30 + mi * 0.5, 0.45, 0.012), (mi * 6, 0.7, 0.008)):
        t = rad(ang)
        o.append(beam((x, y + 0.033, z), (x - math.sin(t) * r * ln, y + 0.033, z + math.cos(t) * r * ln), w, BLACK))
    return o


def clocks(a, rng):
    o = []
    for i in range(5):
        x = -1.1 + i * 0.55
        h = 0.3 + 0.1 * (i % 3)
        o += [round_box(x - 0.13, x + 0.13, 0.06, 0.22, TOP, TOP + h, hue(i + 3, 0.5)), raw([(x - 0.17, 0.04, TOP + h), (x + 0.17, 0.04, TOP + h), (x, 0.04, TOP + h + 0.14), (x - 0.17, 0.24, TOP + h), (x + 0.17, 0.24, TOP + h), (x, 0.24, TOP + h + 0.14)],
              [(0, 2, 1), (3, 4, 5), (0, 1, 4, 3), (1, 2, 5, 4), (2, 0, 3, 5)], OLDWOOD, "Gable")]
        o += face_clock(x, 0.215, TOP + h - 0.14, 0.1, GOLD, rng.random() * 12, rng.randrange(60))
    for i in range(6):
        x, y = -1.05 + i * 0.41, 0.52
        m = hue(i, 0.35)
        o += face_clock(x, y, TOP + 0.105, 0.075, m, rng.random() * 12, rng.randrange(60))
        for s in (-1, 1):
            o += [ball(0.028, (x + s * 0.05, y, TOP + 0.185), CHROME, seg=8, rings=5), cyl(0.008, 0.05, (x + s * 0.045, y, TOP + 0.02), CHROME, rot=(0, s * 0.4, 0), verts=5)]
    on_table(a, "Clocks", o, made="wood")
    # the big one behind him, which is right twice a day
    b = [bx(0.86, 1.3, -0.9, -0.62, 0.0, 1.95, OLDWOOD)] + face_clock(1.08, -0.6, 1.62, 0.17, GOLD, 10, 9) + [bx(0.98, 1.18, -0.622, -0.612, 0.5, 1.3, BLACK), cyl(0.06, 0.02, (1.06, -0.605, 0.72), GOLD, rot=(R90, 0, 0), verts=14)]
    a.part("Tall", b, col="box", made="wood", spec=["topple", 2.5, 40])


def lamps(a, rng):
    o = []
    warm = L("#FFC46B", 2.4, "#FFE9C4")
    for i in range(7):
        x, y = -1.15 + i * 0.38, 0.2 + 0.28 * (i % 2)
        m = hue(i + 1, 0.4)
        o += [cyl(0.07, 0.02, (x, y, TOP + 0.01), GOLD if i % 2 else BLACK, verts=14), cyl(0.012, 0.24, (x, y, TOP + 0.13), GOLD, verts=6), ball(0.05, (x, y, TOP + 0.12), m, seg=10, rings=6)]
        if i % 3 == 0:
            o.append(cone(0.13, 0.06, 0.16, (x, y, TOP + 0.32), warm, verts=16))
        else:
            o += [cone(0.13, 0.07, 0.15, (x, y, TOP + 0.32), m, verts=16), cyl(0.118, 0.012, (x, y, TOP + 0.248), warm, verts=14)]
    on_table(a, "Lamps", o)
    b = []
    for s, m in ((-1, hue(0)), (1, hue(7))):
        x = s * 1.12
        b += [cyl(0.13, 0.03, (x, -0.7, 0.015), BLACK, verts=16), cyl(0.014, 1.5, (x, -0.7, 0.76), GOLD, verts=6), cone(0.21, 0.12, 0.24, (x, -0.7, 1.6), warm, verts=18)]
    a.part("Standing", b, col=[(-1.12, -0.7, 0.85, 0.3, 0.3, 1.7), (1.12, -0.7, 0.85, 0.3, 0.3, 1.7)], made="wood", spec=["topple", 1.6, 8])


def records(a, rng):
    o = []
    for c in range(4):
        x0 = -1.24 + c * 0.42
        o += [bx(x0, x0 + 0.36, 0.1, 0.12, TOP, TOP + 0.2, OLDWOOD), bx(x0, x0 + 0.36, 0.62, 0.64, TOP, TOP + 0.2, OLDWOOD), bx(x0, x0 + 0.015, 0.12, 0.62, TOP, TOP + 0.2, OLDWOOD), bx(x0 + 0.345, x0 + 0.36, 0.12, 0.62, TOP, TOP + 0.2, OLDWOOD)]
        for k in range(14):
            y = 0.14 + k * 0.034
            ln = 0.1 + 0.05 * math.sin(k * 1.7 + c)
            q = bx(x0 + 0.025, x0 + 0.335, -0.003, 0.003, 0.0, 0.31, hue(rng.randrange(9), 0.4))
            q.data.transform(Matrix.Translation((0, y, TOP + 0.01)) @ Matrix.Rotation(-ln, 4, "X"))
            o.append(q)
    # the gramophone, and its horn
    x = 0.92
    o += [round_box(x - 0.2, x + 0.2, 0.2, 0.6, TOP, TOP + 0.17, OLDWOOD), cyl(0.155, 0.012, (x, 0.4, TOP + 0.186), BLACK, verts=24), cyl(0.05, 0.015, (x, 0.4, TOP + 0.187), RED, verts=14)]
    prof = [(0.02, 0.0), (0.03, 0.16), (0.07, 0.3), (0.16, 0.4), (0.24, 0.44), (0.235, 0.455), (0.15, 0.42), (0.055, 0.31), (0.015, 0.16), (0.008, 0.0)]
    h = lathe_shell(prof, GOLD, steps=20)
    h.data.transform(Matrix.Translation((x - 0.02, 0.14, TOP + 0.36)) @ Matrix.Rotation(rad(-58), 4, "X"))
    o += [h, tube([(x + 0.05, 0.36, TOP + 0.2), (x + 0.02, 0.2, TOP + 0.24), (x - 0.02, 0.14, TOP + 0.37)], 0.012, GOLD, n=6)]
    on_table(a, "Records", o, made="wood")


def portrait(x, y, z, w, h, i, lean=0.12):
    """Somebody's grandparent: nobody knows whose."""
    skin = F(("#E9B793", "#C98F68", "#F0CDB0", "#8E5B3E")[i % 4], 0.7)
    bg = F(("#4B6B57", "#5A3E36", "#39506B", "#7A6A3C", "#6B3A3A")[i % 5], 0.8)
    q = [bx(-w / 2, w / 2, -0.02, 0.012, 0, h, GOLD if i % 2 else OLDWOOD), bx(-w / 2 + 0.03, w / 2 - 0.03, 0.0, 0.017, 0.03, h - 0.03, bg)]
    c = h * 0.6
    q += [ball(w * 0.17, (0, 0.017, c), skin, sy=0.12, sz=1.25, seg=14, rings=8), ball(w * 0.29, (0, 0.017, h * 0.2), hue(i * 2 + 5), sy=0.08, sz=0.72, seg=14, rings=6)]
    hair = F(("#2B2320", "#C9C2B8", "#7A4A2A", "#E8E2D6")[(i * 3) % 4], 0.9)
    q += [ball(w * 0.18, (0, 0.016, c + w * 0.11), hair, sy=0.12, sz=0.72, seg=12, rings=6)]
    q += [ball(w * 0.022, (s * w * 0.06, 0.04, c + w * 0.02), BLACK, sy=0.4, seg=6, rings=4) for s in (-1, 1)]
    if i % 3 != 1:
        q.append(bx(-w * 0.1, w * 0.1, 0.03, 0.045, c - w * 0.1, c - w * 0.06, hair))        # (the moustache)
    else:
        q += [ball(w * 0.03, (0, 0.03, c - w * 0.1), RED, sy=0.4, sz=0.5, seg=8, rings=4)]
    M = Matrix.Translation((x, y, z)) @ Matrix.Rotation(lean, 4, "X")
    moved(q, M)
    return q


def portraits(a, rng):
    o = []
    for i in range(5):
        o += portrait(-1.08 + i * 0.54, 0.16, TOP, 0.42, 0.54 - 0.06 * (i % 2), i)
    for i in range(4):
        o += portrait(-0.9 + i * 0.58, 0.5, TOP, 0.22, 0.27, i + 5, 0.25)
    on_table(a, "Family", o, made="wood")
    b = []
    for i in range(3):
        b += portrait(-0.95 + i * 0.95, -0.93, 1.05, 0.62, 0.78, i + 9, 0.0)
    a.part("Wall", [bx(-1.44, 1.44, -0.97, -0.945, 0.9, 1.95, F("#5A3E36", 0.9))] + b, col=[(0, -0.95, 1.42, 2.88, 0.06, 1.05)], made="wood", on=["Post2", "Post3"], spec=["fall", 2.0, 25])


def books(a, rng):
    o = []
    for i in range(9):
        x, y = -1.12 + (i % 5) * 0.56 + (0.28 if i > 4 else 0), 0.2 + 0.3 * (i // 5)
        z = TOP
        for k in range(3 + (i * 7) % 6):
            t = 0.025 + 0.02 * rng.random()
            q = bx(-0.1, 0.1, -0.07, 0.07, 0, t, hue(rng.randrange(9), 0.8))
            p = bx(-0.094, 0.103, -0.063, 0.063, 0.004, t - 0.004, CREAM)
            M = Matrix.Translation((x, y, z)) @ Matrix.Rotation(rng.uniform(-0.5, 0.5), 4, "Z")
            q.data.transform(M)
            p.data.transform(M)
            o += [q, p]
            z += t
    on_table(a, "Books", o, made="wood", kg=20)
    b = [bx(-1.3, 1.3, -0.95, -0.92, 0.1, 1.8, OLDWOOD)]
    for r in range(3):
        z = 0.35 + r * 0.5
        b.append(bx(-1.3, 1.3, -0.92, -0.72, z - 0.03, z, OLDWOOD))
        x = -1.26
        while x < 1.2:
            w = rng.uniform(0.03, 0.07)
            h = rng.uniform(0.2, 0.34)
            if rng.random() > 0.08:
                b.append(bx(x, x + w - 0.004, -0.9, -0.76, z, z + h, hue(rng.randrange(9), 0.8)))
            x += w
    a.part("Shelf", b, col=[(0, -0.83, 0.95, 2.6, 0.22, 1.75)], made="wood", spec=["topple", 2.2, 60])


def hats(a, rng):
    o = []

    def hat(x, y, z, i):
        m, band = hue(i, 0.9), hue(i + 4, 0.8)
        k = i % 4
        if k == 0:      # a bowler
            return [cyl(0.15, 0.012, (x, y, z + 0.006), m, verts=20), ball(0.1, (x, y, z + 0.04), m, sz=0.95), cyl(0.102, 0.025, (x, y, z + 0.03), band, verts=18)]
        if k == 1:      # a topper
            return [cyl(0.15, 0.012, (x, y, z + 0.006), m, verts=20), cone(0.09, 0.1, 0.19, (x, y, z + 0.1), m, verts=18), cyl(0.094, 0.03, (x, y, z + 0.03), band, verts=18)]
        if k == 2:      # straw
            return [cyl(0.19, 0.012, (x, y, z + 0.006), F("#E7CF94", 0.9), verts=20), cone(0.1, 0.085, 0.1, (x, y, z + 0.06), F("#E7CF94", 0.9), verts=18), cyl(0.102, 0.028, (x, y, z + 0.028), band, verts=18)]
        return [cone(0.12, 0.004, 0.34, (x, y, z + 0.17), m, verts=16), ball(0.03, (x, y, z + 0.35), CREAM, seg=8, rings=5), cyl(0.126, 0.03, (x, y, z + 0.015), CREAM, verts=16)]
    for i in range(6):
        x, y = -1.1 + i * 0.44, 0.22 + 0.28 * (i % 2)
        h = 0.18 if i % 2 == 0 else 0.03
        o += [cyl(0.012, h, (x, y, TOP + h / 2), WOOD, verts=6), cyl(0.06, 0.015, (x, y, TOP + 0.008), WOOD, verts=12)] + hat(x, y, TOP + h, i)
    on_table(a, "Hats", o, made="wood", kg=4)
    b = [cyl(0.02, 1.9, (-1.2, -0.75, 0.95), WOOD, verts=8), cyl(0.2, 0.04, (-1.2, -0.75, 0.02), WOOD, verts=14)]
    for i in range(5):
        t = i * 2.4
        b += hat(-1.2 + 0.15 * math.cos(t), -0.75 + 0.15 * math.sin(t), 0.8 + i * 0.26, i + 2)
    a.part("Tree", b, col=[(-1.2, -0.75, 1.0, 0.4, 0.4, 2.0)], made="wood", spec=["topple", 1.6, 9])


def toys(a, rng):
    o = []
    fur = [F("#A8713F", 0.95), F("#D9B27A", 0.95), F("#6B4A33", 0.95), F("#E9E2D2", 0.95)]
    for i in range(5):      # bears, in order of size
        x, y, k = -1.1 + i * 0.34, 0.18, 0.7 + 0.12 * i
        m = fur[i % 4]
        o += [ball(0.085 * k, (x, y, TOP + 0.085 * k), m), ball(0.065 * k, (x, y + 0.01, TOP + 0.21 * k), m), ball(0.03 * k, (x, y + 0.06 * k, TOP + 0.2 * k), fur[(i + 1) % 4], seg=8, rings=5)]
        for s in (-1, 1):
            o += [ball(0.024 * k, (x + s * 0.05 * k, y, TOP + 0.265 * k), m, seg=8, rings=5), ball(0.032 * k, (x + s * 0.07 * k, y + 0.07 * k, TOP + 0.035 * k), m, seg=8, rings=5), ball(0.028 * k, (x + s * 0.09 * k, y + 0.03 * k, TOP + 0.12 * k), m, seg=8, rings=5),
                  ball(0.008 * k, (x + s * 0.025 * k, y + 0.066 * k, TOP + 0.225 * k), BLACK, seg=6, rings=4)]
    for i in range(3):      # robots
        x, y = 0.68 + i * 0.27, 0.2
        m = hue((1, 0, 7)[i], 0.3)
        o += [round_box(x - 0.06, x + 0.06, y - 0.04, y + 0.04, TOP + 0.09, TOP + 0.23, m), round_box(x - 0.045, x + 0.045, y - 0.035, y + 0.035, TOP + 0.24, TOP + 0.32, CHROME), cyl(0.004, 0.05, (x, y, TOP + 0.345), BLACK, verts=5), ball(0.01, (x, y, TOP + 0.37), RED, seg=6, rings=4)]
        for s in (-1, 1):
            o += [bx(x + s * 0.035 - 0.02, x + s * 0.035 + 0.02, y - 0.03, y + 0.04, TOP, TOP + 0.09, STEEL), bx(x + s * 0.075 - 0.012, x + s * 0.075 + 0.012, y - 0.015, y + 0.05, TOP + 0.13, TOP + 0.155, STEEL), ball(0.012, (x + s * 0.02, y + 0.037, TOP + 0.285), SUN, seg=6, rings=4)]
    x = -1.1                # a train
    for i in range(5):
        m = hue(i, 0.5)
        o += [round_box(x - 0.09, x + 0.09, 0.48, 0.58, TOP + 0.035, TOP + (0.12 if i else 0.14), m)]
        o += [cyl(0.025, 0.12, (x + s * 0.05, 0.53, TOP + 0.025), BLACK, rot=(R90, 0, 0), verts=10) for s in (-1, 1)]
        if i == 0:
            o += [cyl(0.02, 0.07, (x - 0.05, 0.53, TOP + 0.17), GOLD, verts=8), round_box(x + 0.01, x + 0.09, 0.485, 0.575, TOP + 0.14, TOP + 0.2, m)]
        x += 0.215
    for i in range(6):
        o.append(ball(0.05, (0.2 + i * 0.12, 0.5 + 0.05 * (i % 2), TOP + 0.05), hue(i + 2, 0.35), seg=12, rings=8))
    on_table(a, "Toys", o, made="wood", kg=6)


def shoes(a, rng):
    o = []
    for r in range(2):
        for i in range(9):
            x, y = -1.18 + i * 0.29, 0.22 + r * 0.3
            m = hue(i * 2 + r * 3, 0.45)
            q = [round_box(-0.045, 0.045, -0.12, 0.03, 0.012, 0.075, m), ball(0.052, (0, 0.05, 0.032), m, sy=1.5, sz=0.75, seg=10, rings=6), round_box(-0.05, 0.05, -0.125, 0.125, 0.0, 0.014, BLACK), cyl(0.032, 0.02, (0, -0.075, 0.078), DARK, verts=10)]
            if (i + r) % 4 == 0:
                q.append(cone(0.045, 0.05, 0.14, (0, -0.07, 0.14), m, verts=12))         # a boot
            M = Matrix.Translation((x, y, TOP)) @ Matrix.Rotation(rng.uniform(-0.25, 0.25), 4, "Z")
            moved(q, M)
            o += q
    on_table(a, "Shoes", o, made="wood", kg=9)


def cardoors(a, rng):
    """All of them were on the road this morning."""
    o = [bx(-1.3, 1.3, 0.1, 0.14, TOP, TOP + 0.05, STEEL)]
    for i in range(6):
        x = -1.08 + i * 0.42
        m = hue((0, 1, 2, 6, 3, 7)[i], 0.3)
        y = 0.12 + 0.02 * (i % 2)
        q = [raw([(-0.46, 0, 0.06), (0.42, 0, 0.06), (0.48, 0, 0.62), (0.42, 0, 0.64), (-0.46, 0, 0.64)] + [(-0.46, 0.05, 0.06), (0.42, 0.05, 0.06), (0.48, 0.05, 0.62), (0.42, 0.05, 0.64), (-0.46, 0.05, 0.64)],
                 [(4, 3, 2, 1, 0), (5, 6, 7, 8, 9)] + [(k, (k + 1) % 5, 5 + (k + 1) % 5, 5 + k) for k in range(5)], m, "Door"),
             tube([(-0.43, 0.025, 0.64), (-0.40, 0.025, 0.98), (0.10, 0.025, 1.02), (0.40, 0.025, 0.64)], 0.022, m, n=6), round_box(0.18, 0.32, 0.05, 0.075, 0.5, 0.53, CHROME), bx(-0.44, 0.44, 0.05, 0.056, 0.3, 0.33, CHROME)]
        M = Matrix.Translation((x, y, TOP - 0.02)) @ Matrix.Rotation(rad(62), 4, "Z") @ Matrix.Scale(0.62, 4)
        moved(q, M)
        o += q
    on_table(a, "Doors", o, made="metal", kg=60, how="fall")
    b = []
    for i in range(5):      # and what else fell off
        b += [cyl(0.2, 0.05, (-1.0 + i * 0.5, -0.9, 0.2 + 0.42 * (i % 2)), CHROME, rot=(R90 - 0.1, 0, 0), verts=18), cyl(0.06, 0.07, (-1.0 + i * 0.5, -0.89, 0.2 + 0.42 * (i % 2)), STEEL, rot=(R90 - 0.1, 0, 0), verts=10)]
    a.part("Caps", b + [bx(-1.4, 1.4, -0.97, -0.94, 0.0, 1.0, OLDWOOD)], col=[(0, -0.93, 0.5, 2.8, 0.1, 1.0)], made="metal", spec=["topple", 1.6, 25])


def fm_stall_china(): stall("fm_stall_china", "#2F7FB8", "#F5EEDC", "FINE CHINA", china, 6, "SLIGHTLY CHIPPED. SLIGHTLY.")
def fm_stall_clocks(): stall("fm_stall_clocks", "#3F8F5B", "#F5EEDC", "CLOCKS", clocks, 1, "ONE OF THEM IS RIGHT")
def fm_stall_lamps(): stall("fm_stall_lamps", "#F2B21C", "#F5EEDC", "BRIGHT IDEAS", lamps, 5, "GENIES EXTRA")
def fm_stall_records(): stall("fm_stall_records", "#D8433B", "#F5EEDC", "BROKEN RECORDS", records, 2, "BROKEN RECORDS. BROKEN RECORDS.")
def fm_stall_portraits(): stall("fm_stall_portraits", "#23405E", "#EFE4CC", "OTHER PEOPLE'S GRANDPARENTS", portraits, 0, "ADOPT ONE TODAY")
def fm_stall_books(): stall("fm_stall_books", "#6FB7B0", "#F5EEDC", "BOOKS", books, 8, "LAST PAGE SOLD SEPARATELY")
def fm_stall_hats(): stall("fm_stall_hats", "#E88BA6", "#F5EEDC", "HATS", hats, 3, "ONE SIZE FITS NOBODY")
def fm_stall_toys(): stall("fm_stall_toys", "#F2B21C", "#D8433B", "TOYS (HAUNTED, 2 LEFT)", toys, 7)
def fm_stall_shoes(): stall("fm_stall_shoes", "#9C4A2F", "#EFE4CC", "LEFT SHOES ONLY", shoes, 5, "THE RIGHT ONES ARE IN COURT")
def fm_stall_doors(): stall("fm_stall_doors", "#2B2F36", "#F2B21C", "CAR DOORS", cardoors, 6, "FRESH OFF THE ROAD THIS MORNING")


# ------------------------------------------------------------------ whoever buys

def fm_buyer():
    """A hut with a hatch, a square to put it on, a dial that says what it's worth. No receipts."""
    a = Arch("fm_buyer")
    S_ = T("siding", 1.6, "#3F7F8C", grime=0.5)
    # the scales one puts it on, in front (+y)
    a.part("Plate", [bx(-1.9, 1.9, 1.5, 5.3, 0.0, 0.1, STEEL), bx(-1.75, 1.75, 1.65, 5.15, 0.1, 0.13, T("metal", 1.2, "#8E979C", grime=0.6))], col=[(0, 3.4, 0.065, 3.8, 3.8, 0.13)], made="metal", fixed=True)
    o = []
    for x0, x1, y0, y1 in ((-1.9, 1.9, 1.5, 1.62), (-1.9, 1.9, 5.18, 5.3), (-1.9, -1.78, 1.62, 5.18), (1.78, 1.9, 1.62, 5.18)):
        o.append(bx(x0, x1, y0, y1, 0.1, 0.135, YEL))
    t = words("PUT IT HERE", (0, 0, 0), 0.5, YEL)
    t.data.transform(Matrix.Translation((0, 3.4, 0.134)) @ Matrix.Rotation(-R90, 4, "X") @ t.matrix_world)
    t.matrix_world = Matrix.Identity(4)
    a.part("Lines", o + [t], ghost=True, made="metal", fixed=True)
    # the hut
    Z, H = 0.12, 2.5
    a.part("Floor", [bx(-2.4, 2.4, -1.6, 0.9, 0.0, Z, WOOD)], col="box", made="wood", fixed=True)
    a.part("Back", [bx(-2.4, 2.4, -1.6, -1.5, Z, Z + H, S_)], col="box", made="wood", spec=["burst", 4.0, 160, [4, 1, 2]])
    for s, n in ((-1, "Left"), (1, "Right")):
        a.part(n, [bx(min(s * 2.4, s * 2.3), max(s * 2.4, s * 2.3), -1.5, 0.9, Z, Z + H, S_)], col="box", made="wood", spec=["burst", 4.0, 90, [1, 2, 2]])
    a.part("Front", [bx(-2.3, 2.3, 0.8, 0.9, Z, Z + 1.0, S_), bx(-2.3, -1.7, 0.8, 0.9, Z + 1.0, Z + H, S_), bx(1.7, 2.3, 0.8, 0.9, Z + 1.0, Z + H, S_), bx(-1.7, 1.7, 0.8, 0.9, Z + 2.15, Z + H, S_)],
           col=[(0, 0.85, Z + 0.5, 4.6, 0.1, 1.0), (-2.0, 0.85, Z + H / 2, 0.6, 0.1, H), (2.0, 0.85, Z + H / 2, 0.6, 0.1, H), (0, 0.85, Z + 2.32, 3.4, 0.1, 0.35)], made="wood", spec=["burst", 4.0, 120, [4, 1, 2]])
    a.part("Counter", [bx(-1.8, 1.8, 0.62, 1.2, Z + 1.0, Z + 1.06, WOOD), bx(-1.5, -1.05, 0.7, 1.0, Z + 1.06, Z + 1.34, F("#C9A24A", 0.4, 0.5)), bx(-1.45, -1.1, 0.8, 1.05, Z + 1.06, Z + 1.12, BLACK), bx(0.9, 1.4, 0.72, 1.02, Z + 1.06, Z + 1.09, CREAM)],
           col=[(0, 0.91, Z + 1.03, 3.6, 0.58, 0.07)], made="wood", on=["Front"], spec=["fall", 3.0, 25])
    zr = Z + H
    walls = ["Back", "Left", "Right", "Front"]
    a.part("Roof", [bx(-2.7, 2.7, -1.85, 1.75, zr, zr + 0.1, T("metal", 1.4, "#B4483C", grime=0.6)), bx(-2.72, 2.72, 1.72, 1.78, zr - 0.12, zr + 0.12, CREAM)], col=[(0, -0.05, zr + 0.05, 5.4, 3.6, 0.1)], made="metal", on=walls, spec=["fall", 3.0, 140])
    o = [bx(-2.65, 2.65, 0.55, 0.65, zr + 0.35, zr + 1.95, F("#F5EEDC", 0.7)), words("WE BUY ANYTHING.", (0, 0.655, zr + 1.5), 0.55, RED), words("WE ASK NOTHING.", (0, 0.655, zr + 0.98), 0.55, INK), words("(YOU DIDN'T GET THIS FROM US)", (0, 0.655, zr + 0.58), 0.19, INK),
         bx(-2.65, 2.65, 0.52, 0.55, zr + 0.35, zr + 1.95, OLDWOOD), words("CLOSED.", (1.1, 0.515, zr + 1.25), 0.4, CREAM, face=(0, -1)), words("THE OTHER", (-1.1, 0.515, zr + 1.4), 0.25, CREAM, face=(0, -1)), words("SIDE ISN'T.", (-1.1, 0.515, zr + 1.08), 0.25, CREAM, face=(0, -1))]
    for x in (-2.2, 0.0, 2.2):
        o += [bx(x - 0.04, x + 0.04, 0.46, 0.54, zr + 0.1, zr + 1.95, STEEL), beam((x, -0.4, zr + 0.1), (x, 0.48, zr + 1.4), 0.05, STEEL)]
    a.part("Board", o, col=[(0, 0.6, zr + 1.05, 5.3, 0.14, 1.8)], made="wood", on=["Roof"], spec=["fall", 2.5, 60])
    for i in range(9):
        x = -2.55 + i * 0.6375
        a.part("Lamp%d" % i, [ball(0.05, (x, 0.68, zr + 2.0), L("#FFD08A", 3.0, "#FFF3DA"), seg=8, rings=6)], on=["Board"], ghost=True, made="glass")
    # the dial on its post: the hand is the game's (spot "dial")
    x, y = 2.35, 2.2
    a.part("Post", [cyl(0.22, 0.1, (x, y, 0.05), STEEL, verts=18), cyl(0.06, 1.75, (x, y, 0.95), F("#B4483C", 0.5), verts=12)], col=[(x, y, 0.9, 0.2, 0.2, 1.8)], made="metal", spec=["topple", 3.5, 60])
    o = [cyl(0.72, 0.2, (x, y, 2.45), F("#B4483C", 0.4), rot=(R90, 0, 0), verts=36), cyl(0.64, 0.21, (x, y + 0.002, 2.45), CREAM, rot=(R90, 0, 0), verts=36)]
    for i, s in enumerate(("NO", "$10", "$50", "$100", "$500", "OH.")):
        t = rad(-130 + i * 52)
        px, pz = x - math.sin(t) * 0.46, 2.45 + math.cos(t) * 0.46
        o.append(words(s, (px, y + 0.112, pz), 0.14, INK if i else RED))
        o.append(beam((x - math.sin(t) * 0.57, y + 0.11, 2.45 + math.cos(t) * 0.57), (x - math.sin(t) * 0.63, y + 0.11, 2.45 + math.cos(t) * 0.63), 0.012, INK))
    a.part("Dial", o, col=[(x, y, 2.45, 1.4, 0.24, 1.4)], made="metal", on=["Post"], spec=["fall", 3.0, 45])
    a.spot("dial", x, y + 0.125, 2.45)
    a.spot("plate", 0.0, 3.4, 0.13)
    a.spot("who", 0.0, 0.25, Z, (0, 1))
    a.spot("words", 0.0, 0.95, Z + 1.95)
    # what's behind him: he didn't ask either
    rng = random.Random(7)
    o = [bx(-2.2, 2.2, -1.45, -1.05, 0.9, 0.94, WOOD), bx(-2.2, 2.2, -1.45, -1.05, 1.6, 1.64, WOOD)]
    for z in (0.94, 1.64):
        q = -2.1
        while q < 2.0:
            w, h = rng.uniform(0.18, 0.4), rng.uniform(0.15, 0.5)
            o.append(round_box(q, q + w, -1.4, -1.12, z, z + h, CARD if rng.random() < 0.45 else hue(rng.randrange(9))))
            q += w + rng.uniform(0.03, 0.2)
    a.part("Shelves", o, col=[(0, -1.25, 1.3, 4.4, 0.4, 1.0)], made="wood", on=["Back"], spec=["burst", 2.5, 60, [4, 1, 2]])
    o = [bx(-3.35, -2.55, 0.9, 0.96, 0.0, 1.25, OLDWOOD), bx(-3.3, -2.6, 0.955, 0.965, 0.35, 1.2, BLACK)]
    for i, s in enumerate(("TODAY:", "PIANOS", "TOMORROW:", "MORE PIANOS")):
        o.append(words(s, (-2.95, 0.968, 1.08 - i * 0.19), 0.11 if i % 2 == 0 else 0.13, CREAM if i % 2 == 0 else SUN))
    a.part("Easel", o, col="box", made="wood", spec=["shove", 1.5, 8])
    a.light(0, 1.6, zr - 0.2, "#FFD79A", 1.6, 9.0, night=True)
    a.light(0, 2.2, zr + 1.6, "#FFE9C4", 1.4, 8.0, night=True)
    a.save()


# ------------------------------------------------------------------ what's round it

def fm_gate():
    a = Arch("fm_gate")
    legs = []
    for i, x in enumerate((-3.3, 3.3)):
        a.part("Leg%d" % i, [bx(x - 0.25, x + 0.25, -0.25, 0.25, 0.0, 0.35, SLAB), bx(x - 0.1, x + 0.1, -0.1, 0.1, 0.35, 4.3, WOOD)] + [bx(x - 0.115, x + 0.115, -0.115, 0.115, 0.6 + k * 0.7, 0.85 + k * 0.7, RED) for k in range(5)],
               col=[(x, 0, 2.15, 0.26, 0.26, 4.3)], made="wood", spec=["topple", 4.0, 120])
        legs.append("Leg%d" % i)
    n = 18
    o = []
    for i in range(n):          # the banner sags
        def sag(k):
            u = k / n * 2 - 1
            return -3.2 + 6.4 * k / n, 3.05 + 0.35 * u * u
        (x0, za), (x1, zb) = sag(i), sag(i + 1)
        o.append(raw([(x0, -0.02, za), (x1, -0.02, zb), (x1, -0.02, zb + 0.95), (x0, -0.02, za + 0.95), (x0, 0.02, za), (x1, 0.02, zb), (x1, 0.02, zb + 0.95), (x0, 0.02, za + 0.95)],
                     [(0, 1, 2, 3), (7, 6, 5, 4), (0, 4, 5, 1), (2, 6, 7, 3), (1, 5, 6, 2), (3, 7, 4, 0)], CREAM, "Cloth"))
    for s in (1, -1):
        o += [words("FLEA MARKET", (0, 0.027 * s, 3.62), 0.62, RED, face=(0, s)), words("NO FLEAS. WE CHECKED.", (0, 0.027 * s, 3.2), 0.2, INK, face=(0, s))]
    a.part("Banner", o, col=[(0, 0, 3.65, 6.4, 0.1, 1.0)], made="wood", on=legs, spec=["fall", 2.5, 12])
    a.save()


def fm_lights():
    """Two poles, a wire with bulbs and little flags between them: twelve metres of it, along x."""
    a = Arch("fm_lights")
    poles = []
    for i, x in enumerate((-6.0, 6.0)):
        a.part("Pole%d" % i, [cyl(0.05, 4.2, (x, 0, 2.1), WOOD, verts=8), cyl(0.16, 0.14, (x, 0, 0.07), SLAB, verts=12), ball(0.07, (x, 0, 4.24), GOLD, seg=8, rings=6)], col=[(x, 0, 2.1, 0.12, 0.12, 4.2)], made="wood", spec=["topple", 2.2, 22])
        poles.append("Pole%d" % i)
    z = lambda x: 3.55 + 0.6 * (x / 6.0) ** 2           # noqa: E731
    o = [tube([(x, 0, z(x)) for x in [-6 + k * 1.0 for k in range(13)]], 0.008, BLACK, n=4)]
    for i in range(16):
        x = -5.6 + i * 0.7467
        o += [cyl(0.018, 0.05, (x, 0, z(x) - 0.03), BLACK, verts=6), ball(0.042, (x, 0, z(x) - 0.085), L("#FFD08A", 3.2, "#FFF3DA"), seg=8, rings=6)]
        if i < 15:
            u = x + 0.373
            w = 0.13
            o.append(raw([(u - w, -0.006, z(u)), (u + w, -0.006, z(u)), (u, -0.006, z(u) - 0.27), (u - w, 0.006, z(u)), (u + w, 0.006, z(u)), (u, 0.006, z(u) - 0.27)],
                         [(0, 1, 2), (5, 4, 3), (0, 3, 4, 1), (1, 4, 5, 2), (2, 5, 3, 0)], hue(i, 0.85), "Flag"))
    a.part("Wire", o, made="glass", on=poles, ghost=True, spec=["fall", 1.0, 6])
    a.light(-3.0, 0, 3.4, "#FFD79A", 1.0, 7.0, night=True)
    a.light(3.0, 0, 3.4, "#FFD79A", 1.0, 7.0, night=True)
    a.save()


def fm_blanket():
    """Somebody without a stall: a blanket, and whatever was in the attic."""
    a = Arch("fm_blanket")
    rng = random.Random(3)
    a.part("Cloth", [bx(-1.3, 1.3, -0.8, 0.8, 0.0, 0.012, T("rug", 1.6, "#D9A25B")), bx(-1.22, 1.22, -0.72, 0.72, 0.012, 0.016, T("carpet", 1.0, "#8E3B36"))], ghost=True, made="wood", fixed=True)
    o = []
    for i in range(12):
        x, y = -1.0 + (i % 6) * 0.4, -0.35 + (i // 6) * 0.6
        k = rng.randrange(5)
        m = hue(rng.randrange(9), 0.5)
        if k == 0:
            o += [cone(0.06, 0.09, 0.2, (x, y, 0.116), m, verts=12)]
        elif k == 1:
            o += [round_box(x - 0.1, x + 0.1, y - 0.07, y + 0.07, 0.016, 0.14, m), cyl(0.03, 0.02, (x, y + 0.075, 0.08), BLACK, rot=(R90, 0, 0), verts=10)]
        elif k == 2:
            o += [ball(0.08, (x, y, 0.09), m), cyl(0.02, 0.06, (x, y, 0.19), GOLD, verts=8)]
        elif k == 3:
            o += [bx(x - 0.12, x + 0.12, y - 0.09, y + 0.09, 0.016, 0.05, m), bx(x - 0.1, x + 0.1, y - 0.07, y + 0.07, 0.05, 0.09, hue(rng.randrange(9)))]
        else:
            o += [cyl(0.1, 0.02, (x, y, 0.026), CREAM, verts=16), cone(0.05, 0.07, 0.07, (x, y, 0.07), m, verts=12)]
    a.part("Things", o, col=[(0, 0, 0.1, 2.2, 1.0, 0.2)], made="glass", spec=["shove", 0.8, 6])
    a.part("Price", [bx(0.95, 1.25, 0.5, 0.52, 0.016, 0.24, CARD), words("$1 OR", (1.1, 0.523, 0.18), 0.07, INK), words("A SOFA", (1.1, 0.523, 0.09), 0.07, INK)], col="box", made="wood", spec=["shove", 0.8, 1])
    a.spot("who", 0.0, -1.15, 0.0, (0, 1))
    a.save()


ALL = {f.__name__: f for f in (fm_mover, fm_stall_china, fm_stall_clocks, fm_stall_lamps, fm_stall_records, fm_stall_portraits, fm_stall_books, fm_stall_hats, fm_stall_toys, fm_stall_shoes, fm_stall_doors,
                               fm_buyer, fm_gate, fm_lights, fm_blanket)}
if __name__ == "__main__":
    main(ALL)
