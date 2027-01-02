"""THE ALLOTMENTS on the lawn south of the yacht club: beds with what grows in them, greenhouses, sheds, a pumpkin somebody
is very proud of, and the front line of a war between gnomes (see arch_kit.py). Where all of it stands:
godot/scripts/allotments.gd.

    cd pivot-game/tools; ONLY=al_green blender -b --python make_allotments.py
"""
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from arch_kit import *  # noqa: E402,F401,F403
from make_country import (CHROME, CONC, DARK, INK, STEEL, WHITE, YEL)  # noqa: E402,F401
from make_hills import BLACK, WARM  # noqa: E402,F401
from make_market import CARD, CREAM, GOLD, OLDWOOD, WOOD, ball, cone, hue, moved, round_box  # noqa: E402
from make_shore import BLUE, RED, SUN, TEAL  # noqa: E402,F401

EARTH = T("dirt", 1.4, "#6B4A35", grime=0.3)
SACK = T("fabric", 0.8, "#C9B48A", grime=0.4)
TERRA = F("#B9603A", 0.8)


def leaf(col):
    return F(col, 0.8, thin=True)


G1, G2, G3, G4 = leaf("#5E9B4A"), leaf("#7FB857"), leaf("#3E7C46"), leaf("#A6C96A")


def blade(p, d, ln, w, m, droop=0.5, n=2):
    """One leaf from p, going out along d and up, bending over."""
    d = Vector(d).normalized()
    side = Vector((-d.y, d.x, 0)).normalized() * w / 2
    v, f = [], []
    p = Vector(p)
    for i in range(n + 1):
        u = i / n
        c = p + d * (ln * u) + Vector((0, 0, -droop * ln * u * u))
        k = (0.55 + 0.9 * math.sin(math.pi * (0.15 + 0.7 * u))) * (1.0 if i < n else 0.25)
        v += [tuple(c - side * k), tuple(c + side * k)]
        if i:
            f.append((2 * i - 2, 2 * i - 1, 2 * i + 1, 2 * i))
    return raw(v, f, m, "Leaf", out=False)


def tuft(x, y, z, n, ln, w, m, rng, up=1.4, droop=0.6, bits=2):
    o = []
    t0 = rng.random() * 6.28
    for i in range(n):
        t = t0 + i * 6.283 / n + rng.uniform(-0.2, 0.2)
        o.append(blade((x, y, z), (math.cos(t), math.sin(t), up * rng.uniform(0.8, 1.2)), ln * rng.uniform(0.85, 1.15), w, m, droop, bits))
    return o


def cabbage(x, y, z, r, rng, m=None):
    a, b = m or (G3, G2)
    o = [ball(r * 0.55, (x, y, z + r * 0.45), F("#9CC777", 0.8), seg=8, rings=5)]
    t0 = rng.random() * 6.28
    for ring_, (n, up, k, c) in enumerate(((6, 0.45, 1.15, a), (5, 1.3, 0.95, b))):
        for i in range(n):
            t = t0 + ring_ * 0.5 + i * 6.283 / n
            o.append(blade((x + 0.2 * r * math.cos(t), y + 0.2 * r * math.sin(t), z + 0.02), (math.cos(t), math.sin(t), up), r * k, r * 0.95, c, 0.15 if ring_ else 0.35))
    return o


def frame_bed(a, L_, B_, h=0.24):
    x, y = L_ / 2, B_ / 2
    a.part("Edge", [bx(-x, x, -y, -y + 0.05, 0, h, WOOD), bx(-x, x, y - 0.05, y, 0, h, WOOD), bx(-x, -x + 0.05, -y + 0.05, y - 0.05, 0, h, WOOD), bx(x - 0.05, x, -y + 0.05, y - 0.05, 0, h, WOOD)] +
           [bx(s * x - 0.05, s * x + 0.05, t * y - 0.05, t * y + 0.05, 0, h + 0.07, OLDWOOD) for s in (-1, 1) for t in (-1, 1)] + [bx(-x + 0.05, x - 0.05, -y + 0.05, y - 0.05, 0, h - 0.04, EARTH)],
           col=[(0, 0, h / 2, L_, B_, h)], made="wood", spec=["burst", 4.0, 180, [4, 2, 1]])
    return h - 0.04


def tag(x, y, z, s):
    return [bx(x - 0.012, x + 0.012, y, y + 0.01, z, z + 0.3, WOOD), bx(x - 0.2, x + 0.2, y + 0.01, y + 0.022, z + 0.2, z + 0.36, CREAM), words(s, (x, y + 0.024, z + 0.28), min(0.1, 0.62 / len(s)), INK)]


def bed(name, grow, label, L_=4.2, B_=1.3, high=0.35):
    a = Arch(name)
    rng = random.Random(name)
    z = frame_bed(a, L_, B_)
    n = 4
    for k in range(n):           # (in four: a wheel through one end leaves the other)
        o = grow(-L_ / 2 + 0.1 + (L_ - 0.2) * k / n, -L_ / 2 + 0.1 + (L_ - 0.2) * (k + 1) / n, B_ / 2 - 0.12, z, rng)
        w = (L_ - 0.2) / n
        a.part("Row%d" % k, o, col=[(-L_ / 2 + 0.1 + w * (k + 0.5), 0, z + high / 2, w * 0.9, B_ * 0.8, high)], made="glass", on=["Edge"], spec=["burst", 0.8, 6, [2, 2, 1]])
    a.part("Tag", tag(L_ / 2 - 0.3, B_ / 2 + 0.02, 0.02, label), made="wood", on=["Edge"], ghost=True)
    a.save()


