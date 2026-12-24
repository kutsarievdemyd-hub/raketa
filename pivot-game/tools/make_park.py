"""LAVALAND, the amusement park at the foot of the volcano: the rides (see arch_kit.py; scripts/park.gd makes them go)

    cd pivot-game/tools; ONLY=vp_wheel blender -b --python make_park.py
What turns or swings is a model of its own, its origin where it's hung up; the floor of a gondola, a deck
or a boat is given in rides.gd as well.
"""
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from arch_kit import *  # noqa: E402,F401,F403
from make_country import BOARDS, CHROME, CONC, CREAM, DARK, DARKWOOD, INK, LOG, OLD, STEEL, STONE, TIMBER, WHITE, YEL, gable, roof_y  # noqa: E402,F401

RED = F("#D8362E", 0.4)
BLUE = F("#2B6CB0", 0.4)
SKY = F("#4DB3E6", 0.4)
TEAL = F("#1E9E94", 0.4)
GREEN = F("#3E8E5A", 0.5)
LIME = F("#8CC63F", 0.45)
PINK = F("#F26CA7", 0.45)
BLACK = F("#1E2024", 0.75)
TYRE = F("#25272B", 0.95)
PLANK = T("planks", 2.4, "#A8794E", grime=0.4)
CARD = T("cardboard", 1.4, "#F2D9B4", grime=0.3)
CARD2 = T("cardboard", 1.4, "#D9BC90", grime=0.3)
TAPE = F("#E8D9A8", 0.35)
BASALT = T("basalt", 4.0, "#6A5C5C", grime=0.6)
LAVA = V(1.0)
LAVA2 = V(1.5)
PAVE = T("paving", 3.0, "#D8CCB8", grime=0.4)
GOLD = F("#E9B83A", 0.25, 0.6)
MIRR = F("#DCE8EE", 0.08, 0.9)
BULBS = [L("#FFE2A8", 3.0, "#F6E7C4"), L("#FF5A4A", 3.0, "#E2453C"), L("#5AC8FF", 3.0, "#58B6E8"), L("#7AE08A", 3.0, "#5DBE72")]
TAU_ = 2 * math.pi


def rnd_(k):
    return random.Random(k)


def place(o, m):
    """Moves a thing (its own turning counts) by a matrix; it's got no transform of its own after that."""
    for q in o if isinstance(o, list) else [o]:
        q.data.transform(m @ q.matrix_world)
        q.matrix_world = Matrix.Identity(4)
        q.data.update()
    return o


def bulbs(pts, r=0.06, every=4):
    """Little round lamps, their colours in turn."""
    return [sphere(r, tuple(p), BULBS[i % every], segs=7, rings=4) for i, p in enumerate(pts)]


def steps(x0, x1, y, z, d, m, n=3, run=0.32):
    """Steps up to a floor at height z whose edge is at y; they come towards d (±1)."""
    o, c = [], []
    for i in range(n):
        h = z * (n - i) / (n + 1.0)
        a, b = y + d * run * i, y + d * run * (i + 1)
        o.append(bx(x0, x1, min(a, b), max(a, b), 0.0, h, m))
        c.append(((x0 + x1) / 2, (a + b) / 2, h / 2, x1 - x0, run, h))
    return o, c


def slope(x0, x1, y, z, d, run, m):
    """A slope over the steps, to walk up without tripping."""
    q = raw([(x0, y, z), (x1, y, z), (x1, y + d * run, 0.0), (x0, y + d * run, 0.0)], [(0, 1, 2, 3)], m, "Slope", out=False)
    if q.data.polygons[0].normal.z < 0:
        q.data.flip_normals()
    return q


def sign_box(a, name, txt, at, w, h, size, m=RED, txtm=None, face=(0, 1), deep=0.24, on=None, double=True, sub=None):
    """A sign with bulbs all round it; its middle at `at`, facing `face`."""
    x, y, z = at
    txtm = txtm or L("#FFF0C8", 1.6, "#FFF4DC")
    o = [box((w, deep, h), (0, 0, 0), m, bevel=0.04, segments=2), box((w - 0.16, deep + 0.02, h - 0.16), (0, 0, 0), F("#7A1E1A" if m is RED else "#1C2C44", 0.5), bevel=0.02, segments=1)]
    for s in ((1, -1) if double else (1,)):
        q = letters(txt, (0, 0, 0), size, txtm, face=(0, s), extrude=0.018)
        # (too long for its board: a bit narrower)
        q.data.transform(q.matrix_world)
        q.matrix_world = Matrix.Identity(4)
        wide = max(abs(v.co.x) for v in q.data.vertices) * 2
        k = min(1.0, (w - 0.36) / wide)
        q.data.transform(Matrix.Translation((0, s * (deep / 2 + 0.012), 0.0 if not sub else h * 0.12)) @ Matrix.Diagonal((k, 1, (1 + k) / 2, 1)))
        o.append(q)
        if sub:
            o.append(words(sub, (0, s * (deep / 2 + 0.018), -h * 0.30), size * 0.32, WHITE, face=(0, s)))
        n = max(4, int(w / 0.42))
        k = max(2, int(h / 0.42))
        p = [(-w / 2 + 0.05 + (w - 0.1) * i / n, s * deep / 2, sz * (h / 2 - 0.05)) for sz in (-1, 1) for i in range(n + 1)]
        p += [(sx * (w / 2 - 0.05), s * deep / 2, -h / 2 + 0.05 + (h - 0.1) * i / k) for sx in (-1, 1) for i in range(1, k)]
        o += bulbs(p, 0.05, 2)
    turned(o, math.degrees(math.atan2(-face[0], face[1])), (x, y, z))
    t = abs(face[0]) > 0.7
    a.part(name, o, col=[(x, y, z, deep if t else w, w if t else deep, h)], made="metal", on=on, spec=["burst", 4.0, 160, [4, 1, 2]])


# ------------------------------------------------------------------ the wheel

HUB = 20.6
RIM = 17.0


