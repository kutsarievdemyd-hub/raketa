"""LAVALAND's stalls and halls: six things to eat, three to lose money at, the bumper cars' hall and the haunted
removal house THE DEPOSIT (see arch_kit.py; park_plan.py says where they stand, scripts/park.gd brings them to life)

    cd pivot-game/tools; ONLY=vp_stall1 blender -b --python make_park3.py
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from make_park2 import *  # noqa: E402,F401,F403

COLA = F("#7A1E1A", 0.5)
BONE = F("#F0E8D0", 0.6)
SHEET = F("#EDF1F4", 0.75)
GLOOM = T("wallpaper", 1.6, "#4E6A66", grime=1.0)
GLOOM2 = T("wood", 2.0, "#5A463A", grime=1.0)
OLDW = T("siding", 2.4, "#6E7F86", grime=1.0)
TILEW = T("tiles", 1.4, "#8FA69E", grime=1.0)
SOOTW = T("shingles", 2.0, "#4A4650", grime=0.8)
BUN = F("#D9A05A", 0.6)
WAFER = F("#D8A25E", 0.7)
CREAMY = F("#FFF3DA", 0.45)
MINTY = F("#9ADFC0", 0.45)
CHERRY = F("#C41E2E", 0.2)


# ------------------------------------------------------------------ something to eat

def stall(name, title, m1, m2, topper, goods, note):
    a = Arch(name)
    dark = COLA if m1 is RED else F("#23303E", 0.6)
    o = [bx(-2.5, 2.5, -1.7, 1.7, 0, 0.1, PLANK), bx(-2.5, 2.5, 1.2, 1.68, 0.1, 1.0, m1), bx(-2.62, 2.62, 1.08, 1.82, 1.0, 1.08, PLANK, bevel=0.01), bx(-2.5, 2.5, 1.66, 1.70, 0.1, 0.24, dark)]
    # its front: diamonds
    for i in range(9):
        x = -2.2 + i * 0.55
        o.append(prism([(x - 0.2, 0.62), (x, 0.36), (x + 0.2, 0.62), (x, 0.88)], "y", 1.67, 1.705, m2 if i % 2 else WHITE))
    for s in (-1, 1):
        o += [bx(*sorted((s * 2.5, s * 2.4)), -1.7, 1.2, 0.1, 1.0, m2), bx(*sorted((s * 2.56, s * 2.34)), -1.7, 1.2, 1.0, 1.06, PLANK)]
    o += [bx(-2.5, 2.5, -1.72, -1.6, 0.1, 2.55, m2), bx(-2.3, 2.3, -1.6, -1.25, 1.3, 1.34, PLANK), bx(-2.3, 2.3, -1.6, -1.25, 1.9, 1.94, PLANK), bx(-2.35, 2.35, -1.6, -0.95, 0.1, 0.92, STEEL)]
    rng = rnd_(name)
    for z in (1.34, 1.94):
        x = -2.15
        while x < 2.1:
            h = rng.uniform(0.18, 0.36)
            o.append(cyl(rng.uniform(0.05, 0.09), h, (x, -1.42, z + h / 2), rng.choice((RED, YEL, TEAL, WHITE, LIME, BLUE)), verts=9))
            x += rng.uniform(0.2, 0.42)
    o += [bx(1.1, 2.2, 1.70, 1.73, 0.32, 0.92, BLACK), words(note[0], (1.65, 1.735, 0.76), 0.13, WHITE), words(note[1], (1.65, 1.735, 0.60), 0.13, YEL), words(note[2], (1.65, 1.735, 0.44), 0.10, WHITE)]
    o += goods(1.08)
    a.part("Counter", o, col=[(0, 1.44, 0.54, 5.1, 0.6, 1.08), (-2.45, -0.25, 0.53, 0.12, 2.9, 1.06), (2.45, -0.25, 0.53, 0.12, 2.9, 1.06), (0, -1.66, 1.3, 5.0, 0.14, 2.5), (0, -1.3, 0.5, 4.7, 0.6, 0.9), (0, 0, 0.05, 5.0, 3.4, 0.1)], made="wood")
    posts = []
    for x in (-2.42, 2.42):
        for y in (-1.6, 1.6):
            nm = "P%d%d" % (x > 0, y > 0)
            posts.append(nm)
            z0 = 1.08 if y > 0 else 2.55
            a.part(nm, [bx(x - 0.05, x + 0.05, y - 0.05, y + 0.05, z0, 2.86 if y > 0 else 3.02, WHITE)], col=[(x, y, (z0 + 2.9) / 2, 0.1, 0.1, 2.9 - z0)], made="wood")
    # striped canvas with a scalloped edge
    o = []
    n = 10
    prof = [(-2.0, 3.06), (0.2, 3.02), (2.45, 2.62)]
    for i in range(n):
        x0, x1 = -2.85 + 5.7 * i / n, -2.85 + 5.7 * (i + 1) / n
        m = m1 if i % 2 == 0 else WHITE
        o.append(curved(prof, x0, x1, m, 0.05))
        mid, hw = (x0 + x1) / 2, (x1 - x0) / 2
        o.append(prism([(x0, 2.62), (x1, 2.62)] + [(mid + hw * math.cos(math.radians(f)), 2.56 - 0.26 * math.sin(math.radians(f))) for f in range(0, 181, 36)], "y", 2.43, 2.46, WHITE if i % 2 == 0 else m1))
    o += bulbs([(-2.8 + 5.6 * i / 16, 2.5, 2.62) for i in range(17)], 0.055, 2)
    a.part("Canopy", o, col=[(0, 0.2, 2.95, 5.7, 4.4, 0.16)], made="wood", on=posts)
    sign_box(a, "Sign", title, (0, 1.35, 3.42), 4.9, 0.86, 0.56, m1 if m1 in (RED, BLUE) else RED, on="Canopy", double=False)
    a.part("Topper", topper((0, -0.55, 3.0)), col=[(0, -0.55, 4.1, 2.0, 1.8, 2.2)], made="wood", on="Canopy", spec=["shove", 3.0, 70, [2, 1, 2]])
    a.spot("keeper", 0.4, 0.45, 0.1)
    for i in range(4):
        a.spot("customer", -1.1 + i * 0.12, 2.75 + i * 0.85, 0.0, face=(0.05 * (-1) ** i, -1))
    a.spot("counter", -0.4, 1.45, 1.08)
    a.light(0, 0.4, 2.5, "#FFE2B0", 1.8, 7.0, True)
    a.save()


def vp_stall1():
    corn = [F("#FFF2C2", 0.7), F("#FFE08A", 0.7), F("#FFFAEA", 0.7)]

    def box_(x, y, z, k):
        o = []
        for s in range(4):
            for i in range(6):
                f0, f1 = i / 6 * 2 - 1, (i + 1) / 6 * 2 - 1
                b, t = 0.62 * k, 0.92 * k
                m = Matrix.Translation((x, y, z)) @ Matrix.Rotation(math.pi / 2 * s, 4, "Z")
                q = raw([(f0 * b, b, 0), (f1 * b, b, 0), (f1 * t, t, 1.5 * k), (f0 * t, t, 1.5 * k)], [(3, 2, 1, 0)], RED if i % 2 else WHITE, "Stripe", out=False)
                o.append(place(q, m))
        rng = rnd_(4)
        for i in range(30 if k > 0.5 else 7):
            r = rng.uniform(0.17, 0.27) * k * (1 if k > 0.5 else 1.7)
            f, d = rng.uniform(0, TAU_), rng.uniform(0, 0.86) * k
            o.append(sphere(r, (x + math.cos(f) * d, y + math.sin(f) * d, z + 1.5 * k + (0.5 * k - d * 0.45) * rng.uniform(0.2, 1.0)), corn[i % 3], scale=(1.1, 0.9, 0.9), segs=8 if k > 0.5 else 6, rings=6 if k > 0.5 else 4))
        return o
    stall("vp_stall1", "POPCORN", RED, YEL, lambda p: box_(p[0], p[1], p[2], 1.15) + [words("POP!", (p[0], p[1] + 1.02, p[2] + 0.95), 0.62, RED, extrude=0.02)], lambda z: [q for i in range(5) for q in box_(-2.0 + i * 0.3, 1.45, z, 0.13)], ("SMALL  9", "LARGE  9", "LAVA SALT: FREE"))


def vp_stall2():
    def dog(p, k, turn=0.0):
        o = [tube([(-1.15, 0.26, 0), (1.15, 0.26, 0)], 0.36, BUN, n=16), tube([(-1.15, -0.26, 0), (1.15, -0.26, 0)], 0.36, BUN, n=16), sphere(0.36, (-1.15, 0.26, 0), BUN, segs=14, rings=8), sphere(0.36, (1.15, 0.26, 0), BUN, segs=14, rings=8), sphere(0.36, (-1.15, -0.26, 0), BUN, segs=14, rings=8), sphere(0.36, (1.15, -0.26, 0), BUN, segs=14, rings=8),
             tube([(-1.6, 0, 0.36), (-0.8, 0, 0.30), (0.8, 0, 0.30), (1.6, 0, 0.36)], 0.29, F("#B4472E", 0.35), n=16), sphere(0.29, (-1.6, 0, 0.36), F("#B4472E", 0.35), segs=14, rings=8), sphere(0.29, (1.6, 0, 0.36), F("#B4472E", 0.35), segs=14, rings=8)]
        o.append(tube([(-1.4 + 2.8 * i / 28, 0.15 * math.sin(i * 1.12), 0.58 + 0.02 * math.cos(i * 1.12)) for i in range(29)], 0.075, LAVA2, n=7))
        return place(o, Matrix.Translation(p) @ Matrix.Rotation(turn, 4, "Z") @ Matrix.Scale(k, 4))
    stall("vp_stall2", "HOT LAVA DOGS", RED, CREAM, lambda p: dog((p[0], p[1], p[2] + 0.62), 1.25, 0.18) + [bx(-0.9, -0.7, p[1] - 0.2, p[1] + 0.2, p[2], p[2] + 0.4, STEEL), bx(0.7, 0.9, p[1] - 0.2, p[1] + 0.2, p[2], p[2] + 0.4, STEEL)],
          lambda z: [q for i in range(4) for q in dog((-2.0 + i * 0.38, 1.45, z + 0.06), 0.095, 1.2)] + [cyl(0.05, 0.2, (-0.5, 1.5, z + 0.1), RED, verts=10), cyl(0.05, 0.2, (-0.36, 1.5, z + 0.1), YEL, verts=10)], ("DOG  12", "HOT DOG  14", "MOLTEN DOG  2nd DEGREE"))


def vp_stall3():
    def floss(p, k, m, seed):
        rng = rnd_(seed)
        o = [cyl(0.13 * k, 1.1 * k, (p[0], p[1], p[2] + 0.55 * k), WHITE, verts=10, r2=0.05 * k) if False else lathe([(0.0, 0.0), (0.05 * k, 0.0), (0.14 * k, 1.1 * k), (0.0, 1.1 * k)], WHITE, "Stick", tuple(p), 10)]
        for i in range(16 if k > 0.5 else 5):
            f, u = rng.uniform(0, TAU_), rng.uniform(-1, 1)
            r = (1 - u * u) ** 0.5
            o.append(sphere(rng.uniform(0.34, 0.5) * k, (p[0] + math.cos(f) * r * 0.5 * k, p[1] + math.sin(f) * r * 0.5 * k, p[2] + 1.45 * k + u * 0.62 * k), m, segs=9 if k > 0.5 else 6, rings=6 if k > 0.5 else 4))
        return o
    pink, blue = F("#FF9CC8", 0.9), F("#9CD8FF", 0.9)
    stall("vp_stall3", "FLOOR FLUFF", BLUE, SKY, lambda p: floss((p[0] - 0.55, p[1], p[2]), 1.0, pink, 1) + floss((p[0] + 0.75, p[1] - 0.1, p[2]), 0.8, blue, 2), lambda z: [q for i in range(5) for q in floss((-2.1 + i * 0.32, 1.45, z), 0.2, pink if i % 2 else blue, 5 + i)], ("PINK  8", "BLUE  8", "GREY: SWEPT TODAY"))


def vp_stall4():
    def cone(p, k):
        o = [lathe([(0.0, 0.0), (0.05 * k, 0.0), (0.56 * k, 1.35 * k), (0.60 * k, 1.42 * k), (0.0, 1.42 * k)], WAFER, "Cone", tuple(p), 18 if k > 0.5 else 8)]
        for x, y, z, r, m in ((-0.3, 0.05, 1.66, 0.46, CREAMY), (0.32, 0.0, 1.70, 0.46, F("#E8788E", 0.45)), (0.02, -0.02, 2.22, 0.46, MINTY)):
            o.append(sphere(r * k, (p[0] + x * k, p[1] + y * k, p[2] + z * k), m, segs=16 if k > 0.5 else 7, rings=10 if k > 0.5 else 5))
        if k > 0.5:
            o += [sphere(0.15 * k, (p[0], p[1], p[2] + 2.72 * k), CHERRY, segs=10, rings=7), tube([(p[0], p[1], p[2] + 2.8 * k), (p[0] + 0.1 * k, p[1], p[2] + 3.02 * k)], 0.018 * k, GREEN, n=5)]
            for i in range(5):
                f = i * TAU_ / 5
                o.append(tube([tuple(Vector(p) + Vector((math.cos(f + j * 0.35) * (0.05 + 0.105 * j) * k, math.sin(f + j * 0.35) * (0.05 + 0.105 * j) * k, (0.06 + 0.27 * j) * k))) for j in range(6)], 0.02 * k, F("#B87F3E", 0.7), n=4))
        return o
    stall("vp_stall4", "BRAIN FREEZE", BLUE, MINTY, lambda p: cone(p, 1.05), lambda z: [q for i in range(4) for q in cone((-2.0 + i * 0.32, 1.45, z), 0.17)], ("1 SCOOP  6", "2 SCOOPS  6", "3 SCOOPS  REGRET"))


def vp_stall5():
    def cup(p, k):
        lemon, rind = F("#FFF0A0", 0.5), F("#FFD21E", 0.5)
        o = [lathe([(0.0, 0.0), (0.5 * k, 0.0), (0.72 * k, 1.75 * k), (0.0, 1.75 * k)], WHITE, "Cup", tuple(p), 20 if k > 0.5 else 9), lathe([(0.522 * k, 0.35 * k), (0.535 * k, 0.35 * k), (0.68 * k, 1.35 * k), (0.655 * k, 1.35 * k)], YEL, "Band", tuple(p), 20 if k > 0.5 else 9),
             lathe([(0.0, 1.75 * k), (0.77 * k, 1.75 * k), (0.74 * k, 1.9 * k), (0.0, 1.95 * k)], RED, "Lid", tuple(p), 20 if k > 0.5 else 9), tube([(p[0] + 0.12 * k, p[1], p[2] + 1.8 * k), (p[0] + 0.3 * k, p[1], p[2] + 2.75 * k), (p[0] + 0.72 * k, p[1], p[2] + 2.95 * k)], 0.07 * k, RED, n=7)]
        if k > 0.5:
            c = (p[0] - 0.62 * k, p[1] + 0.3 * k, p[2] + 1.95 * k)
            o += [cyl(0.52 * k, 0.12 * k, c, rind, rot=(R90, 0, 0.3), verts=22), cyl(0.45 * k, 0.14 * k, c, lemon, rot=(R90, 0, 0.3), verts=22)]
        return o
    stall("vp_stall5", "ACID RAIN LEMONADE", RED, LIME, lambda p: cup((p[0] + 0.1, p[1], p[2]), 1.05), lambda z: [q for i in range(5) for q in cup((-2.05 + i * 0.27, 1.45, z), 0.12)], ("CUP  5", "BUCKET  7", "TEETH NOT INCLUDED"))


def vp_stall6():
    pinki, dough, choc = F("#F47FB0", 0.3), F("#D99A54", 0.6), F("#5B3420", 0.35)

    def donut(p, k, up=False, m=pinki):
        o = [torus(0.72, 0.36, (0, 0, 0), dough, steps=26 if k > 0.5 else 12) if False else torus(0.72, 0.36, (0, 0, 0), dough)]
        ice = [(0.72 + 0.385 * math.cos(math.radians(f)), 0.385 * math.sin(math.radians(f))) for f in range(-12, 193, 24)]
        o.append(spin([(r, h) for r, h in ice], m, axis="z", steps=30 if k > 0.5 else 12, smooth=60.0))
        if k > 0.5:
            rng = rnd_(9)
            for i in range(46):
                f, g = rng.uniform(0, TAU_), rng.uniform(25, 155)
                r, h = 0.72 + 0.39 * math.cos(math.radians(g)), 0.39 * math.sin(math.radians(g))
                q = box((0.13, 0.035, 0.035), (0, 0, 0), (WHITE, YEL, SKY, LIME, RED)[i % 5])
                o.append(place(q, Matrix.Translation((math.cos(f) * r, math.sin(f) * r, h)) @ Matrix.Rotation(rng.uniform(0, 3), 4, "Z") @ Matrix.Rotation((g - 90) * 0.012, 4, "Y")))
        m4 = Matrix.Translation(p) @ (Matrix.Rotation(-R90 if up else 0.0, 4, "X")) @ Matrix.Scale(k, 4)
        return place(o, m4)
    stall("vp_stall6", "HOLES (WITH DONUT)", BLUE, PINK, lambda p: donut((p[0], p[1], p[2] + 1.18), 1.1, True), lambda z: [q for i in range(4) for q in donut((-2.0 + i * 0.36, 1.45, z + 0.05), 0.13, False, (pinki, choc)[i % 2])], ("DONUT  7", "JUST THE HOLE  9", "ASK ABOUT THE BAGEL"))


# ------------------------------------------------------------------ something to lose at

def vp_smash():
    """Vases on shelves. One's supposed to throw balls."""
    a = Arch("vp_smash")
    o = [bx(-3, 3, -2, 2, 0, 0.08, PLANK), bx(-3, 3, 1.5, 1.9, 0.08, 0.92, RED), bx(-3.1, 3.1, 1.4, 2.0, 0.92, 1.0, PLANK), bx(-3, 3, -2.0, -1.9, 0.08, 3.0, BLUE)]
    for i in range(11):
        o.append(bx(-3 + i * 0.6 - 0.0 + 0.3 - 0.14, -3 + i * 0.6 + 0.3 + 0.14 if i < 10 else -3 + i * 0.6 + 0.0, 1.9, 1.92, 0.1, 0.92, WHITE))
    for s in (-1, 1):
        o.append(bx(*sorted((s * 3.0, s * 2.92)), -2.0, 1.9, 0.08, 3.0, BLUE))
    a.part("Booth", o, col=[(0, 1.7, 0.5, 6.0, 0.5, 1.0), (0, -1.95, 1.5, 6, 0.12, 3.0), (-2.96, 0, 1.5, 0.1, 4, 3.0), (2.96, 0, 1.5, 0.1, 4, 3.0), (0, 0, 0.04, 6, 4, 0.08)], made="wood")
    for k, (y, z) in enumerate(((-0.75, 0.75), (-1.15, 1.3), (-1.55, 1.85))):
        a.part("Shelf%d" % k, [bx(-2.7, 2.7, y - 0.17, y + 0.17, z - 0.05, z, PLANK)] + [bx(x - 0.03, x + 0.03, y - 0.12, y + 0.12, 0.08, z - 0.05, WHITE) for x in (-2.6, 0, 2.6)], col=[(0, y, z / 2, 5.4, 0.34, z)], made="wood")
        for i in range(7 - k):
            a.spot("vase", (i - (6 - k) / 2) * 0.78, y, z)
    o = []
    for i in range(12):
        x0, x1 = -3.3 + 6.6 * i / 12, -3.3 + 6.6 * (i + 1) / 12
        o.append(curved([(-2.2, 3.5), (0.2, 3.45), (2.5, 3.0)], x0, x1, RED if i % 2 else WHITE, 0.05))
    o += bulbs([(-3.2 + 6.4 * i / 18, 2.52, 3.0) for i in range(19)], 0.055, 2)
    a.part("Canopy", o, col=[(0, 0.1, 3.3, 6.6, 4.7, 0.2)], made="wood", on="Booth")
    sign_box(a, "Sign", "YOU BREAK IT, YOU WIN IT", (0, 1.6, 3.85), 6.2, 0.86, 0.42, RED, on="Canopy", double=False)
    # baskets of balls
    for i in range(3):
        x = -2.2 + i * 1.1
        a.part("Balls%d" % i, [cyl(0.2, 0.12, (x, 1.7, 1.06), WAFER, verts=14)] + [sphere(0.07, (x + 0.1 * math.cos(j * 2.1), 1.7 + 0.1 * math.sin(j * 2.1), 1.14), (RED, YEL, WHITE)[j % 3], segs=8, rings=6) for j in range(4)], ghost=True, on="Booth", made="wood")
    a.spot("keeper", 2.3, 0.7, 0.08, face=(-0.4, 1))
    a.spot("thrower", -0.8, 3.0, 0.0, face=(0, -1))
    a.spot("thrower", 0.9, 3.3, 0.0, face=(-0.1, -1))
    a.light(0, 0.6, 3.0, "#FFE2B0", 1.8, 7.0, True)
    a.save()


