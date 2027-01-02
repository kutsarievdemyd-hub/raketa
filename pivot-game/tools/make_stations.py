"""The stations: Pivot Central with its train shed, and one on each island in the island's own way
(see arch_kit.py; how the spots' names are read: make_hills.py).

    cd pivot-game/tools; ONLY=rs_central blender -b --python make_stations.py

On an island x is the way the train comes in, x = 0 the end of the line; y = 0 the middle of the track, the platform
on the left (+y) or, turned over, on the right. Pivot Central lies the way the map does, x east and y north, its
middle at (318, 107) of the world. The platforms are 1.45 high: that's where the trains' floors are.
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from arch_kit import *  # noqa: E402,F401,F403
from make_country import (CHROME, CONC, DARK, INK, STEEL, WHITE, YEL)  # noqa: E402,F401
from make_alps import snowcap  # noqa: E402,F401

HIGH = 1.45
EDGE = 1.65
RED = F("#B4322A", 0.5)
REDL = F("#C8322E", 0.45)
CREAM = F("#F3E8CF", 0.55)
GREEN = F("#2F5D46", 0.5)
NAVY = F("#1F3A5F", 0.5)
TEAL = F("#2AA79B", 0.45)
PINK = F("#F2799B", 0.5)
SUN = F("#FFC93C", 0.5)
BLACK = F("#1B1D22", 0.5)
GOLD = F("#D8A73B", 0.3, 0.7)
PAVE = T("paving", 2.0, "#E6E1D8", grime=0.5)
PAVED = T("paving", 2.0, "#8D8A88", grime=0.5)
CONCP = T("concrete", 3.0, "#C9C6BF")
CONCD = T("concrete", 3.0, "#77736F")
BRICK = T("brick", 2.0, "#D9A088", grime=0.5)
LIME = T("stone", 1.8, "#E6DCC6", grime=0.4)
COPPER = T("metal", 2.2, "#7FB8A2", thin=True)
ROOFM = T("metal", 2.2, "#C4CCD2", thin=True)
IRON = F("#2F4F63", 0.45, 0.5)
IRONL = F("#3E6E86", 0.45, 0.4)
PLANK = T("planks", 2.4, "#D8B486", grime=0.4)
PLANKG = T("planks", 2.4, "#A89C8C", grime=0.6)
PLANKD = T("planks", 2.4, "#6E5138", grime=0.5)
THATCH = T("thatch", 2.0, "#D9BE86", thin=True)
BAMBOO = F("#D9B45A", 0.5)
LOGW = T("wood", 1.6, "#8A5B3C", grime=0.5)
SNOW = T("snow", 3.0, "#F6FAFF", rough=0.9)
BASALT = T("basalt", 2.4, "#7F7873", grime=0.4)
SHINGLE = T("shingles", 1.4, "#46705A", thin=True, grime=0.4)
SIDING = T("siding", 2.4, "#F2EAD6", grime=0.3)
FLOORT = T("checker", 1.6, "#F2EFE6", rough=0.5, grime=0.2)
WARM = L("#FFE2AE", 3.0, "#F4E8CE")
WARMW = L("#FFE8C4", 1.6, "#E9E4D6")
GLOWR = L("#FF4326", 3.0, "#C7402B")
LAVA = L("#FF5A1F", 3.0, "#F0502A")
AQUA = L("#8FF3EA", 2.0, "#DFF5F2")
PAPER = F("#F6EFDC", 0.9)


def cone(r1, r2, h, at, m, verts=8, rot=(0, 0, 0)):
    return cyl(r1, h, at, m, rot=rot, verts=verts, r2=r2)


def ball(r, at, m, seg=10, rings=7, scale=(1, 1, 1)):
    vs = [(0, 0, r)]
    for j in range(1, rings):
        t = math.pi * j / rings
        vs += [(r * math.sin(t) * math.cos(math.tau * i / seg), r * math.sin(t) * math.sin(math.tau * i / seg), r * math.cos(t)) for i in range(seg)]
    vs.append((0, 0, -r))
    fs = [(0, 1 + i, 1 + (i + 1) % seg) for i in range(seg)]
    for j in range(rings - 2):
        a, b = 1 + j * seg, 1 + (j + 1) * seg
        fs += [(a + i, b + i, b + (i + 1) % seg, a + (i + 1) % seg) for i in range(seg)]
    a = 1 + (rings - 2) * seg
    fs += [(a + i, len(vs) - 1, a + (i + 1) % seg) for i in range(seg)]
    return raw([(at[0] + x * scale[0], at[1] + y * scale[1], at[2] + z * scale[2]) for x, y, z in vs], fs, m, "Ball", smooth=True, angle=60, out=False)


class Sta:
    """An island's station; `side` +1: the platform's on the left of a train coming in, -1: on the right."""
    def __init__(s, name, side):
        s.a = Arch(name)
        s.k = side
        s.n = 0

    def b(s, x0, x1, y0, y1, z0, z1, m, bevel=0.0):
        lo, hi = sorted((y0 * s.k, y1 * s.k))
        return bx(x0, x1, lo, hi, z0, z1, m, bevel)

    def c(s, x0, x1, y0, y1, z0, z1):
        return ((x0 + x1) / 2, (y0 + y1) / 2 * s.k, (z0 + z1) / 2, x1 - x0, abs(y1 - y0), z1 - z0)

    def p(s, x, y, z):
        return (x, y * s.k, z)

    def spot(s, name, x, y, z=HIGH, face=(0, -1)):
        s.a.spot(name, x, y * s.k, z, (face[0], face[1] * s.k))

    def write(s, txt, x, y, z, size, m, face=(0, -1), extrude=0.0):
        """Writing at a wall, read from the side `face`."""
        return letters(txt, s.p(x, y, z), size, m, face=(face[0], face[1] * s.k), extrude=extrude)

    def platform(s, long, deep, top, wall_, edge=YEL, x1=-3.0, stairs=(), ramp=True):
        """The platform, a ramp down at the end of the line, stairs on the far side of it at each x of `stairs`."""
        x0, y0, y1 = -long, EDGE, EDGE + deep
        o = [s.b(x0, x1, y0, y1, HIGH - 0.12, HIGH, top), s.b(x0, x1, y0 + 0.1, y1 - 0.05, -0.4, HIGH - 0.12, wall_),
             s.b(x0, x1, y0 + 0.25, y0 + 0.6, HIGH, HIGH + 0.008, edge)]
        c = [s.c(x0, x1, y0, y1, -0.4, HIGH)]
        walk = []
        if ramp:
            r1, w0, w1 = x1 + 7.8, EDGE + 0.6, min(y1, EDGE + 4.2)
            q = [s.p(x1, w0, HIGH), s.p(r1, w0, 0.0), s.p(r1, w1, 0.0), s.p(x1, w1, HIGH)]
            low = [(v[0], v[1], -0.4) for v in q]
            r = raw(q + low, [(0, 1, 2, 3), (4, 7, 6, 5), (0, 4, 5, 1), (1, 5, 6, 2), (2, 6, 7, 3), (3, 7, 4, 0)], top, "Ramp")
            o.append(r)
            walk.append(quad(*(q if s.k > 0 else q[::-1]), top))
            for y in (w0 + 0.08, w1 - 0.08):
                n = 4
                for i in range(n + 1):
                    x = x1 + (r1 - x1) * i / n
                    z = HIGH * (1 - i / n)
                    o.append(s.b(x - 0.04, x + 0.04, y - 0.04, y + 0.04, z, z + 0.95, STEEL))
                o.append(beam(s.p(x1, y, HIGH + 0.95), s.p(r1, y, 0.95), 0.07, STEEL))
        for x in stairs:
            n = 6
            for i in range(n):
                h = HIGH * (n - i) / (n + 1.0)
                o.append(s.b(x - 1.6, x + 1.6, y1 + 0.32 * i, y1 + 0.32 * (i + 1), -0.2, h, top))
            q = [s.p(x - 1.6, y1, HIGH), s.p(x + 1.6, y1, HIGH), s.p(x + 1.6, y1 + 0.32 * (n + 0.6), 0.0), s.p(x - 1.6, y1 + 0.32 * (n + 0.6), 0.0)]
            walk.append(quad(*(q if s.k > 0 else q[::-1]), top))
        s.a.part("Platform", o, c, "stone", fixed=True, walk=walk or None)

    def buffers(s, x=0.0, y=0.0, name="Buffers", way=1.0):
        """What stops a train that didn't. `way`: +1, trains come towards +x."""
        f = lambda a, b: tuple(sorted((x + a * way, x + b * way)))
        o = []
        for u in (-0.7175, 0.7175):
            a, b = f(0.0, 0.18)
            o.append(bx(a, b, y * s.k + u - 0.09, y * s.k + u + 0.09, 0.0, 1.62, DARK))
            o.append(beam((x + 0.1 * way, y * s.k + u, 1.3), (x + 1.9 * way, y * s.k + u, 0.1), 0.14, DARK))
            o.append(cyl(0.24, 0.1, (x - 0.42 * way, y * s.k + u * 1.2, 1.36), DARK, rot=(0, R90, 0), verts=14))
            o.append(cyl(0.09, 0.4, (x - 0.2 * way, y * s.k + u * 1.2, 1.36), STEEL, rot=(0, R90, 0), verts=8))
        a, b = f(-0.06, 0.16)
        for i in range(6):
            o.append(bx(a, b, y * s.k - 1.35 + i * 0.45, y * s.k - 0.9 + i * 0.45, 1.16, 1.6, REDL if i % 2 == 0 else WHITE))
        a, b = f(-0.04, 0.1)
        o.append(bx(a, b, y * s.k - 0.14, y * s.k + 0.14, 1.72, 2.0, GLOWR))
        o.append(bx(a, b, y * s.k - 0.03, y * s.k + 0.03, 1.6, 1.72, DARK))
        q = sorted((x - 0.5 * way, x + 1.9 * way))
        s.a.part(name, o, [((q[0] + q[1]) / 2, y * s.k, 0.8, q[1] - q[0], 2.7, 1.6)], "metal", spec=["shove", 7.0, 900])

    def lamp(s, x, y, z=HIGH, m=IRON, high=3.7, look="globe"):
        s.n += 1
        o = [cyl(0.13, 0.3, s.p(x, y, z + 0.15), m, verts=8), cyl(0.05, high, s.p(x, y, z + high / 2), m, verts=7)]
        if look == "globe":
            o += [ball(0.2, s.p(x, y, z + high + 0.16), WARM, seg=12, rings=8), cyl(0.12, 0.06, s.p(x, y, z + high), m, verts=8)]
        elif look == "lantern":
            o += [cone(0.13, 0.2, 0.34, s.p(x, y, z + high + 0.17), WARM, verts=6), cone(0.27, 0.03, 0.2, s.p(x, y, z + high + 0.44), m, verts=6)]
        else:
            o += [s.b(x - 0.55, x + 0.55, y - 0.09, y + 0.09, z + high - 0.05, z + high + 0.05, m), s.b(x - 0.5, x + 0.5, y - 0.06, y + 0.06, z + high - 0.08, z + high - 0.05, WARM)]
        s.a.part("Lamp%d" % s.n, o, [s.c(x - 0.12, x + 0.12, y - 0.12, y + 0.12, z, z + high)], "metal")
        s.a.light(x, y * s.k, z + high + 0.1, "#FFE2AE", 1.3, 9.0, night=True)

    def board(s, txt, x, y, m, ink, size=0.5, z=HIGH, high=2.1, w=None, post=IRON, sub=None, text=None):
        """The station's name, on two legs, to be read from the train and from behind."""
        s.n += 1
        w = w or len(txt) * size * 0.68 + 0.7
        h = size * 1.7 + (size * 0.7 if sub else 0)
        o = [s.b(x - w / 2, x + w / 2, y - 0.05, y + 0.05, z + high, z + high + h, m), s.b(x - w / 2 - 0.06, x + w / 2 + 0.06, y - 0.035, y + 0.035, z + high - 0.06, z + high + h + 0.06, ink)]
        for e in (-1, 1):
            o.append(s.b(x + e * w * 0.38 - 0.05, x + e * w * 0.38 + 0.05, y - 0.03, y + 0.03, z, z + high, post))
            up = z + high + h - size * 0.88
            o.append(s.write(txt, x, y + e * 0.056, up, size, ink, (0, e)))
            if sub:
                o.append(s.write(sub, x, y + e * 0.056, z + high + size * 0.48, size * 0.42, ink, (0, e)))
        s.a.part("Name%d" % s.n, o, [s.c(x - w / 2, x + w / 2, y - 0.06, y + 0.06, z + high, z + high + h), s.c(x - w * 0.38 - 0.05, x - w * 0.38 + 0.05, y - 0.05, y + 0.05, z, z + high),
                                     s.c(x + w * 0.38 - 0.05, x + w * 0.38 + 0.05, y - 0.05, y + 0.05, z, z + high)], "metal")

    def bench(s, x, y, m, legs, z=HIGH, w=1.9, face=-1):
        s.n += 1
        o = [s.b(x - w / 2, x + w / 2, y - 0.22, y + 0.02, z + 0.42, z + 0.47, m), s.b(x - w / 2, x + w / 2, y - 0.0, y + 0.22, z + 0.42, z + 0.47, m),
             s.b(x - w / 2, x + w / 2, y - face * 0.22, y - face * 0.27, z + 0.62, z + 0.9, m)]
        for e in (-1, 1):
            o += [s.b(x + e * (w / 2 - 0.2) - 0.04, x + e * (w / 2 - 0.2) + 0.04, y - 0.22, y + 0.22, z, z + 0.42, legs), s.b(x + e * (w / 2 - 0.2) - 0.04, x + e * (w / 2 - 0.2) + 0.04, y - face * 0.2, y - face * 0.26, z + 0.4, z + 0.9, legs)]
        s.a.part("Bench%d" % s.n, o, [s.c(x - w / 2, x + w / 2, y - 0.25, y + 0.25, z, z + 0.5)], "wood", spec=["shove", 2.5, 30])

    def canopy(s, x0, x1, y0, y1, z, posts, post, roof, on_name="Roof", thick=0.09, step=4.2):
        """Posts along two lines, and `roof` (what it's made of, its solid boxes) on them."""
        n = max(1, int(round((x1 - x0) / step)))
        names = []
        for i in range(n + 1):
            for j, y in enumerate(posts):
                x = x0 + 0.5 + (x1 - x0 - 1.0) * i / n
                nm = "Post%d%d" % (i, j)
                s.a.part(nm, post(x, y), [s.c(x - 0.1, x + 0.1, y - 0.1, y + 0.1, HIGH, z)], "wood", spec=["fall", 3.0, 40])
                names.append(nm)
        s.a.part(on_name, roof[0], roof[1], "wood", on=names)

    def save(s):
        s.a.save()


