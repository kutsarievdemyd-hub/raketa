"""What stands round the city's new shores and hills: the golf club, the beach with its pier, the yacht harbour, a
ship that took a wrong turn, a fort... (see arch_kit.py, and make_hills.py for how the spots' names are read)

    cd pivot-game/tools; ONLY=hc_club blender -b --python make_shore.py
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from arch_kit import *  # noqa: E402,F401,F403
from make_country import (CHROME, CONC, DARK, INK, STEEL, STONE, WHITE, YEL)  # noqa: E402,F401
from make_park import place, slope, steps  # noqa: E402
from make_police import PAPER, flat  # noqa: E402
from make_depot import free, plate  # noqa: E402
from make_hills import (BLACK, CONC as _C, OAK, PAVE, PLAS, STEELW, TILE, WARM, WATER, Villa, _inner, _slope_y, along, gabled, rug)  # noqa: E402,F401

DECKB = T("planks", 2.4, "#C2A078", rough=0.8, grime=0.5)
GREYB = T("planks", 2.4, "#B7AFA2", rough=0.9, grime=0.6)
RED, BLUE, TEAL, PINK, SUN = F("#D7263D", 0.5), F("#2E6FD8", 0.5), F("#2AA79B", 0.5), F("#F2799B", 0.5), F("#FFC93C", 0.5)


def hc_club():
    """THE CRUSTY COUNTRY CLUB. Veranda, trophies, a rule for everything."""
    v = Villa("hc_club", T("siding", 2.4, "#F4F1E6", grime=0.25), WHITE, thick=0.26)
    GRN = T("shingles", 1.4, "#46705A", grime=0.4)
    Z, H = 0.45, 3.3
    r = (-13.0, 9.0, -5.0, 4.0)
    v.base((-13.2, 9.2, -5.2, 7.4), Z, DECKB, front=[(-3.4, -0.6, 7.4, 1)])
    g = v.walls("G", r, Z, H, [("f", -2.8, -1.2, 0.0, 2.4, "d"), ("f", -11.8, -8.6, 0.5, 2.4, "w", 3, 1), ("f", -7.4, -4.2, 0.5, 2.4, "w", 3, 1), ("f", 0.6, 3.4, 0.5, 2.4, "w", 2, 1), ("f", 5.0, 7.8, 0.5, 2.4, "w", 2, 1), ("b", -11.0, -8.0, 0.8, 2.3, "w", 3, 1), ("b", -4.0, -2.6, 0.0, 2.4, "d"), ("b", 2.0, 4.6, 0.8, 2.3, "w", 2, 1), ("l", -2.0, 1.0, 0.8, 2.3, "w", 2, 1), ("r", -2.0, 1.0, 0.8, 2.3, "w", 2, 1)])
    roof = v.hip("Roof", (-13.0, 9.0, -5.0, 7.0), Z + H, 3.0, 0.7, GRN, g, trim=WHITE)
    # the veranda's posts and rail
    xs = [-12.8, -9.4, -6.2, -3.6, -0.4, 2.8, 5.8, 8.8]
    for i, x in enumerate(xs):
        v.part("Post%d" % i, [bx(x - 0.09, x + 0.09, 6.75, 6.93, Z, Z + H, WHITE), bx(x - 0.15, x + 0.15, 6.69, 6.99, Z, Z + 0.3, WHITE), bx(x - 0.15, x + 0.15, 6.69, 6.99, Z + H - 0.24, Z + H, WHITE)], col=[(x, 6.84, Z + H / 2, 0.2, 0.2, H)], made="wood", spec=["burst", 3.0, 40, [1, 1, 4]])
    for a, b in zip(xs, xs[1:]):
        if a != -3.6:
            v.rail([(a + 0.1, 6.84), (b - 0.1, 6.84)], Z, WHITE, None, h=0.9, close=0.22)
    # a clock nobody's allowed to be late by, a cupola to keep it dry
    zc = Z + H + 2.3
    v.part("Cupola", [bx(-3.0, -1.0, 0.0, 2.0, zc - 0.6, zc + 1.5, WHITE), raw([(-3.3, -0.3, zc + 1.5), (-0.7, -0.3, zc + 1.5), (-0.7, 2.3, zc + 1.5), (-3.3, 2.3, zc + 1.5), (-2.0, 1.0, zc + 3.0)], [(0, 3, 2, 1), (0, 1, 4), (1, 2, 4), (2, 3, 4), (3, 0, 4)], GRN, "Hat"), cyl(0.62, 0.05, (-2.0, 2.02, zc + 0.65), PAPER, rot=(R90, 0, 0), verts=28), torus(0.62, 0.05, (-2.0, 2.03, zc + 0.65), BLACK, rot=(R90, 0, 0)), beam((-2.0, 2.06, zc + 0.65), (-2.0, 2.06, zc + 1.1), 0.05, BLACK), beam((-2.0, 2.06, zc + 0.65), (-2.3, 2.06, zc + 0.8), 0.06, BLACK), cyl(0.04, 1.0, (-2.0, 1.0, zc + 3.4), CHROME, verts=8), sphere(0.13, (-2.0, 1.0, zc + 3.95), WHITE, segs=12, rings=8)], col=[(-2.0, 1.0, zc + 0.8, 2.0, 2.0, 3.0)], made="wood", on=[roof], spec=["burst", 4.0, 350, [2, 2, 3]])
    v.part("Name", [box((7.6, 0.1, 1.0), (-2.0, 7.72, Z + H + 0.42), F("#2C5A44", 0.5), bevel=0.03), letters("THE CRUSTY COUNTRY CLUB", (-2.0, 7.78, Z + H + 0.5), 0.5, L("#FFE9B8", 1.4, "#FFF3D2"), extrude=0.02), words("EST. LAST YEAR   -   NO DENIM, NO DOGS, NO MOVERS", (-2.0, 7.78, Z + H + 0.13), 0.2, WHITE)], col=[(-2.0, 7.72, Z + H + 0.42, 7.6, 0.14, 1.0)], made="wood", on=[roof], spec=["fall", 3.0, 60])
    # inside: a bar, a room to be quiet in, a shop for trousers
    v.part("WallA", *_inner(v, "y", -4.4, -4.7, 3.7, Z, H, [(1.4, 2.8)]), made="wood", spec=["burst", 3.5, 300, [1, 4, 2]])
    v.part("WallB", *_inner(v, "y", 0.2, -4.7, 3.7, Z, H, [(1.4, 2.8)]), made="wood", spec=["burst", 3.5, 300, [1, 4, 2]])
    WD = T("wood", 1.4, "#7A4E34", grime=0.3)
    v.part("Bar", [bx(-10.6, -6.2, -2.2, -1.6, Z, Z + 1.05, WD), bx(-10.7, -6.1, -2.3, -1.45, Z + 1.05, Z + 1.12, BLACK), bx(-10.8, -6.0, -4.72, -4.4, Z + 0.9, Z + 2.5, WD)] + [bx(-10.7, -6.1, -4.68, -4.3, Z + 1.0 + k * 0.5, Z + 1.04 + k * 0.5, OAK) for k in range(3)] + [cyl(0.045, 0.28, (-10.4 + i * 0.29, -4.5, Z + 1.18 + 0.5 * (i % 3)), [F("#3E7A4A", 0.15), F("#A8632E", 0.15), F("#C8302C", 0.2), F("#E8D48A", 0.15)][i % 4], verts=8) for i in range(15)], col=[(-8.4, -1.9, Z + 0.55, 4.5, 0.8, 1.12), (-8.4, -4.5, Z + 1.7, 4.8, 0.4, 1.7)], made="wood", spec=["burst", 3.0, 260, [4, 1, 2]])
    v.put("who:ped_barista|ped_waiter:till|tray", -8.4, -3.2, Z, (0, 1))
    for x in (-10.0, -8.6, -7.2):
        v.put("p:stool", x, -0.9, Z, (0, -1))
    for x, y in ((-10.8, 1.8), (-7.0, 2.0)):
        v.put("p:cafe_table", x, y, Z)
        v.put("p:cafe_chair", x - 0.9, y, Z, (1, 0))
        v.put("p:cafe_chair", x + 0.9, y, Z, (-1, 0))
    v.put("who:ped_mayor|ped_business:coffee", -9.0, 0.6, Z, (0.3, 1))
    v.put("p:trophy", -2.1, -4.4, Z)
    v.put("p:grandfather_clock", -0.3, -1.4, Z, (-1, 0))
    v.put("p:armchair", -3.6, -3.0, Z, (1, 0.4))
    v.put("p:armchair", -0.6, -3.4, Z, (-1, 0.4))
    v.put("p:display_case", -4.0, 0.0, Z, (1, 0))
    v.put("p:shop_counter", 6.8, -2.4, Z, (-1, 0))
    v.put("p:clothes_rack", 2.0, -3.8, Z, (0, 1))
    v.put("p:clothes_rack", 4.4, -3.8, Z, (0, 1))
    v.put("p:mannequin", 1.4, 3.0, Z, (0, 1))
    v.put("p:umbrella_stand", 4.2, 3.0, Z)
    v.put("who:ped_clerk|ped_steward:till", 7.8, -2.4, Z, (-1, 0))
    v.put("sit:ped_grandpa|ped_mayor:slouch|coffee:0.48", -11.0, 5.4, Z, (0, 1))
    v.part("Seat", [bx(-11.3, -10.7, 5.0, 5.6, Z + 0.4, Z + 0.46, WHITE), bx(-11.3, -10.7, 4.94, 5.0, Z + 0.4, Z + 1.1, WHITE)] + [bx(-11.0 + p - 0.03, -11.0 + p + 0.03, 5.3 + q - 0.03, 5.3 + q + 0.03, Z, Z + 0.4, WHITE) for p in (-0.26, 0.26) for q in (-0.26, 0.26)], col=[(-11.0, 5.3, Z + 0.24, 0.6, 0.6, 0.46)], made="wood", spec=["shove", 2.0, 10])
    v.put("p:bench", 4.4, 5.0, Z, (0, 1))
    for x in (-8.4, -2.0, 4.6):
        v.lamp(x, -0.6, Z + H, 0.6, [roof], r=0.28, energy=1.2)
    for x in (-8.0, 4.0):
        v.light(x, 5.6, Z + 2.8, "#FFE2B0", 0.9, 8.0, night=True)
    v.garden_wall([(-14.8, 9.6), (14.8, 9.6)], 0.5, STONE, WHITE, gaps=[("x", -3.8, -0.2), ("x", 10.0, 14.2)])
    v.paths([(-3.4, -0.6, 8.3, 9.6)], PAVE)
    v.save()


def hc_flag():
    """A hole, its flag, and the ball that isn't in it."""
    v = Villa("hc_flag", STONE)
    v.part("Hole", [cyl(0.09, 0.02, (0, 0, 0.012), BLACK, verts=16), sphere(0.045, (0.55, 0.3, 0.05), WHITE, segs=10, rings=6)], fixed=True)
    q = flat([(0.0, 1.55), (0.85, 1.85), (0.0, 2.15)], RED, 0.0)
    v.part("Flag", [cyl(0.018, 2.2, (0, 0, 1.1), WHITE, verts=8), q], col=[(0, 0, 1.1, 0.08, 0.08, 2.2)], made="metal", spec=["topple", 1.2, 3])
    v.save()


