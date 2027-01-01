"""THE OPENING OF THE STORY: what the scene with the new mayor is played on (scripts/opening.gd). A stage for the election,
the room where Dot answers the phones, all of I.T., a tank with one careful owner, the fire brigade's pole, a crate for the
police's caps, a plinth (see arch_kit.py)

    cd pivot-game/tools; ONLY=op_stage blender -b --python make_opening.py
"""
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from arch_kit import *  # noqa: E402,F401,F403
from make_country import (CHROME, DARK, INK, STEEL, WHITE, YEL)  # noqa: E402,F401
from make_park import steps  # noqa: E402

NAVY = F("#1F3F73", 0.6)
REDP = F("#C8322E", 0.5)
CREAMP = F("#F6EFDC", 0.85)
GOLDP = F("#E8B93A", 0.25, 0.85)
GREENP = F("#3E8E57", 0.55)
TEALP = F("#2F8F92", 0.5)
PLANK = T("planks", 2.2, "#E0C49A", grime=0.3)
BOARD = T("wood", 1.6, "#D2A068", rough=0.7, grime=0.25)
OAK = T("wood", 1.4, "#A87443", rough=0.55, grime=0.2)
CARD = T("cardboard", 1.1, "#F0D2A0", grime=0.2)
PAPER = F("#F8F3E4", 0.95)


def star(r, at, m, deep=0.02, k=0.42):
    """A star that stands up, seen from +y."""
    p = []
    for i in range(10):
        a = math.pi / 2 + i * math.pi / 5
        q = r if i % 2 == 0 else r * k
        p.append((at[0] + math.cos(a) * q, at[2] + math.sin(a) * q))
    return prism(p, "y", at[1], at[1] + deep, m, "Star")


def swag(x0, x1, y, z, drop, m1, m2, m3, n=14):
    """A half rosette of bunting, three colours deep."""
    o = []
    cx, r = (x0 + x1) / 2, (x1 - x0) / 2
    for k, (q, m) in enumerate(((1.0, m1), (0.70, m2), (0.40, m3))):
        v = [(cx, z)]
        for i in range(n + 1):
            a = math.pi + math.pi * i / n
            v.append((cx + math.cos(a) * r * q, z + math.sin(a) * drop * q))
        o.append(prism(v, "y", y, y + 0.012 + 0.010 * k, m, "Swag"))
    return o


def lectern(a, name, x, y, z, lines, body, trim, tape=False):
    """Somewhere to hold on to while promising things; its front towards +y."""
    o = [prism([(y - 0.24, z), (y + 0.20, z), (y + 0.28, z + 1.02), (y - 0.16, z + 1.16)], "x", x - 0.36, x + 0.36, body, "Body"),
         bx(x - 0.43, x + 0.43, y - 0.28, y + 0.25, z, z + 0.07, trim, bevel=0.015),
         box((0.90, 0.56, 0.05), (x, y + 0.06, z + 1.13), trim, bevel=0.015, rot=(rad(17), 0, 0))]
    # the board on its front leans the way the front does
    tilt = math.atan2(0.08, 1.02)
    o.append(box((0.64, 0.03, 0.70), (x, y + 0.262, z + 0.60), PAPER if not tape else CARD, bevel=0.004, rot=(-tilt, 0, 0)))
    for k, (s, size, m) in enumerate(lines):
        zz = z + 0.84 - k * 0.145
        o.append(words(s, (x, y + 0.20 + (zz - z) * 0.0784 + 0.034, zz), size, m, extrude=0.004))
    if tape:
        for sx, sz, t in ((-1, 1, 40), (1, 1, -40), (1, -1, 40), (-1, -1, -40)):
            zz = z + 0.60 + sz * 0.33
            o.append(box((0.20, 0.008, 0.055), (x + sx * 0.30, y + 0.20 + (zz - z) * 0.0784 + 0.034, zz), F("#C9CED4", 0.35), bevel=0.0, rot=(0, rad(t), 0)))
    # two microphones
    for dx in (-0.14, 0.14):
        o.append(tube([(x + dx, y - 0.02, z + 1.15), (x + dx * 0.9, y + 0.02, z + 1.28), (x + dx * 0.5, y - 0.06, z + 1.38)], 0.009, DARK, "Mic%d" % (dx > 0)))
        o.append(sphere(0.034, (x + dx * 0.45, y - 0.09, z + 1.40), DARK, segs=12, rings=8))
    a.part(name, o, col=[(x, y, z + 0.58, 0.8, 0.5, 1.16)], made="wood")