def gable(x0, x1, y0, y1, z, rise, m, thick=0.12, over=0.0, k=1):
    """A roof with its ridge along x."""
    y0, y1 = sorted((y0 * k, y1 * k))
    mid = (y0 + y1) / 2
    up = [(y0 - over, z), (mid, z + rise), (y1 + over, z)]
    lo = [(y1 + over, z - thick), (mid, z + rise - thick * 1.15), (y0 - over, z - thick)]
    return prism(up + lo, "x", x0, x1, m, "Gable")


def clock(at, r, face, rim=GOLD, dial=WARMW):
    """A clock on a wall at `at`, looking along `face`."""
    f = Vector((face[0], face[1], 0))
    t = Vector((-f.y, f.x, 0))
    c = Vector(at)
    rot = (R90, 0, math.atan2(-f.x, f.y))
    o = [cyl(r, 0.08, tuple(c + f * 0.04), rim, rot=rot, verts=28), cyl(r * 0.88, 0.03, tuple(c + f * 0.09), dial, rot=rot, verts=28)]
    for i in range(12):
        w = math.tau * i / 12
        d = t * math.sin(w) + Vector((0, 0, 1)) * math.cos(w)
        o.append(beam(tuple(c + f * 0.112 + d * r * 0.7), tuple(c + f * 0.112 + d * r * 0.82), 0.035 * r, INK))
    for w, l, th in ((rad(306), 0.46, 0.06), (rad(54), 0.7, 0.04)):
        d = t * -math.sin(w) + Vector((0, 0, 1)) * math.cos(w)
        o.append(beam(tuple(c + f * 0.12 - d * r * 0.1), tuple(c + f * 0.12 + d * r * l), th * r, INK))
    return o


# ------------------------------------------------------------------ the palms