def hc_tee():
    """Where they start, and what they're told."""
    v = Villa("hc_tee", STONE)
    v.part("Board", [bx(-0.05, 0.05, -0.05, 0.05, -0.2, 1.3, WHITE), box((1.1, 0.06, 0.7), (0, 0.06, 1.3), F("#2C5A44", 0.5), bevel=0.02), words("PAR: 4", (0, 0.095, 1.46), 0.18, WHITE), words("AVERAGE: 19", (0, 0.095, 1.22), 0.13, YEL)], col=[(0, 0.03, 0.8, 1.1, 0.12, 1.5)], made="wood", spec=["topple", 2.0, 18])
    v.part("Marks", [sphere(0.09, (x, 1.6, 0.07), RED, segs=10, rings=6) for x in (-1.4, 1.4)], fixed=True)
    v.put("who:ped_business|ped_mayor|ped_grandpa:cane|wave", 0.4, 2.6, 0.0, (0, 1))
    v.save()


def hb_letters():
    """UPPER CRUST, in letters as big as houses. The R's given up."""
    v = Villa("hb_letters", WHITE)
    WH = F("#F4F4F0", 0.6)
    txt = "UPPER CRUST"
    x = 23.0
    k = 0
    for i, ch in enumerate(txt):
        if ch == " ":
            x -= 2.6
            continue
        fallen = i == 7
        o = [letters(ch, (0, 0, 2.6), 6.6, WH, extrude=0.18, res=2)]
        if not fallen:
            o += [beam((d * 1.0, -0.3, 4.2), (d * 1.0, -2.3, -1.4), 0.12, STEEL) for d in (-1, 1)] + [beam((d * 1.0, -0.22, -1.4), (d * 1.0, -0.22, 5.0), 0.12, STEEL) for d in (-1, 1)] + [beam((-1.4, -0.25, z), (1.4, -0.25, z), 0.09, STEEL) for z in (1.0, 3.6)]
            place(o, Matrix.Translation((x, 0, 0)))
            v.part("L%d" % k, o, col=[(x, 0, 2.5, 3.4, 0.5, 5.2), (x, -0.9, 1.2, 2.4, 1.2, 3.4)], made="metal", spec=["topple", 5.0, 900])
        else:
            place(o, Matrix.Translation((x, 3.2, 0.5)) @ Matrix.Rotation(rad(-74), 4, "X") @ Matrix.Rotation(rad(14), 4, "Y"))
            v.part("L%d" % k, o, col=[(x, 5.4, 0.7, 3.6, 4.8, 0.7, (rad(-12), 0, 0))], made="metal", spec=["shove", 5.0, 700])
        k += 1
        x -= 4.55
    for i in range(6):
        v.light(20.0 - i * 8.0, 3.4, 0.6, "#FFF2D8", 1.6, 11.0, night=True)
    v.save()