def op_stage():
    a = Arch("op_stage")
    X, Y0, Y1, H = 6.2, -3.2, 2.6, 1.15
    deck = [bx(-X, X, Y0, Y1, H - 0.09, H, PLANK, bevel=0.01), bx(-X + 0.05, X - 0.05, Y1 - 0.10, Y1 - 0.06, 0.0, H - 0.1, NAVY), bx(-X + 0.05, -X + 0.09, Y0 + 0.05, Y1 - 0.11, 0.0, H - 0.1, NAVY),
            bx(X - 0.09, X - 0.05, Y0 + 0.05, Y1 - 0.11, 0.0, H - 0.1, NAVY), bx(-X + 0.1, X - 0.1, Y0 + 0.05, Y0 + 0.09, 0.0, H - 0.1, NAVY),
            bx(-X - 0.02, X + 0.02, Y1 - 0.005, Y1 + 0.03, H - 0.14, H - 0.005, CREAMP)]
    n = 7
    w = 2 * (X - 0.1) / n
    for i in range(n):
        x = -X + 0.1 + w * i
        deck += swag(x + 0.05, x + w - 0.05, Y1 - 0.055, H - 0.15, 0.62, REDP, CREAMP, NAVY if i % 2 else TEALP)
        if i:
            deck.append(star(0.13, (x, Y1 - 0.02, H - 0.30), GOLDP))
    st, sc = steps(-X - 1.0, -X - 0.02, 0.0, H, 1, PLANK, n=4, run=0.34)
    a.part("Deck", deck + st, col=[(0, (Y0 + Y1) / 2, H / 2, 2 * X, Y1 - Y0, H)] + sc, made="wood")
    # the wall behind it
    y = Y0 + 0.16
    back = [bx(-5.9, 5.9, y, y + 0.10, H, 5.5, NAVY)]
    for i in range(6):
        for s in (-1, 1):
            back.append(bx(s * 5.9 - (0.30 if s > 0 else 0) + s * (-0.30 * i), s * 5.9 + (0.30 if s < 0 else 0) + s * (-0.30 * i), y + 0.09, y + 0.115, H + 0.02, 5.48, REDP if i % 2 == 0 else CREAMP))
    back += [bx(-6.0, 6.0, y - 0.02, y + 0.16, 5.44, 5.62, GOLDP, bevel=0.02), letters("ELECTION DAY", (0, y + 0.13, 4.72), 0.98, CREAMP, extrude=0.03),
             words("EVERY VOTE COUNTS.  MOSTLY.", (0, y + 0.125, 4.02), 0.30, YEL, extrude=0.01)]
    for x in (-3.35, 3.35):
        back.append(star(0.30, (x, y + 0.10, 4.02), GOLDP))
    # what they've got: a board for each (the numbers are hung up by the game)
    for s, t in ((1, "THE OLD ONE"), (-1, "THE CHEAP ONE")):
        x = s * 2.15
        back += [bx(x - 1.15, x + 1.15, y + 0.10, y + 0.17, 2.10, 3.66, OAK, bevel=0.02), bx(x - 1.03, x + 1.03, y + 0.16, y + 0.185, 2.22, 3.20, INK),
                 words(t, (x, y + 0.18, 3.42), 0.235, CREAMP, extrude=0.008)]
        a.spot("score", x, y + 0.20, 2.70)
    for x in (-5.6, 5.6):
        back.append(bx(x - 0.06, x + 0.06, y - 0.12, y, H, 5.4, BOARD))
        back.append(tube([(x, y - 0.06, 5.3), (x, y - 0.06, 7.0)], 0.03, WHITE, "Pole%d" % (x > 0), n=8))
        back.append(sphere(0.07, (x, y - 0.06, 7.03), GOLDP, segs=10, rings=8))
        for side in (0, 1):
            v, fc = [], []
            for i in range(13):
                d = 0.14 * math.sin(i / 12 * math.tau * 1.1) * i / 12 + 0.006 * side
                for zz in (6.94, 6.16):
                    v.append((x - 1.35 * i / 12, y - 0.06 + d, zz - 0.05 * i / 12))
            for i in range(12):
                f = (2 * i, 2 * i + 1, 2 * i + 3, 2 * i + 2)
                fc.append(f if side else f[::-1])
            back.append(raw(v, fc, TEALP if x > 0 else REDP, "Flag", out=False))
    a.part("Back", back, col=[(0, y + 0.05, (H + 5.5) / 2, 11.9, 0.12, 5.5 - H)], made="wood", on="Deck", spec=["topple", 3.0, 300, [6, 1, 3]])
    lectern(a, "Lectern0", -2.2, 1.35, H, (("SKIMPTON", 0.118, REDP), ("SPEND LESS.", 0.088, INK), ("HOPE MORE.", 0.088, INK), ("(reused box)", 0.058, INK)), BOARD, OAK, True)
    lectern(a, "Lectern1", 2.5, 1.35, H, (("THE MAYOR", 0.105, NAVY), ("31 YEARS", 0.088, INK), ("OF SERVICE", 0.088, INK), ("(29 asleep)", 0.060, INK)), OAK, GOLDP)
    # the box for the votes, and what didn't fit in
    rnd = random.Random(4)
    o = [bx(-0.34, 0.34, -2.0, -1.42, H, H + 0.74, GREENP, bevel=0.02), bx(-0.37, 0.37, -2.03, -1.39, H + 0.72, H + 0.79, CREAMP, bevel=0.015), bx(-0.15, 0.15, -1.74, -1.68, H + 0.785, H + 0.80, INK),
         words("VOTES", (0, -1.41, H + 0.42), 0.19, CREAMP, extrude=0.006)]
    for i in range(46):
        q = 0.25 + rnd.random() * 0.62
        an = rnd.random() * math.tau
        o.append(box((0.15, 0.10, 0.004), (-0.10 + math.cos(an) * q * 1.3, -1.45 + math.sin(an) * q * 0.9, H + 0.012 + 0.10 * max(0.0, 0.8 - q) * rnd.random()), PAPER, bevel=0.0, rot=(rnd.uniform(-0.25, 0.25), rnd.uniform(-0.25, 0.25), rnd.random() * 3)))
    for i in range(5):
        o.append(box((0.15, 0.004, 0.11), (-0.10 + i * 0.05, -1.71, H + 0.84), PAPER, bevel=0.0, rot=(rnd.uniform(-0.3, 0.3), rnd.uniform(-0.4, 0.4), rnd.uniform(-0.3, 0.3))))
    a.part("Votes", o, col=[(0, -1.71, H + 0.4, 0.72, 0.62, 0.8)], made="wood")
    a.spot("old", 4.05, -0.35, H)
    a.spot("skimp", -2.2, 0.88, H)
    a.spot("band", -5.0, -1.3, H)
    a.spot("band", -4.2, -2.0, H)
    a.spot("band", -5.3, -2.3, H)
    a.save()


def phone_shape(m, ch=DARK):
    """A telephone with a dial, its front towards +y; the receiver a part of its own."""
    body = [prism([(-0.095, 0.0), (0.105, 0.0), (0.100, 0.035), (-0.01, 0.105), (-0.06, 0.110), (-0.095, 0.09)], "x", -0.095, 0.095, m, "Body"),
            box((0.215, 0.225, 0.018), (0, 0.004, 0.009), m, bevel=0.006)]
    # the dial lies on the slope
    c = Vector((0, 0.052, 0.078))
    tl = math.atan2(0.07, 0.11)
    body.append(cyl(0.060, 0.010, (c.x, c.y, c.z), WHITE, rot=(-tl, 0, 0), verts=28))
    body.append(cyl(0.022, 0.016, (c.x, c.y + 0.002, c.z + 0.002), m, rot=(-tl, 0, 0), verts=18))
    up, fwd = Vector((0, math.sin(tl), math.cos(tl))), Vector((0, math.cos(tl), -math.sin(tl)))
    for i in range(10):
        an = math.tau * (i + 1.5) / 12
        p = c + Vector((math.cos(an) * 0.042, 0, 0)) + fwd * math.sin(an) * 0.042 + up * 0.0058
        body.append(cyl(0.0085, 0.003, tuple(p), ch, rot=(-tl, 0, 0), verts=10))
    for s in (-1, 1):
        body.append(box((0.022, 0.05, 0.035), (s * 0.058, -0.035, 0.120), m, bevel=0.006))
    return body


