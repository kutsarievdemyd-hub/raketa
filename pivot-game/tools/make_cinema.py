"""THE BIG LIFT, the drive-in cinema on the lawn west of the city: the screen, the hut with the projector and the
popcorn, what one drives in under, the posts with the loudspeakers (see arch_kit.py, and make_hills.py for how the
spots' names are read). What's shown there: film/film.gd. Where all of it stands: godot/scripts/cinema.gd.

    cd pivot-game/tools; ONLY=dc_screen blender -b --python make_cinema.py
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from arch_kit import *  # noqa: E402,F401,F403
from make_country import (CHROME, CONC, DARK, INK, STEEL, WHITE, YEL)  # noqa: E402,F401
from make_hills import BLACK, PAVE, WARM, Villa, along  # noqa: E402,F401
from make_shore import BLUE, RED, SUN, TEAL  # noqa: E402,F401

SHEET = F("#E9E7E0", 0.9)
CREAM = T("siding", 2.2, "#F3ECD9", grime=0.35)
W2, Z0, Z1 = 8.0, 3.3, 12.3         # the picture: half as wide as it is, its foot, its top


def dc_screen():
    """Sixteen metres by nine. Its front (+y) is what one looks at; off its back the ships know where they are."""
    a = Arch("dc_screen")
    legs = []
    for i, x in enumerate((-7.2, -3.6, 0.0, 3.6, 7.2)):
        o = [bx(x - 0.45, x + 0.45, -0.75, 0.05, 0.0, 0.3, CONC), bx(x - 0.45, x + 0.45, -4.2, -3.4, 0.0, 0.3, CONC),
             bx(x - 0.12, x + 0.12, -0.52, -0.26, 0.2, Z1 + 0.1, STEEL), beam((x, -3.8, 0.3), (x, -0.42, Z1 - 1.2), 0.1, STEEL)]
        for z in (2.0, 4.4, 6.8, 9.2):
            y = -3.8 + 3.38 * (z - 0.3) / (Z1 - 1.5)
            o += [beam((x, -0.4, z), (x, y, z), 0.05, STEEL), beam((x, y, z), (x, -0.4, z + 1.7), 0.05, STEEL)]
        a.part("Leg%d" % i, o, col=[(x, -0.39, Z1 / 2, 0.3, 0.34, Z1), (x, -2.2, 3.2, 0.24, 0.24, 7.4, (math.atan2(-3.38, Z1 - 1.5), 0, 0))], made="metal", spec=["topple", 6.5, 420])
        legs.append("Leg%d" % i)
    for z0, z1, y in ((3.4, 3.52, -0.2), (7.74, 7.86, -0.2), (12.1, 12.22, -0.2)):
        a.part("Rail%d" % int(z0), [bx(-W2 - 0.1, W2 + 0.1, y - 0.07, y + 0.07, z0, z1, STEEL)], made="metal", on=legs, ghost=True)
    # eight sheets, and round them a black edge
    k = 0
    for r in range(2):
        for c in range(4):
            x0, z0 = -W2 + c * 4.0, Z0 + r * 4.5
            o = [bx(x0 + 0.01, x0 + 3.99, -0.12, 0.06, z0 + 0.01, z0 + 4.49, SHEET)]
            a.part("Sheet%d" % k, o, col=[(x0 + 2.0, -0.03, z0 + 2.25, 4.0, 0.2, 4.5)], made="wood", on=legs, spec=["burst", 3.5, 110, [3, 1, 3]])
            k += 1
    for n, r in (("Top", (-W2 - 0.4, W2 + 0.4, Z1, Z1 + 0.4)), ("Foot", (-W2 - 0.4, W2 + 0.4, Z0 - 0.4, Z0)), ("SideL", (-W2 - 0.4, -W2, Z0, Z1)), ("SideR", (W2, W2 + 0.4, Z0, Z1))):
        a.part(n, [bx(r[0], r[1], -0.16, 0.14, r[2], r[3], BLACK)], col=[((r[0] + r[1]) / 2, -0.01, (r[2] + r[3]) / 2, r[1] - r[0], 0.3, r[3] - r[2])], made="wood", on=legs, spec=["burst", 3.5, 60, [6, 1, 1] if r[1] - r[0] > 2 else [1, 1, 4]])
    # what's below it: the rules of the house
    for i in range(4):
        x0 = -W2 - 0.4 + i * 4.2
        o = [bx(x0 + 0.02, x0 + 4.18, -0.1, 0.02, 0.35, Z0 - 0.42, BLUE), bx(x0 + 0.02, x0 + 4.18, -0.1, 0.06, 0.25, 0.4, WHITE)]
        big, small = (("NO TALKING.", "(IT'S A SILENT FILM)"), ("NO HONKING.", "(HE CAN'T HEAR YOU)"), ("NO REVERSING.", "(YOU KNOW WHO YOU ARE)"), ("NO SPOILERS.", "(IT'S THE DOOR)"))[3 - i]
        o += [words(big, (x0 + 2.1, 0.025, 2.0), 0.52, WHITE), words(small, (x0 + 2.1, 0.025, 1.35), 0.28, SUN)]
        a.part("Rule%d" % i, o, col=[(x0 + 2.1, -0.04, 1.6, 4.2, 0.16, 2.6)], made="wood", on=legs, spec=["burst", 3.0, 60, [4, 1, 2]])
    # the back
    for i, (s, z, h) in enumerate((("THE BIG LIFT", 9.4, 2.1), ("DRIVE-IN. TOP FLOOR: THE STARS.", 6.6, 0.85))):
        a.part("Back%d" % i, [bx(-W2, W2, -0.62, -0.54, z - h * 0.72, z + h * 0.72, RED if i == 0 else BLUE), words(s, (0, -0.63, z), h, WHITE, face=(0, -1))], made="wood", on=legs, ghost=True)
    a.light(0, 5.0, 7.0, "#EDE6D2", 2.2, 30.0, night=True)
    # (the picture goes here: its middle)
    a.spot("film", 0.0, 0.075, (Z0 + Z1) / 2)
    a.save()


def dc_booth():
    """The hut in the middle: the projector looks out over the cars (+y), the hatches below it sell what's crunchy."""
    v = Villa("dc_booth", CREAM, F("#B5322A", 0.6), inner=T("plaster", 2.4, "#EAE2D0"), thick=0.22)
    Z, H = 0.14, 3.9
    r = (-5.6, 5.6, -3.0, 3.0)
    DEEP_ = F("#7A1F1B", 0.6)
    v.base((-5.7, 5.7, -3.1, 3.1), Z, T("checker", 1.6, "#D9D4C8"), front=())
    g = v.walls("G", r, Z, H, [("f", -4.9, -1.9, 1.02, 2.35, "o"), ("f", 1.9, 4.9, 1.02, 2.35, "o"), ("f", -0.75, 0.75, 2.75, 3.3, "o"), ("b", -4.4, -3.2, 0.0, 2.2, "d"), ("b", 0.4, 3.0, 0.9, 2.2, "w", 2, 1), ("l", -1.0, 1.0, 0.9, 2.2, "w", 2, 1), ("r", -1.0, 1.0, 0.9, 2.2, "w", 2, 1)])
    rf = v.slab("Roof", (-6.0, 6.0, -3.4, 4.3), Z + H, Z + H + 0.2, T("concrete", 3.0, "#A9A69E"), under=v.inner, on=g, edge=DEEP_)
    zr = Z + H + 0.2
    # sills to lean on, stripes over them
    for k, s in enumerate((-1, 1)):
        x = s * 3.4
        v.part("Sill%d" % k, [bx(x - 1.7, x + 1.7, 2.7, 3.4, Z + 0.96, Z + 1.03, CHROME)], col=[(x, 3.1, Z + 0.99, 3.4, 0.7, 0.1)], made="metal", on=g, spec=["fall", 3.0, 25])
        o = []
        n = 11
        for i in range(n):
            x0 = x - 1.85 + 3.7 * i / n
            m = RED if i % 2 == 0 else WHITE
            o.append(raw([(x0, 2.98, Z + 2.72), (x0 + 3.7 / n, 2.98, Z + 2.72), (x0 + 3.7 / n, 4.1, Z + 2.38), (x0, 4.1, Z + 2.38), (x0 + 3.7 / n, 4.1, Z + 2.16), (x0, 4.1, Z + 2.16),
                          (x0, 2.98, Z + 2.68), (x0 + 3.7 / n, 2.98, Z + 2.68), (x0 + 3.7 / n, 4.07, Z + 2.34), (x0, 4.07, Z + 2.34)], [(3, 2, 1, 0), (5, 4, 2, 3), (6, 7, 8, 9)], m, "Stripe"))
        v.part("Awning%d" % k, o, col=[(x, 3.55, Z + 2.55, 3.7, 1.1, 0.08, (-0.29, 0, 0))], made="wood", on=g, spec=["fall", 2.5, 18])
        v.part("Menu%d" % k, [bx(x - 1.5, x + 1.5, 2.93, 3.02, Z + 2.78, Z + 3.34, DEEP_), words(("POPCORN: S, L, SOFA", "DRINKS: FLAT, FLATTER")[k], (x, 3.03, Z + 3.06), 0.24, WHITE)], made="wood", on=g, ghost=True)
    # the letters on the roof's edge, and the pride of the house
    big = L("#FFC93C", 2.4, "#F2B51F")
    v.part("Word", [letters("SNACKS", (-2.9, 4.1, zr + 0.62), 1.25, big, extrude=0.07)] + [bx(-5.5, -0.3, 4.02, 4.08, zr + 0.22, zr + 0.30, STEEL)] + [bx(x - 0.03, x + 0.03, 4.02, 4.08, zr, zr + 1.1, STEEL) for x in (-5.2, -2.9, -0.6)], col=[(-2.9, 4.08, zr + 0.6, 5.2, 0.2, 1.1)], made="metal", on=rf, spec=["topple", 3.0, 40])
    n, o = 20, []
    zb, zt, rb, rt = zr + 0.02, zr + 2.5, 0.95, 1.45
    cx, cy = 3.2, 1.2
    for i in range(n):
        # (slices of a cake: each of them whole, so that nothing's missing from afar)
        t0, t1 = 2 * math.pi * i / n, 2 * math.pi * (i + 1) / n
        p = [(cx + q * math.cos(t), cy + q * math.sin(t), z) for q, z, t in ((0, zb, 0), (rb, zb, t0), (rb, zb, t1), (0, zt, 0), (rt, zt, t0), (rt, zt, t1))]
        o.append(raw(p, [(0, 2, 1), (3, 4, 5), (1, 2, 5, 4), (0, 1, 4, 3), (2, 0, 3, 5)], RED if i % 2 else WHITE, "Side"))
    o += [cyl(rt - 0.02, 0.05, (cx, cy, zt - 0.12), SUN, verts=20)]
    for i in range(46):
        t = i * 2.39996
        d = 1.28 * math.sqrt((i + 0.5) / 46)
        q = 0.30 + 0.09 * math.sin(i * 5.3)
        o.append(sphere(q, (cx + d * math.cos(t), cy + d * math.sin(t), zt + 0.05 + 0.75 * (1.0 - (d / 1.3) ** 2) + 0.07 * math.sin(i * 2.7)), [F("#FFF4D2", 0.8), F("#FFE9AE", 0.8), F("#F7D98A", 0.8)][i % 3], scale=(1.0, 0.9, 0.85), segs=7, rings=5))
    v.part("Bucket", o + [cyl(0.62, 0.12, (cx, cy + 1.24, zr + 1.36), WHITE, rot=(R90 + 0.2, 0, 0), verts=24), cyl(0.56, 0.12, (cx, cy + 1.25, zr + 1.36), BLUE, rot=(R90 + 0.2, 0, 0), verts=24), words("POP", (cx, cy + 1.37, zr + 1.36), 0.5, WHITE)], col=[(cx, cy, zr + 1.25, 2.0, 2.0, 2.5), (cx, cy, zr + 2.9, 2.0, 2.0, 0.8)], made="wood", on=rf, spec=["shove", 3.0, 160])
    # inside: who sells, the machine, and upstairs of it the projector on its shelf
    WD = T("wood", 1.4, "#B98A5A", grime=0.3)
    v.part("Shelf", [bx(-1.3, 1.3, 0.2, 2.6, Z + 2.2, Z + 2.28, WD), bx(-1.25, -1.17, 0.3, 0.38, Z, Z + 2.2, WD), bx(1.17, 1.25, 0.3, 0.38, Z, Z + 2.2, WD), bx(-1.25, -1.17, 2.4, 2.48, Z, Z + 2.2, WD), bx(1.17, 1.25, 2.4, 2.48, Z, Z + 2.2, WD)], col=[(0, 1.4, Z + 2.24, 2.6, 2.4, 0.1)], made="wood", spec=["fall", 3.0, 60])
    o = [bx(-0.28, 0.28, 0.9, 1.75, Z + 2.55, Z + 3.1, BLACK), cyl(0.12, 0.3, (0, 1.9, Z + 2.92), CHROME, rot=(R90, 0, 0), verts=14), cyl(0.09, 0.02, (0, 2.06, Z + 2.92), L("#FFF2D0", 5.0, "#FFF6DD"), rot=(R90, 0, 0), verts=14)]
    for y, z in ((0.95, 3.38), (1.6, 3.38)):
        o += [cyl(0.29, 0.05, (0.0, y, Z + z), CHROME, rot=(0, R90, 0), verts=18), cyl(0.2, 0.07, (0.0, y, Z + z), BLACK, rot=(0, R90, 0), verts=14)]
    v.part("Projector", o + [bx(-0.2, 0.2, 1.0, 1.6, Z + 2.28, Z + 2.55, STEEL)], col=[(0, 1.4, Z + 2.9, 0.6, 1.0, 1.2)], made="metal", on=["Shelf"], spec=["fall", 2.5, 40])
    v.put("p:popcorn", -4.6, 1.9, Z, (0, 1))
    v.put("p:drinks_fridge", 4.9, 0.2, Z, (-1, 0))
    v.put("p:fridge", -4.9, -1.9, Z, (1, 0))
    v.put("p:goods_shelf", 2.2, -2.5, Z)
    v.put("p:coffee_machine", 2.0, 2.9, Z + 1.03)
    v.put("who:ped_student|ped_punk:till", -2.9, 2.2, Z, (0, 1))
    v.put("who:ped_clerk|ped_barista:till|phone2", 3.6, 2.2, Z, (0, 1))
    v.put("who:ped_grandpa:cross", -0.2, -0.8, Z, (0.3, 1))
    for x in (-3.2, 3.2):
        v.lamp(x, 0.8, Z + H, 0.45, rf, r=0.26, energy=1.3)
    v.light(-3.4, 4.6, Z + 2.2, "#FFD79A", 1.2, 8.0, night=True)
    v.light(3.4, 4.6, Z + 2.2, "#FFD79A", 1.2, 8.0, night=True)
    v.save()