def tiny_couch(m):
    return [bx(-0.20, 0.20, -0.09, 0.09, 0.04, 0.13, m, bevel=0.02), bx(-0.20, 0.20, -0.12, -0.06, 0.04, 0.26, m, bevel=0.02), bx(-0.24, -0.18, -0.12, 0.09, 0.03, 0.19, m, bevel=0.02), bx(0.18, 0.24, -0.12, 0.09, 0.03, 0.19, m, bevel=0.02), torus(0.045, 0.009, (0, -0.09, 0.30), GOLD, rot=(R90, 0, 0))]


def vp_hook():
    """HOOK-A-COUCH: like ducks, but they're all heavier than they look."""
    a = Arch("vp_hook")
    o = [ring(1.45, 1.75, 0.0, 0.72, RED, n=26), ring(1.4, 1.82, 0.72, 0.78, WHITE, n=26), cyl(1.47, 0.04, (0, 0, 0.60), F("#3FA8D8", 0.08), verts=26), ring(1.752, 1.77, 0.2, 0.5, YEL, n=26), cyl(0.3, 0.86, (0, 0, 0.43), WHITE, verts=12)]
    a.part("Pool", o, col=tier(1.42, 1.8, 0, 0.78, 10) + [(0, 0, 0.3, 2.0, 2.0, 0.6)], made="stone")
    o = []
    cols = (RED, TEAL, YEL, PINK, BLUE, LIME, CREAM, F("#7A5A3E", 0.6), SKY)
    for i in range(9):
        f = TAU_ * i / 9
        r = 1.08 if i % 2 else 0.78
        o += place(tiny_couch(cols[i]), Matrix.Translation((math.cos(f) * r, math.sin(f) * r, 0.58)) @ Matrix.Rotation(f + 1.2, 4, "Z"))
    a.part("Couches", o, ghost=True, on="Pool", made="wood", turns=[0, 0, 1, 0.045])
    o = [tube([(0, 0, 0.8), (0, 0, 3.0)], 0.06, WHITE, n=8)]
    n = 12
    for i in range(n):
        f0, f1 = TAU_ * i / n, TAU_ * (i + 1) / n
        o.append(raw([(0, 0, 3.55), (math.cos(f0) * 2.5, math.sin(f0) * 2.5, 2.72), (math.cos(f1) * 2.5, math.sin(f1) * 2.5, 2.72), (0, 0, 3.49), (math.cos(f0) * 2.5, math.sin(f0) * 2.5, 2.66), (math.cos(f1) * 2.5, math.sin(f1) * 2.5, 2.66)], [(0, 1, 2), (5, 4, 3), (1, 4, 5, 2)], TEAL if i % 2 else WHITE, "Canvas"))
    o += bulbs([(math.cos(TAU_ * i / 24) * 2.52, math.sin(TAU_ * i / 24) * 2.52, 2.7) for i in range(24)], 0.055, 2) + [sphere(0.1, (0, 0, 3.6), GOLD, segs=8, rings=6)]
    a.part("Parasol", o, col=[(0, 0, 1.9, 0.14, 0.14, 2.2), (0, 0, 3.0, 4.2, 4.2, 0.5)], made="metal", on="Pool")
    sign_box(a, "Sign", "HOOK-A-COUCH", (0, 2.2, 2.52), 2.9, 0.5, 0.36, BLUE, on="Parasol", double=False)
    # rods, and what one wins: another couch
    for i in range(4):
        f = math.radians(200 + i * 40)
        p = Vector((math.cos(f) * 1.95, math.sin(f) * 1.95, 0.0))
        a.part("Rod%d" % i, [tube([p, p * 0.93 + Vector((0, 0, 1.55))], 0.018, GOLD, n=5)], ghost=True, on="Pool", made="wood")
    a.spot("keeper", -2.6, -0.9, 0.0, face=(0.8, 0.5))
    for f in (55, 95, 130):
        p = arcp(2.35, f)
        a.spot("fisher", p.x, p.y, 0.0, face=(-p.x, -p.y))
    a.light(0, 0, 2.5, "#FFE2B0", 1.6, 6.0, True)
    a.save()