def receiver(m, at):
    x, y, z = at
    o = [tube([(x - 0.085, y, z + 0.008), (x - 0.05, y, z + 0.030), (x, y, z + 0.036), (x + 0.05, y, z + 0.030), (x + 0.085, y, z + 0.008)], 0.015, m, "Grip", n=10)]
    for s in (-1, 1):
        o.append(cyl(0.030, 0.034, (x + s * 0.092, y, z - 0.004), m, rot=(0, s * 0.25, 0), verts=18, bevel=0.006))
    return o


def _phone(name, col):
    a = Arch(name)
    m = F(col, 0.25)
    a.part("Phone", phone_shape(m), col=[(0, 0, 0.06, 0.2, 0.2, 0.12)], made="metal")
    a.part("Receiver", receiver(m, (0, -0.035, 0.145)), at=(0, -0.035, 0.145), ghost=True, on="Phone", made="metal")
    a.save()


def op_phone_r():
    _phone("op_phone_r", "#C8322E")


def op_phone_c():
    _phone("op_phone_c", "#EFE6D0")


def op_phone_t():
    _phone("op_phone_t", "#2F8F92")


def op_phone_k():
    _phone("op_phone_k", "#26282E")


def op_room():
    """Dot's room: open towards +y, where we look in."""
    a = Arch("op_room")
    PL = T("plaster", 3.0, "#E9DFC4", grime=0.5)
    DADO = T("planks", 1.5, "#8FB09A", rough=0.7, grime=0.4)
    FL = T("parquet", 2.4, "#C9A87C", rough=0.6, grime=0.5)
    X, Y, H = 3.7, 2.6, 2.9
    sh = [bx(-X - 0.15, X + 0.15, -Y - 0.15, Y + 1.2, -0.12, 0.0, FL), bx(-X - 0.15, X + 0.15, -Y - 0.15, Y + 1.2, H, H + 0.12, PL),
          bx(-X, X, -Y - 0.15, -Y, 1.05, H, PL), bx(-X, X, -Y - 0.15, -Y + 0.03, 0.0, 1.0, DADO), bx(-X, X, -Y - 0.15, -Y + 0.055, 1.0, 1.06, OAK),
          bx(-X, X, -Y, -Y + 0.045, 0.0, 0.10, OAK)]
    for s in (-1, 1):
        q = (X, X + 0.15) if s > 0 else (-X - 0.15, -X)
        r = (X - 0.03, X + 0.15) if s > 0 else (-X - 0.15, -X + 0.03)
        sh += [bx(q[0], q[1], -Y, Y + 1.2, 1.05, H, PL), bx(r[0], r[1], -Y, Y + 1.2, 0.0, 1.0, DADO)]
    # the board where it says who's sent to what
    y = -Y
    sh += [bx(-1.55, 1.55, y, y + 0.05, 1.28, 2.62, OAK, bevel=0.01), bx(-1.47, 1.47, y + 0.045, y + 0.06, 1.35, 2.55, F("#2F5545", 0.9)),
           words("WHO WE CAN SEND", (0, y + 0.062, 2.42), 0.17, CREAMP, extrude=0.003)]
    a.spot("board", 0, y + 0.066, 1.35)
    # calm
    for x, rows in ((2.55, (("KEEP", 0.17), ("CALM", 0.17), ("and let it ring", 0.075))), (-2.55, (("DAYS WITHOUT", 0.085), ("AN EMERGENCY", 0.085), ("0", 0.34)))):
        sh.append(bx(x - 0.44, x + 0.44, y, y + 0.03, 1.42, 2.36, REDP if x > 0 else CREAMP, bevel=0.005))
        z = 2.20 if x > 0 else 2.22
        for s, size in rows:
            z -= size * 0.5
            sh.append(words(s, (x, y + 0.034, z), size, CREAMP if x > 0 else INK, extrude=0.003))
            z -= size * 0.5 + 0.06
    a.part("Room", sh, fixed=True, col=[(0, 0.5, -0.06, 2 * X, 2 * Y + 1.2, 0.12)])
    # the desk: one long counter, bent round her
    top = []
    pts = [(-2.75, 1.05), (-2.05, 1.05), (-1.75, 0.10), (-1.0, -0.42), (1.0, -0.42), (1.75, 0.10), (2.05, 1.05), (2.75, 1.05), (2.45, -0.45), (1.35, -1.22), (-1.35, -1.22), (-2.45, -0.45)]
    a_ = [prism([(x, -yy) for x, yy in pts], "z", 0.72, 0.77, OAK, "Top")] if False else []
    v = [(x, yy * -1, z) for z in (0.72, 0.78) for x, yy in pts]
    n = len(pts)
    fc = [tuple(range(n))[::-1], tuple(range(n, 2 * n))] + [(i, (i + 1) % n, n + (i + 1) % n, n + i) for i in range(n)]
    top.append(raw(v, fc, OAK, "Top"))
    for (x0, y0), (x1, y1) in zip(pts[7:], pts[8:]):
        p, q = Vector((x0 * 0.97, -y0 * 0.97, 0)), Vector((x1 * 0.97, -y1 * 0.97, 0))
        d = (q - p).normalized()
        s = Vector((-d.y, d.x, 0)) * 0.02
        top.append(raw([tuple(w + Vector((0, 0, z))) for z in (0.0, 0.72) for w in (p - s, q - s, q + s, p + s)], [(0, 1, 2, 3)[::-1], (4, 5, 6, 7)] + [(i, (i + 1) % 4, 4 + (i + 1) % 4, 4 + i) for i in range(4)], DADO, "Front"))
    top.append(letters("EMERGENCIES", (0, 1.22, 0.50), 0.24, CREAMP, extrude=0.008))
    top.append(words("(all of them)", (0, 1.215, 0.25), 0.11, CREAMP, extrude=0.006))
    a.part("Desk", top, col=[(0, 0.82, 0.39, 2.7, 0.8, 0.78)], made="wood")
    for i in range(3):        # filing cabinets
        x = -3.35 + i * 0.52 if i < 2 else 3.35
        o = [bx(x - 0.24, x + 0.24, -2.52, -1.96, 0.0, 1.34, F("#7D8A72", 0.5, 0.3), bevel=0.01)]
        for k in range(4):
            o += [bx(x - 0.215, x + 0.215, -1.965, -1.945, 0.04 + k * 0.325, 0.335 + k * 0.325, F("#8C9A80", 0.5, 0.3), bevel=0.004), bx(x - 0.07, x + 0.07, -1.95, -1.925, 0.20 + k * 0.325, 0.225 + k * 0.325, CHROME)]
        a.part("Cabinet%d" % i, o, col="box", made="metal")
    # her chair, a tray of tea, a fan
    o = [cyl(0.25, 0.07, (0, -0.55, 0.47), TEALP, verts=24, bevel=0.02), cyl(0.03, 0.34, (0, -0.55, 0.27), CHROME, verts=12), box((0.42, 0.06, 0.42), (0, -0.83, 0.83), TEALP, bevel=0.03, rot=(rad(8), 0, 0)),
         tube([(0, -0.72, 0.44), (0, -0.86, 0.50), (0, -0.87, 0.72)], 0.016, CHROME, "Stem", n=8)]
    for i in range(5):
        an = math.tau * i / 5
        o.append(tube([(0, -0.55, 0.11), (math.cos(an) * 0.26, -0.55 + math.sin(an) * 0.26, 0.07)], 0.016, CHROME, "Leg%d" % i, n=6))
        o.append(sphere(0.03, (math.cos(an) * 0.27, -0.55 + math.sin(an) * 0.27, 0.03), DARK, segs=8, rings=6))
    a.part("Chair", o, col=[(0, -0.6, 0.3, 0.45, 0.5, 0.6)], made="metal")
    a.spot("dot", 0, -0.52, 0.0)
    for x, yy in ((-2.40, -0.72), (-2.33, -0.35), (-2.22, 0.02), (-1.98, 0.32), (-1.62, 0.60), (-1.22, 0.80), (-0.86, 0.98), (-0.52, 0.74), (-0.20, 1.02), (0.18, 0.74), (0.50, 1.0), (0.84, 0.76), (1.18, 0.96), (1.50, 0.66), (1.86, 0.40), (2.10, 0.08), (2.28, -0.28), (2.38, -0.64), (2.42, -0.96), (-2.42, -1.0)):
        a.spot("phone", x, yy, 0.78, (x * 0.55, 1.0))
    a.light(0, 0.6, 2.6, "#FFE2B4", 1.6, 7.0)
    o = [tube([(0, 0.1, 2.9), (0, 0.1, 2.52)], 0.01, DARK, "Flex", n=6), cyl(0.30, 0.16, (0, 0.1, 2.44), GREENP, r2=0.07, verts=28), sphere(0.06, (0, 0.1, 2.38), G("#FFE9C0", 5.0), segs=14, rings=10)]
    a.part("Lamp", o, ghost=True, on="Room", made="metal")
    a.save()