def rows(x0, x1, y, step, rws):
    n = max(1, round((x1 - x0) / step))
    for r in range(rws):
        for i in range(n):
            yield x0 + (x1 - x0) * (i + 0.5) / n, (0 if rws == 1 else -y + 2 * y * (r + 0.5) / rws)


def grow_cabbage(x0, x1, y, z, rng):
    return [q for x, v in rows(x0, x1, y, 0.5, 2) for q in cabbage(x, v, z, rng.uniform(0.21, 0.27), rng)]


def grow_red(x0, x1, y, z, rng):
    return [q for x, v in rows(x0, x1, y, 0.4, 3) for q in cabbage(x, v, z, 0.17, rng, (leaf("#7B3B63"), leaf("#A85C86")))]


def grow_carrot(x0, x1, y, z, rng):
    o = []
    for x, v in rows(x0, x1, y, 0.21, 4):
        o += tuft(x, v, z + 0.03, 4, 0.26, 0.05, G2, rng, 2.4, 0.5) + [cone(0.03, 0.022, 0.05, (x, v, z + 0.02), F("#E8772E", 0.6), verts=7)]
    return o


def grow_leek(x0, x1, y, z, rng):
    o = []
    for x, v in rows(x0, x1, y, 0.25, 3):
        o += [cyl(0.024, 0.16, (x, v, z + 0.08), F("#EEF0D8", 0.6), verts=7)] + tuft(x, v, z + 0.14, 4, 0.36, 0.06, G3, rng, 2.2, 0.7)
    return o


def grow_tomato(x0, x1, y, z, rng):
    o = []
    for x, v in rows(x0, x1, y, 0.5, 2):
        o.append(cyl(0.012, 1.25, (x, v, z + 0.62), WOOD, verts=5))
        for k in range(5):
            o += tuft(x, v, z + 0.18 + k * 0.21, 3, 0.26 - 0.02 * k, 0.12, G3 if k % 2 else G1, rng, 0.5, 0.6)
        for k in range(7):
            t = rng.random() * 6.28
            o.append(ball(rng.uniform(0.032, 0.045), (x + 0.11 * math.cos(t), v + 0.11 * math.sin(t), z + rng.uniform(0.2, 1.0)), F("#D8362B" if k % 4 else "#E9A13A", 0.3), seg=8, rings=5))
    return o


def grow_berry(x0, x1, y, z, rng):
    o = []
    for x, v in rows(x0, x1, y, 0.3, 3):
        o += tuft(x, v, z + 0.02, 6, 0.17, 0.11, G3, rng, 0.9, 0.7)
        for k in range(3):
            t = rng.random() * 6.28
            o.append(ball(0.026, (x + 0.13 * math.cos(t), v + 0.13 * math.sin(t), z + 0.05), F("#E03A46", 0.35), sz=1.25, seg=7, rings=5))
    return o


def al_bed_cabbage(): bed("al_bed_cabbage", grow_cabbage, "BRENDA")
def al_bed_red(): bed("al_bed_red", grow_red, "RED ONES")
def al_bed_carrot(): bed("al_bed_carrot", grow_carrot, "CARROTS?")
def al_bed_leek(): bed("al_bed_leek", grow_leek, "A LEEK. CALL SOMEONE")
def al_bed_tomato(): bed("al_bed_tomato", grow_tomato, "TOM. ATO.", high=1.1)
def al_bed_berry(): bed("al_bed_berry", grow_berry, "NOT YOURS")


def al_sunflowers():
    """They all look the same way, except one."""
    a = Arch("al_sunflowers")
    rng = random.Random(5)
    z = frame_bed(a, 4.4, 0.9)
    for i in range(7):
        x, y = -1.85 + i * 0.617, rng.uniform(-0.14, 0.14)
        h = rng.uniform(1.9, 2.75)
        o = [tube([(x, y, z), (x + 0.02, y - 0.02, z + h * 0.6), (x + 0.03, y + 0.06, z + h)], 0.026, leaf("#6C9A46"), n=5)]
        for k in range(5):
            t = k * 2.4 + i
            o.append(blade((x + 0.01, y, z + 0.3 + k * h * 0.15), (math.cos(t), math.sin(t), 0.45), 0.34, 0.24, G1 if k % 2 else G3, 0.7))
        r = rng.uniform(0.15, 0.2)
        turn = math.pi if i == 4 else rng.uniform(-0.2, 0.2)
        q = [cyl(r, 0.035, (0, 0, 0), F("#5A3A22", 0.9), verts=14), cyl(r * 0.6, 0.045, (0, 0, 0.002), F("#7A5230", 0.9), verts=12)]
        for k in range(14):
            t = k * 6.283 / 14
            q.append(blade((r * 0.85 * math.cos(t), r * 0.85 * math.sin(t), 0.0), (math.cos(t), math.sin(t), 0.12), r * 0.95, 0.085, leaf("#F5B81E" if k % 2 else "#FBCB3C"), 0.05))
        moved(q, Matrix.Translation((x + 0.03, y + 0.08, z + h)) @ Matrix.Rotation(turn, 4, "Z") @ Matrix.Rotation(rad(-72), 4, "X"))
        a.part("Flower%d" % i, o + q, col=[(x, y, z + h / 2, 0.16, 0.16, h)], made="glass", on=["Edge"], spec=["topple", 0.9, 3])
    a.save()