def vp_striker():
    """LIFT WITH YOUR KNEES: how high does it go?"""
    a = Arch("vp_striker")
    o = [bx(-0.9, 0.9, -0.7, 0.7, 0, 0.16, PLANK, bevel=0.02), bx(-0.42, 0.42, -0.52, -0.34, 0.16, 6.9, RED), bx(-0.5, 0.5, -0.54, -0.32, 0.16, 0.5, YEL), bx(-0.5, 0.5, -0.54, -0.32, 6.75, 7.0, YEL), bx(-0.07, 0.07, -0.34, -0.31, 0.5, 6.7, BLACK)]
    for s in (-1, 1):
        o.append(bx(*sorted((s * 0.42, s * 0.47)), -0.54, -0.32, 0.5, 6.75, GOLD))
        o.append(beam((s * 0.42, -0.5, 2.4), (s * 0.85, -0.66, 0.1), 0.06, PLANK))
    marks = ["PILLOW", "LAMP", "CHAIR", "WASHER", "SOFA", "FRIDGE", "PIANO", "HERNIA"]
    cols = (WHITE, YEL)
    for i, t in enumerate(marks):
        z = 1.0 + i * 0.74
        o += [words(t, (0.255, -0.335, z), 0.115, cols[i % 2]), bx(-0.36, -0.10, -0.338, -0.33, z - 0.02, z + 0.02, cols[i % 2]), bx(0.10, 0.4, -0.338, -0.33, z - 0.1, z - 0.085, cols[i % 2])]
    o += bulbs([(s * 0.445, -0.31, 0.7 + i * 0.4) for s in (-1, 1) for i in range(15)], 0.045, 4)
    a.part("Tower", o, col=[(0, -0.43, 3.5, 0.95, 0.24, 6.9), (0, 0, 0.08, 1.8, 1.4, 0.16)], made="wood", spec=["topple", 3.0, 260, [2, 1, 6]])
    a.part("Bell", [lathe([(0.0, 7.62), (0.09, 7.6), (0.17, 7.42), (0.22, 7.16), (0.32, 7.06), (0.0, 7.1)], GOLD, "Bell", (0, -0.42, 0), 18), sphere(0.07, (0, -0.42, 7.04), BLACK, segs=8, rings=6)], col=[(0, -0.42, 7.3, 0.6, 0.6, 0.6)], made="metal", on="Tower")
    a.part("Pad", [cyl(0.24, 0.12, (0, 0.34, 0.24), BLACK, verts=18, bevel=0.02), cyl(0.18, 0.02, (0, 0.34, 0.305), YEL, verts=18), bx(-0.05, 0.05, -0.32, 0.12, 0.18, 0.24, STEEL)], ghost=True, on="Tower", made="metal")
    # the hammer's a rolled-up carpet
    a.part("Mallet", [tube([(0.75, 0.2, 0.16), (1.0, -0.42, 1.06)], 0.025, PLANK, n=6), place(cyl(0.13, 0.5, (0, 0, 0), T("carpet", 0.8, "#C2473B"), verts=14), Matrix.Translation((0.74, 0.22, 0.28)) @ Matrix.Rotation(R90, 4, "Y"))], ghost=True, on="Tower", made="wood")
    a.part("Name", [box((2.0, 0.08, 0.44), (0, -0.62, 2.95), BLUE, bevel=0.02), words("LIFT WITH YOUR KNEES", (0, -0.665, 2.95), 0.17, WHITE, face=(0, -1))], ghost=True, on="Tower", made="wood")
    a.spot("puck", 0, -0.30, 0.62)
    a.spot("bell", 0, -0.42, 7.2)
    a.spot("pad", 0, 0.34, 0.3)
    a.spot("keeper", -1.5, 0.3, 0.0, face=(0.6, 0.6))
    a.spot("striker", 1.45, 0.55, 0.0, face=(-1, -0.25))
    for x, y in ((-1.7, 2.4), (1.5, 2.2), (0.3, 3.1)):
        a.spot("watcher", x, y, 0.0, face=(-x, -y))
    a.save()


