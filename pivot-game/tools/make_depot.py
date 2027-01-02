"""The movers' own place: six bays for whatever they've come by, a workshop that asks no questions, and the
rooms nobody's tidied since they moved in (see arch_kit.py)

    cd pivot-game/tools; ONLY=cv_depot blender -b --python make_depot.py
"""
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from arch_kit import *  # noqa: E402,F401,F403
from make_country import (CHROME, CONC, DARK, INK, STEEL, WHITE, YEL)  # noqa: E402,F401
from make_park import place  # noqa: E402
from make_police import PAPER, _couch, _mover, disc, flat, poster  # noqa: E402

BLUE = F("#2E6FD8", 0.42)
NAVY = F("#1D3C70", 0.45)
RED = F("#D7263D", 0.5)
BRK = T("brick", 2.0, "#D9C6AC")
SHEET = F("#A87F4E", 0.8)                                        # behind the corrugated sheet, where it's cut
CARDB = T("metal", 2.4, "#D3A468", rough=0.8, thin=True, grime=0.45)   # corrugated, in the colour of what they carry all day
SOOTY = T("metal", 2.4, "#4C5561", rough=0.7, thin=True, grime=0.5)
PLAS = T("plaster", 3.0, "#F6F6F2", grime=0.12)
FLOOR = T("concrete", 4.0, "#B7BABA", grime=0.8)
CHECK = T("checker", 1.8, "#E9EDF0", rough=0.5, grime=0.35)
PARQ = T("parquet", 2.4, "#D3B48A", rough=0.6, grime=0.4)
TILES = T("bathtile", 1.4, "#C9DCE4", rough=0.5, grime=0.3)
CEIL = T("metal", 2.0, "#D7DCDD", grime=0.2)
OAK = T("wood", 1.4, "#B98350", rough=0.6, grime=0.3)
PLY = T("siding", 2.4, "#DDBB8C", rough=0.8, grime=0.3)
BOXC = T("cardboard", 2.0, "#E3BE8C", grime=0.2)
BOXI = T("cardboard", 2.0, "#B98F5C", grime=0.2)
RUB = F("#24262A", 0.85)
GREYP = F("#5B636C", 0.55, 0.3)
TOOLB = F("#C9343A", 0.4)
LAMP = G("#FFF3DC", 1.7)
COOL = G("#EEF6FF", 1.9)

W2, D2, Z0, H = 18.0, 8.0, 0.06, 5.4
RT, PT, PL = H + 0.24, 6.4, 1.1                                  # the roof's top, the parapet's, the bricks'
LO, LT = 2.98, 3.14                                              # the loft over the rooms at the back: under it, on it
BACK = -2.5                                                      # where those rooms begin
SHOP = 7.5                                                       # the wall between the bays and the workshop
BAYS = [5.4 - 4.2 * k for k in range(6)]                         # number one is next to the workshop
GATE = 1.8                                                       # half a gate


def lying(q, at):
    """Writing for the floor: read by whoever drives in."""
    return place(q, Matrix.Translation(at) @ Matrix.Rotation(R90, 4, "X"))


def clip(pts, w, h):
    """A flat shape cut to the rectangle ±w/2, ±h/2."""
    for ax, s, lim in ((0, 1, w / 2), (0, -1, w / 2), (1, 1, h / 2), (1, -1, h / 2)):
        out = []
        for i in range(len(pts)):
            a, b = pts[i], pts[(i + 1) % len(pts)]
            da, db = lim - s * a[ax], lim - s * b[ax]
            if da >= 0:
                out.append(a)
            if (da >= 0) != (db >= 0):
                t = da / (da - db)
                out.append((a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t))
        pts = out
        if len(pts) < 3:
            return []
    return pts


def hazard(at, face, w, h, step=0.3):
    """Yellow and black, slanting: on a wall that looks towards `face`, its middle at `at`."""
    o = [flat([(-w / 2, -h / 2), (w / 2, -h / 2), (w / 2, h / 2), (-w / 2, h / 2)], YEL, 0.0)]
    n = int((w + h) / step) + 2
    for i in range(-n, n):
        p = clip([(i * step, -h), (i * step + step / 2, -h), (i * step + step / 2 + 2 * h, h), (i * step + 2 * h, h)], w, h)
        if p:
            o.append(flat(p, INK, 0.003))
    m = Matrix.Translation(at) @ Matrix.Rotation(math.atan2(-face[0], face[1]), 4, "Z")
    return place(o, m)


def clad(axis, at, cols, out, m=CARDB):
    """Corrugated sheet on the outside of whatever's solid of a wall (its boxes)."""
    o = []
    for c in cols:
        if axis == "x":
            p = [(c[0] - c[3] / 2, at), (c[0] + c[3] / 2, at)]
            p = p if out > 0 else p[::-1]
        else:
            p = [(at, c[1] - c[4] / 2), (at, c[1] + c[4] / 2)]
            p = p if out < 0 else p[::-1]
        o.append(ribbed(p[0], p[1], c[2] - c[5] / 2, c[2] + c[5] / 2, m, 0.3, 0.05))
    return o


def outer(axis, at, u0, u1, holes, out, top=H, sheet=CARDB, foot=0.0):
    """A wall that's outside: bricks as high as a bumper, corrugated sheet above, white inside."""
    lining = (PLAS, None) if out > 0 else (None, PLAS)
    q, c = [], []
    if foot < PL:
        q, c = wall(axis, at + out * 0.03, 0.32, u0, u1, foot, PL, BRK, [(a, b, lo, min(hi, PL)) for a, b, lo, hi in holes if lo < PL - 0.01], inner=lining)
    q1, c1 = wall(axis, at, 0.26, u0, u1, max(PL, foot), top, SHEET, [(a, b, max(lo, PL), hi) for a, b, lo, hi in holes if hi > PL + 0.01], inner=lining)
    q += q1 + clad(axis, at + out * 0.152, c1, out, sheet)
    # a line of blue inside, where the lorries' mirrors would like to be
    s = -out
    for a, b in free(u0, u1, [(h_[0], h_[1]) for h_ in holes if h_[2] < PL + 0.1]) if foot < PL else []:
        t0, t1 = sorted((at + s * 0.13, at + s * 0.142))
        q.append(bx(a, b, t0, t1, PL - 0.12, PL + 0.06, BLUE) if axis == "x" else bx(t0, t1, a, b, PL - 0.12, PL + 0.06, BLUE))
    return q, c + c1


def free(u0, u1, holes):
    """What's left of a line once the holes are out of it."""
    x, out = u0, []
    for a, b in sorted(holes) + [(u1, u1)]:
        if a > x + 0.02:
            out.append((x, a))
        x = max(x, b)
    return out


def win(axis, at, u0, u1, z0, z1, out, bars_u=1, bars_z=0, m=BLUE):
    """A window with its boards and its sill."""
    q = frame(axis, at + out * 0.05, u0, u1, z0, z1, m, w=0.07, deep=0.16, bars_u=bars_u, bars_z=bars_z)

    def one(a, b, t0, t1, lo, hi, mm):
        t0, t1 = sorted((at + out * t0, at + out * t1))
        return bx(a, b, t0, t1, lo, hi, mm) if axis == "x" else bx(t0, t1, a, b, lo, hi, mm)
    q += [one(u0 - 0.12, u1 + 0.12, 0.12, 0.25, z1, z1 + 0.12, m), one(u0 - 0.12, u0, 0.12, 0.25, z0, z1, m), one(u1, u1 + 0.12, 0.12, 0.25, z0, z1, m), one(u0 - 0.18, u1 + 0.18, 0.1, 0.32, z0 - 0.09, z0, CONC)]
    return q


def plate(x0, x1, y0, y1, z0, z1, m, holes=(), under=None):
    """A floor (or a roof) with rectangular holes in it (x0, x1, y0, y1): objects, solid boxes."""
    o, c = [], []
    ys = sorted({y0, y1} | {h[2] for h in holes} | {h[3] for h in holes})
    for a, b in zip(ys, ys[1:]):
        for u, v in free(x0, x1, [(h[0], h[1]) for h in holes if h[2] < (a + b) / 2 < h[3]]):
            o.append(bx(u, v, a, b, z0, z1, m))
            if under:
                o.append(bx(u, v, a, b, z0 - 0.02, z0, under))
            c.append(((u + v) / 2, (a + b) / 2, (z0 + z1) / 2, v - u, b - a, z1 - z0))
    return o, c


def flames(L, h, n, m, seed, y=0.0, k=1.0):
    """Tongues of fire along a line of length L, leaning the way one's going."""
    rnd = random.Random(seed)
    o, u = [], 0.0
    w = L / n
    for i in range(n):
        a = w * 1.5
        s = h * rnd.uniform(0.62, 1.0) * k
        lean = 0.35 * a
        pts = [(u, 0.0), (u + 0.02 * a, s * 0.34), (u + 0.12 * a, s * 0.62), (u + 0.34 * a, s * 0.86), (u + 0.62 * a + lean, s), (u + 0.52 * a + lean * 0.4, s * 0.7), (u + 0.56 * a, s * 0.42), (u + 0.72 * a, s * 0.2), (u + a, 0.0)]
        o.append(flat([(min(p, L), q) for p, q in pts], m, y + 0.0006 * (i % 3)))
        u += w
    return o


def blob(cx, cy, rx, ry, seed, n=22, wild=0.16):
    rnd = random.Random(seed)
    k = [rnd.uniform(1 - wild, 1 + wild) for _ in range(n)]
    k = [(k[i - 1] + 2 * k[i] + k[(i + 1) % n]) / 4 for i in range(n)]
    return [(cx + rx * k[i] * math.cos(i / n * math.tau), cy + ry * k[i] * math.sin(i / n * math.tau)) for i in range(n)]


def rim(at, r, kind, face=(-1, 0)):
    """A wheel's rim on a hook, to be drooled at."""
    o = [torus(r, 0.03, (0, 0, 0), CHROME, rot=(R90, 0, 0)), torus(r * 0.9, 0.02, (0, 0.05, 0), CHROME, rot=(R90, 0, 0)), cyl(r * 0.2, 0.09, (0, 0.03, 0), CHROME, rot=(R90, 0, 0), verts=14), cyl(r * 0.97, 0.02, (0, -0.05, 0), DARK, rot=(R90, 0, 0), verts=24)]
    n, w, twin = {"five": (5, 0.075, 0), "multi": (12, 0.026, 0), "star": (6, 0.05, 1), "deep": (3, 0.12, 0), "web": (9, 0.022, 1), "plain": (0, 0, 0)}[kind]
    mm = {"deep": YEL, "star": WHITE}.get(kind, CHROME)
    for i in range(n):
        a = i / n * math.tau + R90
        for t in ((-0.16, 0.16) if twin else (0.0,)):
            b = a + t
            o.append(beam((0.1 * r * math.cos(a), 0.03, 0.1 * r * math.sin(a)), (r * 0.94 * math.cos(b), 0.02, r * 0.94 * math.sin(b)), w, mm))
    if kind == "plain":
        o += [cyl(r * 0.9, 0.03, (0, 0.02, 0), CHROME, rot=(R90, 0, 0), verts=24)] + [cyl(0.03, 0.02, (r * 0.62 * math.cos(i * math.tau / 8), 0.036, r * 0.62 * math.sin(i * math.tau / 8)), DARK, rot=(R90, 0, 0), verts=10) for i in range(8)]
    return place(o, Matrix.Translation(at) @ Matrix.Rotation(math.atan2(-face[0], face[1]), 4, "Z"))


def tyre(at, r, w, axis="y"):
    p = [(r * 0.62, -w / 2), (r * 0.9, -w / 2), (r, -w * 0.34), (r, w * 0.34), (r * 0.9, w / 2), (r * 0.62, w / 2), (r * 0.56, 0.0), (r * 0.62, -w / 2)]
    return spin(p, RUB, axis=axis, at=at, steps=20)