def rs_palm():
    s = Sta("rs_palm", 1)
    s.platform(33.0, 5.2, PLANK, PLANKD, SUN, stairs=(-17.0,))
    s.buffers()
    back = EDGE + 5.2
    # a long roof of thatch on bamboo
    def post(x, y):
        o = [cyl(0.075, 3.0, s.p(x, y, HIGH + 1.5), BAMBOO, verts=8)]
        o += [cyl(0.095, 0.05, s.p(x, y, HIGH + z), PLANKD, verts=8) for z in (0.6, 1.3, 2.0, 2.7)]
        return o
    z = HIGH + 3.0
    r = [gable(-31.0, -8.0, 2.6, back + 0.7, z, 1.9, THATCH, 0.3, 0.3)]
    for i in range(12):
        x = -30.6 + i * 2.0
        r += [beam(s.p(x, 2.5, z - 0.22), s.p(x, (3.3 + back) / 2, z + 1.55), 0.09, BAMBOO), beam(s.p(x, back + 0.8, z - 0.22), s.p(x, (3.3 + back) / 2, z + 1.55), 0.09, BAMBOO)]
    r += [cyl(0.07, 23.4, s.p(-19.5, y, z - 0.05), BAMBOO, rot=(0, R90, 0), verts=7) for y in (3.4, back - 0.4)]
    # lanterns along the eaves
    for i in range(10):
        r.append(ball(0.13, s.p(-29.6 + i * 2.3, 2.7, z - 0.42), (AQUA, WARM, GLOWR)[i % 3], seg=8, rings=6))
    s.canopy(-31.0, -8.0, 2.6, back + 0.7, z, (3.4, back - 0.4), post, (r, [s.c(-31.0, -8.0, 2.4, (2.4 + back + 0.9) / 2, z + 0.4, z + 1.4), s.c(-31.0, -8.0, (2.4 + back + 0.9) / 2, back + 0.9, z + 0.4, z + 1.4)]), step=5.4)
    s.board("PALM POINT", -19.0, back - 0.15, TEAL, F("#FFF6DE", 0.6), 0.62, sub="you have arrived. sorry.", post=BAMBOO, high=1.7)
    # surfboards that wait for the train too
    for i, (m, tilt) in enumerate(((PINK, 7), (SUN, -5), (TEAL, 4))):
        x = -29.6 + i * 0.75
        q = [(0.0, 0.0), (0.2, 0.12), (0.29, 0.6), (0.3, 1.2), (0.22, 1.75), (0.0, 2.1), (-0.22, 1.75), (-0.3, 1.2), (-0.29, 0.6), (-0.2, 0.12)]
        o = prism([(x + u * math.cos(rad(tilt)) + v * math.sin(rad(tilt)), HIGH + 0.02 + v) for u, v in q], "y", *sorted(((back - 0.16) * s.k, (back - 0.09) * s.k)), m)
        w = s.b(x - 0.03 + 0.4 * math.sin(rad(tilt)), x + 0.03 + 0.4 * math.sin(rad(tilt)), back - 0.17, back - 0.08, HIGH + 0.3, HIGH + 1.8, WHITE)
        s.a.part("Surf%d" % i, [o, w], [s.c(x - 0.25, x + 0.25, back - 0.17, back - 0.08, HIGH, HIGH + 2.0)], "wood", spec=["shove", 1.5, 6])
    # a counter that sells coconuts and tickets, in this order
    o = [s.b(-13.2, -10.2, back - 1.7, back - 1.2, HIGH, HIGH + 1.0, PLANKD), s.b(-13.4, -10.0, back - 1.85, back - 1.05, HIGH + 1.0, HIGH + 1.08, PLANK)]
    for i in range(9):
        o.append(cyl(0.045, 0.98, s.p(-13.05 + i * 0.34, back - 1.72, HIGH + 0.5), BAMBOO, verts=6))
    o.append(s.write("COCONUTS  &  TICKETS", -11.7, back - 1.79, HIGH + 0.72, 0.21, F("#FFF6DE", 0.6), (0, -1)))
    for i in range(3):
        o.append(ball(0.12, s.p(-12.9 + i * 0.3, back - 1.45, HIGH + 1.19), F("#6B4A2E", 0.9), seg=8, rings=6))
    s.a.part("Counter", o, [s.c(-13.4, -10.0, back - 1.85, back - 1.05, HIGH, HIGH + 1.08)], "wood")
    s.spot("who:ped_beach|ped_barista:till", -11.7, back - 0.7)
    s.bench(-23.5, back - 0.7, PLANK, BAMBOO)
    s.bench(-26.6, back - 0.7, PLANK, BAMBOO)
    s.spot("sit:ped_tourist|ped_beach:slouch|sit:0.47", -23.8, back - 0.72)
    s.spot("sit:ped_granny|ped_lady:sit:0.47", -26.2, back - 0.72)
    s.spot("who:ped_tourist|ped_beach:film|phone2", -11.0, EDGE + 1.6)
    s.spot("who:ped_parent|ped_kid:stand|bag", -21.0, EDGE + 1.9, face=(0.4, -1))
    s.spot("p:suitcase", -22.2, EDGE + 2.6, face=(1, 0.3))
    s.spot("p:suitcase", -9.9, EDGE + 2.0, face=(1, -0.4))
    s.spot("p:flamingo", -6.4, back - 0.5)
    s.spot("p:flamingo", -5.6, back - 0.9, face=(0.6, -1))
    s.lamp(-6.6, EDGE + 1.0, m=BAMBOO, look="lantern")
    s.lamp(-32.2, EDGE + 1.0, m=BAMBOO, look="lantern")
    # the way to the town: boards on the grass, with torches
    o = [s.b(-18.6, -15.4, back + 1.9, 45.7, -0.05, 0.07, PLANK)]
    for y in range(12, 46, 8):
        for x in (-18.9, -15.1):
            o += [cyl(0.05, 1.5, s.p(x, y, 0.75), BAMBOO, verts=6), cone(0.05, 0.12, 0.2, s.p(x, y, 1.56), PLANKD, verts=7), cone(0.09, 0.01, 0.3, s.p(x, y, 1.8), LAVA, verts=6)]
    s.a.part("Way", o, [s.c(-18.6, -15.4, back + 1.9, 45.7, -0.3, 0.07)], "wood", fixed=True)
    s.spot("t:palm_a", -34.6, back + 2.2, 0.0)
    s.spot("t:palm_b", -4.0, back + 3.4, 0.0)
    s.spot("t:palm_c", -24.6, back + 6.0, 0.0)
    s.spot("t:palm_a", -10.0, back + 8.0, 0.0)
    s.spot("t:jungle_c", -13.2, back + 3.0, 0.0)
    for x, y, k in ((-20.4, 3.0, "jungle_a"), (-22.0, 3.6, "bloom_a"), (-27.5, 1.8, "bush_a"), (-29.6, 2.2, "bloom_a"), (-31.4, 1.6, "jungle_b"), (-8.2, 2.0, "bloom_a"), (-6.6, 2.6, "bush_a"),
                    (-13.6, 14.0, "bloom_a"), (-20.3, 18.0, "bush_b"), (-13.4, 26.0, "jungle_a"), (-20.6, 31.0, "bloom_a"), (-13.8, 38.0, "bush_a"), (4.0, 5.0, "jungle_b"), (6.0, 3.0, "bloom_a")):
        s.spot("t:" + k, x, back + y, 0.0)
    for x, y in ((-26.0, 12.0), (-8.0, 20.0), (-27.0, 27.0), (-7.0, 34.0)):
        s.spot("t:palm_%s" % "abc"[int(y) % 3], x, back + y, 0.0)
    for i in range(4):
        s.spot("p:bicycle", -22.0 - i * 0.75, 42.6, 0.0, face=(0, 1))
    s.spot("car:car_taxi", -9.0, 43.6, 0.0, face=(1, 0))
    s.spot("who:ped_driver|ped_courier:lean|phone", -11.6, 42.0, 0.0, face=(0.3, -1))
    s.save()


# ------------------------------------------------------------------ the snow

def rs_snow():
    s = Sta("rs_snow", 1)
    s.platform(42.0, 5.0, PLANKG, PLANKD, SUN, stairs=(-14.0,))
    s.buffers()
    back = EDGE + 5.0
    z = HIGH + 3.1
    # a log cabin with its front open to the trains, a stove in it
    x0, x1, y0 = -27.0, -17.0, EDGE + 1.9
    logs = lambda a, b, y, z0, z1, along: [cyl(0.15, b - a, s.p((a + b) / 2, y, z0 + 0.15 + 0.28 * i) if along == "x" else s.p(y, (a + b) / 2, z0 + 0.15 + 0.28 * i), LOGW, rot=(0, R90, 0) if along == "x" else (R90, 0, 0), verts=8)
                                              for i in range(int((z1 - z0) / 0.28))]
    s.a.part("Back", logs(x0 - 0.3, x1 + 0.3, back - 0.2, HIGH, z, "x"), [s.c(x0, x1, back - 0.35, back - 0.05, HIGH, z)], "wood")
    for nm, x in (("Left", x0), ("Right", x1)):
        s.a.part(nm, logs(y0, back + 0.1, x, HIGH, z, "y"), [s.c(x - 0.15, x + 0.15, y0, back, HIGH, z)], "wood")
    s.a.part("PostM", [cyl(0.13, 3.1, s.p(-22.0, y0 + 0.1, HIGH + 1.55), LOGW, verts=8)], [s.c(-22.13, -21.87, y0 - 0.03, y0 + 0.23, HIGH, z)], "wood")
    r = [gable(x0 - 1.0, x1 + 1.0, y0 - 1.2, back + 0.6, z, 2.2, SHINGLE, 0.16, 0.1), gable(x0 - 1.1, x1 + 1.1, y0 - 1.25, back + 0.65, z + 0.24, 2.2, SNOW, 0.26, 0.12)]
    r += [cone(0.05, 0.005, 0.2 + 0.17 * ((i * 7) % 4), s.p(x0 - 0.9 + i * 0.42, y0 - 1.3, z - 0.02 - (0.2 + 0.17 * ((i * 7) % 4)) / 2), F("#D3ECFA", 0.12), verts=5, rot=(math.pi, 0, 0)) for i in range(28)]
    r += [cyl(0.16, 2.0, s.p(-19.0, back - 0.7, z + 1.6), DARK, verts=10), cone(0.28, 0.02, 0.2, s.p(-19.0, back - 0.7, z + 2.75), DARK, verts=10)]
    m = (y0 - 1.3 + back + 0.7) / 2
    s.a.part("Roof", r, [s.c(x0 - 1, x1 + 1, y0 - 1.3, m, z + 0.5, z + 1.7), s.c(x0 - 1, x1 + 1, m, back + 0.7, z + 0.5, z + 1.7)], "wood", on=["Back", "Left", "Right", "PostM"])
    o = [cyl(0.32, 0.8, s.p(-19.0, back - 0.75, HIGH + 0.6), DARK, verts=14), cyl(0.09, 2.2, s.p(-19.0, back - 0.75, HIGH + 2.1), DARK, verts=8), s.b(-19.16, -18.84, back - 1.1, back - 1.05, HIGH + 0.45, HIGH + 0.72, LAVA)]
    o += [s.b(-19.0 + e * 0.2 - 0.03, -19.0 + e * 0.2 + 0.03, back - 0.95, back - 0.55, HIGH, HIGH + 0.25, DARK) for e in (-1, 1)]
    s.a.part("Stove", o, [s.c(-19.35, -18.65, back - 1.1, back - 0.4, HIGH, HIGH + 1.0)], "metal", spec=["shove", 3.5, 90])
    s.a.light(-19.0, (back - 1.6) * s.k, HIGH + 0.8, "#FF9A4A", 1.4, 5.0)
    s.board("NUMB TOE HALT", -33.0, back - 0.3, F("#7A2A22", 0.6), CREAM, 0.55, sub="trains may be colder than they appear", post=LOGW, high=1.6)
    s.bench(-24.0, back - 0.75, PLANKD, LOGW, w=2.6)
    s.spot("sit:ped_skier|ped_woolly:sit|slouch:0.47", -24.6, back - 0.77)
    s.spot("sit:ped_grandpa|ped_nun:sit:0.47", -23.5, back - 0.77)
    s.spot("who:ped_sherpa|ped_woolly:reach|clasp", -20.0, back - 1.6, face=(0.9, 0.5))
    s.spot("who:ped_skier2|ped_skier:stand|akimbo", -10.0, EDGE + 1.8)
    s.spot("fix:ski_rack", -29.0, back - 0.45, face=(0, -1))
    s.spot("p:sledge", -15.6, back - 0.7, face=(1, 0))
    s.spot("p:suitcase", -10.8, EDGE + 2.2, face=(0.4, 1))
    for x in (-39.0, -29.0, -13.0, -5.0):
        s.lamp(x, back - 0.35 if x < -20 else EDGE + 4.6, m=LOGW, look="lantern", high=3.0)
    # snow that was shovelled off, and what was shovelled last
    o = []
    for i, (x, r_) in enumerate(((-40.0, 1.2), (-37.0, 0.9), (-31.0, 1.3), (-8.0, 1.1), (-6.4, 0.8))):
        o.append(ball(1.0, s.p(x, back + 0.8, 0.05), SNOW, scale=(r_ * 1.3, r_, r_ * 0.62), seg=12, rings=8))
    s.a.part("Heaps", o, [], "wood", fixed=True)
    s.spot("t:fir_a", -46.0, back + 5.0, 0.0)
    s.spot("t:fir_b", -43.0, back + 9.0, 0.0)
    s.spot("p:sledge", -17.4, back + 3.4, 0.0, face=(0.3, 1))
    s.spot("p:sledge", -18.6, back + 3.0, 0.0, face=(-0.2, 1))
    s.spot("p:drum", -28.0, back + 1.0, 0.0)
    s.spot("p:pallet_boxes", -29.2, back + 1.1, 0.0)
    s.a.part("Way", [s.b(-15.6, -12.4, back + 1.9, back + 7.2, -0.05, 0.06, T("cobble", 2.0, "#C9CDD2"))], [s.c(-15.6, -12.4, back + 1.9, back + 7.2, -0.3, 0.06)], "stone", fixed=True)
    s.save()