def hb_huts():
    """A row of beach huts, each a colour of its own, each with something to say for itself."""
    v = Villa("hb_huts", WHITE, thick=0.1)
    COL = ["#E63946", "#FFF3D6", "#2A9D8F", "#FFC93C", "#5AA9E6", "#F2799B", "#8BC34A", "#FFFFFF"]
    TXT = ["DUNFISHIN'", "SEA ESTA", "HUT STUFF", "NO. 9 (6)", "CHANGING?", "PRIVATES", "SHORE THING", "FOR SALE"]
    for i, (c, s) in enumerate(zip(COL, TXT)):
        x = 11.9 - i * 3.4
        M1, M2 = T("siding", 1.8, c, grime=0.4), WHITE if c != "#FFFFFF" else F("#5AA9E6", 0.6)
        ROOF = T("shingles", 1.4, ["#6C6660", "#8A4A42"][i % 2], grime=0.5)
        w, d, h, z = 1.2, 1.5, 2.1, 0.32
        o = [bx(x - w - 0.1, x + w + 0.1, -d - 0.1, d + 0.9, z - 0.1, z, GREYB)] + [bx(x + a * w - 0.08, x + a * w + 0.08, b - 0.08, b + 0.08, -0.4, z - 0.1, GREYB) for a in (-1, 1) for b in (-d, d + 0.6)]
        q, c1 = wall("x", d, 0.1, x - w, x + w, z, z + h, M1, [(x - 0.45, x + 0.45, z, z + 1.9)])
        o += q
        for at in (-1, 1):
            q, c2 = wall("y", x + at * (w - 0.05), 0.1, -d, d - 0.05, z, z + h, M1)
            o += q
            c1 += c2
        q, c2 = wall("x", -d, 0.1, x - w, x + w, z, z + h, M1)
        o += q
        c1 += c2
        rise = 1.0
        prof = [(x - w - 0.25, z + h - 0.18), (x, z + h + rise), (x + w + 0.25, z + h - 0.18)]
        o.append(prism(prof + [(a, b - 0.1) for a, b in prof][::-1], "y", -d - 0.2, d + 0.55, ROOF, "Roof"))
        for y in (-d, d):
            o.append(prism([(x - w, z + h), (x, z + h + rise - 0.12), (x + w, z + h)], "y", y - 0.05, y + 0.05, M1, "Gable"))
        o += [beam((p[0], d + 0.58, p[1] - 0.06), (x, d + 0.58, z + h + rise - 0.06), 0.1, M2) for p in (prof[0], prof[2])]
        o += [bx(x - 0.55, x - 0.45, d - 0.07, d + 0.09, z, z + 1.98, M2), bx(x + 0.45, x + 0.55, d - 0.07, d + 0.09, z, z + 1.98, M2), bx(x - 0.55, x + 0.55, d - 0.07, d + 0.09, z + 1.9, z + 2.0, M2), words(s, (x, d + 0.06, z + h + 0.26), 0.2, M2 if c != "#FFF3D6" else RED)]
        c1 += [(x, 0.35, z - 0.05, 2 * w + 0.2, 2 * d + 1.0, 0.12), (x, 0.2, z + h + 0.35, 2 * w, 2 * d, 0.7)]
        if i in (1, 4, 6):
            # (shut)
            o.append(bx(x - 0.45, x + 0.45, d - 0.03, d + 0.03, z, z + 1.9, M2))
            c1.append((x, d, z + 0.95, 0.9, 0.08, 1.9))
        v.part("Hut%d" % i, o, col=c1, made="wood", spec=["burst", 3.5, 420, [2, 3, 3]])
        if i in (0, 3):
            v.put("p:suitcase", x + 0.5, -0.8, z)
        if i in (2, 5):
            v.put("p:stool", x - 0.4, -0.6, z)
    v.put("sit:ped_granny|ped_grandpa:slouch|coffee:0.40", 8.5, 3.6, 0.0, (0, 1))
    v.save()