def vp_wheel():
    """THE BIG TYRE's legs and platforms. The wheel turns round the y axis; it's boarded at the bottom, from the front (+y)."""
    a = Arch("vp_wheel")
    LEG = F("#E9E4D8", 0.45)
    for s in (-1, 1):
        o, c = [], []
        for x in (-1, 1):
            p0, p1 = Vector((x * 9.6, s * 4.3, 0.0)), Vector((x * 0.35, s * 2.75, HUB - 0.3))
            o.append(tube([p0, p1], 0.36, LEG, n=14))
            o.append(cyl(0.8, 0.5, (p0.x, p0.y, 0.2), CONC, verts=18, bevel=0.04))
            for k in range(6):
                q = p0.lerp(p1, (k + 0.5) / 6)
                l = (p1 - p0).length / 6
                rx = math.asin((p1.y - p0.y) / (p1 - p0).length)
                c.append((q.x, q.y, q.z, 0.8, 0.8, l * 0.92, (0, math.atan2(p1.x - p0.x, p1.z - p0.z), 0)))
            # what lights the legs up
            o += bulbs([p0.lerp(p1, (k + 0.5) / 26) + Vector((0, s * 0.37, 0)) for k in range(26)], 0.07, 1)
        for h in (0.30, 0.62):
            w = 9.6 + (0.35 - 9.6) * h
            y = s * (4.3 + (2.75 - 4.3) * h)
            o.append(tube([(-w, y, HUB * h), (w, y, HUB * h)], 0.16, LEG, n=10))
        o += [cyl(1.15, 1.2, (0, s * 2.75, HUB), RED, rot=(R90, 0, 0), verts=28, bevel=0.06), cyl(0.5, 0.3, (0, s * 3.45, HUB), CHROME, rot=(R90, 0, 0), verts=20)]
        c.append((0, s * 2.75, HUB, 2.0, 1.2, 2.0))
        a.part("Legs%d" % (1 + s), o, col=c, made="metal", spec=["tower", 9.0, 9000, [3, 1, 6]])
    # the platform in front, one behind for whoever looks after it
    o, c = [bx(-6.4, 6.4, 1.14, 4.6, 0.0, 0.52, CONC), bx(-6.4, 6.4, 1.14, 4.6, 0.52, 0.6, PLANK), bx(-6.4, 6.4, 1.14, 1.26, 0.6, 0.625, YEL)], [(0, 2.87, 0.3, 12.8, 3.46, 0.6)]
    s_, c_ = steps(-2.2, 2.2, 4.6, 0.6, 1, CONC)
    o += s_
    a.part("Platform", o, col=c + c_, made="stone", walk=[slope(-2.2, 2.2, 4.6, 0.6, 1, 1.2, CONC)], fixed=True)
    a.part("Rail", bars([(-2.3, 4.5, 0.6), (-6.3, 4.5, 0.6), (-6.3, 1.3, 0.6)], 0.032, 1.05, RED) + bars([(2.3, 4.5, 0.6), (6.3, 4.5, 0.6), (6.3, 1.3, 0.6)], 0.032, 1.05, RED),
           col=[(-4.3, 4.5, 1.1, 4.0, 0.08, 1.0), (4.3, 4.5, 1.1, 4.0, 0.08, 1.0), (-6.3, 2.9, 1.1, 0.08, 3.2, 1.0), (6.3, 2.9, 1.1, 0.08, 3.2, 1.0)], made="metal", spec=["burst", 3.0, 60, [6, 1, 1]])
    a.part("Back", [bx(-5.0, 5.0, -4.2, -1.14, 0.0, 0.5, CONC)] + bars([(-4.9, -1.3, 0.5), (-4.9, -4.1, 0.5), (4.9, -4.1, 0.5), (4.9, -1.3, 0.5)], 0.032, 1.05, RED), col=[(0, -2.67, 0.25, 10.0, 3.06, 0.5), (0, -4.1, 1.0, 9.8, 0.08, 1.0)], made="stone", fixed=True)
    # the booth
    o, c = [bx(3.6, 5.9, 2.5, 4.2, 0.6, 1.6, RED), bx(3.6, 5.9, 2.5, 4.2, 2.75, 2.95, WHITE)] + [bx(x - 0.05, x + 0.05, y - 0.05, y + 0.05, 1.6, 2.75, WHITE) for x in (3.65, 5.85) for y in (2.55, 4.15)], [(4.75, 3.35, 1.1, 2.3, 1.7, 1.0), (4.75, 3.35, 2.85, 2.3, 1.7, 0.2)]
    o += [lathe_shell([(0.0, 3.75), (0.5, 3.45), (1.5, 2.95)], YEL, steps=16, at=(4.75, 3.35, 0)), words("TICKETS", (3.59, 3.35, 1.1), 0.34, WHITE, face=(-1, 0)), sphere(0.12, (4.75, 3.35, 3.8), RED, segs=10, rings=6)]
    a.part("Booth", o, col=c, made="wood", on=["Platform"], spec=["burst", 4.0, 320, [2, 2, 2]])
    sign_box(a, "Sign", "THE BIG TYRE", (0, 4.7, 4.1), 6.4, 1.3, 0.72, sub="PLEASE DO NOT ROTATE THE TYRE")
    a.part("Posts", [tube([(x, 4.7, 0.0), (x, 4.7, 3.5)], 0.08, STEEL, n=8) for x in (-2.8, 2.8)], col=[(x, 4.7, 1.75, 0.16, 0.16, 3.5) for x in (-2.8, 2.8)], made="metal", spec=["burst", 4.0, 60, [2, 1, 2]])
    a.light(0, 3.4, 3.2, "#FFE2B0", 1.6, 12.0, night=True)
    for i in range(5):
        a.spot("queue", -1.6 + (i % 2) * 0.9, 6.6 + i * 1.1, 0.0, face=(0.15 * (i % 3 - 1), -1))
    a.spot("minder", 2.9, 1.9, 0.6, face=(-1, 0.3))
    a.spot("keeper", 4.75, 3.35, 0.6, face=(-1, 0))
    a.save()


