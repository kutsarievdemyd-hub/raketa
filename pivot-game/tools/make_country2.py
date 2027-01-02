"""More of the country: the diner, the sawmill, the cabin and the pier by the lake, the observatory, the scrapyard (see arch_kit.py)

    cd pivot-game/tools; ONLY=cf_diner blender -b --python make_country2.py
"""
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from arch_kit import *  # noqa: E402,F401,F403
from make_country import (BOARDS, CHROME, CONC, CREAM, DARK, DARKWOOD, HAY, INK, LOG, OLD, SHINGLE, STEEL, STONE, TIMBER, TIN, WHITE, YEL, gable, roof_y)  # noqa: E402,F401

REDP = F("#C8322E", 0.35, 0.1)
MINT = F("#A9DCCB", 0.45)
CHECK = T("checker", 1.6, "#FFFFFF", rough=0.6, grime=0.2)
TILE = T("tiles", 1.6, "#EAF4F0", rough=0.7, grime=0.3)


def cf_diner():
    a = Arch("cf_diner")
    W2, D2, Z0 = 9.0, 3.2, 0.35
    a.part("Floor", [bx(-W2, W2, -D2, D2, -0.2, Z0 - 0.02, CONC), bx(-W2 + 0.05, W2 - 0.05, -D2 + 0.05, D2 - 0.05, Z0 - 0.02, Z0, CHECK), bx(-1.3, 1.3, D2, D2 + 1.6, -0.1, 0.18, CONC), bx(-1.3, 1.3, D2, D2 + 0.8, -0.1, Z0 - 0.01, CONC)],
           col=[(0, 0, Z0 / 2 - 0.1, 18, 6.4, Z0 + 0.2), (0, D2 + 1.2, 0.04, 2.6, 0.8, 0.28), (0, D2 + 0.4, 0.12, 2.6, 0.8, 0.44)], fixed=True)
    # the front: steel below, one long window, steel above; the door in the middle
    H = 3.05
    bays = [(-W2, -6.1), (-6.1, -3.6), (-3.6, -1.1), (1.1, 3.6), (3.6, 6.1), (6.1, W2)]
    for i, (u0, u1) in enumerate(bays):
        o, c = wall("x", D2, 0.16, u0, u1, Z0 - 0.35, H, CHROME, [(u0 + 0.12, u1 - 0.12, 1.15, 2.55)], inner=(TILE, None))
        o += frame("x", D2, u0 + 0.12, u1 - 0.12, 1.15, 2.55, CHROME, w=0.05, deep=0.2, bars_u=1)
        for k in range(3):
            o.append(bx(u0, u1, D2 + 0.08, D2 + 0.11, 0.25 + k * 0.26, 0.36 + k * 0.26, REDP))
        a.part("Front%d" % i, o, col=c, made="metal", spec=["burst", 4.5, 260, [2, 1, 3]])
    o, c = wall("x", D2, 0.16, -1.1, 1.1, Z0 - 0.35, H, CHROME, [(-0.6, 0.6, Z0, 2.55)], inner=(TILE, None))
    o += [bx(-0.68, -0.6, D2 - 0.12, D2 + 0.12, Z0, 2.62, REDP), bx(0.6, 0.68, D2 - 0.12, D2 + 0.12, Z0, 2.62, REDP), bx(-0.68, 0.68, D2 - 0.12, D2 + 0.12, 2.55, 2.64, REDP)]
    a.part("DoorWall", o, col=c, made="metal", spec=["burst", 4.5, 200, [3, 1, 2]])
    o = [bx(0.64, 0.72, D2 + 0.14, D2 + 1.24, Z0 + 0.03, 2.5, CHROME)]
    o = [q for q in frame("y", 0.68, D2 + 0.12, D2 + 1.24, Z0 + 0.03, 2.5, CHROME, w=0.1, deep=0.06)] + [bx(0.62, 0.66, D2 + 1.0, D2 + 1.06, 1.1, 1.6, REDP), words("OPEN", (0.64, D2 + 0.68, 1.75), 0.2, REDP, face=(-1, 0)), words("OPEN", (0.72, D2 + 0.68, 1.75), 0.2, REDP, face=(1, 0))]
    [kill(q) for q in []]
    a.part("Door", o, col=[(0.68, D2 + 0.68, 1.45, 0.08, 1.1, 2.1)], made="glass", on=["DoorWall"], spec=["burst", 2.5, 40, [1, 3, 4]])
    for s, n in ((-1, "L"), (1, "R")):
        o, c = wall("y", s * W2, 0.16, -D2, D2, Z0 - 0.35, H, CHROME, [(0.2, 2.6, 1.15, 2.55)], inner=(TILE, None) if s > 0 else (None, TILE))
        o += frame("y", s * W2, 0.2, 2.6, 1.15, 2.55, CHROME, w=0.05, deep=0.2, bars_u=1)
        for k in range(3):
            o.append(bx(s * W2 + s * 0.08 - 0.015, s * W2 + s * 0.08 + 0.015, -D2, D2, 0.25 + k * 0.26, 0.36 + k * 0.26, REDP))
        a.part("Side" + n, o, col=c, made="metal", spec=["burst", 4.5, 420, [1, 3, 3]])
    o, c = wall("x", -D2, 0.16, -W2, W2, Z0 - 0.35, H, T("metal", 2.2, "#C9D0D4"), [(4.6, 5.6, Z0, 2.5), (-3.2, -1.0, 1.7, 2.4)], inner=(None, TILE))
    a.part("Back", o, col=c, made="metal", spec=["burst", 4.5, 800, [6, 1, 3]])
    # a roof with round edges, neon all along it
    prof = [(-D2 - 0.25, H), (-D2 - 0.2, H + 0.35), (-D2 + 0.5, H + 0.62), (0, H + 0.75), (D2 - 0.5, H + 0.62), (D2 + 0.2, H + 0.35), (D2 + 0.25, H)]
    o = [prism(prof, "x", -W2 - 0.25, W2 + 0.25, CHROME, "Roof"), bx(-W2, W2, -D2, D2, H - 0.05, H, T("plaster", 3.0, "#F4F0E6", grime=0.2))]
    for z, col in ((H + 0.12, "#FF4A3A"), (H + 0.24, "#5AF0D8")):
        o.append(tube([(-W2 - 0.29, -D2, z), (-W2 - 0.29, D2 + 0.27, z), (W2 + 0.29, D2 + 0.27, z), (W2 + 0.29, -D2, z)], 0.03, L(col, 3.0, "#E9DAD2" if col[1] == "F" else "#CFE9E2"), n=6))
    a.part("Roof", o, col=[(0, 0, H + 0.33, 18.4, 6.8, 0.66)], made="metal", on=["Front0", "Front1", "Front2", "Front3", "Front4", "Front5", "Back", "SideL", "SideR"], spec=["burst", 5.0, 2400, [5, 3, 1]])
    o = [bx(x - 0.05, x + 0.05, D2 - 0.6, D2 - 0.5, H + 0.4, H + 1.0, STEEL) for x in (-4.5, -1.5, 1.5, 4.5)]
    o += [box((10.4, 0.22, 1.35), (0, D2 - 0.4, H + 1.55), REDP, bevel=0.06, segments=2), letters("THE SLIPPED DISC", (0, D2 - 0.27, H + 1.72), 0.86, L("#FFF3D8", 2.2, "#FFF6E4"), extrude=0.03), words("DINER  -  EAT, SIT, DON'T LIFT", (0, D2 - 0.28, H + 1.12), 0.26, WHITE)]
    a.part("Sign", o, col=[(0, D2 - 0.4, H + 1.5, 10.4, 0.25, 1.4)], made="metal", on=["Roof"], spec=["fall", 3.0, 420])
    a.light(0, D2 + 1.5, H + 0.6, "#FF8A6A", 1.0, 9.0, night=True)
    # inside: the counter, stools, booths, the hatch to the kitchen
    o = [bx(-4.5, 4.5, -0.75, -0.1, Z0, Z0 + 0.92, CHROME), bx(-4.6, 4.6, -0.85, 0.05, Z0 + 0.92, Z0 + 0.98, REDP)] + [bx(-4.5 + i * 0.6, -4.42 + i * 0.6, -0.1, -0.08, Z0 + 0.05, Z0 + 0.88, STEEL) for i in range(16)]
    o += [cyl(0.05, 0.1, (x, -0.35, Z0 + 1.03), F("#C8322E", 0.4), verts=10) for x in (-3.6, -1.2, 1.4, 3.7)] + [cyl(0.05, 0.1, (x + 0.12, -0.32, Z0 + 1.03), YEL, verts=10) for x in (-3.6, -1.2, 1.4, 3.7)]
    o += [cyl(0.17, 0.02, (2.4, -0.45, Z0 + 1.0), WHITE, verts=20), cyl(0.15, 0.08, (2.4, -0.45, Z0 + 1.05), F("#C98A3E", 0.8), r2=0.12, verts=18), spin([(0.19, 0.0), (0.19, 0.12), (0.12, 0.2), (0.0, 0.22)], W(), axis="z", at=(2.4, -0.45, Z0 + 1.0), steps=18)]
    a.part("Counter", o, col=[(0, -0.4, Z0 + 0.49, 9.2, 0.75, 0.98)], made="metal", spec=["burst", 3.5, 420, [6, 1, 2]])
    for i in range(7):
        x = -3.9 + i * 1.3
        a.part("Stool%d" % i, [cyl(0.2, 0.09, (x, 0.55, Z0 + 0.72), REDP, verts=20, bevel=0.03), cyl(0.035, 0.7, (x, 0.55, Z0 + 0.35), CHROME, verts=8), cyl(0.18, 0.03, (x, 0.55, Z0 + 0.015), CHROME, verts=16), ring(0.15, 0.17, Z0 + 0.25, Z0 + 0.27, CHROME, n=16)], col=None, made="metal", spec=["shove", 1.8, 9])
    for i, x in enumerate((-7.7, -5.9, 5.9, 7.7)):
        o = [box((0.62, 1.15, 0.05), (x, 2.35, Z0 + 0.76), WHITE, bevel=0.015, segments=1), bx(x - 0.04, x + 0.04, 2.2, 2.5, Z0, Z0 + 0.74, CHROME)]
        for s in (-1, 1):
            o += [box((0.42, 1.2, 0.2), (x + s * 0.55, 2.35, Z0 + 0.38), REDP, bevel=0.06, segments=2), box((0.13, 1.2, 0.75), (x + s * 0.79, 2.35, Z0 + 0.75), REDP, bevel=0.05, segments=2), bx(x + s * 0.55 - 0.2, x + s * 0.55 + 0.2, 1.8, 2.9, Z0, Z0 + 0.28, CHROME)]
        a.part("Booth%d" % i, o, col=[(x, 2.35, Z0 + 0.4, 0.62, 1.1, 0.8)] + [(x + s * 0.66, 2.35, Z0 + 0.4, 0.4, 1.2, 0.85) for s in (-1, 1)], made="wood", spec=["burst", 2.5, 90, [3, 2, 1]])
        a.spot("booth", x - 0.55, 2.35, Z0 + 0.48, face=(1, 0))
        if i in (0, 2):
            a.spot("booth", x + 0.55, 2.3, Z0 + 0.48, face=(-1, 0))
    o = [bx(-6.2, 6.0, -1.85, -1.7, Z0, H, TILE)]
    kill(o[0])
    o, c = wall("x", -1.8, 0.14, -W2 + 0.1, W2 - 0.1, Z0, H - 0.05, TILE, [(-3.2, 0.6, 1.45, 2.3), (4.4, 5.4, Z0, 2.45)])
    o += [bx(-3.3, 0.7, -1.95, -1.6, 1.4, 1.46, CHROME), bx(-0.9, 1.0, -1.71, -1.69, 2.42, 2.9, INK) if False else bx(1.2, 3.6, -1.72, -1.68, 1.4, 2.7, INK)]
    for i, (t, p) in enumerate((("PIE", "2.50"), ("BIGGER PIE", "3.00"), ("SOUP OF THE DAY", "SOUP"), ("BACK RUB", "SOLD OUT"), ("COFFEE", "FREE*"), ("*NOT REALLY", ""))):
        o += [words(t, (1.32, -1.675, 2.56 - i * 0.2), 0.13, F("#F4F0E6", 0.8), face=(0, 1), align="RIGHT" if False else "LEFT")] + ([words(p, (3.48, -1.675, 2.56 - i * 0.2), 0.13, F("#FFC21F", 0.8), face=(0, 1), align="RIGHT")] if p else [])
    a.part("Hatch", o, col=c, made="wood", spec=["burst", 4.0, 500, [6, 1, 3]])
    o = [bx(-3.0, 0.5, -3.05, -2.4, Z0, Z0 + 0.9, STEEL), box((1.0, 0.55, 0.06), (-2.3, -2.7, Z0 + 0.93), DARK, bevel=0.0), bx(-3.0, -0.2, -3.08, -2.6, 2.35, 2.8, STEEL), box((0.8, 0.7, 1.8), (1.4, -2.7, Z0 + 0.9), F("#E9E4D8", 0.3), bevel=0.05, segments=2), bx(2.2, 4.2, -3.05, -2.5, Z0, Z0 + 0.9, STEEL)]
    o += [cyl(0.07, 0.02, (-2.6 + i * 0.22, -2.65 + 0.12 * (i % 2), Z0 + 0.97), F("#7A3E24", 0.8), verts=12) for i in range(4)]
    a.part("Kitchen", o, col=[(-1.25, -2.7, Z0 + 0.45, 3.5, 0.65, 0.9), (1.4, -2.7, Z0 + 0.9, 0.8, 0.7, 1.8), (3.2, -2.75, Z0 + 0.45, 2.0, 0.55, 0.9)], made="metal", spec=["burst", 4.0, 300, [4, 1, 2]])
    for i, x in enumerate((-6.6, -2.2, 2.2, 6.6)):
        a.part("Lamp%d" % i, [cyl(0.01, 0.4, (x, 0.9, H - 0.22), CHROME, verts=5), sphere(0.17, (x, 0.9, H - 0.55), L("#FFE9C0", 2.2, "#FFF4DE"), segs=16, rings=10)], made="glass", on=["Roof"], ghost=True)
        a.light(x, 0.9, H - 0.7, "#FFE2B0", 0.9, 6.0)
    a.spot("jukebox", 6.9, -1.35, Z0, face=(0, 1))
    a.spot("waiter", -1.6, -1.25, Z0, face=(0, 1))
    a.spot("chef", -1.8, -2.1, Z0, face=(0, -1))
    for i in (1, 2, 5):
        a.spot("drinker", -3.9 + i * 1.3, 0.55, Z0 + 0.77, face=(0, -1))
    a.save()