def op_it():
    """All of I.T.: one computer, and the plug of everything."""
    a = Arch("op_it")
    PL = T("plaster", 3.0, "#B9C6CC", grime=0.6)
    FL = T("concrete", 3.0, "#A7ADB0", grime=0.6)
    X, Y, H = 2.9, 1.9, 2.7
    o = [bx(-X - 0.15, X + 0.15, -Y - 0.15, Y + 1.4, -0.12, 0.0, FL), bx(-X - 0.15, X + 0.15, -Y - 0.15, Y + 1.4, H, H + 0.12, PL), bx(-X, X, -Y - 0.15, -Y, 0.0, H, PL),
         bx(X, X + 0.15, -Y, Y + 1.4, 0.0, H, PL), bx(-X - 0.15, -X, -Y, Y + 1.4, 0.0, H, PL), bx(-X, X, -Y, -Y + 0.03, 0.0, 0.12, DARK)]
    o += [bx(-1.0, 1.0, -Y, -Y + 0.03, 2.02, 2.50, NAVY, bevel=0.005), words("I.T. DEPARTMENT", (0, -Y + 0.034, 2.335), 0.17, CREAMP, extrude=0.003), words("have you tried turning it off? DON'T.", (0, -Y + 0.034, 2.13), 0.085, YEL, extrude=0.003)]
    # pipes and cables along the wall, all going to one place
    for i in range(7):
        z = 1.62 - i * 0.05
        o.append(tube([(X - 0.02, -Y + 0.05, z + 0.5), (1.9 - i * 0.06, -Y + 0.05, z + 0.42), (1.55 - i * 0.07, -Y + 0.05, z), (-0.9 + i * 0.02, -Y + 0.05, z), (-1.25 + i * 0.03, -Y + 0.05, z - 0.18), (-1.34 + i * 0.03, -Y + 0.05, 0.82)], 0.017, (REDP, YEL, TEALP, WHITE, DARK, GREENP, F("#2E6FB0", 0.5))[i], "Cable%d" % i, n=7))
    o += [bx(-1.62, -0.92, -Y, -Y + 0.07, 0.30, 0.86, CREAMP, bevel=0.02), words("THE INTERNET", (-1.27, -Y + 0.074, 0.775), 0.072, REDP, extrude=0.003), words("DO NOT UNPLUG", (-1.27, -Y + 0.074, 0.69), 0.060, INK, extrude=0.003),
          cyl(0.155, 0.02, (-1.27, -Y + 0.075, 0.48), WHITE, rot=(R90, 0, 0), verts=32), cyl(0.125, 0.022, (-1.27, -Y + 0.078, 0.48), F("#D9D4C6", 0.6), rot=(R90, 0, 0), verts=32)]
    a.part("Room", o, fixed=True, col=[(0, 0.7, -0.06, 2 * X, 2 * Y + 1.4, 0.12)])
    a.spot("plug", -1.27, -Y + 0.09, 0.48)
    # his table
    o = [bx(0.25, 1.95, -1.45, -0.75, 0.70, 0.75, BOARD, bevel=0.01)]
    for x in (0.32, 1.88):
        for y in (-1.38, -0.82):
            o.append(bx(x - 0.03, x + 0.03, y - 0.03, y + 0.03, 0.0, 0.70, DARK))
    BEI = F("#D8CDB0", 0.6)
    o += [bx(0.70, 1.40, -1.42, -0.96, 0.75, 0.90, BEI, bevel=0.015), bx(0.78, 1.32, -1.40, -0.98, 0.91, 1.36, BEI, bevel=0.04), bx(0.66, 1.34, -0.93, -0.79, 0.755, 0.785, BEI, bevel=0.008),
          bx(0.845, 1.255, -0.982, -0.966, 0.975, 1.295, INK, bevel=0.004)]
    for i in range(4):
        for k in range(13):
            o.append(bx(0.69 + k * 0.0485, 0.69 + k * 0.0485 + 0.038, -0.915 + i * 0.029, -0.892 + i * 0.029, 0.784, 0.795, WHITE))
    o += [cyl(0.045, 0.10, (1.68, -0.98, 0.80), REDP, verts=20), torus(0.03, 0.008, (1.735, -0.98, 0.80), REDP, rot=(R90, 0, 0))]
    a.part("Table", o, col=[(1.1, -1.1, 0.4, 1.7, 0.7, 0.8)], made="wood")
    a.spot("screen", 1.05, -0.96, 1.135)
    a.spot("nerd", 1.05, -0.42, 0.0, (0, -1))
    o = [cyl(0.20, 0.06, (1.05, -0.36, 0.44), DARK, verts=22, bevel=0.015), cyl(0.028, 0.40, (1.05, -0.36, 0.21), CHROME, verts=10), cyl(0.22, 0.03, (1.05, -0.36, 0.015), CHROME, verts=20)]
    a.part("Stool", o, col="box", made="metal")
    # a rack with lights that blink
    o = [bx(-2.62, -1.98, -1.84, -1.20, 0.0, 2.0, F("#2B3038", 0.5, 0.3), bevel=0.01)]
    for k in range(9):
        z = 0.14 + k * 0.20
        o.append(bx(-2.57, -2.03, -1.21, -1.185, z, z + 0.16, F("#3A414B", 0.5, 0.3)))
        for i in range(7):
            o.append(bx(-2.54 + i * 0.05, -2.515 + i * 0.05, -1.188, -1.178, z + 0.05, z + 0.075, B(("#54E07A", "#54E07A", "#FFC94A", "#4FB6FF")[(i * 3 + k) % 4], 2.5, "blink", ((i * 7 + k * 5) % 10) / 10.0)))
    a.part("Rack", o, col="box", made="metal")
    a.light(0.3, 0.2, 2.5, "#DDEBFF", 1.4, 6.5)
    a.save()