def vp_mallet():
    """The same rolled-up carpet, in somebody's hands: the handle goes up from 0, the head's on top."""
    a = Arch("vp_mallet")
    a.part("Mallet", [cyl(0.021, 0.98, (0, 0, 0.45), PLANK, verts=8), cyl(0.028, 0.10, (0, 0, 0.0), BLACK, verts=8),
                      place(cyl(0.125, 0.46, (0, 0, 0), T("carpet", 0.8, "#C2473B"), verts=16), Matrix.Translation((0, 0, 1.0)) @ Matrix.Rotation(R90, 4, "X")),
                      place(cyl(0.129, 0.035, (0, 0, 0), YEL, verts=16), Matrix.Translation((0, 0.15, 1.0)) @ Matrix.Rotation(R90, 4, "X")),
                      place(cyl(0.129, 0.035, (0, 0, 0), YEL, verts=16), Matrix.Translation((0, -0.15, 1.0)) @ Matrix.Rotation(R90, 4, "X"))], ghost=True, made="wood")
    a.save()


def vp_puck():
    a = Arch("vp_puck")
    a.part("Puck", [box((0.24, 0.05, 0.14), (0, 0, 0), WHITE, bevel=0.02), box((0.16, 0.06, 0.08), (0, 0, 0), RED, bevel=0.01)], ghost=True, made="metal")
    a.save()


# ------------------------------------------------------------------ DODGY PARKING