def al_pumpkin():
    """Third prize, in a year when there were two of them."""
    a = Arch("al_pumpkin")
    a.part("Pallet", [bx(-1.3, 1.3, y - 0.08, y + 0.08, 0.1, 0.13, WOOD) for y in (-0.9, -0.54, -0.18, 0.18, 0.54, 0.9)] + [bx(x - 0.06, x + 0.06, -1.0, 1.0, 0.0, 0.1, OLDWOOD) for x in (-1.1, 0, 1.1)], col=[(0, 0, 0.065, 2.6, 2.0, 0.13)], made="wood", spec=["burst", 3.0, 30, [3, 2, 1]])
    n, m = 60, 11
    v, f = [], []
    for j in range(m + 1):
        ph = math.pi * j / m
        for i in range(n):
            t = 6.2832 * i / n
            k = 1.0 - 0.11 * (0.5 + 0.5 * math.cos(t * 10)) ** 2.2
            r = (0.98 * math.sin(ph) ** 0.75 if 0 < j < m else 0.0) * k
            zz = 0.13 + 0.60 - 0.60 * math.cos(ph) * (1.0 - 0.18 * math.exp(-((r / 0.35) ** 2)))
            v.append((r * 1.12 * math.cos(t), r * 0.95 * math.sin(t), zz))
    for j in range(m):
        for i in range(n):
            f.append((j * n + i, j * n + (i + 1) % n, (j + 1) * n + (i + 1) % n, (j + 1) * n + i))
    body = raw(v, f, F("#E4812B", 0.55), "Pumpkin", smooth=True, angle=70.0)
    o = [body, tube([(0, 0, 1.16), (0.03, 0.02, 1.34), (0.14, 0.05, 1.46)], 0.06, F("#6F7F3E", 0.8), n=7)]
    a.part("Pumpkin", o, col=[(0, 0, 0.72, 1.5, 1.3, 1.15), (0, 0, 0.72, 2.0, 0.9, 0.9)], made="wood", on=["Pallet"], spec=["burst", 2.6, 320, [3, 3, 2]])
    r = [cyl(0.2, 0.02, (0.35, 0.92, 0.88), BLUE, rot=(R90 - 0.25, 0, 0), verts=16), cyl(0.13, 0.03, (0.35, 0.925, 0.88), CREAM, rot=(R90 - 0.25, 0, 0), verts=14), words("3RD", (0.35, 0.948, 0.88), 0.11, INK)]
    r += [bx(0.27, 0.33, 0.93, 0.945, 0.46, 0.74, BLUE), bx(0.37, 0.43, 0.93, 0.945, 0.42, 0.74, BLUE)]
    a.part("Rosette", r, made="wood", on=["Pumpkin"], ghost=True)
    s = [bx(-1.62, -1.56, 1.2, 1.26, 0, 1.0, WOOD), bx(-2.2, -0.98, 1.26, 1.3, 0.55, 1.12, CREAM)]
    for i, (t, h) in enumerate((("DO NOT TOUCH", 0.14), ("DO NOT LIFT", 0.14), ("DO NOT EVEN ASK", 0.11))):
        s.append(words(t, (-1.59, 1.303, 1.0 - i * 0.17), h, RED if i == 0 else INK))
    a.part("Sign", s, col=[(-1.59, 1.25, 0.6, 1.2, 0.1, 1.1)], made="wood", spec=["topple", 1.4, 6])
    a.save()