# ------------------------------------------------------------------ the volcano

def rs_volcano():
    s = Sta("rs_volcano", -1)
    s.platform(60.0, 6.0, PAVED, BASALT, SUN, stairs=(-30.0, -52.0))
    s.buffers()
    back = EDGE + 6.0
    # one long wing of concrete on black legs, with cracks in it that glow
    names = []
    for i in range(6):
        x = -52.0 + i * 8.4
        o = [raw([s.p(x - 0.9, back - 0.9, HIGH), s.p(x + 0.9, back - 0.9, HIGH), s.p(x + 0.9, back - 0.2, HIGH), s.p(x - 0.9, back - 0.2, HIGH),
                  s.p(x - 0.28, back - 2.2, HIGH + 3.9), s.p(x + 0.28, back - 2.2, HIGH + 3.9), s.p(x + 0.28, back - 1.5, HIGH + 3.9), s.p(x - 0.28, back - 1.5, HIGH + 3.9)],
                 [(0, 1, 2, 3), (4, 7, 6, 5), (0, 4, 5, 1), (1, 5, 6, 2), (2, 6, 7, 3), (3, 7, 4, 0)], BASALT, "Leg")]
        s.a.part("Leg%d" % i, o, [s.c(x - 0.5, x + 0.5, back - 1.9, back - 0.4, HIGH, HIGH + 3.9)], "stone")
        names.append("Leg%d" % i)
    z = HIGH + 3.9
    prof = lambda x: [(EDGE + 0.4, z + 1.15), (EDGE + 2.6, z + 0.55), (back - 1.7, z + 0.3), (back + 0.8, z + 0.7)]
    xs = [-57.0 + 50.0 * i / 20 for i in range(21)]
    vs, fs = [], []
    for x in xs:
        w = 0.16 * math.sin((x + 57.0) * math.tau / 8.4 - 0.6)
        up = prof(x)
        for y, h in up:
            vs.append(s.p(x, y, h + w + 0.13))
        for y, h in up[::-1]:
            vs.append(s.p(x, y, h + w - 0.13))
    m = 8
    for i in range(len(xs) - 1):
        for j in range(m):
            k = (j + 1) % m
            fs.append((i * m + j, i * m + k, (i + 1) * m + k, (i + 1) * m + j))
    fs += [tuple(range(m)), tuple((len(xs) - 1) * m + j for j in range(m))]
    r = [raw(vs, fs, CONCD, "Wing", smooth=True, angle=30)]
    at = lambda x, t: next(((y0 + (y1 - y0) * (t - a) / (b - a), h0 + (h1 - h0) * (t - a) / (b - a)) for (y0, h0), (y1, h1), a, b in zip(prof(x), prof(x)[1:], (0, 1 / 3, 2 / 3), (1 / 3, 2 / 3, 1.0001)) if a <= t <= b))
    import random
    rnd = random.Random(4)
    for i in range(9):
        x, t = -55.0 + i * 5.4, 0.08
        while t < 0.62:
            x2, t2 = x + rnd.uniform(-0.9, 0.9), t + 0.14
            q = []
            for a, b in ((x, t), (x2, t2)):
                y, h = at(a, min(b, 1.0))
                q.append((a, y, h + 0.16 * math.sin((a + 57.0) * math.tau / 8.4 - 0.6) - 0.145))
            r.append(beam(s.p(*q[0]), s.p(*q[1]), 0.06, LAVA))
            x, t = x2, t2
    s.a.part("Wing", r, [s.c(-57.0, -7.0, EDGE + 0.4, back + 0.8, z + 0.2, z + 0.9)], "stone", on=names)
    for x in (-50.0, -40.0, -30.0, -20.0, -10.0):
        s.a.light(x, (EDGE + 2.0) * s.k, HIGH + 3.6, "#FF9A5A", 1.2, 9.0, night=True)
    s.board("HOT FOOT STATION", -24.0, back - 0.1, BLACK, F("#FF8A4A", 0.5), 0.6, sub="mind the gap. mind the lava. mind the gap in the lava.", high=1.7)
    # a glass box that sells fire insurance
    zc = HIGH
    o = [s.b(-13.0, -8.6, back - 2.6, back - 0.2, zc, zc + 0.12, BLACK), s.b(-13.2, -8.4, back - 2.8, back - 0.0, zc + 2.6, zc + 2.8, BLACK), s.b(-13.0, -8.6, back - 2.6, back - 2.5, zc + 0.12, zc + 0.95, REDL)]
    o += [s.b(x - 0.05, x + 0.05, y - 0.05, y + 0.05, zc, zc + 2.6, BLACK) for x in (-12.95, -8.65) for y in (back - 2.55, back - 0.25)]
    o += [s.b(-12.95, -8.65, back - 0.27, back - 0.23, zc + 0.12, zc + 2.6, W("dark")), s.write("FIRE INSURANCE", -10.8, back - 2.83, zc + 2.7, 0.2, F("#FF8A4A", 0.5), (0, -1)), s.write("(and tickets)", -10.8, back - 2.62, zc + 0.6, 0.2, WHITE, (0, -1))]
    s.a.part("Kiosk", o, [s.c(-13.0, -8.6, back - 2.6, back - 2.5, zc, zc + 0.95), s.c(-13.0, -8.6, back - 0.3, back - 0.2, zc, zc + 2.6), s.c(-13.2, -8.4, back - 2.8, back, zc + 2.6, zc + 2.8), s.c(-13.0, -12.9, back - 2.6, back - 0.2, zc, zc + 2.6)], "metal")
    s.spot("who:ped_clerk|ped_steward:till", -10.8, back - 1.6)
    for x in (-46.0, -36.0, -17.4):
        s.bench(x, back - 2.9 if x > -20 else back - 2.6, BASALT, BLACK, w=2.4)
    s.spot("sit:ped_tourist|ped_parent:sit|slouch:0.47", -45.6, back - 2.62)
    s.spot("sit:ped_punk|ped_student:slouch|sit:0.47", -36.4, back - 2.62)
    s.spot("sit:ped_kid|ped_girl:sit:0.47", -17.0, back - 2.92)
    s.spot("who:ped_tourist|ped_lady:map|film", -28.0, EDGE + 1.8)
    s.spot("who:ped_parent|ped_tourist:stand|point", -21.5, EDGE + 1.7, face=(-0.4, -1))
    s.spot("who:ped_kid|ped_girl:cheer|balloon", -20.6, EDGE + 1.9, face=(0.3, -1))
    s.spot("p:extinguisher", -14.0, back - 0.5)
    s.spot("p:extinguisher", -14.5, back - 0.5)
    s.spot("p:extinguisher", -15.0, back - 0.5)
    s.spot("fix:vending_machine", -42.0, back - 0.55)
    # out to the road and LAVALAND's gate on the other side of it
    o = [s.b(-32.4, -27.6, back + 1.9, 23.4, -0.05, 0.05, PAVED)]
    for e in (-1, 1):
        for y in (12.0, 18.0, 23.0):
            x = -30.0 + e * 2.9
            o += [cone(0.42, 0.3, 0.7, s.p(x, y, 0.35), BASALT, verts=7), cone(0.27, 0.02, 0.5, s.p(x, y, 0.92), LAVA, verts=7)]
    for x, y, k in ((-36.0, 2.4, "bush_a"), (-38.4, 3.0, "bloom_a"), (-41.0, 2.0, "bush_b"), (-47.0, 2.6, "bloom_a"), (-24.6, 2.2, "bloom_a"), (-22.0, 2.8, "bush_a"), (-12.0, 2.2, "bush_b"), (-8.0, 3.0, "bloom_a"), (-56.0, 2.6, "bush_a")):
        s.spot("t:" + k, x, back + y, 0.0)
    for x, y in ((-44.0, 8.0), (-17.0, 7.6), (-6.0, 8.6), (-57.0, 8.2)):
        s.spot("t:cypress_a", x, back + y, 0.0)
    for i in range(3):
        s.spot("p:bicycle", -25.4 + i * 0.8, back + 6.0, 0.0, face=(0, 1))
    s.spot("p:trash_can", -34.6, back + 2.8, 0.0)
    s.a.part("Way", o, [s.c(-32.4, -27.6, back + 1.9, 23.4, -0.3, 0.05)] + [s.c(-30.0 + e * 2.9 - 0.35, -30.0 + e * 2.9 + 0.35, y - 0.35, y + 0.35, 0, 0.8) for e in (-1, 1) for y in (12.0, 18.0, 23.0)], "stone", fixed=True)
    s.save()


# ------------------------------------------------------------------ the Cove