def op_plug():
    """What it's all plugged in with, pointing at -y (into the wall), and a good length of cable."""
    a = Arch("op_plug")
    o = [cyl(0.115, 0.05, (0, 0.025, 0), F("#F2EEE2", 0.4), rot=(R90, 0, 0), verts=28, bevel=0.008), cyl(0.10, 0.09, (0, 0.09, 0), F("#F2EEE2", 0.4), rot=(-R90, 0, 0), r2=0.045, verts=24)]
    for s in (-1, 1):
        o.append(cyl(0.014, 0.09, (s * 0.045, -0.045, 0), CHROME, rot=(R90, 0, 0), verts=12))
    o.append(tube([(0, 0.13, 0), (0, 0.24, -0.02), (0.05, 0.34, -0.14), (0.16, 0.36, -0.33), (0.34, 0.26, -0.44), (0.60, 0.16, -0.455), (1.0, 0.05, -0.46), (1.5, -0.05, -0.46)], 0.022, F("#F2EEE2", 0.5), "Lead", n=10))
    a.part("Plug", o, ghost=True, made="metal")
    a.save()


def op_tank():
    """One careful owner. Front towards +y; 3.7 m long, and rather proud of itself."""
    a = Arch("op_tank")
    OLV = F("#6E7B4A", 0.65)
    OL2 = F("#55613A", 0.7)
    TR = F("#2E2F31", 0.85)
    HUB = F("#8A9668", 0.55, 0.2)
    o = []
    # the hull
    hull = [(-1.75, 0.95), (-1.70, 0.46), (-1.35, 0.34), (1.30, 0.34), (1.78, 0.62), (1.72, 0.80), (1.05, 1.10), (-1.55, 1.10)]
    o.append(finish(prism(hull, "x", -0.78, 0.78, OLV, "Hull"), OLV, bevel=0.05, segments=3))
    for s in (-1, 1):
        x0, x1 = s * 0.80, s * 1.24
        lo, hi = min(x0, x1), max(x0, x1)
        # the track: a belt round five wheels
        belt, inn = [], []
        for cx, cz, r, a0, a1 in ((1.42, 0.52, 0.36, -60, 90), (-1.42, 0.52, 0.36, 90, 240)):
            for i in range(9):
                t = rad(a0 + (a1 - a0) * i / 8)
                belt.append((cx + math.cos(t) * r, cz + math.sin(t) * r))
                inn.append((cx + math.cos(t) * (r - 0.055), cz + math.sin(t) * (r - 0.055)))
        belt += [(-1.0, 0.0), (1.0, 0.0)]
        inn += [(-0.97, 0.055), (0.97, 0.055)]
        n = len(belt)
        v = [(x, y, z) for x in (lo, hi) for y, z in belt] + [(x, y, z) for x in (lo, hi) for y, z in inn]
        fc = []
        for i in range(n):
            j = (i + 1) % n
            fc += [(i, j, n + j, n + i), (2 * n + j, 2 * n + i, 3 * n + i, 3 * n + j), (j, i, 2 * n + i, 2 * n + j), (n + i, n + j, 3 * n + j, 3 * n + i)]
        o.append(raw(v, fc, TR, "Belt"))
        # the plates of it
        ln = 0.0
        loop = [Vector((0, y, z)) for y, z in belt]
        seg = [(loop[i], loop[(i + 1) % n]) for i in range(n)]
        total = sum((q - p).length for p, q in seg)
        k, step, due = 0, total / 46, 0.0
        for p, q in seg:
            L_ = (q - p).length
            while due < ln + L_:
                u = p + (q - p) * ((due - ln) / L_)
                d = (q - p).normalized()
                o.append(box((hi - lo + 0.03, 0.085, 0.03), ((lo + hi) / 2, u.y, u.z), TR, bevel=0.0, rot=(math.atan2(d.z, d.y), 0, 0)))
                due += step
            ln += L_
        for y, z, r in ((1.42, 0.52, 0.27), (-1.42, 0.52, 0.27), (-0.84, 0.30, 0.24), (-0.28, 0.30, 0.24), (0.28, 0.30, 0.24), (0.84, 0.30, 0.24)):
            o.append(cyl(r, hi - lo - 0.06, ((lo + hi) / 2, y, z), HUB, rot=(0, R90, 0), verts=24, bevel=0.015))
            o.append(cyl(r * 0.45, 0.05, (s * 1.225, y, z), OL2, rot=(0, R90, 0), verts=16, bevel=0.01))
            for i in range(5):
                t = math.tau * i / 5
                o.append(cyl(0.017, 0.03, (s * 1.215, y + math.cos(t) * r * 0.70, z + math.sin(t) * r * 0.70), OL2, rot=(0, R90, 0), verts=6))
        # the mudguard, with a dent
        o.append(finish(prism([(-1.86, 0.86), (-1.80, 0.95), (1.80, 0.95), (1.93, 0.78), (1.90, 0.76), (1.78, 0.91), (-1.78, 0.91)], "x", lo - 0.02, hi + 0.03, OLV, "Guard"), OLV))
        o += [cyl(0.085, 0.10, (s * 1.0, 1.66, 1.03), OL2, rot=(R90, 0, 0), verts=18, bevel=0.01), cyl(0.07, 0.012, (s * 1.0, 1.715, 1.03), G("#FFF1C8", 1.2), rot=(R90, 0, 0), verts=18), bx(s * 1.0 - 0.02, s * 1.0 + 0.02, 1.58, 1.64, 0.94, 1.03, OL2)]
    o += [bx(-0.55, 0.55, -1.84, -1.74, 0.52, 0.96, OL2, bevel=0.02), cyl(0.05, 0.30, (-0.62, -1.80, 0.98), TR, rot=(R90 * 0.8, 0, 0), verts=12), cyl(0.05, 0.30, (0.62, -1.80, 0.98), TR, rot=(R90 * 0.8, 0, 0), verts=12),
          torus(0.07, 0.016, (0.3, 1.80, 0.60), TR, rot=(R90, 0, 0)), torus(0.07, 0.016, (-0.3, 1.80, 0.60), TR, rot=(R90, 0, 0))]
    a.part("Hull", o, col=[(0, 0, 0.55, 2.5, 3.6, 1.1)], made="metal")
    # the turret: a pudding, with a gun that's a little too thick
    t = [spin([(0.0, 1.66), (0.30, 1.65), (0.56, 1.58), (0.70, 1.42), (0.74, 1.22), (0.72, 1.10), (0.0, 1.10)], OLV, name="Turret", axis="z", steps=40, smooth=50.0, at=(0, -0.20, 0)),
         cyl(0.16, 0.30, (0, 0.55, 1.36), OL2, rot=(R90, 0, 0), verts=24, bevel=0.02),
         tube([(0, 0.60, 1.36), (0, 1.00, 1.37), (0, 1.55, 1.385)], 0.095, OLV, "Gun", n=20),
         spin([(0.075, 1.50), (0.125, 1.50), (0.145, 1.56), (0.145, 1.70), (0.125, 1.76), (0.080, 1.76), (0.075, 1.72), (0.0, 1.72), (0.0, 1.52)], OL2, name="Muzzle", axis="y", steps=24, smooth=40.0, at=(0, 0, 1.385)),
         cyl(0.25, 0.10, (0.12, -0.36, 1.69), OL2, verts=26, bevel=0.02), cyl(0.20, 0.05, (0.12, -0.36, 1.755), OLV, verts=26, bevel=0.015), torus(0.05, 0.010, (0.12, -0.25, 1.79), TR, rot=(R90, 0, 0)),
         tube([(-0.44, -0.62, 1.50), (-0.46, -0.66, 2.10), (-0.52, -0.80, 2.60)], 0.008, TR, "Aerial", n=6), prism([(-0.54, 2.56), (-0.54, 2.38), (-0.84, 2.47)], "y", -0.80, -0.792, REDP, "Pennant")]
    for s in (-1, 1):
        t.append(star(0.20, (0, 0, 0), CREAMP, 0.012))
        t[-1].matrix_world = Matrix.Translation((s * 0.735, -0.20, 1.30)) @ Matrix.Rotation(-s * R90, 4, "Z")
        bpy.context.view_layer.objects.active = t[-1]
        t[-1].data.transform(t[-1].matrix_world)
        t[-1].matrix_world = Matrix.Identity(4)
    a.part("Turret", t, at=(0, -0.20, 1.10), col=[(0, -0.2, 1.38, 1.3, 1.3, 0.56)], made="metal", on="Hull")
    # FOR SALE
    o = [bx(-0.62, 0.62, 1.66, 1.70, 1.06, 1.66, CARD, bevel=0.004)] if False else []
    yb = -1.90
    o += [bx(-0.80, 0.80, yb - 0.02, yb + 0.02, 0.98, 1.72, CARD, bevel=0.004)]
    for s, z, size, m in (("FOR SALE", 1.53, 0.27, REDP), ("one careful owner", 1.28, 0.125, INK), ("(never in reverse)", 1.11, 0.10, INK)):
        o.append(words(s, (0, yb - 0.024, z), size, m, face=(0, -1), extrude=0.004))
    for sx in (-0.7, 0.7):
        o.append(box((0.22, 0.008, 0.06), (sx, yb - 0.026, 1.69), F("#C9CED4", 0.35), bevel=0.0, rot=(0, rad(38 if sx > 0 else -38), 0)))
    a.part("Sale", o, ghost=True, on="Hull", made="wood")
    a.save()