def cf_eat():
    """The sign you see from the road."""
    a = Arch("cf_eat")
    o = [bx(-0.18, 0.18, -0.18, 0.18, 0, 10.5, STEEL), bx(1.5, 1.8, -0.15, 0.15, 0, 9.0, STEEL)]
    a.part("Pole", o, col=[(0, 0, 5.2, 0.36, 0.36, 10.5), (1.65, 0, 4.5, 0.3, 0.3, 9.0)], made="metal", spec=["burst", 6.0, 700, [1, 1, 4]])
    n = 26
    pts = []
    for i in range(n):
        t = i / n * 2 * math.pi
        pts.append((0.8 + 2.9 * math.copysign(abs(math.cos(t)) ** 0.7, math.cos(t)), 8.3 + 1.6 * math.copysign(abs(math.sin(t)) ** 0.7, math.sin(t))))
    o = [prism(pts, "y", -0.22, 0.22, REDP, "Board")]
    for s in (-1, 1):
        o.append(tube([(x * 0.94 + 0.05, s * 0.25, (z - 8.3) * 0.92 + 8.3) for x, z in pts], 0.035, L("#5AF0D8", 3.0, "#CFE9E2"), n=5, closed=True))
        o.append(letters("EAT", (0.8, s * 0.23, 8.55), 1.75, L("#FFF3D8", 2.6, "#FFF6E4"), face=(0, s), extrude=0.03))
        o.append(words("BEFORE YOU LIFT", (0.8, s * 0.232, 7.35), 0.36, YEL, face=(0, s)))
    a.part("Board", o, col=[(0.8, 0, 8.3, 5.6, 0.44, 3.1)], made="metal", on=["Pole"], spec=["burst", 4.0, 380, [3, 1, 2]])
    # an arrow of bulbs
    o = [prism([(-2.0, 10.4), (2.4, 10.9), (2.2, 10.2), (4.3, 9.0), (3.2, 11.6), (2.6, 11.3), (-1.9, 10.9)][::-1], "y", -0.12, 0.12, YEL, "Arrow")] + [sphere(0.07, (-1.6 + i * 0.5, s * 0.14, 10.66 + i * 0.05), B("#FFF0B0", 3.0, "blink", (i % 3) / 3.0), segs=7, rings=4) for i in range(9) for s in (-1, 1)]
    a.part("Arrow", o, made="metal", on=["Pole"], ghost=True)
    a.light(0.8, 1.6, 8.0, "#FFC9A0", 1.2, 12.0, night=True)
    a.save()