def hb_shack():
    """WIPE OUT: boards, wax, advice."""
    v = Villa("hb_shack", T("planks", 2.4, "#C79A5E", grime=0.5), TEAL, thick=0.14, inner=T("planks", 2.4, "#D8B486", grime=0.3))
    TH = T("thatch", 2.0, "#D9BE86", grime=0.4)
    Z, H = 0.3, 2.6
    r = (-3.6, 3.6, -2.4, 2.0)
    v.base((-3.8, 3.8, -2.6, 4.0), Z, GREYB, front=[(-1.2, 1.2, 4.0, 1)])
    g = v.walls("G", r, Z, H, [("f", -3.0, 1.0, 0.95, 2.2, "o"), ("f", 1.6, 2.8, 0.0, 2.1, "o"), ("l", -1.4, 0.2, 0.9, 2.0, "o")], made="wood", mass=60)
    rf = gabled(v, "Roof", r, Z + H, 1.9, 0.7, TH, g, v.skin, axis="x", thick=0.3)
    v.part("Counter", [bx(-3.2, 1.2, 1.8, 2.45, Z + 0.86, Z + 0.95, DECKB)], col=[(-1.0, 2.1, Z + 0.9, 4.4, 0.66, 0.1)], made="wood", on=[g[0]], spec=["burst", 2.5, 30, [3, 1, 1]])
    COLS = [RED, F("#FFF3D6", 0.4), TEAL, SUN, BLUE, PINK]

    def board(at, m, m2, lean=0.0, turn=0.0, k=1.0):
        q = [sphere(1.0, (0, 0, 0), m, scale=(0.28 * k, 0.035, 1.15 * k), segs=18, rings=12), box((0.06, 0.075, 2.0 * k), (0, 0, 0), m2, bevel=0.0), prism([(-0.02, -0.9 * k), (0.2, -1.05 * k), (0.12, -0.75 * k)], "x", -0.012, 0.012, BLACK, "Fin")]
        return place(q, Matrix.Translation(at) @ Matrix.Rotation(rad(turn), 4, "Z") @ Matrix.Rotation(rad(lean), 4, "X"))
    for i in range(5):
        x = -5.0 - i * 0.62
        v.part("Board%d" % i, board((x, 1.6, 1.15), COLS[i], COLS[(i + 2) % 6], lean=8), col=[(x, 1.6, 1.15, 0.5, 0.12, 2.2)], made="wood", spec=["shove", 1.5, 6])
    v.part("Rack", [beam((-7.9, 1.42, 0.0), (-7.9, 1.42, 1.5), 0.09, GREYB), beam((-4.6, 1.42, 0.0), (-4.6, 1.42, 1.5), 0.09, GREYB), beam((-7.9, 1.42, 1.4), (-4.6, 1.42, 1.4), 0.09, GREYB)], col=[(-6.2, 1.4, 0.75, 3.4, 0.12, 1.5)], made="wood", spec=["burst", 2.5, 25, [3, 1, 2]])
    # the big one on the roof had a bite taken out of it
    q = [sphere(1.0, (0, 0, 0), F("#FFF3D6", 0.35), scale=(0.75, 0.09, 2.9), segs=26, rings=16)]
    for x, z, rr in ((0.72, 0.9, 0.34), (0.62, 0.45, 0.3), (0.74, 0.1, 0.3)):
        c = cyl(rr, 1.0, (x, 0, z), F("#FFF3D6", 0.35), rot=(R90, 0, 0), verts=16)
        boolean(q[0], c, "DIFFERENCE")
        kill(c)
    place(q, Matrix.Translation((0.0, 2.65, Z + H + 1.55)) @ Matrix.Rotation(R90, 4, "Y"))
    q += [letters("WIPE OUT", (0.35, 2.76, Z + H + 1.5), 0.86, RED, extrude=0.015)]
    v.part("Sign", q, col=[(0, 2.65, Z + H + 1.55, 5.6, 0.2, 1.4)], made="wood", on=[rf], spec=["fall", 3.0, 60])
    v.part("Rules", [box((1.3, 0.05, 0.86), (-3.0, 2.05, Z + 0.5), F("#FFF3D6", 0.7), bevel=0.01), words("LESSONS $20", (-3.0, 2.08, Z + 0.72), 0.13, INK), words("SWIMMING BACK $40", (-3.0, 2.08, Z + 0.5), 0.11, INK), words("SHARK: FREE", (-3.0, 2.08, Z + 0.28), 0.12, RED)], made="wood", on=[g[0]], ghost=True)
    v.put("who:ped_beach|ped_skater:lean|wave", -1.0, 0.8, Z, (0, 1))
    v.put("p:drinks_fridge", 3.0, -1.6, Z, (-1, 0))
    v.put("p:lava_lamp", 0.6, -1.9, Z)
    v.put("p:couch", -1.6, -1.6, Z, (0, 1))
    v.lamp(-0.6, -0.2, Z + H, 0.4, [rf], energy=1.0)
    v.light(0, 3.4, Z + 2.2, "#FFD9A0", 0.8, 6.0, night=True)
    v.save()