def al_green():
    """A greenhouse: 3 m by 5, more window than anything else, its door in front."""
    a = Arch("al_green")
    AL = F("#F1F3F0", 0.5)
    X, Y, H, R_ = 1.5, 2.5, 1.95, 2.85
    a.part("Sill", [bx(-X, X, -Y, -Y + 0.12, 0, 0.35, T("brick", 1.2, "#C98668")), bx(-X, -X + 0.12, -Y + 0.12, Y, 0, 0.35, T("brick", 1.2, "#C98668")), bx(X - 0.12, X, -Y + 0.12, Y, 0, 0.35, T("brick", 1.2, "#C98668")),
                    bx(-X + 0.12, -0.5, Y - 0.12, Y, 0, 0.35, T("brick", 1.2, "#C98668")), bx(0.5, X - 0.12, Y - 0.12, Y, 0, 0.35, T("brick", 1.2, "#C98668")), bx(-X + 0.12, X - 0.12, -Y + 0.12, Y - 0.12, 0, 0.03, T("paving", 1.0, "#CFC5B2"))],
           col=[(0, -Y + 0.06, 0.18, 2 * X, 0.12, 0.35), (-X + 0.06, 0, 0.18, 0.12, 2 * Y, 0.35), (X - 0.06, 0, 0.18, 0.12, 2 * Y, 0.35), (-1.0, Y - 0.06, 0.18, 0.95, 0.12, 0.35), (1.0, Y - 0.06, 0.18, 0.95, 0.12, 0.35)], made="stone", spec=["burst", 6.0, 420, [2, 4, 1]])
    ys = [-Y + 0.03 + (2 * Y - 0.06) * i / 5 for i in range(6)]
    ribs = []
    for i, y in enumerate(ys):
        o = [bx(s * X - 0.025, s * X + 0.025, y - 0.025, y + 0.025, 0.35, H, AL) for s in (-1, 1)] + [beam((s * X, y, H), (0, y, R_), 0.05, AL) for s in (-1, 1)]
        if i in (0, 5):
            for x in (-0.5, 0.5):
                o.append(bx(x - 0.025, x + 0.025, y - 0.025, y + 0.025, 0.0 if i == 5 else 0.35, H + 0.55, AL))
            o.append(beam((-X, y, H), (X, y, H), 0.05, AL))
        a.part("Rib%d" % i, o, col=[(s * (X - 0.01), y, 1.15, 0.06, 0.06, 1.6) for s in (-1, 1)], made="metal", on=["Sill"], spec=["fall", 3.0, 22])
        ribs.append("Rib%d" % i)
    a.part("Ridge", [bx(-0.03, 0.03, -Y, Y, R_ - 0.03, R_ + 0.04, AL)] + [bx(s * X - 0.03, s * X + 0.03, -Y, Y, H - 0.03, H + 0.03, AL) for s in (-1, 1)], made="metal", on=ribs, ghost=True, spec=["fall", 2.0, 10])
    GL = W("clear")

    def pane(name, pts, on, box):
        t = Vector((0, 0, 0))
        n = (Vector(pts[1]) - Vector(pts[0])).cross(Vector(pts[2]) - Vector(pts[0])).normalized() * 0.006
        v = [tuple(Vector(p) - n + t) for p in pts] + [tuple(Vector(p) + n) for p in pts]
        k = len(pts)
        a.part(name, [raw(v, [tuple(range(k - 1, -1, -1)), tuple(range(k, 2 * k))] + [(i, (i + 1) % k, k + (i + 1) % k, k + i) for i in range(k)], GL, "Pane")], col=[box], made="glass", on=on, spec=["burst", 1.2, 8, [2, 2, 1]])
    ang = math.atan2(R_ - H, X)
    ln = math.hypot(R_ - H, X)
    for i in range(5):
        y0, y1 = ys[i] + 0.025, ys[i + 1] - 0.025
        for s in (-1, 1):
            nm = "LR"[s > 0]
            pane("Side%s%d" % (nm, i), [(s * X, y0, 0.37), (s * X, y1, 0.37), (s * X, y1, H - 0.03), (s * X, y0, H - 0.03)], [ribs[i], ribs[i + 1]], (s * X, (y0 + y1) / 2, (0.37 + H) / 2, 0.03, y1 - y0, H - 0.4))
            pane("Top%s%d" % (nm, i), [(s * X, y0, H + 0.02), (s * X, y1, H + 0.02), (s * 0.03, y1, R_), (s * 0.03, y0, R_)], [ribs[i], ribs[i + 1]], (s * X / 2, (y0 + y1) / 2, (H + R_) / 2, ln, y1 - y0, 0.03, (0, s * ang, 0)))
    for e, y in ((0, ys[0]), (5, ys[5])):
        for k, (x0, x1) in enumerate(((-X + 0.03, -0.53), (0.53, X - 0.03), (-0.47, 0.47))):
            if e == 5 and k == 2:
                continue
            pane("End%d%d" % (e, k), [(x0, y, 0.37), (x1, y, 0.37), (x1, y, H - 0.03), (x0, y, H - 0.03)], [ribs[e]], ((x0 + x1) / 2, y, (0.37 + H) / 2, x1 - x0, 0.03, H - 0.4))
    # the door stands open, benches inside with what doesn't like it out there
    a.part("Door", [bx(-0.02, 0.02, 0.0, 0.9, 0.05, 0.1, AL), bx(-0.02, 0.02, 0.0, 0.9, 1.9, 1.95, AL), bx(-0.02, 0.02, 0.0, 0.05, 0.05, 1.95, AL), bx(-0.02, 0.02, 0.85, 0.9, 0.05, 1.95, AL), bx(-0.02, 0.02, 0.05, 0.85, 0.9, 0.95, AL)], made="metal", on=["Rib5"], spec=["fall", 1.6, 9],
           col=[(0.55, Y + 0.45, 1.0, 0.06, 0.9, 1.9)]) if False else None
    d = [bx(0.53, 0.57, Y, Y + 0.05, 0.05, 1.95, AL), bx(0.53, 0.57, Y + 0.85, Y + 0.9, 0.05, 1.95, AL)] + [bx(0.53, 0.57, Y + 0.05, Y + 0.85, z, z + 0.05, AL) for z in (0.05, 0.9, 1.9)]
    a.part("Door", d, col=[(0.55, Y + 0.45, 1.0, 0.06, 0.9, 1.9)], made="metal", on=["Rib5"], spec=["fall", 1.6, 9])
    rng = random.Random(9)
    for k, s in enumerate((-1, 1)):
        o = [bx(s * 1.05 - 0.3, s * 1.05 + 0.3, -2.25, 2.1, 0.72, 0.76, WOOD)] + [bx(s * 1.05 + t * 0.25 - 0.025, s * 1.05 + t * 0.25 + 0.025, y - 0.025, y + 0.025, 0.03, 0.72, OLDWOOD) for t in (-1, 1) for y in (-2.1, 0, 1.95)]
        a.part("Bench%d" % k, o, col=[(s * 1.05, -0.07, 0.4, 0.6, 4.35, 0.74)], made="wood", spec=["burst", 2.5, 30, [1, 4, 1]])
        for j in range(3):
            o = []
            for i in range(3):
                x, y = s * (1.05 + rng.uniform(-0.1, 0.1)), -2.0 + (j * 3 + i) * 0.48
                r = rng.uniform(0.075, 0.11)
                o += [cone(r * 0.75, r, r * 1.7, (x, y, 0.76 + r * 0.85), TERRA, verts=12), cyl(r * 0.92, 0.01, (x, y, 0.76 + r * 1.68), EARTH, verts=10)]
                if (i + j + k) % 3 == 0:            # a cactus, naturally
                    o += [ball(r * 0.8, (x, y, 0.76 + r * 2.5), F("#4F8F55", 0.7), sz=1.6, seg=9, rings=6), ball(r * 0.25, (x, y, 0.76 + r * 3.8), hue(4), seg=7, rings=4)]
                else:
                    o += tuft(x, y, 0.76 + r * 1.65, 6, rng.uniform(0.2, 0.34), 0.1, (G1, G2, G3)[(i + j) % 3], rng, 1.3, 0.8)
                    if (i + j) % 2 == 0:
                        o += [ball(0.035, (x + 0.07 * math.cos(q), y + 0.07 * math.sin(q), 0.76 + r * 1.7 + 0.2), hue(i + j * 2, 0.6), seg=7, rings=4) for q in (0.5, 2.6, 4.7)]
            y = -2.0 + (j * 3 + 1) * 0.48
            a.part("Pots%d%d" % (k, j), o, col=[(s * 1.05, y, 0.95, 0.3, 1.3, 0.36)], made="glass", on=["Bench%d" % k], spec=["burst", 1.2, 9, [1, 3, 1]])
    a.light(0, 0, 2.3, "#FFE0A8", 1.4, 6.0, night=True)
    a.part("Bulb", [cyl(0.006, 0.4, (0, 0, 2.6), BLACK, verts=4), ball(0.04, (0, 0, 2.38), L("#FFD08A", 3.0, "#FFF3DA"), seg=8, rings=6)], ghost=True, on=["Ridge"], made="glass")
    a.save()