def vp_dodgem():
    a = Arch("vp_dodgem")
    X, Y, H = 12.0, 8.0, 0.14
    G0, G1 = -2.3, 2.3                                   # the way in and out, at the front
    plate = T("metal", 3.0, "#8E969E", grime=0.6)
    o = [bx(-X, X, -Y, Y, 0.0, H, plate)]
    # worn lines of a car park: nobody's ever kept to them
    for i in range(9):
        x = -9.6 + i * 2.4
        o += [bx(x - 0.05, x + 0.05, -Y + 0.7, -Y + 4.4, H, H + 0.006, YEL), bx(x - 0.05, x + 0.05, 3.2 if abs(x) > 2.6 else 3.6, Y - 0.7, H, H + 0.006, YEL)]
    for x, t in ((-6, "NO"), (0, "EXIT"), (6, "MERCY")):
        q = text(t, 1.5, (0, 0, 0), LINE) if False else words(t, (0, 0, 0), 1.7, LINE)
        place([q], Matrix.Translation((x, 0, H + 0.008)) @ Matrix.Rotation(-R90, 4, "X"))
        o.append(q)
    a.part("Floor", o, col=[(0, 0, H / 2, 2 * X, 2 * Y, H)], made="metal", fixed=True, walk=[slope(G0, G1, Y, H, 1, 1.3, PLANK)])
    o = [raw([(G0, Y, H), (G1, Y, H), (G1, Y + 1.3, 0.01), (G0, Y + 1.3, 0.01)], [(3, 2, 1, 0)], plate, "Ramp", out=False)]
    if o[0].data.polygons[0].normal.z < 0:
        o[0].data.flip_normals()
    a.part("Ramp", o, ghost=True, fixed=True)
    # tyres and rubber all round
    n = 0
    for (x0, y0), (x1, y1) in (((-X, -Y), (X, -Y)), ((X, -Y), (X, Y)), ((X, Y), (G1, Y)), ((G0, Y), (-X, Y)), ((-X, Y), (-X, -Y))):
        L_ = math.hypot(x1 - x0, y1 - y0)
        k = int(round(L_ / 2.0))
        for i in range(k):
            p, q = Vector((x0 + (x1 - x0) * i / k, y0 + (y1 - y0) * i / k, 0)), Vector((x0 + (x1 - x0) * (i + 1) / k, y0 + (y1 - y0) * (i + 1) / k, 0))
            c = (p + q) / 2
            alongx = abs(x1 - x0) > abs(y1 - y0)
            sx, sy = (abs(q.x - p.x) + 0.02, 0.32) if alongx else (0.32, abs(q.y - p.y) + 0.02)
            a.part("Rim%d" % n, [box((sx, sy, 0.34), (c.x, c.y, H + 0.17), RED if n % 2 else WHITE, bevel=0.03), box((sx, sy + 0.05, 0.1), (c.x, c.y, H + 0.22), BLACK) if alongx else box((sx + 0.05, sy, 0.1), (c.x, c.y, H + 0.22), BLACK)], col=[(c.x, c.y, H + 0.17, sx, sy, 0.34)], made="metal")
            n += 1
    posts = []
    for x in (-X + 0.1, -4.2, 4.2, X - 0.1):
        for y in (-Y + 0.1, Y - 0.1):
            nm = "Post%d" % len(posts)
            posts.append(nm)
            a.part(nm, [bx(x - 0.16, x + 0.16, y - 0.16, y + 0.16, 0, 3.7, YEL), bx(x - 0.2, x + 0.2, y - 0.2, y + 0.2, H, H + 0.9, BLACK, bevel=0.03)] + bulbs([(x + sx * 0.17, y + sy * 0.17, 1.4 + i * 0.36) for i in range(7) for sx in (-1, 1) for sy in (-1, 1)], 0.045, 4), col=[(x, y, 1.85, 0.32, 0.32, 3.7)], made="metal")
    # the roof, with the grid that feeds the poles under it
    o = [bx(-X - 0.6, X + 0.6, -Y - 0.6, Y + 0.6, 3.86, 4.04, F("#3A4048", 0.7)), bx(-X, X, -Y, Y, 3.72, 3.74, F("#20242A", 0.6, 0.4, True))]
    for i in range(25):
        x = -X + i * 1.0
        o.append(bx(x - 0.015, x + 0.015, -Y, Y, 3.70, 3.72, STEEL))
    for i in range(17):
        y = -Y + i * 1.0
        o.append(bx(-X, X, y - 0.015, y + 0.015, 3.70, 3.72, STEEL))
    # its edge: waves
    for s, along in ((1, True), (-1, True), (1, False), (-1, False)):
        L_ = 2 * (X if along else Y) + 1.2
        k = 28 if along else 18
        up = [(-L_ / 2 + L_ * i / k, 4.7 + 0.3 * math.cos(i / k * TAU_ * (4 if along else 3))) for i in range(k + 1)]
        q = prism([(-L_ / 2, 3.6), (L_ / 2, 3.6)] + list(reversed(up)), "y", -0.08, 0.08, RED)
        b = bulbs([(u, 0.1, z - 0.12) for u, z in up] + [(u, 0.1, 3.72) for u, _ in up], 0.065, 4)
        m = Matrix.Translation((0, s * (Y + 0.6), 0) if along else (s * (X + 0.6), 0, 0)) @ Matrix.Rotation((0 if s > 0 else math.pi) if along else (-R90 if s > 0 else R90), 4, "Z")
        o += place([q] + b, m)
    a.part("Roof", o, col=[(0, 0, 3.95, 2 * X + 1.2, 2 * Y + 1.2, 0.24), (0, Y + 0.6, 4.2, 2 * X, 0.16, 1.1), (0, -Y - 0.6, 4.2, 2 * X, 0.16, 1.1)], made="metal", on=posts)
    sign_box(a, "Sign", "DODGY PARKING", (0, Y + 0.85, 5.75), 11.5, 1.7, 1.25, BLUE, on="Roof", double=True, sub="NO LICENCE? NO PROBLEM.")
    rng = rnd_(12)
    for i, (x, y, f) in enumerate(((-9, -5.6, 20), (-5.5, -5.8, -10), (-1.5, -5.6, 5), (3, -5.8, -15), (7.5, -5.4, 12), (-9.6, 1.0, 80), (9.6, 0.5, -85), (-5.5, 4.8, 170))):
        a.spot("car", x, y, H, face=(math.sin(math.radians(f)), math.cos(math.radians(f))))
    for x, f in ((-6.4, 190), (3.2, 172), (6.6, 185)):
        a.spot("free", x + 1.2, 5.6, H, face=(math.sin(math.radians(f)), math.cos(math.radians(f))))
    a.spot("keeper", 3.4, Y + 0.9, 0.0, face=(-0.3, 1))
    for i in range(5):
        a.spot("queue", -3.2 - i * 0.95, Y + 1.0 + 0.2 * (i % 2), 0.0, face=(1, -0.2))
    for x in (-8, 0, 8):
        for y in (-4, 4):
            a.light(x, y, 3.5, "#FFF0D0", 1.8, 9.0, y > 0 and x == 0)
    a.save()


# ------------------------------------------------------------------ THE DEPOSIT

def lean(o, k, z0):
    """Everything above z0 leans over by k metres a metre."""
    for q in o if isinstance(o, list) else [o]:
        q.data.transform(q.matrix_world)
        q.matrix_world = Matrix.Identity(4)
        for v in q.data.vertices:
            v.co.x += k * max(0.0, v.co.z - z0)
        q.data.update()
    return o


