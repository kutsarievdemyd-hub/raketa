"""The snow island's own: the lift up the mountain, the square with its rink, the summit house, igloos, ice huts (see arch_kit.py)

    cd pivot-game/tools; ONLY=sn_tree blender -b --python make_alps.py
"""
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from arch_kit import *  # noqa: E402,F401,F403
from make_country import BOARDS, CHROME, CONC, CREAM, DARK, DARKWOOD, INK, LOG, OLD, STEEL, STONE, TIMBER, WHITE, YEL, gable, roof_y  # noqa: E402,F401

SNOW = T("snow", 5.0, "#FFFFFF")
ICE = T("ice", 6.0, "#CFE9F5", rough=0.5)
RED = F("#C8322E", 0.4)
GREEN = F("#3E6B4E", 0.6)
BLUE = F("#2F6FB5", 0.4)
PLANK = T("planks", 2.4, "#8A5E3C", grime=0.4)
WARM = L("#FFD9A0", 2.2, "#F4E4C4")


def snowcap(prof, y0, y1, up=0.28):
    """Snow lying on a gabled roof whose ridge runs along y."""
    low = [(x * 0.99, z + 0.01) for x, z in prof]
    hi = [(x * 0.96, z + up * (0.8 if abs(x) > 1 else 1.0)) for x, z in prof]
    return prism(hi + low[::-1], "y", y0, y1, SNOW, "Cap")


def sn_rink():
    """An ice rink with its boards; the ice is what you slide on."""
    a = Arch("sn_rink")
    LX, LY = 12.0, 7.0
    a.part("Ice", [bx(-LX, LX, -LY, LY, -0.1, 0.05, ICE), ring(1.9, 2.0, 0.05, 0.054, RED, n=32), bx(-0.06, 0.06, -LY + 0.2, LY - 0.2, 0.05, 0.054, RED), bx(-6.1, -6.0, -LY + 0.2, LY - 0.2, 0.05, 0.054, BLUE), bx(6.0, 6.1, -LY + 0.2, LY - 0.2, 0.05, 0.054, BLUE)], col=[(0, 0, -0.025, 24, 14, 0.15)], fixed=True)
    k = 0
    for ax, at, u0, u1 in (("x", LY, -LX, -1.2), ("x", LY, 1.2, LX), ("x", -LY, -LX, LX), ("y", -LX, -LY, LY), ("y", LX, -LY, LY)):
        n = max(1, round((u1 - u0) / 3.0))
        for i in range(n):
            a0, a1 = u0 + (u1 - u0) * i / n, u0 + (u1 - u0) * (i + 1) / n
            def q(p, r, lo, hi, m, t=0.06):
                return bx(p, r, at - t, at + t, lo, hi, m) if ax == "x" else bx(at - t, at + t, p, r, lo, hi, m)
            o = [q(a0 + 0.02, a1 - 0.02, 0.05, 1.05, WHITE), q(a0, a1, 0.05, 0.25, YEL, 0.075), q(a0, a1, 1.02, 1.12, RED, 0.085), q(a0, a0 + 0.08, 0.0, 1.1, STEEL, 0.09)]
            if i % 2 == 0:
                w = ["LIFT", "KNEES!", "OUCH", "ICE CO.", "THUD", "SALT?"][k % 6]
                f = {("x", True): (0, -1), ("x", False): (0, 1), ("y", True): (-1, 0), ("y", False): (1, 0)}[(ax, at > 0)]
                m = (a0 + a1) / 2
                p = (m, at + 0.065 * f[1], 0.62) if ax == "x" else (at + 0.065 * f[0], m, 0.62)
                o.append(words(w, p, 0.42, (RED, BLUE, GREEN)[k % 3], face=f))
            c = ((a0 + a1) / 2, at, 0.56, a1 - a0, 0.14, 1.12) if ax == "x" else (at, (a0 + a1) / 2, 0.56, 0.14, a1 - a0, 1.12)
            a.part("Board%d" % k, o, col=[c], made="wood", spec=["burst", 3.0, 40, [3, 1, 1]])
            k += 1
    # strings of lights from corner to corner
    for i, (x, y) in enumerate(((-LX, -LY), (LX, -LY), (LX, LY), (-LX, LY))):
        a.part("Mast%d" % i, [cyl(0.07, 5.2, (x * 1.03, y * 1.05, 2.6), DARK, verts=8), sphere(0.13, (x * 1.03, y * 1.05, 5.25), WARM, segs=10, rings=6)], col=[(x * 1.03, y * 1.05, 2.6, 0.16, 0.16, 5.2)], made="metal", spec=["topple" if False else "burst", 4.0, 70, [1, 1, 3]])
        a.light(x * 1.03, y * 1.05, 5.0, "#FFE2B0", 1.2, 12.0, night=True)
    cols = ["#FFE2A8", "#FF6A5A", "#7AD88A", "#7AC8FF"]
    o = []
    for p, r in (((-LX * 1.03, -LY * 1.05), (LX * 1.03, LY * 1.05)), ((LX * 1.03, -LY * 1.05), (-LX * 1.03, LY * 1.05))):
        pts = [Vector((p[0] + (r[0] - p[0]) * i / 28, p[1] + (r[1] - p[1]) * i / 28, 5.2 - 1.1 * math.sin(math.pi * i / 28))) for i in range(29)]
        o.append(tube(pts, 0.012, DARK, n=4))
        for i in range(1, 28):
            o.append(sphere(0.055, (pts[i].x, pts[i].y, pts[i].z - 0.07), L(cols[i % 4], 3.0, "#EADFCB"), segs=7, rings=4))
    a.part("Lights", o, made="glass", on=["Mast0", "Mast1", "Mast2", "Mast3"], ghost=True)
    for i, (x, y, fx, fy) in enumerate(((-7, 2, 1, 0.2), (-3, -4, 0.8, -0.4), (2.4, 3, -1, 0), (6.5, -2.4, -0.3, 1), (9.2, 3.4, -1, -0.5))):
        a.spot("skater", x, y, 0.05, face=(fx, fy))
    a.save()