def hb_bar():
    """ELBOW ROOM, on the headland of that name. There isn't any."""
    v = Villa("hb_bar", T("planks", 2.4, "#A8713F", grime=0.4), SUN, thick=0.14)
    TH = T("thatch", 2.0, "#D9BE86", grime=0.4)
    BAM = T("wood", 1.0, "#D8B86A", grime=0.3)
    Z = 0.35
    v.base((-6.4, 6.4, -4.4, 4.4), Z, DECKB, front=[(-1.4, 1.4, 4.4, 1)])
    ps = []
    for i, (x, y) in enumerate(((-5.8, -3.8), (0.0, -3.8), (5.8, -3.8), (-5.8, 3.8), (5.8, 3.8))):
        v.part("Pole%d" % i, [cyl(0.13, 3.0, (x, y, Z + 1.5), BAM, verts=12)] + [torus(0.135, 0.02, (x, y, Z + 0.5 + k * 0.6), F("#8A6A34", 0.8)) for k in range(5)], col=[(x, y, Z + 1.5, 0.24, 0.24, 3.0)], made="wood", spec=["burst", 3.5, 60, [1, 1, 4]])
        ps.append("Pole%d" % i)
    rf = v.hip("Thatch", (-6.0, 6.0, -4.0, 4.0), Z + 3.0, 2.8, 0.9, TH, ps, trim=BAM)
    o = [bx(-3.4, 3.4, 0.6, 1.2, Z, Z + 1.02, BAM), bx(-3.6, 3.6, 0.45, 1.45, Z + 1.02, Z + 1.1, DECKB), bx(-3.4, -2.8, -1.8, 0.6, Z, Z + 1.02, BAM), bx(2.8, 3.4, -1.8, 0.6, Z, Z + 1.02, BAM), bx(-3.5, -2.6, -1.8, 0.6, Z + 1.02, Z + 1.1, DECKB), bx(2.6, 3.5, -1.8, 0.6, Z + 1.02, Z + 1.1, DECKB)]
    v.part("Bar", o, col=[(0, 0.95, Z + 0.55, 7.0, 0.9, 1.1), (-3.05, -0.6, Z + 0.55, 0.8, 2.4, 1.1), (3.05, -0.6, Z + 0.55, 0.8, 2.4, 1.1)], made="wood", spec=["burst", 3.0, 260, [5, 2, 2]])
    v.part("Shelf", [bx(-2.2, 2.2, -2.9, -2.5, Z, Z + 2.2, DECKB)] + [cyl(0.05, 0.3, (-2.0 + i * 0.25, -2.44, Z + 1.35 + 0.0 * i), [F("#3E7A4A", 0.15), F("#A8632E", 0.15), RED, SUN, BLUE][i % 5], verts=8) for i in range(17)] + [bx(-2.2, 2.2, -2.5, -2.3, Z + 1.14, Z + 1.19, BAM)], col=[(0, -2.65, Z + 1.1, 4.4, 0.5, 2.2)], made="wood", spec=["burst", 3.0, 120, [4, 1, 2]])
    # a coconut for everyone
    CN = F("#6E4A2E", 0.9)
    v.part("Coconuts", [sphere(0.12, (-2.6 + i * 1.3, 1.0, Z + 1.2), CN, segs=10, rings=7) for i in range(5)] + [cyl(0.012, 0.3, (-2.55 + i * 1.3, 1.0, Z + 1.38), [RED, WHITE, TEAL, PINK, SUN][i], rot=(0.3, 0.2, 0), verts=6) for i in range(5)], made="wood", on=["Bar"], ghost=True)
    o = [box((4.6, 0.12, 1.1), (0, 4.95, Z + 3.35), T("planks", 2.4, "#E8D2A0", grime=0.4), bevel=0.02), letters("ELBOW ROOM", (0, 5.02, Z + 3.48), 0.62, RED, extrude=0.02), words("STANDING ONLY. BRING YOUR OWN ELBOWS", (0, 5.02, Z + 3.0), 0.16, INK)] + [tube([(x, 4.95, Z + 3.9), (x, 4.6, Z + 4.3)], 0.02, DARK, n=5) for x in (-2.0, 2.0)]
    v.part("Sign", o, col=[(0, 4.95, Z + 3.35, 4.6, 0.16, 1.1)], made="wood", on=[rf], spec=["fall", 3.0, 45])
    v.put("who:ped_barista|ped_beach:wave|sip", 0.0, -0.6, Z, (0, 1))
    for x in (-2.4, -0.8, 0.8, 2.4):
        v.put("p:stool", x, 2.0, Z, (0, -1))
    v.put("sit:ped_tourist|ped_beach|ped_fisher:eat|coffee:0.77", 0.8, 2.0, Z, (0, -1))
    v.put("p:jukebox", -5.0, -3.0, Z, (1, 0.6))
    v.put("p:flamingo", 5.0, -2.8, Z)
    v.put("p:cafe_table", 4.9, 2.2, Z)
    v.put("p:cafe_chair", 5.7, 2.2, Z, (-1, 0))
    BULB = [L(c, 2.0, c) for c in ("#FF5A4A", "#FFD23F", "#4AD0A0", "#4AA8FF")]
    v.part("Bulbs", [sphere(0.07, (-6.4 + i * 0.8, 4.75 + 0.0, Z + 2.8 - 0.16 * abs(math.sin(i * 0.9))), BULB[i % 4], segs=7, rings=4) for i in range(17)] + [tube([(-6.4 + i * 0.8, 4.75, Z + 2.86 - 0.16 * abs(math.sin(i * 0.9))) for i in range(17)], 0.01, DARK, n=4)], made="metal", on=[rf], ghost=True)
    for x in (-3.0, 3.0):
        v.light(x, 1.6, Z + 2.6, "#FFC98A", 1.2, 8.0)
    v.save()


def hb_volley():
    v = Villa("hb_volley", WHITE)
    o = [cyl(0.05, 2.6, (x, 0, 1.3), WHITE, verts=10) for x in (-4.6, 4.6)]
    NET = F("#F4F4F0", 0.8, thin=True)
    o += [bx(-4.6, 4.6, -0.012, 0.012, z, z + 0.05, NET) for z in (1.4, 1.62, 1.84, 2.06, 2.35)] + [bx(-4.6 + i * 0.46 - 0.01, -4.6 + i * 0.46 + 0.01, -0.01, 0.01, 1.4, 2.4, NET) for i in range(21)] + [bx(-4.6, 4.6, -0.02, 0.02, 2.34, 2.42, RED)]
    v.part("Net", o, col=[(0, 0, 1.9, 9.2, 0.08, 1.1), (-4.6, 0, 1.3, 0.12, 0.12, 2.6), (4.6, 0, 1.3, 0.12, 0.12, 2.6)], made="wood", spec=["topple", 2.0, 30])
    v.part("Lines", [bx(-4.2, 4.2, y - 0.03, y + 0.03, 0.0, 0.03, BLUE) for y in (-8.0, 8.0)] + [bx(x - 0.03, x + 0.03, -8.0, 8.0, 0.0, 0.03, BLUE) for x in (-4.2, 4.2)], fixed=True)
    v.put("who:ped_beach:cheer", -1.6, 3.4, 0.0, (0, -1))
    v.put("who:ped_punk|ped_skater:reach", 1.4, -2.6, 0.0, (0, 1))
    v.put("who:ped_beach|ped_jogger:cheer|wave", 2.2, -5.6, 0.0, (0, 1))
    v.save()