def rs_cove():
    s = Sta("rs_cove", -1)
    s.platform(42.0, 6.0, PAVE, BRICK, WHITE, stairs=())
    s.buffers()
    back = EDGE + 6.0
    # the station house: cream boards, green trim, a bay for whoever sells the tickets
    x0, x1, y0, y1, h = -30.0, -14.0, EDGE + 3.4, EDGE + 9.2, 3.4
    zt = HIGH + h
    s.a.part("Floor", [s.b(x0 - 0.1, x1 + 0.1, back - 0.05, y1 + 0.1, -0.4, HIGH, BRICK), s.b(x0 + 0.1, x1 - 0.1, y0 + 0.1, y1 - 0.1, HIGH, HIGH + 0.02, PLANK)], [s.c(x0 - 0.1, x1 + 0.1, back - 0.05, y1 + 0.1, -0.4, HIGH + 0.02)], "stone", fixed=True)
    f = [(-28.6, -27.0, HIGH + 0.8, HIGH + 2.5), (-26.0, -24.4, HIGH + 0.8, HIGH + 2.5), (-23.0, -20.6, HIGH, HIGH + 2.5), (-19.0, -17.4, HIGH + 0.8, HIGH + 2.5), (-16.6, -15.0, HIGH + 0.8, HIGH + 2.5)]
    ky = lambda y: y * s.k
    names = []
    for nm, y, holes in (("Front", y0, f), ("Rear", y1, [(-28.4, -26.4, HIGH + 0.9, HIGH + 2.4), (-23.0, -21.0, HIGH + 0.9, HIGH + 2.4), (-17.6, -15.6, HIGH + 0.9, HIGH + 2.4)])):
        o, c = wall("x", ky(y), 0.2, x0, x1, HIGH, zt, SIDING, holes)
        for a, b, lo, hi in holes:
            if lo > HIGH + 0.1:
                o += frame("x", ky(y), a, b, lo, hi, GREEN, deep=0.28, bars_u=1, bars_z=1)
            else:
                o += [bx(a - 0.09, a, ky(y) - 0.14, ky(y) + 0.14, lo, hi + 0.09, GREEN), bx(b, b + 0.09, ky(y) - 0.14, ky(y) + 0.14, lo, hi + 0.09, GREEN), bx(a, b, ky(y) - 0.14, ky(y) + 0.14, hi, hi + 0.09, GREEN)]
        o.append(bx(x0 - 0.1, x1 + 0.1, ky(y) - 0.13, ky(y) + 0.13, HIGH, HIGH + 0.35, GREEN) if nm == "Rear" else bx(x0 - 0.1, -23.1, ky(y) - 0.13, ky(y) + 0.13, HIGH, HIGH + 0.35, GREEN))
        s.a.part(nm, o, c, "wood")
        names.append(nm)
    lo, hi = sorted((ky(y0), ky(y1)))
    for nm, x in (("SideA", x0), ("SideB", x1)):
        o, c = wall("y", x, 0.2, lo + 0.1, hi - 0.1, HIGH, zt, SIDING)
        o.append(prism([(lo - 0.1, zt), ((lo + hi) / 2, zt + 2.3), (hi + 0.1, zt)], "x", x - 0.1, x + 0.1, SIDING))
        s.a.part(nm, o, c, "wood")
        names.append(nm)
    r = [gable(x0 - 0.5, x1 + 0.5, y0, y1, zt, 2.4, SHINGLE, 0.14, 0.45, s.k)]
    r += [s.b(-28.3, -27.6, y1 - 1.6, y1 - 0.9, zt + 0.4, zt + 3.2, BRICK), s.b(-28.4, -27.5, y1 - 1.7, y1 - 0.8, zt + 3.2, zt + 3.4, LIME)]
    m = (y0 + y1) / 2
    s.a.part("Roof", r, [s.c(x0 - 0.5, x1 + 0.5, y0 - 0.4, m, zt + 0.6, zt + 1.6), s.c(x0 - 0.5, x1 + 0.5, m, y1 + 0.4, zt + 0.6, zt + 1.6)], "wood", on=names)
    # a canopy towards the trains, with a fringe
    z = HIGH + 3.2
    def post(x, y):
        o = [cyl(0.06, 3.1, s.p(x, y, HIGH + 1.55), GREEN, verts=8), cyl(0.12, 0.4, s.p(x, y, HIGH + 0.2), GREEN, verts=8)]
        for e in (-1, 1):
            o.append(beam(s.p(x, y, z - 0.75), s.p(x + e * 0.7, y, z - 0.06), 0.06, CREAM))
        return o
    r = [raw([s.p(-38.0, EDGE + 0.5, z), s.p(-6.0, EDGE + 0.5, z), s.p(-6.0, y0 + 0.05, z + 0.55), s.p(-38.0, y0 + 0.05, z + 0.55), s.p(-38.0, EDGE + 0.5, z - 0.1), s.p(-6.0, EDGE + 0.5, z - 0.1), s.p(-6.0, y0 + 0.05, z + 0.45), s.p(-38.0, y0 + 0.05, z + 0.45)],
             [(0, 1, 2, 3), (4, 7, 6, 5), (0, 4, 5, 1), (1, 5, 6, 2), (2, 6, 7, 3), (3, 7, 4, 0)], ROOFM, "Canopy")]
    n = 64
    for i in range(n):
        x = -38.0 + 32.0 * i / n
        r.append(prism([(x + 0.03, z), (x + 0.47, z), (x + 0.47, z - 0.28), (x + 0.25, z - 0.42), (x + 0.03, z - 0.28)], "y", *sorted(((EDGE + 0.44) * s.k, (EDGE + 0.5) * s.k)), CREAM if i % 2 else GREEN))
    s.canopy(-38.0, -6.0, 0, 0, z, (EDGE + 1.5,), post, (r, [s.c(-38.0, -6.0, EDGE + 0.5, y0, z, z + 0.4)]), on_name="Canopy", step=5.2)
    # flower baskets
    for i, x in enumerate((-35.0, -29.6, -24.4, -19.2, -13.8, -8.6)):
        o = [cyl(0.012, 0.5, s.p(x, EDGE + 1.0, z - 0.3), DARK, verts=4), cone(0.1, 0.24, 0.2, s.p(x, EDGE + 1.0, z - 0.62), PLANKD, verts=8)]
        for k in range(8):
            w = k * 0.785
            o.append(ball(0.1, s.p(x + 0.18 * math.cos(w), EDGE + 1.0 + 0.18 * math.sin(w), z - 0.48 - 0.08 * (k % 2)), (PINK, F("#5E9A4E", 0.8), SUN, F("#5E9A4E", 0.8))[k % 4], seg=6, rings=4))
        s.a.part("Basket%d" % i, o, None, "wood", on="Canopy", ghost=True)
    s.board("THE COVE", -9.6, back - 0.3, GREEN, CREAM, 0.6, sub="next train: when Old Pivoter feels like it", high=1.6, post=GREEN)
    s.a.part("Clock", clock(s.p(-21.8, y0 - 0.1, HIGH + 2.95), 0.36, (0, -s.k), GREEN), None, "metal", on="Front", ghost=True)
    # inside: a counter, a timetable that has given up
    o = [s.b(-20.0, -19.4, y0 + 0.2, y1 - 1.6, HIGH, HIGH + 1.05, PLANKD), s.b(-20.1, -19.3, y0 + 0.2, y1 - 1.5, HIGH + 1.05, HIGH + 1.12, PLANK)]
    s.a.part("Counter", o, [s.c(-20.1, -19.3, y0 + 0.2, y1 - 1.5, HIGH, HIGH + 1.12)], "wood")
    s.spot("who:ped_grandpa|ped_steward:till", -18.7, (y0 + y1) / 2 - 0.4, face=(-1, 0))
    s.bench(-26.6, y1 - 0.5, PLANK, GREEN, w=3.0)
    s.spot("sit:ped_granny|ped_nun:sit:0.47", -27.2, y1 - 0.52)
    s.spot("sit:ped_fisher|ped_grandpa:slouch|sit:0.47", -26.0, y1 - 0.52)
    s.spot("p:suitcase", -25.0, y1 - 0.6, face=(0.3, -1))
    s.spot("p:plant", -29.4, y0 + 0.6, face=(1, -1))
    s.a.light(-22.0, (y0 + y1) / 2 * s.k, zt - 0.3, "#FFE2AE", 1.5, 8.0)
    s.bench(-34.0, back - 0.6, PLANK, GREEN)
    s.spot("sit:ped_fisher|ped_lady:sit|slouch:0.47", -34.0, back - 0.62)
    s.spot("who:ped_tourist|ped_parent:film|phone", -11.4, EDGE + 1.9)
    s.spot("who:ped_fisher|ped_grandpa:cane|stand", -32.0, EDGE + 1.9, face=(0.5, -1))
    s.spot("p:milk_churn", -6.8, back - 1.0)
    s.spot("p:milk_churn", -7.5, back - 0.7)
    s.spot("fix:luggage_cart", -12.4, back - 0.9, face=(1, 0.0))
    # the water tower Old Pivoter drinks from, over the track's far side
    x, y = -44.5, EDGE + 2.0
    o = [cyl(1.45, 1.9, s.p(x, y, 6.0), PLANKD, verts=18), cone(1.65, 0.1, 0.9, s.p(x, y, 7.4), SHINGLE, verts=18)] + [cyl(1.48, 0.07, s.p(x, y, zz), DARK, verts=18) for zz in (5.3, 6.0, 6.7)]
    o += [beam(s.p(x, y - 1.3, 5.3), s.p(x, 0.3, 4.6), 0.2, DARK), cyl(0.12, 0.7, s.p(x, 0.3, 4.35), F("#2A2622", 0.9), verts=8), s.b(x - 1.7, x + 1.7, y - 1.7, y + 1.7, 4.75, 5.05, PLANKD)]
    legs = []
    for i, (e, g) in enumerate(((-1, -1), (1, -1), (1, 1), (-1, 1))):
        nm = "TankLeg%d" % i
        s.a.part(nm, [beam(s.p(x + e * 1.75, y + g * 1.75 if g > 0 else y - 1.4, 0.0), s.p(x + e * 1.2, y + g * 1.2, 4.8), 0.24, PLANKD)], [s.c(x + e * 1.45 - 0.14, x + e * 1.45 + 0.14, y + g * 1.35 - 0.14, y + g * 1.35 + 0.14, 0, 4.8)], "wood", spec=["fall", 4.5, 90])
        legs.append(nm)
    s.a.part("Tank", o, [s.c(x - 1.45, x + 1.45, y - 1.45, y + 1.45, 4.75, 7.2)], "wood", on=legs)
    s.lamp(-40.0, back - 0.4, m=GREEN, look="lantern")
    s.lamp(-4.4, back - 0.4, m=GREEN, look="lantern")
    # the way to the street
    s.a.part("Way", [s.b(4.6, 50.6, 2.4, 5.4, -0.05, 0.05, PAVE)], [s.c(4.6, 50.6, 2.4, 5.4, -0.3, 0.05)], "stone", fixed=True)
    for x in (12.0, 24.0, 36.0, 47.0):
        s.lamp(x, 6.0, z=0.0, m=GREEN, look="lantern", high=3.2)
    s.spot("t:oak_b", -36.0, 14.0, 0.0)
    s.spot("t:birch_b", 9.0, 9.0, 0.0)
    s.spot("t:birch_b", 30.0, 9.5, 0.0)
    for x, y, k in ((-31.0, 10.6, "bloom_a"), (-27.0, 10.6, "berry_a"), (-23.0, 10.8, "bloom_a"), (-19.0, 10.6, "berry_a"), (-15.0, 10.8, "bloom_a"), (-11.0, 8.8, "bush_a"), (-6.0, 8.6, "bloom_a"),
                    (10.0, 1.0, "bloom_a"), (18.0, 7.2, "bush_a"), (28.0, 0.8, "berry_a"), (34.0, 7.0, "bloom_a"), (43.0, 0.9, "bush_b"), (7.0, 0.4, "bush_b")):
        s.spot("t:" + k, x, y, 0.0)
    for x, y in ((16.0, 13.0), (40.0, 12.0), (-16.0, 17.0), (22.0, -4.0)):
        s.spot("t:apple_a", x, y, 0.0)
    for i in range(3):
        s.spot("p:bicycle", 5.6 + i * 0.8, 8.4, 0.0, face=(0, 1))
    s.spot("p:bench", 26.0, 6.4, 0.0, face=(0, -1))
    s.spot("p:wheelbarrow", -9.0, 10.2, 0.0, face=(0.6, 1))
    s.save()