def sn_tree():
    """The big tree on the square."""
    a = Arch("sn_tree")
    H = 15.0
    rnd = random.Random(12)
    a.part("Tub", [cyl(1.5, 1.0, (0, 0, 0.5), RED, verts=28, bevel=0.05), ring(1.5, 1.6, 0.85, 1.05, YEL, n=28), cyl(1.42, 0.05, (0, 0, 1.0), SNOW, verts=28)], col=[(0, 0, 0.5, 2.4, 2.4, 1.0)], made="stone", spec=["burst", 6.0, 900, [2, 2, 1]])
    G1, G2 = F("#2C6B45", 0.9), F("#24583A", 0.9)
    cols = [("#FFD46A", "#E9C98A"), ("#FF5A4A", "#C8322E"), ("#6AB8FF", "#2F6FB5"), ("#FFF1D0", "#F4F0E6")]
    o = [cyl(0.32, 3.0, (0, 0, 2.0), LOG, r2=0.26, verts=12), cyl(0.24, H - 4.0, (0, 0, 2.0 + (H - 4.0) / 2), LOG, r2=0.05, verts=8)]
    balls = []
    tiers = 13
    vs, fs, vs2, fs2 = [[], []], [[], []], [], []
    for i in range(tiers):
        z = 2.05 + i * (H - 3.3) / tiers
        r = 4.3 * (1 - i / (tiers + 0.5)) ** 0.95
        n = max(8, int(27 - i * 1.5))
        for k in range(n):
            # a branch: a ridge that droops at its end, its two sides hanging down
            am = k * 2 * math.pi / n + i * 0.61
            rr = r * rnd.uniform(0.88, 1.07)
            u, w = Vector((math.cos(am), math.sin(am), 0)), Vector((-math.sin(am), math.cos(am), 0))
            half = math.pi * rr * 0.62 / n * 1.35
            dip = rnd.uniform(-0.05, 0.05)

            def on(t, s, up=0.0):
                h = 0.50 * r * (1 - t) ** 1.25 + 0.10 * r * max(0.0, t - 0.7) * 1.2 - 0.06 * r + dip * t
                return u * (rr * t) + w * (s * half) + Vector((0, 0, z + h - abs(s) * half * 0.55 + up))
            v, f = vs[i % 2], fs[i % 2]
            b = len(v)
            v += [on(0.03, 0), on(0.58, 0), on(1.0, 0), on(0.55, 1), on(0.55, -1)]
            f += [(b, b + 3, b + 1), (b, b + 1, b + 4), (b + 1, b + 3, b + 2), (b + 1, b + 2, b + 4), (b, b + 4, b + 3), (b + 4, b + 2, b + 3)]
            b = len(vs2)
            vs2 += [on(0.46, 0, 0.05), on(0.70, 0, 0.055), on(0.97, 0, 0.045), on(0.64, 0.62, 0.04), on(0.64, -0.62, 0.04)]
            fs2 += [(b, b + 3, b + 1), (b, b + 1, b + 4), (b + 1, b + 3, b + 2), (b + 1, b + 2, b + 4)]
            # what hangs on its tip
            p = on(0.985, 0)
            c = cols[(k * 3 + i) % 4]
            if (k + i) % 3 == 0:
                s = 0.10 + 0.012 * r * 2
                balls += [sphere(s, (p.x, p.y, p.z - s - 0.05), F(c[1], 0.15, 0.4), segs=12, rings=8), cyl(0.03, 0.07, (p.x, p.y, p.z - 0.05), YEL, verts=6)]
            else:
                balls.append(sphere(0.062, (p.x, p.y, p.z - 0.03), L(c[0], 2.6, c[1]), segs=8, rings=5))
    for q in range(2):
        o.append(raw(vs[q], fs[q], (G1, G2)[q], "Tier", smooth=False, out=False))
    o.append(raw(vs2, fs2, SNOW, "Tips", smooth=False, out=False))
    a.part("Tree", o, col=[(0, 0, 4.0, 5.0, 5.0, 4.0), (0, 0, 7.8, 3.6, 3.6, 3.6), (0, 0, 11.4, 1.9, 1.9, 3.6)], made="wood", on=["Tub"], spec=["burst", 6.0, 1900, [2, 2, 4]])
    a.part("Balls", balls, made="glass", on=["Tree"], ghost=True)
    st = [((0.75 if k % 2 == 0 else 0.32) * math.cos(rad(90 + k * 36)), H - 0.05 + (0.75 if k % 2 == 0 else 0.32) * math.sin(rad(90 + k * 36))) for k in range(10)]
    a.part("Star", [prism(st, "y", -0.1, 0.1, L("#FFE27A", 3.0, "#FFD23F"), "Star")], made="glass", on=["Tree"], ghost=True)
    # presents: every one of them says FRAGILE
    o, c = [], []
    for i in range(11):
        am = i * TAU_ / 11 + rnd.uniform(-0.1, 0.1)
        r = rnd.uniform(2.5, 3.6)
        w, d, h = rnd.uniform(0.5, 1.1), rnd.uniform(0.5, 0.9), rnd.uniform(0.4, 1.0)
        x, y = r * math.cos(am), r * math.sin(am)
        q = [box((w, d, h), (0, 0, h / 2), F(("#C8322E", "#2F6FB5", "#3E8E5A", "#E9B83A", "#F4F0E6")[i % 5], 0.5), bevel=0.02, segments=1), box((0.09, d + 0.015, h + 0.015), (0, 0, h / 2), F("#F4F0E6" if i % 5 != 4 else "#C8322E", 0.4), bevel=0.0), box((w + 0.015, 0.09, h + 0.015), (0, 0, h / 2), F("#F4F0E6" if i % 5 != 4 else "#C8322E", 0.4), bevel=0.0),
             sphere(0.09, (-0.07, 0, h + 0.05), F("#F4F0E6" if i % 5 != 4 else "#C8322E", 0.4), scale=(1.2, 0.6, 0.7), segs=8, rings=5), sphere(0.09, (0.07, 0, h + 0.05), F("#F4F0E6" if i % 5 != 4 else "#C8322E", 0.4), scale=(1.2, 0.6, 0.7), segs=8, rings=5)]
        t = rnd.uniform(0, 360)
        turned(q, t, (x, y, 0))
        a.part("Gift%d" % i, q, col=[(x, y, h / 2, w, d, h, (0, 0, rad(t)))], made="wood", spec=["burst", 2.0, 8, [2, 1, 2]])
    a.light(0, -3.5, 4.0, "#FFE2B0", 1.6, 12.0, night=True)
    a.light(0, 3.5, 4.0, "#FFE2B0", 1.6, 12.0, night=True)
    a.spot("tourist", 0.6, 5.0, 0, face=(-0.1, -1))
    a.spot("tourist", -4.4, 2.6, 0, face=(1, -0.4))
    a.save()


TAU_ = 2 * math.pi


def sn_snowman():
    """The biggest snowman on the island. He used to be a mover."""
    a = Arch("sn_snowman")
    o = [sphere(3.0, (0, 0, 2.6), SNOW, scale=(1.05, 1.05, 0.92), segs=36, rings=20)]
    a.part("Foot", o, col=[(0, 0, 2.4, 4.6, 4.6, 4.8)], made="stone", spec=["burst", 6.0, 5200, [3, 3, 3]])
    o = [sphere(2.1, (0, 0, 6.4), SNOW, segs=32, rings=18)] + [sphere(0.2, (0, 2.1 * math.cos(rad(a_)) - 0.02, 6.4 + 2.1 * math.sin(rad(a_))), INK, segs=12, rings=8) for a_ in (-18, 4, 26)]
    for s in (-1, 1):
        o += [tube([(s * 1.8, 0.2, 6.9), (s * 3.0, 0.6, 7.6), (s * 4.0, 0.8, 8.6)], 0.11, OLD, n=7, cap=True), tube([(s * 3.5, 0.7, 8.1), (s * 4.2, 1.2, 8.2)], 0.06, OLD, n=5, cap=True), tube([(s * 3.6, 0.7, 8.2), (s * 3.6, 0.5, 9.0)], 0.06, OLD, n=5, cap=True)]
    a.part("Body", o, col=[(0, 0, 6.4, 3.3, 3.3, 3.3)], made="stone", on=["Foot"], spec=["burst", 5.0, 2600, [3, 3, 2]])
    o = [sphere(1.45, (0, 0, 9.3), SNOW, segs=28, rings=16), cyl(0.2, 1.3, (0, 1.9, 9.25), F("#E9862E", 0.8), rot=(-R90, 0, 0), r2=0.02, verts=12)] + [sphere(0.16, (s * 0.5, 1.3, 9.65), INK, segs=12, rings=8) for s in (-1, 1)]
    o += [sphere(0.09, (-0.6 + i * 0.2, 1.27 + 0.1 * math.cos((i - 3) * 0.5), 8.72 + 0.10 * abs(i - 3) ** 1.4 * 0.5), INK, segs=8, rings=5) for i in range(7)]
    # a mover's cap and a scarf
    o += [sphere(1.42, (0, -0.05, 9.75), RED, scale=(1.05, 1.05, 0.8), segs=24, rings=12), box((1.7, 1.3, 0.12), (0, 1.55, 10.02), RED, bevel=0.05, segments=1, rot=(-0.12, 0, 0)), turned([words("FRAGILE", (0, 0.03, 0), 0.4, WHITE), box((1.7, 0.05, 0.5), (0, 0, 0), BLUE, bevel=0.02, segments=1)], 0, (0, 1.36, 10.42)), torus(1.35, 0.3, (0, 0, 8.15), BLUE), box((0.6, 0.2, 2.2), (0.9, 1.7, 7.1), BLUE, bevel=0.08, segments=1, rot=(0.15, 0.1, 0))]
    a.part("Head", o, col=[(0, 0, 9.5, 2.3, 2.3, 2.7)], made="stone", on=["Body"], spec=["burst", 5.0, 1200, [2, 2, 2]])
    o = [box((3.4, 1.4, 1.5), (3.2, 2.6, 0.75), T("cardboard", 1.5, "#FFFFFF"), bevel=0.02, segments=1), words("SNOW", (3.2, 3.31, 0.95), 0.6, INK), words("this side up", (3.2, 3.31, 0.45), 0.26, INK)]
    a.part("Box", o, col=[(3.2, 2.6, 0.75, 3.4, 1.4, 1.5)], made="wood", spec=["burst", 2.5, 60, [2, 1, 2]])
    a.spot("tourist", 0.5, 6.5, 0, face=(0, -1))
    a.spot("tourist", -1.4, 5.8, 0, face=(0.2, -1))
    a.save()


def stall(name, title, stripe, fill):
    a = Arch(name)
    o = [bx(-1.9, 1.9, -1.3, 1.2, 0, 0.14, BOARDS)]
    a.part("Floor", o, col=[(0, -0.05, 0.05, 3.8, 2.5, 0.2)], fixed=True)
    q, c = wall("x", -1.25, 0.08, -1.9, 1.9, 0.14, 2.3, PLANK)
    for s in (-1, 1):
        q2, c2 = wall("y", s * 1.86, 0.08, -1.25, 0.6, 0.14, 2.3, PLANK)
        q += q2
        c += c2
        q.append(bx(s * 1.86 - 0.06, s * 1.86 + 0.06, 1.1, 1.22, 0.14, 2.3, OLD))
        c.append((s * 1.86, 1.16, 1.2, 0.12, 0.12, 2.2))
    a.part("Walls", q, col=c, made="wood", spec=["burst", 3.5, 220, [3, 2, 2]])
    q = [bx(-1.82, 1.82, 0.55, 1.15, 0.14, 1.0, PLANK), bx(-1.9, 1.9, 0.5, 1.25, 1.0, 1.06, TIMBER)]
    a.part("Counter", q, col=[(0, 0.87, 0.6, 3.7, 0.7, 0.94)], made="wood", spec=["burst", 3.0, 80, [3, 1, 1]])
    prof = [(-2.35, 2.25), (0, 3.35), (2.35, 2.25)]
    q = [roof_y(prof, -1.6, 1.8, PLANK, 0.08), snowcap(prof, -1.6, 1.75, 0.26)] + gable([(-1.86, 2.3), (0, 3.15), (1.86, 2.3)], -1.22, PLANK, 0.08) + gable([(-1.86, 2.3), (0, 3.15), (1.86, 2.3)], 1.2, F(stripe, 0.6), 0.08)
    q.append(words(title, (0, 1.245, 2.58), 0.3 if len(title) < 10 else 0.3 * 9.5 / len(title), WHITE))
    for i in range(14):
        x = -2.2 + i * 0.34
        q.append(sphere(0.05, (x, 1.86, 3.35 - abs(x) * 0.468 - 0.12), L(("#FFE2A8", "#FF6A5A", "#7AD88A", "#7AC8FF")[i % 4], 3.0, "#EADFCB"), segs=7, rings=4))
    a.part("Roof", q, col=[(s * 1.15, 0.1, 2.95, 2.7, 3.4, 0.3, (0, s * 0.438, 0)) for s in (-1, 1)], made="wood", on=["Walls"], spec=["burst", 3.5, 160, [2, 2, 1]])
    fill(a)
    a.light(0, 0.2, 2.1, "#FFD9A0", 1.0, 5.0)
    a.part("Bulb", [sphere(0.08, (0, 0.2, 2.2), WARM, segs=8, rings=5), cyl(0.01, 0.5, (0, 0.2, 2.5), DARK, verts=4)], made="glass", on=["Roof"], ghost=True)
    a.spot("keeper", 0.3, -0.3, 0.14, face=(0, 1))
    a.spot("customer", -0.5, 2.3, 0, face=(0.1, -1))
    a.save()