def cv_depot():
    a = Arch("cv_depot")
    rnd = random.Random(21)

    # ---- the floors: rough where the cars stand, chequered where they get their looks
    o = [bx(-W2 - 0.2, W2 + 0.2, -D2 - 0.2, D2 + 0.25, -0.3, Z0 - 0.02, CONC), bx(-W2 + 0.1, SHOP, BACK, D2 + 0.2, Z0 - 0.02, Z0, FLOOR), bx(SHOP, W2 - 0.1, -D2 + 0.1, D2 + 0.2, Z0 - 0.02, Z0, CHECK),
         bx(-W2 + 0.1, -12.5, -D2 + 0.1, BACK, Z0 - 0.02, Z0, TILES), bx(-12.5, -5.3, -D2 + 0.1, BACK, Z0 - 0.02, Z0, PARQ), bx(-5.3, 0.5, -D2 + 0.1, BACK, Z0 - 0.02, Z0, T("parquet", 2.4, "#A98458", rough=0.6, grime=0.4)), bx(0.5, SHOP, -D2 + 0.1, BACK, Z0 - 0.02, Z0, FLOOR)]
    a.part("Floor", o, col=[(0, 0, Z0 / 2 - 0.15, 2 * W2 + 0.4, 2 * D2 + 0.4, Z0 + 0.3)], fixed=True)
    o = []
    for k in range(7):
        x = SHOP - 4.2 * k
        o.append(bx(x - 0.06, x + 0.06, 1.0, 7.5, Z0, Z0 + 0.004, YEL))
    for k, x in enumerate(BAYS):
        o.append(bx(x - 2.04, x + 2.04, 0.94, 1.06, Z0, Z0 + 0.004, YEL))
        o += lying([words(str(k + 1), (0, 0, 0), 1.35, WHITE, res=2)], (x, 6.35, Z0 + 0.005))
        # what the last car left behind
        for j in range(3):
            p = blob(x + rnd.uniform(-0.9, 0.9), rnd.uniform(2.4, 5.2), rnd.uniform(0.12, 0.42), rnd.uniform(0.1, 0.34), k * 7 + j, 16, 0.4)
            o.append(raw([(u, v, Z0 + 0.0025 + 0.0008 * j) for u, v in p], [tuple(range(len(p)))], F("#6E706E", 0.35), "Oil", out=False))
    o += lying([words("KEEP CLEAR (WE NEVER DO)", (0, 0, 0), 0.34, YEL)], (-5.1, -0.75, Z0 + 0.005))
    a.part("Lines", o, col=None, fixed=True)

    # ---- the front: seven piers, six gates
    names = []
    for j in range(7):
        x = SHOP - 4.2 * j
        o = [bx(x - 0.3, x + 0.3, 7.72, 8.28, 0.0, 3.76, BRK), bx(x - 0.36, x + 0.36, 7.66, 8.34, 0.0, 0.3, CONC, bevel=0.03), bx(x - 0.34, x + 0.34, 7.68, 8.32, 3.6, 3.76, CONC, bevel=0.02)]
        o += hazard((x, 8.285, 0.84), (0, 1), 0.6, 0.96)
        for s in (-1, 1):
            if -W2 + 0.2 < x + s * 0.3 < W2 and not (j == 0 and s > 0) and not (j == 6 and s < 0):
                o += hazard((x + s * 0.302, 8.0, 0.84), (s, 0), 0.56, 0.96)
                o.append(bx(min(x + s * 0.3, x + s * 0.36), max(x + s * 0.3, x + s * 0.36), 7.72, 7.84, 0.3, 3.9, GREYP))      # (what the shutter runs in)
        a.part("Pier%d" % j, o, col=[(x, 8.0, 1.88, 0.64, 0.6, 3.76)], made="stone", spec=["burst", 5.5, 900, [1, 1, 4]])
        names.append("Pier%d" % j)
    TOLD = ["OURS", "ALSO OURS", "BORROWED", "FOUND IT", "DON'T ASK", "LONG STORY"]
    for k, x in enumerate(BAYS):
        o, c = outer("x", D2, x - 2.1, x + 2.1, [], 1, foot=3.76)
        o += [bx(x - 2.1, x + 2.1, 7.8, 8.2, 3.7, 3.9, BLUE)]
        # the shutter, rolled up; only its last slat looks out
        roll = [(0.0, -1.76), (0.2, -1.76)] + [(0.2 + (0.022 if i % 2 else 0.0), -1.76 + 3.52 * i / 40) for i in range(41)] + [(0.2, 1.76), (0.0, 1.76)]
        o += [spin(roll, F("#AEB6BB", 0.4, 0.6), axis="x", at=(x, 7.55, 4.2), steps=14), bx(x - 1.74, x + 1.74, 7.72, 7.77, 3.54, 3.78, F("#AEB6BB", 0.4, 0.6)), bx(x - 1.74, x + 1.74, 7.7, 7.79, 3.5, 3.55, RED)]
        o += [bx(x + s * 1.8 - 0.05, x + s * 1.8 + 0.05, 7.3, 7.86, 3.95, 4.45, GREYP) for s in (-1, 1)]
        a.part("Head%d" % k, o, col=c + [(x, 7.6, 4.2, 3.6, 0.44, 0.44)], made="metal", on=["Pier%d" % k, "Pier%d" % (k + 1)], spec=["burst", 4.5, 420, [4, 1, 2]])
        names.append("Head%d" % k)
    for i in range(3):
        x0, x1 = BAYS[2 * i + 1] - 2.1, BAYS[2 * i] + 2.1
        o = [bx(x0, x1, 8.2, 9.5, 4.04, 4.14, CEIL), bx(x0, x1, 9.44, 9.52, 3.92, 4.42, BLUE), bx(x0, x1, 9.43, 9.53, 3.88, 3.93, RED)]
        for k in (2 * i, 2 * i + 1):
            o += [cyl(0.21, 0.02, (BAYS[k] + 1.45, 9.53, 4.17), WHITE, rot=(R90, 0, 0), verts=24), words(str(k + 1), (BAYS[k] + 1.45, 9.543, 4.17), 0.3, BLUE), words(TOLD[k], (BAYS[k] - 0.2, 9.525, 4.17), 0.31, WHITE)]
        o += [beam((x, 9.4, 4.14), (x, 8.2, 5.2), 0.035, STEEL) for x in (x0 + 0.5, (x0 + x1) / 2, x1 - 0.5)]
        o += [cyl(0.16, 0.03, (x, 8.85, 4.03), L("#FFF0CC", 2.6, "#F1EEE4"), verts=16) for x in (x0 + 1.4, x1 - 1.4)]
        a.part("Canopy%d" % i, o, col=[((x0 + x1) / 2, 8.86, 4.12, x1 - x0, 1.34, 0.2)], made="metal", on=["Head%d" % (2 * i), "Head%d" % (2 * i + 1)], spec=["burst", 3.5, 240, [4, 1, 1]])
        a.light((x0 + x1) / 2, 9.2, 3.7, "#FFE8BE", 1.5, 8.0, night=True)

    # ---- the workshop's front
    x0, x1 = 10.2, 15.4
    for n, u0, u1, w in (("ShopL", SHOP + 0.3, x0, (8.25, 9.75, 1.15, 2.95)), ("ShopR", x1, W2, (15.95, 17.45, 1.15, 2.95))):
        o, c = outer("x", D2, u0, u1, [w], 1, sheet=SOOTY)
        o += win("x", D2, *w, 1, bars_u=1, bars_z=1, m=RED)
        a.part(n, o, col=c, made="stone", spec=["burst", 5.0, 1100, [2, 1, 3]])
        names.append(n)
    o, c = outer("x", D2, x0, x1, [], 1, foot=3.96, sheet=SOOTY)
    o += [bx(x0, x1, 7.8, 8.24, 3.9, 4.1, RED), spin([(0.0, -2.5), (0.26, -2.5)] + [(0.26 + (0.022 if i % 2 else 0.0), -2.5 + 5.0 * i / 56) for i in range(57)] + [(0.26, 2.5), (0.0, 2.5)], F("#8D959C", 0.4, 0.6), axis="x", at=(12.8, 7.5, 4.46), steps=14), bx(x0 + 0.08, x1 - 0.08, 7.7, 7.76, 3.74, 3.98, F("#8D959C", 0.4, 0.6))]
    for s, x in ((-1, x0), (1, x1)):
        o += [bx(min(x, x + s * 0.12), max(x, x + s * 0.12), 8.1, 8.24, 0.0, 3.95, RED)]
    a.part("ShopHead", o, col=c + [(12.8, 7.5, 4.46, 5.1, 0.56, 0.56)], made="metal", on=["ShopL", "ShopR"], spec=["burst", 4.5, 520, [5, 1, 2]])
    names.append("ShopHead")
    for s, x, n in ((-1, x0, "ShopL"), (1, x1, "ShopR")):
        o = hazard((x - s * 0.001, 8.0, 0.84), (-s, 0), 0.34, 0.96)
        a.part("Edge" + n[-1], o, made="stone", on=[n], ghost=True)
    # the sign: it cost more than the workshop
    zs, L_ = 5.32, 9.2
    o = [bx(12.8 - L_ / 2, 12.8 + L_ / 2, 8.24, 8.44, 4.32, 6.32, F("#17191D", 0.35)), bx(12.8 - L_ / 2 - 0.06, 12.8 + L_ / 2 + 0.06, 8.22, 8.42, 4.26, 4.34, RED), bx(12.8 - L_ / 2 - 0.06, 12.8 + L_ / 2 + 0.06, 8.22, 8.42, 6.3, 6.38, RED)]
    fl = flames(L_ - 0.1, 1.25, 9, F("#D9302A", 0.45), 4, 0.002) + flames(L_ - 0.1, 0.8, 11, F("#FFC21F", 0.45), 9, 0.006) + flames(L_ - 0.1, 0.4, 14, F("#FFF0B8", 0.45), 2, 0.010)
    o += place(fl, Matrix.Translation((12.8 + L_ / 2 - 0.05, 8.443, 4.34)))
    o += [letters("BODGE & DODGE", (12.8, 8.464, zs - 0.02), 1.08, L("#FFF6DC", 2.0, "#FFFFFF"), extrude=0.03), words("TUNING  -  PAINT  -  REGRET", (12.8, 8.462, zs + 0.72), 0.27, L("#FFD96A", 1.5, "#FFD23F"))]
    a.part("ShopSign", o, col=[(12.8, 8.34, 5.32, L_, 0.24, 2.1)], made="metal", on=["ShopHead", "ShopL", "ShopR"], spec=["fall", 3.0, 620])
    a.light(12.8, 9.8, 5.2, "#FFD9A0", 1.6, 9.0, night=True)
    o = [box((1.36, 0.03, 0.72), (15.95 + 0.75, D2 + 0.2, 0.62), PAPER, bevel=0.0), words("NO REFUNDS.", (16.7, D2 + 0.218, 0.84), 0.13, INK), words("NO RECEIPTS.", (16.7, D2 + 0.218, 0.63), 0.13, INK), words("NO WITNESSES.", (16.7, D2 + 0.218, 0.42), 0.13, RED)]
    a.part("Terms", o, made="wood", on=["ShopR"], ghost=True)
    o = [box((1.36, 0.03, 0.72), (9.0, D2 + 0.2, 0.62), YEL, bevel=0.0), words("PAINT WHILE YOU WAIT.", (9.0, D2 + 0.218, 0.74), 0.1, INK), words("AND WAIT.", (9.0, D2 + 0.218, 0.5), 0.17, INK)]
    a.part("Offer", o, made="wood", on=["ShopL"], ghost=True)

    # ---- the other sides
    for n, u0, u1, w in (("NorthA", -D2 + 0.0, BACK, (-6.6, -4.4, 1.7, 2.5)), ("NorthB", BACK, 3.0, (-0.9, 1.7, 3.3, 4.6)), ("NorthC", 3.0, 7.72, (4.2, 6.8, 3.3, 4.6))):
        o, c = outer("y", -W2 + 0.0, u0, u1, [w], -1)
        o += win("y", -W2, *w, -1, bars_u=2)
        a.part(n, o, col=c, made="stone", spec=["burst", 5.0, 2200, [1, 3, 3]])
        names.append(n)
    for n, u0, u1, w in (("SouthA", -D2, 0.0, (-6.0, -1.6, 3.3, 4.6)), ("SouthB", 0.0, D2 - 0.16, (1.8, 6.2, 3.3, 4.6))):
        o, c = outer("y", W2, u0, u1, [w], 1, sheet=SOOTY)
        o += win("y", W2, *w, 1, bars_u=3, m=RED)
        a.part(n, o, col=c, made="stone", spec=["burst", 5.0, 3000, [1, 4, 3]])
        names.append(n)
    DOOR = (5.2, 6.4, Z0, 2.35)
    for i, (u0, u1, hs) in enumerate(((-W2, -12.5, [(-16.4, -13.8, 1.6, 2.5), (-16.4, -13.8, 3.9, 4.9)]), (-12.5, -5.3, [(-10.9, -7.0, 1.1, 2.55), (-10.9, -7.0, 3.9, 4.9)]), (-5.3, 0.5, [(-3.8, -1.0, 1.1, 2.55), (-3.8, -1.0, 3.9, 4.9)]), (0.5, SHOP, [DOOR, (1.6, 4.2, 3.9, 4.9)]), (SHOP, 12.75, [(8.6, 11.8, 3.6, 4.8)]), (12.75, W2, [(13.7, 16.9, 3.6, 4.8)]))):
        o, c = outer("x", -D2, u0, u1, hs, -1, sheet=CARDB if i < 4 else SOOTY)
        for w in hs:
            if w is DOOR:
                o += [bx(p0, p1, -D2 - 0.22, -D2 + 0.16, r0, r1, BLUE) for p0, p1, r0, r1 in ((w[0] - 0.09, w[0], 0.0, w[3] + 0.09), (w[1], w[1] + 0.09, 0.0, w[3] + 0.09), (w[0], w[1], w[3], w[3] + 0.09))]
            else:
                o += win("x", -D2, *w, -1, bars_u=2 if w[1] - w[0] > 2.7 else 1, m=BLUE if i < 4 else RED)
        a.part("Back%d" % i, o, col=c, made="stone", spec=["burst", 5.0, 2100, [3, 1, 3]])
        names.append("Back%d" % i)
    o = [bx(5.22, 6.38, -D2 - 0.04, -D2 + 0.04, Z0 + 0.01, 2.34, F("#6E7C8C", 0.5)), cyl(0.03, 0.14, (6.22, -D2, 1.2), CHROME, rot=(R90, 0, 0), verts=10), words("DELIVERIES", (5.8, -D2 - 0.045, 1.75), 0.15, WHITE, face=(0, -1)), words("(WE HATE THEM TOO)", (5.8, -D2 - 0.045, 1.58), 0.07, WHITE, face=(0, -1))]
    a.part("BackDoor", o, col=[(5.8, -D2, 1.2, 1.16, 0.08, 2.28)], made="metal", on=["Back3"], spec=["burst", 3.0, 60, [1, 1, 3]])

    # ---- the roof, in three, with holes for the daylight; steel under it
    seams = [(-W2 - 0.15, -5.1), (-5.1, SHOP), (SHOP, W2 + 0.15)]
    lights = [[(-12.7, -10.1, 1.9, 5.7)], [(-4.3, -1.7, 1.9, 5.7), (4.1, 6.6, 1.9, 5.7)], [(10.6, 15.0, -5.8, -2.4)]]
    under = [["NorthA", "NorthB", "NorthC", "Head5", "Head4", "Head3", "Back0", "Back1"], ["Head2", "Head1", "Head0", "Back2", "Back3", "ShopW0", "ShopW1"], ["ShopHead", "ShopL", "ShopR", "SouthA", "SouthB", "Back4", "Back5", "ShopW0", "ShopW1"]]
    tar = T("concrete", 4.0, "#9DA1A1")
    for i, (x0, x1) in enumerate(seams):
        o, c = plate(x0, x1, -D2 - 0.15, D2 + 0.15, H, RT, tar, lights[i], under=CEIL)
        for h0, h1, k0, k1 in lights[i]:
            for p in ((h0 - 0.12, h1 + 0.12, k0 - 0.12, k0), (h0 - 0.12, h1 + 0.12, k1, k1 + 0.12), (h0 - 0.12, h0, k0, k1), (h1, h1 + 0.12, k0, k1)):
                o.append(bx(*p, H - 0.02, RT + 0.34, WHITE))
            o.append(quad((h0, k0, RT + 0.3), (h1, k0, RT + 0.3), (h1, k1, RT + 0.3), (h0, k1, RT + 0.3), W()))
            nb = 3
            o += [bx(h0, h1, k0 + (k1 - k0) * q / nb - 0.03, k0 + (k1 - k0) * q / nb + 0.03, RT + 0.27, RT + 0.33, WHITE) for q in range(1, nb)] + [bx((h0 + h1) / 2 - 0.03, (h0 + h1) / 2 + 0.03, k0, k1, RT + 0.27, RT + 0.33, WHITE)]
            c.append(((h0 + h1) / 2, (k0 + k1) / 2, RT + 0.3, h1 - h0, k1 - k0, 0.06))
        # (girders: over the piers, and across the workshop)
        for x in ([SHOP - 4.2 * j for j in range(1, 6) if x0 < SHOP - 4.2 * j + 0.01 < x1] if i < 2 else [9.4, 12.8, 16.2]):
            o.append(hbeam((x, -7.8, H - 0.22), (x, 7.8, H - 0.22), 0.16, 0.3, GREYP))
        a.part("Roof%d" % i, o, col=c, made="metal", on=under[i], spec=["burst", 6.0, 4200, [4, 4, 1]])
    # the edge of it, and the tape that holds it all together
    TAPE = F("#E23B44", 0.5)

    def parapet(n, axis, at, u0, u1, out, on, sheet, tape):
        o, c = wall(axis, at, 0.2, u0, u1, RT, PT - 0.08, SHEET)
        o += clad(axis, at + out * 0.152, c, out, sheet)
        o.append(bx(u0 - 0.02, u1 + 0.02, at - 0.22, at + 0.22, PT - 0.1, PT, BLUE if sheet is CARDB else RED) if axis == "x" else bx(at - 0.22, at + 0.22, u0 - 0.02, u1 + 0.02, PT - 0.1, PT, BLUE if sheet is CARDB else RED))
        for t0, t1 in tape:
            z0, z1 = 5.72, 6.2
            p0, p1 = sorted((at + out * 0.206, at + out * 0.22))
            o.append(bx(t0, t1, p0, p1, z0, z1, TAPE) if axis == "x" else bx(p0, p1, t0, t1, z0, z1, TAPE))
            k = max(1, int(round((t1 - t0) / 3.2)))
            for j in range(k):
                u = t0 + (t1 - t0) * (j + 0.5) / k
                f = (0, out) if axis == "x" else (out, 0)
                q = at + out * 0.224
                o.append(words("FRAGILE", (u, q, 5.96) if axis == "x" else (q, u, 5.96), 0.46, WHITE, face=f))
                if j:
                    v = t0 + (t1 - t0) * j / k
                    o.append(words("*", (v, q, 5.9) if axis == "x" else (q, v, 5.9), 0.5, WHITE, face=f))
        a.part(n, o, col=c, made="metal", on=[on], spec=["burst", 4.0, 420, [4 if axis == "x" else 1, 1 if axis == "x" else 4, 1]])

    parapet("ParF0", "x", D2, -W2 - 0.1, -5.1, 1, "Roof0", CARDB, [(-W2 - 0.18, -13.9)])
    parapet("ParF1", "x", D2, -5.1, SHOP, 1, "Roof1", CARDB, [(3.7, SHOP)])
    parapet("ParF2", "x", D2, SHOP, W2 + 0.1, 1, "Roof2", SOOTY, [])
    parapet("ParB0", "x", -D2, -W2 - 0.1, -5.1, -1, "Roof0", CARDB, [(-W2 - 0.18, -5.1)])
    parapet("ParB1", "x", -D2, -5.1, SHOP, -1, "Roof1", CARDB, [(-5.1, SHOP)])
    parapet("ParB2", "x", -D2, SHOP, W2 + 0.1, -1, "Roof2", SOOTY, [])
    parapet("ParN", "y", -W2, -D2 + 0.1, D2 - 0.1, -1, "Roof0", CARDB, [(-D2 - 0.18, D2 + 0.18)])
    parapet("ParS", "y", W2, -D2 + 0.1, D2 - 0.1, 1, "Roof2", SOOTY, [])
    # what the company's called
    # (high enough to be read over the canopy)
    o = [box((17.2, 0.2, 1.9), (-5.1, D2 + 0.34, 5.92), BLUE, bevel=0.05, segments=2), box((17.0, 0.02, 1.7), (-5.1, D2 + 0.442, 5.92), F("#2559B0", 0.42), bevel=0.0), letters("FRAGILE MOVERS INC.", (-5.1, D2 + 0.458, 6.1), 1.22, L("#F2F7FF", 2.1, "#FFFFFF"), extrude=0.035), words("IF IT FITS, IT CHIPS", (-5.1, D2 + 0.458, 5.33), 0.38, L("#FFD96A", 1.5, "#FFD23F"))]
    o += [bx(x - 0.05, x + 0.05, D2 + 0.1, D2 + 0.26, 5.1, 6.3, STEEL) for x in (-13.0, -9.0, -5.1, -1.2, 2.8)]
    a.part("Sign", o, col=[(-5.1, D2 + 0.34, 5.92, 17.2, 0.24, 1.9)], made="metal", on=["ParF0", "ParF1"], spec=["fall", 3.0, 900])
    a.light(-9.4, D2 + 2.0, 5.3, "#D8E6FF", 1.4, 9.0, night=True)
    a.light(-0.8, D2 + 2.0, 5.3, "#D8E6FF", 1.4, 9.0, night=True)
    # for the neighbours, who have badges
    o = [letters("NOTHING TO SEE HERE, OFFICER", (-W2 - 0.215, 2.6, 2.2), 0.56, WHITE, face=(-1, 0), extrude=0.012, res=1)]
    a.part("Alibi", o, made="metal", on=["NorthB", "NorthC"], ghost=True)

    # ---- on the roof: what it's all about. It got as far as this
    m = Matrix.Translation((-13.2, -1.2, RT)) @ Matrix.Rotation(rad(-20), 4, "Z") @ Matrix.Rotation(rad(-4), 4, "Y")
    bw, bd, bh = 4.4, 3.4, 2.5
    t = 0.09
    o = [bx(-bw / 2, bw / 2, bd / 2 - t, bd / 2, 0.1, bh, BOXC), bx(-bw / 2, bw / 2, -bd / 2, -bd / 2 + t, 0.1, bh, BOXC), bx(-bw / 2, -bw / 2 + t, -bd / 2, bd / 2, 0.1, bh, BOXC), bx(bw / 2 - t, bw / 2, -bd / 2, bd / 2, 0.1, bh, BOXC), bx(-bw / 2, bw / 2, -bd / 2, bd / 2, 0.1, 0.2, BOXI)]

    def flap(axis, s, ang, L0):
        if axis == "y":
            q = bx(-L0 / 2, L0 / 2, 0.0, 1.55, -t / 2, t / 2, BOXC)
            return place([q], Matrix.Translation((0, s * (bd / 2 - t / 2), bh)) @ Matrix.Rotation(0 if s > 0 else math.pi, 4, "Z") @ Matrix.Rotation(rad(ang), 4, "X"))
        q = bx(0.0, 1.5, -L0 / 2, L0 / 2, -t / 2, t / 2, BOXC)
        return place([q], Matrix.Translation((s * (bw / 2 - t / 2), 0, bh)) @ Matrix.Rotation(0 if s > 0 else math.pi, 4, "Z") @ Matrix.Rotation(rad(-ang), 4, "Y"))
    o += flap("y", 1, -28, bw) + flap("y", -1, 14, bw) + flap("x", 1, 22, bd) + flap("x", -1, -38, bd)
    o += [letters("FRAGILE", (0.0, bd / 2 + 0.005, 1.55), 1.0, RED, extrude=0.006), words("THIS WAY UP", (0.0, bd / 2 + 0.008, 0.75), 0.36, INK)]
    up = []
    for x in (-1.75, 1.75):
        up += [flat([(-0.09, -0.3), (0.09, -0.3), (0.09, 0.05), (0.24, 0.05), (0.0, 0.36), (-0.24, 0.05), (-0.09, 0.05)], INK, 0.0)]
        place(up[-1:], Matrix.Translation((x, bd / 2 + 0.008, 0.78)) @ Matrix.Rotation(math.pi, 4, "Y"))
    o += up + [bx(-0.35, 0.35, bd / 2, bd / 2 + 0.004, 2.0, bh, F("#D9C08E", 0.4))]
    place(o, m)
    a.part("Box", o, col=[tuple(m @ Vector((0, 0, bh / 2))) + (bw, bd, bh, (0, rad(-4), rad(-20)))], made="wood", on=["Roof0"], spec=["burst", 4.0, 420, [2, 2, 2]])
    # the couch: PIVOT!
    CO, CO2 = F("#C8433A", 0.85), F("#B5382F", 0.85)
    q = [box((5.0, 1.9, 0.75), (0, 0, 0.55), CO, bevel=0.14, segments=2), box((5.0, 0.62, 1.75), (0, -0.78, 1.0), CO2, bevel=0.18, segments=2)] + [box((0.62, 1.96, 1.2), (s * 2.42, 0, 0.75), CO2, bevel=0.2, segments=2) for s in (-1, 1)] + [box((2.1, 1.3, 0.42), (s * 1.06, 0.22, 1.02), CO, bevel=0.14, segments=2) for s in (-1, 1)] + [cyl(0.12, 0.3, (sx * 2.2, sy * 0.7, 0.08), OAK, verts=10, r2=0.09) for sx in (-1, 1) for sy in (-1, 1)] + [box((0.9, 0.3, 0.9), (1.4, -0.28, 1.5), YEL, bevel=0.14, segments=2, rot=(0.3, 0.2, 0.1))]
    mc = m @ Matrix.Translation((0.35, 0.1, 2.35)) @ Matrix.Rotation(rad(14), 4, "Z") @ Matrix.Rotation(rad(-38), 4, "Y")
    place(q, mc)
    a.part("Couch", q, col=[tuple(mc @ Vector((0, 0, 0.8))) + (5.2, 2.0, 1.5, tuple(mc.to_euler()))], made="wood", on=["Box"], spec=["fall", 3.0, 300])
    q = [cyl(0.05, 4.6, (0, 0, 2.3), CHROME, verts=10), lathe_shell([(0.42, 0.0), (0.8, -0.85), (0.77, -0.85), (0.39, 0.0)], L("#FFE2A8", 1.9, "#F3E6C4"), steps=20, at=(0, 0, 4.9)), sphere(0.17, (0, 0, 4.45), L("#FFF2CC", 3.0, "#FFF6DC"), segs=12, rings=8)]
    place(q, m @ Matrix.Translation((-1.5, -1.0, 0.3)) @ Matrix.Rotation(rad(-13), 4, "Y") @ Matrix.Rotation(rad(8), 4, "X"))
    a.part("Lamp", q, made="metal", on=["Box"], ghost=True)
    lp = m @ Matrix.Translation((-1.5, -1.0, 0.3)) @ Matrix.Rotation(rad(-13), 4, "Y") @ Matrix.Rotation(rad(8), 4, "X") @ Vector((0, 0, 4.2))
    a.light(lp.x, lp.y, lp.z, "#FFD9A0", 1.3, 7.0, night=True)
    GR = F("#4E9A55", 0.8)
    q = [sphere(0.42, (0, 0, 1.0), GR, scale=(1, 1, 2.1), segs=14, rings=10), tube([(0.3, 0, 1.0), (0.85, 0, 1.05), (0.95, 0, 1.7)], 0.17, GR, n=10), tube([(-0.3, 0, 1.3), (-0.8, 0, 1.35), (-0.86, 0, 1.9)], 0.15, GR, n=10), sphere(0.1, (0.06, 0, 1.92), F("#F27BA5", 0.7), segs=8, rings=5), sphere(0.17, (0.95, 0, 1.72), GR, segs=10, rings=6), sphere(0.15, (-0.86, 0, 1.92), GR, segs=10, rings=6)]
    place(q, m @ Matrix.Translation((-1.0, 0.9, 1.75)) @ Matrix.Rotation(rad(10), 4, "Y"))
    a.part("Cactus", q, made="wood", on=["Box"], ghost=True)
    for i, (x, y) in enumerate(((2.4, -4.6), (9.0, 3.6), (16.0, 0.4))):
        o = [box((1.9, 1.5, 1.0), (x, y, RT + 0.62), F("#C3C9CC", 0.4, 0.4), bevel=0.04, segments=1), cyl(0.5, 0.06, (x, y, RT + 1.15), DARK, verts=24)] + [bx(x - 0.9, x + 0.9, y + 0.75, y + 0.77, RT + 0.26 + k * 0.14, RT + 0.33 + k * 0.14, DARK) for k in range(6)]
        a.part("Unit%d" % i, o, col=[(x, y, RT + 0.6, 1.9, 1.5, 1.15)], made="metal", on=["Roof%d" % (1 if x < SHOP else 2)], spec=["fall", 3.0, 260])

    # ---- inside: the wall to the workshop, the rooms at the back, the loft on top of them
    def inside(axis, at, u0, u1, holes, name, z1=LO, m=PLAS, thick=0.16, on=None, mat_=BLUE):
        q, c = wall(axis, at, thick, u0, u1, Z0, z1, m, holes)
        h2 = thick / 2
        for s in (-1, 1):
            for u, v in free(u0, u1, [(h_[0], h_[1]) for h_ in holes if h_[2] < 1.0]):
                t0, t1 = sorted((at + s * h2, at + s * (h2 + 0.012)))
                q.append(bx(u, v, t0, t1, Z0, 1.0, NAVY if mat_ is BLUE else GREYP) if axis == "x" else bx(t0, t1, u, v, Z0, 1.0, NAVY if mat_ is BLUE else GREYP))
        for h0, h1, lo, hi in holes:
            if lo <= Z0 + 0.01:
                for p0, p1, r0, r1 in ((h0 - 0.08, h0, lo, hi + 0.08), (h1, h1 + 0.08, lo, hi + 0.08), (h0, h1, hi, hi + 0.08)):
                    q.append(bx(p0, p1, at - h2 - 0.03, at + h2 + 0.03, r0, r1, mat_) if axis == "x" else bx(at - h2 - 0.03, at + h2 + 0.03, p0, p1, r0, r1, mat_))
            else:
                q += frame(axis, at, h0, h1, lo, hi, mat_, w=0.06, deep=thick + 0.06, bars_u=1 if h1 - h0 < 2.5 else 2)
        a.part(name, q, col=c, made="wood" if z1 < 4 else "stone", on=on, spec=["burst", 3.5, 520, [1 if axis == "y" else 4, 4 if axis == "y" else 1, 2]])

    inside("y", SHOP, -D2 + 0.15, BACK, [], "ShopW0", z1=H - 0.02, thick=0.2)
    inside("y", SHOP, BACK, D2 - 0.3, [(-1.25, 0.65, Z0, 2.6), (2.0, 6.2, 1.15, 2.75)], "ShopW1", z1=H - 0.02, thick=0.2)
    inside("x", BACK, -W2 + 0.14, -12.5, [(-13.9, -12.8, Z0, 2.25)], "Wall0")
    inside("x", BACK, -12.5, -5.3, [(-12.1, -11.0, Z0, 2.25), (-10.2, -6.0, 1.1, 2.4)], "Wall1")
    inside("x", BACK, -5.3, 0.5, [(-4.9, -3.8, Z0, 2.25), (-3.0, -0.2, 1.1, 2.4)], "Wall2")
    inside("x", BACK, 0.5, SHOP - 0.1, [(0.9, 2.0, Z0, 2.25)], "Wall3")
    inside("y", -12.5, -D2 + 0.15, BACK, [], "Cross0")
    inside("y", -5.3, -D2 + 0.15, BACK, [], "Cross1")
    inside("y", 0.5, -D2 + 0.15, BACK, [], "Cross2")
    holds = [["Wall0", "Cross0", "Back0", "NorthA"], ["Wall1", "Cross0", "Cross1", "Back1"], ["Wall2", "Cross1", "Cross2", "Back2"], ["Wall3", "Cross2", "ShopW0", "Back3"]]
    for i, (x0, x1) in enumerate(((-W2 + 0.14, -12.5), (-12.5, -5.3), (-5.3, 0.5), (0.5, SHOP - 0.1))):
        o, c = plate(x0, x1, -D2 + 0.14, BACK + 0.12, LO, LT, PLY, under=PLAS)
        o.append(bx(x0, x1, BACK + 0.1, BACK + 0.16, LO - 0.06, LT + 0.02, YEL))
        if i == 3:
            q, k = plate(6.3, x1, BACK + 0.12, -1.4, LO, LT, PLY, under=PLAS)
            o += q + [bx(6.3, x1, -1.42, -1.36, LO - 0.06, LT + 0.02, YEL)]
            c += k
        a.part("Loft%d" % i, o, col=c, made="wood", on=holds[i], spec=["burst", 4.0, 900, [3, 3, 1]])
    # the stairs up to it
    s0, s1, y0, y1 = 2.2, 6.3, BACK + 0.12, -1.42
    n = 14
    o = [beam((s0 - 0.05, y, Z0 + 0.02), (s1, y, LT - 0.14), 0.07, YEL) for y in (y0 + 0.05, y1 - 0.05)] + [bx(s0 + (s1 - s0) * i / n, s0 + (s1 - s0) * (i + 1.15) / n, y0 + 0.06, y1 - 0.06, Z0 + (LT - Z0) * (i + 1) / n - 0.045, Z0 + (LT - Z0) * (i + 1) / n, CEIL) for i in range(n)]
    o += bars([(s0, y1 - 0.03, Z0 + 0.1), (s1, y1 - 0.03, LT)], 0.022, 1.0, YEL, r=0.022, rails=(1.0, 0.5), step=1.3)
    ang = math.atan2(LT - Z0, s1 - s0)
    up = raw([(s0 - 0.25, y0, Z0 - 0.02), (s0 - 0.25, y1, Z0 - 0.02), (s1, y1, LT), (s1, y0, LT)], [(0, 1, 2, 3)], CONC, "Slope", out=False)
    if up.data.polygons[0].normal.z < 0:
        up.data.flip_normals()
    a.part("Stairs", o, col=[((s0 + s1) / 2, (y0 + y1) / 2, (Z0 + LT) / 2 - 0.12, math.hypot(s1 - s0, LT - Z0) - 0.1, y1 - y0, 0.1, (0, -ang, 0)), ((s0 + s1) / 2, y1 - 0.03, (Z0 + LT) / 2 + 0.5, math.hypot(s1 - s0, LT - Z0) - 0.3, 0.05, 0.8, (0, -ang, 0))], made="metal", walk=[up], on=["Loft3"], spec=["burst", 4.0, 240, [4, 1, 2]])
    y = BACK + 0.06
    for i, (x0, x1) in enumerate(((-W2 + 0.2, -12.5), (-12.5, -5.3), (-5.3, 0.5), (0.5, 6.25))):
        a.part("Rail%d" % i, bars([(x0 + 0.03, y, LT), (x1 - 0.03, y, LT)], 0.022, 1.0, YEL, r=0.024, rails=(1.0, 0.52), step=1.45), col=[((x0 + x1) / 2, y, LT + 0.5, x1 - x0, 0.06, 1.0)], made="metal", on=["Loft%d" % i], spec=["burst", 3.0, 40, [3, 1, 1]])
    a.part("Rail4", bars([(6.3, -1.45, LT), (7.32, -1.45, LT)], 0.022, 1.0, YEL, r=0.024, rails=(1.0, 0.52), step=1.0), col=[(6.81, -1.45, LT + 0.5, 1.02, 0.06, 1.0)], made="metal", on=["Loft3"], spec=["burst", 3.0, 20, [2, 1, 1]])

    # what's written on the rooms
    for n, x, s in (("Wall0", -13.35, "LOCKERS"), ("Wall1", -11.55, "BREAKS"), ("Wall2", -4.35, "DISPATCH"), ("Wall3", 1.45, "STORES")):
        a.part("Word" + n[-1], [box((1.24, 0.03, 0.3), (x, BACK + 0.13, 2.54), BLUE, bevel=0.01, segments=1), words(s, (x, BACK + 0.15, 2.54), 0.2, WHITE)], made="metal", on=[n], ghost=True)
    # Dot's in. Dot's always in
    x0, x1 = -3.0, -0.2
    o = [bx(x0 + 0.08, x1 - 0.08, BACK - 0.035, BACK - 0.02, 1.18 + i * 0.075, 1.18 + i * 0.075 + 0.055, F("#E8E2D0", 0.8)) for i in range(16)] + [bx(x0 + 0.05, x1 - 0.05, BACK - 0.05, BACK, 2.34, 2.4, F("#E8E2D0", 0.8))]
    o += [box((0.62, 0.02, 0.4), (-4.35 + 0.95, BACK + 0.1, 1.62), PAPER, bevel=0.0, rot=(0, 0.04, 0)), words("DOT IS BUSY.", (-3.4, BACK + 0.113, 1.71), 0.075, INK), words("USE THE RADIO.", (-3.4, BACK + 0.113, 1.6), 0.062, INK), words("NO BREADCRUMBS!", (-3.4, BACK + 0.113, 1.5), 0.055, RED)]
    a.part("Blinds", o, made="wood", on=["Wall2"], ghost=True)
    # how it's going
    x = 4.9
    o = [box((2.3, 0.04, 1.02), (x - 0.9, BACK + 0.13, 2.02), WHITE, bevel=0.015, segments=1), box((2.4, 0.03, 1.12), (x - 0.9, BACK + 0.115, 2.02), GREYP, bevel=0.015, segments=1)] if False else []
    o = [bx(-10.4, -6.0, BACK + 0.09, BACK + 0.13, 2.46, 2.94, INK), words("DAYS WITHOUT BREAKING ANYTHING:", (-7.75 + 0.3, BACK + 0.137, 2.7), 0.18, WHITE), words("0", (-9.9, BACK + 0.137, 2.7), 0.42, L("#FF5A3A", 2.0, "#FF6A4A"))]
    a.part("Days", o, made="metal", on=["Wall1"], ghost=True)

    # ---- posts and pipes between the bays
    for i, j in enumerate((2, 4)):
        x = SHOP - 4.2 * j
        o = [bx(x - 0.1, x + 0.1, 0.85, 1.05, Z0, H - 0.36, GREYP), bx(x - 0.18, x + 0.18, 0.77, 1.13, Z0, Z0 + 0.04, GREYP)] + hazard((x, 1.052, 0.85), (0, 1), 0.2, 1.1, 0.24) + hazard((x, 0.848, 0.85), (0, -1), 0.2, 1.1, 0.24) + hazard((x + 0.102, 0.95, 0.85), (1, 0), 0.2, 1.1, 0.24) + hazard((x - 0.102, 0.95, 0.85), (-1, 0), 0.2, 1.1, 0.24)
        a.part("Post%d" % i, o, col=[(x, 0.95, H / 2, 0.22, 0.22, H - 0.4)], made="metal", spec=["shove", 7.0, 160])
    for k, x in enumerate(BAYS):
        a.part("Stop%d" % k, [bx(x - 0.85, x + 0.85, 1.22, 1.38, Z0, Z0 + 0.09, RUB, bevel=0.02), bx(x - 0.7, x - 0.4, 1.21, 1.39, Z0 + 0.01, Z0 + 0.093, YEL), bx(x + 0.4, x + 0.7, 1.21, 1.39, Z0 + 0.01, Z0 + 0.093, YEL)], made="wood", ghost=True, fixed=True)
    o = [cyl(0.24, 24.6, (-5.15, -0.6, H - 0.75), F("#C7CED2", 0.35, 0.6), rot=(0, R90, 0), verts=20)] + [torus(0.245, 0.02, (-17.0 + i * 2.05, -0.6, H - 0.75), GREYP, rot=(0, R90, 0)) for i in range(12)] + [bx(-16.0 + i * 4.1 - 0.02, -16.0 + i * 4.1 + 0.02, -0.62, -0.58, H - 0.52, H, STEEL) for i in range(6)] + [bx(-14.6 + i * 4.1, -13.9 + i * 4.1, -0.76, -0.44, H - 1.0, H - 0.97, DARK) for i in range(6)]
    a.part("Duct", o, col=[(-5.15, -0.6, H - 0.75, 24.6, 0.5, 0.5)], made="metal", on=["Roof0", "Roof1"], spec=["burst", 3.0, 160, [7, 1, 1]])
    # lamps like soup plates
    shade = [(0.05, 0.16), (0.09, 0.12), (0.34, -0.06), (0.36, -0.1), (0.33, -0.1), (0.07, 0.08), (0.05, 0.16)]
    for i, x in enumerate((-15.6, -11.4, -7.2, -3.0, 1.2, 5.4)):
        z = 4.35
        o = [lathe_shell(shade[:-1], F("#2C5FB4", 0.4), steps=22, at=(x, 4.0, z)), sphere(0.12, (x, 4.0, z - 0.03), LAMP, segs=12, rings=8), cyl(0.012, H - z - 0.14, (x, 4.0, (H + z + 0.14) / 2), DARK, verts=5)]
        a.part("Plate%d" % i, o, made="glass", on=["Roof%d" % (0 if x < -5.1 else 1)], ghost=True)
        if i % 2 == 0:
            a.light(x + 2.1, 3.8, 3.95, "#FFE9C8", 1.25, 8.5)

    # ---- the locker room: where muscles are supposed to come from
    x = -W2 + 0.145
    o = [bx(x, x + 0.03, -7.6, -5.2, 2.56, 2.9, YEL), words("LIFT WITH YOUR LEGS", (x + 0.034, -6.4, 2.73), 0.19, INK, face=(1, 0))]
    a.part("Legs", o, made="wood", on=["NorthA"], ghost=True)
    o = [bx(-14.35, -14.27, -7.84, -5.75, Z0 + 0.12, 2.1, F("#C9DCE4", 0.6)), bx(-14.35, -14.27, -5.75, -5.7, Z0, 2.12, GREYP), bx(-13.45, -12.6, -5.76, -5.68, Z0 + 0.12, 2.1, F("#C9DCE4", 0.6)), bx(-13.5, -13.42, -5.78, -5.66, Z0, 2.12, GREYP), bx(-14.35, -12.6, -5.76, -5.68, 2.04, 2.12, GREYP)]
    a.part("Stall", o, col=[(-14.31, -6.8, 1.08, 0.08, 2.1, 2.0), (-13.02, -5.72, 1.08, 0.85, 0.08, 2.0)], made="wood", spec=["burst", 2.5, 60, [2, 3, 2]])
    a.spot("toilet", -13.45, -7.25, Z0, face=(0, 1))
    a.spot("basin", -15.1, -7.45, Z0, face=(0, 1))
    for i in range(2):
        a.spot("lockers", -17.45, -4.75 + i * 1.36, Z0, face=(1, 0))
    a.spot("weights", -16.3, -6.4, Z0, face=(1, 0))
    a.spot("treadmill", -15.6, -4.1, Z0, face=(0, -1))
    a.spot("dumbbells", -17.3, -7.1, Z0, face=(1, 0))

    # ---- the break room: a couch that must not be delivered
    x0 = -8.95
    o = [box((1.5, 0.03, 0.5), (x0, -D2 + 0.15, 2.76), WHITE, bevel=0.01, segments=1)] if False else []
    o = [box((0.9, 0.03, 0.24), (-12.1 + 0.0, -7.0, 2.1), WHITE, bevel=0.0)] if False else []
    x = -5.3 - 0.095
    for i, (tt, sub) in enumerate((("JAN", "THE TRUCK"), ("FEB", "THE TRUCK"), ("MAR", "THE TAPE"), ("APR", "THE TRUCK"))):
        y = -3.5 - i * 0.66
        o += [box((0.03, 0.52, 0.62), (x, y, 1.95), OAK, bevel=0.01, segments=1), bx(x - 0.022, x - 0.016, y - 0.21, y + 0.21, 1.76, 2.2, F(["#F2D9A8", "#D9E6F2", "#F2D9DE", "#DCEBD8"][i], 0.8)), words(tt + ": " + sub, (x - 0.024, y, 1.705), 0.05, INK, face=(-1, 0))]
        if i == 2:
            o += [place([torus(0.12, 0.035, (0, 0, 0), F("#D9C08E", 0.5), rot=(R90, 0, 0))], Matrix.Translation((x - 0.04, y, 1.98)) @ Matrix.Rotation(R90, 4, "Z"))[0]]
        else:
            u = place([flat([(-0.16, -0.08), (0.05, -0.08), (0.05, 0.1), (-0.16, 0.1)], WHITE, 0.0), flat([(0.06, -0.08), (0.16, -0.08), (0.16, 0.0), (0.12, 0.05), (0.06, 0.05)], BLUE, 0.0), disc(-0.09, -0.09, 0.04, INK, 0.003, 10), disc(0.1, -0.09, 0.04, INK, 0.003, 10), flat([(-0.16, 0.0), (0.05, 0.0), (0.05, 0.03), (-0.16, 0.03)], RED, 0.003)], Matrix.Translation((x - 0.026, y, 1.98)) @ Matrix.Rotation(R90, 4, "Z"))
            o += u
    o += [words("EMPLOYEE OF THE MONTH", (x - 0.012, -4.5, 2.4), 0.17, NAVY, face=(-1, 0))]
    a.part("Heroes", o, made="wood", on=["Cross1"], ghost=True)
    # darts: at what they can't stand any more
    x = -12.5 + 0.09
    y = -6.2
    o = [cyl(0.3, 0.04, (x + 0.02, y, 1.75), INK, rot=(0, R90, 0), verts=28)] + [cyl(r, 0.01, (x + 0.043 + 0.002 * i, y, 1.75), m_, rot=(0, R90, 0), verts=28) for i, (r, m_) in enumerate(((0.25, PAPER), (0.17, RED), (0.1, PAPER), (0.04, F("#3C9A5B", 0.6))))]
    o += place([q for q in _couch(0.75)], Matrix.Translation((x + 0.055, y, 1.77)) @ Matrix.Rotation(-R90, 4, "Z"))
    for dy, dz in ((0.03, 0.02), (-0.08, 0.05), (0.42, 0.3), (0.47, -0.22)):
        o += [cyl(0.006, 0.14, (x + 0.1, y + dy, 1.75 + dz), STEEL, rot=(0, R90, 0), verts=5), place([flat([(-0.03, 0), (0, 0.03), (0.03, 0), (0, -0.03)], YEL, 0.0)], Matrix.Translation((x + 0.17, y + dy, 1.75 + dz)) @ Matrix.Rotation(-R90, 4, "Z"))[0]]
    a.part("Darts", o, made="wood", on=["Cross0"], ghost=True)
    # a shelf for the prizes (depot.gd puts one up for every trophy)
    o = [bx(-11.0, -6.9, -D2 + 0.14, -D2 + 0.42, z, z + 0.035, OAK) for z in (2.62,)] + [bx(xx - 0.02, xx + 0.02, -D2 + 0.14, -D2 + 0.38, 2.5, 2.62, GREYP) for xx in (-10.6, -8.95, -7.3)]
    a.part("PrizeShelf", o, col=[(-8.95, -D2 + 0.28, 2.64, 4.1, 0.28, 0.05)], made="wood", on=["Back1"], spec=["burst", 2.0, 12, [3, 1, 1]])
    a.spot("prizes", -6.98, -D2 + 0.28, 2.655, face=(0, 1))
    a.spot("couch", -10.7, -6.95, Z0, face=(0, 1))
    a.spot("sleeper", -10.7, -6.9, Z0, face=(1, 0))
    a.spot("tv", -9.7, -3.1, Z0, face=(0, -1))
    a.spot("table", -7.2, -4.6, Z0, face=(0, 1))
    a.spot("kitchen", -6.95, -7.4, Z0, face=(0, 1))
    a.spot("fridge", -5.75, -7.4, Z0, face=(0, 1))
    a.spot("eater", -7.2, -5.35, Z0, face=(0, 1))
    a.spot("darter", -10.4, -6.2 + 1.55, Z0, face=(-1, -0.55))
    o = [box((1.0, 0.02, 0.26), (-10.7, -D2 + 0.16, 1.72 - 0.75), PAPER, bevel=0.0)] if False else [box((0.9, 0.02, 0.3), (-11.7, -D2 + 0.15, 1.72), YEL, bevel=0.0, rot=(0, 0.05, 0)), words("DO NOT DELIVER", (-11.7, -D2 + 0.165, 1.76), 0.095, INK), words("THIS COUCH", (-11.7, -D2 + 0.165, 1.65), 0.07, INK)]
    a.part("Mine", o, made="wood", on=["Back1"], ghost=True)

    # ---- dispatch: whoever Dot is, there's a perch
    x, y = -2.3, -5.9
    o = [bx(x - 1.15, x + 1.15, y - 0.38, y + 0.38, Z0 + 0.72, Z0 + 0.77, OAK)] + [bx(x + s * 1.05 - 0.05, x + s * 1.05 + 0.05, y - 0.34, y + 0.34, Z0, Z0 + 0.72, NAVY) for s in (-1, 1)] + [bx(x - 1.1, x + 1.1, y + 0.3, y + 0.34, Z0 + 0.12, Z0 + 0.72, NAVY)]
    # (the radio: more buttons than anybody's ever needed)
    o += [box((0.95, 0.34, 0.34), (x - 0.35, y + 0.12, Z0 + 0.94), F("#3A424B", 0.5), bevel=0.02, segments=1), cyl(0.07, 0.02, (x - 0.66, y - 0.055, Z0 + 1.0), F("#F0E7CC", 0.6), rot=(R90, 0, 0), verts=16), quad((x - 0.12, y - 0.053, Z0 + 0.95), (x - 0.5, y - 0.053, Z0 + 0.95), (x - 0.5, y - 0.053, Z0 + 1.06), (x - 0.12, y - 0.053, Z0 + 1.06), L("#6FE0A0", 1.4, "#58B886"))]
    cols = ("#FF5A4A", "#FFD23F", "#58D69A", "#7FC4FF")
    for i in range(18):
        o.append(box((0.03, 0.015, 0.022), (x - 0.72 + (i % 9) * 0.052, y - 0.055, Z0 + 0.82 + (i // 9) * 0.045), L(cols[(i * 7 + i // 9) % 4], 2.2, cols[(i * 7 + i // 9) % 4]), bevel=0.0))
    o += [cyl(0.06, 0.02, (x + 0.3, y - 0.1, Z0 + 0.78), DARK, verts=14), tube([(x + 0.3, y - 0.1, Z0 + 0.78), (x + 0.3, y - 0.12, Z0 + 0.98), (x + 0.26, y - 0.2, Z0 + 1.08)], 0.01, CHROME, n=6), sphere(0.03, (x + 0.25, y - 0.22, Z0 + 1.09), DARK, segs=10, rings=6)]
    o += [box((0.3, 0.42, 0.01), (x + 0.75, y - 0.05, Z0 + 0.776), PAPER, bevel=0.0, rot=(0, 0, 0.2))] + [box((0.22, 0.3, 0.012), (x + 0.6, y + 0.12, Z0 + 0.786), F("#F2D9A8", 0.9), bevel=0.0, rot=(0, 0, -0.3))]
    # (a mug, and what's eaten here)
    o += [cyl(0.045, 0.1, (x + 0.98, y + 0.16, Z0 + 0.82), YEL, verts=14)] + [sphere(0.009, (x + 0.02 + rnd.uniform(-0.28, 0.3), y - 0.2 + rnd.uniform(-0.1, 0.12), Z0 + 0.777), F("#3A3229", 0.8), scale=(1, 1.9, 0.6), segs=5, rings=3, rot=(0, 0, rnd.uniform(0, 3))) for _ in range(26)]
    a.part("Console", o, col=[(x, y, Z0 + 0.4, 2.3, 0.76, 0.8), (x - 0.35, y + 0.12, Z0 + 0.95, 0.95, 0.34, 0.34)], made="wood", spec=["burst", 3.0, 160, [4, 1, 2]])
    px, py = x + 0.1, y - 0.95
    o = [cyl(0.24, 0.04, (px, py, Z0 + 0.02), DARK, verts=18), cyl(0.018, 1.2, (px, py, Z0 + 0.62), OAK, verts=8), cyl(0.02, 0.56, (px, py, Z0 + 1.22), OAK, rot=(0, R90, 0), verts=8), tube([(px + 0.17, py, Z0 + 1.2), (px + 0.17, py - 0.02, Z0 + 1.36), (px + 0.1, py, Z0 + 1.42), (px + 0.03, py + 0.02, Z0 + 1.36), (px + 0.03, py, Z0 + 1.2)], 0.008, DARK, n=6), sphere(0.03, (px + 0.17, py, Z0 + 1.28), RED, segs=8, rings=6), sphere(0.03, (px + 0.03, py, Z0 + 1.28), RED, segs=8, rings=6)]
    for i in range(5):
        o.append(raw([(px - 0.2 + i * 0.09, py + 0.1 * math.sin(i * 2.1), Z0 + 0.045), (px - 0.17 + i * 0.09, py + 0.1 * math.sin(i * 2.1) + 0.02, Z0 + 0.05), (px - 0.1 + i * 0.09, py + 0.1 * math.sin(i * 2.1) + 0.14, Z0 + 0.052), (px - 0.16 + i * 0.09, py + 0.1 * math.sin(i * 2.1) + 0.12, Z0 + 0.047)], [(0, 1, 2, 3)], F("#AEB9C4", 0.9, thin=True), "Feather", out=False))
    a.part("Perch", o, col=[(px, py, Z0 + 0.65, 0.3, 0.3, 1.3)], made="wood", spec=["shove", 1.5, 6])
    o = [box((0.42, 0.26, 0.56), (-0.2, -7.2, Z0 + 0.28), F("#D9C79C", 0.95), bevel=0.06, segments=2), words("SEEDS", (-0.415, -7.2, Z0 + 0.34), 0.1, INK, face=(-1, 0)), words("10 KG", (-0.415, -7.2, Z0 + 0.2), 0.06, INK, face=(-1, 0)), box((0.42, 0.26, 0.5), (-0.18, -6.8, Z0 + 0.25), F("#C9B78C", 0.95), bevel=0.06, segments=2, rot=(0, 0.1, 0.1))]
    a.part("Seeds", o, col=[(-0.2, -7.0, Z0 + 0.28, 0.44, 0.68, 0.56)], made="wood", spec=["burst", 2.0, 20, [1, 2, 1]])
    # the map of everywhere, with pins in it where something was dropped
    x = -5.3 + 0.09
    o = [box((0.03, 3.1, 2.0), (x + 0.015, -5.2, 1.75), OAK, bevel=0.01, segments=1)]
    q = [flat([(-1.48, -0.94), (1.48, -0.94), (1.48, 0.94), (-1.48, 0.94)], F("#8CC4E0", 0.8), 0.0)]
    land = [(-1000, 130, 720, 620, "#9CC078", 1), (58, 105, 285, 285, "#C9C4B2", 2), (690, 105, 125, 125, "#C9B08A", 3), (68, 900, 330, 240, "#A9C48A", 4), (-260, -760, 300, 270, "#F0DFA6", 5), (770, -690, 330, 330, "#F2F6F8", 6), (860, 850, 340, 320, "#8A7F78", 7)]

    def on_map(wx, wz):
        return ((wx + 250) * 0.00094, -(wz - 40) * 0.00076)
    for wx, wz, rx, rz, col, sd in land:
        u, v = on_map(wx, wz)
        q.append(flat(blob(u, v, rx * 0.00094, rz * 0.00076, sd, 20, 0.2), F(col, 0.85), 0.003))
    pins = [(-140, 91), (0, 2), (190, 250), (-592, 60), (-1070, 190), (740, -546), (900, 800), (100, 850), (-204, -700), (700, 100), (-300, -900), (-850, 365), (640, -320), (330, 500)]
    last = None
    for i, (wx, wz) in enumerate(pins):
        u, v = on_map(wx, wz)
        q.append(cyl(0.014, 0.03, (u, 0.02, v), RED if i % 3 else YEL, rot=(R90, 0, 0), verts=8))
        if last and i % 4:
            q.append(beam((last[0], 0.028, last[1]), (u, 0.028, v), 0.005, RED))
        last = (u, v)
    q += [words("WHERE WE DROPPED IT", (0.0, 0.006, 0.84), 0.12, INK)]
    o += place(q, Matrix.Translation((x + 0.034, -5.2, 1.75)) @ Matrix.Rotation(-R90, 4, "Z"))
    a.part("Map", o, made="wood", on=["Cross1"], ghost=True)
    a.spot("chair", -2.9, -6.9, Z0, face=(0, 1))
    a.spot("cabinet", 0.1, -4.1, Z0, face=(-1, 0))
    a.spot("cabinet", 0.1, -4.75, Z0, face=(-1, 0))
    a.spot("plant", -4.9, -7.4, Z0, face=(0, 1))

    # ---- the stores: what nobody's asked for since
    for i in range(2):
        a.spot("shelf", 7.0, -3.6 - i * 2.3, Z0, face=(-1, 0))
    a.spot("rack", 2.6, -7.2, Z0, face=(0, 1))
    a.spot("heap", 3.2, -4.4, Z0, face=(0, 1))
    a.spot("lost", 0.95, -5.4, Z0, face=(1, 0))
    o = [bx(0.59, 0.61, -7.2, -4.2, 2.35, 2.85, BLUE), words("LOST & NOT LOOKED FOR", (0.614, -5.7, 2.6), 0.21, WHITE, face=(1, 0))]
    a.part("LostSign", o, made="wood", on=["Cross2"], ghost=True)

    # ---- upstairs: more of it
    a.spot("loft", -15.6, -5.6, LT, face=(0, 1))
    a.spot("loft", -11.2, -6.2, LT, face=(0, 1))
    a.spot("loft", -8.2, -5.4, LT, face=(0, 1))
    a.spot("loft", -3.6, -6.3, LT, face=(0, 1))
    a.spot("loft", 2.2, -6.0, LT, face=(0, 1))
    a.spot("mannequin", -1.0, -3.4, LT, face=(0, 1))

    # ---- the workshop
    cx, cy = 12.8, 3.2
    o = [cyl(3.0, 0.012, (cx, cy, Z0 + 0.003), T("metal", 1.6, "#9AA3A9", rough=0.6, grime=0.5), verts=56), ring(3.0, 3.14, Z0, Z0 + 0.012, DARK, n=56)]
    place(o[-1:], Matrix.Translation((cx, cy, 0)))
    for i in range(28):
        w0 = i / 28 * 360
        q = ring(2.78, 2.94, Z0 + 0.009, Z0 + 0.0115, YEL if i % 2 else INK, a0=w0, a1=w0 + 360 / 28, n=2)
        o += place([q], Matrix.Translation((cx, cy, 0)))
    o += lying([words("DON'T LOOK DOWN", (0, 0, 0), 0.3, YEL)], (cx, cy + 3.7, Z0 + 0.005))
    a.part("Table", o, col=None, fixed=True)
    # light in cells, as in the magazines
    r = 1.16
    seen, o = set(), []
    for qx, qy in ((0, 0), (1, 0), (-1, 0), (0, 1), (0, -1), (1, -1), (-1, 1)):
        hx, hy = r * math.sqrt(3) * (qx + qy / 2.0), r * 1.5 * qy
        c_ = [(hx + r * math.cos(rad(30 + 60 * i)), hy + r * math.sin(rad(30 + 60 * i))) for i in range(6)]
        for i in range(6):
            p0, p1 = c_[i], c_[(i + 1) % 6]
            key = (round((p0[0] + p1[0]) * 50), round((p0[1] + p1[1]) * 50))
            if key in seen or abs((p0[1] + p1[1]) / 2) > 2.9:
                continue
            seen.add(key)
            o.append(beam((cx + p0[0], cy - 0.1 + p0[1], 4.9), (cx + p1[0], cy - 0.1 + p1[1], 4.9), 0.055, COOL))
    o += [bx(cx + dx - 0.012, cx + dx + 0.012, cy + dy - 0.012, cy + dy + 0.012, 4.92, H, STEEL) for dx in (-2.0, 2.0) for dy in (-1.75, 1.75)]
    a.part("Comb", o, col=None, made="glass", on=["Roof2"], ghost=True)
    a.light(cx, cy, 4.3, "#EEF5FF", 2.4, 9.5)
    a.light(12.8, -4.8, 4.0, "#FFEBCB", 1.5, 8.0)
    # the bench along the back, and what hangs over it
    x0, x1, y0 = 9.0, 14.0, -D2 + 0.16
    o = [bx(x0, x1, y0, y0 + 0.78, Z0 + 0.86, Z0 + 0.93, OAK), bx(x0, x1, y0, y0 + 0.7, Z0 + 0.14, Z0 + 0.18, GREYP)] + [bx(x - 0.05, x + 0.05, yy, yy + 0.08, Z0, Z0 + 0.86, GREYP) for x in (x0 + 0.06, (x0 + x1) / 2, x1 - 0.06) for yy in (y0 + 0.02, y0 + 0.66)]
    for i in range(3):
        o += [bx(x0 + 0.25, x0 + 1.05, y0 + 0.04, y0 + 0.74, Z0 + 0.22 + i * 0.21, Z0 + 0.41 + i * 0.21, TOOLB), bx(x0 + 0.45, x0 + 0.85, y0 + 0.74, y0 + 0.765, Z0 + 0.32 + i * 0.21, Z0 + 0.345 + i * 0.21, CHROME)]
    # (a vice, a thing with curves on it, a mug, half a carburettor)
    o += [box((0.2, 0.3, 0.12), (13.55, y0 + 0.62, Z0 + 0.99), BLUE, bevel=0.02, segments=1), box((0.2, 0.05, 0.12), (13.55, y0 + 0.82, Z0 + 1.02), BLUE, bevel=0.01, segments=1), cyl(0.012, 0.3, (13.55, y0 + 0.92, Z0 + 0.98), CHROME, rot=(0, R90, 0), verts=6)]
    o += place([box((0.62, 0.03, 0.42), (0, 0, 0.21), DARK, bevel=0.012, segments=1), quad((0.28, 0.018, 0.03), (-0.28, 0.018, 0.03), (-0.28, 0.018, 0.39), (0.28, 0.018, 0.39), L("#17324A", 0.8, "#20425E"))] + [beam((0.25 - i * 0.05, 0.022, 0.08 + 0.24 * (i / 10.0) ** (0.6 if g else 1.5)), (0.2 - i * 0.05, 0.022, 0.08 + 0.24 * ((i + 1) / 10.0) ** (0.6 if g else 1.5)), 0.007, L("#7FE0A8" if g else "#FFD23F", 2.4)) for g in (0, 1) for i in range(10)], Matrix.Translation((11.6, y0 + 0.3, Z0 + 0.95)) @ Matrix.Rotation(rad(12), 4, "X"))
    o += [box((0.6, 0.24, 0.02), (11.6, y0 + 0.58, Z0 + 0.94), DARK, bevel=0.0), cyl(0.05, 0.11, (12.35, y0 + 0.5, Z0 + 0.985), WHITE, verts=14), cyl(0.11, 0.12, (10.5, y0 + 0.42, Z0 + 0.99), F("#B9AF9C", 0.35, 0.8), verts=14), cyl(0.07, 0.2, (10.62, y0 + 0.36, Z0 + 1.03), F("#B9AF9C", 0.35, 0.8), rot=(0, R90, 0), verts=12)]
    a.part("Bench", o, col=[((x0 + x1) / 2, y0 + 0.39, Z0 + 0.47, x1 - x0, 0.78, 0.94)], made="wood", spec=["burst", 3.5, 220, [5, 1, 2]])
    o = [bx(x0, x1, y0 - 0.005, y0 + 0.03, 1.35, 3.1, F("#39424C", 0.7)), bx(x0 - 0.05, x1 + 0.05, y0 - 0.005, y0 + 0.05, 1.3, 1.36, RED), bx(x0 - 0.05, x1 + 0.05, y0 - 0.005, y0 + 0.05, 3.09, 3.15, RED)]
    tools = []

    def spanner(u, v, s, mm=CHROME):
        k = [(-0.022, -0.2), (0.022, -0.2), (0.018, 0.16), (0.055, 0.2), (0.06, 0.27), (0.022, 0.24), (0.0, 0.215), (-0.022, 0.24), (-0.06, 0.27), (-0.055, 0.2), (-0.018, 0.16)]
        return [prism([(u + p * s, v + q_ * s) for p, q_ in k], "y", 0.0, 0.018, mm)]
    for i in range(7):
        tools += spanner(2.15 - i * 0.17, 0.42 - i * 0.02, 1.25 - i * 0.12)
    for i in range(3):
        u = 0.75 - i * 0.34
        tools += [cyl(0.018, 0.42, (u, 0.02, 0.25), OAK, verts=8), box((0.2 - i * 0.03, 0.05, 0.08), (u, 0.02, 0.5), [GREYP, RED, RUB][i], bevel=0.012, segments=1)]
    for i in range(6):
        u = -0.35 - i * 0.12
        tools += [cyl(0.02, 0.13, (u, 0.02, 0.52), [YEL, RED, BLUE][i % 3], verts=8), cyl(0.007, 0.2, (u, 0.02, 0.36), CHROME, verts=5)]
    tools += [prism([(-1.35, 0.55), (-1.35, 0.42), (-2.2, 0.38), (-2.22, 0.5)], "y", 0.0, 0.012, CHROME), box((0.2, 0.04, 0.2), (-1.26, 0.02, 0.48), OAK, bevel=0.02, segments=1)]
    tools += [torus(0.2, 0.03, (2.0, 0.03, -0.45), F("#E0A21C", 0.6), rot=(R90, 0, 0)), torus(0.19, 0.03, (2.0, 0.06, -0.45), F("#E0A21C", 0.6), rot=(R90, 0, 0))]
    # (white outlines of what ought to hang there)
    for u, w, h_, s in ((1.35, 0.5, 0.36, "10 MM (GONE)"), (0.55, 0.62, 0.36, "PATIENCE"), (-0.4, 0.62, 0.36, "WARRANTY")):
        tools += [bx(u - w / 2, u + w / 2, 0.0, 0.004, -0.45 + dz - 0.006, -0.45 + dz + 0.006, WHITE) for dz in (-h_ / 2, h_ / 2)] + [bx(u + dx - 0.006, u + dx + 0.006, 0.0, 0.004, -0.45 - h_ / 2, -0.45 + h_ / 2, WHITE) for dx in (-w / 2, w / 2)] + [words(s, (u, 0.006, -0.45), 0.075, WHITE)]
    tools += [words("IT'S NOT STOLEN, IT'S PRE-ENJOYED", (-1.62 + 1.6 - 0.0, 0.006, -0.78), 0.12, YEL)]
    o += place(tools, Matrix.Translation(((x0 + x1) / 2, y0 + 0.032, 2.25)))
    a.part("Tools", o, col=None, made="metal", on=["Back4", "Back5"], ghost=True)
    # every colour they sell
    x0, x1 = 14.6, 17.6
    cans = ["#D83A34", "#E8622E", "#F2B21C", "#FFE14A", "#8CC63E", "#3C9A5B", "#1F6F5C", "#36B5B0", "#4FA3E0", "#2E6FD8", "#1D3C70", "#7A4FC0", "#E86FA8", "#F6C8D6", "#8A4B2F", "#C79A62", "#F4F1E8", "#C9CED2", "#7E878F", "#2A2E34", "#D9B84A", "#B8733E", "#7FC8A9", "#B02A48"]
    o = [bx(x, x + 0.05, y0, y0 + 0.46, Z0, Z0 + 2.2, GREYP) for x in (x0, (x0 + x1) / 2 - 0.025, x1 - 0.05)] + [bx(x0, x1, y0, y0 + 0.46, Z0 + z, Z0 + z + 0.035, CEIL) for z in (0.12, 0.72, 1.32, 1.92)]
    for i, col in enumerate(cans):
        x = x0 + 0.24 + (i % 8) * 0.36
        z = Z0 + (0.155, 0.755, 1.355)[i // 8]
        o += [cyl(0.135, 0.27, (x, y0 + 0.24, z + 0.135), F("#C9CED2", 0.35, 0.7), verts=16), cyl(0.137, 0.13, (x, y0 + 0.24, z + 0.13), F(col, 0.4), verts=16), cyl(0.115, 0.012, (x, y0 + 0.24, z + 0.277), F(col, 0.4), verts=16)]
    a.part("Paints", o, col=[((x0 + x1) / 2, y0 + 0.23, Z0 + 1.1, x1 - x0, 0.46, 2.2)], made="metal", spec=["burst", 3.0, 160, [4, 1, 3]])
    # what's missed the cars
    o = []
    for i in range(16):
        p = blob(rnd.uniform(14.4, 17.5), rnd.uniform(-7.0, -4.2), rnd.uniform(0.06, 0.34), rnd.uniform(0.06, 0.3), 100 + i, 14, 0.5)
        o.append(raw([(u, v, Z0 + 0.003 + 0.0006 * i) for u, v in p], [tuple(range(len(p)))], F(cans[(i * 5) % 24], 0.4), "Splash", out=False))
    a.part("Splashes", o, col=None, fixed=True)
    # rims on hooks, tyres in a rack
    for i, k in enumerate(("five", "multi", "star", "deep", "web", "plain")):
        a.part("Rim%d" % i, rim((W2 - 0.24, 6.6 - i * 0.92, 2.55), 0.36, k), col=[(W2 - 0.24, 6.6 - i * 0.92, 2.55, 0.14, 0.72, 0.72)], made="metal", on=["SouthB" if i < 7 else "SouthA"], spec=["fall", 1.6, 9])
    o, c = [], [(W2 - 0.48, 3.2, Z0 + 0.95, 0.66, 5.0, 1.9)]
    for y in (0.75, 3.2, 5.65):
        o += [bx(W2 - 0.8, W2 - 0.74, y - 0.03, y + 0.03, Z0, Z0 + 1.9, GREYP), bx(W2 - 0.22, W2 - 0.16, y - 0.03, y + 0.03, Z0, Z0 + 1.9, GREYP)]
    for z in (0.2, 1.05, 1.86):
        o += [bx(W2 - 0.8, W2 - 0.74, 0.72, 5.68, Z0 + z, Z0 + z + 0.05, GREYP), bx(W2 - 0.22, W2 - 0.16, 0.72, 5.68, Z0 + z, Z0 + z + 0.05, GREYP)]
    for lv in range(2):
        y = 1.0
        while y < 5.45:
            w = rnd.uniform(0.2, 0.3)
            r = rnd.uniform(0.3, 0.36)
            o.append(tyre((W2 - 0.48, y + w / 2, Z0 + (0.2, 1.05)[lv] + r + 0.02), r, w))
            y += w + rnd.choice((0.03, 0.03, 0.03, 0.4))
    a.part("Tyres", o, col=c, made="metal", spec=["burst", 3.5, 200, [1, 5, 2]])
    # an engine on a string
    x, y = 9.1, -3.6
    HY = F("#F2B21C", 0.45)
    o = [bx(x - 0.55 + s * 0.0, x + 1.05, y + s * 0.42 - 0.05, y + s * 0.42 + 0.05, Z0 + 0.06, Z0 + 0.16, HY) for s in (-1, 1)] + [bx(x - 0.6, x - 0.48, y - 0.5, y + 0.5, Z0 + 0.06, Z0 + 0.18, HY), bx(x - 0.6, x - 0.46, y - 0.07, y + 0.07, Z0 + 0.1, Z0 + 1.9, HY), beam((x - 0.53, y, Z0 + 1.85), (x + 0.95, y, Z0 + 2.25), 0.12, HY), beam((x - 0.47, y, Z0 + 0.9), (x + 0.2, y, Z0 + 2.0), 0.07, CHROME)] + [cyl(0.05, 0.06, (px_, y + s * 0.42, Z0 + 0.05), RUB, rot=(R90, 0, 0), verts=10) for s in (-1, 1) for px_ in (x - 0.5, x + 0.98)]
    ez = Z0 + 1.02
    o += [cyl(0.012, 0.75, (x + 0.9, y, Z0 + 1.86), CHROME, verts=5), box((0.56, 0.44, 0.4), (x + 0.9, y, ez), F("#7C848B", 0.4, 0.8), bevel=0.03, segments=1), box((0.5, 0.18, 0.12), (x + 0.9, y - 0.2, ez + 0.28), RED, bevel=0.03, segments=1, rot=(0.6, 0, 0)), box((0.5, 0.18, 0.12), (x + 0.9, y + 0.2, ez + 0.28), RED, bevel=0.03, segments=1, rot=(-0.6, 0, 0)), cyl(0.13, 0.05, (x + 1.21, y, ez - 0.02), DARK, rot=(0, R90, 0), verts=18), cyl(0.07, 0.05, (x + 1.21, y + 0.13, ez + 0.15), DARK, rot=(0, R90, 0), verts=14), box((0.4, 0.3, 0.14), (x + 0.88, y, ez - 0.26), INK, bevel=0.03, segments=1)] + [tube([(x + 0.72 + i * 0.12, y + s * 0.24, ez + 0.14), (x + 0.72 + i * 0.12, y + s * 0.36, ez + 0.05), (x + 0.72 + i * 0.08, y + s * 0.36, ez - 0.2)], 0.022, CHROME, n=6) for i in range(4) for s in (-1, 1)]
    a.part("Hoist", o, col=[(x + 0.2, y, Z0 + 0.12, 1.7, 1.0, 0.14), (x - 0.53, y, Z0 + 1.0, 0.16, 0.16, 1.8), (x + 0.9, y, ez, 0.62, 0.7, 0.75)], made="metal", spec=["shove", 2.5, 210])
    # on the wall between: what they did to other people's cars
    x = SHOP + 0.105
    o = []
    for i, (tt, foot, what) in enumerate((("BEFORE", "IT DROVE", lambda: _car("#8C949B", 0)), ("AFTER", "IT FLIES (ONCE)", lambda: _car("#D83A34", 1)), ("SPOILER", "OF THE MONTH", lambda: _wing()))):
        o += poster(x, -3.6 - i * 1.3, 2.35, (1, 0), 0.94, 1.2, tt, what, foot, (1.5, -2.0, 1.0)[i], (PAPER, F("#FBE9A8", 0.9), F("#D8ECF6", 0.9))[i])
    a.part("Proofs", o, made="wood", on=["ShopW0"], ghost=True)
    a.spot("shop", cx, cy, Z0, face=(0, -1))
    a.spot("mechanic", 12.4, -6.35, Z0, face=(0, -1))
    a.spot("boss", 9.0, 1.4, Z0, face=(1, 0.4))
    a.spot("chest", 14.3, -5.2, Z0, face=(-0.3, 1))
    a.spot("drums", 8.05, -6.9, Z0, face=(1, 0))
    a.spot("stack", 16.9, -2.2, Z0, face=(-1, 0))
    a.spot("stack", 16.3, -1.3, Z0, face=(-1, 0))
    a.spot("jack", 10.6, -1.6, Z0, face=(0, 1))

    # ---- light for the rooms at the back
    for i, (x_, y_) in enumerate(((-15.2, -4.9), (-8.9, -5.0), (-2.4, -4.6), (4.0, -5.0))):
        o = [box((1.5, 0.3, 0.06), (x_, y_, LO - 0.05), WHITE, bevel=0.0), bx(x_ - 0.7, x_ + 0.7, y_ - 0.11, y_ + 0.11, LO - 0.092, LO - 0.082, G("#FFF6E4", 1.5))]
        a.part("Tube%d" % i, o, made="glass", on=["Loft%d" % i], ghost=True)
        a.light(x_, y_, LO - 0.45, "#FFF1DA", 1.15, 6.5)

    # ---- the pylon by the road, with a box that never comes to rest
    x, y, hp = -19.4, 17.0, 7.6
    o = [bx(x + s * 1.0 - 0.09, x + s * 1.0 + 0.09, y - 0.09, y + 0.09, 0.0, hp, NAVY) for s in (-1, 1)] + [bx(x - 1.35, x + 1.35, y - 0.3, y + 0.3, -0.1, 0.35, CONC, bevel=0.03), bx(x - 1.4, x + 1.4, y - 0.15, y + 0.15, hp - 0.1, hp + 0.06, NAVY)]
    a.part("PylonLegs", o, col=[(x, y, 0.15, 2.7, 0.6, 0.4)] + [(x + s * 1.0, y, hp / 2, 0.2, 0.2, hp) for s in (-1, 1)], made="metal", spec=["tower", 7.0, 420, [2, 1, 4]])
    o = [box((2.7, 0.24, 3.9), (x, y, 5.1), BLUE, bevel=0.04, segments=2)]
    for s in (1, -1):
        for tt, z, size, m_ in (("FRAGILE", 6.5, 0.62, L("#F2F7FF", 2.1, "#FFFFFF")), ("MOVERS", 5.88, 0.62, L("#F2F7FF", 2.1, "#FFFFFF")), ("GARAGE", 5.08, 0.4, L("#FFD96A", 1.6, "#FFD23F")), ("TUNING", 4.62, 0.4, L("#FFD96A", 1.6, "#FFD23F")), ("OPEN 25 HOURS", 4.0, 0.25, WHITE), ("(WE'RE SLOW)", 3.68, 0.2, WHITE)):
            o.append(words(tt, (x, y + s * 0.126, z), size, m_, face=(0, s), res=2 if size > 0.5 else 1))
        o.append(bx(x - 1.2, x + 1.2, min(y + s * 0.12, y + s * 0.13), max(y + s * 0.12, y + s * 0.13), 5.44, 5.5, WHITE))
    a.part("PylonSign", o, col=[(x, y, 5.1, 2.7, 0.24, 3.9)], made="metal", on=["PylonLegs"], spec=["fall", 3.0, 260])
    a.light(x, y + 1.8, 5.2, "#DDE9FF", 1.2, 7.5, night=True)
    k = 1.5
    q = [box((k, k, k), (0, 0, 0), BOXC, bevel=0.03, segments=1)]
    for f in ((0, 1), (1, 0), (0, -1), (-1, 0)):
        q += [words("FRAGILE", (f[0] * (k / 2 + 0.004), f[1] * (k / 2 + 0.004), 0.12), 0.32, RED, face=f)]
    q += [bx(-0.14, 0.14, -k / 2 - 0.004, k / 2 + 0.004, k / 2, k / 2 + 0.004, F("#D9C08E", 0.4))] + [bx(-0.14, 0.14, s * k / 2 - 0.004, s * k / 2 + 0.004, k / 2 - 0.4, k / 2, F("#D9C08E", 0.4)) for s in (-1, 1)]
    place(q, Matrix.Translation((x, y, hp + 1.42)) @ Matrix.Rotation(math.atan(math.sqrt(2)), 4, Vector((1, -1, 0)).normalized()))
    a.part("Spinner", q, col=[(x, y, hp + 1.42, 1.6, 1.6, 2.0)], made="wood", at=(x, y, hp + 1.42), turns=[0, 0, 1, 0.09], on=["PylonLegs"], spec=["fall", 2.0, 30])

    # ---- who and what goes where
    for x in BAYS:
        a.spot("bay", x, 4.35, Z0, face=(0, 1))
    a.spot("smoker", -13.2, 9.6, 0.02, face=(0.4, 1))
    a.spot("phoner", 3.3, -0.2, Z0, face=(0.3, 1))
    a.spot("vending", -17.3, -1.5, Z0, face=(1, 0))
    a.spot("cooler", -17.45, -0.4, Z0, face=(1, 0))
    a.spot("bin", -14.9, -2.05, Z0, face=(0, 1))
    a.save()


def _car(col, wild):
    """A car as children draw them (and mechanics too)."""
    m = F(col, 0.7)
    o = [flat([(-0.36, -0.14), (0.36, -0.14), (0.37, -0.02), (0.2, 0.01), (0.1, 0.13), (-0.16, 0.13), (-0.25, 0.01), (-0.37, -0.01)], m, 0.009),
         flat([(0.07, 0.1), (0.15, 0.01), (-0.02, 0.01), (-0.02, 0.1)], F("#BFE0F0", 0.5), 0.011), flat([(-0.05, 0.1), (-0.05, 0.01), (-0.2, 0.01), (-0.14, 0.1)], F("#BFE0F0", 0.5), 0.011),
         disc(-0.21, -0.15, 0.075, INK, 0.012, 16), disc(0.21, -0.15, 0.075, INK, 0.012, 16), disc(-0.21, -0.15, 0.035, CHROME, 0.014, 12), disc(0.21, -0.15, 0.035, CHROME, 0.014, 12)]
    if wild:
        o += [flat([(-0.42, 0.14), (-0.24, 0.16), (-0.24, 0.13), (-0.42, 0.11)], INK, 0.012), flat([(-0.31, 0.12), (-0.29, 0.12), (-0.29, 0.0), (-0.31, 0.0)], INK, 0.011)]
        o += [flat([(0.34 - i * 0.1, -0.12), (0.12 - i * 0.1, 0.0 - i * 0.01), (0.2 - i * 0.1, -0.06)], YEL, 0.012) for i in range(3)]
        o += [flat([(-0.38, -0.13), (-0.52, -0.09), (-0.45, -0.12), (-0.56, -0.15), (-0.38, -0.16)], YEL, 0.012)]
    return o


def _wing():
    return [flat([(-0.36, 0.06), (0.36, 0.1), (0.36, 0.02), (-0.36, -0.02)], RED, 0.009), flat([(-0.42, 0.14), (-0.34, 0.14), (-0.34, -0.1), (-0.42, -0.1)], INK, 0.011), flat([(0.34, 0.18), (0.42, 0.18), (0.42, -0.06), (0.34, -0.06)], INK, 0.011),
            flat([(-0.16, 0.0), (-0.12, 0.0), (-0.12, -0.22), (-0.16, -0.22)], GREYP, 0.007), flat([(0.12, 0.0), (0.16, 0.0), (0.16, -0.22), (0.12, -0.22)], GREYP, 0.007)]


ALL = {"cv_depot": cv_depot}

if __name__ == "__main__":
    main(ALL)
