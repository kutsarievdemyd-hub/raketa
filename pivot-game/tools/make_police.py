"""The 13th precinct: where the town's officers have their desks, their doughnuts and two cells, one of which
even locks (see arch_kit.py)

    cd pivot-game/tools; ONLY=cv_police blender -b --python make_police.py
"""
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from arch_kit import *  # noqa: E402,F401,F403
from make_country import (CHROME, CONC, DARK, INK, STEEL, WHITE, YEL)  # noqa: E402,F401
from make_park import slope, steps  # noqa: E402

NAVY = F("#1D3C70", 0.45)
SKY = F("#4C8BD0", 0.45)
REDP = F("#C8322E", 0.45)
BRK = T("brick", 2.0, "#EBDCC4")
PLAS = T("plaster", 3.0, "#EEF1EE", grime=0.15)
DADO = T("bathtile", 1.2, "#8DB6E2", rough=0.5, grime=0.2)
LOBBY = T("checker", 1.6, "#F2F6FA", rough=0.55, grime=0.2)
PARQUET = T("parquet", 2.4, "#D8BB92", rough=0.6, grime=0.35)
CELL = T("concrete", 3.0, "#BFC4C6", grime=0.6)
OAK = T("wood", 1.4, "#B98350", rough=0.6, grime=0.2)
BARS = F("#4A5058", 0.35, 0.7)
DOUGH = F("#D49A55", 0.75)
ICING = F("#F27BA5", 0.3)
PAPER = F("#F6EFDC", 0.9)

W2, D2, Z0, H, PT = 13.0, 7.0, 0.3, 3.9, 4.75