def cf_mill():
    a = Arch("cf_mill")
    W2, D2 = 11.0, 6.0
    a.part("Floor", [bx(-W2, W2, -D2, D2, -0.2, 0.04, T("dirt", 4.0, "#E8C898"))], col=[(0, 0, -0.08, 22, 12, 0.24)], fixed=True)
    xs = [-10.7, -5.35, 0.0, 5.35, 10.7]
    for i, x in enumerate(xs):
        o = []
        for s in (-1, 1):
            o += [bx(x - 0.15, x + 0.15, s * 5.7 - 0.15, s * 5.7 + 0.15, 0, 4.6, OLD), beam((x, s * 5.7, 3.5), (x, s * 4.5, 4.7), 0.16, OLD)]
        o += [bx(x - 0.12, x + 0.12, -5.8, 5.8, 4.55, 4.85, OLD), beam((x, -6.2, 4.7), (x, 0, 7.1), 0.2, OLD), beam((x, 6.2, 4.7), (x, 0, 7.1), 0.2, OLD), beam((x, 0, 4.8), (x, 0, 7.0), 0.18, OLD), beam((x, -2.8, 4.8), (x, -2.8, 6.0), 0.12, OLD), beam((x, 2.8, 4.8), (x, 2.8, 6.0), 0.12, OLD)]
        a.part("Frame%d" % i, o, col=[(x, s * 5.7, 2.3, 0.3, 0.3, 4.6) for s in (-1, 1)], made="wood", spec=["burst", 6.0, 900, [1, 3, 2]])
    for k in range(4):
        x0, x1 = xs[k] - (0.6 if k == 0 else 0), xs[k + 1] + (0.6 if k == 3 else 0)
        q = roofing([(-6.9, 4.62), (0, 7.32), (6.9, 4.62)], x0, x1, T("metal", 2.2, "#A05A42" if k % 2 else "#A9A49C", thin=True), 0.5, 0.05)
        a.part("Roof%d" % k, [q], col=[((x0 + x1) / 2, s * 3.45, 5.97, x1 - x0, 7.4, 0.1, (-s * 0.373, 0, 0)) for s in (-1, 1)], made="metal", on=["Frame%d" % k, "Frame%d" % (k + 1)], spec=["burst", 4.0, 420, [2, 4, 1]])
        o, c = wall("x", -5.7, 0.1, xs[k], xs[k + 1], 0.04, 4.5, BOARDS, [] if k != 1 else [(xs[k] + 1.6, xs[k] + 3.6, 1.4, 2.6)])
        a.part("Back%d" % k, o, col=c, made="wood", on=["Frame%d" % k, "Frame%d" % (k + 1)], spec=["burst", 4.0, 300, [4, 1, 3]])
    # the saw: a long bench on rollers, the blade, its motor, a guard nobody uses
    o = [bx(-7.2, 5.4, -1.1, -0.9, 0.55, 0.8, F("#3E6B4E", 0.5)), bx(-7.2, 5.4, 0.9, 1.1, 0.55, 0.8, F("#3E6B4E", 0.5))] + [cyl(0.09, 1.9, (-7.0 + i * 0.62, 0, 0.78), STEEL, rot=(R90, 0, 0), verts=10) for i in range(20) if not 9 <= i <= 11]
    o += [bx(x - 0.08, x + 0.08, s * 1.0 - 0.08, s * 1.0 + 0.08, 0.0, 0.56, F("#3E6B4E", 0.5)) for x in (-7.0, -3.6, -0.4, 2.6, 5.2) for s in (-1, 1)] + [box((1.5, 1.0, 0.9), (-0.6, 1.9, 0.5), YEL, bevel=0.06, segments=1), cyl(0.32, 0.5, (-0.6, 1.3, 0.62), DARK, rot=(R90, 0, 0), verts=18)]
    o += [bx(-1.5, 0.3, 0.42, 0.52, 1.3, 1.95, F("#C8322E", 0.5)), words("KEEP FINGERS", (-0.6, 0.41, 1.72), 0.2, WHITE, face=(0, -1)), words("(ALL OF THEM)", (-0.6, 0.41, 1.47), 0.16, WHITE, face=(0, -1))]
    a.part("Bench", o, col=[(-0.9, 0, 0.42, 12.6, 2.2, 0.84), (-0.6, 1.9, 0.5, 1.5, 1.0, 0.9)], made="metal", spec=["shove", 6.0, 2200])
    n = 36
    pts = [((0.80 if i % 2 else 0.70) * math.cos(i * math.pi / n), (0.80 if i % 2 else 0.70) * math.sin(i * math.pi / n)) for i in range(2 * n)]
    o = [prism([(x - 0.6, z + 0.82) for x, z in pts], "y", -0.012, 0.012, F("#D5DADD", 0.2, 0.9), "Blade"), cyl(0.16, 0.05, (-0.6, 0, 0.82), DARK, rot=(R90, 0, 0), verts=16)]
    a.part("Blade", o, made="metal", at=(-0.6, 0, 0.82), on=["Bench"], turns=[0, 1, 0, 2.6], ghost=True)
    o = [cyl(0.42, 4.6, (-4.2, 0, 1.28), LOG, rot=(0, R90, 0), verts=18)] + [cyl(0.4, 0.02, (x, 0, 1.28), T("wood", 1.4, "#E3BE8A"), rot=(0, R90, 0), verts=18) for x in (-6.505, -1.895)]
    a.part("Log", o, col=[(-4.2, 0, 1.28, 4.6, 0.8, 0.8)], made="wood", on=["Bench"], spec=["shove", 3.5, 420])
    o = [bx(1.2, 5.2, -0.7 + i * 0.28, -0.46 + i * 0.28, 0.9 + (0.06 if i in (1, 3) else 0), 0.96 + (0.06 if i in (1, 3) else 0), T("wood", 1.4, "#E3BE8A")) for i in range(5)]
    a.part("Planks", o, col=[(3.2, 0, 0.94, 4.0, 1.4, 0.12)], made="wood", on=["Bench"], spec=["burst", 2.5, 90, [1, 4, 1]])
    # a mound of sawdust, a conveyor that made it
    o = [spin([(2.6, 0.0), (1.9, 0.5), (1.0, 1.25), (0.35, 1.7), (0.0, 1.78)], T("sand", 4.0, "#F0CE8E", grime=0.2), axis="z", at=(7.9, -3.2, 0.02), steps=20, smooth=60)]
    a.part("Dust", o, col=None, fixed=True, walk=[spin([(2.6, 0.0), (1.9, 0.5), (1.0, 1.25), (0.35, 1.7), (0.0, 1.78)], TIMBER, axis="z", at=(7.9, -3.2, 0.02), steps=10)])
    o = [beam((1.6, -2.4, 0.5), (7.2, -3.1, 3.1), 0.36, F("#3E6B4E", 0.5)), beam((4.6, -2.78, 0.0), (4.6, -2.78, 1.8), 0.12, STEEL), beam((6.8, -3.05, 0.0), (6.8, -3.05, 2.8), 0.12, STEEL)]
    a.part("Conveyor", o, col=[(4.4, -2.75, 1.8, 6.2, 0.4, 0.4, (0, -0.435, -0.124))], made="metal", spec=["burst", 4.0, 320, [3, 1, 1]])
    o = [bx(-3.4, 3.4, D2 + 0.72, D2 + 0.8, 4.55, 5.55, DARKWOOD), letters("SPLINTER BROS.", (0, D2 + 0.81, 5.2), 0.55, YEL), words("sawmill  -  we saw it coming", (0, D2 + 0.81, 4.75), 0.24, CREAM)]
    a.part("Sign", o, col=[(0, D2 + 0.76, 5.05, 6.8, 0.1, 1.0)], made="wood", on=["Frame2", "Roof1"], spec=["fall", 3.0, 60])
    for x in (-5.35, 5.35):
        a.part("Lamp%d" % (x > 0), [cyl(0.012, 0.5, (x, 0, 4.4), DARK, verts=5), cyl(0.3, 0.15, (x, 0, 4.1), F("#3E6B4E", 0.4), r2=0.07, verts=18), sphere(0.09, (x, 0, 4.03), L("#FFE2A8", 2.0), segs=10, rings=6)], made="metal", on=["Frame1" if x < 0 else "Frame3"], ghost=True)
        a.light(x, 0, 3.8, "#FFE2B0", 1.3, 11.0)
    a.spot("worker", -1.2, -1.7, 0.04, face=(0, 1))
    a.spot("worker", 5.9, 1.4, 0.04, face=(-1, -0.4))
    a.spot("logs", -8.6, 3.4, 0.04, face=(1, 0))
    a.spot("planks", 7.8, 3.6, 0.04, face=(1, 0))
    a.spot("drum", 9.9, 5.0, 0.04)
    a.save()