def shed(name, skin, trim, sign, small=None, bar=False, win=True):
    a = Arch(name)
    S_ = T("siding", 1.2, skin, grime=0.6)
    TR = F(trim, 0.7)
    X, Y, H, R_ = 1.25, 0.95, 2.0, 2.6
    a.part("Floor", [bx(-X, X, -Y, Y, 0.0, 0.1, OLDWOOD)], col="box", made="wood", fixed=True)
    a.part("Back", [bx(-X, X, -Y, -Y + 0.06, 0.1, H, S_), raw([(-X, -Y, H), (X, -Y, H), (0, -Y, R_), (-X, -Y + 0.06, H), (X, -Y + 0.06, H), (0, -Y + 0.06, R_)], [(0, 1, 2), (5, 4, 3), (0, 3, 4, 1), (1, 4, 5, 2), (2, 5, 3, 0)], S_, "Gable")], col=[(0, -Y + 0.03, 1.15, 2 * X, 0.06, 2.1)], made="wood", spec=["burst", 3.5, 60, [3, 1, 2]])
    for s, n in ((-1, "Left"), (1, "Right")):
        a.part(n, [bx(min(s * X, s * (X - 0.06)), max(s * X, s * (X - 0.06)), -Y + 0.06, Y - 0.06, 0.1, H, S_)], col="box", made="wood", spec=["burst", 3.5, 45, [1, 2, 2]])
    if bar:
        f = [bx(-X, X, Y - 0.06, Y, 0.1, 1.0, S_), bx(-X, X, Y - 0.12, Y + 0.28, 1.0, 1.05, WOOD), bx(-X, -X + 0.1, Y - 0.06, Y, 1.0, H, TR), bx(X - 0.1, X, Y - 0.06, Y, 1.0, H, TR)]
        c = [(0, Y - 0.03, 0.55, 2 * X, 0.06, 0.95), (0, Y + 0.08, 1.02, 2 * X, 0.4, 0.06)]
    else:
        f = [bx(-X, -0.45, Y - 0.06, Y, 0.1, H, S_), bx(0.4, X, Y - 0.06, Y, 0.1, 1.05, S_), bx(0.4, X, Y - 0.06, Y, 1.7, H, S_), bx(0.4, 0.55, Y - 0.06, Y, 1.05, 1.7, S_), bx(1.1, X, Y - 0.06, Y, 1.05, 1.7, S_), bx(-0.45, 0.4, Y - 0.06, Y, 1.88, H, S_)]
        f += frame("y", Y - 0.03, 0.55, 1.1, 1.05, 1.7, TR, w=0.05, deep=0.1, glass=W("dark"), bars_u=1, bars_z=1)
        c = [(-0.85, Y - 0.03, 1.05, 0.8, 0.06, 1.9), (0.825, Y - 0.03, 1.05, 0.85, 0.06, 1.9)]
    f += [raw([(-X, Y - 0.06, H), (X, Y - 0.06, H), (0, Y - 0.06, R_), (-X, Y, H), (X, Y, H), (0, Y, R_)], [(0, 1, 2), (5, 4, 3), (0, 3, 4, 1), (1, 4, 5, 2), (2, 5, 3, 0)], S_, "Gable")]
    a.part("Front", f, col=c, made="wood", spec=["burst", 3.5, 55, [3, 1, 2]])
    if not bar:
        d = [bx(-0.43, 0.38, Y - 0.05, Y + 0.01, 0.1, 1.87, TR), bx(-0.38, 0.33, Y + 0.01, Y + 0.03, 0.35, 0.45, S_), bx(-0.38, 0.33, Y + 0.01, Y + 0.03, 1.45, 1.55, S_), cyl(0.022, 0.05, (0.27, Y + 0.03, 0.98), BLACK, rot=(R90, 0, 0), verts=8)]
        a.part("Door", d, col=[(-0.02, Y - 0.02, 0.98, 0.8, 0.07, 1.76)], made="wood", on=["Front"], spec=["fall", 2.2, 18])
    # a felt roof, held down by a tyre
    ang = math.atan2(R_ - H, X)
    for s, n in ((-1, "RoofL"), (1, "RoofR")):
        e = 1.16
        p = [(0, -Y - 0.15, R_ + 0.02), (s * X * e, -Y - 0.15, R_ + 0.02 - (R_ - H) * e), (s * X * e, Y + 0.18, R_ + 0.02 - (R_ - H) * e), (0, Y + 0.18, R_ + 0.02)]
        v = p + [(x, y, z + 0.05) for x, y, z in p]
        a.part(n, [raw(v, [(3, 2, 1, 0), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)], T("gravel", 1.0, "#5E6468", grime=0.4), "Felt")], col=[(s * X * e / 2, 0.015, (H + R_) / 2 + 0.05 - (R_ - H) * (e - 1) / 2, math.hypot(X, R_ - H) * e, 2 * Y + 0.33, 0.07, (0, s * ang, 0))],
               made="wood", on=["Back", "Left", "Right", "Front"], spec=["fall", 2.5, 30])
    e = Y + 0.185                   # (in front of the roof's edge)
    o = [bx(-1.05, 1.05, e, e + 0.025, 1.98, 2.28, CREAM), words(sign, (0, e + 0.029, 2.15 if small else 2.13), min(0.17, 2.7 / len(sign)), INK)]
    if small:
        o.append(words(small, (0, e + 0.029, 2.035), min(0.075, 2.6 / len(small)), RED))
    a.part("Sign", o, made="wood", on=["RoofL", "RoofR"], spec=["fall", 1.5, 3], col=[(0, e + 0.012, 2.13, 2.1, 0.05, 0.3)])
    if bar:
        g = []
        for i in range(9):
            x = -1.05 + i * 0.26
            g += [cyl(0.032, 0.2, (x, -Y + 0.2, 1.52), hue(i, 0.3), verts=9), cyl(0.012, 0.08, (x, -Y + 0.2, 1.66), hue(i, 0.3), verts=6)]
        a.part("Bottles", [bx(-1.15, 1.15, -Y + 0.06, -Y + 0.34, 1.38, 1.42, WOOD)] + g, col=[(0, -Y + 0.2, 1.52, 2.3, 0.28, 0.3)], made="glass", on=["Back"], spec=["burst", 1.6, 10, [4, 1, 1]])
        a.part("Mugs", [cyl(0.045, 0.1, (x, Y + 0.12, 1.1), F("#D9A33A", 0.3), verts=10) for x in (-0.8, -0.1, 0.65)] + [cyl(0.047, 0.02, (x, Y + 0.12, 1.155), WHITE, verts=10) for x in (-0.8, -0.1, 0.65)], made="glass", on=["Front"], col=[(0, Y + 0.12, 1.1, 1.7, 0.1, 0.12)], spec=["burst", 0.8, 2, [3, 1, 1]])
        a.spot("who", 0, 0.1, 0.1, (0, 1))
        a.light(0, 0.3, 1.85, "#FFC98A", 1.4, 6.0, night=True)
    a.save()


