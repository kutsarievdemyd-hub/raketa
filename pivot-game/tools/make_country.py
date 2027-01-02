"""What stands out in the country: farms, wind turbines, the observatory, a diner, the camp by the lake... (see arch_kit.py)

    cd pivot-game/tools; ONLY=cf_barn blender -b --python make_country.py
"""
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from arch_kit import *  # noqa: E402,F401,F403

WHITE = F("#F4F0E6", 0.6)
RED = T("planks", 2.4, "#B8392E", grime=0.6)
BARNIN = T("planks", 2.4, "#A98258", grime=0.6)
BOARDS = T("planks", 2.4, "#B08A60", grime=0.5)
DARKWOOD = T("planks", 2.4, "#6E5138", grime=0.5)
TIMBER = T("wood", 1.4, "#A87C50", grime=0.4)
OLD = T("wood", 1.4, "#7C6048", grime=0.6)
LOG = T("bark", 1.2, "#C9A27C", grime=0.4)
STONE = T("stone", 1.8, "#B9B2A6")
CONC = T("concrete", 4.0, "#C6C4BC")
SHINGLE = T("shingles", 1.4, "#6C6660", thin=True)
TIN = T("metal", 2.2, "#A9B0B4", thin=True)
STEEL = F("#A7AEB3", 0.35, 0.75)
DARK = F("#2B2F36", 0.6)
INK = F("#1B1D22", 0.6)
HAY = T("litter", 1.6, "#E9C76A", grime=0.3)
YEL = F("#FFC21F", 0.5)
CREAM = F("#EFE6D2", 0.7)
CHROME = F("#D6DCE0", 0.18, 0.9)


def roof_y(prof, y0, y1, m, thick=0.12):
    """A roof whose ridge runs along y: `prof` [(x, z), ...] from eave to eave."""
    low = []
    for x, z in prof:
        low.append((x * 0.985, z - thick))
    return prism(list(prof) + low[::-1], "y", y0, y1, m, "Roof")


def gable(prof, y, m, thick=0.12, holes=()):
    """The wall under such a roof, above its first and last points; `holes`: rectangles (x0, x1, z0, z1)."""
    out = [prism(list(prof), "y", y - thick / 2, y + thick / 2, m, "Gable")]
    if holes:
        o = out[0]
        for x0, x1, z0, z1 in holes:
            c = bx(x0, x1, y - 1, y + 1, z0, z1, m)
            boolean(o, c, "DIFFERENCE")
            kill(c)
    return out


def crossed(x0, x1, z0, z1, y, m, w=0.16, d=0.05):
    """A barn door's white frame with its X."""
    out = [bx(x0, x1, y, y + d, z0, z0 + w, m), bx(x0, x1, y, y + d, z1 - w, z1, m), bx(x0, x0 + w, y, y + d, z0 + w, z1 - w, m), bx(x1 - w, x1, y, y + d, z0 + w, z1 - w, m)]
    for a, b in (((x0 + w, z0 + w), (x1 - w, z1 - w)), ((x0 + w, z1 - w), (x1 - w, z0 + w))):
        out.append(sweep([(a[0], y + d / 2, a[1]), (b[0], y + d / 2, b[1])], d * 0.9, w * 0.9, m, bev=0.0, up=(0, 1, 0)) if False else beam((a[0], y + d / 2, a[1]), (b[0], y + d / 2, b[1]), w * 0.7, m))
    return out


def bale(x, y, z, yaw=0.0, s=1.0):
    o = [box((1.05 * s, 0.5 * s, 0.42 * s), (0, 0, 0), HAY, bevel=0.04, segments=1)]
    for k in (-0.28, 0.28):
        o.append(box((0.03, 0.52 * s, 0.44 * s), (k * s, 0, 0), F("#C8502E", 0.8), bevel=0.0))
    return turned(o, yaw, (x, y, z + 0.21 * s))