def vp_haunt():
    a = Arch("vp_haunt")
    H = 3.3
    D = 2.25
    ob, cb = [], []
    w_out = [("x", 6.92, 0.16, -10, 10, 0, H, OLDW, [(-6.8, -5.2, 0, D + 0.2), (5.2, 6.8, 0, D + 0.2)], (GLOOM, None)), ("x", -6.92, 0.16, -10, 10, 0, H, OLDW, [], (None, GLOOM)),
             ("y", -9.92, 0.16, -6.84, 6.84, 0, H, OLDW, [], (None, GLOOM)), ("y", 9.92, 0.16, -6.84, 6.84, 0, H, OLDW, [], (GLOOM, None))]
    w_in = [("x", 0.0, 0.14, -9.84, 9.84, 0, H, GLOOM2, [(-8.9, -7.5, 0, D), (7.4, 8.8, 0, D)], (GLOOM, GLOOM)), ("y", -2.0, 0.14, -6.84, -0.07, 0, H, GLOOM2, [(-5.6, -4.2, 0, D)], (GLOOM, GLOOM)), ("y", -2.0, 0.14, 0.07, 6.84, 0, H, GLOOM2, [], (GLOOM, GLOOM))]
    # (in lengths, each on its own: what's hit goes, the others stand, and hold up what's left upstairs)
    cuts = {("x", 6.92): [-10, -7.4, -4.6, -1.6, 1.6, 4.6, 7.4, 10], ("x", -6.92): [-10, -7.2, -4.3, -1.4, 1.4, 4.3, 7.2, 10], ("y", -9.92): [-6.84, -3.4, 0, 3.4, 6.84], ("y", 9.92): [-6.84, -3.4, 0, 3.4, 6.84],
            ("x", 0.0): [-9.84, -7.1, -4.6, -2.0, 1.0, 4.0, 7.0, 9.84]}

    def lengths(rows, name):
        names = []
        for ax, at, th, u0, u1, z0, z1, m, holes, inner in rows:
            c = cuts.get((ax, at)) or ([u0, -3.8, u1] if u0 < -1 else [u0, 3.4, u1])
            for p, r in zip(c, c[1:]):
                q, cb = wall(ax, at, th, p, r, z0, z1, m, [h for h in holes if p <= h[0] and h[1] <= r], inner=inner)
                names.append("%s%d" % (name, len(names)))
                w, d = (r - p, th) if ax == "x" else (th, r - p)
                a.part(names[-1], q, col=cb, made="wood", spec=["burst", 4.0, 320, [4 if w > d else 1, 3, 4 if d > w else 1]])
        return names

    walls = lengths(w_out, "Walls")
    inside = lengths(w_in, "Inside")
    a.part("Floor", [bx(-9.84, 9.84, -6.84, 6.84, 0.0, 0.04, GLOOM2)], col=None, fixed=True)
    a.part("Ceiling", [bx(-9.84, 9.84, -6.84, 6.84, H - 0.02, H + 0.12, F("#1E2226", 0.95))], col=[(0, 0, H + 0.05, 19.7, 13.7, 0.14)], made="wood", on=walls)
    # upstairs: crooked, and it isn't getting better
    o = []
    rows = [bx(-7.6, 7.0, -5.2, 5.6, H + 0.1, 7.0, OLDW)]
    o += rows
    o += [bx(-7.8, 7.2, -5.4, 5.8, H + 0.1, H + 0.35, DARKWOOD), bx(-7.8, 7.2, -5.4, 5.8, 6.85, 7.05, DARKWOOD)]
    for x, tilt in ((-5.4, 0.10), (-1.6, -0.08), (4.6, 0.13)):
        q = [box((1.35, 0.12, 1.9), (0, 0, 0), DARKWOOD), box((1.1, 0.14, 1.62), (0, 0, 0), L("#9AF0A8", 1.4, "#2A3A38")), box((0.07, 0.17, 1.62), (0, 0, 0), DARKWOOD), box((1.1, 0.17, 0.07), (0, 0, 0.1), DARKWOOD), bx(-0.75, 0.75, -0.05, 0.16, -1.02, -0.93, DARKWOOD)]
        # shutters, one of them hanging by a nail
        q += [box((0.5, 0.06, 1.8), (-0.95, 0.06, 0), GLOOM2)] + place([box((0.5, 0.06, 1.8), (0, 0, -0.85), GLOOM2)], Matrix.Translation((0.75, 0.08, 0.9)) @ Matrix.Rotation(-0.42 if tilt > 0.09 else 0.0, 4, "Y") @ Matrix.Translation((0.22, 0, 0)))
        o += place(q, Matrix.Translation((x, 5.62, 5.15)) @ Matrix.Rotation(tilt, 4, "Y"))
    # the roof: steep, a tower beside it
    o += [curved([(-6.1, 6.7), (-4.4, 7.9), (-2.4, 9.0), (0.1, 11.4), (0.2, 11.45), (0.3, 11.4), (2.8, 9.0), (4.8, 7.9), (6.5, 6.7)], -8.2, 7.5, SOOTW, 0.22)]
    for x in (-7.5, 6.95):
        o.append(prism([(-5.2, 7.0), (5.6, 7.0), (4.8, 7.7), (2.8, 8.8), (0.2, 11.2), (-2.4, 8.8), (-4.4, 7.7)], "x", x - 0.08, x + 0.08, OLDW))
    lean(o, 0.055, H)
    a.part("Upstairs", o, col=[(0, 0.2, 5.2, 14.6, 10.8, 3.7), (0, 0.2, 8.3, 15, 6.4, 2.4)], made="wood", on=walls, spec=["burst", 5.0, 3000, [6, 4, 3]])
    o = [cyl(1.9, 5.6, (7.6, 4.4, H + 2.7), OLDW, verts=8), lathe([(0.0, H + 9.6), (0.9, H + 7.4), (2.4, H + 5.4), (2.3, H + 5.3), (0.0, H + 5.3)], SOOTW, "Hat", (7.6, 4.4, 0), 8), cyl(1.98, 0.2, (7.6, 4.4, H + 0.15), DARKWOOD, verts=8), sphere(0.16, (7.6, 4.4, H + 9.62), GOLD, segs=8, rings=6)]
    for f in (45, 90, 135):
        q = [box((0.72, 0.1, 1.5), (0, 0, 0), DARKWOOD), box((0.54, 0.13, 1.3), (0, 0, 0), L("#9AF0A8", 1.4, "#2A3A38"))]
        o += place(q, Matrix.Translation((7.6 + math.cos(math.radians(f)) * 1.78, 4.4 + math.sin(math.radians(f)) * 1.78, H + 3.6)) @ Matrix.Rotation(math.radians(f - 90), 4, "Z"))
    lean(o, -0.07, H)
    a.part("Tower", o, col=[(7.4, 4.4, H + 2.7, 3.2, 3.2, 5.4), (7.2, 4.4, H + 6.8, 2.2, 2.2, 3.0)], made="wood", on=walls, spec=["burst", 5.0, 900, [2, 2, 4]])
    # the sign, hung in a hurry
    q = [box((10.4, 0.2, 1.5), (0, 0, 0), DARKWOOD, bevel=0.03), box((10.1, 0.22, 1.24), (0, 0, 0), F("#1E2A28", 0.8), bevel=0.02), letters("THE DEPOSIT", (0, 0.13, 0.10), 1.05, L("#8CF0A0", 2.2, "#BFE8C0"), extrude=0.03), words("YOU'LL NEVER SEE IT AGAIN", (0, 0.125, -0.46), 0.26, WHITE)]
    place(q, Matrix.Translation((-0.6, 7.35, 3.75)) @ Matrix.Rotation(0.045, 4, "Y"))
    a.part("Sign", q, col=[(-0.6, 7.35, 3.75, 10.4, 0.24, 1.5)], made="wood", on=walls[1:6])
    # doors that don't close any more, boards over nothing, a porch
    o = [bx(-10.2, 10.2, 7.0, 8.4, 0.0, 0.06, GLOOM2)]
    for x, t in ((-6, "IN"), (6, "OUT (PROBABLY)")):
        o += [bx(x - 0.95, x - 0.8, 6.98, 7.08, 0, D + 0.3, DARKWOOD), bx(x + 0.8, x + 0.95, 6.98, 7.08, 0, D + 0.3, DARKWOOD), bx(x - 1.05, x + 1.05, 6.98, 7.12, D + 0.2, D + 0.42, DARKWOOD), words(t, (x, 7.13, D + 0.31), 0.16, L("#8CF0A0", 2.0, "#BFE8C0"))]
        o += place([box((0.78, 0.06, D), (0.39, 0, D / 2), GLOOM2), sphere(0.05, (0.68, 0.05, 1.05), GOLD, segs=8, rings=6)], Matrix.Translation((x - 0.8, 7.02, 0.05)) @ Matrix.Rotation(math.radians(108), 4, "Z"))
    for x in (-1.6, 1.6, -9.0):
        o += [box((1.5, 0.08, 1.7), (x, 7.02, 1.6), F("#15191A", 0.9))] + place([box((1.9, 0.05, 0.2), (0, 0, 0), PLANK)], Matrix.Translation((x, 7.09, 1.9)) @ Matrix.Rotation(0.3, 4, "Y")) + place([box((1.9, 0.05, 0.2), (0, 0, 0), PLANK)], Matrix.Translation((x, 7.10, 1.35)) @ Matrix.Rotation(-0.2, 4, "Y"))
    a.part("Porch", o, col=None, on=walls[:7], ghost=True, made="wood")
    # what hangs inside: portraits, webs, a notice or two
    o = []
    rng = rnd_(3)
    face = [F("#C9B59A", 0.7), F("#B49C86", 0.7), F("#D8C8B2", 0.7)]
    for x in (-8.6, -4.4, -3.0):
        o += portrait(rng, face, (x, 0.09, 1.75), (0, 1))
    for y in (1.6, 3.4, 5.2):
        o += portrait(rng, face, (-9.80, y, 1.75), (1, 0))
    o += [box((2.6, 0.03, 0.7), (-3.9, 6.80, 2.3), BLACK), words("YOUR MOVERS WILL ARRIVE", (-3.9, 6.775, 2.43), 0.17, YEL, face=(0, -1)), words("BETWEEN 8 AM AND 1987", (-3.9, 6.775, 2.2), 0.17, YEL, face=(0, -1))]
    o += [box((2.4, 0.03, 0.7), (1.4, 0.10, 2.35), BLACK), words("DEPOSIT: DENIED", (1.4, 0.125, 2.46), 0.2, RED), words("REASON: YOU BREATHED", (1.4, 0.125, 2.2), 0.13, WHITE)]
    o += [box((2.2, 0.03, 0.44), (3.0, -6.80, 2.5), BLACK), words("PIVOT. FOREVER.", (3.0, -6.78, 2.5), 0.22, L("#8CF0A0", 1.6, "#BFE8C0"))]
    for x, y, fx, fy in ((-9.8, 6.8, 1, -1), (-2.1, 6.8, -1, -1), (-9.8, -6.8, 1, 1), (9.8, -6.8, -1, 1), (9.8, 6.8, -1, -1), (-1.9, -6.8, 1, 1)):
        o.append(web(x, y, H - 0.05, fx, fy))
    a.part("Things", o, ghost=True, on=inside, made="wood")
    for nm, x, y, fx, fy in (("bones_sit", -3.2, 3.6, -1, 0.3), ("clock", -9.4, 0.55, 1, 0.5), ("suitcase", -4.4, 5.6, 0, -1), ("lamp", -2.7, 0.7, 0, 1), ("rack", -9.3, 6.2, 1, -1),
                             ("boxes", -9.2, -1.2, 1, 0), ("boxes", -9.1, -5.9, 1, 0), ("boxes", -4.6, -6.1, 0, 1), ("sheet", -6.6, -5.6, 0, 1), ("sheet", -3.0, -1.2, -1, 0), ("ghost", -5.6, -1.4, 0.3, -1), ("mirror", -7.6, -6.6, 0, 1),
                             ("piano", 1.2, -3.6, 0, 1), ("bones_carry", 4.6, -4.2, 1, 0), ("bones_carry", 6.9, -4.2, -1, 0), ("ghost", 9.0, -5.8, -1, 0.6), ("boxes", -1.2, -1.0, 0, -1), ("boxes", 5.0, -0.8, 0, -1),
                             ("desk", 1.4, 1.9, 0, 1), ("landlord", 1.4, 0.9, 0, 1), ("safe", -1.3, 0.8, 1, 1), ("ghost", 9.2, 5.8, -1, -1), ("clock", 4.2, 0.45, 0, 1), ("armchair", 9.0, 2.4, -1, 0), ("bones_sit", 9.0, 2.4, -1, 0)):
        a.spot(nm, x, y, 0.04, face=(fx, fy))
    for x, y, c in ((-6, 3.4, "#9AF0C0"), (-6, -3.4, "#7ADCF0"), (1.5, -3.4, "#9AF0A0"), (7.4, -3.4, "#F0D27A"), (3.4, 3.4, "#9AF0C0"), (-6, 7.9, "#8CF0A0"), (6, 7.9, "#8CF0A0")):
        a.light(x, y, 2.75 if y < 7 else 3.0, c, 1.5 if y < 7 else 1.4, 7.0, y > 7)
    a.spot("keeper", -8.0, 8.8, 0.0, face=(0.4, 1))
    for i in range(4):
        a.spot("queue", -5.4 + i * 0.95, 8.9 + 0.15 * (i % 2), 0.0, face=(-1, -0.1))
    a.save()