def al_shed_green(): shed("al_shed_green", "#5F8F6B", "#F3ECD9", "MANAGEMENT", "(HE'S ASLEEP)")
def al_shed_blue(): shed("al_shed_blue", "#4F86A8", "#F2D66B", "NOT A LADDER THIEF", "THESE ARE ALL MINE")
def al_shed_red(): shed("al_shed_red", "#B4543F", "#F3ECD9", "THE WIFE THINKS I'M AT WORK")
def al_shed_bar(): shed("al_shed_bar", "#7A5A3E", "#D9A63A", "THE SHED INN", "TEA. STRONG TEA. NO DANCING.", bar=True)


def al_gate():
    a = Arch("al_gate")
    legs = []
    for i, x in enumerate((-2.3, 2.3)):
        a.part("Leg%d" % i, [bx(x - 0.09, x + 0.09, -0.09, 0.09, 0, 3.0, OLDWOOD)], col="box", made="wood", spec=["topple", 3.0, 60])
        legs.append("Leg%d" % i)
    o = [bx(-2.7, 2.7, -0.06, 0.06, 2.3, 3.25, T("wood", 1.4, "#6F8F62", grime=0.4))]
    for s in (1, -1):
        o += [words("ALLOTMENTS", (0, 0.065 * s, 2.98), 0.42, CREAM, face=(0, s)), words("WAITING LIST: 41 YEARS", (0, 0.065 * s, 2.62), 0.22, SUN, face=(0, s)), words("(YOU'RE NEXT)" if s > 0 else "(YOU WERE NEXT)", (0, 0.065 * s, 2.41), 0.14, CREAM, face=(0, s))]
    a.part("Board", o, col=[(0, 0, 2.78, 5.4, 0.14, 0.95)], made="wood", on=legs, spec=["fall", 2.5, 70])
    a.save()


def al_board():
    """The rules."""
    a = Arch("al_board")
    a.part("Legs", [bx(x - 0.05, x + 0.05, -0.05, 0.05, 0, 2.3, OLDWOOD) for x in (-1.1, 1.1)] + [raw([(-1.4, -0.3, 2.25), (1.4, -0.3, 2.25), (1.4, 0.3, 2.25), (-1.4, 0.3, 2.25), (-1.4, 0, 2.5), (1.4, 0, 2.5)], [(0, 1, 5, 4), (2, 3, 4, 5), (3, 2, 1, 0), (0, 4, 3), (1, 2, 5)], T("shingles", 1.2, "#8A5A44"), "Hood")],
           col=[(0, 0, 1.2, 2.3, 0.14, 2.4)], made="wood", spec=["topple", 2.2, 60])
    o = [bx(-1.05, 1.05, -0.03, 0.03, 0.75, 2.15, F("#2F5B45", 0.8))]
    for i, (t, m) in enumerate((("RULES", SUN), ("1. NO DOGS", CREAM), ("2. NO MUSIC", CREAM), ("3. NO TRUCKS (AGAIN)", CREAM), ("4. NO LOOKING AT BRENDA'S CABBAGES", CREAM), ("5. SEE 4", CREAM), ("6. THE GNOMES ARE NOT TOYS", RED))):
        o.append(words(t, (0, 0.035, 2.0 - i * 0.18), 0.17 if i == 0 else min(0.12, 2.9 / len(t)), m))
    a.part("Rules", o, made="wood", on=["Legs"], ghost=True)
    a.save()