def op_pole():
    """The fire brigade's pole, lying along y at shoulder height (5.2 m), with the ring of floor it was screwed to."""
    a = Arch("op_pole")
    o = [tube([(0, -2.6, 0), (0, 2.6, 0)], 0.045, GOLDP, "Pole", n=18), sphere(0.055, (0, 2.6, 0), GOLDP, segs=14, rings=10), sphere(0.055, (0, -2.6, 0), GOLDP, segs=14, rings=10),
         cyl(0.16, 0.025, (0, -2.45, 0), GOLDP, rot=(R90, 0, 0), verts=26), cyl(0.085, 0.07, (0, -2.41, 0), GOLDP, rot=(R90, 0, 0), verts=20),
         ring(0.12, 0.42, -0.04, 0.04, PLANK, n=9, name="Floor")]
    o[-1].data.transform(Matrix.Translation((0, 1.9, 0.0)) @ Matrix.Rotation(R90, 4, "X"))
    a.part("Pole", o, ghost=True, made="metal")
    a.save()


def cap(at, tilt, seed):
    """A policeman's cap."""
    x, y, z = at
    o = [spin([(0.0, 0.085), (0.06, 0.085), (0.135, 0.075), (0.148, 0.055), (0.118, 0.022), (0.113, 0.0), (0.0, 0.0)], F("#22355A", 0.8), name="Cap", axis="z", steps=26, smooth=45.0),
         ring(0.1125, 0.1165, 0.002, 0.020, CHROME, n=26, name="Band")]
    v = []
    for i in range(9):
        t = rad(25 + 130 * i / 8)
        v += [(math.cos(t) * 0.108, math.sin(t) * 0.108, 0.004), (math.cos(t) * 0.165, math.sin(t) * 0.178, -0.022)]
    fc = [(2 * i, 2 * i + 1, 2 * i + 3, 2 * i + 2) for i in range(8)]
    o.append(raw(v, fc, INK, "Peak", out=False))
    o.append(raw([(p[0], p[1], p[2] - 0.003) for p in v], [f[::-1] for f in fc], INK, "Peak2", out=False))
    o.append(box((0.034, 0.010, 0.040), (0, 0.137, 0.050), GOLDP, bevel=0.004))
    rnd = random.Random(seed)
    M = Matrix.Translation((x, y, z)) @ Euler((tilt * rnd.uniform(-1, 1), tilt * rnd.uniform(-1, 1), rnd.random() * math.tau)).to_matrix().to_4x4()
    for q in o:
        q.data.transform(q.matrix_world)
        q.matrix_world = Matrix.Identity(4)
        q.data.transform(M)
    return o