# ------------------------------------------------------------------ Pivot Central

TRACKS = {"palm": 91.0, "snow": 100.3, "crate": 105.3, "volcano": 114.6, "cove": 118.8}


def rs_central():
    s = Sta("rs_central", 1)
    a = s.a
    X = lambda x: x - 318.0
    Y = lambda z: 107.0 - z
    B = lambda x0, x1, z0, z1, y0, y1, m, bev=0.0: bx(X(x0), X(x1), Y(z1), Y(z0), y0, y1, m, bev)
    C = lambda x0, x1, z0, z1, y0, y1: ((X(x0) + X(x1)) / 2, (Y(z0) + Y(z1)) / 2, (y0 + y1) / 2, x1 - x0, z1 - z0, y1 - y0)
    # ---- the platforms: [z from, z to, x to, edges, name]
    o, c, walk = [], [], []
    for z0, z1, x1, edges in ((92.65, 98.65, 341.6, (1, 1)), (106.95, 112.95, 341.6, (1, 1)), (120.45, 125.2, 341.6, (1, 0))):
        o += [B(306.0, x1, z0, z1, HIGH - 0.12, HIGH, PAVE), B(306.0, x1, z0 + 0.1, z1 - 0.1, -0.4, HIGH - 0.12, CONCP)]
        c.append(C(306.0, x1, z0, z1, -0.4, HIGH))
        if edges[0]:
            o.append(B(306.0, x1, z0 + 0.25, z0 + 0.6, HIGH, HIGH + 0.008, YEL))
        if edges[1]:
            o.append(B(306.0, x1, z1 - 0.6, z1 - 0.25, HIGH, HIGH + 0.008, YEL))
        # a ramp up from the hall
        q = [(X(299.6), Y(z1), 0.0), (X(306.0), Y(z1), HIGH), (X(306.0), Y(z0), HIGH), (X(299.6), Y(z0), 0.0)]
        o.append(raw(q + [(v[0], v[1], -0.4) for v in q], [(0, 1, 2, 3), (4, 7, 6, 5), (0, 4, 5, 1), (1, 5, 6, 2), (2, 6, 7, 3), (3, 7, 4, 0)], PAVE, "Ramp"))
        walk.append(quad(*q, PAVE))
    # over the water behind the quay, for trains as long as the bullet
    o += [B(341.6, 360.0, 109.9, 112.95, HIGH - 0.25, HIGH, PAVE), B(341.6, 360.0, 112.35, 112.7, HIGH, HIGH + 0.008, YEL)]
    c.append(C(341.6, 360.0, 109.9, 112.95, HIGH - 0.25, HIGH))
    for x in (345.0, 352.0, 359.0):
        o += [cyl(0.22, 10.2, (X(x), Y(z), HIGH - 5.3), CONCP, verts=8) for z in (110.5, 112.4)]
    o += bars([(X(342.0), Y(110.0), HIGH), (X(359.9), Y(110.0), HIGH), (X(359.9), Y(112.9), HIGH)], 0.03, 1.0, IRONL, step=2.0)
    c += [C(342.0, 360.0, 109.9, 110.05, HIGH, HIGH + 1.0), C(359.8, 360.0, 110.0, 112.9, HIGH, HIGH + 1.0)]
    # (and nobody walks off the ends of the others)
    for z0, z1 in ((92.8, 98.5), (106.95, 109.9), (120.6, 125.1)):
        o += bars([(X(341.5), Y(z0), HIGH), (X(341.5), Y(z1), HIGH)], 0.03, 1.0, IRONL, step=1.4)
        c.append(C(341.4, 341.6, z0, z1, HIGH, HIGH + 1.0))
    o += bars([(X(306.4), Y(125.1), HIGH), (X(341.5), Y(125.1), HIGH)], 0.03, 1.0, IRONL, step=2.4)
    c.append(C(306.4, 341.6, 125.05, 125.2, HIGH, HIGH + 1.0))
    # the hall's floor
    o.append(B(291.4, 299.8, 87.0, 127.0, -0.06, 0.03, FLOORT))
    a.part("Platform", o, c + [C(291.4, 299.8, 87.0, 127.0, -0.4, 0.03)], "stone", fixed=True, walk=walk)
    for k, z in TRACKS.items():
        s.buffers(X(303.5), Y(z), "Buffers_" + k, way=-1.0)
    # ---- the front: brick and stone, three ways in, a fan of glass over them, a tower with a clock
    zf, zr, top = 291.6, 292.2, 8.0
    ways = [(100.4, 105.2), (106.4, 111.2), (112.4, 117.2)]
    gate = 5.4
    # wings left and right of the gable
    def wing(nm, z0, z1, name):
        holes = [(Y(z) - 1.1, Y(z) + 1.1, 1.0, 4.6) for z in ((z0 + z1) / 2 - 2.9, (z0 + z1) / 2 + 2.9)]
        w, cc = wall("y", X((zf + zr) / 2), zr - zf, Y(z1), Y(z0), 0.0, top, BRICK, holes, inner=T("plaster", 3.0, "#F1E9DA", grime=0.2))
        for u0, u1, lo, hi in holes:
            w += frame("y", X(zf + 0.24), u0, u1, lo, hi, IRON, w=0.09, bars_u=2, bars_z=3)
            w += [bx(X(zf) - 0.1, X(zf) + 0.1, u0 - 0.2, u1 + 0.2, lo - 0.22, lo, LIME), bx(X(zf) - 0.08, X(zf) + 0.1, u0 - 0.2, u1 + 0.2, hi, hi + 0.34, LIME)]
        w += [bx(X(zf) - 0.12, X(zf) + 0.02, Y(z1), Y(z0), 0.0, 0.7, LIME), bx(X(zf) - 0.2, X(zr) + 0.1, Y(z1), Y(z0), top - 0.02, top + 0.45, LIME), bx(X(zf) - 0.1, X(zf) + 0.02, Y(z1), Y(z0), 5.6, 5.85, LIME)]
        w.append(letters(name, (X(zf) - 0.03, Y((z0 + z1) / 2), 6.8), 0.66, CREAM, face=(-1, 0), extrude=0.03))
        a.part(nm, w, cc, "stone", spec=["burst", 6.0, 5200, [1, 3, 4]])
    wing("WingN", 87.0, 98.6, "TICKETS")
    wing("WingS", 119.0, 127.0, "WAITING")
    # the middle: piers between the ways in, a gable over them
    y0, y1 = Y(119.0), Y(98.6)
    mid = (y0 + y1) / 2
    piers = []
    edges = [y0] + sorted(v for w in ways for v in (Y(w[0]), Y(w[1]))) + [y1]
    for i in range(0, 8, 2):
        u0, u1 = edges[i], edges[i + 1]
        o = [bx(X(zf) - 0.25, X(zr) + 0.1, u0, u1, 0.0, gate, LIME), bx(X(zf) - 0.35, X(zr) + 0.2, u0 - 0.08, u1 + 0.08, 0.0, 0.6, LIME), bx(X(zf) - 0.35, X(zr) + 0.2, u0 - 0.08, u1 + 0.08, gate - 0.4, gate, LIME)]
        a.part("Pier%d" % (i // 2), o, [(X((zf + zr) / 2) - 0.07, (u0 + u1) / 2, gate / 2, 0.95, u1 - u0, gate)], "stone", spec=["burst", 7.5, 2600, [1, 4, 2]])
        piers.append("Pier%d" % (i // 2))
    R, base, peak = 6.4, 7.7, 16.2
    half = (y1 - y0) / 2
    n = 20
    arc = [(mid + R * math.cos(math.pi * i / n), base + R * math.sin(math.pi * i / n)) for i in range(n + 1)]
    out = [(y1, base), (y1, 11.0), (mid + half * 0.52, 13.4), (mid + half * 0.3, 15.4), (mid, peak), (mid - half * 0.3, 15.4), (mid - half * 0.52, 13.4), (y0, 11.0), (y0, base)]
    f = []
    # the brick round the fan: a strip from each bit of the arc straight out to the outline
    def ray(u, v):
        d = Vector((u - mid, v - base))
        for (p0, p1) in zip(out, out[1:]):
            e = Vector((p1[0] - p0[0], p1[1] - p0[1]))
            q = Vector((p0[0] - mid, p0[1] - base))
            det = d.x * -e.y + e.x * d.y
            if abs(det) < 1e-9:
                continue
            t = (q.x * -e.y + e.x * q.y) / det
            w = (d.x * q.y - d.y * q.x) / det
            if t > 0 and -1e-6 <= w <= 1 + 1e-6:
                return (mid + d.x * t, base + d.y * t)
        return (u, v)
    angs = sorted({i / n * math.pi for i in range(n + 1)} | {math.atan2(p[1] - base, p[0] - mid) for p in out})
    ins = [(mid + R * math.cos(w), base + R * math.sin(w)) for w in angs]
    ous = [ray(*p) for p in ins]
    xo, xi = X(zf), X(zr)
    vs = [(xo, *p) for p in ins] + [(xo, *p) for p in ous] + [(xi, *p) for p in ins] + [(xi, *p) for p in ous]
    m = len(ins)
    fs = []
    for i in range(m - 1):
        fs += [(i, i + 1, m + i + 1, m + i), (2 * m + i, 3 * m + i, 3 * m + i + 1, 2 * m + i + 1), (i, 2 * m + i, 2 * m + i + 1, i + 1), (m + i, m + i + 1, 3 * m + i + 1, 3 * m + i)]
    fs += [(0, m, 3 * m, 2 * m), (m - 1, 3 * m - 1, 4 * m - 1, 2 * m - 1)]
    g = [raw(vs, fs, BRICK, "Gable")]
    g += [bx(xo - 0.25, xi + 0.1, y0, y1, gate, base, LIME)]
    # stone along the top, round the fan
    path = [(xo + 0.3, u, v + 0.12) for u, v in out[1:-1]]
    g.append(sweep(path, 0.95, 0.34, LIME, bev=0.0))
    g.append(sweep([(xo - 0.05, mid + (R + 0.22) * math.cos(math.pi * i / n), base + (R + 0.22) * math.sin(math.pi * i / n)) for i in range(n + 1)], 0.3, 0.44, LIME, bev=0.0))
    g += clock((xo - 0.08, mid, 14.75), 0.72, (-1, 0), GOLD)
    for i in range(1, 8):
        w = math.pi * i / 8
        g.append(beam((xo + 0.3, mid + 1.6 * math.cos(w), base + 1.6 * math.sin(w)), (xo + 0.3, mid + R * math.cos(w), base + R * math.sin(w)), 0.11, IRON))
    for r_ in (1.6, 4.1, R - 0.06):
        g.append(sweep([(xo + 0.3, mid + r_ * math.cos(math.pi * i / n), base + r_ * math.sin(math.pi * i / n)) for i in range(n + 1)], 0.14, 0.12, IRON, bev=0.0))
    g.append(raw([(xo + 0.3, mid, base)] + [(xo + 0.3, *p) for p in arc], [(0, i + 1, i + 2) for i in range(n)], W("clear"), "Fan", out=False))
    boxes = [((xo + xi) / 2, mid, (gate + base) / 2, 0.75, y1 - y0, base - gate), ((xo + xi) / 2, (y0 + mid - R) / 2, 9.4, 0.6, mid - R - y0, 3.4), ((xo + xi) / 2, (y1 + mid + R) / 2, 9.4, 0.6, y1 - mid - R, 3.4),
             ((xo + xi) / 2, mid, 15.0, 0.6, 5.5, 1.8), ((xo + xi) / 2, mid - 5.6, 12.6, 0.6, 3.2, 1.8), ((xo + xi) / 2, mid + 5.6, 12.6, 0.6, 3.2, 1.8)]
    a.part("Gable", g, boxes, "stone", on=piers)
    a.part("Sign", [letters("PIVOT CENTRAL", (xo - 0.27, mid, (gate + base) / 2), 1.25, L("#FFE9BE", 1.4, "#FFF6E0"), face=(-1, 0), extrude=0.06)], None, "metal", on="Gable", ghost=True)
    a.part("SignIn", [letters("MIND THE COUCH", (xi + 0.13, mid, (gate + base) / 2), 0.8, F("#4A3A2E", 0.5), face=(1, 0), extrude=0.03)], None, "metal", on="Gable", ghost=True)
    # the tower
    t0, t1, u0, u1, zt = X(291.5), X(296.7), Y(86.9), Y(81.7), 19.0
    o = [bx(t0, t1, u0, u1, 0.0, zt, BRICK), bx(t0 - 0.12, t1 + 0.12, u0 - 0.12, u1 + 0.12, 0.0, 0.9, LIME), bx(t0 - 0.12, t1 + 0.12, u0 - 0.12, u1 + 0.12, 13.6, 14.0, LIME), bx(t0 - 0.3, t1 + 0.3, u0 - 0.3, u1 + 0.3, zt, zt + 0.55, LIME)]
    for x_, y_ in ((t0, u0), (t1, u0), (t0, u1), (t1, u1)):
        o.append(box((0.7, 0.7, 13.0), (x_, y_, 7.0), LIME, bevel=0.0))
    cx, cy = (t0 + t1) / 2, (u0 + u1) / 2
    for z_ in (3.0, 6.6, 10.2):
        for d in ((-1, 0), (0, 1), (1, 0)):
            p = (cx + d[0] * 2.62, cy + d[1] * 2.62)
            o.append(box((0.1 if d[0] else 0.9, 0.9 if d[0] else 0.1, 2.2), (p[0], p[1], z_ + 0.6), W("dark"), bevel=0.0))
    a.part("Tower", o, [(cx, cy, zt / 2, t1 - t0, u1 - u0, zt)], "stone")
    o = []
    for d in ((-1, 0), (0, 1), (1, 0), (0, -1)):
        o += clock((cx + d[0] * 2.6, cy + d[1] * 2.6, 16.5), 1.75, d, GOLD)
    o += [raw([(t0 - 0.3, u0 - 0.3, zt + 0.55), (t1 + 0.3, u0 - 0.3, zt + 0.55), (t1 + 0.3, u1 + 0.3, zt + 0.55), (t0 - 0.3, u1 + 0.3, zt + 0.55), (cx, cy, zt + 6.4)], [(0, 1, 4), (1, 2, 4), (2, 3, 4), (3, 0, 4), (3, 2, 1, 0)], COPPER, "Spire"),
          cyl(0.05, 1.6, (cx, cy, zt + 7.0), GOLD, verts=6), ball(0.24, (cx, cy, zt + 6.5), GOLD, seg=10, rings=8)]
    # (a couch for a weathercock)
    o += [box((1.3, 0.12, 0.3), (cx, cy, zt + 7.75), GOLD, bevel=0.0), box((0.24, 0.12, 0.5), (cx - 0.62, cy, zt + 7.95), GOLD, bevel=0.0), box((0.24, 0.12, 0.5), (cx + 0.62, cy, zt + 7.95), GOLD, bevel=0.0), box((1.2, 0.05, 0.62), (cx, cy + 0.05, zt + 8.05), GOLD, bevel=0.0)]
    a.part("Spire", o, [(cx, cy, zt + 1.6, 4.4, 4.4, 2.1), (cx, cy, zt + 4.0, 2.0, 2.0, 2.6)], "stone", on="Tower")
    # ---- the hall's roof over the wings, its walls at the ends
    for nm, z in (("EndN", 87.15), ("EndS", 126.85)):
        w, cc = wall("x", Y(z), 0.3, X(zr), X(299.6), 0.0, top, BRICK, inner=None)
        a.part(nm, w, cc, "stone")
    a.part("Lid", [B(zr, 300.0, 87.0, 98.6, top - 0.15, top + 0.12, ROOFM), B(zr, 300.0, 119.0, 127.0, top - 0.15, top + 0.12, ROOFM)], [C(zr, 300.0, 87.0, 98.6, top - 0.15, top + 0.12), C(zr, 300.0, 119.0, 127.0, top - 0.15, top + 0.12)], "metal", on=["EndN", "EndS", "WingN", "WingS"])
    # ---- the shed: iron ribs from side to side, metal and glass between them
    z0, z1, foot_, rise = 88.2, 125.7, 5.4, 9.6
    span = z1 - z0
    n = 16
    prof = [(Y(z0) - span * i / n, foot_ + rise * math.sin(math.pi * i / n) ** 0.85) for i in range(n + 1)]
    ribs = [300.4 + 6.9 * i for i in range(7)]
    for i, x in enumerate(ribs):
        px = X(x)
        o = []
        for y in (Y(z0), Y(z1)):
            o += [bx(px - 0.17, px + 0.17, y - 0.17, y + 0.17, 0.0, foot_, IRON), bx(px - 0.3, px + 0.3, y - 0.3, y + 0.3, 0.0, 0.5, IRON), bx(px - 0.26, px + 0.26, y - 0.26, y + 0.26, foot_ - 0.25, foot_, IRON)]
        o.append(sweep([(px, u, v) for u, v in prof], 0.2, 0.3, IRON, bev=0.0))
        inn = [(u * 1.0 + (Y((z0 + z1) / 2) - u) * 0.06, v - 0.75) for u, v in prof]
        o.append(sweep([(px, u, v) for u, v in inn[1:-1]], 0.14, 0.14, IRON, bev=0.0))
        for j in range(1, n):
            q = prof[j] if j % 2 else inn[j]
            w = inn[min(j + 1, n - 1)] if j % 2 else prof[min(j + 1, n)]
            o += [beam((px, *q), (px, *w), 0.07, IRONL), beam((px, *prof[j]), (px, *inn[j]), 0.06, IRONL)]
        cc = [(px, Y(z0), foot_ / 2, 0.36, 0.36, foot_), (px, Y(z1), foot_ / 2, 0.36, 0.36, foot_)]
        for j in range(0, n, 2):
            p, q = prof[j], prof[j + 2]
            ang = math.atan2(q[1] - p[1], q[0] - p[0])
            cc.append((px, (p[0] + q[0]) / 2, (p[1] + q[1]) / 2 - 0.3, 0.2, math.hypot(q[0] - p[0], q[1] - p[1]), 0.9, (ang, 0, 0)))
        a.part("Rib%d" % i, o, cc, "metal", spec=["burst", 7.0, 1500, [1, 3, 6]])
    for i in range(6):
        xa, xb = X(ribs[i]) - (1.2 if i == 0 else 0.0), X(ribs[i + 1]) + (1.2 if i == 5 else 0.0)
        o, cc = [], []
        for j in range(n):
            p, q = prof[j], prof[j + 1]
            glass_ = j in (3, 4, 7, 8, 11, 12)
            v4 = [(xa, p[0], p[1] + 0.2), (xb, p[0], p[1] + 0.2), (xb, q[0], q[1] + 0.2), (xa, q[0], q[1] + 0.2)]
            if glass_:
                o.append(quad(*v4, W("clear")))
            else:
                w = [(x_, y_, z_ - 0.09) for x_, y_, z_ in v4]
                o.append(raw(v4 + w, [(0, 1, 2, 3), (4, 7, 6, 5), (0, 4, 5, 1), (1, 5, 6, 2), (2, 6, 7, 3), (3, 7, 4, 0)], ROOFM, "Sheet"))
            o.append(bx(xa, xb, p[0] - 0.06, p[0] + 0.06, p[1] + 0.08, p[1] + 0.24, IRONL))
            if glass_:
                for t in (0.25, 0.5, 0.75):
                    x_ = xa + (xb - xa) * t
                    o.append(beam((x_, p[0], p[1] + 0.2), (x_, q[0], q[1] + 0.2), 0.05, IRONL))
        for j in range(0, n, 4):
            p, q = prof[j], prof[j + 4]
            ang = math.atan2(q[1] - p[1], q[0] - p[0])
            cc.append(((xa + xb) / 2, (p[0] + q[0]) / 2, (p[1] + q[1]) / 2 + 0.5, xb - xa, math.hypot(q[0] - p[0], q[1] - p[1]), 0.4, (ang, 0, 0)))
        a.part("Bay%d" % i, o, cc, "metal", on=["Rib%d" % i, "Rib%d" % (i + 1)])
    # ---- on the platforms: what goes where, clocks, benches, lamps
    for nm, txt, z, x, col in (("1", "1  PALM POINT", 94.0, 308.6, TEAL), ("2", "2  NUMB TOE", 97.3, 308.6, F("#4C8BD0", 0.45)), ("3", "3  CRATE ISLAND", 108.3, 308.6, NAVY), ("4", "4  LAVALAND", 111.6, 308.6, REDL), ("5", "5  THE COVE", 121.8, 308.6, GREEN)):
        w = 3.5
        o = [B(x - w / 2, x + w / 2, z - 0.05, z + 0.05, HIGH + 2.5, HIGH + 3.1, col)]
        o += [cyl(0.04, 3.1, (X(x + e * (w / 2 + 0.05)), Y(z), HIGH + 1.55), IRON, verts=6) for e in (-1, 1)]
        for e in (-1, 1):
            o.append(words(txt, (X(x), Y(z) + e * 0.056, HIGH + 2.8), 0.34, F("#FFFFFF", 0.6), (0, e)))
        a.part("Plate" + nm, o, [C(x - w / 2, x + w / 2, z - 0.06, z + 0.06, HIGH + 2.5, HIGH + 3.1), C(x - w / 2 - 0.1, x - w / 2, z - 0.05, z + 0.05, HIGH, HIGH + 2.5), C(x + w / 2, x + w / 2 + 0.1, z - 0.05, z + 0.05, HIGH, HIGH + 2.5)], "metal")
    paint = []
    for z in (95.65, 122.9):
        # (the freight for the islands waits between them)
        for x in (331.0, 335.4):
            s.bench(X(x), Y(z), PLANK, IRON)
        for x in (310.6, 328.0, 338.6):
            s.lamp(X(x), Y(z), m=IRON)
        paint.append(B(312.6, 325.4, z - 2.1, z + 2.1 if z < 100 else z + 1.7, HIGH, HIGH + 0.008, T("paving", 2.4, "#D9BE72")))
    a.part("Freight", paint, fixed=True)
    for x in (328.0, 336.0):
        s.lamp(X(x), Y(109.95), m=IRON)
    s.spot("sit:ped_business|ped_office:sit|slouch:0.47", X(330.7), Y(95.65) - 0.02)
    s.spot("sit:ped_granny|ped_lady:sit:0.47", X(331.2), Y(122.9) - 0.02)
    s.spot("who:ped_tourist|ped_beach:map|phone2", X(329.4), Y(94.1), face=(0.2, 1))
    s.spot("who:ped_skier|ped_woolly:stand|akimbo", X(334.0), Y(97.5), face=(0, -1))
    s.spot("who:ped_parent|ped_tourist:stand|point", X(333.0), Y(111.6), face=(0, -1))
    s.spot("who:ped_kid|ped_girl:balloon|cheer", X(334.0), Y(111.5), face=(0, -1))
    s.spot("who:ped_fisher|ped_grandpa:cane|stand", X(333.4), Y(121.6), face=(0, 1))
    s.spot("p:suitcase", X(330.4), Y(94.5), face=(1, 0.2))
    s.spot("p:suitcase", X(335.1), Y(97.0), face=(1, 0.5))
    s.spot("p:suitcase", X(332.3), Y(111.2), face=(1, -0.3))
    s.spot("fix:luggage_cart", X(327.0), Y(121.6), face=(1, 0))
    # ---- in the hall: tickets, a board that knows better, coffee, somewhere to wait
    o = [B(297.0, 297.6, 88.2, 97.6, 0.03, 1.1, T("wood", 1.4, "#7A4E34", grime=0.3)), B(296.8, 297.8, 88.0, 97.8, 1.1, 1.18, LIME)]
    for i in range(4):
        z = 89.4 + i * 2.4
        o += [B(297.25, 297.33, z - 0.95, z - 0.88, 1.18, 2.5, GOLD), B(297.25, 297.33, z + 0.88, z + 0.95, 1.18, 2.5, GOLD), B(297.25, 297.33, z - 0.95, z + 0.95, 2.43, 2.5, GOLD)]
        o.append(quad((X(297.29), Y(z + 0.88), 1.5), (X(297.29), Y(z - 0.88), 1.5), (X(297.29), Y(z - 0.88), 2.43), (X(297.29), Y(z + 0.88), 2.43), W("clear")))
        o.append(words(("NEXT", "CLOSED", "NOT ME", "LUNCH")[i], (X(297.0), Y(z), 2.7), 0.24, WHITE, (-1, 0)))
    o.append(B(297.1, 297.5, 88.2, 97.6, 2.5, 2.95, NAVY))
    a.part("Tickets", o, [C(296.8, 297.8, 88.0, 97.8, 0.03, 1.18), C(297.15, 297.45, 88.2, 97.6, 2.4, 2.95)], "wood")
    s.spot("who:ped_clerk|ped_steward:till", X(298.6), Y(91.8), 0.03, face=(-1, 0))
    s.spot("who:ped_clerk|ped_office:phone|coffee", X(298.7), Y(96.6), 0.03, face=(-1, 0))
    for i, (k, z) in enumerate((("ped_business|ped_tourist:clasp|phone2", 91.8), ("ped_granny|ped_student:bag|stand", 91.6), ("ped_lady|ped_punk:cross|akimbo", 92.0))):
        s.spot("who:" + k, X(296.0 - i * 1.0), Y(z), 0.03, face=(1, 0))
    # the board stands in the middle of the hall, over everybody's heads
    zb = 108.8
    o = [B(298.3, 298.6, zb - 3.1, zb + 3.1, 3.0, 6.0, F("#14181F", 0.4)), B(298.24, 298.66, zb - 3.25, zb + 3.25, 6.0, 6.25, GOLD), B(298.24, 298.66, zb - 3.25, zb + 3.25, 2.85, 3.0, GOLD)]
    o += [B(298.35, 298.55, zb + e * 2.9 - 0.1, zb + e * 2.9 + 0.1, 0.03, 3.0, IRON) for e in (-1, 1)]
    o.append(words("DEPARTURES", (X(298.29), Y(zb), 5.62), 0.44, SUN, (-1, 0)))
    for i, (k, t, w) in enumerate((("1", "PALM POINT", "eventually"), ("2", "NUMB TOE HALT", "frozen"), ("3", "CRATE ISLAND", "drive it yourself"), ("4", "LAVALAND", "hot"), ("5", "THE COVE", "steam permitting"))):
        z = 5.05 - i * 0.42
        for txt, y, al in ((k, 2.85, "LEFT"), (t, 2.45, "LEFT"), (w, -2.85, "RIGHT")):
            o.append(letters(txt, (X(298.29), Y(zb) + y, z), 0.27, F("#F2C14E", 0.6), face=(-1, 0), extrude=0.0, align=al, res=1))
    a.part("Board", o, [C(298.3, 298.6, zb - 3.1, zb + 3.1, 3.0, 6.0), C(298.35, 298.55, zb - 3.0, zb - 2.8, 0.03, 3.0), C(298.35, 298.55, zb + 2.8, zb + 3.0, 0.03, 3.0)], "metal", spec=["burst", 4.0, 400, [1, 2, 3]])
    s.spot("who:ped_tourist|ped_parent:point|reach", X(295.6), Y(107.6), 0.03, face=(1, 0))
    s.spot("who:ped_business|ped_courier:phone|clipboard", X(294.8), Y(113.8), 0.03, face=(1, 0.4))
    # a coffee stall, benches where one waits
    s.spot("fix:coffee_machine", X(298.6), Y(121.0), 1.1, face=(-1, 0))
    o = [B(296.9, 297.5, 119.6, 122.8, 0.03, 1.05, REDL), B(296.8, 297.6, 119.5, 122.9, 1.05, 1.12, CREAM), B(298.2, 299.0, 119.6, 122.8, 0.03, 1.1, PLANKD), words("COFFEE  (WARM-ISH)", (X(296.88), Y(121.2), 0.62), 0.26, CREAM, (-1, 0))]
    a.part("Coffee", o, [C(296.8, 297.6, 119.5, 122.9, 0.03, 1.12), C(298.2, 299.0, 119.6, 122.8, 0.03, 1.1)], "wood")
    s.spot("who:ped_barista:till", X(297.9), Y(121.6), 0.03, face=(-1, 0))
    for z in (121.4, 124.2):
        s.bench(X(293.6), Y(z + 0.9), PLANK, IRON, z=0.03, w=2.2)
    s.spot("sit:ped_grandpa|ped_nun:sit|slouch:0.47", X(293.4), Y(122.3) - 0.02, 0.03)
    s.spot("p:suitcase", X(294.9), Y(122.6), 0.03, face=(1, 0))
    s.spot("p:plant", X(292.8), Y(126.2), 0.03)
    s.spot("p:plant", X(292.8), Y(99.2), 0.03)
    s.spot("p:trash_can", X(298.9), Y(104.4), 0.03)
    for z in (92.8, 103.0, 114.0, 123.0):
        a.light(X(295.6), Y(z), 6.0, "#FFE8C4", 1.4, 9.0, night=True)
    for x in (307.0, 321.0, 335.0):
        for z in (96.0, 110.0, 122.0):
            a.light(X(x), Y(z), HIGH + 5.2, "#FFE8C4", 1.6, 13.0, night=True)
    s.save()


ALL = {"rs_central": rs_central, "rs_palm": rs_palm, "rs_snow": rs_snow, "rs_volcano": rs_volcano, "rs_cove": rs_cove}

if __name__ == "__main__":
    main(ALL)