def portrait(rng, faces, at, face):
    """Somebody who used to live here; the eyes are holes."""
    m = rng.choice(faces)
    q = [box((0.86, 0.06, 1.1), (0, 0, 0), GOLD, bevel=0.02), box((0.7, 0.07, 0.94), (0, 0, 0), F("#2A3230", 0.8)), sphere(0.21, (0, 0.03, 0.08), m, scale=(1, 0.2, 1.25), segs=14, rings=8), prism([(-0.33, -0.46), (0.33, -0.46), (0.2, -0.18), (-0.2, -0.18)], "y", 0.034, 0.045, F("#3A2A26", 0.8)),
         sphere(0.23, (0, 0.028, 0.24), F(rng.choice(("#2A2420", "#8A8278", "#5A3A20")), 0.8), scale=(1.05, 0.2, 0.7), segs=12, rings=6)]
    for s in (-1, 1):
        q += [cyl(0.045, 0.02, (s * 0.085, 0.075, 0.09), G("#F4FFD0", 1.5), rot=(R90, 0, 0), verts=10), cyl(0.018, 0.024, (s * 0.085 + 0.012, 0.077, 0.085), BLACK, rot=(R90, 0, 0), verts=8)]
    q.append(prism([(-0.08, -0.10), (0.08, -0.10), (0.05, -0.075), (-0.05, -0.075)], "y", 0.07, 0.076, BLACK))
    return turned(q, math.degrees(math.atan2(-face[0], face[1])), at)


def web(x, y, z, fx, fy, r=0.9):
    """A cobweb across a corner under the ceiling."""
    vs, fs = [(x, y, z), ], []
    m = F("#D8DEE0", 0.9, 0.0, True)
    pts = []
    for k in (0.35, 0.65, 1.0):
        for p in ((fx * r * k, 0, 0), (fx * r * 0.62 * k, fy * r * 0.62 * k, -r * 0.18 * k), (0, fy * r * k, 0), (fx * r * 0.3 * k, fy * r * 0.3 * k, -r * 0.8 * k)):
            pts.append(Vector((x, y, z)) + Vector(p))
    o = []
    for k in range(3):
        q = pts[k * 4:k * 4 + 4]
        o.append(tube([q[0], q[1], q[2]], 0.006, m, n=3))
        o.append(tube([q[0], q[3], q[2]], 0.006, m, n=3))
    for i in range(4):
        o.append(tube([Vector((x, y, z)), pts[8 + i]], 0.006, m, n=3))
    return join(o, "Web")