def dc_gate():
    """What one drives past to get in: the lit board on its two legs, and the hut of whoever tears the tickets."""
    a = Arch("dc_gate")
    legs = []
    for i, x in enumerate((-3.4, 3.4)):
        a.part("Leg%d" % i, [bx(x - 0.3, x + 0.3, -0.3, 0.3, 0.0, 0.5, CONC), bx(x - 0.16, x + 0.16, -0.16, 0.16, 0.4, 3.2, F("#B5322A", 0.5))], col=[(x, 0, 1.6, 0.42, 0.42, 3.2)], made="metal", spec=["topple", 5.5, 260])
        legs.append("Leg%d" % i)
    z0, z1 = 3.3, 6.0
    o = [bx(-4.3, 4.3, -0.32, 0.32, z0 - 0.14, z1 + 0.14, F("#B5322A", 0.5))]
    for s in (1, -1):
        y = 0.335 * s
        o += [bx(-4.1, 4.1, min(y, y - 0.02 * s), max(y, y - 0.02 * s), z0, z1, F("#F7F1E2", 0.6))]
        for k, (t, h) in enumerate((("TONIGHT: THE COUCH", 0.62), ("1 DOOR.  2 MOVERS.  0 STARS.", 0.44), ("CARS $5.  COUCHES FREE.", 0.44))):
            o.append(words(t, (0, y + 0.012 * s, z1 - 0.48 - k * 0.86), h, BLACK, face=(0, s)))
            if k:
                o.append(bx(-4.0, 4.0, min(y + 0.004 * s, y + 0.012 * s), max(y + 0.004 * s, y + 0.012 * s), z1 - 0.06 - k * 0.86, z1 - 0.03 - k * 0.86, STEEL))
    a.part("Board", o, col=[(0, 0, (z0 + z1) / 2, 8.6, 0.66, z1 - z0 + 0.3)], made="metal", on=legs, spec=["fall", 4.5, 320])
    # its name in light, over it an arrow of bulbs that run
    o = [bx(-4.3, 4.3, -0.1, 0.1, z1 + 0.14, z1 + 1.95, F("#23405E", 0.5))]
    for s in (1, -1):
        o.append(letters("THE BIG LIFT", (0, 0.11 * s, z1 + 1.05), 1.35, L("#FFC93C", 3.0, "#FFD76A"), face=(0, s), extrude=0.03))
    a.part("Name", o, col=[(0, 0, z1 + 1.05, 8.6, 0.3, 1.8)], made="metal", on=["Board"], spec=["fall", 4.0, 160])
    pts = []
    for i in range(19):
        pts.append((-4.3 + 8.6 * i / 18, z1 + 1.98))
    for i in range(1, 9):
        pts += [(-4.33, z1 + 1.95 - i * 0.55), (4.33, z1 + 1.95 - i * 0.55)]
    for w in range(3):
        m = B("#FFE7A8", 3.2, "blink", w / 3.0)
        o = [sphere(0.075, (x, 0.0, z), m, segs=8, rings=6) for i, (x, z) in enumerate(pts) if i % 3 == w]
        a.part("Bulbs%d" % w, o, made="glass", on=["Board"], ghost=True)
    a.light(0, 1.6, z0 - 0.4, "#FFE0A8", 1.4, 12.0, night=True)
    # the hut
    hx = 6.6
    o, c = [], []
    skin, rim = T("siding", 2.0, "#F3ECD9", grime=0.35), F("#B5322A", 0.6)
    for x0, x1, y0, y1, q0, q1 in ((hx - 1.1, hx + 1.1, 0.95, 1.05, 0.1, 1.05), (hx - 1.1, hx + 1.1, 0.95, 1.05, 2.1, 2.6), (hx - 1.1, hx - 0.9, 0.95, 1.05, 1.05, 2.1), (hx + 0.9, hx + 1.1, 0.95, 1.05, 1.05, 2.1),
                                   (hx - 1.1, hx - 1.0, -0.95, 0.95, 0.1, 1.05), (hx - 1.1, hx - 1.0, -0.95, 0.95, 2.1, 2.6), (hx - 1.1, hx - 1.0, -0.95, -0.6, 1.05, 2.1), (hx - 1.1, hx - 1.0, 0.6, 0.95, 1.05, 2.1),
                                   (hx + 1.0, hx + 1.1, -0.95, 0.95, 0.1, 2.6), (hx - 1.1, hx + 0.1, -1.05, -0.95, 0.1, 2.6), (hx + 0.1, hx + 1.1, -1.05, -0.95, 2.2, 2.6)):
        o.append(bx(x0, x1, y0, y1, q0, q1, skin))
        c.append(((x0 + x1) / 2, (y0 + y1) / 2, (q0 + q1) / 2, x1 - x0, y1 - y0, q1 - q0))
    o += [bx(hx - 1.15, hx + 1.15, -1.1, 1.1, 0.0, 0.1, CONC), bx(hx - 1.3, hx - 1.0, -0.7, 0.7, 1.02, 1.08, CHROME), bx(hx - 1.0, hx + 1.0, 1.04, 1.3, 1.02, 1.08, CHROME), words("TICKETS", (hx, 1.055, 2.36), 0.34, F("#B5322A", 0.6)),
          words("NOT MY FAULT", (hx, 1.055, 0.6), 0.2, INK)]
    c.append((hx, 0, 0.05, 2.3, 2.2, 0.1))
    a.part("Hut", o, col=c, made="wood", spec=["burst", 3.5, 220, [2, 2, 2]])
    a.part("Lid", [bx(hx - 1.4, hx + 1.4, -1.35, 1.35, 2.6, 2.74, rim), bx(hx - 1.2, hx + 1.2, -1.15, 1.15, 2.74, 2.84, WHITE)], col=[(hx, 0, 2.7, 2.8, 2.7, 0.2)], made="wood", on=["Hut"], spec=["burst", 3.0, 60, [2, 2, 1]])
    a.spot("who:ped_grandpa|ped_teacher:till", hx - 0.1, 0.1, 0.1, face=(-1, 0))
    a.save()