def al_front():
    """The front line: sandbags the size of sausages, a ditch, a very small flag on either side."""
    a = Arch("al_front")
    rng = random.Random(14)
    a.part("Mud", [bx(-3.4, 3.4, -2.2, 2.2, 0.0, 0.03, EARTH), bx(-3.2, 3.2, -0.42, -0.2, 0.03, 0.06, F("#4A3426", 0.95)), bx(-3.2, 3.2, 0.2, 0.42, 0.03, 0.06, F("#4A3426", 0.95))], made="wood", ghost=True, fixed=True)
    for k, s in enumerate((-1, 1)):
        o = []
        for r in range(3):
            n = 13 - r
            for i in range(n):
                x = (i - (n - 1) / 2) * 0.44
                if abs(x) < 0.3 and r == 2:
                    continue
                q = [ball(0.12, (0, 0, 0), SACK, sx=1.75, sy=0.85, sz=0.6, seg=9, rings=5)]
                moved(q, Matrix.Translation((x + rng.uniform(-0.03, 0.03), s * 1.0 + rng.uniform(-0.02, 0.02), 0.09 + r * 0.115)) @ Matrix.Rotation(rng.uniform(-0.12, 0.12), 4, "Z"))
                o += q
        a.part("Bags%d" % k, o, col=[(0, s * 1.0, 0.2, 5.6, 0.24, 0.38)], made="wood", spec=["burst", 2.4, 90, [6, 1, 1]])
        m = (RED, BLUE)[k]
        a.part("Flag%d" % k, [cyl(0.012, 1.1, (s * 0.2, s * 1.9, 0.55), WOOD, verts=6), bx(s * 0.2, s * 0.2 + 0.42, s * 1.9 - 0.006, s * 1.9 + 0.006, 0.82, 1.08, m), words(("MORE SUN", "LESS SUN")[k], (s * 0.2 + 0.21, s * 1.9 + 0.008, 0.95), 0.07, CREAM)], col=[(s * 0.2, s * 1.9, 0.55, 0.05, 0.05, 1.1)], made="wood", spec=["topple", 0.8, 1])
    wire = []
    for s in (-1, 1):
        pts = []
        for i in range(97):
            t = i * 0.785
            pts.append((-3.0 + i * 0.0625, s * 0.1 + 0.07 * math.cos(t), 0.1 + 0.07 * math.sin(t)))
        wire.append(tube(pts, 0.004, STEEL, n=3))
    a.part("Wire", wire, made="metal", ghost=True, spec=["fall", 1.0, 2])
    # one of them had a cannon: it's a drainpipe
    a.part("Cannon", [tube([(-1.6, 1.45, 0.16), (-1.6, 0.85, 0.42)], 0.05, F("#5E6468", 0.5, 0.4), n=10)] + [cyl(0.13, 0.03, (-1.6 + t * 0.1, 1.3, 0.13), WOOD, rot=(0, R90, 0), verts=12) for t in (-1, 1)], col=[(-1.6, 1.15, 0.25, 0.26, 0.7, 0.4)], made="metal", spec=["shove", 1.2, 9])
    a.save()


def al_sofa():
    """Somebody's plot, since 1987: the couch is still there. So is the tree."""
    a = Arch("al_sofa")
    rng = random.Random(87)
    F1 = T("fabric", 0.9, "#7C8F5E", grime=0.9)
    a.part("Couch", [round_box(-1.0, 1.0, -0.42, 0.4, 0.12, 0.42, F1), round_box(-1.0, 1.0, -0.46, -0.24, 0.3, 0.88, F1), round_box(-1.12, -0.92, -0.42, 0.42, 0.12, 0.62, F1), round_box(0.92, 1.12, -0.42, 0.42, 0.12, 0.62, F1)] + [bx(x - 0.04, x + 0.04, y - 0.04, y + 0.04, 0, 0.12, OLDWOOD) for x in (-0.95, 0.95) for y in (-0.36, 0.34)],
           col=[(0, 0, 0.27, 2.2, 0.84, 0.32), (0, -0.35, 0.6, 2.0, 0.22, 0.55)], made="wood", spec=["burst", 3.0, 60, [3, 1, 1]])
    B_ = T("bark", 0.8, "#8A7058")
    o = [tube([(0.35, 0.02, 0.0), (0.3, 0.0, 0.9), (0.42, 0.05, 1.7), (0.3, 0.02, 2.5)], 0.09, B_, n=8), tube([(0.38, 0.03, 1.5), (0.8, 0.1, 2.0), (1.0, 0.1, 2.5)], 0.045, B_, n=6), tube([(0.36, 0.03, 1.8), (-0.1, -0.1, 2.3), (-0.25, -0.1, 2.7)], 0.04, B_, n=6)]
    for x, y, z, r in ((0.3, 0.0, 2.95, 0.72), (1.0, 0.12, 2.7, 0.52), (-0.32, -0.1, 2.8, 0.55), (0.45, 0.35, 2.6, 0.5), (0.35, -0.35, 2.65, 0.5)):
        for i in range(46):
            t, u = rng.random() * 6.283, rng.uniform(-0.8, 1.0)
            q = math.sqrt(max(0.0, 1 - u * u))
            d = (q * math.cos(t), q * math.sin(t), u)
            o.append(blade((x + d[0] * r * 0.72, y + d[1] * r * 0.72, z + d[2] * r * 0.62), (d[0], d[1], d[2] + 0.2), 0.3, 0.2, (G1, G2, G3, G4)[i % 4], 0.4, 1))
    a.part("Tree", o, col=[(0.34, 0.02, 1.3, 0.22, 0.22, 2.6)], made="wood", spec=["topple", 4.0, 160])
    w = []
    for i in range(46):
        x, y = rng.uniform(-2.6, 2.6), rng.uniform(-1.8, 1.8)
        if abs(x) < 1.1 and abs(y) < 0.45:
            continue
        w += tuft(x, y, 0.0, 4, rng.uniform(0.25, 0.7), 0.07, (G1, G2, G4)[i % 3], rng, 2.0, 0.6)
    a.part("Weeds", w, made="glass", ghost=True, fixed=True)
    a.part("Sign", [bx(-1.93, -1.87, 1.2, 1.25, 0, 0.95, OLDWOOD), bx(-2.35, -1.45, 1.25, 1.28, 0.6, 1.0, CREAM), words("BACK IN", (-1.9, 1.284, 0.9), 0.13, INK), words("5 MINUTES", (-1.9, 1.284, 0.76), 0.13, INK), words("12 MAY 1987", (-1.9, 1.284, 0.655), 0.07, RED)], col=[(-1.9, 1.25, 0.6, 0.9, 0.08, 0.9)], made="wood", spec=["topple", 1.2, 4])
    a.save()