def bones(a, carry):
    """A removal man of the old school: nobody's told them the job's off."""
    o = []
    hip = 0.5 if not carry else 0.92
    # skull, spine, ribs, pelvis
    s = 0.62
    o += [sphere(0.15, (0, 0.03, hip + s + 0.22), BONE, scale=(0.95, 1.05, 1.0), segs=14, rings=10), box((0.17, 0.15, 0.09), (0, 0.09, hip + s + 0.085), BONE, bevel=0.03, segments=2)]
    for k in (-1, 1):
        o += [sphere(0.042, (k * 0.06, 0.155, hip + s + 0.225), BLACK, segs=8, rings=6), sphere(0.012, (k * 0.06, 0.193, hip + s + 0.225), G("#8CF0A0", 3.0), segs=6, rings=4)]
    o += [box((0.12, 0.01, 0.035), (0, 0.17, hip + s + 0.075), BLACK), tube([(0, -0.03, hip), (0, -0.06, hip + s * 0.5), (0, 0.0, hip + s + 0.06)], 0.026, BONE, n=6), torus(0.13, 0.04, (0, 0, hip), BONE)]
    for i in range(5):
        z = hip + 0.24 + i * 0.075
        q = torus(0.135 + 0.012 * i - (0.03 if i == 4 else 0), 0.013, (0, 0.01, z), BONE)
        o.append(q)
    # a cap that's outlasted its head
    o += [lathe([(0.0, 0.17), (0.10, 0.155), (0.16, 0.08), (0.165, 0.0), (0.0, 0.0)], RED, "Cap", (0, 0.02, hip + s + 0.25), 14), box((0.2, 0.17, 0.018), (0, 0.21, hip + s + 0.265), RED, bevel=0.005)]

    def limb(pts, r=0.022):
        for p, q in zip(pts, pts[1:]):
            o.append(tube([p, q], r, BONE, n=5))
        for p in pts:
            o.append(sphere(r * 1.7, tuple(p), BONE, segs=6, rings=5))
    for k in (-1, 1):
        sh = (k * 0.19, 0, hip + s - 0.02)
        o.append(tube([(0, 0, hip + s), sh], 0.018, BONE, n=5))
        if carry:
            limb([sh, (k * 0.24, 0.14, hip + 0.32), (k * 0.26, 0.45, hip + 0.12)])
            limb([(k * 0.09, 0, hip), (k * 0.11, 0.10 * k, hip * 0.52), (k * 0.11, -0.04 + 0.12 * k, 0.07)], 0.026)
        else:
            limb([sh, (k * 0.27, 0.06, hip + 0.3), (k * 0.16, 0.30, hip + 0.12)])
            limb([(k * 0.09, 0, hip), (k * 0.11, 0.42, hip + 0.02), (k * 0.11, 0.44, 0.07)], 0.026)
        fy = 0.02 + 0.12 * k if carry else 0.5
        o.append(box((0.08, 0.2, 0.05), (k * 0.11, fy, 0.03), BONE, bevel=0.015))
    a.part("Bones", o, col=[(0, 0.05, (hip + s) / 2 + 0.1, 0.45, 0.4, hip + s + 0.2)], made="wood", spec=["burst", 1.5, 12, [2, 2, 3]])


def vp_bones1():
    a = Arch("vp_bones1")
    bones(a, False)
    a.save()


def vp_bones2():
    a = Arch("vp_bones2")
    bones(a, True)
    a.save()


def vp_ghost():
    """A dust sheet with nobody under it. Its hem's at the origin."""
    a = Arch("vp_ghost")
    vs, fs = [], []
    n, rows = 28, [(0.0, 0.46), (0.25, 0.42), (0.55, 0.37), (0.9, 0.34), (1.2, 0.31), (1.42, 0.25), (1.56, 0.15), (1.62, 0.0)]
    for i, (z, r) in enumerate(rows[:-1]):
        for j in range(n):
            f = TAU_ * j / n
            w = 1 + (0.20 * math.sin(f * 7 + 0.4) + 0.06 * math.sin(f * 3)) * (1 - z / 1.62) ** 1.3
            vs.append((math.cos(f) * r * w, math.sin(f) * r * w, z + (0.09 * math.sin(f * 7 + 0.4) if i == 0 else 0)))
    vs.append((0, 0, 1.62))
    for i in range(len(rows) - 2):
        for j in range(n):
            q = (j + 1) % n
            fs.append((i * n + j, i * n + q, (i + 1) * n + q, (i + 1) * n + j))
    k = (len(rows) - 2) * n
    fs += [(k + j, k + (j + 1) % n, len(vs) - 1) for j in range(n)]
    m = G("#CFE8E6", 0.35)
    o = [raw(vs, fs, m, "Sheet", smooth=True, angle=75, out=False)]
    if o[0].data.polygons[len(fs) // 2].normal.dot(o[0].data.polygons[len(fs) // 2].center) < 0:
        o[0].data.flip_normals()
    for s in (-1, 1):
        o += [sphere(0.075, (s * 0.115, 0.255, 1.25), BLACK, scale=(0.85, 0.35, 1.3), segs=12, rings=8)]
        # arms held out
        o += [tube([(s * 0.26, 0.02, 1.05), (s * 0.36, 0.26, 1.10), (s * 0.34, 0.52, 1.12)], 0.085, m, n=9), sphere(0.10, (s * 0.34, 0.54, 1.10), m, scale=(1, 1.2, 0.8), segs=9, rings=7)]
    o += [sphere(0.085, (0, 0.30, 0.98), BLACK, scale=(0.9, 0.35, 1.5), segs=12, rings=8)]
    o += place([box((0.36, 0.01, 0.16), (0, 0, 0), RED), words("FRAGILE", (0, 0.008, 0), 0.085, WHITE)], Matrix.Translation((0.05, 0.395, 0.66)) @ Matrix.Rotation(0.15, 4, "Y"))
    a.part("Ghost", o, ghost=True, made="glass")
    a.save()


def vp_sheet():
    """Furniture under a dust sheet: a chair, one hopes."""
    a = Arch("vp_sheet")
    o = [box((0.9, 0.9, 0.62), (0, 0, 0.31), SHEET, bevel=0.12, segments=3), box((0.9, 0.34, 1.2), (0, -0.3, 0.6), SHEET, bevel=0.13, segments=3)]
    for i in range(12):
        f = TAU_ * i / 12
        o.append(place([box((0.24, 0.05, 0.3), (0, 0, 0), SHEET, bevel=0.02)], Matrix.Translation((math.cos(f) * 0.47, math.sin(f) * 0.47, 0.14)) @ Matrix.Rotation(f + R90, 4, "Z") @ Matrix.Rotation(-0.25, 4, "X"))[0])
    a.part("Sheet", o, col=[(0, 0, 0.35, 1.0, 1.0, 0.7), (0, -0.3, 0.8, 0.9, 0.4, 0.9)], made="wood", spec=["burst", 2.0, 14, [2, 2, 2]])
    a.save()


ALL = {f.__name__: f for f in (vp_stall1, vp_stall2, vp_stall3, vp_stall4, vp_stall5, vp_stall6, vp_smash, vp_hook, vp_striker, vp_mallet, vp_puck, vp_dodgem, vp_haunt, vp_bones1, vp_bones2, vp_ghost, vp_sheet)}

if __name__ == "__main__":
    main(ALL)