def vp_wheel_rim():
    """The wheel itself: a lorry's tyre on both sides with a hub like a lorry's. Origin: the hub."""
    a = Arch("vp_wheel_rim")
    o = []
    n = 96
    for s in (-1, 1):
        y = s * 1.75
        # the tyre: its tread, its sides
        o.append(ring(15.9, 17.55, -0.30, 0.30, TYRE, n=n))
        q = [o[-1]]
        for k in range(64):
            am = k * TAU_ / 64
            q.append(box((0.42, 0.98, 0.62), (17.55 * math.cos(am), 17.55 * math.sin(am), 0), TYRE, rot=(0, 0, am), bevel=0.0))
        q.append(ring(15.35, 15.95, -0.24, 0.24, CHROME, n=n))
        for k in range(16):
            am = (k + 0.5) * TAU_ / 16
            q.append(tube([(1.6 * math.cos(am), 1.6 * math.sin(am), 0), (15.5 * math.cos(am), 15.5 * math.sin(am), 0)], 0.09, F("#E9E4D8", 0.4), n=8))
        q.append(ring(7.9, 8.15, -0.1, 0.1, F("#E9E4D8", 0.4), n=n))
        # a hub cap with its ten nuts
        q += [cyl(2.5, 0.5, (0, 0, s * 0.06), RED, verts=40, bevel=0.08), cyl(1.0, 0.9, (0, 0, s * 0.06), CHROME, verts=28, bevel=0.08)]
        q += [cyl(0.16, 0.34, (1.78 * math.cos(k * TAU_ / 10), 1.78 * math.sin(k * TAU_ / 10), s * 0.32), CHROME, verts=6, bevel=0.02) for k in range(10)]
        # lamps: round the rim, along every other spoke
        q += bulbs([(15.65 * math.cos(k * TAU_ / 96), 15.65 * math.sin(k * TAU_ / 96), s * 0.27) for k in range(96)], 0.11, 4)
        q += bulbs([(r * math.cos((k * 2 + 0.5) * TAU_ / 16), r * math.sin((k * 2 + 0.5) * TAU_ / 16), s * 0.12) for k in range(8) for r in (3.4, 5.0, 6.6, 8.2, 9.8, 11.4, 13.0, 14.6)], 0.09, 4)
        for e in q:
            place(e, Matrix.Translation((0, y, 0)) @ Matrix.Rotation(math.radians(90), 4, "X"))
        # what's written on its wall
        t = "FRAGILE  *  MOVERS  *  FRAGILE  *  MOVERS  *  "
        for i, ch in enumerate(t):
            if ch == " ":
                continue
            am = math.pi / 2 - i * TAU_ / len(t) * s
            p = words(ch, (0, 0, 0), 1.0, WHITE, face=(0, s))
            place(p, Matrix.Translation((16.74 * math.cos(am), y + s * 0.315, 16.74 * math.sin(am))) @ Matrix.Rotation(-(am - math.pi / 2), 4, "Y"))
            q.append(p)
        o = o[:-1] + q
    # the axles the boxes hang from
    for k in range(16):
        am = k * TAU_ / 16
        o.append(tube([(RIM * math.cos(am), -1.8, RIM * math.sin(am)), (RIM * math.cos(am), 1.8, RIM * math.sin(am))], 0.09, STEEL, n=8))
        o.append(tube([(15.5 * math.cos(am + TAU_ / 32), -1.75, 15.5 * math.sin(am + TAU_ / 32)), (15.5 * math.cos(am + TAU_ / 32), 1.75, 15.5 * math.sin(am + TAU_ / 32))], 0.07, F("#E9E4D8", 0.4), n=6))
    o.append(cyl(0.55, 4.2, (0, 0, 0), STEEL, rot=(R90, 0, 0), verts=18))
    a.part("Wheel", o, made="metal")
    a.save()


def gondola(name, m, top):
    """A cardboard box on a hook. Origin: the axle; its floor's 2.9 m below. One gets in from the front (+y)."""
    a = Arch(name)
    F0, X, Y = -2.9, 1.0, 0.92
    o = [bx(-X, X, -Y, Y, F0 - 0.1, F0, CARD2)]
    c = [(0, 0, F0 - 0.05, 2 * X, 2 * Y, 0.1)]
    hi = F0 + 1.02
    for x0, x1, y0, y1 in ((-X, -X + 0.06, -Y, Y), (X - 0.06, X, -Y, Y), (-X, X, -Y, -Y + 0.06), (-X, -0.46, Y - 0.06, Y), (0.46, X, Y - 0.06, Y)):
        o.append(bx(x0, x1, y0, y1, F0 - 0.02, hi, CARD))
        c.append(((x0 + x1) / 2, (y0 + y1) / 2, (F0 + hi) / 2, x1 - x0, y1 - y0, hi - F0))
    # the flaps, folded out
    def flap(p, q, d, w=0.36, dz=-0.16):
        v = [p, q, (q[0] + d[0] * w, q[1] + d[1] * w, q[2] + dz), (p[0] + d[0] * w, p[1] + d[1] * w, p[2] + dz)]
        return raw(v + [(x, y, z - 0.03) for x, y, z in v], [(0, 1, 2, 3), (7, 6, 5, 4), (0, 4, 5, 1), (1, 5, 6, 2), (2, 6, 7, 3), (3, 7, 4, 0)], CARD, "Flap")
    o += [flap((-X, -Y, hi), (-X, Y, hi), (-1, 0)), flap((X, Y, hi), (X, -Y, hi), (1, 0)), flap((X, -Y, hi), (-X, -Y, hi), (0, -1), 0.3)]
    # tape, and what's stamped on it
    for s in (-1, 1):
        o += [bx(s * X - 0.006, s * X + 0.006, -0.09, 0.09, F0, hi - 0.01, TAPE), words("FRAGILE", (s * (X + 0.009), -0.0, F0 + 0.62), 0.34, m, face=(s, 0)), words("THIS SIDE UP", (s * (X + 0.009), 0.0, F0 + 0.28), 0.17, INK, face=(s, 0))]
    o += [words("FRAGILE", (0, -Y - 0.009, F0 + 0.62), 0.36, m, face=(0, -1)), words("CONTENTS: PEOPLE", (0, -Y - 0.009, F0 + 0.28), 0.17, INK, face=(0, -1))]
    # two benches, posts, a roof like a parasol, the hook
    for s in (-1, 1):
        o += [bx(min(s * 0.52, s * 0.92), max(s * 0.52, s * 0.92), -0.8, 0.8, F0 + 0.40, F0 + 0.46, m), bx(min(s * 0.6, s * 0.9), max(s * 0.6, s * 0.9), -0.74, 0.74, F0, F0 + 0.4, CARD2)]
        c.append((s * 0.72, 0, F0 + 0.23, 0.40, 1.6, 0.46))
        for y in (-0.84, 0.84):
            o.append(tube([(s * 0.92, y, F0), (s * 0.92, y, F0 + 2.1)], 0.028, STEEL, n=6))
            o.append(tube([(s * 0.92, y, F0 + 2.1), (0, 0, F0 + 2.42)], 0.02, STEEL, n=5))
    k = 12
    for i in range(k):
        a0, a1 = i * TAU_ / k, (i + 1) * TAU_ / k
        r = 1.5
        p0, p1 = (r * math.cos(a0), r * 0.92 * math.sin(a0), F0 + 2.06), (r * math.cos(a1), r * 0.92 * math.sin(a1), F0 + 2.06)
        o.append(raw([(0, 0, F0 + 2.6), p0, p1, (p0[0], p0[1], p0[2] - 0.16), (p1[0], p1[1], p1[2] - 0.16), (0, 0, F0 + 2.56)], [(0, 1, 2), (1, 3, 4, 2), (5, 2, 1)], top if i % 2 else WHITE, "Roof", out=False))
    o += [tube([(0, 0, F0 + 2.4), (0, 0, 0.0)], 0.05, STEEL, n=8), cyl(0.15, 0.5, (0, 0, 0), m, rot=(R90, 0, 0), verts=14)]
    o += bulbs([(1.5 * math.cos(i * TAU_ / 12), 1.5 * 0.92 * math.sin(i * TAU_ / 12), F0 + 1.88) for i in range(12)], 0.05, 1)
    a.part("Box", o, col=c, made="wood")
    for s in (-1, 1):
        for y in (-0.4, 0.4):
            a.spot("seat", s * 0.72, y, F0 + 0.46, face=(-s, 0))
    a.save()