def cf_cabin():
    a = Arch("cf_cabin")
    W2, D2, H = 3.6, 3.0, 2.7
    a.part("Floor", [bx(-W2, W2, -D2, D2, 0.0, 0.3, BOARDS), bx(-W2 - 0.1, W2 + 0.1, -D2 - 0.1, D2 + 0.1, -0.4, 0.1, STONE), bx(-W2, W2, D2, D2 + 1.7, 0.1, 0.28, BOARDS), bx(-0.7, 0.7, D2 + 1.7, D2 + 2.0, -0.1, 0.14, BOARDS)],
           col=[(0, 0, -0.05, 7.4, 6.2, 0.7), (0, D2 + 0.85, 0.09, 7.2, 1.7, 0.38), (0, D2 + 1.85, 0.0, 1.4, 0.3, 0.28)], fixed=True)
    r = 0.15
    n = int((H - 0.0) / (2 * r * 0.93))

    def logs(axis, at, u0, u1, holes):
        o, c = [], []
        for i in range(n):
            z = 0.3 + r + i * 2 * r * 0.93 + (r * 0.93 if axis == "y" else 0)
            spans = [(u0, u1)]
            for h0, h1, z0, z1 in holes:
                if z + r * 0.7 > z0 and z - r * 0.7 < z1:
                    spans = [q for p in spans for q in ((p[0], min(p[1], h0)), (max(p[0], h1), p[1])) if q[1] - q[0] > 0.05]
            for p, q in spans:
                m = (p + q) / 2
                o.append(cyl(r, q - p, (m, at, z) if axis == "x" else (at, m, z), LOG, rot=(0, R90, 0) if axis == "x" else (R90, 0, 0), verts=10))
        _, c = wall(axis, at, 0.26, u0 + 0.25, u1 - 0.25, 0.3, 0.3 + H, LOG, holes)
        return o, c
    o, c = logs("x", D2, -W2 - 0.3, W2 + 0.3, [(-0.55, 0.55, 0.3, 2.4), (1.4, 2.6, 1.2, 2.2), (-2.6, -1.4, 1.2, 2.2)])
    [kill(q) for q in bpy.context.collection.objects if q.name.startswith("Box") and False]
    for u in (1.4, -2.6):
        o += frame("x", D2, u, u + 1.2, 1.2, 2.2, OLD, w=0.08, deep=0.34, bars_u=1, bars_z=1)
    o += [bx(-0.66, -0.55, D2 - 0.18, D2 + 0.18, 0.3, 2.5, OLD), bx(0.55, 0.66, D2 - 0.18, D2 + 0.18, 0.3, 2.5, OLD), bx(-0.66, 0.66, D2 - 0.18, D2 + 0.18, 2.4, 2.52, OLD)]
    a.part("Front", o, col=c, made="wood", spec=["burst", 5.5, 900, [5, 1, 4]])
    o, c = logs("x", -D2, -W2 - 0.3, W2 + 0.3, [(-2.4, -1.2, 1.2, 2.2)])
    o += frame("x", -D2, -2.4, -1.2, 1.2, 2.2, OLD, w=0.08, deep=0.34, bars_u=1, bars_z=1)
    a.part("Back", o, col=c, made="wood", spec=["burst", 5.5, 900, [5, 1, 4]])
    for s, k in ((-1, "L"), (1, "R")):
        o, c = logs("y", s * W2, -D2 - 0.3, D2 + 0.3, [(0.4, 1.6, 1.2, 2.2)])
        o += frame("y", s * W2, 0.4, 1.6, 1.2, 2.2, OLD, w=0.08, deep=0.34, bars_u=1, bars_z=1)
        a.part("Side" + k, o, col=c, made="wood", spec=["burst", 5.5, 800, [1, 4, 4]])
    top = 0.3 + H + 0.12
    prof = [(-D2 - 0.6, top - 0.12), (0, top + 1.75), (D2 + 2.0, top - 0.5)]
    q = prism([(y, z) for y, z in prof] + [(y, z - 0.16) for y, z in prof[::-1]], "x", -W2 - 0.55, W2 + 0.55, SHINGLE, "Roof")
    o = [q]
    for s in (-1, 1):
        o.append(prism([(-D2, top - 0.05), (0, top + 1.55), (D2, top - 0.05 + 0.1)], "x", s * W2 - 0.09, s * W2 + 0.09, BOARDS, "Gable"))
        for x in (-W2 - 0.3, W2 + 0.3):
            pass
    o += [cyl(0.12, 2 * W2 + 1.3, (0, 0, top + 1.5), LOG, rot=(0, R90, 0), verts=10), cyl(0.1, 2 * W2 + 0.9, (0, D2 + 1.55, top - 0.62), LOG, rot=(0, R90, 0), verts=10)]
    a.part("Roof", o, col=[(0, -1.85, top + 0.8, 8.3, 4.1, 0.16, (0.478, 0, 0)), (0, 2.6, top + 0.62, 8.3, 5.6, 0.16, (-0.42, 0, 0))], made="wood", on=["Front", "Back", "SideL", "SideR"], spec=["burst", 5.0, 1200, [4, 3, 1]])
    o = [cyl(0.1, 2.2, (x, D2 + 1.55, 1.36), LOG, verts=10) for x in (-3.4, -1.2, 1.2, 3.4)] + [cyl(0.05, 2.2, (s * 2.3, D2 + 1.55, z), LOG, rot=(0, R90, 0), verts=8) for s in (-1, 1) for z in (0.75, 1.1)]
    a.part("Posts", o, col=[(x, D2 + 1.55, 1.3, 0.2, 0.2, 2.1) for x in (-3.4, -1.2, 1.2, 3.4)] + [(s * 2.3, D2 + 1.55, 0.75, 2.2, 0.1, 0.8) for s in (-1, 1)], made="wood", spec=["burst", 3.5, 90, [4, 1, 1]])
    # the chimney with its fire
    o = [bx(-W2 - 1.0, -W2 - 0.1, -1.9, -0.5, -0.2, 2.4, STONE), bx(-W2 - 0.85, -W2 - 0.2, -1.55, -0.85, 2.4, 5.6, STONE), bx(-W2 - 0.95, -W2 - 0.1, -1.65, -0.75, 5.6, 5.75, CONC)]
    a.part("Chimney", o, col=[(-W2 - 0.55, -1.2, 1.1, 0.9, 1.4, 2.6), (-W2 - 0.52, -1.2, 4.0, 0.65, 0.7, 3.2)], made="stone", spec=["burst", 7.0, 2600, [1, 2, 4]])
    o = [bx(-W2 + 0.14, -W2 + 0.5, -2.0, -1.65, 0.3, 1.5, STONE), bx(-W2 + 0.14, -W2 + 0.5, -0.75, -0.4, 0.3, 1.5, STONE), bx(-W2 + 0.14, -W2 + 0.56, -2.1, -0.3, 1.5, 1.7, OLD), bx(-W2 + 0.13, -W2 + 0.16, -1.65, -0.75, 0.3, 1.5, DARK), bx(-W2 + 0.14, -W2 + 0.6, -1.65, -0.75, 0.3, 0.36, STONE),
         cyl(0.07, 0.6, (-W2 + 0.35, -1.2, 0.43), LOG, rot=(R90, 0, 0), verts=8), cyl(0.09, 0.4, (-W2 + 0.34, -1.3, 0.65), G("#FF8A2A", 2.0), r2=0.004, verts=7), cyl(0.07, 0.34, (-W2 + 0.36, -1.08, 0.62), G("#FFC24A", 2.0), r2=0.004, verts=7)]
    a.part("Fire", o, col=[(-W2 + 0.35, -1.2, 1.0, 0.45, 1.8, 1.4)], made="stone", spec=["burst", 6.0, 500, [1, 3, 2]])
    a.light(-W2 + 1.1, -1.2, 0.9, "#FF9A40", 1.4, 5.0)
    o = [bx(1.5, 3.4, -2.8, -1.7, 0.3, 0.68, OLD), box((1.85, 1.0, 0.2), (2.45, -2.25, 0.76), F("#E9E2D0", 0.95), bevel=0.06, segments=2), box((1.3, 1.04, 0.1), (2.2, -2.25, 0.86), F("#B8392E", 0.95), bevel=0.04, segments=1), box((0.4, 0.7, 0.14), (3.15, -2.25, 0.92), WHITE, bevel=0.06, segments=2)]
    a.part("Bed", o, col=[(2.45, -2.25, 0.6, 1.9, 1.1, 0.6)], made="wood", spec=["burst", 3.0, 60, [3, 1, 1]])
    o = [bx(-0.3, 1.1, -0.5, 0.4, 1.0, 1.06, TIMBER)] + [bx(x - 0.04, x + 0.04, y - 0.04, y + 0.04, 0.3, 1.0, TIMBER) for x in (-0.2, 1.0) for y in (-0.4, 0.3)] + [cyl(0.05, 0.1, (0.3, 0.0, 1.11), F("#4C86C6", 0.4), verts=12), cyl(0.12, 0.02, (0.7, -0.1, 1.07), WHITE, verts=16)]
    a.part("Table", o, col=[(0.4, -0.05, 0.68, 1.4, 0.9, 0.76)], made="wood", spec=["burst", 2.5, 30, [3, 1, 1]])
    # a moose head: he's not amused
    o = [sphere(0.24, (0.0, -D2 + 0.45, 2.1), F("#6B4A32", 0.95), scale=(0.85, 1.25, 0.95), segs=16, rings=10), sphere(0.17, (0.0, -D2 + 0.78, 1.98), F("#7E5A3E", 0.95), scale=(0.95, 0.9, 0.85), segs=14, rings=8), cyl(0.3, 0.05, (0, -D2 + 0.17, 2.1), OLD, rot=(R90, 0, 0), verts=20)]
    for s in (-1, 1):
        o += [sphere(0.03, (s * 0.15, -D2 + 0.62, 2.18), INK, segs=8, rings=5), prism([(s * 0.12, 2.3), (s * 0.5, 2.45), (s * 0.95, 2.4), (s * 0.95, 2.7), (s * 0.8, 2.55), (s * 0.72, 2.78), (s * 0.6, 2.58), (s * 0.45, 2.74), (s * 0.38, 2.55), (s * 0.12, 2.4)][::s], "y", -D2 + 0.4, -D2 + 0.45, F("#D9C49A", 0.8), "Antler")]
    a.part("Moose", o, made="wood", on=["Back"], ghost=True)
    a.light(0, 0.4, 2.6, "#FFD9A0", 0.8, 6.0)
    a.spot("hermit", 1.4, -0.3, 0.3, face=(-1, 0))
    a.spot("porch", 2.4, D2 + 0.8, 0.28, face=(0, 1))
    a.save()