def op_caps():
    """Where the police hand in their caps."""
    a = Arch("op_caps")
    o = []
    for s in (-1, 1):
        for k in range(3):
            z = 0.06 + k * 0.24
            o += [bx(-0.50, 0.50, s * 0.36 - 0.012, s * 0.36 + 0.012, z, z + 0.19, PLANK), bx(s * 0.50 - 0.012, s * 0.50 + 0.012, -0.345, 0.345, z, z + 0.19, PLANK)]
        for t in (-1, 1):
            o.append(bx(s * 0.47 - 0.025, s * 0.47 + 0.025, t * 0.33 - 0.025, t * 0.33 + 0.025, 0.0, 0.76, BOARD))
    o.append(bx(-0.48, 0.48, -0.34, 0.34, 0.03, 0.06, PLANK))
    o += [bx(-0.40, 0.40, 0.372, 0.392, 0.22, 0.62, CARD, bevel=0.003), words("CAPS HERE", (0, 0.394, 0.49), 0.13, REDP, extrude=0.004), words("keep the whistle", (0, 0.394, 0.33), 0.070, INK, extrude=0.003)]
    a.part("Crate", o, col=[(0, 0, 0.38, 1.02, 0.74, 0.76)], made="wood")
    rnd = random.Random(8)
    o = [bx(-0.47, 0.47, -0.33, 0.33, 0.50, 0.56, F("#22355A", 0.8))]
    k = 0
    for lay, (n, z) in enumerate(((11, 0.60), (8, 0.68), (4, 0.77), (1, 0.85))):
        for i in range(n):
            q = 1.0 - lay * 0.30
            o += cap((rnd.uniform(-0.34, 0.34) * q, rnd.uniform(-0.20, 0.20) * q, z + rnd.uniform(-0.02, 0.02)), 0.6, 20 + k)
            k += 1
    a.part("Caps", o, ghost=True, on="Crate", made="wood")
    a.save()


def op_cap():
    a = Arch("op_cap")
    a.part("Cap", cap((0, 0, 0), 0.0, 1), ghost=True, made="wood")
    a.save()


def op_plinth():
    """For a statue of somebody who pays for statues."""
    a = Arch("op_plinth")
    ST = T("stone", 1.8, "#EFE8D8", grime=0.3)
    MB = T("marble", 1.6, "#F6F2EA", rough=0.4, grime=0.2)
    o = [bx(-1.5, 1.5, -1.5, 1.5, 0.0, 0.18, ST, bevel=0.02), bx(-1.2, 1.2, -1.2, 1.2, 0.18, 0.36, ST, bevel=0.02), bx(-0.88, 0.88, -0.88, 0.88, 0.36, 1.66, MB, bevel=0.01), bx(-0.96, 0.96, -0.96, 0.96, 0.36, 0.52, ST, bevel=0.03), bx(-1.0, 1.0, -1.0, 1.0, 1.66, 1.84, ST, bevel=0.03)]
    o += [bx(-0.72, 0.72, 0.875, 0.905, 0.66, 1.52, GOLDP, bevel=0.01)]
    for s, z, size in (("ME", 1.26, 0.40), ("the cheapest mayor", 0.965, 0.098), ("money can buy", 0.82, 0.098)):
        o.append(words(s, (0, 0.907, z), size, INK, extrude=0.006))
    a.part("Plinth", o, col=[(0, 0, 0.18, 3.0, 3.0, 0.36), (0, 0, 1.1, 2.0, 2.0, 1.5)], made="stone")
    a.spot("me", 0, 0, 1.84)
    a.save()