def vp_box1():
    gondola("vp_box1", RED, RED)


def vp_box2():
    gondola("vp_box2", BLUE, SKY)


def vp_box3():
    gondola("vp_box3", GREEN, YEL)


# ------------------------------------------------------------------ the tower

def vp_tower():
    """THE BUTTERFINGERS: a mast that lifts twelve people and lets go of them. On top: the hand it slipped from."""
    a = Arch("vp_tower")
    H = 46.0
    W_ = 0.95
    n = 8
    for i in range(n):
        z0, z1 = 0.6 + (H - 0.6) * i / n, 0.6 + (H - 0.6) * (i + 1) / n
        m = RED if i % 2 == 0 else WHITE
        o = []
        for x in (-W_, W_):
            for y in (-W_, W_):
                o.append(bx(x - 0.12, x + 0.12, y - 0.12, y + 0.12, z0, z1, m))
        k = 4
        for j in range(k):
            a0, a1 = z0 + (z1 - z0) * j / k, z0 + (z1 - z0) * (j + 1) / k
            for s in (-1, 1):
                d = 1 if j % 2 else -1
                o.append(tube([(-W_ * d, s * W_, a0), (W_ * d, s * W_, a1)], 0.045, m, n=6))
                o.append(tube([(s * W_, -W_ * d, a0), (s * W_, W_ * d, a1)], 0.045, m, n=6))
        o += bulbs([(sx * (W_ + 0.13), sy * (W_ + 0.13), z0 + (z1 - z0) * (j + 0.5) / 8) for sx in (-1, 1) for sy in (-1, 1) for j in range(8)], 0.07, 4)
        a.part("Mast%d" % i, o, col=[(0, 0, (z0 + z1) / 2, 2.2, 2.2, z1 - z0)], made="metal", on=["Mast%d" % (i - 1)] if i else None, spec=["tower", 10.0, 2600, [2, 2, 3]])
    # the hand, fingers apart
    GLOVE = F("#F6F2E8", 0.8)
    o = [cyl(1.5, 0.5, (0, 0, H + 0.2), DARK, verts=28, bevel=0.06), lathe_shell([(0.0, H + 0.3), (1.25, H + 0.35), (1.3, H + 1.0), (1.05, H + 1.2), (0.0, H + 1.2)], RED, steps=24)]
    o += [sphere(1.55, (0, 0, H + 2.7), GLOVE, scale=(1.05, 0.62, 1.15), segs=24, rings=14)]
    for x0, x1, z1, r in ((-1.0, -2.0, 6.0, 0.42), (-0.35, -0.65, 6.9, 0.45), (0.35, 0.75, 6.8, 0.45), (1.05, 2.1, 5.9, 0.42)):
        p0, p1 = Vector((x0, 0, H + 3.4)), Vector((x1, 0.1, H + z1))
        o += [tube([p0, p0.lerp(p1, 0.55) + Vector((0, 0.1, 0)), p1], r, GLOVE, n=14), sphere(r, tuple(p1), GLOVE, segs=14, rings=8)]
    o += [tube([(1.2, 0.1, H + 2.3), (2.4, 0.35, H + 2.7), (3.1, 0.5, H + 3.3)], 0.42, GLOVE, n=14), sphere(0.42, (3.1, 0.5, H + 3.3), GLOVE, segs=14, rings=8)]
    o += [bx(x - 0.05, x + 0.05, -1.04, -0.92, H + 2.4, H + 3.7, DARK) for x in (-0.5, 0.0, 0.5)]
    a.part("Hand", o, col=[(0, 0, H + 3.5, 3.4, 1.8, 6.6)], made="wood", on=["Mast%d" % (n - 1)], spec=["burst", 6.0, 900, [3, 2, 3]])
    a.light(0, 0, H + 8.0, "#FFE2B0", 1.8, 18.0, night=True)
    # the platform round it, its fence, its steps in front
    o = [lathe_shell([(0.0, 0.6), (5.0, 0.6), (5.0, 0.0)], CONC, steps=40), ring(4.8, 5.0, 0.6, 0.62, YEL, n=40), ring(1.6, 3.9, 0.6, 0.61, F("#3A4048", 0.9), n=40)]
    s_, c_ = steps(-1.3, 1.3, 4.85, 0.6, 1, CONC)
    a.part("Platform", o + s_, col=[(0, 0, 0.3, 9.9, 4.2, 0.6), (0, 0, 0.3, 4.2, 9.9, 0.6), (0, 0, 0.3, 7.6, 7.6, 0.6)] + c_, walk=[slope(-1.3, 1.3, 4.85, 0.6, 1, 1.2, CONC)], made="stone", fixed=True)
    path = [(4.85 * math.cos(rad(t)), 4.85 * math.sin(rad(t)), 0.6) for t in range(108, 433, 18)]
    a.part("Fence", bars(path, 0.032, 1.05, BLUE), col=[((p[0] + q[0]) / 2, (p[1] + q[1]) / 2, 1.12, 1.56, 0.08, 1.0, (0, 0, math.atan2(q[1] - p[1], q[0] - p[0]))) for p, q in zip(path, path[1:])], made="metal", spec=["burst", 3.0, 90, [5, 5, 1]])
    sign_box(a, "Sign", "BUTTERFINGERS", (0, 5.9, 4.3), 6.6, 1.3, 0.70, m=BLUE, sub="WE HAVE GOT YOU. PROBABLY.")
    a.part("Posts", [tube([(x, 5.9, 0.0), (x, 5.9, 3.7)], 0.08, STEEL, n=8) for x in (-2.9, 2.9)], col=[(x, 5.9, 1.85, 0.16, 0.16, 3.7) for x in (-2.9, 2.9)], made="metal", spec=["burst", 4.0, 60, [2, 1, 2]])
    a.light(0, 4.4, 3.4, "#FFE2B0", 1.4, 11.0, night=True)
    for i in range(6):
        a.spot("queue", -0.7 + (i % 2) * 1.2, 7.6 + i * 1.0, 0.0, face=(0.2 * (i % 3 - 1), -1))
    a.spot("minder", 2.6, 4.2, 0.6, face=(-0.6, -1))
    a.save()