def doughnut(R, r, waves=7, n=72, k=14):
    """One that stands up, its middle at the origin, the icing towards the front (+y)."""
    rnd = random.Random(13)
    o = [torus(R, r, (0, 0, 0), DOUGH, rot=(R90, 0, 0), maj=n, mnr=22) if False else torus(R, r, (0, 0, 0), DOUGH, rot=(R90, 0, 0))]

    def at(a, f, up):
        rr = R + (r + up) * math.sin(f)
        return (rr * math.cos(a), (r + up) * math.cos(f), rr * math.sin(a))
    v, fc = [], []
    for i in range(n):
        a = i / n * math.tau
        out = rad(74 + 13 * math.sin(waves * a + 0.7) + 6 * math.sin(3 * a))      # (how far it runs down outside...)
        inn = rad(66 + 9 * math.sin(5 * a + 2.0))                               # (...and in)
        row = [(-inn, 0.0)] + [(-inn + (out + inn) * j / (k - 3), 0.075 if 0 < j < k - 3 else 0.055) for j in range(k - 2)] + [(out, 0.0)]
        for f, up in row:
            v.append(at(a, f, up))
    m = len(v) // n
    for i in range(n):
        j = (i + 1) % n
        for q in range(m - 1):
            fc.append((i * m + q, i * m + q + 1, j * m + q + 1, j * m + q))
    ice = raw(v, fc, ICING, "Icing", smooth=True, angle=60, out=False)
    # (which way round are the faces? The one in the middle of a row must look away from the dough)
    p = ice.data.polygons[m // 2]
    if p.normal.y < 0:
        ice.data.flip_normals()
    o.append(ice)
    cols = [WHITE, YEL, SKY, F("#58B86A", 0.5), REDP]
    for i in range(110):
        a, f = rnd.random() * math.tau, rad(rnd.uniform(-52, 58))
        c = Vector(at(a, f, 0.09))
        t = Vector(at(a + 0.01, f, 0.09)) - c
        u = Vector(at(a, f + 0.01, 0.09)) - c
        d = (t.normalized() * math.cos(i * 1.9) + u.normalized() * math.sin(i * 1.9)) * 0.15
        o.append(beam(tuple(c - d), tuple(c + d), 0.07, cols[i % 5]))
    return o


def poster(x, y, z, face, w, h, title, what, foot, rot=0.0, paper=PAPER):
    """A sheet on the wall: `what` draws on it (u, v from its middle, + up), `face` = where it looks."""
    o = [box((w, 0.012, h), (0, 0, 0), paper, bevel=0.0)]
    if title:
        o.append(words(title, (0, 0.008, h * 0.39), h * 0.15, INK))
    if foot:
        o.append(words(foot, (0, 0.008, -h * 0.4), h * 0.075, INK))
    o += what()
    m = Matrix.Translation((x, y, z)) @ Matrix.Rotation(math.atan2(-face[0], face[1]), 4, "Z") @ Matrix.Rotation(rad(rot), 4, "Y")
    for q in o:
        q.data.transform(m @ q.matrix_world)
        q.matrix_world = Matrix.Identity(4)
        q.data.update()
    return o


def flat(pts, m, y=0.009):
    """A flat shape on a poster, seen from its front."""
    q = raw([(-u, y, w) for u, w in pts], [tuple(range(len(pts)))], m, "Flat", out=False)
    if q.data.polygons[0].normal.y < 0:
        q.data.flip_normals()
    return q


def disc(u, w, r, m, y=0.009, n=18):
    return flat([(u + r * math.cos(i / n * math.tau), w + r * math.sin(i / n * math.tau)) for i in range(n)], m, y)


def _couch(s=1.0):
    c = F("#B5473C", 0.8)
    return [flat([(-0.2 * s, -0.08 * s), (0.2 * s, -0.08 * s), (0.2 * s, 0.02 * s), (-0.2 * s, 0.02 * s)], c), flat([(-0.16 * s, 0.02 * s), (0.16 * s, 0.02 * s), (0.15 * s, 0.12 * s), (-0.15 * s, 0.12 * s)], F("#9C3A31", 0.8)),
            flat([(-0.25 * s, -0.08 * s), (-0.19 * s, -0.08 * s), (-0.19 * s, 0.06 * s), (-0.25 * s, 0.06 * s)], c, 0.011), flat([(0.19 * s, -0.08 * s), (0.25 * s, -0.08 * s), (0.25 * s, 0.06 * s), (0.19 * s, 0.06 * s)], c, 0.011)]


def _piano():
    k = [flat([(-0.2, -0.12), (0.2, -0.12), (0.2, 0.14), (-0.2, 0.14)], INK), flat([(-0.2, -0.04), (0.2, -0.04), (0.2, 0.01), (-0.2, 0.01)], WHITE, 0.011)]
    return k + [flat([(-0.17 + i * 0.05, -0.02), (-0.15 + i * 0.05, -0.02), (-0.15 + i * 0.05, 0.01), (-0.17 + i * 0.05, 0.01)], INK, 0.013) for i in range(7)]


def _mover(col, u=0.0, w=0.0, s=1.0):
    skin = F("#E2B083", 0.8)
    return [disc(u, w, 0.1 * s, skin), flat([(u - 0.105 * s, w + 0.03 * s), (u + 0.105 * s, w + 0.03 * s), (u + 0.08 * s, w + 0.105 * s), (u - 0.08 * s, w + 0.105 * s)], col, 0.011), flat([(u - 0.14 * s, w + 0.02 * s), (u + 0.105 * s, w + 0.02 * s), (u + 0.105 * s, w + 0.04 * s), (u - 0.14 * s, w + 0.04 * s)], col, 0.012),
            disc(u - 0.035 * s, w - 0.01 * s, 0.013 * s, INK, 0.011, 8), disc(u + 0.035 * s, w - 0.01 * s, 0.013 * s, INK, 0.011, 8), flat([(u - 0.04 * s, w - 0.06 * s), (u + 0.04 * s, w - 0.06 * s), (u + 0.04 * s, w - 0.05 * s), (u - 0.04 * s, w - 0.05 * s)], INK, 0.011)]


def cv_police():
    a = Arch("cv_police")
    # ---- the ground it stands on
    s_, c_ = steps(-2.3, 2.3, D2 + 2.4, Z0, 1, CONC, n=1, run=0.34)
    o = [bx(-W2 - 0.2, W2 + 0.2, -D2 - 0.2, D2 + 0.2, -0.3, Z0 - 0.02, CONC), bx(-5.0, 5.0, -1.4, D2 - 0.1, Z0 - 0.02, Z0, LOBBY), bx(-W2 + 0.1, -5.0, -D2 + 0.1, D2 - 0.1, Z0 - 0.02, Z0, PARQUET), bx(5.0, W2 - 0.1, -D2 + 0.1, D2 - 0.1, Z0 - 0.02, Z0, CELL),
         bx(-5.0, 5.0, -D2 + 0.1, -1.4, Z0 - 0.02, Z0, T("bathtile", 1.6, "#E9E2D2", rough=0.6, grime=0.4)), bx(-3.9, 3.9, D2 + 0.2, D2 + 2.4, -0.2, Z0, CONC, bevel=0.02)]
    a.part("Floor", o + s_, col=[(0, 0, Z0 / 2 - 0.05, 2 * W2 + 0.4, 2 * D2 + 0.4, Z0 + 0.1), (0, D2 + 1.3, Z0 / 2 - 0.05, 7.8, 2.2, Z0 + 0.1)] + c_,
           walk=[slope(-2.3, 2.3, D2 + 2.4, Z0, 1, 0.8, CONC), slope(2.5, 3.9, D2 + 2.4, Z0, 1, 2.4, CONC)], fixed=True)
    o = [raw([(2.5, D2 + 2.4, Z0), (3.9, D2 + 2.4, Z0), (3.9, D2 + 4.8, 0.02), (2.5, D2 + 4.8, 0.02), (2.5, D2 + 2.4, 0), (3.9, D2 + 2.4, 0)], [(0, 1, 2, 3), (0, 3, 4), (1, 5, 2)], CONC, "Ramp"), words("PIANOS: THIS WAY UP", (3.2, D2 + 2.42, 0.17), 0.09, INK)]
    a.part("Ramp", o, col=None, fixed=True)

    # ---- the walls, bay by bay
    def lined(axis, at, u0, u1, holes, flip=False):
        q, c = wall(axis, at, 0.3, u0, u1, 0.0, H, BRK, holes, inner=(PLAS, None) if not flip else (None, PLAS))
        # (tiles as high as a hand reaches, inside)
        s = -1 if not flip else 1
        cut = sorted([(h_[0], h_[1]) for h_ in holes if h_[2] < Z0 + 1.1])
        x = u0
        for h0, h1 in cut + [(u1, u1)]:
            if h0 > x + 0.02:
                q.append(bx(x, h0, at + s * 0.15, at + s * 0.17, Z0, Z0 + 1.1, DADO) if axis == "x" else bx(at + s * 0.15, at + s * 0.17, x, h0, Z0, Z0 + 1.1, DADO))
            x = h1
        return q, c

    def window(axis, at, u0, u1, z0, z1, out, bars_u=1, bars_z=0, barred=False):
        q = frame(axis, at + out * 0.04, u0, u1, z0, z1, WHITE, w=0.08, deep=0.14, bars_u=bars_u, bars_z=bars_z)
        e = 0.12
        if axis == "x":
            q += [bx(u0 - 0.1, u1 + 0.1, at + min(0.14 * out, 0.26 * out), at + max(0.14 * out, 0.26 * out), z0 - 0.1, z0, CONC), bx(u0 - e, u1 + e, at + min(0.14 * out, 0.2 * out), at + max(0.14 * out, 0.2 * out), z1, z1 + 0.22, CONC)]
            if barred:
                q += [cyl(0.018, z1 - z0, (u0 + (u1 - u0) * (i + 0.5) / 7, at + out * 0.16, (z0 + z1) / 2), BARS, verts=6) for i in range(7)]
        else:
            q += [bx(at + min(0.14 * out, 0.26 * out), at + max(0.14 * out, 0.26 * out), u0 - 0.1, u1 + 0.1, z0 - 0.1, z0, CONC), bx(at + min(0.14 * out, 0.2 * out), at + max(0.14 * out, 0.2 * out), u0 - e, u1 + e, z1, z1 + 0.22, CONC)]
            if barred:
                q += [cyl(0.018, z1 - z0, (at + out * 0.16, u0 + (u1 - u0) * (i + 0.5) / 7, (z0 + z1) / 2), BARS, verts=6) for i in range(7)]
        return q

    names = []
    fronts = [(-W2, -9.0, (-12.2, -9.8, 1.25, 3.1), False), (-9.0, -5.0, (-8.3, -5.9, 1.25, 3.1), False), (-5.0, -1.7, (-4.3, -2.5, 1.0, 3.1), False), (1.7, 5.0, (2.5, 4.3, 1.0, 3.1), False), (5.0, 9.0, (6.3, 7.7, 2.35, 3.1), True), (9.0, W2, (10.3, 11.7, 2.35, 3.1), True)]
    for i, (u0, u1, w, b) in enumerate(fronts):
        o, c = lined("x", D2, u0, u1, [w])
        o += window("x", D2, *w, 1, bars_u=0 if b else 1, barred=b)
        o += [bx(u0, u1, D2 + 0.15, D2 + 0.19, 0.35, 0.75, NAVY), bx(u0, u1, D2 + 0.15, D2 + 0.21, 3.42, 3.62, CONC)]
        a.part("Front%d" % i, o, col=c, made="stone", spec=["burst", 5.0, 1500, [2, 1, 2]])
        names.append("Front%d" % i)
    o, c = lined("x", D2, -1.7, 1.7, [(-1.15, 1.15, Z0, 2.75)])
    o += [bx(s * 1.4 - 0.32, s * 1.4 + 0.32, D2 + 0.15, D2 + 0.5, Z0, 3.35, CONC, bevel=0.03) for s in (-1, 1)] + [bx(-1.95, 1.95, D2 + 0.1, D2 + 0.72, 3.35, 3.7, CONC, bevel=0.03), words("13TH PRECINCT", (0, D2 + 0.73, 3.52), 0.24, INK),
          bx(-1.15, -1.05, D2 - 0.1, D2 + 0.12, Z0, 2.75, NAVY), bx(1.05, 1.15, D2 - 0.1, D2 + 0.12, Z0, 2.75, NAVY), bx(-1.15, 1.15, D2 - 0.1, D2 + 0.12, 2.65, 2.75, NAVY)]
    a.part("Portal", o, col=c + [(s * 1.4, D2 + 0.32, 1.8, 0.64, 0.36, 3.1) for s in (-1, 1)], made="stone", spec=["burst", 5.0, 1200, [2, 1, 3]])
    names.append("Portal")
    # both leaves stand open (one of them has since 1987)
    for s, n in ((-1, "L"), (1, "R")):
        o = frame("y", s * 1.0, D2 + 0.16, D2 + 1.18, Z0 + 0.02, 2.63, NAVY, w=0.11, deep=0.06) + [bx(s * 1.0 - 0.05, s * 1.0 + 0.05, D2 + 0.98, D2 + 1.03, 1.15, 1.65, CHROME), words("PULL" if s < 0 else "PUSH", (s * 0.96, D2 + 0.68, 1.62), 0.13, WHITE, face=(-s, 0)), words("(OR PIVOT)", (s * 0.96, D2 + 0.68, 1.46), 0.085, WHITE, face=(-s, 0))]
        a.part("Door" + n, o, col=[(s * 1.0, D2 + 0.67, 1.46, 0.08, 1.02, 2.3)], made="glass", on=["Portal"], spec=["burst", 2.5, 45, [1, 3, 4]])
        o = [tube([(s * 1.4, D2 + 0.5, 2.75), (s * 1.4, D2 + 0.72, 2.78), (s * 1.4, D2 + 0.78, 2.62)], 0.022, BARS, n=6), sphere(0.17, (s * 1.4, D2 + 0.78, 2.44), L("#4F8DFF", 3.2, "#5E8FE0"), segs=18, rings=12), cyl(0.1, 0.05, (s * 1.4, D2 + 0.78, 2.61), BARS, verts=12)]
        a.part("Lamp" + n, o, made="glass", on=["Portal"], ghost=True)
        a.light(s * 1.4, D2 + 1.1, 2.4, "#5E97FF", 1.6, 6.5, night=True)
    for s, n in ((-1, "L"), (1, "R")):
        for k, (u0, u1) in enumerate(((-D2, 0.0), (0.0, D2))):
            w = [(u0 + 2.2, u0 + 4.8, 1.25, 3.1)] if s < 0 else [(u0 + 1.0, u0 + 2.4, 2.35, 3.1)] if k == 0 else [(u0 + 3.6, u0 + 5.0, 2.35, 3.1)]
            o, c = lined("y", s * W2, u0, u1, w, flip=s < 0)
            o += window("y", s * W2, *w[0], s, bars_u=1 if s < 0 else 0, barred=s > 0)
            o += [bx(min(s * (W2 + 0.15), s * (W2 + 0.19)), max(s * (W2 + 0.15), s * (W2 + 0.19)), u0, u1, 0.35, 0.75, NAVY), bx(min(s * (W2 + 0.15), s * (W2 + 0.21)), max(s * (W2 + 0.15), s * (W2 + 0.21)), u0, u1, 3.42, 3.62, CONC)]
            a.part("Side%s%d" % (n, k), o, col=c, made="stone", spec=["burst", 5.0, 2400, [1, 3, 2]])
            names.append("Side%s%d" % (n, k))
    backs = [(-W2, -7.0, (-11.4, -8.8, 1.25, 3.1), False), (-7.0, -1.0, (-4.2, -2.2, 1.4, 3.0), False), (-1.0, 5.0, None, False), (5.0, 9.0, (6.4, 7.6, 2.5, 3.1), True), (9.0, W2, (10.4, 11.6, 2.5, 3.1), True)]
    for i, (u0, u1, w, b) in enumerate(backs):
        holes = [w] if w else [(1.4, 2.4, Z0, 2.45)]
        o, c = lined("x", -D2, u0, u1, holes, flip=True)
        if w:
            o += window("x", -D2, *w, -1, bars_u=0 if b else 1, barred=b)
        else:
            o += [bx(1.3, 1.4, -D2 - 0.18, -D2 + 0.18, Z0, 2.55, NAVY), bx(2.4, 2.5, -D2 - 0.18, -D2 + 0.18, Z0, 2.55, NAVY), bx(1.3, 2.5, -D2 - 0.18, -D2 + 0.18, 2.45, 2.55, NAVY)]
        o.append(bx(u0, u1, -D2 - 0.19, -D2 - 0.15, 0.35, 0.75, NAVY) if w else bx(u0, 1.3, -D2 - 0.19, -D2 - 0.15, 0.35, 0.75, NAVY))
        a.part("Back%d" % i, o, col=c, made="stone", spec=["burst", 5.0, 1900, [3, 1, 2]])
        names.append("Back%d" % i)
    o = [bx(1.42, 2.38, -D2 - 0.04, -D2 + 0.04, Z0 + 0.01, 2.44, F("#6E7C8C", 0.5)), cyl(0.03, 0.12, (2.26, -D2 + 0.08, 1.35), CHROME, rot=(R90, 0, 0), verts=10), words("EMERGENCY DOUGHNUT EXIT", (1.9, -D2 + 0.045, 1.85), 0.055, WHITE)]
    a.part("BackDoor", o, col=[(1.9, -D2, 1.37, 0.96, 0.08, 2.14)], made="metal", on=["Back2"], spec=["burst", 3.0, 60, [1, 1, 3]])

    # ---- the roof, and what's on it
    white = T("plaster", 3.0, "#F3F2EC", grime=0.1)
    o = [bx(-W2 - 0.15, W2 + 0.15, -D2 - 0.15, D2 + 0.15, H, H + 0.24, T("concrete", 4.0, "#A9ACAC")), bx(-W2 + 0.15, W2 - 0.15, -D2 + 0.15, D2 - 0.15, H - 0.03, H, white)]
    a.part("Roof", o, col=[(0, 0, H + 0.1, 2 * W2 + 0.3, 2 * D2 + 0.3, 0.27)], made="stone", on=names, spec=["burst", 6.0, 9000, [6, 4, 1]])
    for n, (x0, x1, y0, y1) in {"ParF": (-W2 - 0.15, W2 + 0.15, D2 - 0.12, D2 + 0.15), "ParB": (-W2 - 0.15, W2 + 0.15, -D2 - 0.15, -D2 + 0.12), "ParL": (-W2 - 0.15, -W2 + 0.12, -D2 + 0.12, D2 - 0.12), "ParR": (W2 - 0.12, W2 + 0.15, -D2 + 0.12, D2 - 0.12)}.items():
        a.part(n, [bx(x0, x1, y0, y1, H + 0.24, PT - 0.1, BRK), bx(x0 - 0.06, x1 + 0.06, y0 - 0.06, y1 + 0.06, PT - 0.1, PT, NAVY)], col=[((x0 + x1) / 2, (y0 + y1) / 2, (H + 0.24 + PT) / 2, x1 - x0, y1 - y0, PT - H - 0.24)], made="stone", on=["Roof"], spec=["burst", 4.5, 900, [6 if x1 - x0 > 5 else 1, 1 if x1 - x0 > 5 else 4, 1]])
    zs = PT + 0.55
    o = [box((8.6, 0.24, 1.5), (0, D2 + 0.2, zs), NAVY, bevel=0.05, segments=2), letters("POLICE", (0, D2 + 0.335, zs + 0.14), 1.12, L("#EAF2FF", 2.2, "#FFFFFF"), extrude=0.035), words("TO SERVE AND PROTECT THE DOUGHNUTS", (0, D2 + 0.33, zs - 0.55), 0.24, L("#FFD96A", 1.4, "#FFD23F"))]
    o += [bx(x - 0.05, x + 0.05, D2 - 0.5, D2 + 0.1, zs + 0.2, zs + 0.3, STEEL) for x in (-3.6, 0, 3.6)] + [beam((x, D2 - 0.5, zs + 0.25), (x, D2 - 1.3, H + 0.26), 0.07, STEEL) for x in (-3.6, 0, 3.6)]
    a.part("Sign", o, col=[(0, D2 + 0.2, zs, 8.6, 0.26, 1.5)], made="metal", on=["ParF"], spec=["fall", 3.0, 520])
    a.light(0, D2 + 1.6, zs, "#CFE0FF", 1.3, 9.0, night=True)
    zd = 7.9
    o = [bx(-1.5, 1.5, 3.4, 5.6, H + 0.24, H + 0.4, STEEL)] + [beam((x, y, H + 0.4), (0.12 * (1 if x > 0 else -1), 4.5, zd - 2.95), 0.12, STEEL) for x in (-1.35, 1.35) for y in (3.55, 5.45)] + [cyl(0.24, 0.4, (0, 4.5, zd - 2.85), BARS, verts=16), torus(0.95, 0.045, (0, 4.5, H + 1.05), STEEL)]
    a.part("Stand", o, col=[(0, 4.5, H + 1.0, 1.9, 1.5, 1.5)], made="metal", on=["Roof"], spec=["burst", 6.0, 500, [2, 2, 1]])
    a.part("Doughnut", turned(doughnut(1.85, 0.86), 0, (0, 4.5, zd)), col=[(0, 4.5, zd, 5.3, 1.7, 5.3)], made="wood", at=(0, 4.5, zd), turns=[0, 0, 1, 0.07], on=["Stand"], spec=["fall", 2.0, 700])
    for i, (x, y) in enumerate(((-8.5, -2.5), (6.5, -3.0))):
        o = [box((2.0, 1.5, 1.1), (x, y, H + 0.85), F("#C3C9CC", 0.4, 0.4), bevel=0.04, segments=1), cyl(0.52, 0.06, (x, y, H + 1.43), DARK, verts=24)] + [bx(x - 0.98, x + 0.98, y + 0.75, y + 0.77, H + 0.45 + k * 0.14, H + 0.52 + k * 0.14, DARK) for k in range(6)]
        a.part("Unit%d" % i, o, col=[(x, y, H + 0.85, 2.0, 1.5, 1.2)], made="metal", on=["Roof"], spec=["fall", 3.0, 260])
    # the mast
    x, y, hm = -10.6, -5.0, 9.5
    o = []
    leg = [(x + math.cos(rad(90 + k * 120)) * 0.45, y + math.sin(rad(90 + k * 120)) * 0.45) for k in range(3)]
    top = [(x + (px - x) * 0.25, y + (py - y) * 0.25) for px, py in leg]
    for k in range(3):
        o.append(beam((leg[k][0], leg[k][1], H + 0.2), (top[k][0], top[k][1], H + hm), 0.07, REDP))
        for j in range(8):
            t0, t1 = j / 8, (j + 1) / 8
            p = [leg[k][d] + (top[k][d] - leg[k][d]) * t0 for d in (0, 1)]
            q = [leg[(k + 1) % 3][d] + (top[(k + 1) % 3][d] - leg[(k + 1) % 3][d]) * t1 for d in (0, 1)]
            o.append(beam((p[0], p[1], H + 0.2 + (hm - 0.2) * t0), (q[0], q[1], H + 0.2 + (hm - 0.2) * t1), 0.035, WHITE if j % 2 else REDP))
    o += [cyl(0.03, 1.6, (x, y, H + hm + 0.8), STEEL, verts=6), sphere(0.11, (x, y, H + hm + 1.65), B("#FF3A2A", 4.0, "blink"), segs=10, rings=6)]
    dish = spin([(0.0, 0.0), (0.25, 0.03), (0.5, 0.13), (0.7, 0.28), (0.72, 0.3), (0.5, 0.17), (0.25, 0.07), (0.0, 0.04)], WHITE, axis="y", at=(x + 0.2, y + 0.35, H + 5.6), steps=24)
    o += [dish, beam((x + 0.2, y + 0.3, H + 5.6), (x + 0.2, y + 0.85, H + 5.6), 0.03, STEEL)]
    a.part("Mast", o, col=[(x, y, H + hm / 2, 0.5, 0.5, hm)], made="metal", on=["Roof"], spec=["burst", 5.0, 380, [1, 1, 5]])

    # ---- the walls inside
    def inside(axis, at, u0, u1, holes, name, on=("Roof",)):
        q, c = wall(axis, at, 0.16, u0, u1, Z0, H - 0.03, PLAS, holes)
        cut = sorted([(h_[0], h_[1]) for h_ in holes if h_[2] < Z0 + 1.1])
        for s in (-1, 1):
            x = u0
            for h0, h1 in cut + [(u1, u1)]:
                if h0 > x + 0.02:
                    y0, y1 = sorted((at + s * 0.08, at + s * 0.1))
                    q.append(bx(x, h0, y0, y1, Z0, Z0 + 1.1, DADO) if axis == "x" else bx(y0, y1, x, h0, Z0, Z0 + 1.1, DADO))
                x = h1
        for h0, h1, z0, z1 in holes:
            if z0 <= Z0 + 0.01:
                f = NAVY
                for p0, p1, r0, r1 in ((h0 - 0.07, h0, z0, z1 + 0.07), (h1, h1 + 0.07, z0, z1 + 0.07), (h0 - 0.07, h1 + 0.07, z1, z1 + 0.07)):
                    q.append(bx(p0, p1, at - 0.11, at + 0.11, r0, r1, f) if axis == "x" else bx(at - 0.11, at + 0.11, p0, p1, r0, r1, f))
            else:
                q += frame(axis, at, h0, h1, z0, z1, NAVY, w=0.06, deep=0.2, bars_u=1)
        a.part(name, q, col=c, made="wood", spec=["burst", 3.5, 420, [1 if axis == "y" else 3, 3 if axis == "y" else 1, 2]])

    inside("y", -5.0, -D2 + 0.15, -1.4, [(-4.6, -3.5, Z0, 2.45)], "WallL0")
    inside("y", -5.0, -1.4, D2 - 0.15, [(-0.6, 1.4, 1.4, 2.7), (2.6, 3.8, Z0, 2.45)], "WallL1")
    inside("y", 5.0, -D2 + 0.15, -1.4, [], "WallR0")
    inside("y", 5.0, -1.4, D2 - 0.15, [(3.6, 4.8, Z0, 2.45)], "WallR1")
    inside("x", -1.4, -5.0, 5.0, [(-4.3, -3.2, Z0, 2.45)], "WallM")

    # ---- the lobby: the counter, what's on the wall behind it, somewhere to wait
    o = [bx(-4.2, 3.3, 0.6, 1.2, Z0 + 0.06, Z0 + 1.02, OAK), bx(-4.2, 3.3, 0.65, 1.15, Z0, Z0 + 0.06, DARK), bx(-4.3, 3.4, 0.5, 1.32, Z0 + 1.02, Z0 + 1.08, NAVY, bevel=0.015)]
    o += [bx(-4.1 + i * 0.94, -3.35 + i * 0.94, 1.2, 1.22, Z0 + 0.2, Z0 + 0.88, F("#9A6A3C", 0.6)) for i in range(8)]
    o += [cyl(0.075, 0.05, (-0.2, 1.08, Z0 + 1.1), CHROME, r2=0.03, verts=16), cyl(0.012, 0.03, (-0.2, 1.08, Z0 + 1.14), CHROME, verts=8), box((0.34, 0.02, 0.17), (-0.2, 1.2, Z0 + 1.19), PAPER, bevel=0.0), words("RING FOR", (-0.2, 1.212, Z0 + 1.225), 0.05, INK), words("DOUGHNUTS", (-0.2, 1.212, Z0 + 1.165), 0.05, INK)]
    o += [box((0.52, 0.06, 0.36), (1.4, 0.75, Z0 + 1.32), DARK, bevel=0.015), quad((1.63, 0.718, Z0 + 1.17), (1.17, 0.718, Z0 + 1.17), (1.17, 0.718, Z0 + 1.47), (1.63, 0.718, Z0 + 1.47), L("#7FC4FF", 1.0, "#9FD0F0")), cyl(0.09, 0.02, (1.4, 0.78, Z0 + 1.09), DARK, verts=14), cyl(0.02, 0.1, (1.4, 0.78, Z0 + 1.13), DARK, verts=6)]
    o += [box((0.36, 0.5, 0.09), (-2.6, 0.9, Z0 + 1.125), F("#F4C7D6", 0.8), bevel=0.0), words("1 DOZEN", (-2.6, 1.152, Z0 + 1.125), 0.05, INK)] + [torus(0.07, 0.03, (-2.7 + 0.2 * (i % 2), 0.76 + 0.16 * (i // 2), Z0 + 1.19), [ICING, F("#6B3F26", 0.4), DOUGH][i % 3]) for i in range(5)]
    a.part("Counter", o, col=[(-0.45, 0.9, Z0 + 0.54, 7.7, 0.8, 1.08)], made="wood", spec=["burst", 3.5, 380, [6, 1, 2]])
    a.part("Flap", [bx(3.42, 4.9, 0.62, 1.2, Z0 + 1.02, Z0 + 1.07, OAK), bx(4.84, 4.92, 0.6, 1.2, Z0 + 0.9, Z0 + 1.02, DARK)], col=[(4.16, 0.9, Z0 + 1.045, 1.5, 0.6, 0.06)], made="wood", on=["Counter"], spec=["burst", 2.0, 12, [2, 1, 1]])
    y = -1.4 + 0.085
    o = [letters("CRIME DOESN'T PAY", (-0.2, y + 0.02, 3.12), 0.36, NAVY, extrude=0.012), words("(NEITHER DO WE. DOUGHNUTS ARE INCLUDED THOUGH.)", (-0.2, y + 0.015, 2.82), 0.13, NAVY)]
    a.part("Motto", o, made="wood", on=["WallM"], ghost=True)
    for i, (x, col, nm, sub) in enumerate(((-1.9, "#F2D9A8", "JANUARY", "SGT. CRUMB"), (-0.75, "#D9E6F2", "FEBRUARY", "SGT. CRUMB"), (0.4, "#F2D9DE", "MARCH", "A DOUGHNUT"), (1.55, "#DCEBD8", "APRIL", "SGT. CRUMB (AGAIN)"))):
        o = [box((0.62, 0.03, 0.78), (x, y + 0.015, 2.05), DARK, bevel=0.01), bx(x - 0.27, x + 0.27, y + 0.03, y + 0.034, 1.83, 2.39, F(col, 0.8)), words(nm, (x, y + 0.036, 1.76), 0.055, WHITE), words(sub, (x, y + 0.036, 1.695), 0.042, YEL)]
        if i == 2:
            q = [torus(0.13, 0.06, (x, y + 0.05, 2.1), DOUGH, rot=(R90, 0, 0)), torus(0.13, 0.05, (x, y + 0.075, 2.1), ICING, rot=(R90, 0, 0)), bx(x - 0.13, x + 0.13, y + 0.05, y + 0.1, 2.27, 2.33, NAVY), bx(x - 0.17, x + 0.17, y + 0.05, y + 0.14, 2.25, 2.27, INK)]
        else:
            q = [sphere(0.13, (x, y + 0.05, 2.12), F("#D9A37C", 0.8), segs=14, rings=8, scale=(1, 0.4, 1.12)), box((0.3, 0.06, 0.12), (x, y + 0.05, 2.27), NAVY, bevel=0.02), bx(x - 0.17, x + 0.17, y + 0.04, y + 0.12, 2.2, 2.22, INK), bx(x - 0.09, x + 0.09, y + 0.09, y + 0.11, 2.06, 2.1, F("#6B4A30", 0.9)), prism([(-0.24 + x, 1.84), (0.24 + x, 1.84), (0.15 + x, 1.98), (-0.15 + x, 1.98)], "y", y + 0.034, y + 0.07, NAVY)]
        a.part("Month%d" % i, o + q, made="wood", on=["WallM"], ghost=True)
    o = [bx(-1.75, 1.35, 2.2, 2.3, 3.0, 3.42, INK), words("NOW SERVING", (0.55, 2.305, 3.3), 0.12, WHITE), words("YOUR NUMBER", (-0.95, 2.305, 3.3), 0.12, WHITE), words("3", (0.55, 2.305, 3.12), 0.2, L("#FF5A3A", 2.0, "#FF6A4A")), words("8 041 226", (-0.95, 2.305, 3.12), 0.2, L("#FF5A3A", 2.0, "#FF6A4A"))] + [cyl(0.012, H - 3.42, (x, 2.25, (H + 3.42) / 2), STEEL, verts=5) for x in (-1.5, 1.1)]
    a.part("Queue", o, made="metal", on=["Roof"], ghost=True)
    # the wall of the wanted (the lobby's side of the office wall)
    x = -5.0 + 0.1
    o = [bx(x, x + 0.03, 4.15, 6.55, 1.45, 2.95, T("wood", 1.4, "#C79A62")), bx(x, x + 0.045, 4.08, 6.62, 1.38, 1.46, NAVY), bx(x, x + 0.045, 4.08, 6.62, 2.94, 3.02, NAVY), bx(x, x + 0.045, 4.08, 4.16, 1.38, 3.02, NAVY), bx(x, x + 0.045, 6.54, 6.62, 1.38, 3.02, NAVY)]
    o += poster(x + 0.04, 4.62, 2.2, (1, 0), 0.72, 0.96, "WANTED", lambda: _couch(1.05), "HAS ARMS. IS DANGEROUS.", 1.5)
    o += poster(x + 0.04, 5.4, 2.3, (1, 0), 0.66, 0.86, "MISSING", _piano, "LAST SEEN: 3RD FLOOR, GOING DOWN", -2.0, F("#FBE9A8", 0.9))
    o += poster(x + 0.04, 6.14, 2.16, (1, 0), 0.68, 0.94, "WANTED", lambda: _mover(F("#2F7FD0", 0.7), 0, 0.02, 1.5), "ANSWERS TO \"PIVOT!\"", 2.5)
    o += poster(x + 0.041, 5.38, 1.66, (1, 0), 0.5, 0.26, "", lambda: [words("LOST: ONE PATROL CAR", (0, 0.008, 0.05), 0.04, INK), words("(KEYS WERE IN IT)", (0, 0.008, -0.03), 0.034, INK)], "", 1.0, F("#D8ECF6", 0.9))
    a.part("Wanted", o, made="wood", on=["WallL1"], ghost=True)
    o = [box((0.5, 2.6, 0.07), (4.55, 4.0 - 2.4, Z0 + 0.45), OAK, bevel=0.015) if False else box((2.4, 0.5, 0.07), (2.9, 6.45, Z0 + 0.45), OAK, bevel=0.015)] + [bx(x_ - 0.04, x_ + 0.04, 6.25, 6.65, Z0, Z0 + 0.42, BARS) for x_ in (1.9, 2.9, 3.9)] + [box((2.4, 0.05, 0.36), (2.9, 6.74, Z0 + 0.78), OAK, bevel=0.015)]
    a.part("Bench", o, col=[(2.9, 6.45, Z0 + 0.24, 2.4, 0.5, 0.48), (2.9, 6.74, Z0 + 0.72, 2.4, 0.08, 0.5)], made="wood", spec=["burst", 2.5, 60, [4, 1, 2]])
    for x_ in (2.3, 3.4):
        a.spot("waiting", x_, 6.45, Z0 + 0.48, face=(0, -1))

    # ---- the office's own wall of clues (string and all)
    x = -W2 + 0.17
    o = [bx(x, x + 0.03, -1.55, 1.55, 1.3, 2.95, T("wood", 1.4, "#C79A62")), bx(x + 0.03, x + 0.034, -1.5, 1.5, 1.35, 2.9, F("#E9EDE8", 0.8))]
    o += [words("WHO DID IT?", (x + 0.036, 0.0, 2.76), 0.16, REDP, face=(1, 0))]
    for i, col in enumerate(("#2F7FD0", "#D8432F", "#3C9A5B", "#F2B21C")):
        o += poster(x + 0.04, 1.05 - i * 0.7, 2.28, (1, 0), 0.42, 0.5, "", lambda col=col: _mover(F(col, 0.7), 0, 0.03, 1.2), ["\"NOT ME\"", "\"NOT ME\"", "\"PIVOT\"", "\"ASK DANA\""][i], (-3, 2, -1, 4)[i])
    o += poster(x + 0.04, -0.05, 1.66, (1, 0), 0.6, 0.42, "", lambda: _couch(0.8), "THE VICTIM", 0.0)
    for i in range(4):
        o.append(beam((x + 0.05, 1.05 - i * 0.7, 2.06), (x + 0.05, -0.05 + (0.5 - i / 3.0) * 0.3, 1.84), 0.008, REDP))
    a.part("Clues", o, made="wood", on=["SideL0", "SideL1"], ghost=True)

    # ---- custody: two cells behind bars. The left one's lock is a formality
    y = 2.3
    def grating(axis, at, u0, u1, name, gap=None):
        n = int(round((u1 - u0) / 0.135))
        q, c = [], []
        top = H - 0.03
        for i in range(n + 1):
            u = u0 + (u1 - u0) * i / n
            if gap and gap[0] + 0.02 < u < gap[1] - 0.02:
                lo = gap[2]
                q.append(cyl(0.02, top - lo, (u, at, (top + lo) / 2) if axis == "x" else (at, u, (top + lo) / 2), BARS, verts=6))
            else:
                q.append(cyl(0.02, top - Z0, (u, at, (top + Z0) / 2) if axis == "x" else (at, u, (top + Z0) / 2), BARS, verts=6))
        for lo, hi in ((Z0, Z0 + 0.06), (Z0 + 1.1, Z0 + 1.16), (2.45, 2.52), (top - 0.06, top)):
            for p0, p1 in ([(u0, gap[0]), (gap[1], u1)] if gap and lo < 2.4 else [(u0, u1)]):
                q.append(bx(p0, p1, at - 0.035, at + 0.035, lo, hi, BARS) if axis == "x" else bx(at - 0.035, at + 0.035, p0, p1, lo, hi, BARS))
        for p0, p1, lo in ([(u0, gap[0], Z0), (gap[1], u1, Z0), (gap[0], gap[1], gap[2])] if gap else [(u0, u1, Z0)]):
            c.append(((p0 + p1) / 2, at, (lo + top) / 2, p1 - p0, 0.07, top - lo) if axis == "x" else (at, (p0 + p1) / 2, (lo + top) / 2, 0.07, p1 - p0, top - lo))
        a.part(name, q, col=c, made="metal", spec=["burst", 7.0, 260, [3, 1, 1] if axis == "x" else [1, 3, 1]])

    grating("x", y, 5.08, 9.0, "BarsA", (6.3, 7.4, 2.46))
    grating("x", y, 9.0, W2 - 0.15, "BarsB", (10.6, 11.7, 2.46))
    grating("y", 9.0, -D2 + 0.17, y, "BarsMid")

    def gate(name, x0, open_, on):
        q = [bx(x0, x0 + 0.05, -0.025, 0.025, Z0 + 0.03, 2.44, BARS), bx(x0 + 1.02, x0 + 1.07, -0.025, 0.025, Z0 + 0.03, 2.44, BARS)] + [bx(x0, x0 + 1.07, -0.025, 0.025, z, z + 0.05, BARS) for z in (Z0 + 0.03, Z0 + 1.1, 2.39)] + [cyl(0.018, 2.1, (x0 + 0.05 + 0.97 * (i + 1) / 8, 0, 1.38), BARS, verts=6) for i in range(7)] + [box((0.16, 0.1, 0.24), (x0 + 0.98, 0, 1.36), STEEL, bevel=0.015)]
        m = Matrix.Translation((x0, y, 0)) @ Matrix.Rotation(rad(open_), 4, "Z") @ Matrix.Translation((-x0, 0, 0))
        for p in q:
            p.data.transform(m @ p.matrix_world)
            p.matrix_world = Matrix.Identity(4)
        mid = m @ Vector((x0 + 0.53, 0, 1.37))
        a.part(name, q, col=[(mid.x, mid.y, mid.z, 1.07, 0.06, 2.14, (0, 0, rad(open_)))], made="metal", on=[on], spec=["burst", 4.0, 70, [2, 1, 2]])
    gate("GateA", 6.32, 74.0, "BarsA")
    gate("GateB", 10.62, 0.0, "BarsB")
    o = [box((0.62, 0.02, 0.4), (8.2, y + 0.06, 1.95), PAPER, bevel=0.0), words("LOCK BROKEN SINCE 1987.", (8.2, y + 0.073, 2.05), 0.045, INK), words("PLEASE PRETEND.", (8.2, y + 0.073, 1.95), 0.05, REDP), words("- THE MANAGEMENT", (8.2, y + 0.073, 1.85), 0.036, INK)]
    a.part("Note", o, made="wood", on=["BarsA"], ghost=True)
    for i, x_ in enumerate((8.35, 12.3)):
        o = [box((0.9, 2.0, 0.08), (x_, -5.7, Z0 + 0.45), BARS, bevel=0.01), box((0.84, 1.94, 0.13), (x_, -5.7, Z0 + 0.55), F("#D9DEDF" if i else "#C9D3DE", 0.9), bevel=0.04, segments=2), box((0.6, 0.34, 0.12), (x_, -6.45, Z0 + 0.66), WHITE, bevel=0.05, segments=2), bx(x_ - 0.44, x_ + 0.44, -5.6, -4.76, Z0 + 0.6, Z0 + 0.635, F("#5B6E86", 0.95))] + [bx(x_ - 0.42 + dx, x_ - 0.36 + dx, yy, yy + 0.06, Z0, Z0 + 0.42, BARS) for dx in (0, 0.78) for yy in (-6.65, -4.81)]
        a.part("Bunk%d" % i, o, col=[(x_, -5.7, Z0 + 0.32, 0.9, 2.0, 0.64)], made="metal", spec=["shove", 2.5, 60])
    a.spot("toilet", 5.62, -6.2, Z0, face=(0, 1))
    a.spot("toilet", 9.6, -6.2, Z0, face=(0, 1))
    # what they've scratched into the walls
    o = []
    for g in range(9):
        gx, gz = 5.1, 2.35 - (g // 3) * 0.24
        gy = -4.6 + (g % 3) * 0.42
        for k in range(4 if g < 8 else 2):
            o.append(bx(gx, gx + 0.004, gy + k * 0.055, gy + 0.014 + k * 0.055, gz - 0.09, gz + 0.09, INK))
        if g < 8:
            o.append(beam((gx + 0.004, gy - 0.05, gz - 0.07), (gx + 0.004, gy + 0.22, gz + 0.07), 0.012, INK))
    o += [words("3 YEARS OF SOFA THEFT", (5.106, -3.95, 1.52), 0.1, INK, face=(1, 0)), words("DOT, HURRY UP", (7.0, -D2 + 0.176, 2.05), 0.16, INK, face=(0, 1)), words("THE CATERING IS BETTER THAN AT WORK", (7.0, -D2 + 0.176, 1.82), 0.075, INK, face=(0, 1)), words("MIMES HAVE THE RIGHT TO REMAIN SILENT", (11.2, -D2 + 0.176, 2.28), 0.075, INK, face=(0, 1))]
    a.part("Marks", o, made="wood", on=["WallR0", "Back3"], ghost=True)
    # a hole behind a poster: somebody's been busy with a spoon
    x = W2 - 0.172
    rnd = random.Random(5)
    n = 20
    hole = [(-3.4 + (0.42 + rnd.uniform(-0.05, 0.05)) * math.cos(i / n * math.tau), Z0 + 0.62 + (0.42 + rnd.uniform(-0.05, 0.05)) * math.sin(i / n * math.tau)) for i in range(n)]
    q = raw([(x, yy, zz) for yy, zz in hole], [tuple(range(n))], F("#0B0C0E", 1.0), "Hole", out=False)
    if q.data.polygons[0].normal.x > 0:
        q.data.flip_normals()
    o = [q] + poster(x - 0.03, -3.05, Z0 + 1.02, (-1, 0), 1.0, 1.35, "SUNNY", lambda: [flat([(-0.42, -0.5), (0.42, -0.5), (0.42, 0.42), (-0.42, 0.42)], F("#7CC7EC", 0.8)), flat([(-0.42, -0.5), (0.42, -0.5), (0.42, -0.2), (-0.42, -0.14)], F("#F0D79A", 0.9), 0.011), disc(0.2, 0.22, 0.1, YEL, 0.011), flat([(-0.16, -0.24), (-0.12, -0.24), (-0.08, 0.12), (-0.11, 0.12)], F("#8A5A33", 0.9), 0.012), disc(-0.09, 0.15, 0.13, F("#3C9A5B", 0.8), 0.013, 7)], "PALM ISLE: DIG YOUR WAY OUT", 24.0)
    o += [box((0.03, 0.15, 0.008), (x - 0.5, -3.5, Z0 + 0.008), CHROME, bevel=0.0), sphere(0.03, (x - 0.5, -3.4, Z0 + 0.01), CHROME, segs=10, rings=6, scale=(1, 1.4, 0.4))] + [sphere(rnd.uniform(0.03, 0.09), (x - rnd.uniform(0.1, 0.7), -3.4 + rnd.uniform(-0.5, 0.5), Z0 + 0.02), CONC, segs=6, rings=4) for _ in range(14)]
    a.part("Tunnel", o, made="stone", on=["SideR0"], ghost=True)
    # the wall for the photographs, the camera, the ink
    x = W2 - 0.172
    o = [bx(x - 0.02, x, 4.0, 6.2, Z0 + 0.05, 2.75, F("#D5DEE4", 0.8))] + [bx(x - 0.024, x - 0.02, 4.0, 6.2, z, z + (0.018 if k % 2 == 0 else 0.008), INK) for k, z in enumerate([Z0 + 0.9 + i * 0.15 for i in range(11)])]
    o += [words("%d'%d" % (3 + (k // 2), 0 if k % 2 == 0 else 6), (x - 0.026, 6.05, Z0 + 0.96 + k * 0.3), 0.09, INK, face=(-1, 0)) for k in range(6)]
    a.part("Heights", o, made="wood", on=["SideR1"], ghost=True)
    o = [cyl(0.02, 1.1, (9.9, 5.1, Z0 + 0.75), DARK, verts=6)] + [beam((9.9, 5.1, Z0 + 0.75), (9.9 + 0.42 * math.cos(rad(k * 120)), 5.1 + 0.42 * math.sin(rad(k * 120)), Z0), 0.025, DARK) for k in range(3)] + [box((0.3, 0.2, 0.22), (9.9, 5.1, Z0 + 1.4), INK, bevel=0.02), cyl(0.07, 0.16, (10.1, 5.1, Z0 + 1.4), DARK, rot=(0, R90, 0), verts=16), box((0.05, 0.2, 0.1), (9.95, 5.1, Z0 + 1.57), WHITE, bevel=0.01)]
    a.part("Camera", o, col=[(9.9, 5.1, Z0 + 0.8, 0.4, 0.4, 1.6)], made="metal", spec=["shove", 1.5, 8])
    o = [bx(5.9, 7.9, 6.0, 6.7, Z0 + 0.72, Z0 + 0.78, OAK)] + [bx(x_, x_ + 0.06, yy, yy + 0.06, Z0, Z0 + 0.72, BARS) for x_ in (5.94, 7.8) for yy in (6.04, 6.6)] + [box((0.26, 0.18, 0.03), (6.4, 6.3, Z0 + 0.8), DARK, bevel=0.0), box((0.3, 0.4, 0.012), (6.9, 6.3, Z0 + 0.79), PAPER, bevel=0.0), torus(0.07, 0.03, (7.5, 6.35, Z0 + 0.81), ICING)] + [disc_ for disc_ in []]
    a.part("InkTable", o, col=[(6.9, 6.35, Z0 + 0.39, 2.0, 0.7, 0.78)], made="wood", spec=["burst", 2.5, 45, [3, 1, 2]])

    # ---- the evidence room at the back: most of the evidence has been eaten
    o = [words("EVIDENCE", (0.2, -1.4 - 0.1, 2.85), 0.26, REDP, face=(0, -1)), words("DO NOT EAT. AGAIN.", (0.2, -1.4 - 0.1, 2.58), 0.13, INK, face=(0, -1))]
    a.part("EvSign", o, made="wood", on=["WallM"], ghost=True)
    rnd = random.Random(8)
    for k, x0 in enumerate((-1.1, 1.0)):
        x1 = x0 + 1.9
        o = [bx(x_, x_ + 0.05, yy, yy + 0.05, Z0, Z0 + 2.0, BARS) for x_ in (x0, x1 - 0.05) for yy in (-2.05, -1.6)] + [bx(x0, x1, -2.05, -1.55, Z0 + z, Z0 + z + 0.03, STEEL) for z in (0.25, 0.85, 1.45, 1.97)]
        for j, z in enumerate((0.28, 0.88, 1.48)):
            x_ = x0 + 0.12
            while x_ < x1 - 0.4:
                w = rnd.uniform(0.26, 0.42)
                if rnd.random() < 0.6:
                    o += [box((w, 0.36, 0.22), (x_ + w / 2, -1.82, Z0 + z + 0.11), F(rnd.choice(["#F4C7D6", "#E8D9B8", "#CFE0EE"]), 0.85), bevel=0.0), box((w * 0.5, 0.004, 0.07), (x_ + w / 2, -2.004, Z0 + z + 0.13), WHITE, bevel=0.0)]
                else:
                    o.append(torus(0.1, 0.045, (x_ + w / 2, -1.85, Z0 + z + 0.045), rnd.choice([ICING, DOUGH, F("#6B3F26", 0.4)])))
                x_ += w + rnd.uniform(0.05, 0.16)
        a.part("Shelf%d" % k, o, col=[((x0 + x1) / 2, -1.82, Z0 + 1.0, 1.9, 0.5, 2.0)], made="metal", spec=["burst", 2.8, 90, [3, 1, 2]])

    # ---- light
    for i, (x_, y_) in enumerate(((-9.0, 3.4), (-9.0, -3.2), (-2.4, 3.6), (2.4, 3.6), (0.0, -4.4), (7.0, 4.7), (11.0, 4.7), (7.0, -2.4), (11.0, -2.4))):
        o = [box((1.5, 0.34, 0.07), (x_, y_, H - 0.08), WHITE, bevel=0.0), bx(x_ - 0.7, x_ + 0.7, y_ - 0.13, y_ + 0.13, H - 0.125, H - 0.115, G("#F4F8FF", 1.6))]
        a.part("Tube%d" % i, o, made="glass", on=["Roof"], ghost=True)
        if i not in (1, 6):
            a.light(x_, y_, H - 0.5, "#E9F1FF", 1.0, 6.5)

    # ---- the carport: three places, all of them "reserved"
    cx0, cx1 = W2 + 0.9, W2 + 10.5
    o, c = [], []
    for x_ in (cx0 + 0.1, cx0 + 4.8, cx1 - 0.1):
        for yy in (-0.6, 5.2):
            o.append(bx(x_ - 0.08, x_ + 0.08, yy - 0.08, yy + 0.08, 0.0, 2.9, NAVY))
            c.append((x_, yy, 1.45, 0.16, 0.16, 2.9))
    o += [bx(cx0, cx1, yy - 0.07, yy + 0.07, 2.9, 3.08, NAVY) for yy in (-0.6, 5.2)]
    a.part("CarPosts", o, col=c, made="metal", spec=["burst", 4.5, 320, [3, 2, 1]])
    a.part("CarRoof", [roofing([(-1.1, 3.1), (5.8, 3.42)], cx0 - 0.25, cx1 + 0.25, T("metal", 2.2, "#7FA9D6", thin=True), 0.5, 0.05)], col=[((cx0 + cx1) / 2, 2.35, 3.26, cx1 - cx0 + 0.5, 6.9, 0.1, (0.046, 0, 0))], made="metal", on=["CarPosts"], spec=["burst", 4.0, 420, [4, 2, 1]])
    o = [bx(cx0 + 0.2, cx1 - 0.2, 5.3, 5.36, 2.62, 2.92, NAVY), words("OFFICERS ONLY  -  ALSO WHOEVER KEEPS STEALING THESE", (((cx0 + cx1) / 2), 5.365, 2.77), 0.2, WHITE)]
    a.part("CarSign", o, made="metal", on=["CarPosts"], ghost=True)
    for i in range(4):
        x_ = cx0 + 0.3 + i * (cx1 - cx0 - 0.6) / 3
        a.part("Line%d" % i, [bx(x_ - 0.05, x_ + 0.05, -0.8, 5.0, 0.0, 0.012, WHITE)], fixed=True, col=None)
    for i in range(3):
        a.spot("car", cx0 + 1.8 + i * 3.0, 2.2, 0.02, face=(0, 1))

    # ---- the flag, with the arms of the force
    x_, y_ = -6.4, D2 + 5.2
    a.part("Pole", [cyl(0.05, 9.0, (x_, y_, 4.5), WHITE, r2=0.035, verts=12), sphere(0.1, (x_, y_, 9.05), YEL, segs=12, rings=8), cyl(0.32, 0.35, (x_, y_, 0.1), CONC, verts=20), beam((x_ + 0.09, y_, 1.2), (x_ + 0.07, y_, 8.9), 0.012, WHITE)], col=[(x_, y_, 4.5, 0.14, 0.14, 9.0)], made="metal", spec=["topple", 5.0, 160])

    def wave(u, w):
        return 0.16 * u * math.sin(3.4 * u - 0.5 * w)

    def cloth(pts, m, off):
        """What's painted on the flag (or the flag itself): a flat shape cut into strips that follow the cloth."""
        q = raw([(x_ + 0.06 + u, y_ + wave(u, w) + off, 7.2 + w) for u, w in pts], [tuple(range(len(pts)))], m, "Cloth", out=False)
        return q
    nu, nw = 14, 6
    v, f = [], []
    for i in range(nu + 1):
        for j in range(nw + 1):
            u, w = 2.7 * i / nu, 1.65 * j / nw
            v.append((x_ + 0.06 + u, y_ + wave(u, w), 7.2 + w - 0.1 * u * 0.4))
    for i in range(nu):
        for j in range(nw):
            f.append((i * (nw + 1) + j, (i + 1) * (nw + 1) + j, (i + 1) * (nw + 1) + j + 1, i * (nw + 1) + j + 1))
    o = [raw(v, f, F("#1D3C70", 0.9, thin=True), "Flag", smooth=True, out=False)]
    for s in (-1, 1):
        # a doughnut, and two brooms crossed under it
        for r0, r1, m in ((0.24, 0.52, F("#F27BA5", 0.8, thin=True)),):
            vv, ff = [], []
            for i in range(28):
                a_ = i / 28 * math.tau
                for r in (r0, r1):
                    u, w = 1.35 + r * math.cos(a_), 0.86 + r * math.sin(a_)
                    vv.append((x_ + 0.06 + u, y_ + wave(u, w) + s * 0.012, 7.2 + w - 0.04 * u))
            for i in range(28):
                j = (i + 1) % 28
                ff.append((i * 2, i * 2 + 1, j * 2 + 1, j * 2))
            o.append(raw(vv, ff, m, "Emblem", out=False))
    a.part("Flag", o, made="wood", on=["Pole"], ghost=True)
    # what's painted on the side that looks at the car park
    a.part("Plea", [letters("HAVE YOU SEEN OUR CARS?", (-W2 - 0.16, 0.0, 4.4), 0.34, WHITE, face=(-1, 0), extrude=0.012)], made="stone", on=["ParL"], ghost=True)

    # ---- who and what goes where
    a.spot("cell", 7.6, -1.2, Z0, face=(0, 1))
    a.spot("sergeant", -0.9, 0.0, Z0, face=(0, 1))
    a.spot("clerk", 1.9, 0.0, Z0, face=(0, 1))
    a.spot("visitor", -0.6, 1.95, Z0, face=(0, -1))
    a.spot("queue", -0.3, 3.1, Z0, face=(0, -1))
    a.spot("inmate", 11.2, -1.0, Z0, face=(0, 1))
    a.spot("guard", 8.4, 4.0, Z0, face=(-1, -0.6))
    for x_, y_, f in ((-11.0, 4.6, (0, -1)), (-7.4, 4.6, (0, -1)), (-7.4, -4.9, (0, 1))):
        a.spot("desk", x_, y_, Z0, face=f)
    a.spot("clues", -11.6, 0.1, Z0, face=(-1, 0))
    a.spot("cabinet", -12.45, -4.6, Z0, face=(1, 0))
    a.spot("cabinet", -12.45, -5.3, Z0, face=(1, 0))
    a.spot("cooler", -5.45, 0.2 - 2.2, Z0, face=(-1, 0))
    a.spot("plant", -4.4, 1.9, Z0, face=(1, 0))
    a.spot("plant", -4.4, 6.4 - 3.0, Z0, face=(1, 0)) if False else None
    a.spot("clock", 2.9, -1.4 + 0.09, 2.6, face=(0, 1))
    a.spot("flag", -4.5, -0.9, Z0, face=(0, 1))
    a.spot("table", -1.2, -4.6, Z0, face=(0, 1))
    a.spot("snacker", -1.2, -5.45, Z0, face=(0, 1))
    a.spot("coffee", 4.4, -5.0, Z0, face=(-1, 0))
    a.spot("fridge", 4.45, -3.4, Z0, face=(-1, 0))
    a.spot("vault", 0.0, -D2 + 0.4, Z0, face=(0, 1)) if False else None
    a.spot("smoker", -3.4, D2 + 1.3, Z0, face=(0.3, 1))
    a.save()


ALL = {"cv_police": cv_police}

if __name__ == "__main__":
    main(ALL)