def hb_couch():
    """THE WORLD'S LARGEST SAND COUCH. (The world's largest couch lives in the country.)"""
    v = Villa("hb_couch", WHITE)
    S1, S2 = T("sand", 2.0, "#E8C890", grime=0.2), T("sand", 2.0, "#DDBB82", grime=0.2)
    o = [box((8.4, 3.6, 1.6), (0, 0, 0.6), S1, bevel=0.35, segments=3), box((8.4, 1.3, 3.6), (0, -1.6, 1.6), S2, bevel=0.4, segments=3)] + [box((1.3, 3.7, 2.4), (s * 3.9, 0, 1.0), S2, bevel=0.42, segments=3) for s in (-1, 1)] + [box((3.0, 2.3, 0.7), (s * 1.55, 0.5, 1.65), S1, bevel=0.26, segments=3) for s in (-1, 1)] + [lathe_shell([(1.6, -0.1), (1.0, 0.5), (0.5, 0.7), (0.0, 0.74), (0.0, -0.1)], S1, steps=18, at=(-5.4, 2.4, 0)), lathe_shell([(0.36, 0.0), (0.3, 0.62), (0.0, 0.62), (0.0, 0.0)], S2, steps=14, at=(5.2, 2.6, 0))]
    v.part("Couch", o, col=[(0, 0.2, 0.8, 8.4, 3.4, 1.9), (0, -1.6, 1.7, 8.4, 1.3, 3.5), (-3.9, 0, 1.1, 1.3, 3.7, 2.3), (3.9, 0, 1.1, 1.3, 3.7, 2.3)], made="stone", spec=["burst", 3.0, 3000, [4, 3, 3]])
    v.part("Board", [bx(7.14, 7.26, 3.54, 3.66, -0.3, 1.5, GREYB), box((3.4, 0.06, 1.1), (7.2, 3.68, 1.5), WHITE, bevel=0.02), words("WORLD'S LARGEST SAND COUCH", (7.2, 3.715, 1.78), 0.19, INK), words("PLEASE DON'T SIT. IT TOOK HIM NINE YEARS", (7.2, 3.715, 1.5), 0.13, INK), words("(HE'S IN THERE SOMEWHERE)", (7.2, 3.715, 1.24), 0.13, RED)], col=[(7.2, 3.66, 1.0, 3.4, 0.14, 1.7)], made="wood", spec=["topple", 2.0, 20])
    v.save()