def vp_tower_car():
    """What goes up and comes down again: twelve seats round the mast, looking out. Origin: the mast's middle, at the seats' height."""
    a = Arch("vp_tower_car")
    o = [ring(1.35, 1.75, -0.35, 1.5, YEL, n=24), ring(1.3, 1.95, 1.5, 1.72, RED, n=24), ring(1.3, 2.0, -0.5, -0.3, RED, n=24)]
    for k in range(12):
        am = (k + 0.5) * TAU_ / 12
        q = [bx(-0.23, 0.23, 1.86, 2.36, -0.1, 0.0, DARK, bevel=0.03), bx(-0.23, 0.23, 1.76, 1.9, -0.1, 0.92, BLUE if k % 2 else TEAL, bevel=0.03), bx(-0.17, 0.17, 1.78, 1.9, 0.92, 1.2, BLUE if k % 2 else TEAL, bevel=0.04),
             bx(-0.26, -0.2, 1.8, 2.3, 0.05, 0.24, STEEL), bx(0.2, 0.26, 1.8, 2.3, 0.05, 0.24, STEEL), bx(-0.05, 0.05, 2.28, 2.38, -0.05, 0.2, STEEL)]
        # the bar over the shoulders
        q.append(tube([(-0.2, 1.86, 0.98), (-0.19, 2.12, 0.92), (-0.17, 2.24, 0.55), (0.17, 2.24, 0.55), (0.19, 2.12, 0.92), (0.2, 1.86, 0.98)], 0.045, YEL, n=8))
        for e in q:
            place(e, Matrix.Rotation(am - math.pi / 2, 4, "Z"))
        o += q
        a.spot("seat", 2.12 * math.cos(am), 2.12 * math.sin(am), 0.0, face=(math.cos(am), math.sin(am)))
    o += bulbs([(1.97 * math.cos(k * TAU_ / 36), 1.97 * math.sin(k * TAU_ / 36), 1.61) for k in range(36)], 0.06, 4)
    a.part("Ring", o, col=[(0, 0, 0.6, 3.4, 3.4, 2.2), (0, 0, -0.05, 4.6, 2.0, 0.1), (0, 0, -0.05, 2.0, 4.6, 0.1)], made="metal")
    a.save()


# ------------------------------------------------------------------ the merry-go-round

def vp_carousel():
    """THE MERRY-GO-MOVE: what stands still of it."""
    a = Arch("vp_carousel")
    a.part("Base", [lathe_shell([(0.0, 0.34), (6.9, 0.34), (6.9, 0.17), (7.4, 0.17), (7.4, 0.0)], PAVE, steps=56), ring(6.88, 6.93, 0.0, 0.345, RED, n=56)],
           col=[(0, 0, 0.17, 13.6, 5.6, 0.34), (0, 0, 0.17, 5.6, 13.6, 0.34), (0, 0, 0.17, 10.6, 9.2, 0.34), (0, 0, 0.17, 9.2, 10.6, 0.34), (0, 0, 0.085, 14.6, 6.0, 0.17), (0, 0, 0.085, 6.0, 14.6, 0.17), (0, 0, 0.085, 11.2, 10.0, 0.17), (0, 0, 0.085, 10.0, 11.2, 0.17)],
           made="stone", fixed=True)
    a.light(0, 5.0, 3.6, "#FFE2B0", 1.4, 10.0, night=True)
    a.light(0, -5.0, 3.6, "#FFE2B0", 1.4, 10.0, night=True)
    for i, (x, y) in enumerate(((-3.4, 8.4), (-1.0, 8.9), (4.6, 7.6), (7.9, 2.0), (-8.3, -1.4))):
        a.spot("watcher", x, y, 0.0, face=(-x, -y))
    a.save()