def op_band():
    """Three instruments: a drum on a belt, a tuba, a triangle... as one lot, each round its own origin."""
    a = Arch("op_drum")
    o = [cyl(0.34, 0.26, (0, 0, 0), REDP, rot=(R90, 0, 0), verts=36), cyl(0.325, 0.28, (0, 0, 0), CREAMP, rot=(R90, 0, 0), verts=36)]
    for y in (-0.13, 0.13):
        o.append(torus(0.342, 0.014, (0, y, 0), GOLDP, rot=(R90, 0, 0)))
    o += [star(0.20, (0, 0.14, 0.02), NAVY, 0.006), tube([(0, -0.13, 0.34), (-0.10, -0.30, 0.55), (0.0, -0.42, 0.62), (0.10, -0.30, 0.55), (0, -0.13, 0.34)], 0.014, INK, "Strap", n=6)]
    a.part("Drum", o, ghost=True, made="wood")
    a.save()
    a = Arch("op_tuba")
    o = [tube([(0.0, 0.10, 0.10), (0.02, 0.06, 0.02), (0.10, 0.0, -0.10), (0.20, 0.0, -0.32)], 0.020, GOLDP, "Pipe", n=14), tube([(0.20, 0.0, -0.30), (0.17, 0.0, -0.44), (0.08, 0.0, -0.52), (-0.04, 0.0, -0.50), (-0.11, 0.0, -0.40), (-0.13, 0.0, -0.20), (-0.13, 0.0, 0.10)], 0.066, GOLDP, "Bow", n=20),
         spin([(0.078, 0.08), (0.090, 0.20), (0.125, 0.32), (0.20, 0.42), (0.30, 0.47), (0.31, 0.48), (0.30, 0.486), (0.195, 0.435), (0.115, 0.33), (0.08, 0.20), (0.0, 0.12)], GOLDP, name="Bell", axis="z", steps=36, smooth=50.0, at=(-0.13, 0, 0)),
         cyl(0.022, 0.03, (0.0, 0.125, 0.11), CHROME, rot=(R90, 0, 0), verts=14)]
    for i in range(3):
        o += [cyl(0.021, 0.16, (0.03 - i * 0.048, 0.01, -0.16), CHROME, verts=12), cyl(0.016, 0.03, (0.03 - i * 0.048, 0.01, -0.065), WHITE, verts=12)]
    a.part("Tuba", o, ghost=True, made="metal")
    a.save()


def op_reaper():
    """What's left of somebody who waited for a doctor: sitting, its seat (0.46 m) at the origin, looking at +y."""
    a = Arch("op_bones")
    BONE = F("#EFE7D2", 0.7)
    o = [sphere(0.115, (0, 0.03, 0.86), BONE, scale=(0.92, 1.05, 1.0), segs=24, rings=16), box((0.11, 0.10, 0.07), (0, 0.085, 0.765), BONE, bevel=0.02)]
    for s in (-1, 1):
        o.append(sphere(0.033, (s * 0.042, 0.122, 0.865), INK, scale=(1, 0.55, 1.05), segs=14, rings=10))
    o.append(prism([(-0.014, 0.815), (0.014, 0.815), (0.0, 0.842)], "y", 0.128, 0.146, INK, "Nose"))
    for i in range(6):
        o.append(bx(-0.040 + i * 0.0145, -0.030 + i * 0.0145, 0.130, 0.140, 0.755, 0.782, WHITE))
    for i in range(11):
        o.append(cyl(0.021, 0.030, (0, -0.045 + 0.010 * math.sin(i * 0.6), 0.10 + i * 0.068), BONE, verts=10, bevel=0.005))
    for i in range(5):
        z = 0.56 - i * 0.062
        r = (0.105, 0.128, 0.135, 0.128, 0.110)[i]
        o.append(tube([(math.sin(t) * r, -0.01 - math.cos(t) * r * 0.72, z - 0.02 * abs(math.sin(t / 2))) for t in [rad(d) for d in range(0, 361, 24)]][:-1], 0.010, BONE, "Rib%d" % i, n=6, closed=True))
    o += [box((0.25, 0.13, 0.06), (0, -0.02, 0.055), BONE, bevel=0.025), tube([(-0.17, 0, 0.62), (0, 0.035, 0.625), (0.17, 0, 0.62)], 0.013, BONE, "Collar", n=8)]
    for s in (-1, 1):
        o += [tube([(s * 0.17, 0.0, 0.61), (s * 0.205, -0.02, 0.36)], 0.015, BONE, "Up%d" % s, n=8), tube([(s * 0.205, -0.02, 0.36), (s * 0.13, 0.20, 0.16)], 0.013, BONE, "Lo%d" % s, n=8), sphere(0.024, (s * 0.205, -0.02, 0.36), BONE, segs=10, rings=8),
              box((0.055, 0.085, 0.018), (s * 0.12, 0.25, 0.145), BONE, bevel=0.007), tube([(s * 0.085, 0.0, 0.065), (s * 0.095, 0.40, 0.055)], 0.021, BONE, "Th%d" % s, n=8), sphere(0.034, (s * 0.095, 0.41, 0.045), BONE, segs=12, rings=8),
              tube([(s * 0.095, 0.41, 0.04), (s * 0.095, 0.37, -0.40)], 0.017, BONE, "Sh%d" % s, n=8), box((0.065, 0.19, 0.035), (s * 0.095, 0.43, -0.435), BONE, bevel=0.012)]
    # a number: his turn is soon
    o += [bx(-0.075, 0.075, 0.262, 0.266, 0.20, 0.30, PAPER), words("No. 2", (0, 0.268, 0.25), 0.045, REDP, extrude=0.002)]
    a.part("Bones", o, ghost=True, made="wood")
    a.save()


ALL = {"op_stage": op_stage, "op_phone_r": op_phone_r, "op_phone_c": op_phone_c, "op_phone_t": op_phone_t, "op_phone_k": op_phone_k, "op_room": op_room, "op_it": op_it, "op_plug": op_plug, "op_tank": op_tank,
       "op_pole": op_pole, "op_caps": op_caps, "op_cap": op_cap, "op_plinth": op_plinth, "op_band": op_band, "op_bones": op_reaper}

if __name__ == "__main__":
    main(ALL)