def cf_pier():
    """Goes out over the water along +y; its foot is at y = 0."""
    a = Arch("cf_pier")
    for k in range(6):
        y0, y1 = k * 3.6 - 1.0, (k + 1) * 3.6 - 1.0
        o = []
        n = 13
        for i in range(n):
            y = y0 + (y1 - y0) * (i + 0.5) / n
            o.append(bx(-1.05, 1.05, y - 0.125, y + 0.125, 0.5, 0.56, BOARDS))
        for s in (-1, 1):
            o += [bx(s * 0.8 - 0.06, s * 0.8 + 0.06, y0, y1, 0.32, 0.5, OLD), cyl(0.11, 4.2, (s * 1.0, y1 - 0.3, -1.1), OLD, verts=10), cyl(0.12, 0.04, (s * 1.0, y1 - 0.3, 1.02), WHITE, verts=10)]
        a.part("Deck%d" % k, o, col=[(0, (y0 + y1) / 2, 0.46, 2.1, y1 - y0, 0.2)] + [(s * 1.0, y1 - 0.3, -0.6, 0.22, 0.22, 3.2) for s in (-1, 1)], made="wood", spec=["burst", 5.0, 380, [2, 4, 1]])
    y0 = 6 * 3.6 - 1.0
    o = [bx(-3.6, 3.6, y0 + 0.02 + i * 0.28, y0 + 0.27 + i * 0.28, 0.5, 0.56, BOARDS) for i in range(11)] + [bx(x - 0.06, x + 0.06, y0, y0 + 3.1, 0.32, 0.5, OLD) for x in (-3.2, 0, 3.2)] + [cyl(0.11, 4.2, (x, y, -1.1), OLD, verts=10) for x in (-3.4, 3.4) for y in (y0 + 0.3, y0 + 2.8)]
    a.part("End", o, col=[(0, y0 + 1.55, 0.46, 7.2, 3.1, 0.2)] + [(x, y, -0.6, 0.22, 0.22, 3.2) for x in (-3.4, 3.4) for y in (y0 + 0.3, y0 + 2.8)], made="wood", spec=["burst", 5.0, 700, [4, 2, 1]])
    o = [bx(-0.4, 0.4, y0 + 2.4, y0 + 2.44, 0.7, 1.4, YEL), words("NO DIVING", (0, y0 + 2.395, 1.2), 0.15, INK, face=(0, -1)), words("(NO DEPTH)", (0, y0 + 2.395, 0.98), 0.11, INK, face=(0, -1)), bx(-0.04, 0.04, y0 + 2.44, y0 + 2.52, 0.5, 1.45, OLD)]
    a.part("Sign", o, col=[(0, y0 + 2.44, 0.95, 0.8, 0.12, 0.9)], made="wood", on=["End"], spec=["burst", 2.0, 8, [2, 1, 1]])
    a.spot("angler", -2.4, y0 + 2.6, 0.56, face=(-0.3, 1))
    a.spot("angler", 2.6, y0 + 1.4, 0.56, face=(1, 0.2))
    for s, y in ((-1, 5.0), (1, 8.4), (-1, 12.5)):
        a.spot("boat", s * 2.1, y, 0.0, face=(0, 1))
    a.save()