def vp_carousel_top():
    """What turns: the deck, the mirrors in the middle, the roof. Origin: the middle, on the ground; the deck's at 0.5."""
    a = Arch("vp_carousel_top")
    o = [lathe_shell([(0.0, 0.5), (6.6, 0.5), (6.6, 0.36)], PLANK, steps=56), ring(6.45, 6.62, 0.36, 0.52, GOLD, n=56)]
    # the middle: twelve mirrors between gold posts
    for k in range(12):
        a0, a1 = k * TAU_ / 12, (k + 1) * TAU_ / 12
        r = 1.7
        p, q = (r * math.cos(a0), r * math.sin(a0)), (r * math.cos(a1), r * math.sin(a1))
        o.append(prism([p, q, (0.9 * q[0], 0.9 * q[1]), (0.9 * p[0], 0.9 * p[1])], "z", 0.5, 4.1, RED if k % 2 else CREAM, "Panel"))
        m = Vector(((p[0] + q[0]) / 2, (p[1] + q[1]) / 2, 0))
        n = m.normalized()
        t = Vector((-n.y, n.x, 0))
        v = [m + n * 0.012 + t * s_ * 0.33 + Vector((0, 0, z)) for s_, z in ((-1, 1.3), (1, 1.3), (1, 3.3), (-1, 3.3))]
        o.append(raw(v, [(0, 1, 2, 3)], MIRR, "Mirror", out=False))
        o.append(cyl(0.07, 3.6, (p[0] * 1.02, p[1] * 1.02, 2.3), GOLD, verts=10))
    # the roof: a tent in stripes, its fringe
    k = 24
    for i in range(k):
        a0, a1 = i * TAU_ / k, (i + 1) * TAU_ / k
        m = RED if i % 2 else CREAM
        def P(r, z, t):
            return (r * math.cos(t), r * math.sin(t), z)
        prof = [(0.35, 6.7), (2.2, 5.75), (4.6, 5.0), (7.0, 4.55)]
        v = [P(r, z, t) for r, z in prof for t in (a0, a1)]
        f = [(2 * j, 2 * j + 2, 2 * j + 3, 2 * j + 1) for j in range(3)]
        o.append(raw(v, f, m, "Tent", out=False))
        o.append(raw([(x, y, z - 0.05) for x, y, z in v], [tuple(reversed(q)) for q in f], F("#E8DCC4", 0.8), "Lining", out=False))
        # the fringe, scalloped, with paintings of furniture we've dropped
        am = (a0 + a1) / 2
        fr = [P(7.02, 4.66, a0), P(7.02, 4.66, a1), P(7.02, 4.12, a1), P(7.02, 3.96, a1 * 0.75 + a0 * 0.25), P(7.02, 3.9, am), P(7.02, 3.96, a0 * 0.75 + a1 * 0.25), P(7.02, 4.12, a0)]
        o.append(raw(fr + [(x * 0.99, y * 0.99, z) for x, y, z in fr], [(0, 6, 5, 4, 3, 2, 1), (7, 8, 9, 10, 11, 12, 13)], CREAM if i % 2 else RED, "Fringe", out=False))
        if i % 2:
            w = words(["COUCH", "PIANO", "TOE", "VASE", "BACK", "OOPS"][(i // 2) % 6], (0, 0, 0), 0.32, RED, face=(0, 1))
            place(w, Matrix.Translation((7.035 * math.cos(am), 7.035 * math.sin(am), 4.36)) @ Matrix.Rotation(am - math.pi / 2, 4, "Z"))
            o.append(w)
    o += [ring(6.95, 7.12, 4.58, 4.72, GOLD, n=56), lathe_shell([(0.0, 7.6), (0.12, 7.4), (0.3, 7.1), (0.22, 6.9), (0.45, 6.72), (0.4, 6.6)], GOLD, steps=18)]
    o += bulbs([(7.14 * math.cos(q * TAU_ / 72), 7.14 * math.sin(q * TAU_ / 72), 4.65) for q in range(72)], 0.065, 2)
    o += bulbs([(1.85 * math.cos(q * TAU_ / 24), 1.85 * math.sin(q * TAU_ / 24), 4.1) for q in range(24)], 0.06, 1)
    # twelve poles for what's ridden
    for q in range(12):
        am = q * TAU_ / 12
        r = 5.45 if q % 2 == 0 else 3.75
        z1 = 4.78 if q % 2 == 0 else 5.22
        o.append(cyl(0.045, z1 - 0.5, (r * math.cos(am), r * math.sin(am), 0.5 + (z1 - 0.5) / 2), GOLD, verts=10))
        a.spot("mount", r * math.cos(am), r * math.sin(am), 0.5, face=(-math.sin(am), math.cos(am)))
    a.part("Top", o, col=[(0, 0, 0.43, 13.0, 5.2, 0.14), (0, 0, 0.43, 5.2, 13.0, 0.14), (0, 0, 0.43, 10.0, 8.6, 0.14), (0, 0, 0.43, 8.6, 10.0, 0.14), (0, 0, 2.3, 2.9, 2.9, 3.6)], made="wood")
    a.save()


# ------------------------------------------------------------------ the swings

def vp_swings():
    """SLIPPED DISC: the mast the swings go round."""
    a = Arch("vp_swings")
    o = [lathe_shell([(0.0, 0.34), (5.9, 0.34), (5.9, 0.0)], PAVE, steps=44), ring(5.7, 5.92, 0.3, 0.36, YEL, n=44)]
    a.part("Base", o, col=[(0, 0, 0.17, 11.6, 4.8, 0.34), (0, 0, 0.17, 4.8, 11.6, 0.34), (0, 0, 0.17, 8.9, 8.0, 0.34), (0, 0, 0.17, 8.0, 8.9, 0.34)], made="stone", fixed=True)
    o = [lathe_shell([(0.0, 8.4), (0.5, 8.4), (0.5, 3.2), (0.95, 2.6), (1.1, 1.0), (1.35, 0.34)], TEAL, steps=28)]
    for k in range(10):
        am = k * TAU_ / 10
        o.append(raw([(1.13 * math.cos(am + d), 1.13 * math.sin(am + d), z) for d, z in ((-0.2, 1.05), (0.2, 1.05), (0.2, 2.4), (-0.2, 2.4))], [(0, 1, 2, 3)], YEL if k % 2 else PINK, "Picture", out=False))
    a.part("Mast", o, col=[(0, 0, 4.2, 1.5, 1.5, 7.8)], made="metal", spec=["tower", 9.0, 5000, [1, 1, 4]])
    path = [(8.6 * math.cos(rad(t)), 8.6 * math.sin(rad(t)), 0.0) for t in range(100, 441, 10)]
    a.part("Fence", bars(path, 0.03, 1.0, PINK), col=[((p[0] + q[0]) / 2, (p[1] + q[1]) / 2, 0.5, 1.52, 0.08, 1.0, (0, 0, math.atan2(q[1] - p[1], q[0] - p[0]))) for p, q in zip(path, path[1:])], made="metal", spec=["burst", 3.0, 140, [7, 7, 1]])
    sign_box(a, "Sign", "SLIPPED DISC", (0, 9.6, 4.0), 6.0, 1.3, 0.72, m=TEAL, sub="ASK YOUR DOCTOR. THEN COME ANYWAY.")
    a.part("Posts", [tube([(x, 9.6, 0.0), (x, 9.6, 3.4)], 0.08, STEEL, n=8) for x in (-2.6, 2.6)], col=[(x, 9.6, 1.7, 0.16, 0.16, 3.4) for x in (-2.6, 2.6)], made="metal", spec=["burst", 4.0, 60, [2, 1, 2]])
    a.light(0, 7.6, 3.0, "#FFE2B0", 1.3, 10.0, night=True)
    for i in range(5):
        a.spot("queue", -0.6 + (i % 2) * 1.1, 11.0 + i * 1.0, 0.0, face=(0.2 * (i % 3 - 1), -1))
    a.spot("minder", 1.9, 8.0, 0.0, face=(-0.4, -1))
    a.save()


def vp_swings_top():
    """The disc on top. Origin: the mast's top (8.4 m); the chains hang from r 4.5, 0.5 m under it."""
    a = Arch("vp_swings_top")
    o = []
    k = 32
    for i in range(k):
        a0, a1 = i * TAU_ / k, (i + 1) * TAU_ / k
        m = TEAL if i % 2 else CREAM
        def P(r, z, t):
            return (r * math.cos(t), r * math.sin(t), z)
        o.append(raw([P(0.3, 1.7, a0), P(0.3, 1.7, a1), P(2.4, 0.85, a1), P(2.4, 0.85, a0), P(5.0, 0.25, a1), P(5.0, 0.25, a0)], [(0, 3, 2, 1), (3, 5, 4, 2)], m, "Tent", out=False))
        o.append(raw([P(5.0, 0.32, a0), P(5.0, 0.32, a1), P(5.05, -0.42, a1), P(5.05, -0.55, (a0 + a1) / 2), P(5.05, -0.42, a0)], [(0, 4, 3, 2, 1)], CREAM if i % 2 else TEAL, "Fringe", out=False))
        o.append(raw([P(4.98, 0.32, a0), P(4.98, 0.32, a1), P(5.03, -0.42, a1), P(5.03, -0.55, (a0 + a1) / 2), P(5.03, -0.42, a0)], [(0, 1, 2, 3, 4)], F("#E8DCC4", 0.8), "FringeIn", out=False))
    o += [ring(0.52, 4.9, -0.5, -0.36, F("#F0E6D0", 0.6), n=44), ring(4.7, 5.06, 0.2, 0.34, GOLD, n=64), lathe_shell([(0.0, 2.7), (0.14, 2.4), (0.36, 2.1), (0.2, 1.85), (0.42, 1.7), (0.3, 1.6)], GOLD, steps=18)]
    o += bulbs([(5.08 * math.cos(q * TAU_ / 64), 5.08 * math.sin(q * TAU_ / 64), 0.27) for q in range(64)], 0.065, 4)
    o += bulbs([(3.2 * math.cos(q * TAU_ / 24), 3.2 * math.sin(q * TAU_ / 24), -0.52) for q in range(24)], 0.07, 1)
    a.part("Disc", o, made="metal")
    for q in range(16):
        am = q * TAU_ / 16
        r = 4.5 if q % 2 == 0 else 3.5
        a.spot("swing", r * math.cos(am), r * math.sin(am), -0.5, face=(-math.sin(am), math.cos(am)))
    a.save()


def vp_swing():
    """A chair on its chains. Origin: where they're hung up; the seat's 6.6 m below; it flies towards +y."""
    a = Arch("vp_swing")
    L_ = 6.6
    CH = F("#A8B0B6", 0.4, 0.6)
    o = []
    for x in (-0.25, 0.25):
        o += [tube([(x * 0.5, 0.0, 0.0), (x, 0.2, -L_ + 0.95)], 0.012, CH, n=4), tube([(x * 0.5, 0.0, 0.0), (x, -0.2, -L_ + 0.95)], 0.012, CH, n=4)]
        for y in (-0.2, 0.2):
            o.append(tube([(x, y, -L_ + 0.95), (x, y, -L_ + 0.02)], 0.014, CH, n=4))
        o.append(bx(x - 0.03, x + 0.03, -0.24, 0.24, -L_ + 0.24, -L_ + 0.30, YEL))
    o += [bx(-0.25, 0.25, -0.24, 0.24, -L_ - 0.05, -L_, RED, bevel=0.02), bx(-0.25, 0.25, -0.26, -0.21, -L_ + 0.02, -L_ + 0.5, RED, bevel=0.02), tube([(-0.25, 0.24, -L_ + 0.3), (0.25, 0.24, -L_ + 0.3)], 0.018, CH, n=6)]
    a.part("Chair", o, made="metal")
    a.spot("seat", 0, 0.0, -L_, face=(0, 1))
    a.save()


# ------------------------------------------------------------------ the ship

PIV = 11.6
KEEL = 9.4


def vp_ship():
    """THE SINKING FEELING's frame. The boat swings in the y-z plane from an axle along x, 11.6 m up; boarded from the left (-x)."""
    a = Arch("vp_ship")
    WOOD_ = T("planks", 2.4, "#7A5236", grime=0.5)
    for s in (-1, 1):
        o, c = [], []
        for y in (-1, 1):
            p0, p1 = Vector((s * 3.5, y * 6.4, 0.0)), Vector((s * 2.5, y * 0.3, PIV + 0.1))
            o.append(tube([p0, p1], 0.3, WOOD_, n=12))
            o += [cyl(0.42, 0.5, tuple(p0.lerp(p1, t)), GOLD, verts=16, rot=(-math.atan2(p1.y - p0.y, p1.z - p0.z), math.atan2(p1.x - p0.x, p1.z - p0.z), 0)) for t in (0.12, 0.5, 0.9)]
            o.append(cyl(0.7, 0.4, (p0.x, p0.y, 0.15), CONC, verts=16))
            for k in range(4):
                q = p0.lerp(p1, (k + 0.5) / 4)
                c.append((q.x, q.y, q.z, 0.7, 0.7, (p1 - p0).length / 4 * 0.92, (-math.atan2(p1.y - p0.y, p1.z - p0.z), 0, 0)))
        o += [cyl(0.75, 0.7, (s * 2.5, 0, PIV), GOLD, rot=(0, R90, 0), verts=24, bevel=0.05), tube([(s * 3.2, -3.6, PIV * 0.42), (s * 3.2, 3.6, PIV * 0.42)], 0.16, WOOD_, n=10)]
        a.part("Frame%d" % (1 + s), o, col=c, made="wood", spec=["tower", 8.0, 3400, [1, 3, 4]])
    a.part("Axle", [cyl(0.24, 5.6, (0, 0, PIV), STEEL, rot=(0, R90, 0), verts=16)], col=[(0, 0, PIV, 5.6, 0.5, 0.5)], made="metal", on=["Frame0", "Frame2"], spec=["burst", 8.0, 600, [3, 1, 1]])
    # the landing stage on the left
    o, c = [bx(-4.9, -1.78, -2.6, 2.6, 0.9, 1.0, PLANK)] + [cyl(0.13, 1.6, (x, y, 0.55), LOG, verts=10) for x in (-4.7, -2.0) for y in (-2.4, 2.4)], [(-3.34, 0, 0.5, 3.12, 5.2, 1.0)]
    s_, c_ = steps(-2.4, 2.4, 0.0, 1.0, 1, PLANK, n=4, run=0.34)
    turned(s_, 90.0, (-4.9, 0, 0))
    ramp = slope(-2.4, 2.4, 0.0, 1.0, 1, 1.7, PLANK)
    turned([ramp], 90.0, (-4.9, 0, 0))
    a.part("Stage", o + s_, col=c + [(-4.9 - y, x, z, w_y, w_x, h) for x, y, z, w_x, w_y, h in c_], walk=[ramp], made="wood", fixed=True)
    a.part("Rail", bars([(-4.8, 2.5, 1.0), (-1.9, 2.5, 1.0)], 0.03, 1.0, WHITE) + bars([(-4.8, -2.5, 1.0), (-1.9, -2.5, 1.0)], 0.03, 1.0, WHITE), col=[(-3.35, 2.5, 1.5, 2.9, 0.08, 1.0), (-3.35, -2.5, 1.5, 2.9, 0.08, 1.0)], made="metal", spec=["burst", 3.0, 50, [3, 3, 1]])
    path = [(2.1, 7.6, 0), (4.6, 7.6, 0), (4.6, -7.6, 0), (-4.6, -7.6, 0), (-4.6, -3.0, 0)]
    a.part("Fence", bars(path, 0.03, 1.0, WHITE) + bars([(-4.6, 3.0, 0), (-4.6, 7.6, 0), (2.1, 7.6, 0)], 0.03, 1.0, WHITE), col=[(4.6, 0, 0.5, 0.08, 15.2, 1.0), (0, -7.6, 0.5, 9.2, 0.08, 1.0), (0, 7.6, 0.5, 9.2, 0.08, 1.0), (-4.6, -5.3, 0.5, 0.08, 4.6, 1.0), (-4.6, 5.3, 0.5, 0.08, 4.6, 1.0)], made="metal", spec=["burst", 3.0, 140, [6, 9, 1]])
    sign_box(a, "Sign", "THAT SINKING FEELING", (-5.6, 0, 4.4), 7.4, 1.3, 0.62, m=BLUE, face=(-1, 0), sub="LIFE JACKETS ARE FOR DECORATION")
    a.part("Posts", [tube([(-5.6, y, 0.0), (-5.6, y, 3.8)], 0.08, STEEL, n=8) for y in (-3.3, 3.3)], col=[(-5.6, y, 1.9, 0.16, 0.16, 3.8) for y in (-3.3, 3.3)], made="metal", spec=["burst", 4.0, 60, [1, 2, 2]])
    a.light(-3.6, 0, 3.6, "#FFE2B0", 1.3, 10.0, night=True)
    for i in range(5):
        a.spot("queue", -7.6 - i * 1.0, -0.6 + (i % 2) * 1.1, 0.0, face=(1, 0.2 * (i % 3 - 1)))
    a.spot("minder", -2.6, 2.0, 1.0, face=(0.4, -1))
    a.save()


def vp_boat():
    """The boat that swings. Origin: the axle; its deck's 9.4 m below. Its bow's at +y."""
    a = Arch("vp_boat")
    HULL = T("planks", 2.4, "#8E5A34", grime=0.3)
    Z = -KEEL
    n = 20
    rows = []
    for i in range(n + 1):
        t = -1 + 2 * i / n
        y = t * 6.6
        w = 1.62 * (1 - abs(t) ** 3.2) ** 0.5 + 0.02
        lift = 2.3 * abs(t) ** 2.6
        rows.append((y, w, Z + lift * 0.55, Z + 1.15 + lift))
    v, f = [], []
    for y, w, lo, hi in rows:
        v += [(0, y, lo - 0.75), (w * 0.62, y, lo - 0.45), (w * 0.95, y, lo + 0.1), (w, y, hi), (w - 0.09, y, hi), (w * 0.95 - 0.09, y, lo + 0.1), (-w * 0.95 + 0.09, y, lo + 0.1), (-w + 0.09, y, hi), (-w, y, hi), (-w * 0.95, y, lo + 0.1), (-w * 0.62, y, lo - 0.45)]
    k = 11
    for i in range(n):
        for j in range(k):
            a0, b0 = i * k + j, i * k + (j + 1) % k
            f.append((a0, a0 + k, b0 + k, b0))
    o = [raw(v, f, HULL, "Hull", smooth=True, angle=40)]
    # a gold rail round the gunwale, a keel
    for s in (-1, 1):
        o.append(tube([(s * (w - 0.045), y, hi + 0.03) for y, w, lo, hi in rows], 0.075, GOLD, n=8))
        o.append(tube([(s * w * 0.98, y, lo + (hi - lo) * 0.45) for y, w, lo, hi in rows], 0.05, RED, n=6))
        for i in range(3, n - 2, 2):
            y, w, lo, hi = rows[i]
            o += [cyl(0.17, 0.06, (s * (w * 0.985), y, lo + (hi - lo) * 0.72), GOLD, rot=(0, R90, 0), verts=14), cyl(0.12, 0.08, (s * (w * 0.985), y, lo + (hi - lo) * 0.72), BLACK, rot=(0, R90, 0), verts=12)]
    # benches: four rows looking to the middle from each end
    c = []
    for s in (-1, 1):
        for r in range(4):
            y = s * (1.15 + r * 1.05)
            t = abs(y) / 6.6
            z = Z + 2.3 * t ** 2.6 * 0.55 + 0.1 + r * 0.06
            w = 1.62 * (1 - t ** 3.2) ** 0.5 - 0.14
            o += [bx(-w, w, y - 0.2, y + 0.2, z + 0.36, z + 0.44, RED, bevel=0.02), bx(-w, w, min(y + s * 0.17, y + s * 0.26), max(y + s * 0.17, y + s * 0.26), z + 0.44, z + 0.98, RED, bevel=0.03), tube([(-w, y - s * 0.34, z + 0.72), (w, y - s * 0.34, z + 0.72)], 0.03, GOLD, n=6),
                  bx(-w, w, y - 0.52, y + 0.52, z - 0.02, z, PLANK)]
            for q in range(3):
                a.spot("seat", (-0.9 + q * 0.9) * min(1.0, w / 1.3), y, z + 0.44, face=(0, -s))
    # the arms up to the axle, a mast's stump with a flag, a figurehead: a mover with a box
    for x in (-1.45, 1.45):
        for s in (-1, 1):
            o.append(tube([(x * 0.9, s * 3.4, Z + 1.5), (x * 1.0, s * 0.2, 0.0)], 0.13, GOLD, n=10))
    o.append(cyl(0.34, 3.4, (0, 0, 0), RED, rot=(0, R90, 0), verts=20))
    y, w, lo, hi = rows[-2]
    o += [sphere(0.36, (0, 6.75, hi + 0.35), F("#E8B890", 0.6), segs=18, rings=12), lathe_shell([(0.0, hi + 0.86), (0.3, hi + 0.74), (0.38, hi + 0.52), (0.37, hi + 0.46)], YEL, steps=18, at=(0, 6.75, 0)), box((0.62, 0.5, 0.5), (0, 7.3, hi - 0.25), CARD, bevel=0.01, segments=1), box((0.1, 0.51, 0.51), (0, 7.3, hi - 0.25), TAPE, bevel=0.0),
          sphere(0.45, (0, 6.7, hi - 0.35), BLUE, scale=(1, 0.8, 1.2), segs=16, rings=10)]
    o += [words("S.S. HERNIA", (s * 1.655, 0, Z + 0.72), 0.42, WHITE, face=(s, 0)) for s in (-1, 1)]
    o += bulbs([(s * (w_ + 0.03), y_, hi_ + 0.03) for y_, w_, lo_, hi_ in rows[1:-1] for s in (-1, 1)], 0.07, 4)
    a.part("Boat", o, col=[(0, 0, Z + 0.05, 2.9, 6.2, 0.3), (0, 0, Z + 0.55, 3.2, 7.0, 0.2)], made="wood")
    a.save()


ALL = {f.__name__: f for f in (vp_wheel, vp_wheel_rim, vp_box1, vp_box2, vp_box3, vp_tower, vp_tower_car, vp_carousel, vp_carousel_top, vp_swings, vp_swings_top, vp_swing, vp_ship, vp_boat)}

if __name__ == "__main__":
    main(ALL)