def barn(name, red, title, roof="#6C6660"):
    a = Arch(name)
    RED = T("planks", 2.4, red, grime=0.6)
    SHINGLE = T("shingles", 1.4, roof, thin=True)
    W2, D2 = 6.0, 8.0
    prof = [(-6.55, 4.0), (-4.2, 7.5), (0.0, 9.6), (4.2, 7.5), (6.55, 4.0)]
    a.part("Floor", [bx(-W2, W2, -D2, D2 + 0.5, -0.1, 0.05, T("planks", 2.4, "#8A6C4C", grime=0.8))], col=[(0, 0.25, -0.02, 12, 16.5, 0.14)], fixed=True)
    ys = [-7.8, -4.0, 0.0, 4.0, 7.8]
    for i, y in enumerate(ys):
        o = []
        for s in (-1, 1):
            o += [bx(s * 5.8 - 0.14, s * 5.8 + 0.14, y - 0.14, y + 0.14, 0.05, 4.4, OLD), bx(s * 2.6 - 0.13, s * 2.6 + 0.13, y - 0.13, y + 0.13, 0.05, 3.5, OLD) if i < 3 else bx(s * 5.6 - 0.1, s * 5.6 + 0.1, y - 0.1, y + 0.1, 3.0, 4.2, OLD),
                  beam((s * 5.8, y, 4.3), (s * 4.0, y, 7.2), 0.2, OLD), beam((s * 4.0, y, 7.2), (0, y, 9.2), 0.2, OLD), beam((s * 5.7, y, 2.9), (s * 4.4, y, 4.2), 0.14, OLD)]
        o.append(bx(-5.8, 5.8, y - 0.12, y + 0.12, 4.15, 4.4, OLD) if i >= 3 else bx(-5.8, 5.8, y - 0.12, y + 0.12, 3.4, 3.66, OLD))
        o.append(bx(-4.0, 4.0, y - 0.1, y + 0.1, 7.0, 7.2, OLD))
        a.part("Frame%d" % i, o, col=[(s * 5.8, y, 2.2, 0.28, 0.28, 4.4) for s in (-1, 1)], made="wood", spec=["burst", 6.0, 900, [3, 1, 2]])
    for s, n in ((-1, "L"), (1, "R")):
        for k in range(4):
            y0, y1 = ys[k], ys[k + 1]
            if k == 0:
                y0 = -D2
            if k == 3:
                y1 = D2
            ym = (y0 + y1) / 2
            o, c = wall("y", s * W2, 0.14, y0, y1, 0.05, 4.3, RED, [(ym - 0.6, ym + 0.6, 1.5, 2.6)], inner=(BARNIN, None) if s > 0 else (None, BARNIN))
            o += frame("y", s * W2, ym - 0.6, ym + 0.6, 1.5, 2.6, WHITE, w=0.09, deep=0.24, bars_u=1, bars_z=1)
            o.append(bx(s * 6.09 - 0.02, s * 6.09 + 0.02, y0, y1, 0.05, 0.3, WHITE))
            a.part("Wall%s%d" % (n, k), o, col=c, made="wood", on=["Frame%d" % k, "Frame%d" % (k + 1)], spec=["burst", 4.0, 420, [1, 4, 3]])
        q = prof[:3] if s < 0 else prof[2:]
        for k in range(2):
            y0, y1 = (-D2 - 0.5, 0.0) if k == 0 else (0.0, D2 + 0.7)
            a.part("Roof%s%d" % (n, k), [roof_y(q, y0, y1, SHINGLE, 0.14)], col=[(s * 5.35, (y0 + y1) / 2, 5.75, 4.3, y1 - y0, 0.14, (0, s * 0.98, 0)), (s * 2.1, (y0 + y1) / 2, 8.52, 4.8, y1 - y0, 0.14, (0, s * 0.46, 0))], made="wood",
                   on=["Frame%d" % (2 * k), "Frame%d" % (2 * k + 1), "Frame%d" % (2 * k + 2)], spec=["burst", 5.0, 900, [3, 4, 1]])
    gp = [(-6.0, 4.2), (-4.1, 7.35), (0.0, 9.42), (4.1, 7.35), (6.0, 4.2)]
    # the back
    o, c = wall("x", -D2, 0.14, -W2, W2, 0.05, 4.3, RED, [(-0.9, 0.9, 1.6, 2.8)], inner=(None, BARNIN))
    o += frame("x", -D2, -0.9, 0.9, 1.6, 2.8, WHITE, w=0.09, deep=0.24, bars_u=2, bars_z=1)
    a.part("Back", o, col=c, made="wood", on=["Frame0"], spec=["burst", 4.0, 700, [5, 1, 3]])
    a.part("BackTop", gable(gp, -D2, RED), col=[(0, -D2, 5.8, 9.4, 0.14, 3.2), (0, -D2, 8.2, 4.6, 0.14, 1.6)], made="wood", on=["Back", "Frame0"])
    # the front: doors wide open, a hay door above with its hoist
    for s, n in ((-1, "L"), (1, "R")):
        u0, u1 = (-W2, -2.3) if s < 0 else (2.3, W2)
        o, c = wall("x", D2, 0.14, u0, u1, 0.05, 4.3, RED, inner=(BARNIN, None))
        o += [bx(s * 2.3 - 0.1, s * 2.3 + 0.1, D2 - 0.1, D2 + 0.1, 0.05, 4.3, WHITE)]
        x0, x1 = (-4.75, -2.4) if s < 0 else (2.4, 4.75)
        o += [bx(x0, x1, D2 + 0.10, D2 + 0.17, 0.12, 4.1, RED)] + crossed(x0, x1, 0.12, 2.1, D2 + 0.17, WHITE) + crossed(x0, x1, 2.1, 4.1, D2 + 0.17, WHITE)
        a.part("Front" + n, o, col=c + [((x0 + x1) / 2, D2 + 0.14, 2.1, 2.35, 0.1, 4.0)], made="wood", on=["Frame4"], spec=["burst", 4.0, 420, [3, 1, 3]])
    o = gable(gp, D2, RED, holes=[(-0.9, 0.9, 5.2, 7.0)])
    o += [bx(-2.4, 2.4, D2 - 0.1, D2 + 0.12, 4.12, 4.34, WHITE), bx(-1.02, -0.9, D2 - 0.09, D2 + 0.11, 5.1, 7.1, WHITE), bx(0.9, 1.02, D2 - 0.09, D2 + 0.11, 5.1, 7.1, WHITE), bx(-1.02, 1.02, D2 - 0.09, D2 + 0.11, 7.0, 7.12, WHITE), bx(-1.02, 1.02, D2 - 0.09, D2 + 0.11, 5.08, 5.2, WHITE),
          beam((0, D2 - 1.2, 8.9), (0, D2 + 1.5, 8.9), 0.2, OLD), cyl(0.16, 0.08, (0, D2 + 1.25, 8.6), DARK, rot=(0, R90, 0), verts=14), tube([(0, D2 + 1.25, 8.5), (0, D2 + 1.25, 6.4)], 0.018, F("#D9C9A8", 0.9), n=5)]
    for i in range(4):
        z0 = (4.25, 7.35)[i // 2]
        s = -1 if i % 2 else 1
        p, q = ((6.0, 4.2), (4.1, 7.35)) if i < 2 else ((4.1, 7.35), (0.0, 9.42))
        o.append(beam((s * p[0], D2 + 0.1, p[1]), (s * q[0], D2 + 0.1, q[1]), 0.18, WHITE))
    o.append(letters(title, (0, D2 + 0.09, 4.72), 0.58, WHITE, extrude=0.02))
    a.part("FrontTop", o, col=[(s * 3.2, D2, 5.8, 4.4, 0.14, 3.0) for s in (-1, 1)] + [(0, D2, 8.2, 4.4, 0.14, 1.6)], made="wood", on=["FrontL", "FrontR", "Frame4"])
    # the loft with its hay, and the ladder up
    o = [bx(-5.7, 5.7, -7.8, 0.1, 3.66, 3.78, BOARDS)] + bars([(-5.6, 0.0, 3.78), (3.4, 0.0, 3.78)], 0.05, 1.0, OLD, r=0.04)
    a.part("Loft", o, col=[(0, -3.85, 3.72, 11.4, 7.9, 0.12), (-1.1, 0.0, 4.3, 9.0, 0.08, 1.0)], made="wood", on=["Frame0", "Frame1", "Frame2"], spec=["burst", 5.0, 900, [4, 3, 1]])
    rnd = random.Random(3)
    o = []
    for i in range(26):
        lay = 0 if i < 14 else 1 if i < 22 else 2
        j = i if i < 14 else i - 14 if i < 22 else i - 22
        n = (7, 4, 4)[lay]
        o += bale(-4.6 + (j % n) * 1.12 + lay * 0.5, -7.2 + (j // n) * 0.6 + rnd.uniform(-0.05, 0.05), 3.78 + lay * 0.42, rnd.uniform(-5, 5))
    a.part("Hay", o, col=[(-1.2, -6.85, 4.2, 7.8, 1.3, 0.85)], made="wood", on=["Loft"], spec=["burst", 2.0, 260, [4, 1, 2]])
    o = [beam((4.0 + s * 0.25, 0.5, 0.05), (4.0 + s * 0.25, -0.1, 4.7), 0.08, OLD) for s in (-1, 1)] + [bx(3.75, 4.25, 0.42 - k * 0.047, 0.48 - k * 0.047, 0.4 + k * 0.37, 0.45 + k * 0.37, OLD) for k in range(11)]
    slope = raw([(3.65, 0.75, 0.05), (4.35, 0.75, 0.05), (4.35, -0.25, 3.78), (3.65, -0.25, 3.78)], [(0, 1, 2, 3)], OLD, out=False)
    a.part("Ladder", o, col=[(4.0, 0.2, 2.3, 0.5, 0.1, 4.6, (0.125, 0, 0))], made="wood")
    kill(slope)
    # stalls along the left, a workbench and tools on the right
    for i in range(3):
        y = -7.7 + i * 2.5
        o = [bx(-5.85, -3.0, y + 2.4, y + 2.48, 0.2, 1.5, BOARDS), bx(-3.08, -2.96, y + 2.36, y + 2.52, 0.05, 1.7, OLD)] + crossed(-2.95 - 0.01, -2.9, 0.3, 1.4, y + 1, OLD)[:0]
        o += [bx(-3.05, -2.97, y + 0.1, y + 1.0, 0.3 + k * 0.4, 0.42 + k * 0.4, BOARDS) for k in range(3)]
        o += [box((2.4, 1.9, 0.14), (-4.4, y + 1.2, 0.1), HAY, bevel=0.06, segments=1), bx(-5.8, -5.35, y + 0.3, y + 2.1, 0.5, 0.95, OLD), box((0.36, 1.6, 0.12), (-5.57, y + 1.2, 0.93), HAY, bevel=0.03, segments=1)]
        a.part("Stall%d" % i, o, col=[(-4.4, y + 2.44, 0.85, 2.9, 0.1, 1.3), (-3.0, y + 0.55, 0.8, 0.08, 0.9, 1.0)], made="wood", spec=["burst", 2.5, 110, [3, 1, 2]])
        a.spot("cow", -4.3, y + 1.2, 0.18, face=(1, 0.1))
    o = [bx(4.9, 5.85, 1.2, 4.4, 0.85, 0.95, TIMBER)] + [bx(x - 0.05, x + 0.05, y - 0.05, y + 0.05, 0.05, 0.85, OLD) for x in (5.0, 5.75) for y in (1.3, 4.3)] + [bx(4.95, 5.8, 1.25, 4.35, 0.25, 0.3, OLD), box((0.5, 0.3, 0.3), (5.5, 1.8, 1.1), F("#C8353A", 0.4, 0.3), bevel=0.03, segments=1),
          cyl(0.12, 0.3, (5.5, 3.2, 1.1), STEEL, verts=14), cyl(0.05, 0.5, (5.4, 2.6, 0.99), YEL, rot=(R90, 0, 0.4), verts=8)]
    a.part("Bench", o, col=[(5.4, 2.8, 0.5, 0.95, 3.2, 0.9)], made="wood", spec=["burst", 3.0, 120, [1, 3, 1]])
    o = []
    for i, (h, w) in enumerate(((1.5, 0.3), (1.6, 0.26), (1.4, 0.34), (1.55, 0.1))):
        y = 1.5 + i * 0.75
        o += [cyl(0.022, h, (5.86, y, 1.7 + h / 2 - 0.2), TIMBER, verts=6)] + ([beam((5.86, y - w / 2, 1.5), (5.86, y + w / 2, 1.5), 0.03, DARK)] + [cyl(0.01, 0.28, (5.86, y - w / 2 + k * w / 3, 1.37), DARK, verts=5) for k in range(4)] if i % 2 == 0 else [box((0.03, 0.24, 0.32), (5.86, y, 1.42), STEEL, bevel=0.01, segments=1)])
    a.part("Tools", o, made="wood", on=["WallR2"], ghost=True)
    # the cock on the roof
    o = [cyl(0.03, 1.1, (0, 5.0, 10.1), DARK, verts=8), beam((-0.5, 5.0, 10.2), (0.5, 5.0, 10.2), 0.03, DARK), prism([(-0.5, 10.6), (-0.3, 10.95), (-0.12, 10.75), (0.15, 10.8), (0.22, 11.1), (0.34, 11.15), (0.44, 11.0), (0.34, 10.95), (0.3, 10.65), (0.1, 10.5), (-0.25, 10.5)], "y", 4.985, 5.015, F("#D8A020", 0.3, 0.8), "Cock")]
    a.part("Vane", o, made="metal", on=["RoofL1", "RoofR1"], ghost=True)
    for y in (-4.0, 4.0):
        a.part("Lamp%d" % (y > 0), [cyl(0.012, 0.6, (0, y, 6.7), DARK, verts=5), cyl(0.28, 0.16, (0, y, 6.35), F("#3E6B4E", 0.4), r2=0.06, verts=18), sphere(0.09, (0, y, 6.26), L("#FFE2A8", 2.0), segs=10, rings=6)], made="metal", on=["Frame1" if y < 0 else "Frame3"], ghost=True)
        a.light(0, y, 6.0 if y > 0 else 3.2, "#FFD9A0", 1.2, 9.0)
    a.spot("farmer", 0.6, 5.6, 0.05, face=(0.2, 1))
    a.spot("tractor", 0.0, 3.2, 0.05, face=(0, 1))
    a.spot("drum", 5.3, 5.4, 0.05)
    a.spot("ladder", 5.3, 6.4, 0.05, face=(-1, 0))
    a.save()


def cf_silo():
    a = Arch("cf_silo")
    r = 2.5
    m = T("concrete", 2.4, "#CFCBC0")
    a.part("Base", [cyl(r + 0.4, 0.4, (0, 0, 0.15), CONC, verts=32)], col=[(0, 0, 0.15, 5.4, 5.4, 0.4)], fixed=True)
    for k in range(3):
        z0, z1 = 0.35 + k * 4.2, 0.35 + (k + 1) * 4.2
        o = [cyl(r, z1 - z0, (0, 0, (z0 + z1) / 2), m, verts=36)]
        for j in range(5):
            o.append(ring(r, r + 0.035, z0 + 0.4 + j * 0.85, z0 + 0.46 + j * 0.85, STEEL, n=36))
        if k == 1:
            q = letters("MOO", (0, 0.03, z0 + 2.4), 1.7, F("#B8392E", 0.7), extrude=0.05)
            for v in turned(q, 0.0).data.vertices:       # (it goes round with the wall)
                am, rr = v.co.x / r, r + v.co.y
                v.co.x, v.co.y = rr * math.sin(am), rr * math.cos(am)
            o.append(q)
        a.part("Tank%d" % k, o, col=[(0, 0, (z0 + z1) / 2, 4.2, 4.2, z1 - z0), (0, 0, (z0 + z1) / 2, 4.2, 4.2, z1 - z0, (0, 0, R90 / 2))], made="stone", on=["Tank%d" % (k - 1)] if k else None, spec=["burst", 7.0, 5200, [3, 3, 3]])
    top = 0.35 + 12.6
    dome = spin([(r + 0.12, 0.0), (r * 0.94, 0.75), (r * 0.72, 1.45), (r * 0.4, 1.95), (0.0, 2.15)], T("metal", 2.2, "#C9D0D4"), axis="z", steps=32, at=(0, 0, top), smooth=60)
    o = [dome, cyl(0.2, 0.4, (0, 0, top + 2.25), STEEL, verts=12), cyl(0.3, 0.1, (0, 0, top + 2.5), STEEL, r2=0.02, verts=12)]
    a.part("Dome", o, col=[(0, 0, top + 0.6, 3.8, 3.8, 1.2)], made="metal", on=["Tank2"], spec=["burst", 4.0, 400, [3, 3, 1]])
    o = [tube([(r + 0.05, s * 0.25 - 0.9, 0.5), (r + 0.05, s * 0.25 - 0.9, top + 0.4)], 0.03, STEEL, n=6) for s in (-1, 1)] + [beam((r + 0.05, -1.15, 0.9 + i * 0.36), (r + 0.05, -0.65, 0.9 + i * 0.36), 0.03, STEEL) for i in range(34)]
    o += [spin([(0.36, 0.0), (0.36, 11.0), (0.3, 11.0), (0.3, 0.0), (0.36, 0.0)], TIN, axis="z", steps=14, at=(-r - 0.3, 0, 1.2)), box((0.9, 0.9, 0.5), (-r - 0.3, 0, 0.9), F("#B8392E", 0.5), bevel=0.05, segments=1)]
    a.part("Ladder", o, made="metal", on=["Tank0", "Tank1", "Tank2"], ghost=True)
    a.save()


def house(name, side, roof, trim, wood):
    a = Arch(name)
    W2, D2, H1, H2 = 4.8, 4.2, 2.95, 5.7
    SID = T("siding", 2.4, side)
    PLAS = T("plaster", 3.0, "#EBD9B4", grime=0.3)
    FLO = T("wood", 1.4, "#B48A5E", grime=0.4)
    a.part("Floor", [bx(-W2, W2, -D2, D2, 0.0, 0.3, FLO), bx(-W2 - 0.05, W2 + 0.05, -D2 - 0.05, D2 + 0.05, -0.2, 0.2, STONE)], col=[(0, 0, 0.05, 9.7, 8.5, 0.5)], fixed=True)
    o, c = wall("x", D2, 0.2, -W2, W2, 0.3, H1 + 0.3, SID, [(-0.55, 0.55, 0.3, 2.5), (-3.6, -1.9, 1.15, 2.45), (1.9, 3.6, 1.15, 2.45)], inner=(PLAS, None))
    for u in (-3.6, 1.9):
        o += frame("x", D2, u, u + 1.7, 1.15, 2.45, WHITE, w=0.08, deep=0.28, bars_u=1, bars_z=1)
        for s in (-0.3, 1.72):
            o.append(bx(u + s, u + s + 0.28, D2 + 0.1, D2 + 0.15, 1.1, 2.5, F(trim, 0.6)))
    o += [bx(-0.68, -0.55, D2 - 0.13, D2 + 0.13, 0.3, 2.6, WHITE), bx(0.55, 0.68, D2 - 0.13, D2 + 0.13, 0.3, 2.6, WHITE), bx(-0.68, 0.68, D2 - 0.13, D2 + 0.13, 2.5, 2.63, WHITE)]
    a.part("Front", o, col=c, made="wood", spec=["burst", 5.0, 700, [6, 1, 3]])
    for s, n in ((-1, "L"), (1, "R")):
        o, c = wall("y", s * W2, 0.2, -D2, D2, 0.3, H1 + 0.3, SID, [(-2.6, -1.2, 1.15, 2.45), (1.0, 2.4, 1.15, 2.45)], inner=(PLAS, None) if s > 0 else (None, PLAS))
        for u in (-2.6, 1.0):
            o += frame("y", s * W2, u, u + 1.4, 1.15, 2.45, WHITE, w=0.08, deep=0.28, bars_u=1, bars_z=1)
        a.part("Side" + n, o, col=c, made="wood", spec=["burst", 5.0, 600, [1, 5, 3]])
    o, c = wall("x", -D2, 0.2, -W2, W2, 0.3, H1 + 0.3, SID, [(-3.2, -1.7, 1.25, 2.4), (2.0, 3.0, 0.3, 2.4)], inner=(None, PLAS))
    o += frame("x", -D2, -3.2, -1.7, 1.25, 2.4, WHITE, w=0.08, deep=0.28, bars_u=1, bars_z=1)
    a.part("Back", o, col=c, made="wood", spec=["burst", 5.0, 700, [6, 1, 3]])
    # upstairs, closed: windows with the sky in them, curtains
    z0, z1 = H1 + 0.3, H2 + 0.3
    o = [bx(-W2 - 0.12, W2 + 0.12, -D2 - 0.12, D2 + 0.12, z0, z0 + 0.22, WHITE), bx(-W2, W2, -D2, D2, z0 - 0.06, z0, PLAS)]
    for ax, at, u0, u1 in (("x", D2 - 0.1, -W2, W2), ("x", -D2 + 0.1, -W2, W2), ("y", W2 - 0.1, -D2 + 0.2, D2 - 0.2), ("y", -W2 + 0.1, -D2 + 0.2, D2 - 0.2)):
        q, _ = wall(ax, at, 0.2, u0, u1, z0 + 0.22, z1, SID)
        o += q
        off = 0.11 if at > 0 else -0.11
        for u in ((-3.3, -0.65, 2.0) if ax == "x" else (-2.4, 1.1)):
            o += frame(ax, at + off, u, u + 1.3, z0 + 0.75, z0 + 2.15, WHITE, w=0.08, deep=0.1, glass=W("dark"), bars_u=1, bars_z=1)
    a.part("Upstairs", o, col=[(0, 0, (z0 + z1) / 2, 9.6, 8.4, z1 - z0)], made="wood", on=["Front", "SideL", "SideR", "Back"], spec=["burst", 6.0, 4000, [4, 4, 2]])
    prof = [(-W2 - 0.5, z1 - 0.2), (0.0, z1 + 2.9), (W2 + 0.5, z1 - 0.2)]
    o = [roof_y(prof, -D2 - 0.5, D2 + 0.5, T("shingles", 1.4, roof, thin=True), 0.16)]
    for y in (-D2 + 0.1, D2 - 0.1):
        o += gable([(-W2, z1), (0.0, z1 + 2.72), (W2, z1)], y, SID, 0.2)
        o += frame("x", y + (0.11 if y > 0 else -0.11), -0.5, 0.5, z1 + 0.5, z1 + 1.5, WHITE, w=0.08, deep=0.1, glass=W("dark"), bars_u=1, bars_z=1)
    o += [bx(2.4, 3.2, -1.6, -0.8, z1 + 0.4, z1 + 3.4, T("brick", 2.0, "#C98A72")), bx(2.3, 3.3, -1.7, -0.7, z1 + 3.4, z1 + 3.55, CONC)]
    a.part("Roof", o, col=[(s * 2.65, 0, z1 + 1.35, 6.2, 9.4, 0.2, (0, s * 0.53, 0)) for s in (-1, 1)] + [(0, 0, z1 + 0.8, 5.0, 8.2, 1.6)], made="wood", on=["Upstairs"], spec=["burst", 5.0, 1500, [4, 4, 1]])
    # the porch, all along the front
    o = [bx(-W2 - 0.2, W2 + 0.2, D2 + 0.05, D2 + 2.2, 0.14, 0.3, BOARDS)] + [bx(x - 0.1, x + 0.1, D2 + y, D2 + y + 0.2, -0.1, 0.16, STONE) for x in (-4.6, 0, 4.6) for y in (0.3, 1.9)]
    o += [bx(-0.9, 0.9, D2 + 2.2, D2 + 2.5, 0.0, 0.15, BOARDS)]
    a.part("Porch", o, col=[(0, D2 + 1.12, 0.1, 10.0, 2.15, 0.4), (0, D2 + 2.35, 0.05, 1.8, 0.3, 0.2)], fixed=True)
    o = []
    xs = [-4.7, -2.2, -0.95, 0.95, 2.2, 4.7]
    for x in xs:
        o += [bx(x - 0.07, x + 0.07, D2 + 1.95, D2 + 2.09, 0.3, 2.8, WHITE), bx(x - 0.12, x + 0.12, D2 + 1.9, D2 + 2.14, 2.62, 2.74, WHITE)]
    o += bars([(-4.7, D2 + 2.02, 0.3), (-0.95, D2 + 2.02, 0.3)], 0.022, 0.85, WHITE, step=0.2) + bars([(0.95, D2 + 2.02, 0.3), (4.7, D2 + 2.02, 0.3)], 0.022, 0.85, WHITE, step=0.2)
    o += [bx(-4.8, 4.8, D2 + 1.93, D2 + 2.11, 2.74, 2.92, WHITE), quad((-5.1, D2 + 0.05, 3.55), (5.1, D2 + 0.05, 3.55), (5.1, D2 + 2.45, 2.88), (-5.1, D2 + 2.45, 2.88), T("shingles", 1.4, roof, thin=True))]
    a.part("PorchRoof", o, col=[(x, D2 + 2.02, 1.55, 0.16, 0.16, 2.5) for x in xs] + [(s * 2.83, D2 + 2.02, 0.72, 3.7, 0.08, 0.85) for s in (-1, 1)] + [(0, D2 + 1.25, 3.2, 10.2, 2.5, 0.1, (-0.27, 0, 0))], made="wood", on=["Front"], spec=["burst", 4.0, 420, [6, 1, 2]])
    # a swing seat, a rocking chair's not far
    o = [bx(-3.9, -2.4, D2 + 0.6, D2 + 1.05, 0.72, 0.78, TIMBER), bx(-3.9, -2.4, D2 + 0.58, D2 + 0.63, 0.8, 1.3, TIMBER)] + [tube([(x, D2 + 0.8, 0.75), (x, D2 + 0.8, 2.9)], 0.012, DARK, n=4) for x in (-3.85, -2.45)]
    a.part("Swing", o, col=[(-3.15, D2 + 0.82, 0.76, 1.5, 0.45, 0.1)], made="wood", on=["PorchRoof"], spec=["burst", 2.5, 30, [2, 1, 1]])
    # downstairs: a kitchen on the left, a sofa and a stove on the right
    o = [bx(-4.65, -4.0, -3.9, 0.2, 0.3, 1.2, F(wood, 0.6)), bx(-4.68, -3.95, -3.95, 0.25, 1.2, 1.26, T("wood", 1.4, "#C99A66")), bx(-4.66, -4.3, -3.9, 0.2, 1.95, 2.7, F(wood, 0.6)), box((0.62, 0.62, 0.9), (-4.33, -0.75, 0.76), F("#E9E4D8", 0.3), bevel=0.02, segments=1),
         box((0.5, 0.7, 0.06), (-4.3, -2.4, 1.25), STEEL, bevel=0.01, segments=1), tube([(-4.55, -2.4, 1.25), (-4.55, -2.4, 1.55), (-4.35, -2.4, 1.6), (-4.3, -2.4, 1.5)], 0.02, CHROME, n=6), cyl(0.12, 0.18, (-4.3, -0.62, 1.32), F("#C8353A", 0.35), verts=14)]
    for k in range(4):
        o += [bx(-3.99, -3.97, -3.85 + k * 0.78, -3.15 + k * 0.78, 0.4, 1.12, F("#8FB09A", 0.6)), sphere(0.025, (-3.94, -3.3 + k * 0.78, 0.9), CHROME, segs=8, rings=5)]
    a.part("Kitchen", o, col=[(-4.33, -1.85, 0.75, 0.68, 4.15, 0.95), (-4.48, -1.85, 2.3, 0.38, 4.1, 0.75)], made="wood", spec=["burst", 3.0, 300, [1, 4, 2]])
    o = [cyl(0.75, 0.05, (-1.8, -1.6, 1.05), TIMBER, verts=24), cyl(0.06, 0.75, (-1.8, -1.6, 0.68), TIMBER, verts=10), cyl(0.35, 0.05, (-1.8, -1.6, 0.33), TIMBER, verts=16), lathe([(0.0, 0.0), (0.16, 0.02), (0.22, 0.12), (0.2, 0.13), (0.0, 0.03)], (-1.8, -1.6, 1.08), F("#4C86C6", 0.3), steps=18) if False else cyl(0.16, 0.08, (-1.8, -1.6, 1.12), F("#4C86C6", 0.3), verts=16),
         sphere(0.07, (-1.75, -1.58, 1.18), F("#C8353A", 0.4), segs=10, rings=6), sphere(0.07, (-1.86, -1.64, 1.18), F("#86B23E", 0.4), segs=10, rings=6)]
    a.part("Table", o, col=[(-1.8, -1.6, 0.7, 1.1, 1.1, 0.75)], made="wood", spec=["burst", 2.5, 40, [2, 2, 1]])
    for i, (x, y, f) in enumerate(((-1.8, -2.7, 0), (-1.8, -0.5, 180), (-0.75, -1.6, 90))):
        o = [bx(-0.21, 0.21, -0.21, 0.21, 0.43, 0.48, TIMBER), bx(-0.21, 0.21, -0.23, -0.19, 0.6, 1.0, TIMBER)] + [bx(p - 0.02, p + 0.02, q - 0.02, q + 0.02, 0.0, 0.98 if q < 0 else 0.43, TIMBER) for p in (-0.19, 0.19) for q in (-0.19, 0.19)]
        turned(o, f, (x, y, 0.3))
        a.part("Chair%d" % i, o, col=[(x, y, 0.55, 0.42, 0.42, 0.5)], made="wood", spec=["shove", 1.5, 6])
    o = [box((2.0, 0.85, 0.4), (2.9, -3.55, 0.55), F("#8C5A3E", 0.8), bevel=0.08, segments=2), box((2.0, 0.28, 0.75), (2.9, -3.92, 0.9), F("#8C5A3E", 0.8), bevel=0.1, segments=2)] + [box((0.26, 0.85, 0.62), (2.9 + s * 1.05, -3.55, 0.62), F("#7C4E36", 0.8), bevel=0.08, segments=2) for s in (-1, 1)]
    turned(o, 0, (0, 0, 0))
    a.part("Sofa", [q for q in o], col=[(2.9, -3.65, 0.6, 2.3, 0.95, 0.6)], made="wood", spec=["shove", 2.0, 45]) if False else [kill(q) for q in o]
    o = [box((0.85, 2.0, 0.4), (4.2, 0.4, 0.55), F("#8C5A3E", 0.8), bevel=0.08, segments=2), box((0.28, 2.0, 0.75), (4.52, 0.4, 0.9), F("#8C5A3E", 0.8), bevel=0.1, segments=2)] + [box((0.85, 0.26, 0.62), (4.2, 0.4 + s * 1.05, 0.62), F("#7C4E36", 0.8), bevel=0.08, segments=2) for s in (-1, 1)]
    o += [box((0.4, 0.16, 0.36), (4.28, 0.9, 0.93), F("#D8A020", 0.9), bevel=0.06, segments=2, rot=(0, -0.3, 0.1))]
    a.part("Sofa", o, col=[(4.25, 0.4, 0.6, 0.95, 2.3, 0.6)], made="wood", spec=["shove", 2.0, 45])
    o = [box((0.8, 0.7, 0.75), (0.9, -3.55, 0.85), DARK, bevel=0.04, segments=1), quad((0.62, -3.19, 0.65), (1.18, -3.19, 0.65), (1.18, -3.19, 1.05), (0.62, -3.19, 1.05), G("#FF8A30", 1.6)), cyl(0.09, 1.95, (0.9, -3.65, 2.2), DARK, verts=12)] + [bx(0.9 + s * 0.32 - 0.03, 0.9 + s * 0.32 + 0.03, -3.8, -3.3, 0.3, 0.5, DARK) for s in (-1, 1)]
    a.part("Stove", o, col=[(0.9, -3.55, 0.8, 0.8, 0.7, 1.0)], made="metal", spec=["shove", 3.0, 110])
    a.light(0.9, -2.8, 1.0, "#FF9A40", 1.0, 3.5)
    o = [cyl(1.5, 0.02, (2.6, 0.4, 0.31), F("#B8493E", 0.95), verts=32), cyl(1.15, 0.022, (2.6, 0.4, 0.311), F("#E8D9B8", 0.95), verts=32), cyl(0.7, 0.024, (2.6, 0.4, 0.312), F("#4C6E8A", 0.95), verts=32)]
    a.part("Rug", o, fixed=True)
    a.part("Lamp", [cyl(0.01, 0.5, (0, -0.8, 2.95), DARK, verts=5), cyl(0.24, 0.2, (0, -0.8, 2.65), CREAM, r2=0.12, verts=18), sphere(0.07, (0, -0.8, 2.6), L("#FFE2A8", 2.0), segs=8, rings=5)], made="metal", on=["Upstairs"], ghost=True)
    a.light(0, -0.8, 2.4, "#FFD9A0", 1.1, 7.0)
    a.light(0, D2 + 1.2, 2.5, "#FFD9A0", 0.7, 5.0, night=True)
    a.spot("granny", -2.6, -2.6, 0.3, face=(-1, 0.2))
    a.spot("rocker", 3.2, D2 + 1.1, 0.3, face=(0, 1))
    a.save()


def cf_turbine():
    a = Arch("cf_turbine")
    H = 46.0
    WH = F("#F2F4F5", 0.4)
    a.part("Base", [cyl(4.2, 0.6, (0, 0, 0.1), CONC, verts=36)], col=[(0, 0, 0.1, 6.0, 6.0, 0.6), (0, 0, 0.1, 6.0, 6.0, 0.6, (0, 0, R90 / 2))], fixed=True)
    n = 5
    for k in range(n):
        z0, z1 = 0.4 + (H - 0.4) * k / n, 0.4 + (H - 0.4) * (k + 1) / n
        r0, r1 = 2.0 - 0.95 * k / n, 2.0 - 0.95 * (k + 1) / n
        o = [spin([(r0, z0), (r1, z1)], WH, axis="z", steps=28, smooth=60), ring(r0 - 0.04, r0 + 0.03, z0, z0 + 0.1, STEEL, n=28)]
        if k == 0:
            o += [bx(-0.5, 0.5, 1.9, 2.02, 0.9, 3.0, F("#7E8A92", 0.5)), bx(-0.7, 0.7, 1.9, 2.9, 0.4, 0.9, STEEL), letters("DO NOT HUG", (0, 2.03, 3.4), 0.3, F("#C8353A", 0.6))]
        a.part("Tower%d" % k, o, col=[(0, 0, (z0 + z1) / 2, r0 * 1.7, r0 * 1.7, z1 - z0)], made="metal", on=["Tower%d" % (k - 1)] if k else None, spec=["burst", 11.0, 9000, [2, 2, 3]])
    o = [box((2.6, 6.2, 2.7), (0, -0.6, H + 1.1), WH, bevel=0.5, segments=3), box((1.4, 1.2, 0.5), (0, -2.6, H + 2.6), WH, bevel=0.1, segments=1), cyl(0.05, 0.9, (0.5, -2.8, H + 3.1), STEEL, verts=6), sphere(0.16, (0, -2.6, H + 3.0), B("#FF3020", 5.0, "flash"), segs=10, rings=6)]
    a.part("House", o, col=[(0, -0.6, H + 1.1, 2.6, 6.2, 2.7)], made="metal", on=["Tower%d" % (n - 1)], spec=["burst", 7.0, 6000, [2, 3, 2]])
    hub = (0, 3.3, H + 1.2)
    o = [spin([(0.0, 1.15), (0.55, 1.0), (0.95, 0.55), (1.1, 0.0), (1.1, -0.7), (0.0, -0.7)], WH, axis="y", steps=24, at=hub, smooth=60)]
    for b in range(3):
        rows = []
        for i in range(13):
            t = i / 12
            rr = 0.8 + 20.6 * t
            chord = (1.0 + 1.5 * math.sin(min(t * 4.2, 1.0) * math.pi / 2) * (1 - t) + 0.25) * (0.55 if i == 0 else 1.0)
            tw = 0.42 * (1 - t) ** 1.6
            th = 0.42 * (1 - t) + 0.07
            sec = []
            for u, w in ((-0.32, 0.0), (-0.12, 0.5), (0.25, 0.42), (0.68, 0.0), (0.25, -0.35), (-0.12, -0.4)):
                x, y = u * chord, w * th
                sec.append((x * math.cos(tw) - y * math.sin(tw), x * math.sin(tw) + y * math.cos(tw), rr))
            rows.append(sec)
        v = [p for s_ in rows for p in s_]
        f = [(i * 6 + j, i * 6 + (j + 1) % 6, (i + 1) * 6 + (j + 1) % 6, (i + 1) * 6 + j) for i in range(12) for j in range(6)] + [tuple(range(5, -1, -1)), tuple(12 * 6 + j for j in range(6))]
        q = raw(v, f, WH, "Blade", smooth=True, angle=50)
        q.data.materials.append(F("#D8433A", 0.5))
        for p in q.data.polygons:
            z = p.center.z
            if 16.5 < z < 18.6 or z > 20.2:
                p.material_index = 1
        q.data.transform(Matrix.Translation(hub) @ Matrix.Rotation(b * 2 * math.pi / 3, 4, "Y"))
        o.append(q)
    a.part("Rotor", o, made="metal", at=hub, on=["House"], turns=[0, 1, 0, 0.16], ghost=True)
    a.save()


def cf_pump():
    a = Arch("cf_pump")
    H = 9.0
    o = []
    for sx in (-1, 1):
        for sy in (-1, 1):
            o.append(beam((sx * 1.2, sy * 1.2, 0), (sx * 0.18, sy * 0.18, H), 0.08, STEEL))
    for k in range(5):
        z0, z1 = k * 1.75, (k + 1) * 1.75
        r0, r1 = 1.2 - 1.02 * z0 / H, 1.2 - 1.02 * z1 / H
        for i in range(4):
            c = [(1, 1), (1, -1), (-1, -1), (-1, 1)]
            p, q = c[i], c[(i + 1) % 4]
            o.append(beam((p[0] * r0, p[1] * r0, z0), (q[0] * r1, q[1] * r1, z1), 0.035, STEEL))
            o.append(beam((p[0] * r1, p[1] * r1, z1), (q[0] * r1, q[1] * r1, z1), 0.04, STEEL))
    o += [box((0.9, 0.9, 0.05), (0, 0, H - 0.6), BOARDS, bevel=0.0), cyl(0.03, H, (0, 0, H / 2), STEEL, verts=6), cyl(0.12, 1.0, (0, 0, 0.5), DARK, verts=12)]
    a.part("Tower", o, col=[(0, 0, 2.2, 1.9, 1.9, 4.4), (0, 0, 6.6, 0.9, 0.9, 4.6)], made="metal", spec=["burst", 5.0, 380, [1, 1, 4]])
    hub = (0, 0.55, H + 0.35)
    o = [cyl(0.12, 0.4, hub, DARK, rot=(R90, 0, 0), verts=12), ring(1.36, 1.39, -0.02, 0.02, STEEL, n=30), ring(0.62, 0.65, -0.02, 0.02, STEEL, n=24)]
    for q in o[1:]:
        q.data.transform(Matrix.Translation(hub) @ Matrix.Rotation(R90, 4, "X"))
    for i in range(16):
        am = i * math.pi / 8
        q = raw([(-0.09, -0.05, 0.4), (0.09, 0.05, 0.4), (0.22, 0.13, 1.42), (-0.22, -0.13, 1.42)], [(0, 1, 2, 3)], F("#D5DADD" if i % 4 else "#C8353A", 0.4, 0.5, thin=True), out=False)
        q.data.transform(Matrix.Translation(hub) @ Matrix.Rotation(am, 4, "Y"))
        o.append(q)
    a.part("Fan", o, made="metal", at=hub, on=["Tower"], turns=[0, 1, 0, 0.55], ghost=True)
    o = [beam((0, 0.4, H + 0.35), (0, -2.0, H + 0.35), 0.06, DARK), prism([(-1.2, H + 0.1), (-1.3, H + 0.75), (-2.4, H + 1.0), (-2.4, H - 0.3)], "x", -0.012, 0.012, F("#C8353A", 0.5), "Tail"), letters("BREEZE CO.", (0.02, -1.85, H + 0.36), 0.2, WHITE, face=(1, 0))]
    a.part("Tail", o, made="metal", on=["Tower"], ghost=True)
    o = [spin([(1.5, 0.0), (1.5, 0.62), (1.42, 0.62), (1.42, 0.06), (0.0, 0.06)], TIN, axis="z", steps=30, at=(2.9, 0.4, 0.0)), cyl(1.42, 0.02, (2.9, 0.4, 0.5), F("#3F7C8C", 0.08, 0.2), verts=30), tube([(0, 0, 0.9), (1.2, 0.2, 0.95), (1.7, 0.25, 0.7)], 0.035, DARK, n=6)]
    a.part("Trough", o, col=[(2.9, 0.4, 0.3, 2.5, 2.5, 0.6)], made="metal", spec=["burst", 4.0, 160, [3, 3, 1]])
    a.save()


def cf_couch():
    a = Arch("cf_couch")
    FAB = T("fabric", 1.6, "#3F8F7C", grime=0.4)
    FAB2 = T("fabric", 1.6, "#4AA38E", grime=0.4)
    W2 = 8.0
    for i, s in enumerate((-1, 1)):
        for j, y in enumerate((-2.6, 2.3)):
            a.part("Leg%d%d" % (i, j), [cyl(0.42, 1.0, (s * 7.0, y, 0.5), TIMBER, r2=0.6, verts=20)], col=[(s * 7.0, y, 0.5, 0.9, 0.9, 1.0)], made="wood", spec=["burst", 8.0, 800, [2, 2, 1]])
    legs = ["Leg00", "Leg01", "Leg10", "Leg11"]
    a.part("Frame", [box((16.0, 6.4, 1.2), (0, 0, 1.6), FAB, bevel=0.3, segments=3)], col=[(0, 0, 1.6, 16, 6.4, 1.2)], made="wood", on=legs, spec=["burst", 9.0, 5000, [5, 2, 1]])
    for i in range(3):
        x = -4.6 + i * 4.6
        o = [box((4.5, 5.1, 1.25), (x, 0.75, 2.8), FAB2, bevel=0.42, segments=4)]
        if i != 1:
            o.append(sphere(0.16, (x, 0.75, 3.42), FAB, segs=12, rings=6))
        a.part("Seat%d" % i, o, col=[(x, 0.75, 2.8, 4.5, 5.0, 1.2)], made="wood", on=["Frame"], spec=["shove", 6.0, 900])
        o = [box((4.5, 1.5, 3.4), (x, -2.0, 4.9), FAB2, bevel=0.5, segments=4, rot=(0.12, 0, 0))]
        a.part("Back%d" % i, o, col=[(x, -2.0, 4.9, 4.5, 1.4, 3.3, (0.12, 0, 0))], made="wood", on=["Frame"], spec=["shove", 6.0, 700])
    for s, n in ((-1, "L"), (1, "R")):
        o = [box((1.7, 6.6, 3.1), (s * 7.6, 0, 3.0), FAB, bevel=0.35, segments=3), cyl(1.05, 6.7, (s * 7.6, 0, 4.6), FAB, rot=(R90, 0, 0), verts=30), cyl(0.7, 6.8, (s * 7.6, 0, 4.6), FAB2, rot=(R90, 0, 0), verts=24)]
        a.part("Arm" + n, o, col=[(s * 7.6, 0, 3.3, 1.8, 6.6, 3.8)], made="wood", on=["Frame"], spec=["burst", 8.0, 1600, [1, 3, 2]])
    o = [box((2.3, 0.8, 2.2), (-5.0, -0.4, 4.3), F("#E9B83A", 0.9), bevel=0.36, segments=4, rot=(0.35, 0.1, 0.15))]
    a.part("PillowA", o, col=[(-5.0, -0.4, 4.3, 2.0, 0.8, 2.0, (0.35, 0.1, 0.15))], made="wood", on=["Seat0"], spec=["shove", 3.0, 60])
    o = [box((2.3, 0.8, 2.2), (4.9, -0.3, 4.3), F("#D8584A", 0.9), bevel=0.36, segments=4, rot=(0.4, -0.12, -0.2))]
    a.part("PillowB", o, col=[(4.9, -0.3, 4.3, 2.0, 0.8, 2.0, (0.4, -0.12, -0.2))], made="wood", on=["Seat2"], spec=["shove", 3.0, 60])
    # the remote, where it always is
    o = [box((0.7, 2.4, 0.3), (0.6, 1.6, 3.6), DARK, bevel=0.1, segments=2, rot=(0, 0, 0.5))] + [q for i in range(12) for q in turned([cyl(0.08, 0.06, (-0.2 + (i % 3) * 0.2, 0.6 - (i // 3) * 0.32, 0.17), F("#D8433A" if i == 0 else "#C9CDD2", 0.5), verts=10)], 28.6, (0.6, 1.6, 3.6))]
    a.part("Remote", o, col=[(0.6, 1.6, 3.6, 0.7, 2.4, 0.3, (0, 0, 0.5))], made="metal", on=["Seat1"], spec=["shove", 3.0, 40])
    # books to climb up by
    o, c = [], []
    for i, (h, col) in enumerate(((0.55, "#B8392E"), (0.6, "#2F6FB5"), (0.6, "#E9B83A"), (0.6, "#3E8E5A"), (0.55, "#8C5A9E" if False else "#A85A3E"))):
        z = sum((0.55, 0.6, 0.6, 0.6, 0.55)[:i])
        for j in range(0 if i == 0 else 1):
            pass
        y1 = 9.2 - i * 0.95
        o += [bx(-1.6, 1.6, 3.4, y1, z + 0.06, z + h - 0.06, CREAM), bx(-1.7, 1.7, 3.35, y1 + 0.08, z, z + 0.06, F(col, 0.6)), bx(-1.7, 1.7, 3.35, y1 + 0.08, z + h - 0.06, z + h, F(col, 0.6)), bx(-1.75, -1.6, 3.35, y1 + 0.08, z, z + h, F(col, 0.6))]
        o.append(letters(("LIFTING FOR BEGINNERS", "WILL IT FIT? VOL. 9", "PIVOTING: A HISTORY", "DOORS & OTHER ENEMIES", "SIT!")[i], (0.0, y1 + 0.0, z + h / 2), 0.19, INK, extrude=0.0) if False else words(("LIFTING FOR BEGINNERS", "WILL IT FIT? VOL. 9", "PIVOTING: A HISTORY", "DOORS & OTHER ENEMIES", "SIT!")[i], (0.0, y1 + 0.004, z + h / 2), 0.2, INK))
        c.append((0, (3.35 + y1 + 0.08) / 2, z + h / 2, 3.4, y1 + 0.08 - 3.35, h))
    a.part("Books", o, col=c, made="wood", spec=["burst", 7.0, 1500, [2, 4, 2]])
    # the price tag, and the sign
    o = [tube([(8.2, 3.3, 5.4), (8.7, 3.9, 5.0), (8.9, 4.2, 4.4)], 0.05, F("#D9C9A8", 0.9), n=5), box((2.6, 0.08, 1.7), (9.0, 4.25, 3.5), CREAM, bevel=0.03, segments=1), words("$ 999 999.99", (9.0, 4.3, 3.8), 0.36, F("#C8353A", 0.6)), words("DELIVERY NOT INCLUDED", (9.0, 4.3, 3.3), 0.17, INK)]
    a.part("Tag", o, col=[(9.0, 4.25, 3.5, 2.6, 0.1, 1.7)], made="wood", on=["ArmR"], spec=["fall", 3.0, 40])
    o = [bx(-0.1 + s * 2.6, 0.1 + s * 2.6, 9.9, 10.1, 0, 3.2, OLD) for s in (-1, 1)]
    turned(o, 0, (0, 0, 0))
    o += [box((6.4, 0.14, 1.9), (0, 10.0, 2.5), DARKWOOD, bevel=0.03, segments=1), letters("WORLD'S LARGEST COUCH", (0, 10.09, 2.85), 0.42, YEL), words("fits through 0 % of doors", (0, 10.08, 2.2), 0.3, CREAM)]
    turned(o, math.degrees(0.32), (-9.6, -1.6, 0))
    a.part("Sign", o, col=[(-9.6 - 10.0 * math.sin(0.32) + s * 2.6 * math.cos(0.32), -1.6 + 10.0 * math.cos(0.32) + s * 2.6 * math.sin(0.32), 1.7, 0.2, 0.2, 3.4) for s in (-1, 1)] + [(-9.6 - 10.0 * math.sin(0.32), -1.6 + 10.0 * math.cos(0.32), 2.5, 6.4, 0.14, 1.9, (0, 0, 0.32))], made="wood", spec=["burst", 4.0, 160, [3, 1, 2]])
    a.spot("tourist", -3.0, 8.2, 0.0, face=(0, -1))
    a.spot("tourist", 4.6, 7.2, 0.0, face=(-0.2, -1))
    a.spot("sitter", 2.6, 2.7, 3.42, face=(0, 1))
    a.save()


def cf_barn():
    barn("cf_barn", "#B8392E", "BACKACHE FARM")


def cf_barn2():
    barn("cf_barn2", "#5F8494", "STIFF NECK DAIRY", "#7A6E66")


def cf_barn3():
    barn("cf_barn3", "#A9835A", "SORE THUMB ORCHARD", "#5E6A5E")


def cf_house():
    house("cf_house", "#F1EDE2", "#5E6A72", "#3E6B4E", "#7FA08A")


def cf_house2():
    house("cf_house2", "#EBCB84", "#7A5A4A", "#F4F0E6", "#8FA9B8")


def cf_house3():
    house("cf_house3", "#A9C0A6", "#5A5450", "#8E3A30", "#C9A878")


BOARDS_ = {
    1: (["WORLD'S LARGEST", "COUCH"], "2 MILES - bring a truck", "#2F6F5E", "#FFC21F"),
    2: (["THROWN", "YOUR BACK OUT?"], "DR. SNAP, CHIROPRACTOR - we heard it from here", "#F1EDE2", "#C8322E"),
    3: (["YOU JUST", "MISSED IT"], "whatever it was", "#E9B83A", "#1B1D22"),
    4: (["FREE PIANO"], "please. we beg you. exit 66 1/2", "#1F3E5A", "#F4F0E6"),
    5: (["EAT BEFORE", "YOU LIFT"], "THE SLIPPED DISC DINER - next right", "#C8322E", "#FFF3D8"),
    6: (["LOST:", "ONE FRIDGE"], "was on the truck at the last bend", "#F1EDE2", "#2F6FB5"),
    7: (["COWS HAVE", "RIGHT OF WAY"], "they know it", "#3E6B4E", "#F4F0E6"),
    8: (["BUBBLE WRAP", "BY THE MILE"], "you'll need more than you think", "#4C9AA8", "#F4F0E6"),
}


def board(k):
    a = Arch("cf_board%d" % k)
    big, small, back, ink = BOARDS_[k]
    o = []
    for x in (-3.4, 0.0, 3.4):
        o += [bx(x - 0.14, x + 0.14, -0.14, 0.14, -1.5, 7.4, OLD), beam((x, -0.1, 4.6), (x, -2.6, -0.3), 0.16, OLD)]
    a.part("Posts", o, col=[(x, 0, 3.0, 0.28, 0.28, 9.0) for x in (-3.4, 0.0, 3.4)], made="wood", spec=["burst", 5.0, 420, [3, 1, 4]])
    o = [bx(-5.2, 5.2, 0.14, 0.26, 2.9, 7.3, F(back, 0.75))]
    o += [bx(-5.35, 5.35, 0.12, 0.32, 2.75, 2.92, WHITE), bx(-5.35, 5.35, 0.12, 0.32, 7.28, 7.45, WHITE), bx(-5.35, -5.18, 0.12, 0.32, 2.92, 7.28, WHITE), bx(5.18, 5.35, 0.12, 0.32, 2.92, 7.28, WHITE)]
    s = 1.35 if len(big) == 2 else 1.75
    for i, w in enumerate(big):
        o.append(words(w, (0, 0.265, 6.25 - i * 1.35 if len(big) == 2 else 5.6), s if len(w) < 12 else s * 11.5 / len(w), F(ink, 0.6)))
    o.append(words(small, (0, 0.265, 3.45), 0.62 if len(small) < 28 else 0.62 * 28 / len(small), F(ink, 0.6)))
    o += [bx(-5.0, 5.0, 0.5, 1.15, 2.3, 2.36, OLD)] + [beam((x, 0.1, 2.33), (x, 1.15, 2.33), 0.08, OLD) for x in (-4.4, -1.5, 1.5, 4.4)]
    for x in (-3.0, 0.0, 3.0):
        o += [tube([(x, 1.05, 2.36), (x, 1.35, 2.6)], 0.025, DARK, n=5), box((0.4, 0.16, 0.12), (x, 1.38, 2.66), DARK, bevel=0.02, segments=1), box((0.34, 0.04, 0.08), (x, 1.29, 2.69), L("#FFF1D0", 2.5), bevel=0.0)]
    a.part("Board", o, col=[(0, 0.2, 5.1, 10.5, 0.2, 4.6), (0, 0.8, 2.33, 10.0, 0.7, 0.1)], made="wood", on=["Posts"], spec=["burst", 4.0, 520, [5, 1, 3]])
    for x in (-2.6, 2.6):
        a.light(x, 1.6, 3.6, "#FFEBC8", 1.0, 5.5, night=True)
    a.save()


ALL = {**{"cf_board%d" % k: (lambda k=k: board(k)) for k in BOARDS_}, "cf_barn2": cf_barn2, "cf_barn3": cf_barn3, "cf_house2": cf_house2, "cf_house3": cf_house3, "cf_barn": cf_barn, "cf_silo": cf_silo, "cf_house": cf_house, "cf_turbine": cf_turbine, "cf_pump": cf_pump, "cf_couch": cf_couch}

if __name__ == "__main__":
    main(ALL)