def dc_post():
    """A post between two cars, with a loudspeaker for each of them (hooks and all)."""
    a = Arch("dc_post")
    GREY = F("#8D949C", 0.5, 0.5)
    o = [cyl(0.05, 1.15, (0, 0, 0.575), RED, verts=10), cyl(0.16, 0.08, (0, 0, 0.04), CONC, verts=12), bx(-0.24, 0.24, -0.03, 0.03, 1.1, 1.16, STEEL)]
    for s in (-1, 1):
        o += [bx(s * 0.24 - 0.11, s * 0.24 + 0.11, -0.07, 0.07, 0.86, 1.2, GREY), sphere(0.112, (s * 0.24, 0, 1.2), GREY, scale=(0.98, 0.62, 0.5), segs=10, rings=6)]
        for y in (-0.074, 0.074):
            o += [bx(s * 0.24 - 0.075, s * 0.24 + 0.075, min(y, y * 0.96), max(y, y * 0.96), z, z + 0.012, BLACK) for z in (0.96, 0.99, 1.02, 1.05, 1.08, 1.11)]
        o.append(cyl(0.02, 0.02, (s * 0.24, 0.078, 0.9), SUN, rot=(R90, 0, 0), verts=8))
    a.part("Post", o, col=[(0, 0, 0.62, 0.5, 0.2, 1.24)], made="metal", spec=["topple", 1.5, 14])
    a.save()


ALL = {"dc_screen": dc_screen, "dc_booth": dc_booth, "dc_gate": dc_gate, "dc_post": dc_post}

if __name__ == "__main__":
    main(ALL)
