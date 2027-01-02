"""TURN! TURN! TURN!, the kart track on the lawn east of the city: the tarmac, what's round it, the club (see
arch_kit.py, and make_hills.py for how the spots' names are read). The line that's driven is in the model of the
track (its spots "line"), so that the karts, the clock and the picture always agree.

    cd pivot-game/tools; ONLY=kt_track blender -b --python make_karting.py
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from arch_kit import *  # noqa: E402,F401,F403
from make_country import (CHROME, CONC, DARK, INK, STEEL, WHITE, YEL)  # noqa: E402,F401
from make_park import place, slope, steps  # noqa: E402,F401
from make_police import PAPER, flat  # noqa: E402,F401
from make_hills import BLACK, PAVE, WARM, Villa, along  # noqa: E402,F401
from make_shore import BLUE, RED, SUN, TEAL  # noqa: E402,F401

TAR = T("asphalt", 3.0, "#8E9096", grime=0.5)
TARD = T("asphalt", 3.0, "#6E7076", grime=0.5)
RUB = F("#25272B", 0.92)
HALF = 3.2                 # half the track's width
# round it goes: (east, south) of the middle of the lawn, the way it's driven
ROUTE = [(15.2, 34), (15.2, 12), (15.2, -12), (15.2, -34), (13.0, -43.5), (5.5, -48.0), (-5.5, -48.0), (-13.0, -43.8), (-14.6, -36.0), (-9.0, -29.6), (-1.0, -28.6), (4.6, -23.0), (4.2, -13.0),
         (1.2, -3.0), (2.0, 7.0), (4.8, 15.0), (2.0, 23.0), (-7.0, 24.0), (-13.8, 29.6), (-14.4, 39.0), (-9.0, 46.6), (0.0, 48.4), (9.0, 47.2), (14.2, 42.0)]


def smooth(pts, step=1.25):
    """The line through all of them, a point every `step` metres."""
    out = []
    n = len(pts)
    for i in range(n):
        p0, p1, p2, p3 = (Vector(pts[(i + k) % n]) for k in (-1, 0, 1, 2))
        t = [0.0]
        for a, b in ((p0, p1), (p1, p2), (p2, p3)):
            t.append(t[-1] + max((b - a).length, 0.01) ** 0.5)
        for k in range(24):
            u = t[1] + (t[2] - t[1]) * k / 24
            a1 = p0 * ((t[1] - u) / (t[1] - t[0])) + p1 * ((u - t[0]) / (t[1] - t[0]))
            a2 = p1 * ((t[2] - u) / (t[2] - t[1])) + p2 * ((u - t[1]) / (t[2] - t[1]))
            a3 = p2 * ((t[3] - u) / (t[3] - t[2])) + p3 * ((u - t[2]) / (t[3] - t[2]))
            b1 = a1 * ((t[2] - u) / (t[2] - t[0])) + a2 * ((u - t[0]) / (t[2] - t[0]))
            b2 = a2 * ((t[3] - u) / (t[3] - t[1])) + a3 * ((u - t[1]) / (t[3] - t[1]))
            out.append(b1 * ((t[2] - u) / (t[2] - t[1])) + b2 * ((u - t[1]) / (t[2] - t[1])))
    cum = [0.0]
    for a, b in zip(out, out[1:] + out[:1]):
        cum.append(cum[-1] + (b - a).length)
    long = cum[-1]
    m = int(round(long / step))
    q, j = [], 0
    for i in range(m):
        d = long * i / m
        while cum[j + 1] < d:
            j += 1
        a, b = out[j], out[(j + 1) % len(out)]
        q.append(a.lerp(b, (d - cum[j]) / max(cum[j + 1] - cum[j], 1e-6)))
    return q, long


# (from here on blender's own axes: x east, y north)
LINE, LONG = smooth([(x, -z) for x, z in ROUTE])
N = len(LINE)
SIDE, BEND = [], []
for _i in range(N):
    _a, _b = LINE[_i - 1], LINE[(_i + 1) % N]
    _d = (_b - _a).normalized()
    SIDE.append(Vector((_d.y, -_d.x)))             # to the right of who's driving
    _p, _q = LINE[_i - 3], LINE[(_i + 3) % N]
    _u, _v = (LINE[_i] - _p), (_q - LINE[_i])
    BEND.append(math.atan2(_u.x * _v.y - _u.y * _v.x, _u.dot(_v)) / ((_u.length + _v.length) / 2))    # > 0: to the left


def at(i, u):
    return LINE[i % N] + SIDE[i % N] * u


def ribbon(u0, u1, z, m, i0=0, i1=None, close=True, z1=None, z0=None):
    """A strip along the track from u0 to u1 across it."""
    i1 = N if i1 is None else i1
    n = i1 - i0
    v, f = [], []
    for k in range(n + 1):
        for u, h in ((u0, z if z0 is None else z0), (u1, z if z1 is None else z1)):
            p = at(i0 + k, u(i0 + k) if callable(u) else u)
            v.append((p.x, p.y, h))
        if k < n:
            f.append((2 * k, 2 * k + 2, 2 * k + 3, 2 * k + 1))
    o = raw(v, f, m, "Ribbon", out=False)
    if o.data.polygons[0].normal.z < 0:
        o.data.flip_normals()
    return o


def corners(least=1.0 / 15.0):
    """Where it bends enough for a kerb: [(from, to, which side is the inside)]."""
    out, i = [], 0
    while i < N:
        if abs(BEND[i]) > least:
            j, s = i, BEND[i] > 0
            while j < N and abs(BEND[j]) > least and (BEND[j] > 0) == s:
                j += 1
            if j - i >= 4:
                out.append((i, j, -1 if s else 1))
            i = j
        else:
            i += 1
    return out


def kt_track():
    a = Arch("kt_track")
    o = [ribbon(-HALF, -1.15, 0.02, TAR), ribbon(-1.15, 1.15, 0.02, TARD), ribbon(1.15, HALF, 0.02, TAR)]
    for s in (-1, 1):
        lo, hi = sorted((s * (HALF - 0.3), s * (HALF - 0.16)))
        o.append(ribbon(lo, hi, 0.028, WHITE))
    # kerbs: red, white, red, on the inside of every bend and where one's carried out of it
    tight = 1e9
    for i, j, s in corners():
        tight = min(tight, min(1 / abs(b) for b in BEND[i:j]))
        for k in range(i, j):
            o.append(ribbon(*sorted((s * HALF, s * (HALF + 0.62))), 0.03, RED if k % 2 else WHITE, k, k + 1, z0=0.03 if s > 0 else 0.07, z1=0.07 if s > 0 else 0.03))
        for k in range(j - 2, j + 6):
            o.append(ribbon(*sorted((-s * HALF, -s * (HALF + 0.5))), 0.03, RED if k % 2 else WHITE, k, k + 1, z0=0.03 if s < 0 else 0.06, z1=0.06 if s < 0 else 0.03))
    print("KART TRACK %.0f m, %d points, tightest %.1f m, corners %s" % (LONG, N, tight, [(i, j, s) for i, j, s in corners()]))
    # the line, in two rows of squares, and boxes to start from
    s0 = START
    p, d = LINE[s0], Vector((-SIDE[s0].y, SIDE[s0].x))
    r = SIDE[s0]
    for row in range(3):
        for k in range(16):
            c = p + d * (0.4 * (row - 1)) + r * (-HALF + 0.2 + 0.4 * k)
            q = [c + d * x * 0.2 + r * y * 0.2 for x, y in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
            e = quad(*[(v.x, v.y, 0.032) for v in q], WHITE if (row + k) % 2 else BLACK)
            if e.data.polygons[0].normal.z < 0:
                e.data.flip_normals()
            o.append(e)
    for k in range(8):
        side = -1.5 if k % 2 else 1.5
        c = p - d * (3.0 + 2.3 * k) + r * side
        for u0, u1, w0, w1 in ((-0.85, 0.85, 0.0, 0.1), (-0.85, -0.75, -0.6, 0.0), (0.75, 0.85, -0.6, 0.0)):
            q = [c + r * x + d * y for x, y in ((u0, w0), (u1, w0), (u1, w1), (u0, w1))]
            e = quad(*[(v.x, v.y, 0.030) for v in q], WHITE)
            if e.data.polygons[0].normal.z < 0:
                e.data.flip_normals()
            o.append(e)
    a.part("Track", o, fixed=True)
    for i in range(N):
        a.spot("line", LINE[i].x, LINE[i].y, 0.0, face=(-SIDE[i].y, SIDE[i].x))
    a.save()


# where it starts: the middle of the long straight
START = min(range(N), key=lambda i: (LINE[i] - Vector((15.2, 2.0))).length)


def stack(x, y, n=3, m=RUB, r=0.31, h=0.22):
    """A few tyres on top of each other, as one turned thing."""
    prof = [(r * 0.55, 0.0)]
    for i in range(n):
        z = h * i
        prof += [(r * 0.84, z), (r, z + h * 0.5)]
    prof += [(r * 0.84, h * n), (r * 0.52, h * n - 0.02), (r * 0.5, h * n - 0.12)]
    return spin(prof, m, axis="z", at=(x, y, 0.0), steps=9, smooth=60)


def kt_tyres():
    """Tyres where one comes off, and barriers of red and white plastic where the track runs beside itself."""
    a = Arch("kt_tyres")
    no = 0
    runs = []
    for i, j, s in corners(1.0 / 11.0):
        # (outside of the bend, a bit after its beginning to a good way behind its end)
        runs.append((i + 1, j + 5, -s))
    for i, j, s in runs:
        k = i
        while k < j:
            # as many as go into three metres
            e = k + 2.4
            o, pts = [], []
            for q in range(5):
                f = k + 2.4 * q / 5 + 0.24
                b = int(math.floor(f))
                g = f - b
                u = s * (HALF + 1.35)
                p = at(b, u).lerp(at(b + 1, u), g)
                # (never on the track's other half)
                if min((p - l).length for l in LINE) < HALF + 0.75 or abs(p.x) > 20.0:
                    continue
                pts.append(p)
            for q, p in enumerate(pts):
                o.append(stack(p.x, p.y, 2 + (no * 3 + q) % 2, [RUB, RUB, WHITE, RUB, RED][(no * 5 + q) % 5]))
            if len(pts) >= 2:
                c = (pts[0] + pts[-1]) / 2
                d = pts[-1] - pts[0]
                a.part("Tyres%d" % no, o, col=[(c.x, c.y, 0.3, d.length + 0.6, 0.6, 0.6, (0, 0, math.atan2(d.y, d.x)))], made="wood", spec=["burst", 4.0, 26 * len(pts), [5, 1, 3]])
                no += 1
            k = e
    print("KART TYRES", no)
    # the plastic ones
    k = 0
    for i in range(20):
        y = -25.6 + i * 2.5
        x = 10.1
        if min((Vector((x, y)) - l).length for l in LINE) < HALF + 0.5:
            continue
        m = RED if i % 2 else WHITE
        prof = [(-0.24, 0.0), (0.24, 0.0), (0.24, 0.16), (0.12, 0.36), (0.09, 0.72), (-0.09, 0.72), (-0.12, 0.36), (-0.24, 0.16)]
        v = [(x + u, y + s * 1.18, z) for s in (-1, 1) for u, z in prof]
        n = len(prof)
        f = [tuple(range(n)), tuple(range(2 * n - 1, n - 1, -1))] + [(q, (q + 1) % n, (q + 1) % n + n, q + n) for q in range(n)]
        a.part("Barrier%d" % k, [raw(v, f, m, "Barrier")], col=[(x, y, 0.18, 0.46, 2.36, 0.36), (x, y, 0.54, 0.2, 2.36, 0.36)], made="wood", spec=["shove", 2.0, 45])
        k += 1
    a.save()


def kt_gantry():
    """What one starts under. Its middle is the middle of the track; it's driven through from the front (+y looks at who comes)."""
    a = Arch("kt_gantry")
    W2, H = 4.15, 4.2
    posts = []
    for s in (-1, 1):
        o = [bx(s * W2 - 0.45, s * W2 + 0.45, -0.45, 0.45, 0.0, 0.22, CONC)]
        for u, v in ((-0.18, -0.18), (0.18, -0.18), (0.18, 0.18), (-0.18, 0.18)):
            o.append(bx(s * W2 + u - 0.03, s * W2 + u + 0.03, v - 0.03, v + 0.03, 0.2, H + 0.9, STEEL))
        for k in range(8):
            z0, z1 = 0.3 + k * 0.58, 0.88 + k * 0.58
            e = 1 if k % 2 else -1
            for w in (-0.18, 0.18):
                o += [beam((s * W2 - 0.18 * e, w, z0), (s * W2 + 0.18 * e, w, z1), 0.028, STEEL), beam((s * W2 + w, -0.18 * e, z0), (s * W2 + w, 0.18 * e, z1), 0.028, STEEL)]
        a.part("Post%d" % ((s + 1) // 2), o, col=[(s * W2, 0, (H + 1) / 2, 0.5, 0.5, H + 1.0)], made="metal", spec=["topple", 6.0, 260])
        posts.append("Post%d" % ((s + 1) // 2))
    o = [bx(-W2 - 0.3, W2 + 0.3, -0.16, 0.16, H, H + 1.15, RED), bx(-W2 - 0.34, W2 + 0.34, -0.2, 0.2, H - 0.06, H + 0.02, WHITE), bx(-W2 - 0.34, W2 + 0.34, -0.2, 0.2, H + 1.13, H + 1.21, WHITE)]
    for s in (-1, 1):
        o += [letters("START", (0, s * 0.165, H + 0.72), 0.62, WHITE, face=(0, s), extrude=0.01), words("(AND, WITH LUCK, FINISH)" if s > 0 else "(IF YOU CAN READ THIS, TURN! TURN! TURN!)", (0, s * 0.165, H + 0.24), 0.25, WHITE, face=(0, s))]
        for e in (-1, 1):
            for i in range(3):
                for j in range(4):
                    if (i + j) % 2:
                        x0 = e * 3.85 + (i - 1.5) * 0.28
                        o.append(quad(*[(x0 + u * 0.28, s * 0.166, H + 0.03 + (j + w) * 0.27) for u, w in ((0, 0), (1, 0), (1, 1), (0, 1))], BLACK if (i + j) % 4 == 1 else WHITE))
    # five lamps that go out one after the other, and then nobody goes
    o.append(bx(-1.5, 1.5, 0.02, 0.2, H - 0.62, H - 0.1, BLACK))
    a.part("Bar", o, col=[(0, 0, H + 0.58, 2 * W2 + 0.6, 0.4, 1.25)], made="metal", on=posts, spec=["fall", 5.0, 240])
    for i in range(5):
        x = -1.16 + i * 0.58
        a.part("Lamp%d" % i, [cyl(0.2, 0.05, (x, 0.215, H - 0.36), B("#FF3B2B", 3.4, "blink", i * 0.2), rot=(R90, 0, 0), verts=20)], made="glass", on=["Bar"], ghost=True)
    a.save()


def kt_board():
    a = Arch("kt_board")
    for s in (-1, 1):
        a.part("Leg%d" % ((s + 1) // 2), [bx(s * 1.9 - 0.08, s * 1.9 + 0.08, -0.08, 0.08, 0.0, 4.2, STEEL), bx(s * 1.9 - 0.25, s * 1.9 + 0.25, -0.25, 0.25, 0.0, 0.12, CONC)], col=[(s * 1.9, 0, 2.1, 0.2, 0.2, 4.2)], made="metal", spec=["topple", 4.0, 60])
    z0, z1 = 1.5, 4.4
    o = [bx(-2.4, 2.4, 0.08, 0.2, z0, z1, BLACK), bx(-2.46, 2.46, 0.06, 0.22, z1, z1 + 0.08, WHITE), bx(-2.46, 2.46, 0.06, 0.22, z0 - 0.08, z0, WHITE), bx(-2.46, -2.4, 0.06, 0.22, z0, z1, WHITE), bx(2.4, 2.46, 0.06, 0.22, z0, z1, WHITE)]
    o.append(words("LAP RECORDS", (0, 0.205, z1 - 0.32), 0.44, SUN))
    for k, (n, t) in enumerate((("1  GRANNY", "26.9"), ("2  GRANNY", "27.6"), ("3  GRANNY", "28.0"), ("4  A MIME", "HE WON'T SAY"))):
        z = z1 - 0.84 - k * 0.38
        o += [words(n, (2.2, 0.205, z), 0.3, WHITE, align="LEFT"), words(t, (-2.2, 0.205, z), 0.3, WHITE, align="RIGHT")]
    o.append(bx(-2.3, 2.3, 0.2, 0.206, z0 + 0.53, z0 + 0.55, SUN))
    a.part("Board", o, col=[(0, 0.14, (z0 + z1) / 2, 4.9, 0.2, z1 - z0 + 0.1)], made="metal", on=["Leg0", "Leg1"], spec=["fall", 4.0, 80])
    # (what you did yourself the game writes here)
    a.spot("you", 0.0, 0.23, z0 + 0.28)
    a.save()


def kt_podium():
    a = Arch("kt_podium")
    o, c = [], []
    for x, h, n, m in ((0.0, 0.62, "1", RED), (-1.15, 0.42, "2", BLUE), (1.15, 0.27, "3", TEAL)):
        o += [bx(x - 0.57, x + 0.57, -0.5, 0.5, 0.0, h, WHITE), bx(x - 0.57, x + 0.57, -0.5, 0.5, h, h + 0.03, m), words(n, (x, 0.505, h / 2), h * 0.8, INK)]
        c.append((x, 0, h / 2, 1.14, 1.0, h + 0.03))
    a.part("Steps", o, col=c, made="wood", spec=["burst", 3.5, 120, [6, 1, 2]])
    o = [bx(-2.0, 2.0, -0.86, -0.78, 0.0, 2.5, BLUE), words("EVERYBODY WINS", (0, -0.775, 2.12), 0.36, WHITE), words("EXCEPT YOU TWO", (0, -0.775, 1.78), 0.22, WHITE)]
    a.part("Wall", o, col=[(0, -0.82, 1.25, 4.0, 0.12, 2.5)], made="wood", spec=["burst", 3.0, 50, [4, 1, 3]])
    a.spot("who:ped_granny:cheer", 0.0, 0.0, 0.65)
    a.spot("who:ped_punk|ped_biker:cross", -1.15, 0.0, 0.45)
    a.spot("who:ped_business:akimbo", 1.15, 0.0, 0.30)
    a.save()


def kt_stand():
    """Three rows under a roof, for those who've sense enough to watch."""
    a = Arch("kt_stand")
    L_ = 5.0
    o, c, w = [], [], []
    for k in range(3):
        z = 0.42 * (k + 1)
        y1 = 1.4 - k * 0.92
        o += [bx(-L_, L_, y1 - 0.92, y1, z - 0.42 if k else 0.0, z, CONC), bx(-L_ + 0.1, L_ - 0.1, y1 - 0.80, y1 - 0.38, z + 0.38, z + 0.44, [RED, WHITE, BLUE][k])]
        for i in range(6):
            x = -L_ + 0.6 + i * (2 * L_ - 1.2) / 5
            o.append(bx(x - 0.03, x + 0.03, y1 - 0.76, y1 - 0.42, z, z + 0.38, STEEL))
        c += [(0, y1 - 0.46, z / 2, 2 * L_, 0.92, z), (0, y1 - 0.59, z + 0.22, 2 * L_ - 0.2, 0.42, 0.44)]
    a.part("Rows", o, col=c, made="stone", fixed=True)
    posts = []
    for i, x in enumerate((-4.8, 0.0, 4.8)):
        n = "Post%d" % i
        a.part(n, [bx(x - 0.07, x + 0.07, -1.5, -1.36, 0.0, 4.1, WHITE), beam((x, -1.4, 3.2), (x, 0.4, 4.0), 0.08, WHITE)], col=[(x, -1.43, 2.05, 0.2, 0.2, 4.1)], made="metal", spec=["topple", 4.0, 60])
        posts.append(n)
    o = [bx(-L_ - 0.3, L_ + 0.3, -1.42, -1.36, 1.6, 4.0, BLUE), words("THE CHEAP SEATS", (0, -1.35, 3.0), 0.7, WHITE), words("ALSO THE ONLY SEATS", (0, -1.35, 2.42), 0.3, WHITE), words("KARTS THIS WAY. SLOWLY.", (0, -1.425, 2.9), 0.6, WHITE, face=(0, -1))]
    a.part("Back", o, col=[(0, -1.39, 2.8, 2 * L_ + 0.6, 0.1, 2.4)], made="wood", on=posts, spec=["burst", 3.5, 160, [6, 1, 3]])
    v = [(-L_ - 0.4, -1.7, 4.0), (L_ + 0.4, -1.7, 4.0), (L_ + 0.4, 1.9, 4.5), (-L_ - 0.4, 1.9, 4.5)]
    o = [raw(v + [(x, y, z + 0.08) for x, y, z in v], [(0, 1, 2, 3), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)], T("metal", 1.6, "#C9CED4"), "Roof"), bx(-L_ - 0.42, L_ + 0.42, 1.86, 1.94, 4.24, 4.62, RED)]
    a.part("Roof", o, col=[(0, 0.1, 4.3, 2 * L_ + 0.8, 3.7, 0.14, (math.atan2(0.5, 3.6), 0, 0))], made="metal", on=posts, spec=["burst", 4.5, 300, [5, 2, 1]])
    for k, xs in enumerate(((-3.6, -1.1, 2.7), (-4.1, 0.4, 1.3, 3.9), (-2.2, 2.0))):
        for i, x in enumerate(xs):
            a.spot("sit:ped_jogger|ped_office|ped_parent|ped_tourist|ped_student|ped_girl|ped_kid|ped_chef|ped_teacher:cheer|sit|phone2|eat|sit|film:0.86", x, 1.4 - k * 0.92 - 0.60, 0.42 * (k + 1) - 0.42 + 0.02, face=(0, 1))
    a.save()


def kt_club():
    """The club: a hall with a counter, a workshop with two open doors, and a terrace on top to be glad up there."""
    CREAM = T("siding", 2.4, "#F4F2EC", grime=0.3)
    v = Villa("kt_club", CREAM, F("#23262C", 0.5), thick=0.24)
    Z, H = 0.12, 3.4
    r = (-9.0, 9.0, -4.0, 4.0)
    DEEP_ = F("#23262C", 0.6)
    v.base((-9.1, 9.1, -4.1, 4.1), Z, T("tiles", 1.6, "#C6C9CC"))
    g = v.walls("G", r, Z, H, [("f", -8.2, -5.0, 0.7, 2.5, "w", 3, 1), ("f", -4.2, -2.4, 0.0, 2.5, "d"), ("f", -1.8, 0.4, 0.7, 2.5, "w", 2, 1), ("f", 1.6, 4.9, 0.0, 2.8, "d"), ("f", 5.4, 8.7, 0.0, 2.8, "d"),
                                ("l", -2.0, 2.0, 0.8, 2.4, "w", 3, 1), ("b", -6.4, -4.6, 0.0, 2.4, "d"), ("b", 2.6, 6.6, 1.7, 2.5, "w", 4, 0)])
    v.part("Inside", *_inner_(v, "y", 1.0, -3.76, 3.76, Z, H, [(-1.0, 0.4)]), made="wood", spec=["burst", 3.5, 300, [1, 4, 2]])
    rf = v.slab("Roof", (-9.3, 9.3, -4.3, 4.5), Z + H, Z + H + 0.22, T("planks", 2.4, "#C2A078"), under=v.inner, on=g, edge=DEEP_)
    zr = Z + H + 0.22
    # a chequered band all the way along, and what the place is called
    n = 62
    o = []
    for k in range(2):
        for i in range(n):
            if (i + k) % 2 == 0:
                x0 = -9.3 + 18.6 * i / n
                o.append(quad((x0, 4.55, zr - 0.02 + k * 0.3), (x0 + 0.3, 4.55, zr - 0.02 + k * 0.3), (x0 + 0.3, 4.55, zr + 0.28 + k * 0.3), (x0, 4.55, zr + 0.28 + k * 0.3), BLACK))
                o[-1].data.flip_normals()
    v.part("Band", o + [bx(-9.3, 9.3, 4.42, 4.545, zr - 0.02, zr + 0.6, WHITE)], col=[(0, 4.48, zr + 0.29, 18.6, 0.14, 0.62)], made="wood", on=rf, spec=["burst", 3.0, 90, [8, 1, 1]])
    big = L("#FF4A3A", 2.2, "#E2352B")
    names = []
    for i, x in enumerate((5.9, 0.0, -5.9)):
        w = "Word%d" % i
        v.part(w, [letters("TURN!", (x, 4.40, zr + 1.35), 1.75, big, extrude=0.09)] + [bx(x + s * 1.7 - 0.04, x + s * 1.7 + 0.04, 4.28, 4.36, zr, zr + 1.9, STEEL) for s in (-1, 1)] + [bx(x - 2.3, x + 2.3, 4.28, 4.34, zr + 0.7, zr + 0.78, STEEL), bx(x - 2.3, x + 2.3, 4.28, 4.34, zr + 1.7, zr + 1.78, STEEL)], col=[(x, 4.38, zr + 1.3, 4.9, 0.22, 1.5)], made="metal", on=rf, spec=["topple", 3.5, 60])
        names.append(w)
    v.part("Sub", [bx(-8.4, -0.4, 4.0, 4.06, Z + 2.62, Z + 3.1, DEEP_), words("KARTS, COFFEE, REGRET", (-4.4, 4.065, Z + 2.86), 0.34, WHITE), bx(1.5, 8.8, 4.0, 4.06, Z + 2.92, Z + 3.3, DEEP_), words("REPAIRS (SAME ONE, MOSTLY)", (5.15, 4.065, Z + 3.11), 0.27, WHITE)], made="wood", on=g, ghost=True)
    # for those who come from the street: that they've come the wrong way
    v.part("Rear", [bx(-3.6, 9.0, -4.10, -4.03, Z + 2.7, Z + 3.3, RED), words("TURN! TURN! TURN!  (ROUND THE CORNER)", (2.7, -4.105, Z + 3.0), 0.4, WHITE, face=(0, -1))], made="wood", on=g, ghost=True)
    v.rail([(-9.1, -4.1), (9.1, -4.1), (9.1, 4.2)], zr, WHITE, rf, h=1.0, close=0.3)
    v.stairs("y", 4.0, -2.0, -10.6, -9.35, 0.0, zr, T("planks", 2.4, "#C2A078"), rail=WHITE, side=-1)
    v.slab("Land", (-10.6, -9.3, -4.1, -2.0), zr - 0.2, zr, T("planks", 2.4, "#C2A078"), on=rf, made="wood")
    v.rail([(-10.55, -2.0), (-10.55, -4.05), (-9.1, -4.05)], zr, WHITE, rf, h=1.0, close=0.3)
    for x, y in ((-6.0, -1.0), (-1.4, 0.4), (3.4, -1.2), (6.8, 0.6)):
        v.put("p:cafe_table", x, y, zr)
        v.put("p:cafe_chair", x - 0.9, y, zr, (1, 0))
        v.put("p:cafe_chair", x + 0.9, y, zr, (-1, 0))
    v.put("who:ped_parent|ped_granny:wave|film|cheer", -3.4, 3.4, zr)
    v.put("who:ped_student|ped_skater:cheer|film", 1.8, 3.4, zr)
    v.put("sit:ped_office|ped_lady:sip|phone2:0.46", 4.3, -1.2, zr, (-1, 0))
    # the hall: who takes the money, what's worn on the head
    WD = T("wood", 1.4, "#B98A5A", grime=0.3)
    v.part("Counter", [bx(-3.0, 0.2, -1.6, -1.0, Z, Z + 1.02, RED), bx(-3.1, 0.3, -1.7, -0.9, Z + 1.02, Z + 1.08, BLACK), words("PAY FIRST, CRASH LATER", (-1.4, -0.995, Z + 0.62), 0.2, WHITE)], col=[(-1.4, -1.3, Z + 0.54, 3.4, 0.8, 1.08)], made="wood", spec=["burst", 3.0, 200, [4, 1, 2]])
    o = [bx(-3.0, 0.6, -3.74, -3.36, Z + 0.9 + k * 0.55, Z + 0.94 + k * 0.55, WD) for k in range(3)]
    for k in range(3):
        for i in range(8):
            x, z = -2.75 + i * 0.44, Z + 0.94 + k * 0.55
            o += [sphere(0.145, (x, -3.55, z + 0.15), [RED, WHITE, BLUE, SUN, BLACK, TEAL][(i * 5 + k) % 6], scale=(0.9, 1.08, 1.0), segs=12, rings=8), bx(x - 0.1, x + 0.1, -3.42, -3.39, z + 0.13, z + 0.22, BLACK)]
    v.part("Helmets", o + [words("HELMETS: S, S, S, XXXL", (-1.2, -3.70, Z + 2.62), 0.2, DEEP_)], col=[(-1.2, -3.55, Z + 1.6, 3.7, 0.36, 1.5)], made="wood", spec=["fall", 2.5, 30])
    v.put("who:ped_punk|ped_student:till|phone2", -1.4, -2.5, Z)
    v.put("who:ped_grandpa|ped_jogger:map|akimbo", -2.4, 0.2, Z, (0, -1))
    v.put("p:lockers", -8.3, -3.3, Z)
    v.put("p:lockers", -7.3, -3.3, Z)
    v.put("p:couch", -8.2, 0.0, Z, (1, 0))
    v.put("p:arcade", -8.3, 2.6, Z, (1, 0))
    v.put("p:arcade", -8.3, -1.9, Z, (1, 0))
    v.put("p:vending_machine", 0.3, 3.2, Z, (-1, 0))
    v.put("p:trophy", -0.4, -1.3, Z + 1.08)
    v.put("p:cafe_table", -5.4, 0.8, Z)
    v.put("p:cafe_chair", -6.3, 0.8, Z, (1, 0))
    v.put("p:cafe_chair", -4.5, 0.8, Z, (-1, 0))
    v.put("sit:ped_kid|ped_girl:eat|desk:0.46", -6.3, 0.8, Z, (1, 0))
    # the workshop
    v.put("p:tool_chest", 1.7, -1.6, Z, (1, 0))
    v.put("p:tyre_stack", 8.2, -3.2, Z)
    v.put("p:tyre_stack", 7.3, -3.3, Z)
    v.put("p:oil_drum", 1.7, -3.2, Z)
    v.put("p:goods_shelf", 4.6, -3.4, Z)
    v.put("who:ped_mechanic:akimbo|clipboard|coffee", 5.2, 0.6, Z, (-0.6, 1))
    v.put("kart", 3.3, 0.6, Z, (0, 1))
    v.put("kart", 7.0, 0.4, Z, (0.1, 1))
    for x in (-6.6, -2.4):
        v.lamp(x, 0.4, Z + H, 0.5, rf, r=0.28, energy=1.2)
    for x in (3.2, 7.0):
        v.lamp(x, 0.2, Z + H, 0.4, rf, r=0.3, energy=1.2)
    v.light(0, 5.6, zr + 1.0, "#FF9A8A", 1.1, 10.0, night=True)
    v.save()


def _inner_(v, axis, at_, u0, u1, z0, h, doors, thick=0.14):
    return wall(axis, at_, thick, u0, u1, z0, z0 + h, v.inner, [(a, b, z0, z0 + 2.3) for a, b in doors])


ALL = {"kt_track": kt_track, "kt_tyres": kt_tyres, "kt_gantry": kt_gantry, "kt_board": kt_board, "kt_podium": kt_podium, "kt_stand": kt_stand, "kt_club": kt_club}

if __name__ == "__main__":
    main(ALL)