def cf_observ():
    a = Arch("cf_observ")
    R0, H = 6.4, 5.0
    m = T("plaster", 3.0, "#F2F0EA", grime=0.5)
    n = 16
    a.part("Floor", [cyl(R0 + 1.6, 0.5, (0, 0, -0.05), CONC, verts=48), cyl(R0 - 0.1, 0.03, (0, 0, 0.21), T("parquet", 1.6, "#B98A5A", grime=0.2), verts=48)], col=[(0, 0, -0.05, 13.0, 13.0, 0.5), (0, 0, -0.05, 13.0, 13.0, 0.5, (0, 0, R90 / 2))], fixed=True)
    for i in range(n):
        am = 360.0 * i / n + 90.0
        if i == 0:
            continue
        a0, a1 = am - 180.0 / n, am + 180.0 / n
        o = [ring(R0 - 0.3, R0, 0.2, H, m, a0, a1, 4), ring(R0, R0 + 0.12, 0.2, 0.7, STONE, a0, a1, 4), ring(R0 - 0.05, R0 + 0.16, H - 0.35, H, F("#3F6E8C", 0.4, 0.3), a0, a1, 4)]
        if i % 3 == 1:
            p = arcp(R0 + 0.01, am)
            q = [bx(-0.55, 0.55, -0.02, 0.03, 1.6, 3.4, W("dark")), bx(-0.68, 0.68, -0.04, 0.06, 1.45, 1.6, F("#3F6E8C", 0.4, 0.3)), bx(-0.68, 0.68, -0.04, 0.06, 3.4, 3.55, F("#3F6E8C", 0.4, 0.3)), bx(-0.68, -0.55, -0.04, 0.06, 1.6, 3.4, F("#3F6E8C", 0.4, 0.3)), bx(0.55, 0.68, -0.04, 0.06, 1.6, 3.4, F("#3F6E8C", 0.4, 0.3))]
            o += turned(q, am - 90, (p.x, p.y, 0))
        a.part("Wall%d" % i, o, col=tier(R0 - 0.3, R0, 0.2, H, n, [k for k in range(n) if k != i], 90.0), made="stone", spec=["burst", 6.0, 1800, [2, 1, 4]])
    p = arcp(R0 - 0.15, 90)
    o = [bx(-1.4, -0.75, R0 - 0.5, R0 + 0.35, 0.2, 3.4, m), bx(0.75, 1.4, R0 - 0.5, R0 + 0.35, 0.2, 3.4, m), bx(-1.6, 1.6, R0 - 0.55, R0 + 0.5, 3.0, 3.7, F("#3F6E8C", 0.4, 0.3)), bx(-1.4, 1.4, R0 - 0.35, R0 - 0.05, 3.7, H, m), words("STARGAZER OBSERVATORY", (0, R0 + 0.505, 3.45), 0.19, WHITE), words("aliens: please use side door", (0, R0 + 0.505, 3.18), 0.13, YEL)]
    a.part("Porch", o, col=[(s * 1.08, R0 - 0.08, 1.7, 0.65, 0.85, 3.2) for s in (-1, 1)] + [(0, R0 - 0.1, 4.0, 3.0, 0.9, 1.9)], made="stone", spec=["burst", 6.0, 2400, [4, 1, 3]])
    # the dome, open at its slit
    sl = 0.17
    v, f = [], []
    nu, nw = 40, 9
    for i in range(nu + 1):
        t = math.pi / 2 + sl + (2 * math.pi - 2 * sl) * i / nu
        for j in range(nw + 1):
            e = (math.pi / 2) * j / nw * 0.985
            v.append((R0 * 1.02 * math.cos(e) * math.cos(t), R0 * 1.02 * math.cos(e) * math.sin(t), H + R0 * 0.96 * math.sin(e)))
    f = [(i * (nw + 1) + j, (i + 1) * (nw + 1) + j, (i + 1) * (nw + 1) + j + 1, i * (nw + 1) + j + 1) for i in range(nu) for j in range(nw)]
    dome = raw(v, f, T("metal", 2.2, "#D9E0E4", thin=True), "Dome", out=False, smooth=True, angle=60)
    o = [dome, ring(R0 - 0.1, R0 + 0.22, H - 0.05, H + 0.22, F("#3F6E8C", 0.4, 0.3), n=48)]
    for s in (-1, 1):
        t = math.pi / 2 + s * sl
        o.append(sweep([(R0 * 1.03 * math.cos(e) * math.cos(t), R0 * 1.03 * math.cos(e) * math.sin(t), H + R0 * 0.97 * math.sin(e)) for e in [math.pi / 2 * k / 10 * 0.97 for k in range(11)]], 0.16, 0.2, F("#3F6E8C", 0.4, 0.3), bev=0.0))
    walls = ["Wall%d" % i for i in range(1, n)] + ["Porch"]
    a.part("Dome", o, col=[(1.9 * s, -0.8, H + 5.2, 3.0, 5.0, 0.4) for s in (-1, 1)] + [(s * 4.4, -0.4, H + 3.4, 1.6, 7.0, 2.6, (0, s * 0.7, 0)) for s in (-1, 1)] + [(s * 5.9, 0, H + 1.3, 0.5, 7.0, 2.6) for s in (-1, 1)] + [(0, -5.6, H + 1.6, 7.0, 0.6, 3.2)], made="metal", on=walls, spec=["burst", 6.0, 3800, [4, 4, 2]])
    # the telescope
    o = [cyl(0.7, 2.2, (0, 0, 1.3), CONC, r2=0.5, verts=24), box((0.5, 0.9, 1.1), (0, 0, 2.9), F("#2F4E8C", 0.4, 0.2), bevel=0.08, segments=2)]
    a.part("Pier", o, col=[(0, 0, 1.4, 1.1, 1.1, 2.6)], made="stone", spec=["burst", 7.0, 2400, [2, 2, 2]])
    tb = [cyl(0.62, 5.2, (0, 0, 0.9), WHITE, verts=28), cyl(0.66, 0.35, (0, 0, 3.35), F("#2F4E8C", 0.4, 0.2), verts=28), cyl(0.56, 0.03, (0, 0, 3.54), F("#1A2A44", 0.05, 0.4), verts=28), cyl(0.66, 0.5, (0, 0, -1.6), F("#2F4E8C", 0.4, 0.2), verts=28), cyl(0.18, 0.6, (0, 0, -2.0), DARK, verts=14), cyl(0.09, 2.4, (0.8, 0, 0.4), WHITE, verts=12), cyl(0.05, 0.3, (0, -0.15, -2.35), DARK, verts=10)]
    for q in tb:
        q.data.transform(Matrix.Translation((0, 0, 4.0)) @ Matrix.Rotation(rad(-48), 4, "X") @ q.matrix_world)
        q.matrix_world = Matrix.Identity(4)
    a.part("Telescope", tb, col=[(0, 0.9 * math.sin(rad(48)), 4.0 + 0.9 * math.cos(rad(48)), 1.3, 1.3, 5.4, (rad(-48), 0, 0))], made="metal", on=["Pier"], spec=["burst", 5.0, 900, [1, 1, 4]])
    o = [bx(-4.6, -2.4, -4.0, -3.2, 0.95, 1.0, TIMBER), bx(-4.5, -4.4, -3.9, -3.3, 0.2, 0.95, TIMBER), bx(-2.6, -2.5, -3.9, -3.3, 0.2, 0.95, TIMBER), box((0.7, 0.06, 0.45), (-3.9, -3.75, 1.32), DARK, bevel=0.01, segments=1), quad((-4.2, -3.715, 1.13), (-3.6, -3.715, 1.13), (-3.6, -3.715, 1.5), (-4.2, -3.715, 1.5), G("#4AE08A", 1.2)), box((0.7, 0.06, 0.45), (-3.1, -3.75, 1.32), DARK, bevel=0.01, segments=1), quad((-3.4, -3.715, 1.13), (-2.8, -3.715, 1.13), (-2.8, -3.715, 1.5), (-3.4, -3.715, 1.5), G("#5AA8FF", 1.2)),
         cyl(0.05, 0.1, (-2.6, -3.4, 1.05), F("#C8322E", 0.4), verts=12)]
    a.part("Desk", o, col=[(-3.5, -3.6, 0.6, 2.2, 0.8, 0.8)], made="wood", spec=["burst", 3.0, 70, [3, 1, 1]])
    a.light(0, 0, 4.6, "#FFDCA8", 1.2, 10.0)
    a.light(-3.5, -3.2, 1.6, "#8AD8FF", 0.6, 3.5)
    a.spot("scientist", -3.4, -2.6, 0.22, face=(0, -1))
    a.spot("stargazer", 0.5, -2.7, 0.22, face=(-0.2, 1))
    a.spot("alien", 7.3, 1.0, 0.2, face=(1, 0.1))
    a.save()