def al_hive():
    a = Arch("al_hive")
    for k, x in enumerate((-0.9, 0.0, 0.9)):
        m = (F("#F2C14E", 0.7), F("#F5EEDC", 0.7), F("#8FC1C9", 0.7))[k]
        o = [bx(x + s * 0.2 - 0.03, x + s * 0.2 + 0.03, t * 0.2 - 0.03, t * 0.2 + 0.03, 0, 0.25, OLDWOOD) for s in (-1, 1) for t in (-1, 1)]
        for i in range(3):
            o += [round_box(x - 0.27, x + 0.27, -0.25, 0.25, 0.25 + i * 0.22, 0.46 + i * 0.22, m), bx(x - 0.285, x + 0.285, -0.265, 0.265, 0.45 + i * 0.22, 0.475 + i * 0.22, WOOD)]
        o += [round_box(x - 0.32, x + 0.32, -0.3, 0.3, 0.91, 0.99, STEEL), bx(x - 0.12, x + 0.12, 0.25, 0.262, 0.27, 0.3, BLACK), bx(x - 0.15, x + 0.15, 0.25, 0.33, 0.245, 0.262, WOOD)]
        a.part("Hive%d" % k, o, col=[(x, 0, 0.5, 0.56, 0.54, 1.0)], made="wood", spec=["burst", 2.0, 24, [1, 1, 3]])
    a.part("Sign", [bx(1.6, 1.66, 0, 0.05, 0, 0.9, OLDWOOD), bx(1.2, 2.06, 0.05, 0.08, 0.55, 0.92, CREAM), words("BEES.", (1.63, 0.084, 0.8), 0.16, INK), words("THEY KNOW.", (1.63, 0.084, 0.64), 0.1, INK)], col=[(1.63, 0.05, 0.5, 0.86, 0.08, 0.9)], made="wood", spec=["topple", 1.2, 4])
    a.save()


def al_compost():
    a = Arch("al_compost")
    o = [bx(-0.75, 0.75, y - 0.02, y + 0.02, 0.05 + i * 0.17, 0.17 + i * 0.17, OLDWOOD) for i in range(6) for y in (-0.7, 0.7)] + [bx(x - 0.02, x + 0.02, -0.7, 0.7, 0.05 + i * 0.17, 0.17 + i * 0.17, OLDWOOD) for i in range(6) for x in (-0.75, 0.75)]
    o += [bx(s * 0.75 - 0.04, s * 0.75 + 0.04, t * 0.7 - 0.04, t * 0.7 + 0.04, 0, 1.12, WOOD) for s in (-1, 1) for t in (-1, 1)]
    a.part("Crate", o, col=[(0, 0, 0.55, 1.55, 1.45, 1.1)], made="wood", spec=["burst", 2.6, 90, [2, 2, 2]])
    rng = random.Random(2)
    h = [cone(0.68, 0.2, 0.5, (0, 0, 1.0), EARTH, verts=10)]
    for i in range(18):
        t, r = rng.random() * 6.28, rng.uniform(0.1, 0.55)
        h.append(ball(0.05, (r * math.cos(t), r * math.sin(t), 1.24 - r * 0.72), (F("#E8772E"), F("#9CC777"), F("#D8362B"), CREAM, F("#F2D24A"))[i % 5], sx=rng.uniform(0.7, 1.8), seg=7, rings=4))
    a.part("Heap", h, made="wood", on=["Crate"], ghost=True)
    a.part("Butt", [spin([(0.0, 0.0), (0.26, 0.0), (0.31, 0.3), (0.31, 0.6), (0.27, 0.92), (0.0, 0.92)], F("#3F6F56", 0.5), axis="z", steps=18, at=(1.35, 0, 0)), cyl(0.31, 0.03, (1.35, 0, 0.45), STEEL, verts=18), cyl(0.02, 0.12, (1.35, 0.33, 0.2), GOLD, rot=(R90, 0, 0), verts=6)], col=[(1.35, 0, 0.46, 0.5, 0.5, 0.92)], made="wood", spec=["burst", 2.6, 60, [2, 2, 2]])
    a.save()


ALL = {f.__name__: f for f in (al_bed_cabbage, al_bed_red, al_bed_carrot, al_bed_leek, al_bed_tomato, al_bed_berry, al_sunflowers, al_pumpkin, al_green, al_shed_green, al_shed_blue, al_shed_red, al_shed_bar, al_gate, al_board, al_front, al_sofa, al_hive, al_compost)}
if __name__ == "__main__":
    main(ALL)