def hb_pier():
    """THE PIER PRESSURE: eighty steps over the water to a place where everything's a little too expensive.
    Its foot's at y = 0, on the promenade's level; it goes out along +y, 184 m."""
    v = Villa("hb_pier", T("planks", 2.4, "#F4EFE2", grime=0.3), F("#2E6FD8", 0.5), thick=0.16)
    Z, W2, LONG, END = 1.7, 4.0, 150.0, 34.0
    IRON = F("#DCE3E6", 0.5, 0.3)
    # the way up onto it
    k = raw([(-W2, -9.0, 0.0), (W2, -9.0, 0.0), (W2, 0.0, Z), (-W2, 0.0, Z)], [(0, 1, 2, 3)], DECKB, "Slope", out=False)
    if k.data.polygons[0].normal.z < 0:
        k.data.flip_normals()
    v.part("Ramp", [prism([(-9.0, -0.3), (-9.0, 0.02), (0.0, Z), (0.0, -0.3)], "x", -W2, W2, DECKB, "Ramp")], walk=[k], fixed=True)
    n = 15
    step = LONG / n
    for i in range(n):
        y0, y1 = i * step, (i + 1) * step
        o = [bx(-W2, W2, y0, y1 - 0.02, Z - 0.16, Z, DECKB), bx(-W2 - 0.08, -W2 + 0.1, y0, y1, Z - 0.3, Z + 0.06, WHITE), bx(W2 - 0.1, W2 + 0.08, y0, y1, Z - 0.3, Z + 0.06, WHITE)]
        o += [cyl(0.17, 9.0, (x, y0 + 0.5, Z - 4.6), IRON, verts=10) for x in (-3.2, 3.2)] + [beam((-3.2, y0 + 0.5, Z - 0.5), (3.2, y0 + 0.5, Z - 2.6), 0.08, IRON), beam((3.2, y0 + 0.5, Z - 0.5), (-3.2, y0 + 0.5, Z - 2.6), 0.08, IRON)]
        v.part("Deck%d" % i, o, col=[(0, (y0 + y1) / 2, Z - 0.1, 2 * W2, y1 - y0, 0.2)] + [(x, y0 + 0.5, Z - 4.6, 0.34, 0.34, 9.0) for x in (-3.2, 3.2)], made="wood", spec=["burst", 6.0, 2600, [4, 5, 1]])
        for s in (-1, 1):
            v.rail([(s * (W2 - 0.1), y0 + 0.05), (s * (W2 - 0.1), y1 - 0.05)], Z, WHITE, ["Deck%d" % i], h=1.0, close=0.5)
        if i % 3 == 1:
            for s in (-1, 1):
                x, y = s * (W2 - 0.35), y0 + 0.3
                v.part(v.new("Lamp"), [cyl(0.05, 3.4, (x, y, Z + 1.7), F("#2E6FD8", 0.4), verts=10), cyl(0.12, 0.5, (x, y, Z + 0.25), F("#2E6FD8", 0.4), verts=12)] + [sphere(0.16, (x + d * 0.32, y, Z + 3.3), WARM, segs=10, rings=7) for d in (-1, 1)] + [beam((x - 0.32, y, Z + 3.1), (x + 0.32, y, Z + 3.1), 0.04, F("#2E6FD8", 0.4))], col=[(x, y, Z + 1.7, 0.14, 0.14, 3.4)], made="metal", on=["Deck%d" % i], spec=["topple", 3.0, 45])
            v.light(0, y0 + 0.3, Z + 3.4, "#FFE2B0", 1.1, 11.0, night=True)
            v.put("p:bench", 2.9, y0 + 4.6, Z, (-1, 0))
        if i in (3, 6, 9, 12):
            v.put("who:ped_fisher|ped_tourist|ped_grandpa|ped_parent|ped_kid:cane|coffee|wave|reach", -2.9 if i % 2 else 2.9, y0 + 7.0, Z, (-1 if i % 2 else 1, 0))
    # the head: wide enough to turn round and regret it
    y0, y1, w = LONG, LONG + END, 13.0
    for i in range(2):
        for j, (x0, x1) in enumerate(((-w, 0.0), (0.0, w))):
            a, b = y0 + i * END / 2, y0 + (i + 1) * END / 2
            o = [bx(x0, x1, a, b, Z - 0.18, Z, DECKB)] + [cyl(0.19, 9.0, (x0 + 2.0 + q * 4.6, a + 1.0 + p * 7.6, Z - 4.6), IRON, verts=10) for q in range(3) for p in range(3)]
            v.part("Head%d%d" % (i, j), o, col=[((x0 + x1) / 2, (a + b) / 2, Z - 0.1, x1 - x0, b - a, 0.2)] + [(x0 + 2.0 + q * 4.6, a + 1.0 + p * 7.6, Z - 4.6, 0.38, 0.38, 9.0) for q in range(3) for p in range(3)], made="wood", spec=["burst", 6.5, 5200, [4, 5, 1]])
    for p, q, on in (((-w + 0.1, y0 + 0.1), (-w + 0.1, y1 - 0.1), "Head00"), ((w - 0.1, y0 + 0.1), (w - 0.1, y1 - 0.1), "Head01"), ((-w + 0.1, y1 - 0.1), (w - 0.1, y1 - 0.1), "Head11"), ((-w + 0.1, y0 + 0.1), (-W2, y0 + 0.1), "Head00"), ((W2, y0 + 0.1), (w - 0.1, y0 + 0.1), "Head01")):
        v.rail([p, q], Z, WHITE, [on], h=1.0, close=0.5)
    # the pavilion
    r = (-7.0, 7.0, y0 + 12.0, y0 + 26.0)
    H = 4.0
    CH = T("checker", 1.8, "#F4F4F0", rough=0.4, grime=0.2)
    v.part("Floor", [bx(-7.0, 7.0, r[2], r[3], Z, Z + 0.04, CH)], col=None, fixed=True)
    g = v.walls("G", r, Z, H, [("b", -2.4, 2.4, 0.0, 3.0, "a"), ("b", -6.0, -3.4, 0.8, 2.8, "w", 2, 1), ("b", 3.4, 6.0, 0.8, 2.8, "w", 2, 1), ("f", -2.4, 2.4, 0.0, 3.0, "a"), ("f", -6.0, -3.4, 0.8, 2.8, "w", 2, 1), ("f", 3.4, 6.0, 0.8, 2.8, "w", 2, 1), ("l", y0 + 14.0, y0 + 17.0, 0.8, 2.8, "w", 2, 1), ("l", y0 + 20.5, y0 + 23.5, 0.8, 2.8, "w", 2, 1), ("r", y0 + 14.0, y0 + 17.0, 0.8, 2.8, "w", 2, 1), ("r", y0 + 20.5, y0 + 23.5, 0.8, 2.8, "w", 2, 1)], made="wood", mass=90, split=5.0)
    rf = v.hip("Roof", r, Z + H, 2.6, 0.8, T("shingles", 1.4, "#C8433A", grime=0.4), g, trim=WHITE)
    DOM = F("#35B0A8", 0.35, 0.3)
    zc = Z + H + 2.1
    v.part("Dome", [cyl(2.2, 1.4, (0, y0 + 19.0, zc + 0.5), WHITE, verts=16), lathe_shell([(2.5, 1.2), (2.3, 2.2), (1.6, 3.2), (0.6, 3.9), (0.2, 4.6), (0.0, 4.6), (0.0, 1.2)], DOM, steps=28, at=(0, y0 + 19.0, zc)), sphere(0.24, (0, y0 + 19.0, zc + 4.7), YEL, segs=10, rings=7)] + [quad(*[(2.21 * math.cos(rad(a + d)), y0 + 19.0 + 2.21 * math.sin(rad(a + d)), zc + z) for d, z in ((-7, 0.2), (7, 0.2), (7, 0.95), (-7, 0.95))], WARM) for a in range(0, 360, 45)], col=[(0, y0 + 19.0, zc + 1.6, 4.0, 4.0, 4.0)], made="metal", on=[rf], spec=["burst", 4.0, 700, [3, 3, 3]])
    # towers at the corners of its front, and its name between them
    for s in (-1, 1):
        x, y = s * 6.2, y0 + 11.4
        v.part(v.new("Tower"), [cyl(1.0, 6.2, (x, y, Z + 3.1), WHITE, verts=16), lathe_shell([(1.3, 6.2), (1.1, 7.0), (0.5, 7.9), (0.12, 8.6), (0.0, 8.6), (0.0, 6.2)], F("#C8433A", 0.5), steps=20, at=(x, y, Z)), sphere(0.15, (x, y, Z + 8.65), YEL, segs=8, rings=6)] + [torus(1.02, 0.06, (x, y, Z + z), F("#2E6FD8", 0.5)) for z in (1.2, 3.0, 5.9)], col=[(x, y, Z + 3.2, 1.7, 1.7, 6.4)], made="wood", spec=["burst", 4.5, 500, [2, 2, 5]])
    B = [L(c, 2.2, c) for c in ("#FFD23F", "#FF5A4A")]
    o = [box((10.2, 0.24, 1.7), (0, y0 + 11.7, Z + 4.9), F("#1C2C44", 0.5), bevel=0.05), letters("THE PIER PRESSURE", (0, y0 + 11.56, Z + 5.12), 0.92, L("#FFF0C8", 2.0, "#FFF4DC"), face=(0, -1), extrude=0.02), words("GO ON. EVERYBODY ELSE IS", (0, y0 + 11.56, Z + 4.4), 0.3, L("#FFD23F", 1.6, "#FFD23F"), face=(0, -1))]
    o += [sphere(0.07, (-5.0 + i * 0.5, y0 + 11.55, z), B[i % 2], segs=7, rings=4) for i in range(21) for z in (Z + 4.1, Z + 5.7)]
    v.part("Sign", o, col=[(0, y0 + 11.7, Z + 4.9, 10.2, 0.3, 1.7)], made="wood", on=["Tower0", "Tower1"], spec=["fall", 3.0, 240])
    # an arch at the other end, for people who want to be sure
    o = [bx(s * 3.9 - 0.2, s * 3.9 + 0.2, -0.3, 0.3, 0.0, Z + 4.2, WHITE) for s in (-1, 1)] + [box((8.4, 0.3, 1.3), (0, 0, Z + 4.4), F("#1C2C44", 0.5), bevel=0.05), letters("THE PIER PRESSURE", (0, -0.17, Z + 4.45), 0.78, L("#FFF0C8", 2.0, "#FFF4DC"), face=(0, -1), extrude=0.02), letters("COME BACK SOON (BRING MONEY)", (0, 0.17, Z + 4.45), 0.42, L("#FFF0C8", 2.0, "#FFF4DC"), extrude=0.02)] + [sphere(0.07, (-4.0 + i * 0.5, s * 0.2, Z + 5.12), B[i % 2], segs=7, rings=4) for i in range(17) for s in (-1, 1)]
    v.part("Arch", o, col=[(s * 3.9, 0, (Z + 4.2) / 2, 0.4, 0.6, Z + 4.2) for s in (-1, 1)] + [(0, 0, Z + 4.4, 8.4, 0.34, 1.3)], made="wood", spec=["topple", 4.0, 400])
    v.light(0, y0 + 10.0, Z + 4.0, "#FFE2B0", 1.3, 10.0, night=True)
    # in it: ways of losing small change
    for i, (x, y, f, m) in enumerate(((-6.2, y0 + 18.6, (1, 0), "arcade"), (-6.2, y0 + 19.8, (1, 0), "arcade"), (6.2, y0 + 18.6, (-1, 0), "arcade"), (6.2, y0 + 19.8, (-1, 0), "arcade"), (-6.2, y0 + 25.0, (1, 0), "vending_machine"), (3.4, y0 + 24.6, (0, -1), "jukebox"), (-3.4, y0 + 24.8, (0, -1), "popcorn"))):
        v.put("p:" + m, x, y, Z + 0.04, f)
    v.put("p:pool_table", 0.0, y0 + 17.6, Z + 0.04, (1, 0))
    v.put("who:ped_punk|ped_student|ped_skater:reach|cross", -5.1, y0 + 18.6, Z + 0.04, (-1, 0))
    v.put("who:ped_tourist|ped_kid:cheer", 1.6, y0 + 21.4, Z + 0.04, (0, -1))
    v.put("who:ped_steward|ped_clerk:tray|till", -2.4, y0 + 23.8, Z + 0.04, (0, -1))
    for x in (-3.4, 3.4):
        v.lamp(x, y0 + 19.0, Z + H, 0.7, [rf], r=0.32, energy=1.4, reach=10.0)
    # outside, facing the horizon: telescopes that take coins and show nothing
    for i, x in enumerate((-9.0, -3.0, 3.0, 9.0)):
        q = [cyl(0.05, 1.2, (0, 0, 0.6), STEEL, verts=8), cyl(0.2, 0.05, (0, 0, 0.03), STEEL, verts=14), box((0.24, 0.3, 0.3), (0, 0, 1.25), BLUE, bevel=0.04), cyl(0.1, 0.8, (0, 0.15, 1.42), STEEL, rot=(R90 - 0.12, 0, 0), verts=12, r2=0.075)]
        place(q, Matrix.Translation((x, y1 - 0.9, Z)))
        v.part("Scope%d" % i, q, col=[(x, y1 - 0.9, Z + 0.75, 0.3, 0.4, 1.5)], made="metal", on=["Head1%d" % (0 if x < 0 else 1)], spec=["topple", 2.5, 24])
    v.put("who:ped_fisher:cane", -11.6, y1 - 4.0, Z, (-1, 0))
    v.put("who:ped_fisher|ped_granny:cane", 11.6, y1 - 7.0, Z, (1, 0))
    v.put("who:ped_tourist:map|reach", 3.0, y1 - 1.8, Z, (0, 1))
    for x, m in ((-10.0, "cafe_table"), (10.0, "cafe_table")):
        v.put("p:" + m, x, y0 + 5.0, Z)
        v.put("p:cafe_chair", x - 0.9, y0 + 5.0, Z, (1, 0))
        v.put("p:cafe_chair", x + 0.9, y0 + 5.0, Z, (-1, 0))
    v.save()


ALL = {"hc_club": hc_club, "hc_flag": hc_flag, "hc_tee": hc_tee, "hb_letters": hb_letters, "hb_huts": hb_huts, "hb_shack": hb_shack, "hb_bar": hb_bar, "hb_volley": hb_volley, "hb_couch": hb_couch, "hb_pier": hb_pier}

if __name__ == "__main__":
    main(ALL)