def cf_scrap():
    """The crane with its magnet, and what it has on it."""
    a = Arch("cf_scrap")
    ORG = F("#E9A82E", 0.45, 0.2)
    a.part("Tracks", [box((0.7, 4.4, 0.9), (s * 1.3, 0, 0.45), DARK, bevel=0.18, segments=2) for s in (-1, 1)] + [cyl(0.36, 0.72, (s * 1.3, y, 0.45), STEEL, rot=(0, R90, 0), verts=16) for s in (-1, 1) for y in (-1.7, 0, 1.7)] + [bx(-1.1, 1.1, -1.4, 1.4, 0.6, 1.0, DARK)], col=[(0, 0, 0.5, 3.3, 4.4, 1.0)], made="metal", spec=["shove", 9.0, 9000])
    o = [box((2.8, 3.6, 1.5), (0, -0.7, 1.85), ORG, bevel=0.14, segments=2), box((1.1, 1.5, 1.9), (0.95, 1.2, 2.1), ORG, bevel=0.1, segments=1), box((1.12, 1.2, 0.9), (0.97, 1.4, 2.55), W("dark"), bevel=0.04, segments=1), letters("PICK-UP LINE", (-1.41, -0.7, 2.0), 0.42, INK, face=(-1, 0), extrude=0.005), bx(-1.3, 1.3, -2.7, -2.4, 1.2, 2.4, DARK), cyl(0.08, 0.7, (-0.8, -1.9, 2.9), DARK, verts=10)]
    a.part("House", o, col=[(0, -0.7, 1.85, 2.8, 3.6, 1.5), (0.95, 1.3, 2.1, 1.1, 1.5, 1.9)], made="metal", on=["Tracks"], spec=["shove", 8.0, 7000])
    o = []
    p0, p1 = Vector((-0.4, 1.0, 2.2)), Vector((-0.4, 10.5, 11.0))
    d = (p1 - p0).normalized()
    up = Vector((0, -d.z, d.y))
    nn = 12
    cs = [(-0.45, 0.35), (0.45, 0.35), (0.45, -0.35), (-0.45, -0.35)]
    for x, w in cs:
        o.append(beam(p0 + Vector((x, 0, 0)) + up * w, p1 + Vector((x * 0.6, 0, 0)) + up * w * 0.6, 0.09, ORG))
    for i in range(nn):
        for s in (-1, 1):
            q0, q1 = p0 + (p1 - p0) * (i / nn), p0 + (p1 - p0) * ((i + 1) / nn)
            k0, k1 = 1 - 0.4 * i / nn, 1 - 0.4 * (i + 1) / nn
            o.append(beam(q0 + Vector((s * 0.45 * k0, 0, 0)) + up * (0.35 if i % 2 else -0.35) * k0, q1 + Vector((s * 0.45 * k1, 0, 0)) + up * (-0.35 if i % 2 else 0.35) * k1, 0.045, ORG))
    o += [tube([(-0.4, -1.8, 3.2), (-0.4, 10.5, 11.1)], 0.025, DARK, n=5), cyl(0.3, 0.2, (-0.4, 10.6, 11.0), DARK, rot=(0, R90, 0), verts=16)]
    a.part("Boom", o, col=[(-0.4, 5.75, 6.6, 0.8, 12.9, 0.7, (0.747, 0, 0))], made="metal", on=["House"], spec=["burst", 6.0, 1600, [1, 5, 1]])
    o = [tube([(-0.4, 10.8, 11.0), (-0.4, 10.8, 6.1)], 0.025, DARK, n=5), cyl(0.85, 0.3, (-0.4, 10.8, 5.6), DARK, verts=24), cyl(0.5, 0.25, (-0.4, 10.8, 5.85), ORG, verts=20)] + [tube([(-0.4 + 0.6 * math.cos(k * 2.09), 10.8 + 0.6 * math.sin(k * 2.09), 5.75), (-0.4, 10.8, 6.4)], 0.02, STEEL, n=4) for k in range(3)]
    a.part("Magnet", o, col=[(-0.4, 10.8, 5.65, 1.6, 1.6, 0.5)], made="metal", on=["Boom"], spec=["fall", 3.0, 700])
    a.spot("car", -0.4, 10.8, 3.95, face=(0.6, 1))
    a.spot("driver", 0.95, 1.9, 0.0, face=(0, 1))
    a.save()