def sn_stall1():
    def fill(a):
        o = [cyl(0.32, 0.42, (-1.1, 0.8, 1.27), F("#B8602E", 0.3, 0.5), verts=20), cyl(0.3, 0.02, (-1.1, 0.8, 1.49), F("#5A2A1E", 0.3), verts=20)]
        for i in range(8):
            o += [cyl(0.045, 0.1, (-0.4 + (i % 4) * 0.16, 0.7 + (i // 4) * 0.2, 1.11), (RED, WHITE, GREEN, BLUE)[i % 4], verts=10)]
        a.part("Goods", o, made="metal", on=["Counter"], ghost=True)
        a.part("Menu", [bx(1.0, 1.7, -1.2, -1.17, 1.3, 2.1, INK), words("COCOA 3", (1.35, -1.165, 1.92), 0.12, WHITE), words("HOT COCOA 4", (1.35, -1.165, 1.72), 0.09, WHITE), words("COLD COCOA", (1.35, -1.165, 1.54), 0.09, WHITE), words("(WAIT)", (1.35, -1.165, 1.4), 0.09, YEL)], made="wood", on=["Walls"], ghost=True)
    stall("sn_stall1", "HOT COCOA", "#8A3A2E", fill)


def sn_stall2():
    def fill(a):
        o = []
        for i in range(6):
            x = -1.5 + i * 0.6
            c = ("#C8322E", "#2F6FB5", "#E9B83A", "#3E8E5A", "#D9D4C8", "#4C9AA8")[i]
            o += [sphere(0.13, (x, 0.82, 1.17), F(c, 0.95), scale=(1, 1, 0.9), segs=12, rings=8), sphere(0.05, (x, 0.82, 1.31), WHITE, segs=8, rings=5)]
            o += [box((0.18, 0.05, 0.9), (x, -1.15, 1.6), F(c, 0.95), bevel=0.02, segments=1)]
        a.part("Goods", o, made="wood", on=["Counter"], ghost=True)
    stall("sn_stall2", "WOOLLY THINGS", "#2F5E8C", fill)


def sn_stall3():
    def fill(a):
        o = []
        for i in range(10):
            x, y = -1.5 + (i % 5) * 0.7, 0.7 + (i // 5) * 0.28
            o += [sphere(0.1, (x, y, 1.15), F("#F4F8FA", 0.6), segs=10, rings=6), sphere(0.07, (x, y, 1.29), F("#F4F8FA", 0.6), segs=10, rings=6), sphere(0.13, (x, y, 1.18), W(), segs=12, rings=8)] if i % 2 else [box((0.24, 0.16, 0.2), (x, y, 1.16), F(("#C8322E", "#E9B83A", "#3E8E5A")[i % 3], 0.5), bevel=0.01, segments=1)]
        a.part("Goods", o, made="glass", on=["Counter"], ghost=True)
    stall("sn_stall3", "SNOW GLOBES", "#3E6B4E", fill)


def sn_station(name, low):
    """A station of the lift: cabins come in under its roof at the front (+y), go round the wheel and out again.
    The cable's 5.2 m up (the cabins' floors at 0.62), 5 m between the way up and the way down."""
    a = Arch(name)
    W2, D2 = 6.4, 6.6
    a.part("Floor", [bx(-W2, W2, -D2, D2, -1.2, 0.5, CONC), bx(-W2, -3.6, D2, D2 + 0.0, 0.2, 0.5, CONC), bx(-W2 + 0.2, W2 - 0.2, -D2 + 0.2, D2 - 0.1, 0.5, 0.52, BOARDS), bx(-1.3, 1.3, -D2 - 1.8, -D2, -0.4, 0.17, CONC), bx(-1.3, 1.3, -D2 - 0.9, -D2, 0.0, 0.34, CONC)],
           col=[(0, 0, -0.34, 12.8, 13.2, 1.72), (0, -D2 - 1.35, -0.1, 2.6, 0.9, 0.54), (0, -D2 - 0.45, 0.05, 2.6, 0.9, 0.58)], fixed=True)
    a.part("Lines", [bx(s * 1.35 - 0.05, s * 1.35 + 0.05, -3.4, D2 - 0.2, 0.52, 0.524, YEL) for s in (-1, 1)] + [bx(s * 3.65 - 0.05, s * 3.65 + 0.05, -3.4, D2 - 0.2, 0.52, 0.524, YEL) for s in (-1, 1)], fixed=True)
    posts = [(-5.9, -6.0), (5.9, -6.0), (-5.9, 0.4), (5.9, 0.4), (-5.9, 6.0), (5.9, 6.0)]
    o = []
    for x, y in posts:
        o += [bx(x - 0.18, x + 0.18, y - 0.18, y + 0.18, 0.5, 6.4, OLD), beam((x, y, 5.0), (x * 0.72, y, 6.6), 0.18, OLD)]
    for y in (-6.0, 0.4, 6.0):
        o += [bx(-6.1, 6.1, y - 0.16, y + 0.16, 6.3, 6.65, OLD), beam((-6.3, y, 6.5), (0, y, 9.3), 0.24, OLD), beam((6.3, y, 6.5), (0, y, 9.3), 0.24, OLD), beam((0, y, 6.6), (0, y, 9.2), 0.2, OLD)]
    a.part("Frame", o, col=[(x, y, 3.4, 0.36, 0.36, 5.8) for x, y in posts], made="wood", spec=["burst", 7.0, 5200, [3, 3, 3]])
    prof = [(-7.6, 5.85), (0, 9.6), (7.6, 5.85)]
    a.part("Roof", [roof_y(prof, -7.4, 7.6, PLANK, 0.16), snowcap(prof, -7.4, 7.5, 0.42)] + gable([(-6.0, 6.6), (0, 9.4), (6.0, 6.6)], -6.0, PLANK, 0.12) + gable([(-6.0, 6.6), (0, 9.4), (6.0, 6.6)], 6.0, PLANK, 0.12)
           + [letters("GONDOLA" if low else "SUMMIT", (0, 6.09, 7.35), 0.95, YEL), words("you go up. your lunch may differ." if low else "it's all downhill from here", (0, 6.075, 6.85), 0.26, CREAM)],
           col=[(s * 3.8, 0.1, 7.85, 8.5, 15.0, 0.4, (0, s * 0.458, 0)) for s in (-1, 1)], made="wood", on=["Frame"], spec=["burst", 6.0, 6000, [4, 4, 1]])
    # the wheel up there, its motor
    o = [ring(2.36, 2.5, 5.12, 5.28, STEEL, n=40), ring(2.28, 2.36, 5.05, 5.35, RED, n=40), cyl(0.35, 0.5, (0, 0, 5.2), DARK, verts=18)] + [beam((0, 0, 5.2), (2.3 * math.cos(k * math.pi / 4), 2.3 * math.sin(k * math.pi / 4), 5.2), 0.1, RED) for k in range(8)]
    for q in o:
        q.data.transform(Matrix.Translation((0, -2.2, 0)) @ q.matrix_world)
        q.matrix_world = Matrix.Identity(4)
    a.part("Wheel", o, made="metal", at=(0, -2.2, 5.2), on=["Frame"], turns=[0, 0, 1, -0.127], ghost=True)
    o = [box((1.7, 2.2, 0.9), (0, -2.2, 6.0), F("#5F8494", 0.5, 0.2), bevel=0.08, segments=2), cyl(0.2, 1.0, (0, -2.2, 5.6), DARK, verts=12), beam((-6, -2.2, 6.5), (6, -2.2, 6.5), 0.26, STEEL)]
    a.part("Motor", o, made="metal", on=["Frame"], ghost=True)
    # a hut for whoever minds it
    o, c = wall("y", 5.85, 0.1, -5.8, -2.6, 0.52, 3.2, PLANK)
    q, d = wall("x", -2.6, 0.1, 3.9, 5.9, 0.52, 3.2, PLANK, [(4.2, 5.6, 1.5, 2.7)])
    o += q + frame("x", -2.6, 4.2, 5.6, 1.5, 2.7, WHITE, w=0.06)
    c += d
    q, d = wall("y", 3.95, 0.1, -5.8, -2.6, 0.52, 3.2, PLANK, [(-4.3, -3.3, 0.52, 2.6), (-5.5, -4.6, 1.5, 2.7)])
    o += q + frame("y", 3.95, -5.5, -4.6, 1.5, 2.7, WHITE, w=0.06)
    c += d
    o.append(bx(3.9, 5.9, -5.9, -2.55, 3.2, 3.3, PLANK))
    a.part("Hut", o, col=c + [(4.9, -4.2, 3.25, 2.0, 3.3, 0.1)], made="wood", spec=["burst", 4.0, 320, [2, 3, 2]])
    o = [box((0.5, 1.2, 0.9), (5.4, -3.6, 0.97), F("#7E8A92", 0.5, 0.2), bevel=0.03, segments=1), sphere(0.07, (5.35, -3.3, 1.47), RED, segs=10, rings=6), sphere(0.07, (5.35, -3.6, 1.47), F("#3E8E5A", 0.4), segs=10, rings=6), sphere(0.05, (5.35, -3.85, 1.46), G("#FFC24A", 2.0), segs=8, rings=5)]
    a.part("Panel", o, col=[(5.4, -3.6, 0.97, 0.5, 1.2, 0.9)], made="metal", spec=["burst", 4.0, 80, [1, 2, 1]])
    o = [bx(-6.2, -6.1, -4.6, -1.6, 1.3, 2.9, F("#1F3E5A", 0.7)), words("PLEASE KEEP", (-6.05 + 0.0, -3.1, 2.55), 0.3, WHITE, face=(1, 0)), words("COUCHES INSIDE", (-6.05, -3.1, 2.15), 0.26, WHITE, face=(1, 0)), words("THE CABIN", (-6.05, -3.1, 1.75), 0.3, WHITE, face=(1, 0))]
    a.part("Notice", o, made="wood", on=["Frame"], ghost=True)
    for x in (-3.6, 3.6):
        a.part("Lamp%d" % (x > 0), [cyl(0.012, 0.8, (x, 2.0, 6.0), DARK, verts=5), cyl(0.3, 0.16, (x, 2.0, 5.55), RED, r2=0.07, verts=18), sphere(0.1, (x, 2.0, 5.46), WARM, segs=10, rings=6)], made="metal", on=["Frame"], ghost=True)
        a.light(x, 2.0, 5.2, "#FFE2B0", 1.3, 10.0)
    a.spot("minder", 4.7, -3.6, 0.52, face=(1, 0))
    a.spot("skier", -4.7, 1.6, 0.52, face=(1, 0.4))
    a.spot("skier", -4.9, 3.2, 0.52, face=(1, 0.1))
    a.spot("skier", 4.8, 3.6, 0.52, face=(-0.2, 1))
    a.save()


def sn_low():
    sn_station("sn_low", True)


def sn_top():
    sn_station("sn_top", False)


def sn_pylon():
    """One of the lift's towers, as high as the model can be: it's sunk into the hill as far as it needs to be. The
    cables run at z = 0 (5 m apart); the foot's 30 m below."""
    a = Arch("sn_pylon")
    o = []
    for k in range(4):
        z0, z1 = -30 + k * 7.35, -30 + (k + 1) * 7.35
        o.append(cyl(0.55 - 0.06 * k, z1 - z0, (0, 0, (z0 + z1) / 2), F("#5F8494", 0.45, 0.3), verts=18, r2=0.49 - 0.06 * k))
        o.append(ring(0.4, 0.62 - 0.06 * k, z1 - 0.06, z1 + 0.06, STEEL, n=18))
    o += [bx(-3.2, 3.2, -0.22, 0.22, -0.75, -0.35, F("#5F8494", 0.45, 0.3)), bx(-3.0, 3.0, -0.5, -0.42, -0.35, 0.3, STEEL) if False else beam((-3.0, 0, -0.3), (3.0, 0, -0.3), 0.1, STEEL)]
    for s in (-1, 1):
        o += [bx(s * 2.5 - 0.05, s * 2.5 + 0.05, -1.3, 1.3, -0.36, -0.2, RED)] + [cyl(0.17, 0.07, (s * 2.5, y, -0.17), DARK, rot=(0, R90, 0), verts=14) for y in (-1.1, -0.55, 0, 0.55, 1.1)]
    o += [beam((0.62 - 0.0, 0, -29 + i * 0.5), (0.95, 0, -29 + i * 0.5), 0.03, STEEL) for i in range(0, 56)] + [tube([(0.95, 0, -29.5), (0.75, 0, -1.0)], 0.025, STEEL, n=5)]
    a.part("Tower", o, col=[(0, 0, -15.3, 0.9, 0.9, 29.4), (0, 0, -0.55, 6.4, 0.44, 0.4)], made="metal", spec=["burst", 9.0, 7000, [1, 1, 6]])
    a.save()


def sn_house():
    """The restaurant at the top: THE LAST STRAW."""
    a = Arch("sn_house")
    W2, D2, H = 7.5, 5.0, 3.2
    a.part("Floor", [bx(-W2, W2, -D2, D2, -1.5, 0.3, STONE), bx(-W2 + 0.05, W2 - 0.05, -D2 + 0.05, D2 - 0.05, 0.3, 0.32, BOARDS), bx(-W2 - 0.5, W2 + 0.5, D2, D2 + 6.0, -1.5, 0.26, STONE), bx(-W2 - 0.5, W2 + 0.5, D2, D2 + 6.0, 0.26, 0.29, BOARDS)], col=[(0, 0, -0.6, 15, 10, 1.84), (0, D2 + 3.0, -0.6, 16, 6, 1.78)], fixed=True)
    o, c = wall("x", D2, 0.24, -W2, W2, 0.32, H + 0.32, PLANK, [(-0.8, 0.8, 0.32, 2.6)] + [(x, x + 1.8, 1.0, 2.7) for x in (-6.8, -4.4, 2.6, 5.0)], inner=(T("planks", 2.4, "#C9A070"), None))
    for x in (-6.8, -4.4, 2.6, 5.0):
        o += frame("x", D2, x, x + 1.8, 1.0, 2.7, WHITE, w=0.08, deep=0.3, bars_u=1, bars_z=1) + [bx(x - 0.35, x - 0.04, D2 + 0.12, D2 + 0.17, 0.95, 2.75, RED), bx(x + 1.84, x + 2.15, D2 + 0.12, D2 + 0.17, 0.95, 2.75, RED)]
    a.part("Front", o, col=c, made="wood", spec=["burst", 5.0, 1200, [7, 1, 3]])
    o, c = wall("x", -D2, 0.24, -W2, W2, 0.32, H + 0.32, PLANK, [(x, x + 2.2, 1.0, 2.7) for x in (-6.2, -1.1, 4.0)], inner=(None, T("planks", 2.4, "#C9A070")))
    for x in (-6.2, -1.1, 4.0):
        o += frame("x", -D2, x, x + 2.2, 1.0, 2.7, WHITE, w=0.08, deep=0.3, bars_u=2)
    a.part("Back", o, col=c, made="wood", spec=["burst", 5.0, 1200, [7, 1, 3]])
    for s, n in ((-1, "L"), (1, "R")):
        o, c = wall("y", s * W2, 0.24, -D2, D2, 0.32, H + 0.32, PLANK, [(-1.4, 1.4, 1.0, 2.7)], inner=(T("planks", 2.4, "#C9A070"), None) if s > 0 else (None, T("planks", 2.4, "#C9A070")))
        o += frame("y", s * W2, -1.4, 1.4, 1.0, 2.7, WHITE, w=0.08, deep=0.3, bars_u=2)
        a.part("Side" + n, o, col=c, made="wood", spec=["burst", 5.0, 900, [1, 5, 3]])
    top = H + 0.32
    prof = [(-W2 - 1.4, top - 0.45), (0, top + 3.6), (W2 + 1.4, top - 0.45)]
    q = roof_y(prof, -D2 - 1.2, D2 + 1.8, PLANK, 0.2)
    o = [q, snowcap(prof, -D2 - 1.2, D2 + 1.7, 0.5)]
    for y in (-D2 + 0.06, D2 - 0.06):
        o += gable([(-W2, top), (0, top + 3.4), (W2, top)], y, PLANK, 0.16)
        o += frame("x", y + (0.12 if y > 0 else -0.12), -1.0, 1.0, top + 0.6, top + 2.0, WHITE, w=0.08, deep=0.1, glass=W("dark"), bars_u=2, bars_z=1)
    o += [letters("THE LAST STRAW", (0, D2 + 0.12, top + 0.28), 0.55, YEL), bx(-5.4, -4.4, -2.0, -1.0, top + 1.0, top + 4.2, STONE), bx(-5.5, -4.3, -2.1, -0.9, top + 4.2, top + 4.35, SNOW)]
    a.part("Roof", o, col=[(s * 4.45, 0.3, top + 1.7, 10.0, 13.0, 0.3, (0, s * 0.427, 0)) for s in (-1, 1)], made="wood", on=["Front", "Back", "SideL", "SideR"], spec=["burst", 5.0, 5200, [5, 4, 1]])
    # the terrace: benches, tables, a railing with the view
    o = bars([(-W2 - 0.4, D2 + 0.4, 0.29), (-W2 - 0.4, D2 + 5.9, 0.29), (-1.6, D2 + 5.9, 0.29)], 0.05, 1.05, OLD, r=0.045, rails=(1.0, 0.55), step=1.4) + bars([(1.6, D2 + 5.9, 0.29), (W2 + 0.4, D2 + 5.9, 0.29), (W2 + 0.4, D2 + 0.4, 0.29)], 0.05, 1.05, OLD, r=0.045, rails=(1.0, 0.55), step=1.4)
    a.part("Railing", o, col=[(s * (W2 + 0.4), D2 + 3.1, 0.82, 0.1, 5.6, 1.06) for s in (-1, 1)] + [(s * 4.75, D2 + 5.9, 0.82, 6.3, 0.1, 1.06) for s in (-1, 1)], made="wood", spec=["burst", 3.0, 120, [5, 3, 1]])
    for i, x in enumerate((-5.0, -1.9, 1.9, 5.0)):
        y = D2 + 3.4
        o = [bx(x - 0.95, x + 0.95, y - 0.4, y + 0.4, 1.0, 1.07, TIMBER)] + [bx(x - 0.95, x + 0.95, y + s * 0.75 - 0.15, y + s * 0.75 + 0.15, 0.72, 0.78, TIMBER) for s in (-1, 1)]
        for q in (-0.7, 0.7):
            o += [beam((x + q, y - 0.75, 0.3), (x + q, y + 0.3, 1.0), 0.08, OLD), beam((x + q, y + 0.75, 0.3), (x + q, y - 0.3, 1.0), 0.08, OLD), beam((x + q, y - 0.85, 0.7), (x + q, y + 0.85, 0.7), 0.07, OLD)]
        o += [cyl(0.05, 0.12, (x - 0.4, y - 0.1, 1.13), RED, verts=10), cyl(0.05, 0.12, (x + 0.3, y + 0.15, 1.13), WHITE, verts=10), cyl(0.13, 0.02, (x, y + 0.1, 1.08), WHITE, verts=16)]
        a.part("Table%d" % i, o, col=[(x, y, 0.7, 1.9, 1.7, 0.75)], made="wood", spec=["burst", 2.5, 60, [3, 2, 1]])
        a.spot("diner", x - 0.4, y - 0.75, 0.78, face=(0, 1))
        if i % 2 == 0:
            a.spot("diner", x + 0.4, y + 0.75, 0.78, face=(0, -1))
    # inside: a bar, a stove, tables
    o = [bx(-6.6, -2.2, -3.4, -2.8, 0.32, 1.4, PLANK), bx(-6.7, -2.1, -3.5, -2.7, 1.4, 1.46, TIMBER), bx(-6.8, -2.0, -4.85, -4.6, 1.2, 2.9, OLD)] + [cyl(0.06, 0.3, (-6.5 + i * 0.36, -4.55, 1.45 + 0.75 * (i % 2)), F(("#C8322E", "#3E8E5A", "#E9B83A", "#7A4A2E")[i % 4], 0.15, 0.1), verts=8) for i in range(12)] + [cyl(0.05, 0.3, (-4.4, -3.1, 1.6), YEL, verts=10), cyl(0.05, 0.3, (-4.1, -3.1, 1.6), YEL, verts=10)]
    a.part("Bar", o, col=[(-4.4, -3.1, 0.9, 4.6, 0.8, 1.15), (-4.4, -4.72, 2.0, 4.8, 0.28, 1.7)], made="wood", spec=["burst", 3.5, 320, [5, 2, 2]])
    o = [cyl(0.55, 1.5, (4.6, -2.6, 1.07), T("tiles", 1.6, "#5F9A8A", rough=0.6), verts=20), cyl(0.62, 0.12, (4.6, -2.6, 1.86), T("tiles", 1.6, "#4A7A6C", rough=0.6), verts=20), cyl(0.12, 2.6, (4.6, -2.6, 3.2), DARK, verts=12), quad((4.35, -2.08, 0.6), (4.85, -2.08, 0.6), (4.85, -2.08, 1.0), (4.35, -2.08, 1.0), G("#FF8A30", 1.8))]
    a.part("Stove", o, col=[(4.6, -2.6, 1.1, 1.0, 1.0, 1.6)], made="stone", spec=["burst", 4.0, 260, [2, 2, 2]])
    a.light(4.6, -1.7, 1.0, "#FF9A40", 1.2, 5.0)
    for i, (x, y) in enumerate(((-1.0, 1.6), (4.4, 1.8), (-5.0, 1.4))):
        o = [cyl(0.6, 0.05, (x, y, 1.06), TIMBER, verts=20), cyl(0.05, 0.72, (x, y, 0.68), DARK, verts=8), cyl(0.3, 0.04, (x, y, 0.34), DARK, verts=14), cyl(0.05, 0.12, (x + 0.2, y, 1.14), WHITE, verts=10)]
        a.part("Round%d" % i, o, col=[(x, y, 0.7, 0.9, 0.9, 0.75)], made="wood", spec=["burst", 2.5, 25, [2, 2, 1]])
        a.spot("guest", x - 0.95, y, 0.32, face=(1, 0))
        a.spot("guest", x + 0.95, y, 0.32, face=(-1, 0))
    a.part("LampIn", [cyl(0.01, 0.9, (0, 0, 3.6), DARK, verts=5), torus(0.7, 0.05, (0, 0, 3.1), OLD)] + [sphere(0.08, (0.7 * math.cos(k * 1.047), 0.7 * math.sin(k * 1.047), 3.2), WARM, segs=8, rings=5) for k in range(6)], made="wood", on=["Roof"], ghost=True)
    a.light(0, 0, 2.9, "#FFD9A0", 1.5, 10.0)
    a.light(0, D2 + 3.0, 3.0, "#FFD9A0", 1.0, 9.0, night=True)
    a.spot("barkeeper", -4.2, -3.95, 0.32, face=(0, 1))
    a.save()


def sn_igloo():
    a = Arch("sn_igloo")
    r = 2.5
    m = T("ice", 6.0, "#E4F2FA", rough=0.8)
    n = 14
    for lay in range(5):
        e0, e1 = lay * 16.5, (lay + 1) * 16.5
        o, c = [], []
        for i in range(n):
            a0 = 360 / n * (i + 0.5 * (lay % 2)) - 90 - 180 / n
            mid = (a0 + 180 / n + 360) % 360
            if lay < 2 and abs(((mid - 90 + 180) % 360) - 180) < 24:
                continue
            v = []
            for rr in (r, r - 0.32):
                for e, am in ((e0 + 0.6, a0 + 0.7), (e0 + 0.6, a0 + 360 / n - 0.7), (e1 - 0.6, a0 + 360 / n - 0.7), (e1 - 0.6, a0 + 0.7)):
                    v.append((rr * math.cos(rad(e)) * math.cos(rad(am)), rr * math.cos(rad(e)) * math.sin(rad(am)), rr * math.sin(rad(e)) * 0.95))
            o.append(raw(v, [(0, 1, 2, 3), (7, 6, 5, 4), (0, 4, 5, 1), (1, 5, 6, 2), (2, 6, 7, 3), (3, 7, 4, 0)], m, "Block"))
            p = Vector((sum(q[0] for q in v) / 8, sum(q[1] for q in v) / 8, sum(q[2] for q in v) / 8))
            if lay < 4:
                c.append((p.x, p.y, p.z, 0.4, 2 * r * math.cos(rad(e0)) * math.sin(rad(180 / n)) * 1.05, r * 0.3, (0, -rad((e0 + e1) / 2), math.atan2(p.y, p.x)) if False else (0, 0, math.atan2(p.y, p.x))))
        if lay == 4:
            o = [spin([(r * math.cos(rad(e0 + 0.6)), r * math.sin(rad(e0 + 0.6)) * 0.95), (0.35, r * 0.95), (0.0, r * 0.955), (0.0, (r - 0.3) * 0.95), (r * 0.9 * math.cos(rad(e0 + 0.6)), (r - 0.32) * math.sin(rad(e0 + 0.6)) * 0.95)], m, axis="z", steps=n)]
            c = [(0, 0, r * 0.93, 1.3, 1.3, 0.35)]
        a.part("Ring%d" % lay, o, col=c, made="stone", on=["Ring%d" % (lay - 1)] if lay else None, spec=["burst", 4.0, 500, [3, 3, 1]])
    o = []
    for i, y in enumerate((2.55, 3.15)):
        for s in range(7):
            a0, a1 = s * 180 / 7 + 0.8, (s + 1) * 180 / 7 - 0.8
            v = []
            for rr in (1.05, 0.8):
                for yy, am in ((y - 0.28, a0), (y - 0.28, a1), (y + 0.28, a1), (y + 0.28, a0)):
                    v.append((rr * math.cos(rad(am)), yy, rr * math.sin(rad(am)) * 1.35))
            o.append(raw(v, [(0, 1, 2, 3), (7, 6, 5, 4), (0, 4, 5, 1), (1, 5, 6, 2), (2, 6, 7, 3), (3, 7, 4, 0)], m, "Block"))
    a.part("Tunnel", o, col=[(s * 0.95, 2.85, 0.6, 0.25, 1.2, 1.2) for s in (-1, 1)] + [(0, 2.85, 1.35, 1.6, 1.2, 0.2)], made="stone", spec=["burst", 4.0, 260, [2, 1, 2]])
    o = [cyl(1.6, 0.05, (0, -0.4, 0.03), F("#D9C9A8", 1.0), verts=22), box((1.7, 0.8, 0.22), (0, -1.3, 0.15), F("#C8322E", 0.95), bevel=0.07, segments=2), cyl(0.09, 0.2, (1.1, 0.2, 0.12), YEL, verts=10), sphere(0.08, (1.1, 0.2, 0.3), WARM, segs=8, rings=5)]
    a.part("Inside", o, made="wood", ghost=True)
    a.light(0.6, 0, 1.0, "#FFD9A0", 1.2, 4.5)
    a.save()


def sn_fish():
    """An ice fishing hut, its hole in the floor."""
    a = Arch("sn_fish")
    W2 = 1.3
    a.part("Floor", [bx(-W2, W2, -W2, -0.4, 0.05, 0.12, BOARDS), bx(-W2, W2, 0.4, W2, 0.05, 0.12, BOARDS), bx(-W2, -0.4, -0.4, 0.4, 0.05, 0.12, BOARDS), bx(0.4, W2, -0.4, 0.4, 0.05, 0.12, BOARDS), cyl(0.36, 0.02, (0, 0, 0.04), F("#1E4A5E", 0.08, 0.2), verts=20)], col=[(0, -0.85, 0.06, 2.6, 0.9, 0.12), (0, 0.85, 0.06, 2.6, 0.9, 0.12)], fixed=True)
    q, c = wall("x", -W2, 0.08, -W2, W2, 0.12, 2.3, PLANK)
    for s in (-1, 1):
        q2, c2 = wall("y", s * W2, 0.08, -W2, W2, 0.12, 2.3, PLANK, [(-0.4, 0.4, 1.2, 1.8)])
        q += q2 + frame("y", s * W2, -0.4, 0.4, 1.2, 1.8, WHITE, w=0.05)
        c += c2
    q2, c2 = wall("x", W2, 0.08, -W2, W2, 0.12, 2.3, PLANK, [(-0.45, 0.45, 0.12, 2.0)])
    q += q2
    c += c2
    prof = [(-1.6, 2.2), (0, 3.0), (1.6, 2.2)]
    q += gable([(-W2, 2.3), (0, 2.9), (W2, 2.3)], -W2, PLANK, 0.08) + gable([(-W2, 2.3), (0, 2.9), (W2, 2.3)], W2, PLANK, 0.08)
    q.append(words("GONE FISHIN'", (0, W2 + 0.045, 2.42), 0.2, YEL))
    a.part("Walls", q, col=c, made="wood", spec=["burst", 3.0, 120, [2, 2, 2]])
    a.part("Roof", [roof_y(prof, -1.6, 1.7, PLANK, 0.08), snowcap(prof, -1.6, 1.66, 0.2), cyl(0.07, 0.9, (0.8, -0.8, 2.95), DARK, verts=10)], col=[(s * 0.8, 0, 2.62, 1.85, 3.3, 0.2, (0, s * 0.464, 0)) for s in (-1, 1)], made="wood", on=["Walls"], spec=["burst", 3.0, 60, [2, 2, 1]])
    a.part("Bucket", [cyl(0.14, 0.26, (0.8, 0.8, 0.25), BLUE, r2=0.17, verts=14), box((0.05, 0.3, 0.1), (0.8, 0.8, 0.4), F("#9AB0BC", 0.2, 0.5), bevel=0.03, segments=1)], col=[(0.8, 0.8, 0.25, 0.3, 0.3, 0.26)], made="metal", spec=["shove", 1.5, 3])
    a.spot("angler", -0.75, -0.1, 0.12, face=(1, 0.1))
    a.save()


def sn_jump():
    """The ski jump: a ramp you can walk up (or drive a truck off). It drops towards +y."""
    a = Arch("sn_jump")
    pts = [(-34.0, 24.0), (-26.0, 23.6), (-20.0, 19.6), (-12.0, 12.4), (-5.0, 7.4), (2.0, 4.7), (9.0, 3.9), (14.0, 4.3)]
    W2 = 3.0
    dense = []
    for i in range(len(pts) - 1):
        p0, p1, p2, p3 = pts[max(i - 1, 0)], pts[i], pts[i + 1], pts[min(i + 2, len(pts) - 1)]
        for k in range(4):
            t = k / 4
            dense.append(tuple(0.5 * (2 * p1[j] + (p2[j] - p0[j]) * t + (2 * p0[j] - 5 * p1[j] + 4 * p2[j] - p3[j]) * t * t + (3 * p1[j] - p0[j] - 3 * p2[j] + p3[j]) * t ** 3) for j in range(2)))
    dense.append(pts[-1])
    n = 7
    per = len(dense) // n
    for k in range(n):
        seg = dense[k * per:(k + 1) * per + 1] if k < n - 1 else dense[k * per:]
        o = [prism([(y, z) for y, z in seg] + [(y, z - 0.45) for y, z in reversed(seg)], "x", -W2, W2, SNOW, "Run")]
        for s in (-1, 1):
            o.append(prism([(y, z + 0.75) for y, z in seg] + [(y, z - 0.6) for y, z in reversed(seg)], "x", s * W2 - 0.08, s * W2 + 0.08, BLUE if k % 2 else WHITE, "Side"))
        c = []
        for (y0, z0), (y1, z1) in zip(seg, seg[1:]):
            l = math.hypot(y1 - y0, z1 - z0)
            c.append((0, (y0 + y1) / 2, (z0 + z1) / 2 - 0.22, 2 * W2, l + 0.05, 0.45, (math.atan2(z1 - z0, y1 - y0), 0, 0)))
            c += [(s * W2, (y0 + y1) / 2, (z0 + z1) / 2 + 0.2, 0.16, l + 0.05, 1.2, (math.atan2(z1 - z0, y1 - y0), 0, 0)) for s in (-1, 1)]
        yb, zb = seg[0]
        ym, zm = seg[len(seg) // 2]
        for s in (-1, 1):
            o += [beam((s * 2.6, yb, zb - 0.5), (s * 3.4, yb, -2.0), 0.3, STEEL), beam((s * 2.6, yb, zb - 0.6), (s * 3.3, ym, max(zm - 0.6, 0) * 0.35), 0.14, STEEL)]
            c.append((s * 3.0, yb, (zb - 2.5) / 2, 0.5, 0.4, zb + 1.5))
        for q in range(1, int(zb // 5) + 1):
            o.append(beam((-3.4 + 0.8 * q * 5 / zb, yb, q * 5 - 2), (3.4 - 0.8 * q * 5 / zb, yb, q * 5 - 2), 0.14, STEEL))
        a.part("Run%d" % k, o, col=c, made="metal", spec=["burst", 9.0, 4200, [2, 3, 2]])
    # the hut at the top, stairs up the back
    o = [bx(-3.4, 3.4, -38.5, -33.8, 23.4, 23.9, BOARDS)]
    q, c = wall("x", -38.4, 0.14, -3.3, 3.3, 23.9, 26.8, PLANK, [(-0.6, 0.6, 23.9, 26.1)])
    for s in (-1, 1):
        q2, c2 = wall("y", s * 3.3, 0.14, -38.4, -34.6, 23.9, 26.8, PLANK, [(-37.4, -35.6, 25.0, 26.2)])
        q += q2 + frame("y", s * 3.3, -37.4, -35.6, 25.0, 26.2, WHITE, w=0.06, bars_u=1)
        c += c2
    prof = [(-4.0, 26.6), (0, 28.4), (4.0, 26.6)]
    q += [roof_y(prof, -39.0, -34.0, PLANK, 0.12), snowcap(prof, -39.0, -34.1, 0.3), letters("LEAP OF FAITH", (0, -34.4, 26.75), 0.55, YEL), bx(-2.9, 2.9, -34.55, -34.45, 26.4, 27.1, DARKWOOD)] + gable([(-3.3, 26.8), (0, 28.2), (3.3, 26.8)], -38.4, PLANK, 0.1)
    a.part("Hut", o + q, col=c + [(0, -36.15, 23.65, 6.8, 4.7, 0.5)] + [(s * 2.0, -36.5, 27.5, 4.4, 5.0, 0.2, (0, s * 0.42, 0)) for s in (-1, 1)], made="wood", on=["Run0", "Stairs"], spec=["burst", 6.0, 1800, [3, 2, 2]])
    o, c = [], []
    steps = 60
    for i in range(steps):
        z = 0.4 + i * 0.392
        fl = i // 15
        k = i % 15
        d = 1 if fl % 2 == 0 else -1
        y = -41.5 - 2.2 + (d * (k - 7) * 0.3)
        x = -0.9 if fl % 2 == 0 else 0.9
        o.append(bx(x - 0.8, x + 0.8, y - 0.17, y + 0.17, z - 0.05, z, TIMBER))
        if k == 14:
            ye = y + d * 1.1
            o.append(bx(-1.7, 1.7, ye - 0.95, ye + 0.95, z - 0.05, z, TIMBER))
            c.append((0, ye, z - 0.05, 3.4, 1.9, 0.12))
    slopes = []
    for fl in range(4):
        d = 1 if fl % 2 == 0 else -1
        x = -0.9 if fl % 2 == 0 else 0.9
        z0 = 0.4 + fl * 15 * 0.392 - 0.392
        z1 = z0 + 15 * 0.392
        ya, yb = -43.7 - d * 2.25, -43.7 + d * 2.25
        q = raw([(x - 0.8, ya, z0), (x + 0.8, ya, z0), (x + 0.8, yb, z1), (x - 0.8, yb, z1)], [(0, 1, 2, 3)], TIMBER, "Slope", out=False)
        if q.data.polygons[0].normal.z < 0:
            q.data.flip_normals()
        slopes.append(q)
        for s in (-1, 1):
            o.append(tube([(x + s * 0.78, ya, z0 + 1.0), (x + s * 0.78, yb, z1 + 1.0)], 0.03, STEEL, n=5))
    for x in (-1.75, 1.75):
        for y in (-47.2, -40.2):
            o.append(bx(x - 0.12, x + 0.12, y - 0.12, y + 0.12, -2.0, 25.0, STEEL))
            c.append((x, y, 11.5, 0.24, 0.24, 27))
    o.append(bx(-1.7, 1.7, -41.0, -38.4, 23.8, 23.9, TIMBER))
    c.append((0, -39.7, 23.83, 3.4, 2.8, 0.12))
    a.part("Stairs", o, col=c, made="wood", walk=slopes, spec=["burst", 8.0, 3000, [1, 2, 6]])
    a.spot("jumper", 0.8, -35.4, 23.9, face=(0, 1))
    a.spot("jumper", -1.6, -36.8, 23.9, face=(0.2, 1))
    a.save()


def sn_sign():
    a = Arch("sn_sign")
    o = [cyl(0.11, 3.6, (0, 0, 1.7), OLD, verts=10), cyl(0.16, 0.16, (0, 0, 3.52), SNOW, verts=10)]
    for i, (t, col, up, d) in enumerate((("REGRET RUN", "#1B1D22", 3.0, 1), ("GRANNY SLOPE", "#3E8E5A", 2.55, -1), ("GONDOLA", "#C8322E", 2.1, 1), ("HOSPITAL", "#2F6FB5", 1.65, 1))):
        p = [(0.0, up - 0.17), (1.6 * d, up - 0.17), (1.95 * d, up), (1.6 * d, up + 0.17), (0.0, up + 0.17)]
        o += [prism(p if d > 0 else p[::-1], "y", 0.08, 0.13, F(col, 0.6), "Arrow"), words(t, (0.82 * d, 0.135, up), 0.2, WHITE), words(t, (0.82 * d, 0.075, up), 0.2, WHITE, face=(0, -1))]
    a.part("Post", o, col=[(0, 0, 1.7, 0.22, 0.22, 3.6)], made="wood", spec=["burst", 2.5, 40, [1, 1, 3]])
    a.save()


def cabin(name, col, col2):
    """A cabin of the lift. The cable's at z = 0; the floor's 4.58 m below it. It travels towards +y; its door's on the
    left (-x), which is always the outer side of its round (the leaves are models of their own, sn_leaf)."""
    a = Arch(name)
    F0 = -4.58
    X, Y, CH = 1.1, 1.5, 0.34
    PAINT_ = F(col, 0.35)
    BAND = F(col2, 0.4)
    ALU = F("#B9C2C8", 0.35, 0.7)
    IN = F("#D9D3C4", 0.8)
    def ring_(x, y, c):
        return [(-x + c, -y), (x - c, -y), (x, -y + c), (x, y - c), (x - c, y), (-x + c, y), (-x, y - c), (-x, -y + c)]
    out = ring_(X, Y, CH)
    o = [prism(ring_(X, Y, CH), "z", F0 - 0.14, F0 - 0.02, F("#3A4650", 0.6), "Pan"), prism(ring_(X - 0.03, Y - 0.03, CH), "z", F0 - 0.02, F0, F("#59646C", 0.9), "Floor")]
    # the walls: eight sides, painted below, glass above; the door's gap on the left
    lo, mid, hi = F0, F0 + 0.92, F0 + 2.26
    c = [(0, 0, F0 - 0.07, 2 * X, 2 * Y, 0.14)]
    for i in range(8):
        p, q = Vector(out[i] + (0,)), Vector(out[(i + 1) % 8] + (0,))
        d = (q - p).normalized()
        n = Vector((d.y, -d.x, 0))
        runs = [(0.0, (q - p).length)]
        if abs(p.x + X) < 1e-6 and abs(q.x + X) < 1e-6:                 # the door's side
            l = (q - p).length
            runs = [(0.0, l / 2 - 0.76), (l / 2 + 0.76, l)]
        for u0, u1 in runs:
            a0, a1 = p + d * u0, p + d * u1
            def sheet(z0, z1, m, t0, t1):
                v = [a0 - n * t0, a1 - n * t0, a1 - n * t1, a0 - n * t1]
                return prism([(w.x, w.y) for w in v], "z", z0, z1, m, "Sheet")
            o += [sheet(lo - 0.02, mid - 0.16, PAINT_, 0.0, 0.03), sheet(mid - 0.16, mid, BAND, -0.004, 0.034), sheet(lo, mid - 0.03, IN, 0.03, 0.045), sheet(mid, hi, W(), 0.012, 0.022), sheet(hi - 0.02, hi + 0.16, PAINT_, 0.0, 0.04)]
            m_, l_ = (a0 + a1) / 2 - n * 0.02, (a1 - a0).length
            c.append((m_.x, m_.y, (lo + hi) / 2, l_ + 0.02, 0.07, hi - lo + 0.2, (0, 0, math.atan2(d.y, d.x))))
            for w in (a0, a1):
                o.append(box((0.055, 0.055, hi - lo), (w.x - n.x * 0.02, w.y - n.y * 0.02, (lo + hi) / 2), ALU, bevel=0.008, segments=1))
    # rails the leaves run on
    o += [bx(-X - 0.05, -X + 0.0, -1.45, 1.45, hi - 0.02, hi + 0.05, ALU), bx(-X - 0.05, -X + 0.0, -1.45, 1.45, lo - 0.06, lo - 0.01, ALU)]
    # the roof: a shallow dome of three slabs, a skylight, a rack of skis at the back
    for k, (g, z0, z1) in enumerate(((0.03, hi + 0.16, hi + 0.24), (0.16, hi + 0.24, hi + 0.31), (0.36, hi + 0.31, hi + 0.36))):
        o.append(prism(ring_(X - g, Y - g, CH), "z", z0, z1, PAINT_ if k < 2 else BAND, "Dome"))
    o.append(prism(ring_(X - 0.06, Y - 0.06, CH), "z", hi + 0.1, hi + 0.16, IN, "Ceiling"))
    o.append(ring(0.0, 0.16, hi + 0.075, hi + 0.1, L("#FFE2B0", 2.4, "#EFE6D2"), n=20))
    c.append((0, 0, hi + 0.2, 2 * X, 2 * Y, 0.2))
    # benches at both ends, handrails
    for s in (-1, 1):
        o += [bx(-0.86, 0.86, min(s * 1.0, s * 1.43), max(s * 1.0, s * 1.43), lo + 0.38, lo + 0.45, TIMBER), bx(-0.8, 0.8, min(s * 1.36, s * 1.43), max(s * 1.36, s * 1.43), lo + 0.5, lo + 0.86, TIMBER)]
        o += [bx(x - 0.03, x + 0.03, min(s * 1.05, s * 1.42), max(s * 1.05, s * 1.42), lo, lo + 0.38, ALU) for x in (-0.7, 0.7)]
        o.append(cyl(0.018, 2.2, (0.0, s * 0.72, (lo + hi) / 2), ALU, verts=8))
        c.append((0, s * 1.2, lo + 0.225, 1.72, 0.44, 0.45))
    # the hanger, its grip on the cable
    o += [tube([(0, 0, hi + 0.3), (0, 0, -0.95), (0.0, 0.0, -0.5), (0.16, 0, -0.32), (0.16, 0, -0.1)], 0.055, F("#5F8494", 0.45, 0.3), n=10, up=(0, 1, 0)), box((0.5, 0.66, 0.12), (0, 0, hi + 0.4), F("#5F8494", 0.45, 0.3), bevel=0.02, segments=1)]
    o += [box((0.22, 0.5, 0.16), (0.08, 0, 0.0), DARK, bevel=0.02, segments=1), cyl(0.07, 0.06, (0.1, -0.2, 0.12), STEEL, rot=(0, R90, 0), verts=12), cyl(0.07, 0.06, (0.1, 0.2, 0.12), STEEL, rot=(0, R90, 0), verts=12)]
    # what's written on it
    o += [words("8 PEOPLE", (X + 0.006, 0, lo + 0.52), 0.24, WHITE, face=(1, 0)), words("OR 1 PIANO", (X + 0.006, 0, lo + 0.24), 0.24, WHITE, face=(1, 0))]
    o += [words("LIFT & CO.", (0, Y + 0.006, lo + 0.42), 0.26, WHITE, face=(0, 1)), words("LIFT & CO.", (0, -Y - 0.006, lo + 0.42), 0.26, WHITE, face=(0, -1))]
    a.part("Cabin", o, col=c, made="metal", spec=["burst", 6.0, 700, [3, 3, 3]])
    for i, (x, y, fy) in enumerate(((-0.42, 1.2, -1), (0.42, 1.2, -1), (-0.42, -1.2, 1), (0.42, -1.2, 1))):
        a.spot("seat", x, y, lo + 0.45, face=(0, fy))
    a.save()


def sn_cabin1():
    cabin("sn_cabin1", "#C8322E", "#F4EFE2")


def sn_cabin2():
    cabin("sn_cabin2", "#2C6EA8", "#F4EFE2")


def sn_cabin3():
    cabin("sn_cabin3", "#E3AE2C", "#3A4650")


def sn_leaf():
    """One leaf of a cabin's door, 0.76 m wide; its middle's at y = 0, the floor at z = 0; outside is -x."""
    a = Arch("sn_leaf")
    ALU = F("#B9C2C8", 0.35, 0.7)
    o = [bx(-0.02, 0.02, -0.375, 0.375, 0.0, 0.76, F("#F4EFE2", 0.4)), bx(-0.008, 0.008, -0.33, 0.33, 0.82, 2.14, W())]
    o += frame("y", 0.0, -0.375, 0.375, 0.74, 2.22, ALU, w=0.05, deep=0.045)
    o += [bx(-0.028, 0.028, -0.38, 0.38, -0.02, 0.03, F("#22262A", 0.8)), tube([(-0.05, 0.22, 0.95), (-0.05, 0.22, 1.35)], 0.014, STEEL, n=6), tube([(0.05, 0.22, 0.95), (0.05, 0.22, 1.35)], 0.014, STEEL, n=6)]
    a.part("Leaf", o, col=[(0, 0, 1.1, 0.05, 0.75, 2.2)], made="metal")
    a.save()


def sn_lake():
    """The frozen lake: a sheet of ice with a ragged edge, cracks across it, snow blown over it in streaks."""
    a = Arch("sn_lake")
    rnd = random.Random(31)
    n = 72
    def edge(k, f=1.0):
        am = k * 2 * math.pi / n
        w = 1 + 0.05 * math.sin(3 * am + 0.6) + 0.035 * math.sin(7 * am + 2.0) + 0.02 * math.sin(13 * am)
        c_, s_ = math.cos(am), math.sin(am)
        q = 1.0 / (abs(c_) ** 3.2 + abs(s_) ** 3.2) ** (1 / 3.2)            # (a rounded rectangle)
        return (31.0 * c_ * q * w * f, 28.0 * s_ * q * w * f)
    rim = [edge(k) for k in range(n)]
    o = [prism(rim, "z", -0.35, 0.06, ICE, "Ice")]
    # cracks: long thin lines, branching
    CRACK = F("#F4FBFF", 0.5)
    for i in range(16):
        x, y = rnd.uniform(-20, 20), rnd.uniform(-17, 17)
        am = rnd.uniform(0, 2 * math.pi)
        pts = [(x, y)]
        for k in range(rnd.randint(5, 11)):
            am += rnd.uniform(-0.5, 0.5)
            x, y = x + math.cos(am) * rnd.uniform(1.0, 2.4), y + math.sin(am) * rnd.uniform(1.0, 2.4)
            if abs(x) > 26 or abs(y) > 23:
                break
            pts.append((x, y))
        for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
            d = Vector((y1 - y0, x0 - x1, 0)).normalized()
            w0, w1 = rnd.uniform(0.015, 0.05), rnd.uniform(0.015, 0.05)
            o.append(raw([(x0 - d.x * w0, y0 - d.y * w0, 0.064), (x0 + d.x * w0, y0 + d.y * w0, 0.064), (x1 + d.x * w1, y1 + d.y * w1, 0.064), (x1 - d.x * w1, y1 - d.y * w1, 0.064)], [(0, 1, 2, 3)], CRACK, "Crack", out=False))
    # drifts of snow
    for i in range(15):
        x, y, r = rnd.uniform(-24, 24), rnd.uniform(-20, 20), rnd.uniform(0.8, 2.6)
        k = 14
        v = [(0, 0, 0.11)] + [(r * 1.9 * math.cos(q * 2 * math.pi / k) * rnd.uniform(0.75, 1.15), r * 0.62 * math.sin(q * 2 * math.pi / k) * rnd.uniform(0.75, 1.15), 0.058) for q in range(k)]
        d = raw(v, [(0, 1 + q, 1 + (q + 1) % k) for q in range(k)], SNOW, "Drift", smooth=True, out=False)
        turned([d], 24 + rnd.uniform(-10, 10), (x, y, 0))
        o.append(d)
    a.part("Ice", o, col=[(0, 0, -0.145, 50.0, 47.0, 0.41), (0, 0, -0.145, 57.0, 38.0, 0.41)], made="stone", fixed=True)
    a.save()


def sn_view():
    """The very top: a railing round the edge, the summit's sign, a telescope, a flag that says how high you are."""
    a = Arch("sn_view")
    POLE = F("#D9DEE2", 0.4, 0.3)
    a.part("Pole", [cyl(0.07, 9.0, (0, 0, 4.5), POLE, verts=12, r2=0.045), sphere(0.11, (0, 0, 9.05), YEL, segs=12, rings=8), cyl(0.5, 0.5, (0, 0, 0.1), STONE, r2=0.34, verts=14)], col=[(0, 0, 4.5, 0.18, 0.18, 9.0), (0, 0, 0.15, 0.8, 0.8, 0.5)], made="metal", spec=["fall", 5.0, 90, [1, 1, 5]])
    v, f = [], []
    for i in range(13):
        t = i / 12
        w = 0.16 * math.sin(t * 7.5) * t
        v += [(0.08 + 2.3 * t, w, 8.8 - 0.18 * t), (0.08 + 2.3 * t, w * 0.8, 7.45 - 0.05 * t)]
    f = [(2 * i, 2 * i + 1, 2 * i + 3, 2 * i + 2) for i in range(12)]
    a.part("Flag", [raw(v, f, T("fabric", 1.2, "#C8322E", thin=True), "Flag", smooth=True, out=False)] + [turned([words("128 M", (0, 0, 0), 0.62, WHITE, face=(0, s))], 0, (1.25, 0.05 * s, 8.05))[0] for s in (1, -1)] if False else [raw(v, f, T("fabric", 1.2, "#C8322E", thin=True), "Flag", smooth=True, out=False)], made="wood", on=["Pole"], ghost=True)
    o = [bx(-1.7, 1.7, 2.35, 2.47, 0.9, 2.35, TIMBER), bx(-1.62, 1.62, 2.47, 2.49, 0.98, 2.27, F("#2F4A5E", 0.8)), words("MOUNT UPS-A-DAISY", (0, 2.495, 1.92), 0.27, WHITE), words("128 m above the nearest chiropractor", (0, 2.495, 1.52), 0.155, CREAM), words("PLEASE LIFT WITH YOUR KNEES", (0, 2.495, 1.2), 0.17, YEL)]
    o += [bx(s * 1.5 - 0.08, s * 1.5 + 0.08, 2.27, 2.43, -0.6, 2.55, OLD) for s in (-1, 1)] + [bx(-1.8, 1.8, 2.25, 2.55, 2.35, 2.45, SNOW)]
    a.part("Board", o, col=[(0, 2.41, 1.5, 3.4, 0.16, 2.0)], made="wood", spec=["burst", 3.0, 70, [3, 1, 2]])
    # the telescope: a coin a look
    o = [cyl(0.24, 0.06, (3.4, 1.6, 0.03), STEEL, verts=16), cyl(0.055, 1.15, (3.4, 1.6, 0.6), F("#3E6B8E", 0.4, 0.3), verts=12), box((0.36, 0.5, 0.34), (3.4, 1.6, 1.32), F("#3E6B8E", 0.4, 0.3), bevel=0.07, segments=2)]
    o += [cyl(0.075, 0.34, (3.4 + s * 0.095, 1.92, 1.36), DARK, rot=(R90, 0, 0), verts=14, r2=0.09) for s in (-1, 1)] + [cyl(0.045, 0.1, (3.4 + s * 0.095, 1.32, 1.36), DARK, rot=(R90, 0, 0), verts=12) for s in (-1, 1)]
    a.part("Scope", o, col=[(3.4, 1.6, 0.75, 0.4, 0.6, 1.5)], made="metal", spec=["burst", 4.0, 60, [1, 1, 3]])
    a.spot("tourist", 3.4, 0.85, 0, face=(0, 1))
    a.spot("tourist", -1.6, 4.4, 0, face=(0.3, -1))
    a.save()


ALL = {"sn_cabin1": sn_cabin1, "sn_cabin2": sn_cabin2, "sn_cabin3": sn_cabin3, "sn_leaf": sn_leaf, "sn_lake": sn_lake, "sn_view": sn_view, "sn_rink": sn_rink, "sn_tree": sn_tree, "sn_snowman": sn_snowman, "sn_stall1": sn_stall1, "sn_stall2": sn_stall2, "sn_stall3": sn_stall3, "sn_low": sn_low, "sn_top": sn_top, "sn_pylon": sn_pylon, "sn_house": sn_house, "sn_igloo": sn_igloo, "sn_fish": sn_fish,
       "sn_jump": sn_jump, "sn_sign": sn_sign}

if __name__ == "__main__":
    main(ALL)
