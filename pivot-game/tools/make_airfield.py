"""The rest of the airport: hangars, cargo hall, fire station, clubhouse, masts, radar, tanks... (see arch_kit.py)

    cd pivot-game/tools; ONLY=ap_school blender -b --python make_airfield.py
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from arch_kit import *  # noqa: E402,F401,F403
from make_airport import (ALUM, BUTTONS, CARPET, CHECK, CONC, CONC2, DARK, GREY, INKB, LAMP, PALE, RED, RENDER, RUB, SCREEN, SCREEN2, SIGNY, STEEL, TEAL, WHITE,  # noqa: E402,F401
                          WOOD, YELLOW, seats_row)

GIRD = F("#7F8A92", 0.5, 0.45)
TIMBER = T("wood", 1.4, "#C89A64", grime=0.3)
OLDWOOD = T("wood", 1.4, "#8A6A4A", grime=0.5)


def sheet(xa, xb, y, z0, top, m, face, n=6):
    """A flat lining in the plane y, from z0 up to top(x)."""
    v = []
    for i in range(n + 1):
        x = xa + (xb - xa) * i / n
        v += [(x, y, z0), (x, y, max(top(x), z0 + 0.01))]
    f = [(2 * i, 2 * i + 2, 2 * i + 3, 2 * i + 1) if face < 0 else (2 * i, 2 * i + 1, 2 * i + 3, 2 * i + 2) for i in range(n)]
    return raw(v, f, m, "Sheet", out=False)


def hangar(name, W, D, col, title, sub, fill, eave=5.6, rise=3.6, floor=None, trim=WHITE, n=4, doors=3, band="#F1EFE8", lining="#E6E2D6"):
    """An open hangar with a round roof: `W` wide, `D` deep, its front (+y) on the apron."""
    a = Arch(name)
    skin = T("metal", 2.2, col, thin=True)
    lin = T("metal", 3.0, lining, rough=1.3, grime=0.25)
    H2 = W / 2
    R = (H2 * H2 + rise * rise) / (2 * rise)
    top = lambda x: eave + rise - R + math.sqrt(max(R * R - x * x, 0.0))  # noqa: E731
    xs = [-H2 - 0.45 + (W + 0.9) * i / 20 for i in range(21)]
    y0, y1 = -D / 2, D / 2
    step = D / n
    fl = floor or T("concrete", 4.0, "#C9CDCF", rough=0.55, grime=0.35)
    o = [bx(-H2, H2, y0, y1 + 0.4, -0.06, 0.03, fl)]
    for s in (-1, 1):
        o.append(bx(s * 1.2 - 0.06, s * 1.2 + 0.06, y0 + 5.0, y1 + 0.4, 0.03, 0.034, YELLOW))
        o.append(bx(-H2 + 0.6, H2 - 0.6, y1 - 0.12 + s * 0.14, y1 - 0.08 + s * 0.14, 0.03, 0.045, STEEL))
    a.part("Floor", o, col=[(0, 0.2, -0.02, W, D + 0.4, 0.1)], fixed=True)
    for i in range(n + 1):
        y = y0 + step * i
        y = min(max(y, y0 + 0.2), y1 - 0.45)
        o = []
        for s in (-1, 1):
            x = s * (H2 - 0.22)
            o.append(hbeam((x, y, 0.03), (x, y, eave + 0.1), 0.24, 0.3, GIRD, up=Vector((1, 0, 0))))
            o.append(box((0.42, 0.42, 0.05), (x, y, 0.05), GIRD, bevel=0.0))
            o.append(beam((x, y, eave - 1.4), (s * (H2 - 1.8), y, top(H2 - 1.8) - 0.75), 0.12, GIRD))
        arc = [-H2 + 0.2 + (W - 0.4) * j / 16 for j in range(17)]
        hi = [Vector((x, y, top(x) - 0.10)) for x in arc]
        lo = [Vector((x * 0.985, y, top(x) - 0.10 - 0.62 * (1.0 - (abs(x) / H2) ** 6))) for x in arc]
        o += [sweep(hi, 0.14, 0.10, GIRD, bev=0.0), sweep(lo, 0.14, 0.10, GIRD, bev=0.0)]
        for j in range(16):
            o.append(beam(lo[j], hi[j + 1], 0.06, GIRD) if j % 2 else beam(hi[j], lo[j + 1], 0.06, GIRD))
        a.part("Frame%d" % i, o, col=[(s * (H2 - 0.22), y, eave / 2, 0.3, 0.3, eave) for s in (-1, 1)], made="metal", spec=["burst", 7.0, 1300, [3, 2, 1]])
    for i in range(n):
        ya, yb = y0 + step * i - (0.3 if i == 0 else 0.0), y0 + step * (i + 1) + (0.55 if i == n - 1 else 0.0)
        o = [turned(roofing([(x, top(x) if abs(x) < H2 else eave - (abs(x) - H2) * 1.2) for x in xs], ya, yb, skin, pitch=0.7, deep=0.05))]
        o[0].data.flip_normals()
        inn = [-H2 + 0.12 + (W - 0.24) * j / 16 for j in range(17)]
        o.append(raw([(x, y, top(x) - 0.045) for x in inn for y in (ya, min(yb, y1 - 0.2))], [(2 * j, 2 * j + 1, 2 * j + 3, 2 * j + 2) for j in range(16)], lin, "Lining", smooth=True, out=False))
        for x in (-H2 * 0.45, H2 * 0.45):       # skylights
            zz = top(x) + 0.09
            sl = (top(x + 0.5) - top(x - 0.5))
            o.append(raw([(x - 0.8, ya + 0.9, zz - sl * 0.8), (x + 0.8, ya + 0.9, zz + sl * 0.8), (x + 0.8, yb - 0.9, zz + sl * 0.8), (x - 0.8, yb - 0.9, zz - sl * 0.8)], [(0, 1, 2, 3)], L("#5A6B8C", 0.2, "#DDEFFA"), "Sky", out=False))
            o.append(raw([(x - 0.8, ya + 0.9, zz - sl * 0.8 - 0.17), (x - 0.8, yb - 0.9, zz - sl * 0.8 - 0.17), (x + 0.8, yb - 0.9, zz + sl * 0.8 - 0.17), (x + 0.8, ya + 0.9, zz + sl * 0.8 - 0.17)], [(0, 1, 2, 3)], L("#5A6B8C", 0.3, "#DDEFFA"), "Sky", out=False))
        for x in (-H2 * 0.3, H2 * 0.3):         # a lamp on a rod
            ym = (ya + yb) / 2
            zl = top(x) - 1.5
            o += [cyl(0.02, 1.5, (x, ym, zl + 0.75), DARK, verts=5), spin([(0.06, 0.34), (0.14, 0.22), (0.42, 0.0), (0.40, 0.0), (0.12, 0.2)], trim, axis="z", at=(x, ym, zl - 0.2), steps=18),
                  spin([(0.0, 0.0), (0.12, 0.03), (0.13, 0.12), (0.05, 0.2)], G("#FFEFC8", 2.2), axis="z", at=(x, ym, zl - 0.18), steps=12)]
        cs = []
        for j in range(5):
            xa, xb = -H2 + W * j / 5, -H2 + W * (j + 1) / 5
            za, zb = top(xa), top(xb)
            cs.append(((xa + xb) / 2, (ya + yb) / 2, (za + zb) / 2 + (0.28 if j in (1, 3) else 0.35 if j == 2 else 0.2), math.hypot(xb - xa, zb - za), yb - ya, 0.2, (0, -math.atan2(zb - za, xb - xa), 0)))
        a.part("Roof%d" % i, o, col=cs, made="metal", on=["Frame%d" % i, "Frame%d" % (i + 1)], spec=["burst", 5.0, 2200, [3, 1, 2]])
    # the sides: a foot of brick, sheet, a band of windows
    foot = T("brick", 2.0, "#E8D8CC")
    for s, nm in ((-1, "L"), (1, "R")):
        for i in range(n):
            ya, yb = y0 + step * i, y0 + step * (i + 1)
            x = s * H2
            o = [bx(x - 0.12, x + 0.12, ya, yb, 0.0, 1.0, foot), bx(x - 0.15, x + 0.15, ya, yb, 1.0, 1.06, CONC2)]
            o += [ribbed((x, ya), (x, yb), 1.06, 2.9, skin), ribbed((x, ya), (x, yb), 4.2, eave + 0.05, skin)]
            for z0, z1 in ((1.06, 2.9), (4.2, eave + 0.05)):
                q = quad((x - s * 0.07, ya, z0), (x - s * 0.07, yb, z0), (x - s * 0.07, yb, z1), (x - s * 0.07, ya, z1), lin)
                if q.data.polygons[0].normal.x * s > 0:
                    q.data.flip_normals()
                o.append(q)
            o += frame("y", x, ya + 0.1, yb - 0.1, 2.9, 4.2, trim, bars_u=max(1, int(step / 1.3)), deep=0.16)
            a.part("Wall%s%d" % (nm, i), o, col=[(x, (ya + yb) / 2, eave / 2, 0.24, yb - ya, eave)], made="metal", spec=["burst", 4.0, 700, [1, 2, 3]])
    k = 4
    for i in range(k):
        xa, xb = -H2 + W * i / k, -H2 + W * (i + 1) / k
        y = y0
        o = []
        cl = []
        if i == 1:            # with a little door in it
            dx = (xa + xb) / 2
            for u0, u1 in ((xa, dx - 0.55), (dx + 0.55, xb)):
                o += [bx(u0, u1, y - 0.12, y + 0.12, 0.0, 1.0, foot), ribbed((u0, y), (u1, y), 1.0, 2.3, skin)]
                cl.append(((u0 + u1) / 2, y, 1.15, u1 - u0, 0.24, 2.3))
            for u0, u1 in ((xa, dx - 0.55), (dx + 0.55, xb)):
                o.append(sheet(u0, u1, y + 0.07, 1.0, lambda x: 2.3, lin, 1, 1))
            o += [ribbed((xa, y), (xb, y), 2.3, lambda x, _: top(x), skin), sheet(xa, xb, y + 0.07, 2.3, lambda x: top(x) - 0.03, lin, 1)] + frame("x", y, dx - 0.55, dx + 0.55, -0.05, 2.32, trim, glass=False, deep=0.3)
            zt = min(top(xa), top(xb))
            cl.append(((xa + xb) / 2, y, (2.3 + zt) / 2, xb - xa, 0.24, zt - 2.3))
        else:
            o += [bx(xa, xb, y - 0.12, y + 0.12, 0.0, 1.0, foot), ribbed((xa, y), (xb, y), 1.0, lambda x, _: top(x), skin), sheet(xa, xb, y + 0.07, 1.0, lambda x: top(x) - 0.03, lin, 1)]
            zt = min(top(xa), top(xb))
            cl.append(((xa + xb) / 2, y, zt / 2, xb - xa, 0.24, zt))
        a.part("Back%d" % i, o, col=cl, made="metal", spec=["burst", 4.0, 800, [3, 3, 1]])
    # the front: the gable with the name on it, doors run back to either side
    y = y1
    zg = eave - 0.05
    o = [ribbed((-H2, y - 0.2), (H2, y - 0.2), zg, lambda x, _: top(x), skin), sheet(-H2, H2, y - 0.23, zg, lambda x: top(x) - 0.03, lin, -1, 16), bx(-H2, H2, y - 0.42, y + 0.06, zg - 0.22, zg + 0.02, trim)]
    n_ = 16
    arc = [(-H2 - 0.45 + (W + 0.9) * j / n_) for j in range(n_ + 1)]
    o.append(sweep([(x, y + 0.5, (top(x) if abs(x) < H2 else eave - (abs(x) - H2) * 1.2) - 0.02) for x in arc], 0.10, 0.42, F(band, 0.5), bev=0.0))
    w = min(W - 4.0, len(title) * 0.92 + 1.2)
    o += [bx(-w / 2, w / 2, y - 0.12, y + 0.02, zg + 0.35, zg + 1.65, F(band, 0.5), bevel=0.03), letters(title, (0, y + 0.035, zg + 1.0 + (0.12 if sub else 0.0)), 0.95 if sub else 1.05, F(col if band != "#1B1D22" else "#E8C15A", 0.5), face=(0, 1), extrude=0.02)]
    if sub:
        o.append(words(sub, (0, y + 0.03, zg + 0.52), 0.26, INKB if band != "#1B1D22" else WHITE, face=(0, 1)))
    for x in (-w * 0.32, 0, w * 0.32):
        o += [tube([(x, y, zg + 1.75), (x, y + 0.5, zg + 2.05), (x, y + 0.75, zg + 1.95)], 0.02, DARK, n=5), box((0.36, 0.16, 0.10), (x, y + 0.75, zg + 1.9), DARK, bevel=0.0), box((0.32, 0.12, 0.02), (x, y + 0.75, zg + 1.84), LAMP, bevel=0.0)]
    a.part("Gable", o, col=[(0, y - 0.15, (zg + top(H2 * 0.5)) / 2 + 0.3, W * 0.8, 0.4, top(H2 * 0.5) - zg + 0.4)], made="metal", on=["Frame%d" % n], spec=["burst", 4.0, 900, [4, 1, 1]])
    lw = (W * 0.13) if doors else 0
    for s in (-1, 1):
        for j in range(doors):
            x0 = s * (H2 - 0.35) - s * lw / 2 - s * 0.10 * j
            yy = y - 0.05 - 0.14 * j + 0.1
            o = [ribbed((x0 - lw / 2 + 0.06, yy), (x0 + lw / 2 - 0.06, yy), 0.1, zg - 0.25, T("metal", 2.2, band if band != "#1B1D22" else "#3A3E46", thin=True), deep=0.03)]
            o += [bx(x0 - lw / 2, x0 - lw / 2 + 0.08, yy - 0.04, yy + 0.06, 0.06, zg - 0.22, GIRD), bx(x0 + lw / 2 - 0.08, x0 + lw / 2, yy - 0.04, yy + 0.06, 0.06, zg - 0.22, GIRD),
                  bx(x0 - lw / 2, x0 + lw / 2, yy - 0.04, yy + 0.06, 0.06, 0.16, GIRD), bx(x0 - lw / 2, x0 + lw / 2, yy - 0.04, yy + 0.06, zg - 0.32, zg - 0.22, GIRD),
                  bx(x0 - lw / 2 + 0.3, x0 + lw / 2 - 0.3, yy - 0.05, yy + 0.07, 2.2, 3.1, L("#FFE7B0", 1.2, "#22303C"))]
            a.part("Door%s%d" % ("L" if s < 0 else "R", j), o, col=[(x0, yy, zg / 2, lw, 0.12, zg - 0.2)], made="metal", spec=["burst", 4.0, 400, [2, 3, 1]])
    a.light(0, D * 0.2, eave + 0.6, "#FFEBC4", 1.6, max(W, D) * 0.85, night=True)
    a.light(0, -D * 0.25, eave + 0.6, "#FFEBC4", 1.6, max(W, D) * 0.85, night=True)
    fill(a, H2, y0, y1, 0.03)
    a.save()


def bench(a, nm, x, y, w, face, z, busy=0):
    """A workbench against a wall, with tools on a board over it."""
    o = [bx(-w / 2, w / 2, -0.35, 0.35, 0.84, 0.92, TIMBER), bx(-w / 2 + 0.05, w / 2 - 0.05, -0.28, 0.3, 0.2, 0.24, OLDWOOD)]
    for s in (-1, 1):
        for t in (-0.28, 0.28):
            o.append(bx(s * (w / 2 - 0.08) - 0.04, s * (w / 2 - 0.08) + 0.04, t - 0.04, t + 0.04, 0, 0.84, OLDWOOD))
    o.append(bx(-w / 2, w / 2, -0.40, -0.36, 1.15, 2.05, F("#D9C9A8", 0.9)))
    cs = [F("#D8433A", 0.4), STEEL, F("#2F6FB5", 0.4), STEEL, INKB]
    for i in range(int(w / 0.22)):
        x_ = -w / 2 + 0.18 + i * 0.22
        k = (i + busy) % 5
        if k in (0, 2):
            o += [bx(x_ - 0.02, x_ + 0.02, -0.36, -0.33, 1.35, 1.62, cs[k]), bx(x_ - 0.05, x_ + 0.05, -0.36, -0.32, 1.62, 1.72, STEEL)]
        elif k == 1:
            o += [bx(x_ - 0.018, x_ + 0.018, -0.36, -0.34, 1.3, 1.75, STEEL), cyl(0.05, 0.02, (x_, -0.345, 1.76), STEEL, rot=(R90, 0, 0), verts=6)]
        elif k == 3:
            o += [ring(0.05, 0.075, -0.01, 0.01, STEEL, n=10)]
            o[-1].data.transform(Matrix.Translation((x_, -0.345, 1.55)) @ Matrix.Rotation(R90, 4, "X"))
        else:
            o += [bx(x_ - 0.07, x_ + 0.07, -0.36, -0.30, 1.4, 1.6, F("#E0A030", 0.5))]
    o += [bx(-w / 2 + 0.2, -w / 2 + 0.55, -0.1, 0.2, 0.92, 1.08, F("#D8433A", 0.4), bevel=0.02), cyl(0.06, 0.16, (w / 2 - 0.4, 0.05, 1.0), F("#3E8E5A", 0.4), verts=10), bx(w / 2 - 0.85, w / 2 - 0.6, -0.15, 0.1, 0.92, 1.12, STEEL, bevel=0.02),
          cyl(0.03, 0.3, (w / 2 - 0.72, 0.14, 1.04), STEEL, rot=(0, R90, 0), verts=8)]
    a_ = math.degrees(math.atan2(-face[0], face[1]))
    turned(o, a_, (x, y, z))
    dx = abs(face[1]) * w + abs(face[0]) * 0.8
    dy = abs(face[0]) * w + abs(face[1]) * 0.8
    a.part(nm, o, col=[(x, y, z + 0.46, dx, dy, 0.92)], made="wood", spec=["burst", 3.0, 120, [3, 1, 1] if abs(face[1]) > 0.5 else [1, 1, 3]])


def engine(a, nm, x, y, z, turn=0.0):
    """A radial engine on a stand."""
    o = [cyl(0.28, 0.3, (0, 0, 1.05), F("#8E969E", 0.35, 0.8), rot=(R90, 0, 0), verts=18), cyl(0.08, 0.5, (0, 0.3, 1.05), STEEL, rot=(R90, 0, 0), verts=10)]
    for i in range(7):
        am = rad(90 + i * 360 / 7)
        c = Vector((math.cos(am), 0, math.sin(am)))
        for k in range(5):
            p = Vector((0, 0, 1.05)) + c * (0.30 + k * 0.05)
            o.append(cyl(0.105 if k % 2 == 0 else 0.085, 0.03, tuple(p), F("#5C636A", 0.4, 0.7), rot=(0, R90 - am, 0), verts=12))
        p = Vector((0, 0, 1.05)) + c * 0.56
        o.append(cyl(0.08, 0.07, tuple(p), F("#C9CED6", 0.3, 0.8), rot=(0, R90 - am, 0), verts=10))
        q = Vector((0, 0.02, 1.05)) + c * 0.5
        o.append(tube([(0, -0.17, 1.05), tuple(Vector((0, -0.2, 1.05)) + c * 0.3), tuple(q + Vector((0, -0.12, 0)))], 0.02, F("#B8702C", 0.35, 0.8), n=5))
    for s in (-1, 1):
        o += [beam((s * 0.35, -0.1, 0.62), (s * 0.45, 0.45, 0.08), 0.05, F("#D8433A", 0.5)), beam((s * 0.35, -0.1, 0.62), (s * 0.45, -0.55, 0.08), 0.05, F("#D8433A", 0.5)), beam((s * 0.35, -0.1, 0.62), (0, -0.1, 0.95), 0.05, F("#D8433A", 0.5)), beam((s * 0.45, 0.45, 0.08), (s * 0.45, -0.55, 0.08), 0.05, F("#D8433A", 0.5))]
        for t in (0.45, -0.55):
            o.append(cyl(0.05, 0.04, (s * 0.45, t, 0.05), RUB, rot=(0, R90, 0), verts=10))
    turned(o, turn, (x, y, z))
    a.part(nm, o, col=[(x, y, z + 0.8, 1.1, 1.1, 1.6)], made="metal", spec=["shove", 3.0, 160])


def pinup(o, x, y, z, w, h, m, face, ink=None, txt=None):
    """A poster on a wall."""
    along = abs(face[1]) > 0.5
    c = Vector((x, y, z))
    f = Vector((face[0], face[1], 0))
    t = Vector((-f.y, f.x, 0))
    p = [c - t * w / 2 - Vector((0, 0, h / 2)), c + t * w / 2 - Vector((0, 0, h / 2)), c + t * w / 2 + Vector((0, 0, h / 2)), c - t * w / 2 + Vector((0, 0, h / 2))]
    q = quad(*[tuple(v + f * 0.02) for v in p], m)
    if q.data.polygons[0].normal.dot(f) < 0:
        q.data.flip_normals()
    o.append(q)
    for i, line in enumerate(txt or []):
        o.append(words(line, tuple(c + f * 0.026 + Vector((0, 0, h / 2 - (i + 0.75) * h / (len(txt) + 0.5)))), min(h / (len(txt) + 0.5) * 0.62, w / max(len(line), 1) * 1.45), ink or INKB, face=face))
    return along


def fill_school(a, H2, y0, y1, z):
    bench(a, "Bench", H2 - 0.75, -4.0, 3.4, (-1, 0), z)
    engine(a, "Engine", H2 - 1.4, 0.2, z, 60)
    # a class with desks and a board
    o = [bx(-3.4, 1.0, y0 + 0.2, y0 + 0.28, 1.0, 2.6, F("#F4F5F2", 0.25)), bx(-3.5, 1.1, y0 + 0.16, y0 + 0.24, 0.92, 2.68, ALUM)]
    for i, (s, c) in enumerate((("LESSON 1", "#1B1D22"), ("UP  =  GOOD", "#2F6FB5"), ("DOWN  =  SLOWLY", "#D8433A"), ("TREES  =  NO", "#3E8E5A"))):
        o.append(words(s, (-2.1, y0 + 0.285, 2.35 - i * 0.36), 0.24, F(c, 0.6), face=(0, 1)))
    o.append(tube([(-0.7, y0 + 0.29, 1.3), (-0.2, y0 + 0.29, 1.6), (0.3, y0 + 0.29, 2.2), (0.6, y0 + 0.29, 2.3), (0.8, y0 + 0.29, 1.5), (0.7, y0 + 0.29, 1.25)], 0.014, F("#D8433A", 0.6), n=4))
    a.part("Board", o, col=[(-1.2, y0 + 0.24, 1.8, 4.6, 0.16, 1.8)], made="wood", spec=["burst", 2.5, 60, [3, 2, 1]])
    # the simulator: a plane made of crates, on springs
    o = [box((0.95, 2.2, 0.7), (0, 0, 0.95), TIMBER, bevel=0.03, segments=1), box((0.7, 0.8, 0.5), (0, 1.3, 0.92), F("#FFC21F", 0.5), bevel=0.05, segments=1), box((3.6, 0.6, 0.06), (0, 0.5, 1.05), F("#D8433A", 0.5), bevel=0.02, segments=1),
         box((1.3, 0.4, 0.05), (0, -1.25, 1.1), F("#D8433A", 0.5), bevel=0.02, segments=1), box((0.05, 0.5, 0.7), (0, -1.25, 1.45), F("#FFC21F", 0.5), bevel=0.02, segments=1), cyl(0.1, 0.12, (0, 1.75, 0.92), F("#D8433A", 0.4), rot=(R90, 0, 0), verts=12),
         box((1.5, 0.03, 0.14), (0, 1.8, 0.92), OLDWOOD, bevel=0.0, rot=(0, 0.5, 0)), box((0.5, 0.45, 0.06), (0, -0.2, 1.31), INKB, bevel=0.0), box((0.5, 0.06, 0.4), (0, -0.45, 1.45), F("#7A3B32", 0.8), bevel=0.02, segments=1), cyl(0.015, 0.4, (0, 0.15, 1.45), INKB, verts=6)]
    for sx, sy in ((-0.35, -0.8), (0.35, -0.8), (-0.35, 0.8), (0.35, 0.8)):
        o.append(tube([(sx + 0.09 * math.cos(t * 0.9), sy + 0.09 * math.sin(t * 0.9), 0.05 + 0.55 * t / 34) for t in range(35)], 0.016, STEEL, n=5))
    o.append(box((1.3, 2.4, 0.06), (0, 0, 0.03), F("#3A4148", 0.8), bevel=0.0))
    o.append(words("SIMULATOR", (0.48, 0.0, 0.95), 0.24, INKB, face=(1, 0)))
    turned(o, 25, (-H2 + 2.8, -3.6, z))
    a.part("Simulator", o, col=[(-H2 + 2.8, -3.6, z + 0.7, 1.4, 2.6, 1.4, (0, 0, rad(25)))], made="wood", spec=["shove", 3.0, 140])
    o = []
    # a propeller on the wall, posters
    for s in (0, 1):
        o.append(sweep([(-H2 + 0.3, -0.2 + s * 0.1, 3.0), (-H2 + 0.3, (0.6 if s else -0.8), 3.0), (-H2 + 0.3, (1.3 if s else -1.5), 3.0)], 0.05, 0.2, OLDWOOD, bev=0.3))
    o.append(cyl(0.16, 0.12, (-H2 + 0.3, -0.1, 3.0), F("#C9A04A", 0.3, 0.8), rot=(0, R90, 0), verts=14))
    pinup(o, H2 - 0.2, 4.2, 2.0, 1.1, 1.5, F("#2F6FB5", 0.7), (-1, 0), WHITE, ["LEARN", "TO FLY", "OR AT", "LEAST TO", "LAND"])
    pinup(o, H2 - 0.2, 6.0, 2.0, 1.1, 1.5, F("#FFC21F", 0.7), (-1, 0), INKB, ["DAYS", "WITHOUT", "A TREE:", "0"])
    pinup(o, -H2 + 0.2, 4.4, 2.0, 1.5, 1.1, F("#F1EFE8", 0.7), (1, 0), INKB, ["FLYING IS", "FALLING,", "BUT LATER"])
    a.part("Walls", o, made="wood", on=["WallL1", "WallR3"], ghost=True)
    a.spot("teacher", 1.9, y0 + 1.6, z, face=(-0.4, 1))
    for i in range(3):
        a.spot("desk", -3.0 + i * 1.7, y0 + 3.6, z, face=(0, -1))
        a.spot("student", -3.0 + i * 1.7, y0 + 4.25, z, face=(0, -1))
    a.spot("mechanic", H2 - 2.2, -4.0, z, face=(1, 0))
    a.spot("drum", H2 - 0.7, 2.2, z)
    a.spot("drum", H2 - 0.7, 2.9, z)
    a.spot("lockers", -H2 + 0.5, 1.2, z, face=(1, 0))
    a.spot("chest", H2 - 0.7, -6.4, z, face=(-1, 0))
    a.spot("ladder", 3.6, 2.0, z, face=(1, 0.4))


def fill_circus(a, H2, y0, y1, z):
    bench(a, "Bench", H2 - 0.75, -3.4, 3.0, (-1, 0), z, 2)
    # a cannon
    o = [spin([(0.0, -0.9), (0.42, -0.85), (0.5, -0.6), (0.46, 0.2), (0.38, 1.5), (0.44, 1.55), (0.44, 1.7), (0.34, 1.7), (0.33, 0.0), (0.0, 0.0)], F("#D8433A", 0.35, 0.2), axis="y", steps=22),
         ring(0.0, 0.0, 0, 0, WHITE, n=3) if False else spin([(0.44, 0.35), (0.47, 0.35), (0.47, 0.55), (0.43, 0.55)], SIGNY, axis="y", steps=22), spin([(0.41, 0.95), (0.44, 0.95), (0.44, 1.15), (0.40, 1.15)], SIGNY, axis="y", steps=22)]
    for q in o:
        q.data.transform(Matrix.Translation((0, 0, 1.0)) @ Matrix.Rotation(rad(38), 4, "X"))
    for s in (-1, 1):
        o += [spin([(0.62, -0.05), (0.7, -0.05), (0.7, 0.05), (0.62, 0.05), (0.62, -0.05)], OLDWOOD, axis="x", at=(s * 0.62, -0.1, 0.7), steps=24), cyl(0.1, 0.16, (s * 0.62, -0.1, 0.7), DARK, rot=(0, R90, 0), verts=10)]
        for k in range(4):
            am = k * math.pi / 4
            o.append(beam((s * 0.62, -0.1 - 0.66 * math.cos(am), 0.7 - 0.66 * math.sin(am)), (s * 0.62, -0.1 + 0.66 * math.cos(am), 0.7 + 0.66 * math.sin(am)), 0.05, OLDWOOD))
        o.append(beam((s * 0.45, 0.2, 0.75), (s * 0.3, -1.9, 0.12), 0.12, OLDWOOD))
    o.append(tube([(0, -0.75, 0.62), (0.1, -0.95, 0.75), (0.25, -1.1, 0.7)], 0.02, F("#D9C9A8", 0.9), n=5))
    turned(o, -30, (-H2 + 2.6, 2.4, z))
    a.part("Cannon", o, col=[(-H2 + 2.6, 2.4, z + 0.8, 1.5, 2.6, 1.5, (0, 0, rad(-30)))], made="metal", spec=["shove", 3.5, 420])
    # a stage with stars, a striped cart, hoops
    o = [bx(-3.6, 3.6, y0 + 0.4, y0 + 2.2, 0, 0.42, F("#2F4E8C", 0.7)), bx(-3.7, 3.7, y0 + 0.35, y0 + 2.3, 0.42, 0.5, OLDWOOD)]
    for i in range(7):
        x = -3.2 + i * 1.06
        p = [(x + (0.2 if k % 2 == 0 else 0.085) * math.cos(rad(90 + k * 36)), 0.21 + (0.2 if k % 2 == 0 else 0.085) * math.sin(rad(90 + k * 36))) for k in range(10)]
        o.append(prism(p, "y", y0 + 2.2, y0 + 2.215, SIGNY, "Star"))
    o.append(sweep([(-3.6, y0 + 0.35, 4.2), (0, y0 + 0.35, 4.2), (3.6, y0 + 0.35, 4.2)], 0.08, 0.08, DARK, bev=0.0))
    for i in range(18):       # the curtain
        x = -3.5 + i * 0.41
        o.append(bx(x, x + 0.30, y0 + 0.28 + 0.1 * (i % 2), y0 + 0.34 + 0.1 * (i % 2), 0.5, 4.2, F("#B02A30" if i % 2 else "#C8353A", 0.85)))
    a.part("Stage", o, col=[(0, y0 + 1.3, 0.25, 7.4, 2.0, 0.5)], made="wood", spec=["burst", 4.0, 700, [4, 1, 2]])
    o = [bx(-0.7, 0.7, -0.45, 0.45, 0.35, 1.05, F("#F1EFE8", 0.6)), bx(-0.78, 0.78, -0.53, 0.53, 1.05, 1.12, F("#D8433A", 0.5))]
    for i in range(5):
        o.append(bx(-0.7 + i * 0.28, -0.56 + i * 0.28, -0.46, -0.45, 0.35, 1.05, F("#D8433A", 0.5)))
        o.append(bx(-0.7 + i * 0.28, -0.56 + i * 0.28, 0.45, 0.46, 0.35, 1.05, F("#D8433A", 0.5)))
    for sx in (-1, 1):
        for sy in (-1, 1):
            o.append(cyl(0.02, 1.1, (sx * 0.7, sy * 0.45, 1.65), WHITE, verts=6))
        o.append(cyl(0.3, 0.06, (sx * 0.78, 0, 0.3), DARK, rot=(0, R90, 0), verts=14))
    o += [prism([(-0.9, 2.2), (0.9, 2.2), (0.0, 2.65)], "y", -0.62, 0.62, F("#D8433A", 0.6)), bx(-0.92, 0.92, -0.64, 0.64, 2.12, 2.2, WHITE), box((0.6, 0.5, 0.5), (0, 0, 1.38), W(), bevel=0.0), box((0.5, 0.4, 0.28), (0, 0, 1.27), F("#FFF1B8", 0.9), bevel=0.08, segments=1), words("POP (AND CORN)", (0, 0.47, 0.72), 0.17, INKB, face=(0, 1))]
    turned(o, -75, (H2 - 1.6, 3.4, z))
    a.part("Cart", o, col=[(H2 - 1.6, 3.4, z + 0.6, 1.2, 1.6, 1.2)], made="wood", spec=["burst", 2.5, 90, [2, 2, 2]])
    o = []
    # bunting from side to side
    for y in (-5.0, 0.0, 5.0):
        pts = [Vector((-H2 + 0.4 + (2 * H2 - 0.8) * i / 16, y, 5.4 - 0.9 * math.sin(math.pi * i / 16))) for i in range(17)]
        o.append(tube(pts, 0.012, WHITE, n=4))
        for i in range(16):
            p = (pts[i] + pts[i + 1]) / 2
            o.append(raw([p + Vector((-0.2, 0, 0)), p + Vector((0.2, 0, 0)), p + Vector((0, 0, -0.42))], [(0, 1, 2)], F(["#D8433A", "#FFC21F", "#2F6FB5", "#3E8E5A", "#F1EFE8"][i % 5], 0.8, thin=True), out=False))
    a.part("Bunting", o, made="wood", on=["Frame1", "Frame2", "Frame3"], ghost=True)
    o = []
    pinup(o, -H2 + 0.2, -3.5, 2.0, 1.4, 1.7, F("#B02A30", 0.7), (1, 0), F("#FFE3A0", 0.7), ["THE", "FLYING", "PIANOS", "TODAY 5 PM"])
    pinup(o, -H2 + 0.2, -5.8, 2.0, 1.4, 1.7, F("#2F4E8C", 0.7), (1, 0), WHITE, ["WALK ON", "A WING!", "(HELMETS", "SOLD OUT)"])
    pinup(o, H2 - 0.2, 6.4, 2.0, 1.4, 1.7, F("#FFC21F", 0.7), (-1, 0), INKB, ["LOOP THE", "LOOP THE", "LOOP"])
    a.part("Posters", o, made="wood", on=["WallL1", "WallR3"], ghost=True)
    a.spot("pilot", -1.4, 5.8, z, face=(0.3, 1))
    a.spot("mime", 1.2, y0 + 1.4, 0.53, face=(0, 1))
    a.spot("mechanic", H2 - 2.0, -3.4, z, face=(1, 0))
    a.spot("drum", H2 - 0.7, -6.0, z)
    a.spot("tyres", H2 - 0.9, 0.2, z)
    a.spot("chest", H2 - 0.7, -1.2, z, face=(-1, 0))


def fill_jets(a, H2, y0, y1, z):
    red = T("carpet", 2.0, "#FFFFFF", grime=0.0)
    o = [bx(-1.1, 1.1, 2.0, y1 + 0.4, z, z + 0.012, F("#A8232B", 0.95))]
    a.part("Runner", o, fixed=True)
    # a lounge in the corner: a rug, two sofas, a table with a bucket
    x, y = -H2 + 3.4, y0 + 3.2
    o = [bx(x - 2.4, x + 2.4, y - 1.9, y + 1.9, z, z + 0.012, red)]
    a.part("Rug", o, fixed=True)
    for i, (sx, sy, f) in enumerate(((0, -1.35, 0), (-1.9, 0.2, -90))):
        o = [box((2.0, 0.8, 0.28), (0, 0, 0.26), F("#EDE3D2", 0.7), bevel=0.06, segments=2), box((2.0, 0.24, 0.6), (0, -0.34, 0.62), F("#EDE3D2", 0.7), bevel=0.08, segments=2)]
        for s in (-1, 1):
            o += [box((0.22, 0.8, 0.46), (s * 0.95, 0, 0.45), F("#EDE3D2", 0.7), bevel=0.08, segments=2), box((0.85, 0.6, 0.14), (s * 0.43, 0.06, 0.45), F("#F5EEE2", 0.75), bevel=0.05, segments=2), cyl(0.03, 0.12, (s * 0.85, 0.3, 0.06), F("#C9A04A", 0.3, 0.8), verts=8)]
        o.append(box((0.4, 0.14, 0.4), (0.6, -0.12, 0.66), F("#1F8A8A", 0.8), bevel=0.06, segments=2, rot=(-0.3, 0, 0.2)))
        turned(o, f, (x + sx, y + sy, z))
        a.part("Sofa%d" % i, o, col=[(x + sx, y + sy, z + 0.4, 2.1 if f == 0 else 0.9, 0.9 if f == 0 else 2.1, 0.8)], made="wood", spec=["shove", 2.5, 45])
    o = [cyl(0.5, 0.03, (x, y, 0.42), F("#F1EFE8", 0.1), verts=24), cyl(0.04, 0.4, (x, y, 0.2), F("#C9A04A", 0.25, 0.85), verts=10), cyl(0.28, 0.02, (x, y, 0.01), F("#C9A04A", 0.25, 0.85), verts=18),
         spin([(0.0, 0.0), (0.09, 0.0), (0.12, 0.2), (0.11, 0.2), (0.0, 0.05)], ALUM, axis="z", at=(x - 0.15, y, 0.44), steps=16), cyl(0.035, 0.26, (x - 0.13, y, 0.66), F("#2C5A3A", 0.15), verts=8, rot=(0, 0.25, 0)), cyl(0.018, 0.1, (x - 0.09, y, 0.83), F("#E8C15A", 0.3, 0.6), verts=6, rot=(0, 0.25, 0))]
    for k in range(3):
        px, py = x + 0.18 + 0.1 * (k % 2), y - 0.15 + k * 0.14
        o.append(spin([(0.0, 0.0), (0.03, 0.0), (0.004, 0.01), (0.004, 0.09), (0.022, 0.13), (0.024, 0.2)], W(), axis="z", at=(px, py, 0.435), steps=10))
    for q in o:
        q.data.transform(Matrix.Translation((0, 0, z)))
    a.part("Table", o, col=[(x, y, z + 0.22, 0.9, 0.9, 0.44)], made="glass", spec=["burst", 2.0, 20, [2, 1, 2]])
    # the chandelier. In a hangar.
    o = [cyl(0.02, 1.8, (0, 0, 1.4), F("#C9A04A", 0.3, 0.8), verts=6), sphere(0.16, (0, 0, 0.5), F("#C9A04A", 0.25, 0.85), segs=14, rings=8)]
    for r, zz, k in ((1.1, 0.35, 12), (0.65, 0.05, 8)):
        o.append(torus(r, 0.025, (0, 0, zz), F("#C9A04A", 0.25, 0.85)))
        for i in range(k):
            p = arcp(r, 360.0 * i / k, zz)
            o += [cyl(0.02, 0.14, (p.x, p.y, zz + 0.09), WHITE, verts=6), cyl(0.014, 0.06, (p.x, p.y, zz + 0.19), G("#FFE3A0", 3.0), verts=6), sphere(0.03, (p.x, p.y, zz - 0.08), W(), segs=6, rings=4)]
            if i % 2 == 0:
                o.append(tube([(0, 0, 0.5), (p.x * 0.5, p.y * 0.5, zz - 0.12), (p.x, p.y, zz)], 0.016, F("#C9A04A", 0.25, 0.85), n=5))
    turned(o, 0, (0, y0 + 4.0, 5.4))
    a.part("Chandelier", o, made="glass", on=["Frame1"], spec=["fall", 2.0, 80])
    o = []
    pinup(o, H2 - 0.2, -4.0, 2.1, 2.6, 1.5, F("#1B1D22", 0.3), (-1, 0), F("#E8C15A", 0.4, 0.5), ["PRIVATE JETS", "FOR PEOPLE WITH", "HEAVY SOFAS"])
    pinup(o, -H2 + 0.2, 4.0, 2.1, 2.4, 1.4, F("#1B1D22", 0.3), (1, 0), F("#E8C15A", 0.4, 0.5), ["ASK ABOUT OUR", "SECOND ENGINE"])
    a.part("Posters", o, made="wood", on=["WallL1", "WallR1"], ghost=True)
    for s in (-1, 1):
        for i in range(4):
            a.spot("rope", s * 1.45, 4.0 + i * 1.9, z, face=(0, 1))
    a.spot("chauffeur", 2.4, 6.5, z, face=(-0.3, 1))
    a.spot("rich", -H2 + 3.4, y0 + 1.95, z + 0.52, face=(0, 1))
    a.spot("plant", -H2 + 0.8, y0 + 0.9, z)
    a.spot("plant", H2 - 0.8, y0 + 0.9, z)


def fill_cargo(a, H2, y0, y1, z):
    # a rolling road down the middle, boxes on it
    o = [bx(-H2 + 3.0, H2 - 8.0, -1.0, -0.86, 0.62, 0.74, YELLOW), bx(-H2 + 3.0, H2 - 8.0, 0.36, 0.5, 0.62, 0.74, YELLOW)]
    n = int((2 * H2 - 11.0) / 0.3)
    for i in range(n):
        o.append(cyl(0.05, 1.24, (-H2 + 3.15 + i * 0.3, -0.25, 0.68), STEEL, rot=(R90, 0, 0), verts=8))
    for i in range(6):
        for y in (-0.93, 0.43):
            x = -H2 + 3.2 + i * (2 * H2 - 11.4) / 5
            o.append(bx(x - 0.05, x + 0.05, y - 0.05, y + 0.05, 0, 0.62, DARK))
    card = [T("cardboard", 1.0, "#FFFFFF", grime=0.2), T("cardboard", 1.0, "#E8D2B0", grime=0.2), F("#2F6FB5", 0.6), F("#D8433A", 0.6)]
    x = -H2 + 3.6
    for i, (w, d, h) in enumerate(((0.8, 0.7, 0.6), (0.6, 0.6, 0.9), (1.2, 0.8, 0.5), (0.7, 0.7, 0.7), (0.5, 0.5, 0.5), (1.4, 0.9, 0.8), (0.8, 0.6, 1.1), (0.7, 0.8, 0.4))):
        o.append(box((w, d, h), (x + w / 2, -0.25, 0.74 + h / 2), card[[0, 1, 0, 2, 1, 0, 0, 3][i]], bevel=0.0, rot=(0, 0, 0.12 * ((i % 3) - 1))))
        o.append(box((w + 0.004, 0.07, h + 0.004), (x + w / 2, -0.25, 0.74 + h / 2), F("#C9B48C", 0.5), bevel=0.0, rot=(0, 0, 0.12 * ((i % 3) - 1))))
        x += w + 1.1
    a.part("Rollers", o, col=[(-2.5, -0.25, 0.37, 2 * H2 - 11.0, 1.5, 0.74)], made="metal", spec=["burst", 4.0, 700, [4, 1, 1]])
    # the containers planes carry, a corner cut off
    for i, (x, y, c, t) in enumerate(((H2 - 3.0, -5.6, "#C9CED6", 0), (H2 - 5.4, -5.6, "#C9CED6", 0), (H2 - 3.0, -3.2, "#D9DEE2", 0), (-H2 + 2.6, 6.2, "#C9CED6", 90), (H2 - 2.8, 5.8, "#D9DEE2", 90))):
        p = [(-1.0, 0.12), (0.55, 0.12), (1.0, 0.55), (1.0, 1.62), (-1.0, 1.62)]
        o = [prism(p, "y", -0.76, 0.76, F(c, 0.4, 0.55), "Uld"), bx(-1.02, 0.6, -0.78, 0.78, 0.0, 0.12, F("#8E969E", 0.4, 0.7))]
        for k in range(5):
            xx = -0.9 + k * 0.45
            o.append(bx(xx - 0.02, xx + 0.02, -0.78, 0.78, 0.5 if k == 4 else 0.12, 1.64, F("#8E969E", 0.4, 0.7)))
        o += [bx(-0.8, 0.7, 0.76, 0.775, 0.6, 1.5, F(["#D8433A", "#1F8A8A", "#2F6FB5", "#FFC21F", "#D8433A"][i], 0.6)), words(["FRAGILE", "SOFAS", "ALSO SOFAS", "CAT (1)", "PIANO?"][i], (-0.05, 0.78, 1.05), 0.26, WHITE if i != 3 else INKB, face=(0, 1))]
        turned(o, t, (x, y, z))
        a.part("Uld%d" % i, o, col=[(x, y, z + 0.82, 2.0 if t == 0 else 1.56, 1.56 if t == 0 else 2.0, 1.64)], made="metal", spec=["shove", 3.5, 320])
    # an office behind glass
    ob, cl = wall("x", y0 + 4.0, 0.12, -H2 + 0.3, -H2 + 6.5, z, 2.9, PALE, holes=[(-H2 + 0.9, -H2 + 4.4, 1.0, 2.2), (-H2 + 5.0, -H2 + 6.0, z, 2.2)])
    ob += frame("x", y0 + 4.0, -H2 + 0.9, -H2 + 4.4, 1.0, 2.2, DARK, bars_u=2)
    o2, c2 = wall("y", -H2 + 6.5, 0.12, y0 + 0.2, y0 + 4.0, z, 2.9, PALE)
    ob += o2 + [bx(-H2 + 0.2, -H2 + 6.6, y0 + 0.2, y0 + 4.1, 2.9, 3.0, CONC2), bx(-H2 + 0.6, -H2 + 2.4, y0 + 0.6, y0 + 1.4, z + 0.72, z + 0.76, WOOD), bx(-H2 + 0.7, -H2 + 0.75, y0 + 0.65, y0 + 1.35, z, z + 0.72, DARK), bx(-H2 + 2.25, -H2 + 2.3, y0 + 0.65, y0 + 1.35, z, z + 0.72, DARK),
                box((0.5, 0.05, 0.34), (-H2 + 1.5, y0 + 0.8, z + 1.05), INKB, bevel=0.01, segments=1), bx(-H2 + 1.28, -H2 + 1.72, y0 + 0.826, y0 + 0.83, z + 0.91, z + 1.19, SCREEN2), words("CUSTOMS  (KNOCK LOUDLY)", (-H2 + 3.2, y0 + 4.07, 2.55), 0.26, INKB, face=(0, 1))]
    a.part("Office", ob, col=cl + c2 + [(-H2 + 3.4, y0 + 2.1, 2.95, 6.4, 3.9, 0.1)], made="stone", spec=["burst", 5.0, 1500, [3, 2, 2]])
    a.light(-H2 + 3.2, y0 + 2.0, 2.5, "#FFF1DC", 0.8, 5.0, night=False)
    o = []
    pinup(o, 3.0, y0 + 0.16, 2.6, 3.4, 1.5, F("#FFC21F", 0.6), (0, 1), INKB, ["THIS WAY UP", "(ANY WAY WILL DO)"])
    a.part("Posters", o, made="wood", on=["Back2"], ghost=True)
    for i in range(4):
        a.spot("rack", 0.5 + i * 2.9, y0 + 0.9, z, face=(0, 1))
    a.spot("forklift", H2 - 7.4, 3.6, z, face=(-0.6, 1))
    a.spot("worker", 2.0, 1.3, z, face=(0, -1))
    a.spot("worker", -H2 + 5.5, 1.5, z, face=(0.2, -1))
    a.spot("officer", -H2 + 1.5, y0 + 1.9, z, face=(0, -1))
    a.spot("pallet", 4.6, 5.4, z)
    a.spot("pallet", 1.6, 6.0, z)
    a.spot("pallet", -5.0, 5.0, z)


def ap_school():
    hangar("ap_school", 22.0, 24.0, "#4F86B8", "FLYING SCHOOL", "YOU BREAK IT, YOU BUILD IT", fill_school)


def ap_circus():
    hangar("ap_circus", 22.0, 24.0, "#C8453C", "AIR CIRCUS", "LOOPS  -  SMOKE  -  INSURANCE", fill_circus, band="#FFE9B8", lining="#F3E3C0")


def ap_jets():
    hangar("ap_jets", 26.0, 24.0, "#5B616B", "PRIVATE JETS", None, fill_jets, eave=6.2, lining="#ECE6DA", floor=T("marble", 4.0, "#F4F1EA", grime=0.05), band="#1B1D22", trim=F("#C9A04A", 0.35, 0.7))


def ap_cargo():
    hangar("ap_cargo", 38.0, 21.0, "#5E8C6A", "AIR CARGO", "FRAGILE THINGS, HANDLED ONCE", fill_cargo, eave=6.0, rise=4.0, doors=2)


def ap_firehouse():
    """Three bays with their gates up, a tower to dry the hoses in, a pole to slide down."""
    a = Arch("ap_firehouse")
    W, D, H = 22.0, 18.0, 5.4
    brick, white = T("brick", 2.0, "#F2C9B8"), T("plaster", 3.0, "#F1EFE8", grime=0.3)
    red = F("#C8322E", 0.4)
    H2, y0, y1 = W / 2, -D / 2, D / 2
    o = [bx(-H2, H2, y0, y1 + 0.3, -0.06, 0.03, T("concrete", 4.0, "#B9BEC2", rough=0.6, grime=0.4))]
    for i in range(3):
        x = -5.6 + i * 6.2 - 2.4
        for s in (-1, 1):
            o.append(bx(x + s * 1.7 - 0.06, x + s * 1.7 + 0.06, y0 + 3, y1 + 0.3, 0.03, 0.034, YELLOW))
    a.part("Floor", o, col=[(0, 0.1, -0.02, W, D + 0.3, 0.1)], fixed=True)
    xb = [-H2, -4.9, 1.3, 7.5]              # the bays' edges; the rest is the tower and the stairs
    for i in range(4):                      # piers
        x = xb[i] + (0.35 if i == 0 else 0.0)
        o = [bx(x - 0.35, x + 0.35, y1 - 0.7, y1, 0.0, H + 0.5, brick), bx(x - 0.4, x + 0.4, y1 - 0.75, y1 + 0.05, 0.0, 0.7, CONC2), box((0.3, 0.2, 0.42), (x, y1 + 0.1, 3.4), DARK, bevel=0.03, segments=1), box((0.22, 0.14, 0.3), (x, y1 + 0.14, 3.4), LAMP, bevel=0.02, segments=1)]
        a.part("Pier%d" % i, o, col=[(x, y1 - 0.35, (H + 0.5) / 2, 0.7, 0.7, H + 0.5)], made="stone", spec=["burst", 7.0, 1800, [1, 3, 1]])
    for i in range(3):                      # gates, rolled up; what's over them
        x0, x1 = xb[i] + (0.7 if i == 0 else 0.35), xb[i + 1] - 0.35
        o = [bx(x0, x1, y1 - 0.5, y1 - 0.05, 4.35, H + 0.5, brick), cyl(0.28, x1 - x0, ((x0 + x1) / 2, y1 - 0.85, 4.5), red, rot=(0, R90, 0), verts=14), bx(x0, x1, y1 - 0.65, y1 - 0.58, 4.0, 4.4, red), bx(x0, x1, y1 - 0.06, y1 + 0.02, 4.3, 4.5, WHITE),
             letters("%d" % (i + 1), ((x0 + x1) / 2, y1, 5.15), 0.95, WHITE, face=(0, 1), extrude=0.03)]
        for k in range(5):
            o.append(bx(x0, x1, y1 - 0.66, y1 - 0.655, 4.03 + k * 0.08, 4.05 + k * 0.08, F("#8E2320", 0.5)))
        a.part("Lintel%d" % i, o, col=[((x0 + x1) / 2, y1 - 0.35, 4.95, x1 - x0, 0.6, 1.2)], made="stone", on=["Pier%d" % i, "Pier%d" % (i + 1)], spec=["burst", 5.0, 1200, [3, 1, 1]])
    for nm, ar, hs in (("WallS", ("y", -H2 + 0.15, 0.3, y0 + 0.3, y1 - 0.7, 0.0, H + 0.5), [(-6.0, -3.6, 1.4, 3.0), (-1.2, 1.2, 1.4, 3.0), (3.6, 6.0, 1.4, 3.0)]),
                       ("WallN", ("y", H2 - 0.15, 0.3, y0 + 0.3, y1 - 0.3, 0.0, H + 0.5), [(-6.0, -3.6, 1.4, 3.0), (-0.6, 0.5, 0.0, 2.2)]),
                       ("WallE", ("x", y0 + 0.15, 0.3, -H2, H2, 0.0, H + 0.5), [(-9.0, -6.6, 2.6, 3.9), (-3.2, -0.8, 2.6, 3.9), (2.6, 5.0, 2.6, 3.9), (8.2, 9.3, 0.0, 2.2)]),
                       ("Front", ("x", y1 - 0.15, 0.3, 7.85, H2, 0.0, H + 0.5), [(8.7, 9.8, 0.0, 2.25)])):
        ob, cl = wall(*ar, brick, holes=hs, inner={"WallS": (None, white), "WallN": (white, None), "WallE": (None, white), "Front": (white, None)}[nm])
        for h in hs:
            ob += frame(ar[0], ar[1], h[0], h[1], h[2] if h[2] > 0 else -0.05, h[3], WHITE if h[2] > 0 else red, glass=h[2] > 0, bars_u=1 if h[2] > 0 else 0, bars_z=1 if h[2] > 0 else 0, deep=0.24)
            if h[2] > 0:
                u, zc = (h[0] + h[1]) / 2, (h[2] + h[3]) / 2
                cl.append((u, ar[1], zc, h[1] - h[0], 0.06, h[3] - h[2]) if ar[0] == "x" else (ar[1], u, zc, 0.06, h[1] - h[0], h[3] - h[2]))
        a.part(nm, ob, col=cl, made="stone", spec=["burst", 6.0, 4000, [4, 2, 1] if ar[0] == "x" else [1, 2, 4]])
    # inside: the wall that shuts off the stairs, a floor over half of it, the pole
    ob, cl = wall("y", 7.5, 0.16, y0 + 0.3, y1 - 0.7, 0.0, H, white, holes=[(2.6, 3.7, 0.0, 2.2), (-5.0, -1.4, 3.35, 5.2)])
    a.part("Inner", ob, col=cl, made="stone", spec=["burst", 6.0, 2500, [1, 2, 4]])
    o = [bx(7.5, H2 - 0.3, y0 + 0.3, y1 - 5.6, 3.0, 3.2, white), bx(7.6, H2 - 0.3, y0 + 0.3, y1 - 5.6, 3.2, 3.215, T("wood", 1.6, "#D8B48A", grime=0.1))]
    hole = cyl(0.62, 1.0, (8.6, -2.4, 3.1), CUT, verts=24)
    for q in o:
        boolean(q, hole)
        repaint(q, CUT, white)
    kill(hole)
    o += [cyl(0.05, 5.3, (8.6, -2.4, 2.68), F("#E8C15A", 0.15, 0.95), verts=14), torus(0.64, 0.03, (8.6, -2.4, 3.22), YELLOW), cyl(0.7, 0.12, (8.6, -2.4, 0.09), F("#2F4E8C", 0.9), verts=24, bevel=0.03)]
    for i in range(3):               # beds
        y = y0 + 1.0 + i * 1.5
        o += [bx(8.4, 10.5, y - 0.45, y + 0.45, 3.4, 3.6, F("#F1EFE8", 0.9), bevel=0.04), bx(8.4, 8.5, y - 0.48, y + 0.48, 3.215, 4.1, red), bx(10.45, 10.55, y - 0.48, y + 0.48, 3.215, 3.8, red), bx(8.95, 10.5, y - 0.47, y + 0.47, 3.58, 3.66, F("#B03A34", 0.9), bevel=0.03), bx(8.52, 8.88, y - 0.3, y + 0.3, 3.6, 3.7, WHITE, bevel=0.04)]
    fx, fy = (7.5 + H2 - 0.3) / 2, (y0 + 0.3 + y1 - 5.6) / 2
    a.part("Loft", o, col=[(fx, (y0 + 0.3 - 3.05) / 2 + 0.0, 3.1, H2 - 7.8, -3.05 - y0 - 0.3, 0.2), (9.96, -2.4, 3.1, 1.5, 1.3, 0.2), (7.75, -2.4, 3.1, 0.45, 1.3, 0.2), (fx, (-1.75 + y1 - 5.6) / 2, 3.1, H2 - 7.8, y1 - 5.6 + 1.75, 0.2)], made="wood", on=["Inner", "WallN"], spec=["burst", 5.0, 900, [2, 1, 3]])
    # steps up to it along the wall
    o = []
    n = 14
    for i in range(n):
        y = y1 - 0.9 - i * 0.33
        zt = 3.2 * (i + 1) / n
        o.append(bx(9.5, H2 - 0.3, y - 0.33, y, zt - 0.05, zt, OLDWOOD))
    o += [beam((9.5, y1 - 0.9, 0.1), (9.5, y1 - 0.9 - n * 0.33, 3.15), 0.1, red), tube([(9.5, y1 - 0.9, 1.05), (9.5, y1 - 0.9 - n * 0.33, 4.15)], 0.025, YELLOW, n=6)]
    for i in range(6):
        t = i / 5
        o.append(cyl(0.018, 0.95, (9.5, y1 - 0.9 - n * 0.33 * t, 0.1 + 3.05 * t + 0.5), YELLOW, verts=5))
    ln = math.hypot(n * 0.33, 3.2)
    a.part("Steps", o, col=[(10.1, y1 - 0.9 - n * 0.165, 1.52, 1.2, ln, 0.1, (-math.atan2(3.2, n * 0.33), 0, 0))], made="wood", on=["WallN"], spec=["burst", 3.0, 200, [1, 2, 3]])
    # coats and helmets, hoses on hooks
    o = [bx(-H2 + 0.32, -H2 + 0.4, 2.0, 7.4, 1.75, 1.85, OLDWOOD)]
    for i in range(7):
        y = 2.4 + i * 0.72
        o += [box((0.22, 0.42, 0.95), (-H2 + 0.52, y, 1.25), F("#D9A23A", 0.8), bevel=0.06, segments=2), box((0.235, 0.43, 0.07), (-H2 + 0.52, y, 1.1), F("#E8F07A", 0.5), bevel=0.0), sphere(0.17, (-H2 + 0.52, y, 1.98), red, scale=(1, 1.15, 0.75), segs=14, rings=8), box((0.26, 0.3, 0.32), (-H2 + 0.5, y, 0.2), INKB, bevel=0.05, segments=1)]
    a.part("Coats", o, col=[(-H2 + 0.52, 4.7, 1.0, 0.4, 5.2, 2.0)], made="wood", spec=["burst", 2.5, 90, [1, 1, 4]])
    o = []
    for i in range(3):
        y = -6.6 + i * 1.5
        for k in range(3):
            o.append(torus(0.42 - k * 0.09, 0.045, (7.36, y, 1.9), F("#D9C9A8" if k % 2 else "#C8322E", 0.9), rot=(0, R90, 0)))
        o.append(box((0.12, 0.1, 0.1), (7.4, y, 2.1), DARK, bevel=0.0))
    a.part("Hoses", o, on=["Inner"], ghost=True, made="wood")
    # the roof, with a rail and the horn
    o = [bx(-H2 - 0.1, H2 + 0.1, y0 - 0.1, y1 + 0.1, H + 0.5, H + 0.72, CONC2), bx(-H2 + 0.3, H2 - 0.3, y0 + 0.3, y1 - 0.8, H + 0.46, H + 0.5, white)]
    for s in (y0 - 0.12, y1 + 0.0):
        o.append(bx(-H2 - 0.15, H2 + 0.15, s, s + 0.12, H + 0.45, H + 1.15, WHITE))
    for s in (-H2 - 0.15, H2 + 0.03):
        o.append(bx(s, s + 0.12, y0, y1, H + 0.45, H + 1.15, WHITE))
    o += [bx(-8.2, 4.6, y1 + 0.12, y1 + 0.15, H + 0.5, H + 1.1, red), letters("CRASH  FIRE  RESCUE  TEA", (-1.8, y1 + 0.16, H + 0.8), 0.5, WHITE, face=(0, 1), extrude=0.015)]
    for i in range(3):
        x = -8.0 + i * 6.2
        for y in (-3.0, 3.5):
            o.append(box((1.6, 0.35, 0.08), (x, y, H + 0.4), G("#FFF4DC", 1.3), bevel=0.0))
    a.part("Roof", o, col=[(0, 0, H + 0.61, W + 0.2, D + 0.2, 0.22)], made="stone", on=["WallS", "WallE", "Pier1", "Pier2", "Inner"], spec=["burst", 6.0, 6000, [4, 1, 3]])
    x, y = H2 - 1.75, y0 + 1.75
    o = [bx(x - 1.45, x + 1.45, y - 1.45, y + 1.45, H + 0.72, 12.0, brick), bx(x - 1.6, x + 1.6, y - 1.6, y + 1.6, 12.0, 12.25, WHITE), prism([(x - 1.75, 12.25), (x + 1.75, 12.25), (x, 13.7)], "y", y - 1.75, y + 1.75, T("metal", 2.0, "#C8453C"))]
    for s, ax in ((-1, "x"), (1, "x"), (-1, "y"), (1, "y")):
        for k in range(5):
            if ax == "x":
                o.append(bx(x - 0.8, x + 0.8, y + s * 1.45 - 0.05, y + s * 1.45 + 0.05, 10.0 + k * 0.32, 10.18 + k * 0.32, DARK))
            else:
                o.append(bx(x + s * 1.45 - 0.05, x + s * 1.45 + 0.05, y - 0.8, y + 0.8, 10.0 + k * 0.32, 10.18 + k * 0.32, DARK))
    o += [spin([(0.05, 0.0), (0.08, 0.1), (0.3, 0.42), (0.28, 0.42), (0.06, 0.1)], YELLOW, axis="y", at=(x, y + 1.5, 9.3), steps=16), sphere(0.2, (x, y, 13.75), B("#FF3020", 5.0, "blink", 0.5), segs=12, rings=8)]
    a.part("Hosetower", o, col=[(x, y, 9.4, 2.9, 2.9, 6.6)], made="stone", on=["WallN", "WallE"], spec=["burst", 6.0, 3000, [2, 3, 2]])
    a.light(-4, 0, 4.6, "#FFF1DC", 1.4, 14.0, night=True)
    a.light(9.3, -4.5, 4.8, "#FFF1DC", 0.8, 6.0, night=True)
    for i in range(3):
        a.spot("truck", xb[i] + 3.2 if i else -7.9, -0.4, 0.03, face=(0, 1))
    a.spot("fire", -4.9, 7.6, 0.03, face=(0.2, 1))
    a.spot("fire", -4.1, 7.9, 0.03, face=(-0.7, 0.6))
    a.spot("fire", 9.0, 2.0, 0.03, face=(0, 1))
    a.spot("dog", 1.6, 9.8, 0.0, face=(0.2, 1))
    a.save()


def ap_mast():
    """Floodlights on a tall pole, a ladder up it."""
    a = Arch("ap_mast")
    H = 19.0
    o = [bx(-0.7, 0.7, -0.7, 0.7, -0.4, 0.35, CONC2, bevel=0.04)]
    a.part("Foot", o, col=[(0, 0, 0, 1.4, 1.4, 0.7)], fixed=True)
    o = [spin([(0.0, 0.3), (0.42, 0.3), (0.42, 0.36), (0.26, 0.38), (0.24, 1.0), (0.12, H), (0.0, H)], GIRD, axis="z", steps=12)]
    for i in range(int(H / 0.4) - 6):
        z = 2.4 + i * 0.4
        r = 0.25 - 0.13 * z / H
        o.append(bx(-0.2, 0.2, r + 0.12, r + 0.145, z - 0.012, z + 0.012, GIRD))
    for s in (-1, 1):
        o.append(beam((s * 0.2, 0.37, 2.2), (s * 0.2, 0.26, H - 0.6), 0.035, GIRD))
    for z in (4.0, 8.0, 12.0, 16.0):
        r = 0.25 - 0.13 * z / H
        for s in (-1, 1):
            o.append(beam((s * 0.2, r + 0.13, z), (s * 0.05, r * 0.8, z), 0.03, GIRD))
    o += [box((0.36, 0.2, 0.6), (0, -0.34, 1.5), YELLOW, bevel=0.02, segments=1), words("OUCH", (0, -0.445, 1.6), 0.12, INKB, face=(0, -1))]
    # the crown
    o += [ring(1.0, 1.08, H - 0.5, H - 0.4, GIRD, n=20), ring(0.0, 1.05, H - 0.46, H - 0.44, F("#6B757C", 0.6, 0.4), n=20)]
    for i in range(8):
        am = rad(i * 45.0)
        d = Vector((math.cos(am), math.sin(am), 0))
        o.append(beam((0, 0, H - 0.45), tuple(d * 1.05 + Vector((0, 0, H - 0.45))), 0.05, GIRD))
        c = d * 1.22 + Vector((0, 0, H - 0.28))
        o.append(box((0.5, 0.18, 0.4), tuple(c), DARK, bevel=0.02, segments=1, rot=(rad(38), 0, am - R90)))
        t = Vector((-d.y, d.x, 0))
        n_ = (d * math.cos(rad(38)) + Vector((0, 0, -math.sin(rad(38))))).normalized()
        u = n_.cross(t)
        m_ = c + n_ * 0.095
        q = quad(*[tuple(m_ + t * sx * 0.21 + u * sz * 0.16) for sx, sz in ((-1, -1), (1, -1), (1, 1), (-1, 1))], L("#FFF2D6", 6.0, "#DDE3E6"))
        if q.data.polygons[0].normal.dot(n_) < 0:
            q.data.flip_normals()
        o.append(q)
    o.append(sphere(0.12, (0, 0, H + 0.12), B("#FF3020", 5.0, "on", 0.0), segs=10, rings=7))
    a.part("Pole", o, col=[(0, 0, H / 2, 0.42, 0.42, H)], made="metal", spec=["tower", 5.0, 900, [1, 5, 1]])
    a.light(0, 0, H - 1.6, "#FFEDCB", 9.0, 46.0, night=True, spot=((0, 0, -1), 68.0))
    a.save()


def lattice(o, cx, cy, w0, w1, z0, z1, n, m, r=0.05):
    """A four-legged tower of angle iron."""
    pts = []
    for i in range(n + 1):
        t = i / n
        w = w0 + (w1 - w0) * t
        z = z0 + (z1 - z0) * t
        pts.append([Vector((cx + sx * w / 2, cy + sy * w / 2, z)) for sx, sy in ((-1, -1), (1, -1), (1, 1), (-1, 1))])
    for k in range(4):
        o.append(beam(pts[0][k], pts[n][k], r * 2.0, m))
        for i in range(n):
            a_, b_ = pts[i], pts[i + 1]
            q = (k + 1) % 4
            o.append(beam(a_[k], b_[q], r, m))
            o.append(beam(a_[q], b_[k], r, m))
            o.append(beam(b_[k], b_[q], r * 1.2, m))


def ap_radar():
    """It turns. Nobody has ever looked at what it shows."""
    a = Arch("ap_radar")
    o = [bx(-2.6, 2.6, -2.6, 2.6, -0.4, 0.2, CONC2, bevel=0.05)]
    a.part("Foot", o, col=[(0, 0, -0.1, 5.2, 5.2, 0.6)], fixed=True)
    o = []
    redm, wh = F("#D8433A", 0.5), F("#F1EFE8", 0.5)
    lattice(o, 0, 0, 3.6, 3.1, 0.2, 4.2, 2, redm)
    lattice(o, 0, 0, 3.1, 2.6, 4.2, 8.2, 2, wh)
    a.part("Legs", o, col=[(0, 0, 4.2, 3.0, 3.0, 8.0)], made="metal", spec=["burst", 7.0, 2600, [2, 3, 2]])
    o = [bx(-1.9, 1.9, -1.9, 1.9, 8.2, 8.34, CHECK)]
    o += bars([(-1.85, -1.85, 8.34), (1.85, -1.85, 8.34), (1.85, 1.85, 8.34), (-1.85, 1.85, 8.34)], 0.03, 1.0, YELLOW, closed=True)
    o += [spin([(0.0, 8.3), (0.7, 8.3), (0.7, 8.6), (0.45, 8.8), (0.4, 9.7), (0.0, 9.7)], WHITE, axis="z", steps=18), box((0.7, 0.4, 0.9), (1.2, -1.3, 8.8), GREY, bevel=0.02, segments=1)]
    for i in range(20):       # a ladder in a cage up one side
        z = 0.6 + i * 0.4
        o.append(bx(-0.22, 0.22, -1.98 + 0.016 * i, -1.95 + 0.016 * i, z - 0.012, z + 0.012, STEEL))
    for s in (-1, 1):
        o.append(beam((s * 0.22, -1.98, 0.3), (s * 0.22, -1.66, 8.3), 0.04, STEEL))
    a.part("Deck", o, col=[(0, 0, 8.27, 3.8, 3.8, 0.16), (0, 0, 9.0, 0.9, 0.9, 1.4)], made="metal", on=["Legs"], spec=["burst", 5.0, 900, [2, 1, 2]])
    # the dish: a slice of a bowl made of bars
    o = []
    W2, HH = 3.1, 1.25
    f = lambda u, v: Vector((u * W2, 0.45 + 0.95 * u * u + 0.30 * v * v, 10.75 + v * HH + 0.18 * u * u * 0))  # noqa: E731
    for j in range(7):
        v = -1 + 2 * j / 6
        k = math.sqrt(max(1 - (v * 0.72) ** 2, 0.1))
        o.append(tube([f(-k + 2 * k * i / 14, v) for i in range(15)], 0.03, redm if j in (0, 6) else wh, n=5))
    for i in range(11):
        u = -0.95 + 1.9 * i / 10
        k = min(1.0, math.sqrt(max(1 - u * u, 0.0)) / 0.72)
        o.append(tube([f(u, -k + 2 * k * j / 4) for j in range(5)], 0.03, wh, n=5))
    o.append(raw([f(-0.92 + 1.84 * i / 14, -0.85 * min(1, math.sqrt(max(1 - (-0.92 + 1.84 * i / 14) ** 2, 0)) / 0.72) if j == 0 else 0.85 * min(1, math.sqrt(max(1 - (-0.92 + 1.84 * i / 14) ** 2, 0)) / 0.72)) for i in range(15) for j in range(2)],
                 [(2 * i, 2 * i + 1, 2 * i + 3, 2 * i + 2) for i in range(14)], F("#C9CFD4", 0.6, 0.2, thin=True), "Dish", smooth=True, out=False))
    for u, v in ((-0.6, -0.7), (0.6, -0.7), (0.0, 0.8), (-0.5, 0.5), (0.5, 0.5)):
        o.append(beam((0, 0.05, 10.3), tuple(f(u, v)), 0.07, wh))
    o += [beam((0, 0.1, 9.9), (0, 1.9, 9.95), 0.10, redm), box((0.5, 0.35, 0.3), (0, 2.0, 10.1), redm, bevel=0.03, segments=1), spin([(0.0, 9.6), (0.36, 9.6), (0.36, 9.85), (0.2, 10.0), (0.18, 10.6), (0.0, 10.6)], redm, axis="z", steps=16), box((1.6, 0.3, 0.5), (0, -0.75, 10.25), GREY, bevel=0.03, segments=1)]
    a.part("Dish", o, col=[(0, 0.6, 10.7, 6.0, 1.4, 2.5)], made="metal", on=["Deck"], at=(0, 0, 9.6), turns=[0, 0, 1, 0.2], spec=["fall", 4.0, 700])
    o = [bx(2.9, 5.7, -1.4, 1.4, 0.0, 2.7, RENDER), bx(2.75, 5.85, -1.55, 1.55, 2.7, 2.85, CONC2)]
    o += frame("y", 2.9, -0.5, 0.45, 0.0, 2.1, TEAL, glass=False) + [bx(2.86, 2.9, -0.43, 0.38, 0.05, 2.04, TEAL), bx(4.0, 4.9, -1.44, -1.4, 1.3, 2.0, DARK), words("RADAR", (4.3, 1.405, 1.9), 0.5, TEAL, face=(0, 1)), words("(MOSTLY BIRDS)", (4.3, 1.405, 1.45), 0.22, INKB, face=(0, 1))]
    a.part("Hut", o, col=[(4.3, 0, 1.42, 2.9, 2.9, 2.85)], made="stone", spec=["burst", 5.0, 1600, [2, 2, 2]])
    a.save()


def ap_fuel():
    """Two big tanks behind a low wall, a pump with a hose, a lot of signs."""
    a = Arch("ap_fuel")
    o = [bx(-14.0, 14.0, -8.0, 8.0, -0.3, 0.05, T("concrete", 4.0, "#BFC4C6", grime=0.8))]
    a.part("Floor", o, col=[(0, 0, -0.1, 28.0, 16.0, 0.3)], fixed=True)
    for i, (x0, x1, y0, y1) in enumerate(((-13.8, 6.0, -7.8, -7.5), (-13.8, 6.0, 7.5, 7.8), (-13.8, -13.5, -7.5, 7.5), (5.7, 6.0, -7.5, 7.5))):
        a.part("Wall%d" % i, [bx(x0, x1, y0, y1, 0.0, 1.0, CONC), bx(x0 - 0.04, x1 + 0.04, y0 - 0.04, y1 + 0.04, 1.0, 1.08, YELLOW)], col="box", made="stone", spec=["burst", 4.0, 1200, [4, 1, 1] if x1 - x0 > 2 else [1, 1, 4]])
    for i, (x, txt) in enumerate(((-9.0, "JET FUEL"), (0.6, "ALSO FUEL"))):
        R, H = 4.0, 6.6
        o = [lathe_shell([(0.0, 0.05), (R, 0.05), (R, H), (R - 0.1, H + 0.12), (0.0, H + 0.9)], WHITE, steps=40, at=(x, 0, 0))]
        for z in (0.3, 2.2, 4.4, H):
            o.append(lathe_shell([(R, z - 0.06), (R + 0.05, z - 0.06), (R + 0.05, z + 0.06), (R, z + 0.06)], F("#C9CED2", 0.45, 0.3), steps=40, at=(x, 0, 0)))
        o.append(lathe_shell([(R + 0.012, 2.95), (R + 0.012, 3.95)], RED if i == 0 else TEAL, steps=40, at=(x, 0, 0)))
        for k, ch in enumerate(txt):       # the letters go round
            am = rad(90.0 - (k - (len(txt) - 1) / 2) * 9.5)
            d = Vector((math.cos(am), math.sin(am), 0))
            o.append(words(ch, (x - d.x * (R + 0.025), d.y * (R + 0.025), 3.45), 0.85, WHITE, face=(-d.x, d.y)))
        n = 22
        for k in range(n):                  # steps winding up the side
            am = rad(-30 - k * 6.0)
            d, t = Vector((math.cos(am), math.sin(am), 0)), Vector((-math.sin(am), math.cos(am), 0))
            z = 0.3 + (H - 0.2) * (k + 1) / n
            c = Vector((x, 0, z)) + d * (R + 0.45)
            o.append(box((0.78, 0.44, 0.04), tuple(c), GREY, bevel=0.0, rot=(0, 0, am)))
        pts = [Vector((x, 0, 0)) + arcp(R + 0.84, -30 - k * 6.0, 1.3 + (H - 0.2) * (k + 1) / n) for k in range(n)]
        o.append(tube(pts, 0.025, YELLOW, n=5))
        for k in range(0, n, 3):
            p = pts[k]
            o.append(cyl(0.018, 1.0, (p.x, p.y, p.z - 0.5), YELLOW, verts=5))
        for k in range(24):
            p = Vector((x, 0, H + 0.1)) + arcp(R - 0.15, k * 15.0, 0)
            o.append(cyl(0.016, 0.9, (p.x, p.y, p.z + 0.4), YELLOW, verts=4))
        o.append(tube([Vector((x, 0, H + 0.95)) + arcp(R - 0.15, k * 15.0, 0) for k in range(24)], 0.022, YELLOW, n=5, closed=True))
        o.append(cyl(0.3, 0.3, (x, 0, H + 0.95), GREY, verts=14))
        a.part("Tank%d" % i, o, col=[(x, 0, H / 2 + 0.1, 2 * R * 0.92, 2 * R * 0.55, H), (x, 0, H / 2 + 0.1, 2 * R * 0.55, 2 * R * 0.92, H), (x, 0, H / 2 + 0.1, 2 * R * 0.76, 2 * R * 0.76, H)], made="metal", spec=["burst", 9.0, 9000, [3, 2, 3]])
    o = []
    for z, y in ((0.45, 5.2), (0.75, 5.7)):
        o += [tube([(-9.0, 3.9, z), (-9.0, y, z), (8.2, y, z), (8.2, 1.6, z), (8.2, 1.6, 1.0)], 0.11, F("#C9CED2", 0.4, 0.3), n=8)]
        for x in (-6, -2, 2, 7):
            o.append(torus(0.16, 0.05, (x, y, z), RED, rot=(R90, 0, 0)))
    o += [box((1.5, 1.3, 1.5), (8.2, 1.2, 0.8), TEAL, bevel=0.05, segments=1), box((0.9, 0.05, 0.5), (8.2, 0.53, 1.15), INKB, bevel=0.0), words("0000.0 L", (8.2, 0.5, 1.2), 0.2, G("#FFD23F", 1.2), face=(0, -1)), torus(0.5, 0.06, (9.05, 1.2, 0.9), INKB, rot=(0, R90, 0)), torus(0.4, 0.06, (9.1, 1.2, 0.9), INKB, rot=(0, R90, 0)),
          tube([(9.1, 1.0, 0.45), (9.6, 0.4, 0.1), (10.4, -0.8, 0.09), (9.6, -1.6, 0.09), (10.6, -2.4, 0.09), (11.2, -2.2, 0.12)], 0.05, INKB, n=6)]
    a.part("Pump", o, col=[(8.2, 1.2, 0.8, 1.5, 1.3, 1.6)], made="metal", spec=["burst", 5.0, 700, [2, 2, 2]])
    o = [bx(6.6, 10.6, -5.9, -5.8, 1.1, 2.7, YELLOW, bevel=0.03), bx(7.0, 7.1, -5.85, -5.75, 0, 1.2, DARK), bx(10.1, 10.2, -5.85, -5.75, 0, 1.2, DARK)]
    for i, s in enumerate(("NO SMOKING", "NO WELDING", "NO BARBECUE", "NOT EVEN SMALL")):
        o.append(words(s, (8.6, -5.905, 2.42 - i * 0.36), 0.3, INKB, face=(0, -1)))
    a.part("Sign", o, col=[(8.6, -5.82, 1.4, 4.0, 0.14, 2.7)], made="metal", spec=["burst", 3.0, 90, [3, 2, 1]])
    a.light(8.4, -1.0, 4.0, "#FFE7C0", 1.4, 12.0, night=True)
    a.save()


def ap_drill():
    """What the airport's firemen practise on: a rusty tube with wings."""
    a = Arch("ap_drill")
    RUST = T("metal", 2.0, "#8A5A3C", grime=1.0)
    SOOT = T("metal", 2.0, "#3B332E", grime=1.0)
    o = [ring(0.0, 15.0, -0.3, 0.04, T("concrete", 4.0, "#8F8B84", grime=1.0), n=48), ring(14.6, 15.2, -0.1, 0.18, CONC2, n=48), ring(0.0, 7.0, 0.04, 0.045, F("#2A2724", 1.0), n=32)]
    a.part("Pad", o, col=[(0, 0, -0.06, 26.0, 26.0, 0.2)], fixed=True)
    R = 1.7
    zc = 2.55
    ys = [-9.5, -5.5, -1.5, 2.5, 6.5]
    for i in range(4):
        y0, y1 = ys[i], ys[i + 1]
        o, col = [], []
        doors = i in (0, 3)
        n = 20
        v, f = [], []
        for y in (y0, y1):
            for k in range(n):
                am = 2 * math.pi * k / n
                v.append((R * math.cos(am), y, zc + R * math.sin(am)))
        for k in range(n):
            q = (k + 1) % n
            if doors and k in (n // 2 - 1, n // 2, 0, n - 1):
                continue
            f.append((k, q, n + q, n + k))
        o.append(raw(v, f, T("metal", 2.0, "#8A5A3C", thin=True, grime=1.0) if i % 2 else T("metal", 2.0, "#6B4A36", thin=True, grime=1.0), "Tube", smooth=True, out=False))
        for y in (y0 + 0.03, y1 - 0.03):
            o.append(tube([(R * math.cos(2 * math.pi * k / 20), y, zc + R * math.sin(2 * math.pi * k / 20)) for k in range(20)], 0.06, SOOT, n=5, closed=True))
        o.append(bx(-1.35, 1.35, y0, y1, zc - 1.06, zc - 1.0, CHECK))
        for s in (-1, 1):
            if not doors:
                for k in range(3):
                    yy = y0 + 0.8 + k * 1.2
                    o.append(bx(s * R - 0.05, s * R + 0.05, yy - 0.2, yy + 0.2, zc + 0.2, zc + 0.7, SOOT))
                for k in range(3):
                    yy = y0 + 0.7 + k * 1.2
                    o += [bx(s * 0.45, s * 1.25, yy - 0.25, yy + 0.2, zc - 0.62, zc - 0.55, SOOT) if s > 0 else bx(-1.25, -0.45, yy - 0.25, yy + 0.2, zc - 0.62, zc - 0.55, SOOT), bx(min(s * 0.45, s * 1.25), max(s * 0.45, s * 1.25), yy - 0.3, yy - 0.24, zc - 1.0, zc + 0.1, SOOT)]
            col.append((s * R, (y0 + y1) / 2, zc, 0.12, 4.0, 2.2) if not doors else (s * R, (y0 + y1) / 2, zc + 1.15, 0.12, 4.0, 0.5))
            o.append(bx(s * 0.9 - 0.1, s * 0.9 + 0.1, (y0 + y1) / 2 - 0.1, (y0 + y1) / 2 + 0.1, 0.0, zc - 1.0, RUST))
            col.append((s * 0.9, (y0 + y1) / 2, 0.75, 0.25, 0.25, 1.5))
        col += [(0, (y0 + y1) / 2, zc - 1.06, 2.7, 4.0, 0.14), (0, (y0 + y1) / 2, zc + R - 0.1, 2.2, 4.0, 0.14)]
        a.part("Tube%d" % i, o, col=col, made="metal", spec=["burst", 6.0, 1500, [2, 2, 2]])
    o = [spin([(R, 6.5), (R * 0.97, 7.2), (R * 0.8, 8.2), (R * 0.45, 9.0), (0.0, 9.25)], RUST, axis="y", at=(0, 0, zc), steps=20)]
    for s in (-1, 1):
        o.append(box((0.5, 0.06, 0.42), (s * 0.62, 8.28, zc + 0.78), SOOT, bevel=0.0, rot=(rad(-50), 0, s * -0.55)))
    a.part("Nose", o, col=[(0, 7.7, zc, 2.6, 2.4, 2.6)], made="metal", on=["Tube3"], spec=["burst", 5.0, 600, [2, 2, 2]])
    o = [spin([(R, -9.5), (R * 0.8, -10.8), (R * 0.45, -12.4), (0.2, -13.4), (0.0, -13.4)], RUST, axis="y", at=(0, 0, zc + 0.2), steps=20), prism([(-9.9, zc + 1.5), (-13.2, zc + 0.6), (-13.8, zc + 4.6), (-12.5, zc + 4.6)], "x", -0.12, 0.12, RUST), prism([(0.2, -11.6), (3.4, -12.9), (3.4, -13.7), (0.2, -13.2)], "z", zc + 0.5, zc + 0.66, SOOT), prism([(-0.2, -11.6), (-3.4, -12.9), (-3.4, -13.7), (-0.2, -13.2)], "z", zc + 0.5, zc + 0.66, RUST)]
    a.part("Tail", o, col=[(0, -11.2, zc + 0.3, 1.8, 3.4, 1.8), (0, -12.4, zc + 3.0, 0.24, 2.4, 3.4)], made="metal", on=["Tube0"], spec=["burst", 5.0, 900, [2, 2, 2]])
    for s in (-1, 1):
        o = [prism([(s * 1.3, 1.6), (s * 10.5, -1.8), (s * 10.5, -3.0), (s * 1.3, -2.2)], "z", 1.62, 1.86, RUST if s < 0 else SOOT), bx(min(s * 5.2, s * 5.6), max(s * 5.2, s * 5.6), -0.8, -0.4, 0, 1.6, RUST),
             spin([(0.0, 2.4), (0.62, 2.3), (0.72, 1.6), (0.62, -0.2), (0.4, -0.9), (0.0, -0.9)], SOOT if s < 0 else RUST, axis="y", at=(s * 4.0, 0.2, 1.05), steps=16)]
        a.part("Wing" + ("L" if s < 0 else "R"), o, col=[(s * 5.8, -1.0, 1.74, 9.0, 3.2, 0.26, (0, 0, s * -0.33)), (s * 4.0, 0.9, 1.05, 1.2, 3.2, 1.2)], made="metal", on=["Tube1", "Tube2"], spec=["burst", 5.0, 1200, [3, 1, 2]])
    # steps up to the doors
    for i, y in enumerate((-7.5, 4.5)):
        o = []
        for k in range(6):
            o.append(bx(2.0 + k * 0.3, 2.3 + k * 0.3, y - 0.6, y + 0.6, 1.28 - k * 0.25, 1.33 - k * 0.25, CHECK))
        o += [beam((1.75, y - 0.62, 1.4), (3.8, y - 0.62, 0.05), 0.1, RUST), beam((1.75, y + 0.62, 1.4), (3.8, y + 0.62, 0.05), 0.1, RUST), bx(1.5, 2.0, y - 0.6, y + 0.6, 1.46, 1.52, CHECK)]
        a.part("Steps%d" % i, o, col=[(2.85, y, 0.72, 2.45, 1.2, 0.1, (0, math.atan2(1.4, 2.0), 0)), (1.75, y, 1.47, 0.5, 1.2, 0.1)], made="metal", on=["Tube0" if i == 0 else "Tube3"], spec=["burst", 3.0, 200, [3, 1, 1]])
    a.save()


def ap_mooring():
    """The mast an airship is tied to by the nose."""
    a = Arch("ap_mooring")
    o = [bx(-2.2, 2.2, -2.2, 2.2, -0.4, 0.15, CONC2, bevel=0.05), ring(13.0, 13.5, -0.05, 0.05, F("#F1EFE8", 0.9), n=64), ring(27.0, 27.4, -0.05, 0.05, F("#F1EFE8", 0.9), n=96)]
    a.part("Foot", o, col=[(0, 0, -0.1, 4.4, 4.4, 0.5)], fixed=True)
    o = []
    lattice(o, 0, 0, 3.0, 1.0, 0.15, 7.3, 6, F("#D8433A", 0.5))
    o += [spin([(0.0, 7.3), (0.75, 7.3), (0.75, 7.4), (0.4, 7.5), (0.4, 7.9), (0.0, 7.9)], WHITE, axis="z", steps=16), spin([(0.12, 7.9), (0.34, 7.95), (0.6, 8.45), (0.55, 8.45), (0.28, 8.02), (0.0, 8.02)], SIGNY, axis="z", steps=16), sphere(0.1, (0.66, 0, 8.3), B("#FF3020", 5.0, "blink", 0.0), segs=8, rings=6)]
    for z in range(16):
        o.append(bx(-0.2, 0.2, -1.5 + z * 0.072, -1.47 + z * 0.072, 0.5 + z * 0.42, 0.53 + z * 0.42, STEEL))
    a.part("Mast", o, col=[(0, 0, 3.95, 1.7, 1.7, 7.9)], made="metal", spec=["burst", 7.0, 1500, [2, 4, 2]])
    a.save()


def ap_localizer():
    """The row of aerials at a runway's end."""
    a = Arch("ap_localizer")
    for i in range(3):
        o = []
        x0 = -10.0 + i * 6.8
        for k in range(5):
            x = x0 + 0.3 + k * 1.36
            m = RED if (i * 5 + k) % 2 else WHITE
            o += [cyl(0.05, 1.7, (x, 0, 0.85), DARK, verts=6), box((0.12, 0.9, 0.12), (x, 0, 1.75), m, bevel=0.02, segments=1)]
            for t in (-0.42, -0.1, 0.22, 0.42):
                o.append(cyl(0.02, 1.0 - 0.3 * t, (x, t, 1.75), m, rot=(0, R90, 0), verts=5))
        o += [bx(x0, x0 + 6.3, -0.05, 0.05, 1.2, 1.3, SIGNY), bx(x0, x0 + 6.3, -0.3, 0.3, -0.2, 0.06, CONC2)]
        a.part("Row%d" % i, o, col=[(x0 + 3.1, 0, 0.95, 6.2, 0.4, 1.9)], made="metal", spec=["burst", 3.0, 160, [4, 1, 1]])
    a.save()


def ap_welcome():
    """A gantry over the road to the airport."""
    a = Arch("ap_welcome")
    for s in (-1, 1):
        o = [bx(s * 7.6 - 0.8, s * 7.6 + 0.8, -0.8, 0.8, -0.3, 0.5, CONC2, bevel=0.05)]
        lattice(o, s * 7.6, 0, 0.7, 0.7, 0.5, 6.0, 5, WHITE, 0.035)
        a.part("Leg" + ("L" if s < 0 else "R"), o, col=[(s * 7.6, 0, 3.0, 0.85, 0.85, 6.0)], made="metal", spec=["burst", 6.0, 900, [1, 4, 1]])
    o = []
    for y in (-0.35, 0.35):
        for z in (6.0, 6.8):
            o.append(beam((-8.0, y, z), (8.0, y, z), 0.09, WHITE))
        for i in range(16):
            x = -8.0 + i
            o.append(beam((x, y, 6.0 if i % 2 else 6.8), (x + 1.0, y, 6.8 if i % 2 else 6.0), 0.05, WHITE))
    for f in (-1, 1):
        o += [bx(-6.4, 6.4, f * 0.45 - 0.04, f * 0.45 + 0.04, 6.05, 8.35, TEAL, bevel=0.03), words("PIVOT INTERNATIONAL AIRPORT", (0, f * 0.5, 7.85), 0.62, WHITE, face=(0, f))]
        for i, t in enumerate((("DEPARTURES  >>", "ARRIVALS  >>", "REGRETS  <<") if f > 0 else ("TOWN  ^", "SEA  (DON'T)", "THANK YOU, SORRY"))):
            x = f * (4.2 - i * 4.2) * -1
            o += [bx(x - 1.95, x + 1.95, f * 0.495 - 0.006, f * 0.495 + 0.006, 6.2, 7.2, SIGNY if i != 2 else WHITE), words(t, (x, f * 0.505, 6.7), 0.42, INKB, face=(0, f))]
        for x in (-4.0, 0.0, 4.0):
            o += [tube([(x, f * 0.45, 8.3), (x, f * 1.1, 8.65), (x, f * 1.35, 8.5)], 0.02, DARK, n=5), box((0.5, 0.2, 0.1), (x, f * 1.35, 8.46), DARK, bevel=0.0), box((0.44, 0.16, 0.02), (x, f * 1.35, 8.4), LAMP, bevel=0.0)]
    a.part("Board", o, col=[(0, 0, 7.15, 13.0, 1.0, 2.4)], made="metal", on=["LegL", "LegR"], spec=["burst", 5.0, 900, [5, 2, 1]])
    a.save()


def ap_club():
    """The cafe beside the apron: a room of glass and wood, a terrace on its roof to watch planes from."""
    a = Arch("ap_club")
    WD, D, H = 14.0, 9.0, 3.3
    H2, y0, y1 = WD / 2, -D / 2, D / 2
    wood = T("siding", 2.0, "#E8C49A", grime=0.35)
    white = T("plaster", 3.0, "#F4F1EA", grime=0.15)
    deck = T("wood", 1.5, "#C99E6A", grime=0.4)
    o = [bx(-H2, H2, y0, y1, -0.1, 0.12, T("wood", 1.6, "#D8AE7C", grime=0.15)), bx(-H2 - 1.0, H2 + 1.0, y1, y1 + 5.0, -0.1, 0.08, deck)]
    for i in range(16):
        o.append(bx(-H2 - 1.0 + i * 1.0, -H2 - 0.985 + i * 1.0, y1, y1 + 5.0, 0.08, 0.083, F("#6B5236", 0.9)))
    a.part("Floor", o, col=[(0, 0, 0.0, WD, D, 0.24), (0, y1 + 2.5, -0.02, WD + 2.0, 5.0, 0.2)], fixed=True)
    for nm, ar, hs in (("WallE", ("x", y0 + 0.12, 0.24, -H2, H2, 0.1, H), [(-5.6, -3.2, 1.0, 2.5), (4.4, 5.4, 0.1, 2.2)]),
                       ("WallS", ("y", -H2 + 0.12, 0.24, y0 + 0.24, y1 - 0.24, 0.1, H), [(-1.6, 1.8, 0.9, 2.5)]),
                       ("WallN", ("y", H2 - 0.12, 0.24, y0 + 0.24, y1 - 0.24, 0.1, H), [(0.4, 3.2, 0.9, 2.5)])):
        ob, cl = wall(*ar, wood, holes=hs, inner={"WallE": (None, white), "WallS": (None, white), "WallN": (white, None)}[nm])
        for h in hs:
            door = h[2] < 0.5
            ob += frame(ar[0], ar[1], h[0], h[1], h[2], h[3], WHITE, glass=not door, bars_u=0 if door else 2, deep=0.28)
            if not door:
                u, zc = (h[0] + h[1]) / 2, (h[2] + h[3]) / 2
                cl.append((u, ar[1], zc, h[1] - h[0], 0.06, h[3] - h[2]) if ar[0] == "x" else (ar[1], u, zc, 0.06, h[1] - h[0], h[3] - h[2]))
        a.part(nm, ob, col=cl, made="wood", spec=["burst", 5.0, 1600, [4, 2, 1] if ar[0] == "x" else [1, 2, 3]])
    n = 7
    for i in range(n):          # the front is all glass
        x0, x1 = -H2 + WD * i / n, -H2 + WD * (i + 1) / n
        door = i in (3,)
        o = [bx(x0, x0 + 0.08, y1 - 0.16, y1 - 0.02, 0.12, H, WHITE), bx(x1 - 0.08, x1, y1 - 0.16, y1 - 0.02, 0.12, H, WHITE), bx(x0, x1, y1 - 0.16, y1 - 0.02, H - 0.14, H, WHITE), bx(x0, x1, y1 - 0.15, y1 - 0.03, 2.3, 2.4, WHITE)]
        o.append(quad((x0 + 0.08, y1 - 0.09, 2.4), (x1 - 0.08, y1 - 0.09, 2.4), (x1 - 0.08, y1 - 0.09, H - 0.14), (x0 + 0.08, y1 - 0.09, H - 0.14), W()))
        col = [((x0 + x1) / 2, y1 - 0.09, (2.35 + H) / 2, x1 - x0, 0.1, H - 2.35)]
        if door:
            for s, xx in ((-1, x0 + 0.05), (1, x1 - 0.05)):
                o += turned(frame("x", 0, 0, 0.9, 0.14, 2.3, WHITE, w=0.08, deep=0.05), 90 + s * 12, (xx, y1 - 0.06, 0))
        else:
            o += [bx(x0, x1, y1 - 0.16, y1 - 0.02, 0.12, 0.3, WHITE), quad((x0 + 0.08, y1 - 0.09, 0.3), (x1 - 0.08, y1 - 0.09, 0.3), (x1 - 0.08, y1 - 0.09, 2.3), (x0 + 0.08, y1 - 0.09, 2.3), W())]
            col.append(((x0 + x1) / 2, y1 - 0.09, 1.22, x1 - x0, 0.1, 2.2))
        a.part("Glass%d" % i, o, col=col, made="glass", spec=["burst", 2.5, 120, [3, 3, 1]])
    # the roof is a terrace
    o = [bx(-H2 - 0.5, H2 + 0.5, y0 - 0.3, y1 + 1.2, H, H + 0.16, white), bx(-H2 - 0.5, H2 + 0.5, y0 - 0.3, y1 + 1.2, H + 0.16, H + 0.24, deck), bx(-H2 - 0.55, H2 + 0.55, y0 - 0.35, y0 - 0.28, H - 0.04, H + 0.12, TEAL), bx(-H2 - 0.55, H2 + 0.55, y1 + 1.18, y1 + 1.25, H - 0.04, H + 0.12, TEAL), bx(-H2 - 0.55, -H2 - 0.48, y0 - 0.35, y1 + 1.25, H - 0.04, H + 0.12, TEAL), bx(H2 + 0.48, H2 + 0.55, y0 - 0.35, y1 + 1.25, H - 0.04, H + 0.12, TEAL)]
    a.part("Terrace", o, col=[(0, 0.45, H + 0.12, WD + 1.0, D + 1.5, 0.24)], made="wood", on=["WallE", "WallS", "WallN"], spec=["burst", 5.0, 2600, [4, 1, 3]])
    zt = H + 0.24
    o = bars([(H2 + 0.4, y0 + 1.0, zt), (H2 + 0.4, y1 + 1.1, zt), (-H2 - 0.4, y1 + 1.1, zt), (-H2 - 0.4, y0 - 0.2, zt), (H2 + 0.4, y0 - 0.2, zt)], 0.03, 1.05, WHITE, rails=(1.0, 0.72, 0.45, 0.2))
    a.part("Rail", o, col=[(H2 + 0.4, 0.9, zt + 0.55, 0.08, D - 0.1, 1.1), (0, y1 + 1.1, zt + 0.55, WD + 0.8, 0.08, 1.1), (-H2 - 0.4, 0.45, zt + 0.55, 0.08, D + 1.3, 1.1), (0, y0 - 0.2, zt + 0.55, WD + 0.8, 0.08, 1.1)], made="metal", on=["Terrace"], spec=["burst", 3.0, 200, [4, 1, 3]])
    # stairs up the side
    o = []
    n = 17
    for i in range(n):
        y = y1 + 0.6 - i * 0.30 + 0.0
        z = zt * (i + 1) / n
        o.append(bx(H2 + 0.45, H2 + 1.6, y1 + 1.0 - 5.4 + 0.0 + (n - 1 - i) * 0.30 - 0.0, y1 + 1.0 - 5.4 + (n - i) * 0.30, z - 0.05, z, deck))
    ya, yb = y1 + 1.0 - 5.4 + n * 0.30, y1 + 1.0 - 5.4
    for x in (H2 + 0.45, H2 + 1.6):
        o.append(beam((x, ya, 0.05), (x, yb, zt - 0.05), 0.12, WHITE))
    o.append(tube([(H2 + 1.6, ya, 1.05), (H2 + 1.6, yb, zt + 1.0), (H2 + 1.6, yb - 1.1, zt + 1.0), (H2 + 0.45, yb - 1.1, zt + 1.0)], 0.028, WHITE, n=6))
    for i in range(7):
        t = i / 6
        o.append(cyl(0.02, 1.0, (H2 + 1.6, ya + (yb - ya) * t, 0.05 + (zt - 0.05) * t + 0.5), WHITE, verts=5))
    o += [bx(H2 + 0.3, H2 + 1.65, yb - 1.1, yb, zt - 0.08, zt, deck), bx(H2 + 1.5, H2 + 1.6, yb - 1.05, yb - 0.95, 0, zt, WHITE)]
    ln = math.hypot(ya - yb, zt)
    a.part("Stairs", o, col=[(H2 + 1.02, (ya + yb) / 2, zt / 2 - 0.05, 1.15, ln, 0.1, (-math.atan2(zt, ya - yb), 0, 0)), (H2 + 1.0, yb - 0.55, zt - 0.04, 1.35, 1.1, 0.08), (H2 + 1.62, yb - 0.55, zt + 0.5, 0.06, 1.1, 1.0), (H2 + 1.02, yb - 1.12, zt + 0.5, 1.2, 0.06, 1.0)], made="wood", on=["Terrace"], spec=["burst", 4.0, 400, [1, 3, 3]])
    # umbrellas up there, tables, long glasses to look through
    for i, x in enumerate((-4.8, -0.6, 3.6)):
        c = ["#D8433A", "#FFC21F", "#1F8A8A"][i]
        o = [cyl(0.03, 2.5, (x, 0.2, zt + 1.25), WHITE, verts=8), cyl(0.45, 0.03, (x, 0.2, zt + 0.74), WHITE, verts=20), cyl(0.26, 0.06, (x, 0.2, zt + 0.03), DARK, verts=14)]
        k = 16
        vs = [(x, 0.2, zt + 2.62)] + [(x + 1.35 * math.cos(2 * math.pi * j / k), 0.2 + 1.35 * math.sin(2 * math.pi * j / k), zt + (2.12 if j % 2 else 2.17)) for j in range(k)]
        for s in (0, 1):
            o.append(raw(vs, [(0, 1 + j, 1 + (j + 1) % k) for j in range(k) if (j // 2) % 2 == s], F(c if s == 0 else "#F4F1EA", 0.8, thin=True), "Shade", out=False))
        a.part("Umbrella%d" % i, o, col=[(x, 0.2, zt + 0.4, 0.8, 0.8, 0.8), (x, 0.2, zt + 1.6, 0.1, 0.1, 1.8)], made="metal", on=["Terrace"], spec=["shove", 2.0, 22])
        for q, am in enumerate((20, 160, 270)):
            d = Vector((math.cos(rad(am)), math.sin(rad(am)), 0)) * 0.85
            a.spot("chair", x + d.x, 0.2 + d.y, zt, face=(-d.x, -d.y))
            if (i + q) % 2 == 0:
                a.spot("guest", x + d.x, 0.2 + d.y, zt, face=(-d.x, -d.y))
    for i, x in enumerate((-5.6, 1.6)):
        y = y1 + 0.75
        o = [spin([(0.0, 0.0), (0.2, 0.0), (0.2, 0.04), (0.06, 0.1), (0.05, 1.15), (0.0, 1.15)], TEAL, axis="z", at=(x, y, zt), steps=14), spin([(0.0, -0.3), (0.12, -0.3), (0.14, 0.1), (0.17, 0.34), (0.15, 0.34), (0.12, 0.12), (0.0, 0.1)], F("#C9CED6", 0.3, 0.7), axis="y", at=(x, y, zt + 1.32), steps=14), box((0.14, 0.1, 0.2), (x, y - 0.05, zt + 1.12), SIGNY, bevel=0.02, segments=1)]
        a.part("Glasses%d" % i, o, col=[(x, y, zt + 0.75, 0.3, 0.3, 1.5)], made="metal", on=["Terrace"], spec=["shove", 2.0, 30])
        a.spot("spotter", x, y - 0.55, zt, face=(0, 1))
    a.spot("spotter2", 4.6, y1 + 0.7, zt, face=(0, 1))
    # the name, on the terrace's edge
    o = [bx(-4.7, 4.7, y1 + 1.24, y1 + 1.30, H + 0.35, H + 1.15, TEAL, bevel=0.02), letters("THE PRE-FLIGHT", (0, y1 + 1.31, H + 0.76), 0.66, L("#FFF1D0", 1.6, "#FFF6E4"), face=(0, 1), extrude=0.02)]
    a.part("Name", o, on=["Rail"], ghost=True, made="metal")
    # inside: a counter with a machine and cakes, tables by the glass
    o = [bx(-6.4, -1.4, -1.9, -1.2, 0.12, 1.12, T("wood", 1.2, "#7A5236", grime=0.1)), bx(-6.5, -1.3, -2.0, -1.05, 1.12, 1.18, F("#2B2F36", 0.25), bevel=0.012), bx(-3.0, -1.6, -1.85, -1.25, 1.18, 1.55, W()), bx(-2.95, -1.65, -1.8, -1.3, 1.18, 1.2, WHITE), box((0.9, 0.5, 0.42), (-5.4, -1.6, 1.4), F("#C9CED6", 0.2, 0.85), bevel=0.05, segments=2)]
    for i in range(4):
        x = -2.8 + i * 0.33
        o += [cyl(0.11, 0.09, (x, -1.55, 1.25), F(["#C98A5A", "#7A4A34", "#F0D090", "#E8A0A8"][i], 0.8), verts=12), cyl(0.112, 0.02, (x, -1.55, 1.30), F(["#F6D5DC", "#F4F1EA", "#D8433A", "#FFFFFF"][i], 0.6), verts=12)]
    a.part("Counter", o, col=[(-3.9, -1.55, 0.65, 5.2, 0.95, 1.06)], made="wood", spec=["burst", 4.0, 400, [4, 1, 1]])
    o = [bx(-6.7, -1.2, y0 + 0.25, y0 + 0.75, 0.12, 1.0, WHITE), bx(-6.7, -1.2, y0 + 0.25, y0 + 0.8, 1.0, 1.05, deck), bx(-2.9, -1.2, y0 + 0.26, y0 + 0.30, 1.4, 2.6, INKB)]
    for i, s in enumerate(("COFFEE   2", "STRONG COFFEE   3", "PILOT'S COFFEE   0")):
        o.append(words(s, (-2.05, y0 + 0.305, 2.3 - i * 0.32), 0.19, WHITE, face=(0, 1)))
    a.part("Backbar", o, col=[(-3.95, y0 + 0.5, 0.58, 5.5, 0.55, 0.95)], made="wood", on=["WallE"], spec=["burst", 3.0, 200, [3, 1, 1]])
    for i, (x, y) in enumerate(((-5.4, 2.6), (-2.6, 2.4), (2.6, 2.6), (5.2, 0.4), (2.8, -1.2))):
        a.spot("table", x, y, 0.12)
        for q in range(2 if i % 2 else 3):
            am = rad(40 + i * 50 + q * 125)
            d = Vector((math.cos(am), math.sin(am), 0)) * 0.72
            a.spot("chair", x + d.x, y + d.y, 0.12, face=(-d.x, -d.y))
            if (q + i) % 2 == 0:
                a.spot("guest", x + d.x, y + d.y, 0.12, face=(-d.x, -d.y))
    # planes on strings
    for i, (x, y, z) in enumerate(((-3.6, 1.0, 2.75), (0.8, -0.6, 2.7), (4.2, 1.6, 2.8))):
        c = F(["#D8433A", "#2F6FB5", "#FFC21F"][i], 0.45)
        o = [spin([(0.0, -0.5), (0.03, -0.45), (0.09, 0.0), (0.1, 0.3), (0.05, 0.42), (0.0, 0.43)], c, axis="y", at=(0, 0, 0), steps=10), box((1.2, 0.2, 0.02), (0, 0.14, 0.05), c, bevel=0.0), box((0.4, 0.12, 0.015), (0, -0.42, 0.02), c, bevel=0.0), box((0.015, 0.14, 0.16), (0, -0.42, 0.09), c, bevel=0.0), box((0.34, 0.01, 0.03), (0, 0.45, 0), DARK, bevel=0.0, rot=(0, 0.6, 0))]
        turned(o, 40 + i * 110, (x, y, z - 0.25))
        o.append(cyl(0.005, H - z + 0.2, (x, y, (H + z - 0.2) / 2), DARK, verts=4))
        a.part("Toy%d" % i, o, made="wood", on=["Terrace"], ghost=True)
    for x in (-4.0, 0.0, 4.0):
        a.part("Lamp%d" % int(x + 4), [cyl(0.008, 0.5, (x, 0.6, H - 0.25), DARK, verts=4), spin([(0.04, 0.24), (0.22, 0.0), (0.21, 0.0), (0.03, 0.23)], DARK, axis="z", at=(x, 0.6, H - 0.74), steps=16), sphere(0.07, (x, 0.6, H - 0.66), G("#FFE3A8", 2.4), segs=8, rings=6)], on=["Terrace"], ghost=True, made="metal")
    a.light(-3.0, 0.5, 2.6, "#FFDDA8", 1.4, 8.0, night=False)
    a.light(3.4, 0.5, 2.6, "#FFDDA8", 1.4, 8.0, night=False)
    a.light(0, 1.0, zt + 2.0, "#FFDDA8", 0.9, 10.0, night=True)
    a.spot("barista", -4.0, -2.6, 0.12, face=(0, 1))
    a.spot("customer", -3.6, -0.4, 0.12, face=(0, -1))
    a.spot("plant", -6.4, 3.8, 0.12)
    a.spot("plant", 6.3, 3.8, 0.12)
    for i, x in enumerate((-6.2, -2.0, 3.0, 6.4)):
        y = y1 + 2.9
        a.spot("table", x, y, 0.08)
        for q, am in enumerate((200, 340, 90)):
            d = Vector((math.cos(rad(am)), math.sin(rad(am)), 0)) * 0.75
            a.spot("chair", x + d.x, y + d.y, 0.08, face=(-d.x, -d.y))
            if (i * 2 + q) % 3 == 0:
                a.spot("guest", x + d.x, y + d.y, 0.08, face=(-d.x, -d.y))
    a.save()


def taxi(name, rows):
    """A yellow sign beside a taxiway."""
    a = Arch(name)
    w = max(len(s) for s, _ in rows) * 0.42 + 0.5
    h = 0.62 * len(rows) + 0.1
    o = [bx(-w / 2, w / 2, -0.12, 0.12, 0.35, 0.35 + h, INKB, bevel=0.03)]
    for i, (s, kind) in enumerate(rows):
        z = 0.35 + h - 0.36 - i * 0.62
        face, ink = {"y": (L("#FFC21F", 0.7, "#FFC21F"), INKB), "b": (INKB, L("#FFC21F", 1.6, "#FFC21F")), "r": (L("#D8302A", 0.8, "#D8302A"), WHITE)}[kind]
        for f in (-1, 1):
            o += [quad(*((( -w / 2 + 0.06) * -f, f * 0.126, z - 0.27), ((w / 2 - 0.06) * -f, f * 0.126, z - 0.27), ((w / 2 - 0.06) * -f, f * 0.126, z + 0.27), ((-w / 2 + 0.06) * -f, f * 0.126, z + 0.27)), face), words(s, (0, f * 0.132, z), 0.48, ink, face=(0, f))]
            if o[-2].data.polygons[0].normal.y * f < 0:
                o[-2].data.flip_normals()
    for x in (-w * 0.32, w * 0.32):
        o.append(cyl(0.05, 0.4, (x, 0, 0.18), DARK, verts=8))
    a.part("Sign", o, col=[(0, 0, 0.2 + h / 2, w, 0.26, h + 0.35)], made="metal", spec=["burst", 2.5, 60, [2, 2, 1]])
    a.save()


def ap_taxi():
    taxi("ap_taxi", [("A", "b"), ("18-36", "r")])


def ap_taxi2():
    taxi("ap_taxi2", [("TERMINAL >>", "y"), ("<< TREES", "y")])


def ap_taxi3():
    taxi("ap_taxi3", [("<< SCHOOL", "y"), ("CARGO >>", "y")])


ALL = {"ap_mast": ap_mast, "ap_radar": ap_radar, "ap_fuel": ap_fuel, "ap_drill": ap_drill, "ap_mooring": ap_mooring, "ap_localizer": ap_localizer, "ap_welcome": ap_welcome, "ap_club": ap_club,
       "ap_taxi": ap_taxi, "ap_taxi2": ap_taxi2, "ap_taxi3": ap_taxi3, "ap_school": ap_school, "ap_circus": ap_circus, "ap_jets": ap_jets, "ap_cargo": ap_cargo, "ap_firehouse": ap_firehouse}

if __name__ == "__main__":
    main(ALL)