def _cube(rnd, x, y, z, s, col):
    """A car, after."""
    o = [box((1.5 * s, 1.1 * s, 0.95 * s), (x, y, z + 0.475 * s), F(col, 0.4, 0.3), bevel=0.05, segments=1, rot=(0, 0, rnd.uniform(-0.12, 0.12)))]
    for k in range(9):
        side = rnd.randrange(4)
        u, w = rnd.uniform(-0.5, 0.5), rnd.uniform(0.15, 0.8)
        c = rnd.choice(("#2B2F36", "#A7AEB3", "#7E8A92", col, "#1B1D22", "#5C636B"))
        p = {0: (x + u * 1.3 * s, y + 0.55 * s), 1: (x + u * 1.3 * s, y - 0.55 * s), 2: (x + 0.75 * s, y + u * s), 3: (x - 0.75 * s, y + u * s)}[side]
        o.append(box((rnd.uniform(0.2, 0.7), rnd.uniform(0.12, 0.35), rnd.uniform(0.1, 0.4)), (p[0], p[1], z + w * s), F(c, 0.4, 0.4), bevel=0.0, rot=(rnd.uniform(-0.4, 0.4), rnd.uniform(-0.4, 0.4), 0 if side < 2 else R90)))
    return o


def cf_cubes():
    a = Arch("cf_cubes")
    rnd = random.Random(5)
    cols = ["#C8322E", "#2F6FA8", "#E9B83A", "#3E8E5A", "#D9D4C8", "#7E4A3A", "#4C9AA8", "#8A8F96"]
    k = 0
    for i in range(4):
        for j in range(3 if i < 3 else 2):
            z = j * 0.95
            x = -2.6 + i * 1.72 + rnd.uniform(-0.06, 0.06)
            y = rnd.uniform(-0.12, 0.12)
            a.part("Cube%d_%d" % (i, j), _cube(rnd, x, y, z, 1.0, cols[k % 8]), col=[(x, y, z + 0.475, 1.5, 1.1, 0.95)], made="metal", on=["Cube%d_%d" % (i, j - 1)] if j else None, spec=["shove", 5.0, 900])
            k += 1
    a.save()


def cf_gate():
    a = Arch("cf_gate")
    o = []
    for s in (-1, 1):
        o += [bx(s * 4.0 - 0.2, s * 4.0 + 0.2, -0.2, 0.2, 0, 4.6, F("#8A5A3E", 0.7, 0.3))]
        q = ribbed((s * 1.0 if False else s * 4.1, 0.25), (s * 6.4, 1.6), 0.05, 2.5, T("metal", 2.2, "#9A6A4A", thin=True), 0.3, 0.05)
        o.append(q)
    a.part("Posts", o, col=[(s * 4.0, 0, 2.3, 0.4, 0.4, 4.6) for s in (-1, 1)], made="metal", spec=["burst", 6.0, 500, [2, 1, 3]])
    o = [bx(-4.3, 4.3, -0.12, 0.12, 4.0, 5.4, T("metal", 2.2, "#C98A3E", thin=False)), letters("JUNK IN THE TRUNK", (0, 0.13, 4.85), 0.72, INK), words("scrapyard  -  we take it easy, and everything else", (0, 0.13, 4.28), 0.25, INK), letters("COME BACK SOON", (0, -0.13, 4.7), 0.6, INK, face=(0, -1))]
    tyre = [torus(0.42, 0.16, (x, 0, 5.75), INK, rot=(R90, 0, 0)) for x in (-3.6, 3.6)]
    a.part("Sign", o + tyre, col=[(0, 0, 4.7, 8.6, 0.24, 1.4)], made="metal", on=["Posts"], spec=["burst", 4.0, 420, [4, 1, 1]])
    a.save()


ALL = {"cf_diner": cf_diner, "cf_eat": cf_eat, "cf_mill": cf_mill, "cf_cabin": cf_cabin, "cf_pier": cf_pier, "cf_observ": cf_observ, "cf_scrap": cf_scrap, "cf_cubes": cf_cubes, "cf_gate": cf_gate}

if __name__ == "__main__":
    main(ALL)
