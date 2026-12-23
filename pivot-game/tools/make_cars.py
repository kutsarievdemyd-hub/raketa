"""The city's cars for Fragile Movers (the parts they're made with: car_kit.py).

Run (Blender 4.x):
    blender -b --python pivot-game/tools/make_cars.py            all of them
    ONLY=car_sedan,car_van blender -b --python ...               just these
Writes <kind>.glb and <kind>_far.glb (one plain mesh, for the ones a long way off).

Model front is Blender +Y (Godot -Z), ground at z = 0, the driver sits on the left. The parts the
game looks up: Body, Roof (with the pillars), Hood, Trunk, DoorFL/FR/RL/RR (their origins are at
the hinges), the panes PaneF, PaneB, PaneFL/FR/RL/RR (in the doors) and PaneQL/QR, BumperF/R,
MirrorL/R, HeadlightL/R, TailLightL/R, WheelFL/FR/RL/RR, SteeringWheel, Interior, Engine.
"CarPaint" is the material the game recolours.
"""
import math
import os
import sys

import bmesh
import bpy
from mathutils import Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from car_kit import *  # noqa: E402,F401,F403
from car_kit import R90  # noqa: E402

TAXI = mat("TaxiPaint", "#FFC72C", 0.3, 0.2)
CHECK = mat("Checker", "#15161A", 0.5)
BED = mat("BedLiner", "#33363C", 0.85)
SIGN = mat("TaxiSign", "#FFF6D8", 0.4, emit="#FFE9A8")
CARPET = mat("CarCarpet", "#4A4650", 0.95)
WOODY = mat("CarWood", "#9C6B3C", 0.55)

T = 0.028      # how thick the sheet metal is
GAP = 0.0045   # half the gap round a door


class Car:
    def __init__(s, kind, k):
        s.kind, s.k = kind, k
        s.L_, s.W = k["L"], k["W"]
        s.paint = k.get("paint", PAINT)
        s.wr, s.yf, s.yr = k["wr"], k["yf"], k["yr"]
        b = k["body"]
        s.L = Loft(-s.L_ / 2, s.L_ / 2, **b)
        g = dict(k["glass"])
        lean, inset = g.pop("lean"), g.pop("inset")
        gtop = pchip(g["top"])
        top = s.L.top

        def wid(y):
            return max(s.L.wid(y) * s.L.high(y) - inset, 0.1)
        g.update(wid=wid, bot=lambda y: top(y) - 0.13, mid=lambda y: top(y) - 0.02, low=1.0,
                 high=lambda y: 1.0 - lean * max(0.0, gtop(y) - top(y)) / wid(y))
        s.G = Loft(g.pop("y0"), g.pop("y1"), **g)
        s.parts = {}          # name -> [objects]
        s.hinge = {}          # name -> where it turns
        s.child = {}          # name -> the part it goes with

    def add(s, name, *objs):
        s.parts.setdefault(name, []).extend(o for o in objs if o is not None)

    # ------------------------------------------------ the body and the glass house

    def shells(s):
        L, G = s.L, s.G
        s.body = L.mesh(0.0, s.paint)
        cut(s.body, L.inner(T))
        s.thick = L.mesh(0.0, s.paint)         # what the doors are cut out of
        cut(s.thick, L.inner(0.07))
        s.house = G.mesh(0.0, s.paint)
        cut(s.house, G.inner(T), L.mesh(0.0, INNER))
        # where the two meet, the body is open
        pts = []
        ys = [y for y in G.stations() if G.top(y) - L.top(y) > 0.07]
        lo, hi = ys[0], ys[-1]
        n = 12
        for j in range(n + 1):
            y = lo + (hi - lo) * j / n
            pts.append((G.wid(y) - 0.055, y))
        hole = prism(pts + [(-x, y) for x, y in reversed(pts)], "z", L.top(0) - 0.2, 3.0, INNER)
        cut(s.body, hole, keep=True)
        cut(s.thick, hole)
        # the wheels' arches
        for y in (s.yf, s.yr):
            for c in arch_cut(L, y, s.wr + 0.06, s.wr + 0.012):
                cut(s.body, c, keep=True)
                cut(s.thick, c)

    def belt(s, y):
        return s.L.top(y) + s.k.get("sill", 0.028)

    def windows(s):
        """Cuts the openings; s.win[name] = cutter for a pane a bit bigger than its opening."""
        G, k = s.G, s.k
        s.win = {}
        holes = []
        w = k["windows"]
        if "F" in w:
            holes.append(("PaneF", *s.deck_cut(*w["F"])))
        if "B" in w:
            if len(w["B"]) == 2:
                holes.append(("PaneB", *s.deck_cut(*w["B"])))
            else:
                pts = w["B"]     # drawn from behind: (x, z)
                holes.append(("PaneB", prism(rounded(pts, 0.06), "y", G.y0 - 0.5, G.y0 + 0.5, TRIM),
                              prism(rounded(grow(pts, 0.016), 0.07), "y", G.y0 - 0.5, G.y0 + 0.5)))
        for tag, y0, y1, *more in w.get("side", []):
            r = more[0] if more else 0.045
            pts = s.side_window(y0, y1)
            for sx, sd in ((1, "R"), (-1, "L")):
                lo, hi = sorted((sx * 0.25, sx * 1.6))
                holes.append(("Pane" + tag + sd, prism(rounded(pts, r), "x", lo, hi, TRIM), prism(rounded(grow(pts, 0.014), r), "x", lo, hi)))
        for name, hole, bigger in holes:
            cut(s.house, hole)
            s.win[name] = bigger

    def side_window(s, y0, y1):
        """The outline of a side window between y0 (back) and y1 (front): along the belt, and under the roof."""
        G = s.G
        up = s.k.get("rail", 0.045)
        n = 16
        lower, upper = [], []
        for i in range(n + 1):
            y = y0 + (y1 - y0) * i / n
            zl = s.belt(y) + 0.012
            zu = G.top(y) - G.r(y) - up
            if zu - zl > 0.03:
                lower.append((y, zl))
                upper.append((y, zu))
        return lower + list(reversed(upper))

    def deck_cut(s, ya, yb, pad=0.0):
        """A window in the sloping part of the glass house, between ya and yb: (hole, for the pane)."""
        G = s.G
        out = []
        for d in (0.0, 0.014):
            side = []
            n = 8
            y0, y1 = min(ya, yb) - d, max(ya, yb) + d
            for i in range(n + 1):
                y = y0 + (y1 - y0) * i / n
                x = G.wid(y) * G.high(y) - G.r(y) * 0.75 - pad + d
                side.append((x, y))
            right = [(x, G.shift(y, x)) for x, y in side]
            far = [(side[-1][0] * (1 - 2 * i / 10), G.shift(y1, side[-1][0] * (1 - 2 * i / 10))) for i in range(1, 10)]
            near = [(-side[0][0] * (1 - 2 * i / 10), G.shift(y0, side[0][0] * (1 - 2 * i / 10))) for i in range(1, 10)]
            pts = right + far + [(-x, y) for x, y in reversed(right)] + near
            out.append(prism(rounded(pts, 0.055), "z", s.L.top(0) - 0.1, 3.0, TRIM if d == 0.0 else CUT))
        return out

    # ------------------------------------------------ doors, bonnet, boot

    def doors(s):
        k, L, G = s.k, s.L, s.G
        cuts = []
        for tag, yb, yf, *more in k.get("doors", []):
            opts = more[0] if more else {}
            up = s.k.get("rail", 0.045) * 0.42
            zs = opts.get("sill", 0.13)
            low = [(yb, L.bot(yb) + zs), (yf, L.bot(yf) + zs)]
            top = []
            n = 14
            for i in range(n + 1):
                y = yf + (yb - yf) * i / n
                z = max(L.top(y) - 0.012, G.top(y) - G.r(y) * 0.72 - up)
                top.append((y, z))
            pts = low + top
            for sx, sd in ((1, "R"), (-1, "L")):
                name = "Door" + tag + sd
                lo, hi = sorted((sx * 0.3, sx * 1.6))
                hole = prism(rounded(pts, 0.03, 3), "x", lo, hi, BLACK)
                piece = prism(rounded(grow(pts, -2 * GAP), 0.028, 3), "x", lo, hi, BLACK)
                if yb < s.yr + s.wr + 0.1:
                    a = [(s.yr + (s.wr + 0.085) * math.cos(2 * math.pi * i / 28), s.wr + (s.wr + 0.085) * math.sin(2 * math.pi * i / 28)) for i in range(28)]
                    b = [(s.yr + (s.wr + 0.094) * math.cos(2 * math.pi * i / 28), s.wr + (s.wr + 0.094) * math.sin(2 * math.pi * i / 28)) for i in range(28)]
                    cut(hole, prism(a, "x", lo - 0.1, hi + 0.1, BLACK))
                    cut(piece, prism(b, "x", lo - 0.1, hi + 0.1, BLACK))
                skin = both(s.thick, piece, keep=True)
                frame = both(s.house, piece)
                s.add(name, skin, frame)
                s.hinge[name] = Vector((L.side(yf, 0.7, sx) - sx * 0.05, yf - 0.01, 0.7))
                ring = prism(rounded(grow(pts, 0.022), 0.04, 3), "x", lo, hi)
                cut(ring, prism(rounded(grow(pts, -0.03), 0.03, 3), "x", lo - 0.1, hi + 0.1))
                s.add("Roof", patch(G, T + 0.004, ring, BLACK, "Seal", keep=True))
                if yb < s.yr + s.wr + 0.1:
                    cut(ring, prism([(s.yr + (s.wr + 0.063) * math.cos(2 * math.pi * i / 28), s.wr + 0.012 + (s.wr + 0.063) * math.sin(2 * math.pi * i / 28)) for i in range(28)], "x", lo - 0.1, hi + 0.1))
                s.add("Body", patch(L, 0.075, ring, BLACK, "Seal"))
                s.door_card(name, sx, yb, yf, zs)
                cuts.append(hole)
        for c in cuts:
            cut(s.body, c, keep=True)
            cut(s.house, c)

    def door_card(s, name, sx, yb, yf, zs):
        """What you see of a door from inside, and its handle outside."""
        L = s.L
        ym = (yb + yf) / 2
        zt = L.top(ym)
        x = L.side(ym, zt - 0.28, sx)
        w = yf - yb
        inn = -sx
        s.add(name,
              box((0.03, w * 0.62, 0.26), (x + inn * 0.075, ym, zt - 0.2), SEAT2, bevel=0.012, segments=1),
              box((0.075, w * 0.5, 0.05), (x + inn * 0.11, ym - w * 0.03, zt - 0.24), SEAT, bevel=0.018, segments=2),
              cyl(0.075, 0.02, (x + inn * 0.075, ym + w * 0.24, zt - 0.42), BLACK, rot=(0, R90, 0), verts=16),
              box((0.02, 0.09, 0.022), (x + inn * 0.1, ym + w * 0.22, zt - 0.12), CHROME, bevel=0.007, segments=1))
        # the handle: a bar over a hollow in the panel
        hy, hz = yb + min(0.16, w * 0.2), zt - s.k.get("handle", 0.105)
        hx = L.side(hy, hz, sx)
        s.add(name, box((0.012, 0.15, 0.05), (hx - sx * 0.004, hy, hz), BLACK, bevel=0.005, segments=1),
              sweep([(hx + sx * 0.002, hy - 0.075, hz), (hx + sx * 0.024, hy - 0.055, hz), (hx + sx * 0.026, hy + 0.055, hz), (hx + sx * 0.002, hy + 0.075, hz)],
                    0.024, 0.016, s.k.get("handles", CHROME)))

    def bonnet(s):
        k, L = s.k, s.L
        h = k["hood"]        # (back edge, front edge, how much narrower than the shoulders)
        y0, y1, inn = h[0], h[1], h[2]
        pts = []
        n = 14
        for d in (0.0, 2 * GAP):
            right = []
            for i in range(n + 1):
                y = y0 + d + (y1 - y0 - 2 * d) * i / n
                w = L.wid(y) * L.high(y) - L.r(y) - L._round(y, 0.0, L.tail, L.nose) - inn - d
                right.append((w, y))
            # (the front edge follows the nose, the back one the windscreen)
            wf, wb = right[-1][0], right[0][0]
            bf, bb = h[3] if len(h) > 3 else 0.06, h[4] if len(h) > 4 else 0.10
            front = [(wf * math.cos(math.pi * i / 10), y1 - d + bf * math.sin(math.pi * i / 10)) for i in range(1, 10)]
            back = [(-wb * math.cos(math.pi * i / 10), y0 + d + bb * math.sin(math.pi * i / 10)) for i in range(1, 10)]
            pts.append(rounded(right + front + [(-x, y) for x, y in reversed(right)] + back, 0.04, 3))
        z0 = L.bot(y1) + 0.2
        hole = prism(pts[0], "z", z0, 3.0, BLACK)
        s.add("Hood", both(s.body, prism(pts[1], "z", z0, 3.0, INNER)))
        s.hinge["Hood"] = Vector((0, y0 + 0.02, L.over(0, y0 + 0.02) - 0.03))
        cut(s.body, hole)
        s.hood_x = pts[0]
        # under it
        yb = y0 + 0.04
        zb = L.bot(yb) + 0.03
        zt = L.top(yb) - 0.06
        w = L.wid(yb) - 0.12
        s.add("Engine", box((2 * w, 0.03, zt - zb), (0, yb, (zt + zb) / 2), INNER, bevel=0.0))
        s.engine()

    def engine(s):
        L = s.L
        y = (s.yf + s.k["hood"][0]) / 2 + 0.06
        z = L.over(0, y) - 0.12
        e = []
        e.append(box((0.46, 0.5, 0.34), (0.0, y, z - 0.27), IRON, bevel=0.03, segments=1))
        e.append(box((0.3, 0.44, 0.09), (0.0, y, z - 0.07), BRAKE, bevel=0.025, segments=2))
        for i in range(4):
            e.append(box((0.3, 0.014, 0.014), (0.0, y - 0.16 + i * 0.107, z - 0.02), IRON, bevel=0.0))
        e.append(cyl(0.035, 0.03, (0.09, y - 0.15, z - 0.01), BLACK, verts=12, bevel=0.006))
        e.append(cyl(0.12, 0.09, (-0.36, y + 0.05, z - 0.1), TRIM, verts=20, bevel=0.012))
        e.append(tube([(-0.28, y + 0.05, z - 0.1), (-0.2, y + 0.08, z - 0.05), (-0.13, y + 0.02, z - 0.08)], 0.035, TRIM, n=8))
        e.append(box((0.2, 0.26, 0.2), (0.42, y - 0.02, z - 0.2), BLACK, bevel=0.012, segments=1))      # the battery
        e.append(box((0.21, 0.27, 0.03), (0.42, y - 0.02, z - 0.1), SEAT, bevel=0.006, segments=1))
        for sx, c in ((-0.06, BRAKE), (0.06, INNER)):
            e.append(cyl(0.014, 0.03, (0.42 + sx, y - 0.02, z - 0.075), CHROME, verts=8))
            e.append(tube([(0.42 + sx, y - 0.02, z - 0.06), (0.36 + sx, y + 0.12, z - 0.05), (0.3, y + 0.2, z - 0.2)], 0.011, c, n=6))
        e.append(box((0.12, 0.16, 0.13), (-0.42, y - 0.2, z - 0.14), PLATE, bevel=0.025, segments=2))   # washer water
        e.append(cyl(0.025, 0.03, (-0.42, y - 0.2, z - 0.06), HUB, verts=10))
        # belts and pulleys at the front of it, the radiator with its fan before the nose
        for px, pz, pr in ((0.0, -0.3, 0.075), (0.13, -0.16, 0.05), (-0.12, -0.14, 0.045)):
            e.append(cyl(pr, 0.03, (px, y + 0.27, z + pz), HUB, rot=(R90, 0, 0), verts=16, bevel=0.005))
        ry = min(s.L_ / 2 - 0.2, s.yf + s.wr + 0.06)
        rz0, rz1 = L.bot(ry) + 0.06, min(L.over(0, ry), L.over(0, ry - 0.1)) - 0.07
        w = min(0.52, L.wid(ry) - 0.2)
        e.append(box((2 * w, 0.045, rz1 - rz0), (0, ry, (rz0 + rz1) / 2), BLACK, bevel=0.0))
        e.append(box((2 * w + 0.04, 0.055, 0.03), (0, ry, rz1), IRON, bevel=0.006, segments=1))
        for i in range(9):
            e.append(box((0.006, 0.006, rz1 - rz0 - 0.04), (-w + 2 * w * (i + 0.5) / 9, ry + 0.026, (rz0 + rz1) / 2), IRON, bevel=0.0))
        fz = (rz0 + rz1) / 2
        fr = min(0.17, (rz1 - rz0) * 0.42)
        e.append(cyl(0.04, 0.05, (0, ry - 0.05, fz), TRIM, rot=(R90, 0, 0), verts=12))
        for i in range(5):
            a = 2 * math.pi * i / 5
            e.append(box((0.07, 0.008, fr), (math.cos(a) * fr * 0.55, ry - 0.05, fz + math.sin(a) * fr * 0.55), TRIM, bevel=0.0, rot=(0.0, R90 - a, 0.35)))
        # the beam behind the bumper
        e.append(sweep([(-s.L.wid(ry) + 0.16, ry + 0.02, L.bot(ry) + 0.2), (0, ry + 0.07, L.bot(ry) + 0.2), (s.L.wid(ry) - 0.16, ry + 0.02, L.bot(ry) + 0.2)], 0.05, 0.1, IRON))
        s.add("Engine", *e)

    def boot(s):
        if s.k.get("bed"):
            y0, y1, x = s.k["bed"]
            cut(s.body, prism(rounded([(-x, y0), (x, y0), (x, y1), (-x, y1)], 0.03, 2), "z", 0.72, 3.0, BED))
            pts = [(-x + 0.02, 0.655), (x - 0.02, 0.655), (x - 0.02, 3.0), (-x + 0.02, 3.0)]
            board = both(s.body, prism(grow(pts, -2 * GAP), "y", s.L.y0 - 0.5, y0 - 0.005, BLACK))
            cut(s.body, prism(pts, "y", s.L.y0 - 0.5, y0 + 0.005, BLACK))
            z1 = s.L.top(s.L.y0)
            s.add("Trunk", board, box((2 * x - 0.08, 0.02, z1 - 0.70), (0, y0 - 0.02, (z1 + 0.70) / 2), BED, bevel=0.0),
                  box((0.2, 0.02, 0.05), (0, s.L.y0 - 0.004, z1 - 0.09), BLACK, bevel=0.01, segments=1),
                  text("MULE 1500", (0, s.L.y0 - 0.008, z1 - 0.24), 0.15, s.k.get("handles", CHROME), rot=(R90, 0, 0), extrude=0.004))
            s.hinge["Trunk"] = Vector((0, s.L.y0 + 0.03, 0.66))
            s.boot_kind = "board"
        t = s.k.get("trunk")
        if not t:
            return
        L, G = s.L, s.G
        kind = t["kind"]
        s.boot_kind = kind
        if kind == "lid":
            # over the top and down the back
            yh, zb, x = t["y"], t["z"], t["x"]
            pcs = []
            for d in (0.0, 2 * GAP):
                pts = [(-x + d, zb + d), (x - d, zb + d), (x + 0.02 - d, 3.0), (-x - 0.02 + d, 3.0)]
                pcs.append(prism(rounded(pts, 0.06, 3), "y", L.y0 - 0.5, yh - d, BLACK))
            s.add("Trunk", both(s.body, pcs[1]))
            cut(s.body, pcs[0])
            s.hinge["Trunk"] = Vector((0, yh - 0.02, L.over(0, yh - 0.02) - 0.03))
        else:
            # a hatch: the back of the glass house and what's under it
            pts = t["pts"]
            hole = prism(rounded(pts, 0.05, 3), "y", L.y0 - 0.6, t["y"], BLACK)
            piece = prism(rounded(grow(pts, -2 * GAP), 0.048, 3), "y", L.y0 - 0.6, t["y"] - 2 * GAP, BLACK)
            s.add("Trunk", both(s.body, piece, keep=True), both(s.house, piece))
            cut(s.body, hole, keep=True)
            cut(s.house, hole)
            zh = max(p[1] for p in pts)
            s.hinge["Trunk"] = Vector((0, G.ray((0, L.y0 - 5.0, zh - 0.03), (0, 1, 0))[0].y + 0.05 if kind == "hatch" else t["y"], zh - 0.03))
        # the floor of the boot, and what everybody has in it
        yr = L.y0 + 0.1
        zf = t.get("floor", L.bot(s.yr) + 0.16)
        yh = t.get("deep", s.yr + 0.3)
        w = min(L.wid(yr + 0.1), 0.62)
        stuff = [box((2 * w, yh - yr, 0.03), (0, (yh + yr) / 2, zf), CARPET, bevel=0.0),
                 box((0.34, 0.2, 0.16), (0.22, yr + 0.35, zf + 0.09), BRAKE, bevel=0.015, segments=1),
                 box((0.12, 0.03, 0.02), (0.22, yr + 0.35, zf + 0.185), CHROME, bevel=0.005, segments=1),
                 spin([(0.17, -0.06), (0.2, -0.07), (0.27, -0.055), (0.28, 0.0), (0.27, 0.055), (0.2, 0.07), (0.17, 0.06)], RUBBER, axis="z", at=(-0.22, yr + 0.42, zf + 0.09), steps=22),
                 spin([(0.17, -0.04), (0.16, 0.03), (0.06, 0.02), (0.0, 0.03)], HUB, axis="z", at=(-0.22, yr + 0.42, zf + 0.09), steps=18)]
        s.add("Interior", *stuff)

    # ------------------------------------------------ the ends

    def bumpers(s):
        k, L = s.k, s.L
        for name, front in (("BumperF", True), ("BumperR", False)):
            b = k[name]
            sg = 1.0 if front else -1.0
            end = L.y1 if front else L.y0
            z0, z1 = -0.2, b.get("z", 0.0)
            if b.get("bar"):
                # an old-fashioned one: a bar across, on two irons
                pts = L.plan(b["bar"], front, d=0.075, back=0.45)
                pts = [p for p in pts if (p.y - (end - sg * b.get("round", 0.34))) * sg > 0]
                s.add(name, sweep(pts, 0.07, b.get("h", 0.13), b.get("mat", CHROME), bev=0.42))
                s.add(name, sweep([p + Vector((0, 0, 0)) for p in L.plan(b["bar"], front, d=0.114, back=0.45) if (p.y - (end - sg * b.get("round", 0.34) * 0.92)) * sg > 0], 0.014, 0.03, TRIM))
                for x in (-0.42, 0.42):
                    s.add(name, box((0.06, 0.14, 0.05), (x, L.end(x, b["bar"], front) + sg * 0.0, b["bar"]), IRON, bevel=0.0))
                continue
            y = b["y"]
            lo, hi = sorted((y, end + sg * 0.6))
            hole = prism([(lo, z0), (hi, z0), (hi, z1), (lo, z1)], "x", -1.6, 1.6, BLACK)
            g = 2 * GAP
            lo2, hi2 = (lo + g, hi) if front else (lo, hi - g)
            piece = prism([(lo2, z0), (hi2, z0), (hi2, z1 - g), (lo2, z1 - g)], "x", -1.6, 1.6, BLACK)
            o = both(s.body, piece)
            cut(s.body, hole)
            if b.get("dark"):       # the lower part of it in plain plastic
                zd = b["dark"]
                stripe(o, [((0, 0, zd), (0, 0, 1))], lambda c, n: TRIM if c.z < zd else None)
            s.add(name, o)

    def lamps(s):
        """Lamps are pieces of the skin behind clear glass, in a dark surround."""
        k, L = s.k, s.L
        for spec in k["lamps"]:
            part, front, m, shape = spec[0], spec[1], spec[2], spec[3]
            opts = spec[4] if len(spec) > 4 else {}
            for sx in ((1,) if part in ("Grille", "Third") else (1, -1)):
                name = part + (("R" if sx > 0 else "L") if part not in ("Grille", "Third") else "")
                if shape[0] == "round":
                    cx, cz, r = shape[1], shape[2], shape[3]
                    pts = [(cx + r * math.cos(2 * math.pi * i / 24), cz + r * math.sin(2 * math.pi * i / 24)) for i in range(24)]
                else:
                    pts = rounded(shape[1], shape[2] if len(shape) > 2 else 0.02, 3)
                pts = [(x * sx, z) for x, z in pts]
                deep = opts.get("deep", 0.5)
                lo, hi = (L.y1 - deep, L.y1 + 0.4) if front else (L.y0 - 0.4, L.y0 + deep)
                on = opts.get("on")
                src = {"body": s.body, None: None}.get(on, None)
                rim = opts.get("rim", 0.014)
                d = opts.get("d", 0.0035)
                if rim:
                    s.add(name, patch(L, -d * 0.5, prism(grow(pts, rim), "y", lo, hi), opts.get("rimmat", BLACK), "Rim"))
                s.add(name, patch(L, -d, prism(pts, "y", lo, hi), m, "Lens"))
                for b in opts.get("bulbs", []):
                    # (x, z, radius): a bowl with a bright middle
                    bx, bz, br = b[:3]
                    bm_ = b[3] if len(b) > 3 else HEAD
                    c, n = L.ray((bx * sx, (hi if front else lo) * 3, bz), (0, -1 if front else 1, 0))
                    n = (n * 0.5 + Vector((0, 1 if front else -1, 0)) * 0.5).normalized()
                    a = spin([(br * 1.14, -0.004), (br * 1.14, 0.009), (br, 0.012), (br * 0.9, 0.005)], CHROME, axis="z", steps=20)
                    q = spin([(br * 0.92, 0.004), (br * 0.75, 0.013), (br * 0.4, 0.02), (0.0, 0.022)], bm_, axis="z", steps=18, smooth=80)
                    for o in (a, q):
                        o.rotation_mode = "QUATERNION"
                        o.rotation_quaternion = Vector((0, 0, 1)).rotation_difference(n)
                        o.location = c
                    s.add(name, a, q)
                if shape[0] == "round" and opts.get("dome", True):
                    c, n = L.ray((cx * sx, (hi if front else lo) * 3, cz), (0, -1 if front else 1, 0))
                    # glass that stands out a little, in a chrome ring
                    q = Vector((0, 1 if front else -1, 0))
                    n = (n * 0.4 + q * 0.6).normalized()
                    a = spin([(r * 1.02, -0.02), (r * 1.1, 0.012), (r * 1.02, 0.024), (r * 0.95, 0.014)], opts.get("ring", CHROME), axis="z", steps=26)
                    b = spin([(r * 0.97, 0.008), (r * 0.8, 0.024), (r * 0.5, 0.036), (0.0, 0.042)], m, axis="z", steps=22, smooth=80)
                    for o in (a, b):
                        o.rotation_mode = "QUATERNION"
                        o.rotation_quaternion = Vector((0, 0, 1)).rotation_difference(n)
                        o.location = c
                    s.add(name, a, b)

    def grille(s):
        k, L = s.k, s.L
        for g in k.get("grilles", []):
            part, front = g.get("part", "Grille"), g.get("front", True)
            pts = rounded(g["pts"], g.get("r", 0.025), 3)
            lo, hi = (L.y1 - 0.5, L.y1 + 0.4) if front else (L.y0 - 0.4, L.y0 + 0.5)
            s.add(part, patch(L, -0.003, prism(pts, "y", lo, hi), g.get("mat", BLACK), "Mesh"))
            xs, zs = [p[0] for p in g["pts"]], [p[1] for p in g["pts"]]
            z0, z1 = min(zs), max(zs)
            n = g.get("bars", 4)
            m = g.get("barmat", CHROME)
            for i in range(n):
                z = z0 + (z1 - z0) * (i + 0.5) / n
                # how wide it is at this height
                cross = []
                q = g["pts"]
                for j in range(len(q)):
                    a, b = q[j], q[(j + 1) % len(q)]
                    if (a[1] - z) * (b[1] - z) < 0:
                        cross.append(a[0] + (b[0] - a[0]) * (z - a[1]) / (b[1] - a[1]))
                if len(cross) < 2:
                    continue
                x0 = max(cross) - 0.015
                line = [Vector((x0 * (1 - j / 4), L.end(x0 * (1 - j / 4), z, front) + (0.006 if front else -0.006), z)) for j in range(9)]
                s.add(part, sweep(line, 0.012, g.get("bar_h", 0.012), m, bev=0.0))
            for j in range(g.get("posts", 0)):
                x = min(xs) + (max(xs) - min(xs)) * (j + 1) / (g["posts"] + 1)
                s.add(part, box((0.012, 0.014, (z1 - z0) * 0.9), (x, L.end(x, (z0 + z1) / 2, front) + (0.004 if front else -0.004), (z0 + z1) / 2), m, bevel=0.0))
            if g.get("frame"):
                loop = [Vector((x, L.end(x, z, front) + (0.004 if front else -0.004), z)) for x, z in pts]
                s.add(part, tube(loop, g["frame"], g.get("framemat", CHROME), n=5, closed=True, up=Vector((0, 1, 0))))
        if k.get("badge"):
            x, z, r = 0.0, k["badge"], 0.035
            y = L.end(0, z, True)
            s.add("Grille", spin([(r, -0.006), (r, 0.008), (r * 0.8, 0.012), (r * 0.7, 0.008), (0.0, 0.01)], CHROME, axis="y", at=(0, y, z), steps=18))
            s.add("Grille", text("F", (0, y + 0.012, z), 0.042, INK, rot=(R90, 0, math.pi), extrude=0.002))

    def mirrors(s):
        k, L, G = s.k, s.L, s.G
        y, z = k["mirror"]
        for sx, sd in ((1, "R"), (-1, "L")):
            x = G.side(y, z, sx) if G.top(y) - G.r(y) > z else L.side(y, L.top(y) - 0.08, sx) - sx * 0.03
            m = k.get("mirrormat", s.paint)
            head = box((0.2, 0.09, 0.13), (x + sx * 0.17, y + 0.01, z + 0.05), m, bevel=0.038, segments=3, rot=(0, 0, sx * -0.12))
            s.add("Mirror" + sd, sweep([(x - sx * 0.02, y + 0.02, z), (x + sx * 0.06, y + 0.015, z + 0.01), (x + sx * 0.12, y + 0.01, z + 0.035)], 0.05, 0.03, TRIM), head,
                  box((0.155, 0.006, 0.095), (x + sx * 0.172, y - 0.036, z + 0.05), MIRROR, bevel=0.0, rot=(0, 0, sx * -0.12)))
            s.child["Mirror" + sd] = "DoorF" + sd

    # ------------------------------------------------ inside

    def inside(s):
        k, L, G = s.k, s.L, s.G
        i = k["inside"]
        zf = L.bot(0) + T + 0.012
        y0, y1 = i["floor"]
        w = L.wid(0) - 0.1
        p = [box((2 * w, y1 - y0, 0.025), (0, (y0 + y1) / 2, zf), CARPET, bevel=0.0)]
        # the tunnel down the middle, with the gear lever and the handbrake
        yd = i["dash"]
        p.append(box((0.24, yd - i["front"] + 0.55, 0.2), (0, (yd + i["front"]) / 2 - 0.12, zf + 0.09), INNER, bevel=0.03, segments=2))
        gy = i["front"] + 0.3
        p.append(cyl(0.011, 0.16, (0, gy, zf + 0.26), CHROME, rot=(-0.2, 0, 0), verts=8))
        p.append(finish(spin([(0.0, -0.028), (0.02, -0.02), (0.028, 0.0), (0.02, 0.02), (0.0, 0.028)], BLACK, axis="z", at=(0, gy + 0.016, zf + 0.345), steps=12)))
        p.append(box((0.03, 0.2, 0.03), (0.0, i["front"] + 0.02, zf + 0.23), TRIM, bevel=0.01, segments=1, rot=(0.3, 0, 0)))
        sw = i.get("w", 0.5)
        sx = i.get("x", 0.37)
        zs = i["seat"]
        for x in (-sx, sx):
            p += seat(x, i["front"], zs, sw, i.get("h", 0.6))
        for y, x, w_, *z in i.get("rows", []):
            p += seat(x, y, z[0] if z else zs + 0.02, w_, i.get("h", 0.6) * 0.95)
        # the dashboard: a slab under the windscreen, a hood over the dials, vents, a radio, a glovebox
        zd = L.top(yd) - 0.02
        wd = G.wid(yd) - 0.07
        p.append(box((2 * wd, 0.36, 0.2), (0, yd + 0.05, zd - 0.12), TRIM, bevel=0.06, segments=3))
        p.append(box((2 * wd - 0.1, 0.03, 0.07), (0, yd - 0.125, zd - 0.13), SEAT2, bevel=0.01, segments=1))
        p.append(box((0.4, 0.18, 0.075), (-sx, yd - 0.03, zd + 0.005), INNER, bevel=0.03, segments=2))
        for dx in (-0.08, 0.08):
            p.append(spin([(0.062, 0.004), (0.062, -0.008), (0.054, -0.01), (0.052, -0.002), (0.0, -0.002)], CHROME, axis="y", at=(-sx + dx, yd - 0.122, zd - 0.02), steps=18))
            p.append(cyl(0.05, 0.004, (-sx + dx, yd - 0.122, zd - 0.02), PLATE, rot=(R90, 0, 0), verts=18))
            p.append(box((0.005, 0.004, 0.045), (-sx + dx + 0.012, yd - 0.126, zd - 0.012), BRAKE, bevel=0.0, rot=(0, 0.7, 0)))
        p.append(box((0.2, 0.02, 0.055), (0, yd - 0.137, zd - 0.06), BLACK, bevel=0.005, segments=1))
        for dx in (-0.08, 0.08):
            p.append(cyl(0.012, 0.016, (dx, yd - 0.15, zd - 0.06), CHROME, rot=(R90, 0, 0), verts=10))
        for dx in (-0.055, 0.055):
            p.append(box((0.09, 0.02, 0.05), (dx, yd - 0.127, zd + 0.0), BLACK, bevel=0.005, segments=1))
            for j in range(3):
                p.append(box((0.08, 0.006, 0.005), (dx, yd - 0.138, zd - 0.014 + j * 0.014), HUB, bevel=0.0))
        p.append(box((0.3, 0.015, 0.09), (sx, yd - 0.135, zd - 0.17), INNER, bevel=0.01, segments=1))
        p.append(box((0.05, 0.012, 0.014), (sx, yd - 0.145, zd - 0.145), CHROME, bevel=0.003, segments=1))
        # pedals
        for j, dx in enumerate((-0.09, 0.0, 0.1)):
            p.append(box((0.05, 0.015, 0.08), (-sx + dx, yd + 0.06, zf + 0.12), BLACK, bevel=0.005, segments=1, rot=(-0.5, 0, 0)))
        # the wheel and its column
        wy, wz = yd - 0.27, zd - 0.025
        tl = math.radians(62)
        s.add("SteeringWheel", steering(-sx, wy, wz, 0.18, 62.0))
        s.hinge["SteeringWheel"] = None
        p.append(tube([(-sx, wy + 0.01, wz - 0.005), (-sx, yd + 0.02, zd - 0.13)], 0.028, TRIM, n=8))
        for e, l in ((1, 0.12), (-1, 0.11)):
            p.append(tube([(-sx, wy + 0.07, wz - 0.03), (-sx + e * l, wy + 0.055, wz - 0.01)], 0.007, TRIM, n=6))
        # the mirror on the windscreen, sun visors
        F = k["windows"]["F"]
        yt = min(F)
        my = yt + 0.02
        mz = G.top(my) - 0.12
        p.append(box((0.22, 0.03, 0.065), (0, my, mz), TRIM, bevel=0.014, segments=2))
        p.append(box((0.2, 0.004, 0.05), (0, my - 0.016, mz), MIRROR, bevel=0.0))
        p.append(beam((0, my + 0.01, mz), (0, my + 0.03, G.top(my + 0.03) - T), 0.016, TRIM))
        for x in (-0.32, 0.32):
            p.append(box((0.34, 0.012, 0.13), (x, yt - 0.03, G.top(yt - 0.03) - 0.06), SEAT2, bevel=0.005, segments=1, rot=(math.radians(62), 0, 0)))
        # the lining under the roof
        ys = [y for y in G.stations() if yt - 0.05 > y > (max(k["windows"]["B"]) if "B" in k["windows"] and len(k["windows"]["B"]) == 2 else G.y0 + 0.2)]
        if ys:
            n = 8
            a, b = ys[0], ys[-1]
            v, f = [], []
            for q in range(n + 1):
                y = a + (b - a) * q / n
                x1 = G.wid(y) * G.high(y) - 0.05
                for r in range(5):
                    x = x1 * (r / 2 - 1)
                    v.append((x, y, G.top(y) - T - 0.012 - (0.03 if r in (0, 4) else 0)))
            for q in range(n):
                for r in range(4):
                    f.append((q * 5 + r, q * 5 + r + 1, q * 5 + r + 6, q * 5 + r + 5))
            me = bpy.data.meshes.new("Lining")
            me.from_pydata(v, [], f)
            o = bpy.data.objects.new("Lining", me)
            bpy.context.collection.objects.link(o)
            set_mat(o, SEAT2)
            for q in me.polygons:
                q.use_smooth = True
            p.append(o)
        # the posts between the doors
        for y in i.get("posts", []):
            for e in (-1, 1):
                pth = []
                for z in (L.top(y) - 0.5, L.top(y) - 0.25, L.top(y), (L.top(y) + G.top(y)) / 2, G.top(y) - 0.07):
                    lof = L if z < L.top(y) - 0.04 else G
                    pth.append((lof.side(y, z, e) - e * 0.075, y, z))
                p.append(sweep(pth, 0.03, 0.075, INNER, up=Vector((e, 0, 0))))
        # the shelf behind the back seats
        if i.get("shelf"):
            a, b = i["shelf"]
            w = G.wid((a + b) / 2) - 0.08
            p.append(box((2 * w, b - a, 0.02), (0, (a + b) / 2, L.top(b) - 0.05), INNER, bevel=0.0))
            for x in (-0.4, 0.4):
                p.append(cyl(0.07, 0.012, (x, (a + b) / 2, L.top(b) - 0.036), BLACK, verts=16))
        s.add("Interior", *p)

    # ------------------------------------------------ the small things

    def details(s):
        k, L, G = s.k, s.L, s.G
        r = s.wr
        for y, t in ((s.yf, "F"), (s.yr, "R")):
            for sx, sd in ((1, "R"), (-1, "L")):
                x = L.side(y, r + 0.08 if False else min(r * 2 + 0.05, L.top(y) - 0.1), sx) - sx * k.get("tuck", 0.125)
                s.add("Wheel" + t + sd, wheel(r, x, y, "W", k.get("wheels", "five"), k.get("tyre_w", 0.215), tyre=k.get("tyre", 0.33)))
                s.hinge["Wheel" + t + sd] = None
                s.add("Arches", well(L, y, r + 0.06, r + 0.012, sx))
                if k.get("lips", True):
                    s.add("Arches", lip(L, y, r + 0.06, r + 0.012, sx, s.paint if k.get("lips") == "paint" else TRIM, w=k.get("lip_w", 0.035), out=k.get("lip_out", 0.01), h=0.02))
        # axles and the exhaust under the floor
        for y in (s.yf, s.yr):
            s.add("Arches", tube([(-L.wid(y) + 0.3, y, r), (L.wid(y) - 0.3, y, r)], 0.035, IRON, n=8))
        ex = k.get("exhaust", [0.45])
        for x in ex:
            z = L.bot(L.y0 + 0.25) - 0.005
            s.add("Exhaust", spin([(0.032, -0.3), (0.034, 0.0), (0.036, 0.02), (0.028, 0.02), (0.028, -0.1)], CHROME, axis="y", sx=-1.0, at=(x, L.y0 + 0.02 - k.get("pipe", 0.0), z), steps=14))
        s.add("Exhaust", box((0.34, 0.5, 0.12), (ex[0] * 0.7, L.y0 + 0.62, L.bot(L.y0 + 0.62) - 0.02), IRON, bevel=0.04, segments=2),
              tube([(ex[0] * 0.7, L.y0 + 0.85, L.bot(0) - 0.01), (0.12, 0.2, L.bot(0) - 0.01), (0.1, s.yf - 0.3, L.bot(0) + 0.02)], 0.025, IRON, n=8))
        # number plates
        zf, zr = k["plates"]
        s.add("BumperF", *plate(k["plate"], 0, L.end(0, zf, True) + 0.012 + k.get("plate_out", 0.0), zf, True))
        on = k.get("plate_on", "BumperR")
        s.add(on, *plate(k["plate"], 0, L.end(0, zr, False) - 0.012 - (k.get("plate_out", 0.0) if on == "BumperR" else 0.0), zr, False))
        # the black cowl at the foot of the windscreen, and the wipers resting on the glass
        F = k["windows"]["F"]
        yb = max(F)
        w = G.wid(yb) * G.high(yb)
        h = k["hood"]
        wh, bb = L.wid(h[0]) * L.high(h[0]) - L.r(h[0]) - h[2], h[4] if len(h) > 4 else 0.10
        cw = min(w, wh) - 0.01
        a = [(cw * math.cos(math.pi * i / 12), h[0] - GAP + bb * math.sin(math.pi * i / 12) * 0.985) for i in range(13)]
        s.add("Body", patch(L, -0.003, prism(a + [(-cw, yb - 0.16), (cw, yb - 0.16)], "z", L.top(yb) - 0.2, 3.0), TRIM, "Cowl"))
        for i in range(9):
            for e in (-1, 1):
                x = e * (0.12 + i * (cw - 0.2) / 9)
                y = h[0] - 0.03 + bb * math.sqrt(max(0.0, 1 - (x / wh) ** 2)) * 0.9
                s.add("Body", box((0.035, 0.05, 0.004), (x, y, L.over(x, y) + 0.004), BLACK, bevel=0.0))
        wip = []
        for x0, x1 in ((-0.12, -w * 0.86), (w * 0.7, 0.02)):
            pts = []
            for i in range(7):
                t = i / 6
                x = x0 + (x1 - x0) * t
                y = yb - 0.035 - 0.05 * t
                c, n = G.ray((x, G.shift(y, x), 5.0), (0, 0, -1))
                pts.append(c + n * 0.016)
            wip.append(sweep(pts, 0.016, 0.016, BLACK))
            q = pts[2]
            c = G.ray((x0, G.shift(yb + 0.03, x0), 5.0), (0, 0, -1))[0]
            wip.append(sweep([c + Vector((0, 0.0, 0.012)), (c + q) / 2 + Vector((0, 0, 0.022)), pts[3] + Vector((0, 0, 0.012))], 0.013, 0.01, BLACK))
        s.add("Wipers", *wip)
        # the flap over the filler
        if k.get("flap"):
            y, z = k["flap"]
            a = rounded([(y - 0.075, z - 0.065), (y + 0.075, z - 0.065), (y + 0.075, z + 0.065), (y - 0.075, z + 0.065)], 0.02, 3)
            s.add("Body", patch(L, -0.0015, prism(grow(a, 0.006), "x", 0.4, 1.4), BLACK, "Line"), patch(L, -0.003, prism(a, "x", 0.4, 1.4), s.paint, "Flap"))
        # the strip along the bottom of the windows, and mouldings along the doors
        if k.get("strip"):
            for sx, sd in ((1, "R"), (-1, "L")):
                for part, y0, y1 in s.along_doors(*k["strip"], sd, "Roof"):
                    pts = []
                    for i in range(9):
                        y = y0 + (y1 - y0) * i / 8
                        z = s.belt(y) - 0.004
                        pts.append((G.side(y, z, sx) + sx * 0.004, y, z))
                    s.add(part, sweep(pts, 0.012, 0.018, k.get("stripmat", CHROME), bev=0.0))
        for m in k.get("mouldings", []):
            y0, y1, z, h, mt = m
            for sx, sd in ((1, "R"), (-1, "L")):
                lo, hi = sorted((sx * 0.4, sx * 1.5))
                for part, q0, q1 in s.along_doors(y0, y1, sd, "Body"):
                    s.add(part, patch(L, -0.008, prism(rounded([(q0, z), (q1, z), (q1, z + h), (q0, z + h)], min(h * 0.45, 0.02), 2), "x", lo, hi), mt, "Mould", thin=0.012))
        for f in k.get("extras", []):
            f(s)

    def along_doors(s, y0, y1, sd, rest):
        """Cuts something that runs along the car's side where the doors are, so it goes with them."""
        out, left = [], [(y0, y1)]
        for d in s.k.get("doors", []):
            tag, b, f = d[:3]
            q0, q1 = max(y0, b + 2 * GAP), min(y1, f - 2 * GAP)
            if q1 - q0 > 0.05:
                out.append(("Door" + tag + sd, q0, q1))
                left = [seg for a0, a1 in left for seg in ((a0, min(a1, b)), (max(a0, f), a1)) if seg[1] - seg[0] > 0.05]
        return out + [(rest, a, b) for a, b in left]

    def glass(s):
        for name, c in s.win.items():
            o = patch(s.G, 0.013, c, GLASS, name)
            s.add(name, o)
            tag = name[4:]
            if tag in ("FL", "FR", "RL", "RR") and "Door" + tag in s.parts:
                s.child[name] = "Door" + tag
            elif name == "PaneB" and getattr(s, "boot_kind", "") in ("hatch", "gate"):
                s.child[name] = "Trunk"

    # ------------------------------------------------ all of it

    def under(s):
        """Paint is for what you see; the bottom is dark."""
        for o in [s.body] + s.parts.get("BumperF", [])[:1] + s.parts.get("BumperR", [])[:1]:
            if s.paint.name not in [m.name for m in o.data.materials]:
                continue
            stripe(o, [], lambda c, n: TRIM if n.z < -0.75 and c.z < s.L.bot(max(s.L.y0, min(s.L.y1, c.y))) + 0.05 else None)

    def notes(s):
        """What the game has to know, in Godot's axes (-z is ahead): sizes, wheels, where people sit."""
        k, i = s.k, s.k["inside"]
        sx, zs = i.get("x", 0.37), i["seat"]
        # (where somebody's hips go: on the cushion, a hand's breadth from the back)
        seats = [[-sx, zs, -(i["front"] - 0.30)], [sx, zs, -(i["front"] - 0.30)]]
        for y, x, w, *z in i.get("rows", []):
            for e in ((-w * 0.27, w * 0.27) if w > 0.8 else (0.0,)):
                seats.append([x + e, z[0] if z else zs + 0.02, -(y - 0.30)])
        ys = [s.G.y0 + (s.G.y1 - s.G.y0) * j / 40 for j in range(41)]
        out = dict(l=k["L"], w=k["W"], wr=s.wr, front=-s.yf, rear=-s.yr, body=s.L.top(0.0), roof=max(s.G.top(y) for y in ys), seats=seats,
                   dash=[-(i["dash"] - 0.12), s.L.top(i["dash"])], tail=[s.L.top(s.L.y0 + 0.22), -s.L.y0],
                   pipes=[[x, s.L.bot(s.L.y0) + 0.0, -s.L.y0] for x in k.get("exhaust", [0.45])])
        # the box round the glass house, halfway up it
        zm = (out["body"] + out["roof"]) / 2
        inn = [y for y in ys if s.G.top(y) > zm]
        ym = (inn[0] + inn[-1]) / 2
        out["cab"] = [2 * abs(s.G.side(ym, zm, 1)), out["roof"], inn[-1] - inn[0], -ym]
        if "bed" in k:
            b = k["bed"]
            out["bed"] = [-b[1], -b[0], b[2], 0.70, s.L.top(b[0] + 0.3)]
        return out

    def far(s):
        """The whole car as one plain mesh of a thousand triangles or so, lit like the real one."""
        k = s.k
        L, G = s.L.coarse(), s.G.coarse()
        out = [L.mesh(0.0, s.paint)]
        house = G.mesh(0.0, s.paint)
        cut(house, L.mesh(0.0, s.paint))
        out.append(house)
        # what's low is dark
        dark = max([k[b].get("dark", 0.0) for b in ("BumperF", "BumperR")] + [L.bot(0) + 0.06])
        stripe(out[0], [((0, 0, dark), (0, 0, 1))], lambda c, n: TRIM if c.z < dark else None)
        # windows
        w = k["windows"]

        def across(pts, axis, lo, hi, m, on, d=0.004):
            out.append(patch(on, -d, prism(pts, axis, lo, hi), m, "Far"))
        for key in ("F", "B"):
            if key not in w:
                continue
            if len(w[key]) == 2:
                y0, y1 = min(w[key]), max(w[key])
                right = [(G.wid(y) * G.high(y) - G.r(y) * 0.75, y) for y in (y0, (y0 + y1) / 2, y1)]
                pts = [(x, G.shift(y, x)) for x, y in right] + [(0, G.shift(y1, 0))] + [(-x, G.shift(y, x)) for x, y in reversed(right)] + [(0, G.shift(y0, 0))]
                across(pts, "z", s.L.top(0) + 0.0, 3.0, GLASS, G)
            else:
                across(w[key], "y", G.y0 - 0.5, G.y0 + 0.4, GLASS, G)
        for tag, y0, y1, *more in w.get("side", []):
            pts = s.side_window(y0, y1)
            n = len(pts) // 2
            keep = [0, n - 1] + [n, n + (n - 1) // 3, n + 2 * (n - 1) // 3, 2 * n - 1]
            across([pts[i] for i in keep], "x", -2.0, 2.0, GLASS, G)
        # wheels in their arches
        for y in (s.yf, s.yr):
            r = s.wr + 0.06
            pts = [(y + r * math.cos(2 * math.pi * i / 14), s.wr + 0.012 + r * math.sin(2 * math.pi * i / 14)) for i in range(14)]
            across(pts, "x", -2.0, 2.0, BLACK, L, 0.006)
            for sx in (1, -1):
                hw = k.get("tyre_w", 0.215) / 2
                # (its outside just proud of the dark of the arch)
                x = s.L.side(y, s.wr, sx) - sx * (hw - 0.02)
                out.append(spin([(0.0, -hw), (s.wr, -hw), (s.wr, hw * 0.9), (s.wr * 0.7, hw)], RUBBER, at=(x, y, s.wr), sx=sx, steps=12))
                out.append(spin([(s.wr * 0.7, hw), (s.wr * 0.3, hw * 0.8), (0.0, hw * 0.95)], k.get("farhub", HUB), at=(x, y, s.wr), sx=sx, steps=12))
        # lamps, the grille, plates, bumpers that stand out
        for spec in k["lamps"]:
            part, front, m, shape = spec[0], spec[1], spec[2], spec[3]
            opts = spec[4] if len(spec) > 4 else {}
            if m in (LAMPBACK, HEAD) and front and part == "Headlight":
                m = HEAD
            elif not (part == "TailLight" and m in (TAILDARK, TAIL) and opts.get("rim", 1)):
                continue
            else:
                m = TAIL
            if shape[0] == "round":
                pts = [(shape[1] + shape[3] * math.cos(2 * math.pi * i / 8), shape[2] + shape[3] * math.sin(2 * math.pi * i / 8)) for i in range(8)]
            else:
                pts = shape[1]
            deep = opts.get("deep", 0.5)
            lo, hi = (L.y1 - deep, L.y1 + 0.4) if front else (L.y0 - 0.4, L.y0 + deep)
            for sx in (1, -1):
                across([(x * sx, z) for x, z in pts], "y", lo, hi, m, L, 0.008)
        for g in k.get("grilles", []):
            if g.get("part", "Grille") == "Grille":
                across(g["pts"], "y", L.y1 - 0.4, L.y1 + 0.4, TRIM, L, 0.006)
        for name, front in (("BumperF", True), ("BumperR", False)):
            b = k[name]
            if b.get("bar"):
                pts = [p for p in s.L.plan(b["bar"], front, d=0.075, back=0.45) if (p.y - ((L.y1 if front else L.y0) - (1 if front else -1) * b.get("round", 0.34))) * (1 if front else -1) > 0]
                out.append(sweep(pts[::4] + [pts[-1]], 0.07, b.get("h", 0.13), b.get("mat", CHROME), bev=0.0))
        zf, zr = k["plates"]
        for z, front in ((zf, True), (zr, False)):
            sg = 1 if front else -1
            y = s.L.end(0, z, front) + sg * (0.02 + k.get("plate_out", 0.0))
            out.append(box((0.5, 0.01, 0.12), (0, y, z), PLATE, bevel=0.0))
        for sx in (1, -1):
            y, z = k["mirror"]
            x = s.G.side(y, z, sx) if s.G.top(y) - s.G.r(y) > z else s.L.side(y, s.L.top(y) - 0.08, sx)
            out.append(box((0.3, 0.08, 0.12), (x + sx * 0.12, y, z + 0.05), k.get("mirrormat", s.paint), bevel=0.0))
        s.far_out, s.Lc, s.Gc = out, L, G
        for f in k.get("far_extras", []):
            f(s)
        o = join(out, s.kind + "_far")
        o.data.use_auto_smooth = True
        o.data.auto_smooth_angle = math.radians(40)
        return shade(o, [s.L, s.G], loose=0.12)

    def build(s):
        reset()
        s.shells()
        s.windows()
        s.doors()
        s.bonnet()
        s.boot()
        s.bumpers()
        s.under()
        s.glass()
        s.lamps()
        s.grille()
        s.mirrors()
        s.inside()
        s.details()
        kill(s.thick)
        s.add("Body", s.body)
        s.add("Roof", s.house)
        done = {}
        for name, objs in s.parts.items():
            at = s.hinge.get(name, Vector((0, 0, 0)))
            if at is None:         # (its own origin stays: a wheel, the steering wheel)
                o = objs[0]
                o.name = name
                o.data.name = name
            else:
                o = join(objs, name, at)
            if name in ("Body", "Roof", "Hood", "Trunk", "BumperF", "BumperR") or name.startswith(("Door", "Pane", "Headlight", "TailLight", "Grille")):
                shade(o, [s.L, s.G])
            done[name] = o
        for name, up in s.child.items():
            if name in done and up in done:
                bpy.context.view_layer.update()
                done[name].parent = done[up]
                done[name].matrix_parent_inverse = done[up].matrix_world.inverted()
        return done


def mirror_pts(pts):
    return pts + [(-x, z) for x, z in reversed(pts)]


KINDS = {}

KINDS["car_sedan"] = dict(
    L=4.5, W=1.80, wr=0.325, yf=1.40, yr=-1.32, plate="NOT ME", lips="paint",
    body=dict(top=[(-2.25, 0.90), (-2.0, 0.955), (-1.5, 0.975), (-0.4, 0.955), (0.9, 0.925), (1.5, 0.865), (2.0, 0.765), (2.25, 0.69)],
              bot=[(-2.25, 0.33), (-1.9, 0.245), (-1.0, 0.215), (1.2, 0.215), (1.9, 0.235), (2.25, 0.28)],
              wid=[(-2.25, 0.81), (-1.75, 0.875), (-1.3, 0.905), (-0.5, 0.89), (0.5, 0.89), (1.4, 0.90), (1.9, 0.865), (2.25, 0.80)],
              mid=0.60, low=0.93, high=[(-2.25, 0.94), (0, 0.955), (2.25, 0.93)], crown=[(-2.25, 0.02), (-1.5, 0.03), (1.0, 0.05), (2.25, 0.03)],
              r=[(-2.25, 0.07), (0, 0.06), (1.6, 0.09), (2.25, 0.08)], nose=0.30, tail=0.24, nosev=0.10, tailv=0.09, bow=0.09, crease=(lambda y: 0.80 - 0.02 * y, 0.012), step=0.12),
    glass=dict(y0=-1.95, y1=1.32, lean=0.36, inset=0.045, r=0.065, crown=0.03, bow=0.09, step=0.1,
               top=[(-1.95, 0.78), (-1.55, 1.03), (-1.0, 1.335), (-0.55, 1.445), (-0.05, 1.462), (0.30, 1.42), (1.0, 0.97), (1.32, 0.75)]),
    windows=dict(F=(1.12, 0.36), B=(-1.54, -0.87), side=[("F", -0.21, 0.80), ("R", -1.10, -0.29)]),
    doors=[("F", -0.25, 0.86), ("R", -1.17, -0.25)],
    hood=(1.05, 2.06, 0.015),
    trunk=dict(kind="lid", y=-1.62, z=0.585, x=0.62, deep=-1.0, floor=0.36),
    BumperF=dict(z=0.505, y=1.80, dark=0.33), BumperR=dict(z=0.555, y=-1.73, dark=0.36),
    lamps=[("Headlight", True, LAMPBACK, ("poly", [(0.42, 0.555), (0.93, 0.60), (0.93, 0.705), (0.50, 0.675)], 0.03),
            dict(deep=0.42, bulbs=[(0.545, 0.62, 0.042), (0.655, 0.632, 0.036)])),
           ("Headlight", True, AMBER, ("poly", [(0.80, 0.605), (0.93, 0.615), (0.93, 0.69), (0.805, 0.68)], 0.02), dict(rim=0.0, d=0.006, deep=0.42)),
           ("BumperF", True, LAMPBACK, ("poly", [(0.60, 0.385), (0.84, 0.385), (0.84, 0.445), (0.57, 0.445)], 0.02), dict(rim=0.008, bulbs=[(0.65, 0.415, 0.024)])),
           ("TailLight", False, TAILDARK, ("poly", [(0.46, 0.69), (0.95, 0.66), (0.95, 0.83), (0.58, 0.83)], 0.03)),
           ("TailLight", False, TAIL, ("poly", [(0.60, 0.755), (0.93, 0.755), (0.93, 0.81), (0.62, 0.81)], 0.012), dict(rim=0, d=0.006)),
           ("TailLight", False, AMBER, ("poly", [(0.66, 0.695), (0.80, 0.688), (0.80, 0.735), (0.66, 0.74)], 0.01), dict(rim=0, d=0.006)),
           ("TailLight", False, HEAD, ("poly", [(0.50, 0.705), (0.62, 0.698), (0.62, 0.742), (0.53, 0.742)], 0.01), dict(rim=0, d=0.006)),
           ("BumperR", False, TAIL, ("poly", [(0.62, 0.42), (0.80, 0.42), (0.80, 0.45), (0.62, 0.45)], 0.01), dict(rim=0.006))],
    grilles=[dict(pts=[(-0.37, 0.56), (0.37, 0.56), (0.42, 0.665), (-0.42, 0.665)], bars=4, frame=0.008),
             dict(part="BumperF", pts=[(-0.5, 0.30), (0.5, 0.30), (0.44, 0.38), (-0.44, 0.38)], bars=2, barmat=TRIM)],
    badge=0.615, mirror=(0.70, 0.97), plates=(0.445, 0.74), plate_on="Trunk",
    inside=dict(floor=(-1.15, 1.0), dash=0.60, front=0.12, seat=0.50, rows=[(-0.60, 0.0, 1.2)], posts=[-0.25], shelf=(-1.5, -1.08)),
    strip=(-1.12, 0.80), flap=(-1.62, 0.80), exhaust=[0.5], wheels="five",
)


def taxi_things(s):
    G, L = s.G, s.L
    y = -0.15
    z = G.top(y) + 0.10
    s.add("TaxiSign", box((0.62, 0.2, 0.17), (0, y, z + 0.03), SIGN, bevel=0.05), box((0.66, 0.24, 0.03), (0, y, z - 0.06), BLACK, bevel=0.01),
          text("TAXI", (0, y + 0.101, z + 0.03), 0.125, INK, rot=(R90, 0, math.pi)), text("TAXI", (0, y - 0.101, z + 0.03), 0.125, INK, rot=(R90, 0, 0)))
    for sx, sd in ((1, "R"), (-1, "L")):
        lo, hi = sorted((sx * 0.4, sx * 1.5))
        for d in s.k["doors"]:
            n = int((d[2] - d[1]) / 0.12)
            for i in range(n):
                y0 = max(d[1] + (d[2] - d[1]) * i / n, d[1] + 0.012)
                y1 = min(d[1] + (d[2] - d[1]) * (i + 1) / n, d[2] - 0.012)
                z0 = 0.56 + (0.055 if i % 2 else 0.0)
                s.add("Door" + d[0] + sd, patch(L, -0.0025, prism([(y0, z0), (y1, z0), (y1, z0 + 0.055), (y0, z0 + 0.055)], "x", lo, hi), CHECK, "Check"))


KINDS["car_taxi"] = dict(KINDS["car_sedan"], paint=TAXI, plate="TAXI 7", extras=[taxi_things], wheels="cap", lips=True,
                         far_extras=[lambda s: s.far_out.append(box((0.62, 0.2, 0.2), (0, -0.15, s.G.top(-0.15) + 0.12), SIGN, bevel=0.0)),
                                     lambda s: s.far_out.append(patch(s.Lc, -0.004, prism([(-1.1, 0.585), (0.8, 0.585), (0.8, 0.64), (-1.1, 0.64)], "x", -2, 2), CHECK, "Far"))])

POLICE = mat("PolicePaint", "#23262E", 0.25, 0.25)
SIREN_R = mat("SirenRed", "#FF2A2A", 0.15, emit="#FF2020")
SIREN_B = mat("SirenBlue", "#2A6BFF", 0.15, emit="#2060FF")
for m_ in (SIREN_R, SIREN_B):
    m_.node_tree.nodes["Principled BSDF"].inputs["Emission Strength"].default_value = 0.6


def polite_things(s):
    """The most polite officers in the archipelago."""
    G, L = s.G, s.L
    y = -0.08
    z = G.top(y) + 0.055
    s.add("Siren", box((1.12, 0.2, 0.05), (0, y, z), BLACK, bevel=0.015, segments=2), box((0.16, 0.17, 0.09), (0, y, z + 0.06), HUB, bevel=0.02, segments=2))
    for sx, m in ((-1, SIREN_R), (1, SIREN_B)):
        s.add("Siren", box((0.44, 0.18, 0.1), (sx * 0.31, y, z + 0.065), m, bevel=0.035, segments=3))
    for x in (-0.45, 0.45):
        s.add("Siren", box((0.05, 0.16, 0.08), (x, y, z - 0.045), BLACK, bevel=0.0))
    # white doors with their motto
    white = lambda c, n: PAINT2 if abs(n.z) < 0.9 else None  # noqa: E731
    for d in ("DoorFL", "DoorFR", "DoorRL", "DoorRR"):
        for o in s.parts[d][:1]:
            i = [m.name for m in o.data.materials].index(s.paint.name)
            o.data.materials[i] = PAINT2
    for sx, sd in ((1, "R"), (-1, "L")):
        yy = 0.32
        x = L.side(yy, 0.62, sx)
        nx = L.ray((sx * 4, yy, 0.62), (-sx, 0, 0))[1]
        tilt = math.atan2(nx.z, abs(nx.x))
        s.add("DoorF" + sd, text("POLITE", (x + sx * 0.004, yy, 0.655), 0.2, INK, rot=(R90 - tilt, 0, sx * R90), extrude=0.003))
        s.add("DoorF" + sd, text("to serve and apologise", (L.side(yy, 0.53, sx) + sx * 0.004, yy, 0.53), 0.052, INK, rot=(R90 - tilt, 0, sx * R90), extrude=0.003))
    s.add("BumperR", text("SORRY!", (0, L.end(0, 0.455, False) - 0.004, 0.455), 0.10, PLATE, rot=(R90, 0, 0), extrude=0.003))
    # a bar to push things out of the way with, gently
    y1 = L.y1 + 0.09
    for x in (-0.3, 0.3):
        s.add("BumperF", sweep([(x, L.y1 - 0.1, 0.36), (x, y1, 0.36), (x, y1, 0.66), (x, y1 - 0.04, 0.71)], 0.045, 0.05, BLACK))
    for zz in (0.40, 0.62):
        s.add("BumperF", tube([(-0.44, y1 - 0.05, zz), (-0.3, y1, zz), (0.3, y1, zz), (0.44, y1 - 0.05, zz)], 0.022, BLACK, n=8))


KINDS["car_police"] = dict(KINDS["car_sedan"], paint=POLICE, plate="PLS 111", plate_out=0.105, extras=[polite_things], wheels="steel", strip=None, handles=TRIM,
                           far_extras=[lambda s: [s.far_out.append(box((0.5, 0.18, 0.11), (sx * 0.28, -0.08, s.G.top(-0.08) + 0.11), m, bevel=0.0)) for sx, m in ((-1, SIREN_R), (1, SIREN_B))],
                                       lambda s: s.far_out.append(patch(s.Lc, -0.004, prism([(-1.0, 0.34), (0.86, 0.34), (0.86, 0.93), (-1.16, 0.93)], "x", -2, 2), PAINT2, "Far"))])

# --- a small, cheerful hatchback
KINDS["car"] = dict(
    L=3.66, W=1.70, wr=0.30, yf=1.16, yr=-1.17, plate="OOPS 1", lips="paint",
    body=dict(top=[(-1.83, 0.86), (-1.6, 0.935), (-1.0, 0.955), (0, 0.945), (0.75, 0.94), (1.2, 0.89), (1.6, 0.795), (1.83, 0.70)],
              bot=[(-1.83, 0.35), (-1.5, 0.25), (-0.9, 0.225), (1.0, 0.225), (1.5, 0.24), (1.83, 0.30)],
              wid=[(-1.83, 0.765), (-1.45, 0.83), (-1.12, 0.855), (-0.3, 0.83), (0.5, 0.83), (1.14, 0.855), (1.5, 0.815), (1.83, 0.735)],
              mid=0.60, low=0.92, high=[(-1.83, 0.93), (0, 0.95), (1.83, 0.90)], crown=[(-1.83, 0.02), (0.8, 0.06), (1.83, 0.05)],
              r=[(-1.83, 0.08), (0, 0.07), (1.4, 0.13), (1.83, 0.11)], nose=0.36, tail=0.28, nosev=0.15, tailv=0.12, bow=0.10, crease=(0.78, 0.01), step=0.12),
    glass=dict(y0=-1.78, y1=1.24, lean=0.33, inset=0.04, r=0.07, crown=0.035, bow=0.09, step=0.095,
               top=[(-1.78, 0.79), (-1.64, 1.0), (-1.38, 1.34), (-1.08, 1.48), (-0.5, 1.525), (0.0, 1.515), (0.30, 1.455), (0.93, 0.985), (1.24, 0.75)]),
    windows=dict(F=(1.05, 0.345), B=(-1.63, -1.30), side=[("F", -0.36, 0.74), ("Q", -1.17, -0.48)]),
    doors=[("F", -0.41, 0.80)],
    hood=(0.99, 1.68, 0.02, 0.09, 0.10),
    trunk=dict(kind="hatch", y=-1.12, pts=[(-0.53, 0.56), (0.53, 0.56), (0.60, 0.93), (0.51, 1.435), (-0.51, 1.435), (-0.60, 0.93)], floor=0.36, deep=-0.95),
    BumperF=dict(z=0.52, y=1.50, dark=0.33), BumperR=dict(z=0.53, y=-1.52, dark=0.36),
    lamps=[("Headlight", True, HEAD, ("round", 0.565, 0.665, 0.098)),
           ("Headlight", True, AMBER, ("poly", [(0.71, 0.60), (0.80, 0.60), (0.80, 0.66), (0.71, 0.66)], 0.02), dict(rim=0.006)),
           ("BumperF", True, HEAD, ("round", 0.60, 0.40, 0.038), dict(rim=0.02)),
           ("TailLight", False, TAILDARK, ("poly", [(0.585, 0.60), (0.80, 0.60), (0.80, 0.90), (0.63, 0.90)], 0.05)),
           ("TailLight", False, TAIL, ("poly", [(0.625, 0.78), (0.76, 0.78), (0.76, 0.875), (0.64, 0.875)], 0.03), dict(rim=0, d=0.006)),
           ("TailLight", False, AMBER, ("poly", [(0.615, 0.705), (0.76, 0.705), (0.76, 0.76), (0.622, 0.76)], 0.02), dict(rim=0, d=0.006)),
           ("TailLight", False, HEAD, ("poly", [(0.61, 0.63), (0.76, 0.63), (0.76, 0.685), (0.612, 0.685)], 0.02), dict(rim=0, d=0.006))],
    grilles=[dict(pts=[(-0.27, 0.60), (0.27, 0.60), (0.30, 0.665), (-0.30, 0.665)], bars=2, frame=0.009, r=0.03),
             dict(part="BumperF", pts=[(-0.40, 0.335), (0.40, 0.335), (0.46, 0.405), (-0.46, 0.405)], bars=2, barmat=TRIM)],
    badge=0.735, mirror=(0.64, 0.975), plates=(0.465, 0.70), plate_on="Trunk",
    inside=dict(floor=(-1.0, 0.95), dash=0.55, front=0.06, seat=0.52, rows=[(-0.62, 0.0, 1.12)], posts=[-0.42], x=0.35, w=0.47),
    strip=(-1.17, 0.74), flap=(-1.42, 0.80), exhaust=[0.42], wheels="cap", tyre=0.36, mouldings=[(-0.80, 0.80, 0.52, 0.035, TRIM)],
    extras=[lambda s: s.add("Antenna", tube([(0.0, -0.95, s.G.top(-0.95) + 0.02), (0.0, -1.12, s.G.top(-0.95) + 0.22)], 0.005, BLACK, n=5), cyl(0.018, 0.03, (0, -0.95, s.G.top(-0.95) + 0.035), BLACK, verts=10))],
)


def rails(y0, y1, inn=0.10, m=CHROME, t=0.03):
    def f(s):
        G = s.G
        for sx in (-1, 1):
            pts = []
            for i in range(9):
                y = y0 + (y1 - y0) * i / 8
                x = sx * (G.wid(y) * G.high(y) - inn)
                pts.append((x, y, G.top(y) + (0.015 if i in (0, 8) else 0.055)))
            s.add("RoofRails", sweep(pts, t, t * 0.8, m))
            for i in (2, 6):
                x, y, z = pts[i]
                s.add("RoofRails", box((t * 0.8, 0.07, 0.05), (x, y, z - 0.03), m, bevel=0.006, segments=1))
    return f


# --- a family van with a sliding door
KINDS["car_van"] = dict(
    L=4.56, W=1.88, wr=0.34, yf=1.42, yr=-1.42, plate="MOM BUS", lips="paint", rail=0.055, handle=0.12,
    body=dict(top=[(-2.28, 1.0), (-2.0, 1.035), (0, 1.02), (1.1, 1.0), (1.65, 0.925), (2.05, 0.80), (2.28, 0.70)],
              bot=[(-2.28, 0.35), (-1.9, 0.26), (-1.2, 0.225), (1.2, 0.225), (1.9, 0.24), (2.28, 0.30)],
              wid=[(-2.28, 0.89), (-1.5, 0.94), (0, 0.935), (1.3, 0.93), (1.9, 0.885), (2.28, 0.80)],
              mid=0.62, low=0.94, high=[(-2.28, 0.965), (0, 0.965), (2.28, 0.92)], crown=[(-2.28, 0.01), (1.2, 0.06), (2.28, 0.04)],
              r=[(-2.28, 0.06), (0, 0.06), (1.7, 0.11), (2.28, 0.09)], nose=0.34, tail=0.12, nosev=0.12, tailv=0.06, bow=0.09, crease=(0.84, 0.012), step=0.13),
    glass=dict(y0=-2.25, y1=1.86, lean=0.20, inset=0.03, r=0.08, crown=0.04, bow=0.05, step=0.12, tail=0.14, tailv=0.10,
               top=[(-2.25, 1.80), (-2.0, 1.85), (-1.0, 1.885), (0.2, 1.87), (0.68, 1.79), (1.42, 1.08), (1.86, 0.70)]),
    windows=dict(F=(1.60, 0.76), B=[(-0.60, 1.14), (0.60, 1.14), (0.55, 1.62), (-0.55, 1.62)], side=[("F", 0.17, 1.16), ("R", -0.94, 0.07), ("Q", -2.0, -1.06)]),
    doors=[("F", 0.12, 1.24), ("R", -1.0, 0.12)],
    hood=(1.50, 2.08, 0.02, 0.07, 0.11),
    trunk=dict(kind="gate", y=-2.02, pts=[(-0.68, 0.52), (0.68, 0.52), (0.70, 1.02), (0.63, 1.74), (-0.63, 1.74), (-0.70, 1.02)], floor=0.36, deep=-1.75),
    BumperF=dict(z=0.52, y=1.84, dark=0.35), BumperR=dict(z=0.50, y=-1.86, dark=0.36),
    lamps=[("Headlight", True, LAMPBACK, ("poly", [(0.43, 0.575), (0.95, 0.63), (0.95, 0.80), (0.60, 0.72)], 0.04),
            dict(deep=0.5, bulbs=[(0.575, 0.645, 0.044), (0.70, 0.675, 0.05)])),
           ("Headlight", True, AMBER, ("poly", [(0.835, 0.64), (0.95, 0.645), (0.95, 0.77), (0.835, 0.745)], 0.02), dict(rim=0, d=0.006, deep=0.5)),
           ("BumperF", True, HEAD, ("round", 0.66, 0.42, 0.04), dict(rim=0.02)),
           ("TailLight", False, TAILDARK, ("poly", [(0.735, 0.62), (0.96, 0.62), (0.96, 1.0), (0.745, 1.0)], 0.03), dict(deep=0.16)),
           ("TailLight", False, TAIL, ("poly", [(0.755, 0.84), (0.94, 0.84), (0.94, 0.975), (0.76, 0.975)], 0.02), dict(rim=0, d=0.006, deep=0.16)),
           ("TailLight", False, AMBER, ("poly", [(0.755, 0.74), (0.94, 0.74), (0.94, 0.82), (0.755, 0.82)], 0.015), dict(rim=0, d=0.006, deep=0.16)),
           ("TailLight", False, HEAD, ("poly", [(0.755, 0.645), (0.94, 0.645), (0.94, 0.72), (0.755, 0.72)], 0.015), dict(rim=0, d=0.006, deep=0.16))],
    grilles=[dict(pts=[(-0.36, 0.565), (0.36, 0.565), (0.42, 0.66), (-0.42, 0.66)], bars=3, frame=0.009),
             dict(part="BumperF", pts=[(-0.5, 0.335), (0.5, 0.335), (0.46, 0.42), (-0.46, 0.42)], bars=2, barmat=TRIM)],
    badge=0.615, mirror=(1.02, 1.05), plates=(0.465, 0.80), plate_on="Trunk",
    inside=dict(floor=(-2.0, 1.45), dash=1.02, front=0.50, seat=0.62, rows=[(-0.32, 0.0, 1.25), (-1.18, 0.0, 1.25)], posts=[0.12], x=0.40, h=0.66),
    strip=None, flap=(-1.95, 0.84), exhaust=[0.5], wheels="multi", mouldings=[(-1.0, 1.24, 0.50, 0.045, TRIM)],
    extras=[rails(-1.9, 0.35, 0.1),
            lambda s: [s.add("Body", patch(s.L, -0.002, prism([(-1.80, 0.875), (-1.02, 0.875), (-1.02, 0.895), (-1.80, 0.895)], "x", *sorted((sx * 0.4, sx * 1.5))), BLACK, "Track")) for sx in (1, -1)]],
)

KHAKI = mat("CarCanvas", "#7A7558", 0.95)


def spare_wheel(s):
    s.add("Trunk", spin([(0.0, 0.0), (0.33, 0.0), (0.36, 0.04), (0.36, 0.17), (0.33, 0.21), (0.0, 0.225)], KHAKI, axis="y", sx=-1.0, at=(0.0, s.L.y0 - 0.02, 0.84), steps=30))
    s.add("Trunk", text("GONE\nMOVIN'", (0, s.L.y0 - 0.247, 0.84), 0.12, PLATE, rot=(R90, 0, 0), extrude=0.003))


# --- for people who might, one day, leave the road
KINDS["car_suv"] = dict(
    L=4.62, W=1.92, wr=0.375, yf=1.42, yr=-1.36, plate="MUD 0", lips=True, lip_w=0.07, lip_out=0.02, rail=0.05, handle=0.12, tuck=0.13,
    body=dict(top=[(-2.31, 1.03), (-2.0, 1.065), (0, 1.055), (0.9, 1.045), (1.6, 1.01), (2.1, 0.94), (2.31, 0.86)],
              bot=[(-2.31, 0.46), (-1.95, 0.37), (-1.2, 0.33), (1.2, 0.33), (1.95, 0.36), (2.31, 0.44)],
              wid=[(-2.31, 0.90), (-1.4, 0.955), (0, 0.94), (1.4, 0.955), (1.95, 0.92), (2.31, 0.85)],
              mid=0.70, low=0.95, high=[(-2.31, 0.965), (0, 0.965), (2.31, 0.945)], crown=[(-2.31, 0.01), (1.0, 0.045), (2.31, 0.03)],
              r=[(-2.31, 0.06), (0, 0.06), (1.7, 0.09), (2.31, 0.08)], nose=0.24, tail=0.13, nosev=0.09, tailv=0.06, bow=0.07, crease=(0.89, 0.014), step=0.13),
    glass=dict(y0=-2.27, y1=1.42, lean=0.22, inset=0.03, r=0.075, crown=0.03, bow=0.05, step=0.12, tail=0.14, tailv=0.10,
               top=[(-2.27, 1.72), (-2.0, 1.775), (-1.0, 1.805), (0.0, 1.795), (0.34, 1.735), (1.02, 1.11), (1.42, 0.76)]),
    windows=dict(F=(1.17, 0.41), B=[(-0.62, 1.17), (0.62, 1.17), (0.56, 1.58), (-0.56, 1.58)], side=[("F", -0.09, 0.84), ("R", -0.92, -0.17), ("Q", -2.02, -1.04)]),
    doors=[("F", -0.13, 0.92), ("R", -0.98, -0.13)],
    hood=(1.12, 2.12, 0.02, 0.06, 0.09),
    trunk=dict(kind="gate", y=-2.05, pts=[(-0.70, 0.60), (0.70, 0.60), (0.72, 1.05), (0.64, 1.68), (-0.64, 1.68), (-0.72, 1.05)], floor=0.47, deep=-1.5),
    BumperF=dict(z=0.62, y=1.88, dark=0.56), BumperR=dict(z=0.59, y=-1.84, dark=0.55),
    lamps=[("Headlight", True, LAMPBACK, ("poly", [(0.52, 0.69), (0.93, 0.69), (0.93, 0.835), (0.52, 0.835)], 0.03),
            dict(deep=0.4, bulbs=[(0.635, 0.762, 0.06)])),
           ("Headlight", True, AMBER, ("poly", [(0.79, 0.70), (0.93, 0.70), (0.93, 0.825), (0.79, 0.825)], 0.02), dict(rim=0, d=0.006, deep=0.4)),
           ("BumperF", True, HEAD, ("round", 0.68, 0.52, 0.045), dict(rim=0.02)),
           ("TailLight", False, TAILDARK, ("poly", [(0.755, 0.72), (0.98, 0.72), (0.98, 1.03), (0.765, 1.03)], 0.03), dict(deep=0.16)),
           ("TailLight", False, TAIL, ("poly", [(0.775, 0.89), (0.96, 0.89), (0.96, 1.005), (0.78, 1.005)], 0.02), dict(rim=0, d=0.006, deep=0.16)),
           ("TailLight", False, AMBER, ("poly", [(0.775, 0.815), (0.96, 0.815), (0.96, 0.875), (0.775, 0.875)], 0.012), dict(rim=0, d=0.006, deep=0.16)),
           ("TailLight", False, HEAD, ("poly", [(0.775, 0.74), (0.96, 0.74), (0.96, 0.80), (0.775, 0.80)], 0.012), dict(rim=0, d=0.006, deep=0.16))],
    grilles=[dict(pts=[(-0.45, 0.685), (0.45, 0.685), (0.45, 0.85), (-0.45, 0.85)], bars=0, posts=8, frame=0.012),
             dict(part="BumperF", pts=[(-0.48, 0.47), (0.48, 0.47), (0.48, 0.545), (-0.48, 0.545)], bars=2, barmat=IRON)],
    mirror=(0.76, 1.09), plates=(0.59, 0.655), plate_on="Trunk", mirrormat=TRIM,
    inside=dict(floor=(-1.95, 1.05), dash=0.66, front=0.16, seat=0.66, rows=[(-0.62, 0.0, 1.28)], posts=[-0.13], x=0.40, h=0.64),
    strip=None, flap=(-1.80, 0.90), exhaust=[0.55], wheels="multi", tyre=0.38, tyre_w=0.245, handles=TRIM,
    mouldings=[(-0.98, 0.92, 0.47, 0.13, TRIM)],
    extras=[rails(-1.9, 0.0, 0.09, TRIM, 0.036), spare_wheel],
    far_extras=[lambda s: s.far_out.append(spin([(0.0, 0.0), (0.36, 0.04), (0.36, 0.17), (0.0, 0.225)], KHAKI, axis="y", sx=-1.0, at=(0.0, s.L.y0 - 0.02, 0.84), steps=12)),
                lambda s: s.far_out.append(patch(s.Lc, -0.006, prism([(-0.98, 0.47), (0.92, 0.47), (0.92, 0.6), (-0.98, 0.6)], "x", -2, 2), TRIM, "Far"))],
)


def pickup_bed(s):
    L = s.L
    y0, y1, w, z0 = L.y0 + 0.13, -0.56, 0.755, 0.70
    zt = L.top(-1.4) + 0.012
    b = []
    b.append(box((2 * w, y1 - y0, 0.02), (0, (y0 + y1) / 2, z0), BED, bevel=0.0))
    for i in range(11):
        b.append(box((0.05, y1 - y0 - 0.06, 0.014), (-w + 0.09 + i * (2 * w - 0.18) / 10, (y0 + y1) / 2, z0 + 0.016), BED, bevel=0.005, segments=1))
    for sx in (-1, 1):
        b.append(box((0.02, y1 - y0, zt - z0), (sx * w, (y0 + y1) / 2, (zt + z0) / 2), BED, bevel=0.0))
        b.append(box((0.2, 0.62, 0.24), (sx * (w - 0.09), s.yr, z0 + 0.12), BED, bevel=0.06, segments=2))
        # the rail along the top, with hooks for ropes
        b.append(sweep([(sx * (w + 0.035), y0 + 0.03, zt + 0.012), (sx * (w + 0.035), y1 - 0.03, zt + 0.012)], 0.09, 0.03, BED))
        for y in (y0 + 0.25, (y0 + y1) / 2, y1 - 0.25):
            b.append(tube([(sx * (w - 0.01), y - 0.04, zt - 0.04), (sx * (w - 0.035), y, zt - 0.055), (sx * (w - 0.01), y + 0.04, zt - 0.04)], 0.008, CHROME, n=6))
    b.append(box((2 * w, 0.02, zt - z0), (0, y1, (zt + z0) / 2), BED, bevel=0.0))
    s.add("BedLiner", *b)
    # somebody is moving house on their own: a mattress, a box, a lamp, a rope that won't hold
    mt = mat("Mattress", "#E9E3F5", 0.9)
    bx = mat("CarBox", "#C49A6C", 0.9)
    j = [box((1.28, 0.98, 0.19), (0.05, -1.05, z0 + 0.13), mt, bevel=0.06, rot=(0.0, 0.05, 0.08)),
         box((0.46, 0.42, 0.38), (-0.42, -1.95, z0 + 0.2), bx, bevel=0.008, segments=1, rot=(0, 0, 0.2)),
         box((0.4, 0.05, 0.004), (-0.42, -1.95, z0 + 0.392), PLATE, bevel=0.0, rot=(0, 0, 0.2)),
         box((0.4, 0.36, 0.3), (0.12, -2.0, z0 + 0.16), bx, bevel=0.008, segments=1, rot=(0, 0, -0.12)),
         spin([(0.1, 0.0), (0.09, 0.02), (0.016, 0.04), (0.016, 0.42), (0.0, 0.42)], CHROME, axis="z", at=(0.5, -1.8, z0 + 0.02), steps=16),
         spin([(0.17, 0.36), (0.1, 0.58), (0.095, 0.58), (0.165, 0.36)], mat("CarLampshade", "#F0C36A", 0.9), axis="z", at=(0.5, -1.8, z0 + 0.02), steps=18)]
    s.add("Junk", *j)


# --- a pickup truck: a cab, a bed, somebody's mattress
KINDS["car_pickup"] = dict(
    L=5.12, W=1.94, wr=0.385, yf=1.62, yr=-1.52, plate="HAUL IT", lips=True, lip_w=0.06, lip_out=0.022, rail=0.05, handle=0.12, tuck=0.13,
    body=dict(top=[(-2.56, 1.06), (-1.0, 1.06), (0.5, 1.055), (1.1, 1.04), (1.9, 1.005), (2.35, 0.94), (2.56, 0.87)],
              bot=[(-2.56, 0.48), (-2.1, 0.40), (1.8, 0.36), (2.56, 0.46)],
              wid=[(-2.56, 0.935), (-1.5, 0.965), (0, 0.945), (1.6, 0.965), (2.2, 0.93), (2.56, 0.87)],
              mid=0.70, low=0.95, high=[(-2.56, 0.97), (0, 0.965), (2.56, 0.945)], crown=[(-2.56, 0.0), (0.4, 0.01), (1.3, 0.05), (2.56, 0.03)],
              r=[(-2.56, 0.05), (0, 0.055), (1.9, 0.09), (2.56, 0.08)], nose=0.2, tail=0.08, nosev=0.08, tailv=0.05, bow=0.05, crease=(0.90, 0.014), step=0.14, bow_pow=4.0),
    glass=dict(y0=-0.62, y1=1.62, lean=0.20, inset=0.04, r=0.075, crown=0.03, bow=0.04, step=0.11, tail=0.10, tailv=0.08,
               top=[(-0.62, 1.73), (-0.4, 1.775), (0.1, 1.785), (0.46, 1.725), (1.2, 1.09), (1.62, 0.74)]),
    windows=dict(F=(1.37, 0.53), B=[(-0.56, 1.16), (0.56, 1.16), (0.50, 1.57), (-0.50, 1.57)], side=[("F", -0.17, 1.0), ("Q", -0.50, -0.25)]),
    doors=[("F", -0.21, 1.07)],
    hood=(1.30, 2.36, 0.02, 0.05, 0.08),
    BumperF=dict(bar=0.57, h=0.17, round=0.30), BumperR=dict(bar=0.55, h=0.15, round=0.14),
    lamps=[("Headlight", True, LAMPBACK, ("poly", [(0.60, 0.70), (0.93, 0.70), (0.93, 0.86), (0.60, 0.86)], 0.025),
            dict(deep=0.3, bulbs=[(0.70, 0.78, 0.062)])),
           ("Headlight", True, AMBER, ("poly", [(0.60, 0.655), (0.93, 0.655), (0.93, 0.69), (0.60, 0.69)], 0.01), dict(rim=0.006, deep=0.3)),
           ("TailLight", False, TAILDARK, ("poly", [(0.80, 0.70), (0.98, 0.70), (0.98, 1.0), (0.80, 1.0)], 0.02), dict(deep=0.14)),
           ("TailLight", False, TAIL, ("poly", [(0.815, 0.87), (0.96, 0.87), (0.96, 0.985), (0.815, 0.985)], 0.012), dict(rim=0, d=0.006, deep=0.14)),
           ("TailLight", False, AMBER, ("poly", [(0.815, 0.795), (0.96, 0.795), (0.96, 0.855), (0.815, 0.855)], 0.01), dict(rim=0, d=0.006, deep=0.14)),
           ("TailLight", False, HEAD, ("poly", [(0.815, 0.715), (0.96, 0.715), (0.96, 0.78), (0.815, 0.78)], 0.01), dict(rim=0, d=0.006, deep=0.14))],
    grilles=[dict(pts=[(-0.55, 0.67), (0.55, 0.67), (0.55, 0.865), (-0.55, 0.865)], bars=4, bar_h=0.022, frame=0.014)],
    badge=0.77, mirror=(0.88, 1.10), plates=(0.57, 0.55), plate_on="BumperR", plate_out=0.115, mirrormat=TRIM,
    inside=dict(floor=(-0.5, 1.25), dash=0.84, front=0.32, seat=0.70, rows=[], x=0.40, h=0.64),
    strip=None, flap=(-2.10, 0.92), exhaust=[0.6], wheels="off", tyre=0.42, tyre_w=0.25, handles=CHROME,
    mouldings=[(-0.95, 1.07, 0.56, 0.05, CHROME)],
    bed=(-2.40, -0.56, 0.755),
    extras=[pickup_bed],
    far_extras=[lambda s: s.far_out.append(patch(s.Lc, -0.006, prism([(-0.755, -2.42), (0.755, -2.42), (0.755, -0.6), (-0.755, -0.6)], "z", 0.9, 1.3), BED, "Far")),
                lambda s: s.far_out.append(box((1.1, 0.9, 0.1), (0.05, -1.05, 1.1), mat("Mattress", "#E9E3F5", 0.9), bevel=0.0))],
)

PEARL = mat("CarStripe", "#F4F1EA", 0.3, 0.1)


def wing(s):
    L = s.L
    y = L.y0 + 0.24
    z = L.over(0, y) + 0.2
    pts = [(-0.86, y - 0.02, z - 0.01), (-0.5, y, z + 0.012), (0, y + 0.01, z + 0.02), (0.5, y, z + 0.012), (0.86, y - 0.02, z - 0.01)]
    s.add("Spoiler", sweep(pts, 0.27, 0.024, s.paint, bev=0.45))
    for sx in (-1, 1):
        s.add("Spoiler", box((0.02, 0.32, 0.12), (sx * 0.87, y - 0.01, z - 0.01), s.paint, bevel=0.008, segments=2),
              box((0.028, 0.16, 0.2), (sx * 0.5, y + 0.03, z - 0.1), TRIM, bevel=0.008, segments=1))
    # fins under the tail
    for i in range(5):
        s.add("BumperR", box((0.014, 0.22, 0.1), (-0.32 + i * 0.16, L.y0 + 0.14, L.bot(L.y0 + 0.1) + 0.02), TRIM, bevel=0.0))


# --- low, loud, on somebody's third lease
KINDS["car_sport"] = dict(
    L=4.42, W=1.96, wr=0.335, yf=1.38, yr=-1.30, plate="VROOM", lips="paint", lip_w=0.02, lip_out=0.004, handle=0.085, tuck=0.125, sill=0.015, rail=0.03,
    body=dict(top=[(-2.21, 0.80), (-1.9, 0.845), (-1.3, 0.86), (-0.4, 0.80), (0.6, 0.775), (1.35, 0.765), (1.9, 0.62), (2.21, 0.49)],
              bot=[(-2.21, 0.28), (-1.8, 0.17), (-1.0, 0.145), (1.2, 0.145), (1.9, 0.15), (2.21, 0.19)],
              wid=[(-2.21, 0.88), (-1.7, 0.955), (-1.25, 0.98), (-0.4, 0.925), (0.4, 0.915), (1.35, 0.965), (1.85, 0.925), (2.21, 0.80)],
              mid=[(-2.21, 0.52), (0, 0.45), (2.21, 0.40)], low=0.92, high=[(-2.21, 0.92), (-1.2, 0.90), (0, 0.93), (1.4, 0.90), (2.21, 0.90)],
              crown=[(-2.21, 0.03), (-1.2, 0.02), (0.8, 0.02), (1.4, 0.0), (2.21, 0.03)],
              r=[(-2.21, 0.08), (0, 0.07), (1.4, 0.12), (2.21, 0.08)], nose=0.42, tail=0.26, nosev=0.10, tailv=0.10, bow=0.13, crease=(lambda y: 0.60 - 0.04 * y, 0.02), step=0.115),
    glass=dict(y0=-1.98, y1=1.36, lean=0.46, inset=0.09, r=0.06, crown=0.035, bow=0.12, step=0.1,
               top=[(-1.98, 0.70), (-1.62, 0.87), (-0.95, 1.105), (-0.4, 1.195), (0.0, 1.185), (0.22, 1.145), (0.95, 0.80), (1.36, 0.58)]),
    windows=dict(F=(1.14, 0.27), B=(-1.58, -0.72), side=[("F", -0.50, 0.60), ("Q", -1.02, -0.60)]),
    doors=[("F", -0.55, 0.68, dict(sill=0.10))],
    hood=(1.02, 1.98, 0.03, 0.10, 0.11),
    trunk=dict(kind="lid", y=-1.70, z=0.56, x=0.60, deep=-1.2, floor=0.27),
    BumperF=dict(z=0.40, y=1.80, dark=0.20), BumperR=dict(z=0.50, y=-1.72, dark=0.36),
    lamps=[("Headlight", True, LAMPBACK, ("poly", [(0.45, 0.445), (0.88, 0.50), (0.88, 0.585), (0.62, 0.53)], 0.02),
            dict(deep=0.46, bulbs=[(0.60, 0.486, 0.026), (0.68, 0.505, 0.03)])),
           ("BumperF", True, LAMPBACK, ("poly", [(0.62, 0.25), (0.86, 0.25), (0.86, 0.33), (0.58, 0.33)], 0.02), dict(rim=0.01, bulbs=[(0.68, 0.29, 0.022, AMBER)])),
           ("TailLight", False, TAILDARK, ("poly", [(0.30, 0.655), (0.95, 0.635), (0.95, 0.735), (0.34, 0.72)], 0.02)),
           ("TailLight", False, TAIL, ("poly", [(0.36, 0.672), (0.93, 0.655), (0.93, 0.69), (0.37, 0.70)], 0.01), dict(rim=0, d=0.006)),
           ("BumperR", False, HEAD, ("poly", [(0.60, 0.40), (0.74, 0.40), (0.74, 0.425), (0.60, 0.425)], 0.008), dict(rim=0.006))],
    grilles=[dict(part="BumperF", pts=[(-0.42, 0.215), (0.42, 0.215), (0.52, 0.36), (-0.52, 0.36)], bars=5, barmat=TRIM, r=0.03)],
    badge=0.45, mirror=(0.50, 0.83), plates=(0.385, 0.60), plate_on="Trunk", handles=TRIM,
    inside=dict(floor=(-0.95, 0.95), dash=0.44, front=-0.06, seat=0.34, rows=[], x=0.38, h=0.58, w=0.5, shelf=(-1.45, -0.78)),
    strip=None, flap=(-1.62, 0.74), exhaust=[0.42, 0.54, -0.42, -0.54], wheels="sport", tyre=0.24, tyre_w=0.25,
    extras=[wing],
    far_extras=[lambda s: s.far_out.append(box((1.74, 0.27, 0.03), (0, s.L.y0 + 0.24, s.L.over(0, s.L.y0 + 0.24) + 0.2), s.paint, bevel=0.0))],
)


def racing_stripes(s):
    """Two white stripes over everything, front to back."""
    for part in ("Hood", "Roof", "Trunk", "Body"):
        objs = s.parts.get(part, []) + ([s.house] if part == "Roof" else []) + ([s.body] if part == "Body" else [])
        for o in objs:
            if o is None or o.type != "MESH" or s.paint.name not in [m.name for m in o.data.materials]:
                continue
            ix = [m.name for m in o.data.materials].index(s.paint.name)
            planes = [((x, 0, 0), (1, 0, 0)) for x in (-0.30, -0.09, 0.09, 0.30)]
            bm = bmesh.new()
            bm.from_mesh(o.data)
            for co, no in planes:
                bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=co, plane_no=no)
            mats = [m.name for m in o.data.materials]
            if PEARL.name not in mats:
                o.data.materials.append(PEARL)
                mats.append(PEARL.name)
            for f in bm.faces:
                c = f.calc_center_median()
                if f.material_index == ix and 0.09 < abs(c.x) < 0.30 and f.normal.z > 0.15 and c.z > 0.8:
                    f.material_index = mats.index(PEARL.name)
            bm.to_mesh(o.data)
            bm.free()


# --- a big old coupe with an even bigger engine
KINDS["car_muscle"] = dict(
    L=4.86, W=1.90, wr=0.345, yf=1.52, yr=-1.36, plate="BIG BLK", lips=False, handle=0.10, rail=0.04,
    body=dict(top=[(-2.43, 0.93), (-2.1, 0.955), (-1.4, 0.965), (-0.6, 0.915), (0.6, 0.905), (1.6, 0.89), (2.2, 0.85), (2.43, 0.82)],
              bot=[(-2.43, 0.40), (-2.0, 0.28), (-1.0, 0.235), (1.4, 0.235), (2.1, 0.27), (2.43, 0.38)],
              wid=[(-2.43, 0.89), (-1.9, 0.93), (-1.35, 0.95), (-0.5, 0.905), (0.5, 0.905), (1.5, 0.94), (2.1, 0.92), (2.43, 0.87)],
              mid=0.62, low=0.93, high=[(-2.43, 0.95), (0, 0.955), (2.43, 0.95)], crown=[(-2.43, 0.01), (0.9, 0.035), (2.43, 0.02)],
              r=[(-2.43, 0.05), (0, 0.055), (2.43, 0.05)], nose=0.10, tail=0.09, nosev=0.06, tailv=0.06, bow=0.05, crease=(0.74, 0.02), step=0.13, bow_pow=3.0),
    glass=dict(y0=-1.92, y1=1.18, lean=0.38, inset=0.07, r=0.06, crown=0.03, bow=0.08, step=0.1,
               top=[(-1.92, 0.70), (-1.55, 0.945), (-1.05, 1.235), (-0.6, 1.335), (-0.1, 1.35), (0.16, 1.30), (0.82, 0.93), (1.18, 0.72)]),
    windows=dict(F=(0.97, 0.21), B=(-1.52, -0.90), side=[("F", -0.52, 0.60), ("Q", -1.02, -0.62)]),
    doors=[("F", -0.58, 0.68)],
    hood=(0.90, 2.33, 0.012, 0.03, 0.09),
    trunk=dict(kind="lid", y=-1.66, z=0.72, x=0.68, deep=-1.1, floor=0.37),
    BumperF=dict(bar=0.50, h=0.12, round=0.26), BumperR=dict(bar=0.52, h=0.12, round=0.26),
    lamps=[("Headlight", True, HEAD, ("round", 0.72, 0.70, 0.082)),
           ("Headlight", True, HEAD, ("round", 0.53, 0.70, 0.068)),
           ("Headlight", True, AMBER, ("poly", [(0.62, 0.40), (0.80, 0.40), (0.80, 0.435), (0.62, 0.435)], 0.012), dict(rim=0.006)),
           ("TailLight", False, TAILDARK, ("poly", [(0.10, 0.61), (0.84, 0.61), (0.84, 0.70), (0.10, 0.70)], 0.015)),
           ("TailLight", False, TAIL, ("poly", [(0.34, 0.625), (0.55, 0.625), (0.55, 0.685), (0.34, 0.685)], 0.01), dict(rim=0, d=0.006)),
           ("TailLight", False, TAIL, ("poly", [(0.59, 0.625), (0.81, 0.625), (0.81, 0.685), (0.59, 0.685)], 0.01), dict(rim=0, d=0.006)),
           ("TailLight", False, HEAD, ("poly", [(0.18, 0.63), (0.30, 0.63), (0.30, 0.68), (0.18, 0.68)], 0.01), dict(rim=0, d=0.006))],
    grilles=[dict(pts=[(-0.84, 0.595), (0.84, 0.595), (0.84, 0.80), (-0.84, 0.80)], bars=5, barmat=TRIM, frame=0.010, r=0.03)],
    mirror=(0.52, 0.945), plates=(0.50, 0.52), plate_out=0.118, mirrormat=CHROME,
    inside=dict(floor=(-1.1, 0.9), dash=0.46, front=-0.02, seat=0.48, rows=[(-0.72, 0.0, 1.15)], x=0.38, h=0.5, shelf=(-1.45, -1.12)),
    strip=(-1.02, 0.60), flap=None, exhaust=[0.52, -0.52], pipe=0.04, wheels="muscle", tyre=0.36, tyre_w=0.25,
    extras=[racing_stripes,
            lambda s: s.add("Hood", box((0.44, 0.62, 0.075), (0, 1.62, s.L.over(0, 1.62) + 0.02), s.paint, bevel=0.03, segments=3), box((0.36, 0.02, 0.035), (0, 1.932, s.L.over(0, 1.62) + 0.018), BLACK, bevel=0.0))],
    far_extras=[lambda s: [s.far_out.append(patch(q, -0.005, prism([(sx * 0.09, -2.3), (sx * 0.30, -2.3), (sx * 0.30, 2.3), (sx * 0.09, 2.3)], "z", 0.8, 2.0), PEARL, "Far")) for sx in (1, -1) for q in (s.Lc, s.Gc)]],
)


def woodwork(s):
    """Real imitation wood along the sides."""
    L = s.L
    for sx, sd in ((1, "R"), (-1, "L")):
        lo, hi = sorted((sx * 0.4, sx * 1.5))
        for part, y0, y1 in s.along_doors(-2.0, 1.02, sd, "Body"):
            c = prism([(y0, 0.40), (y1, 0.40), (y1, 0.80), (y0, 0.80)], "x", lo, hi)
            for y in (s.yf, s.yr):
                cut(c, prism([(y + (s.wr + 0.09) * math.cos(2 * math.pi * i / 24), s.wr + (s.wr + 0.09) * math.sin(2 * math.pi * i / 24)) for i in range(24)], "x", lo - 0.1, hi + 0.1))
            s.add(part, patch(L, -0.0025, c, WOODY, "Wood"))
            for z in (0.805, 0.395):
                a, b = y0, y1
                for y in (s.yf, s.yr):
                    if z < 0.6 and b > y - s.wr - 0.09 and a < y + s.wr + 0.09:
                        if a < y - s.wr - 0.09:
                            b = y - s.wr - 0.09
                        elif b > y + s.wr + 0.09:
                            a = y + s.wr + 0.09
                        else:
                            b = a
                if b - a > 0.06:
                    s.add(part, sweep([(L.side(a + (b - a) * i / 6, z, sx) + sx * 0.004, a + (b - a) * i / 6, z) for i in range(7)], 0.016, 0.028, mat("CarWoodLight", "#D9B27C", 0.5), bev=0.0))


# --- a station wagon for a family with opinions about camping
_wag = KINDS["car_sedan"]
KINDS["car_wagon"] = dict(
    _wag, plate="ARE WE", lips="paint", wheels="cap", tyre=0.36,
    body=dict(_wag["body"], top=[(-2.25, 0.955), (-2.0, 0.97), (-1.5, 0.975), (-0.4, 0.955), (0.9, 0.925), (1.5, 0.865), (2.0, 0.765), (2.25, 0.69)], tail=0.14, tailv=0.06),
    glass=dict(y0=-2.20, y1=1.32, lean=0.33, inset=0.045, r=0.065, crown=0.03, bow=0.07, step=0.11, tail=0.10, tailv=0.08,
               top=[(-2.20, 1.28), (-1.95, 1.40), (-1.4, 1.475), (-0.6, 1.50), (-0.05, 1.49), (0.30, 1.435), (1.0, 0.97), (1.32, 0.75)]),
    windows=dict(F=(1.12, 0.36), B=[(-0.60, 1.04), (0.60, 1.04), (0.53, 1.27), (-0.53, 1.27)], side=[("F", -0.21, 0.80), ("R", -1.10, -0.29), ("Q", -2.03, -1.22)]),
    trunk=dict(kind="gate", y=-1.98, pts=[(-0.60, 0.585), (0.60, 0.585), (0.66, 0.97), (0.585, 1.335), (-0.585, 1.335), (-0.66, 0.97)], floor=0.40, deep=-1.35),
    BumperR=dict(z=0.555, y=-1.73, dark=0.36), plates=(0.445, 0.72),
    lamps=[l for l in _wag["lamps"] if l[0] != "TailLight"] + [
        ("TailLight", False, TAILDARK, ("poly", [(0.655, 0.60), (0.93, 0.60), (0.93, 0.93), (0.70, 0.93)], 0.03), dict(deep=0.2)),
        ("TailLight", False, TAIL, ("poly", [(0.70, 0.80), (0.91, 0.80), (0.91, 0.905), (0.715, 0.905)], 0.02), dict(rim=0, d=0.006, deep=0.2)),
        ("TailLight", False, AMBER, ("poly", [(0.69, 0.715), (0.91, 0.715), (0.91, 0.78), (0.695, 0.78)], 0.015), dict(rim=0, d=0.006, deep=0.2)),
        ("TailLight", False, HEAD, ("poly", [(0.68, 0.63), (0.91, 0.63), (0.91, 0.695), (0.685, 0.695)], 0.015), dict(rim=0, d=0.006, deep=0.2))],
    inside=dict(floor=(-2.0, 1.0), dash=0.60, front=0.12, seat=0.50, rows=[(-0.60, 0.0, 1.2)], posts=[-0.25]),
    strip=(-2.03, 0.80), flap=None, extras=[rails(-1.85, -0.1, 0.09), woodwork],
    far_extras=[lambda s: s.far_out.append(patch(s.Lc, -0.004, prism([(-2.0, 0.42), (1.02, 0.42), (1.02, 0.80), (-2.0, 0.80)], "x", -2, 2), WOODY, "Far"))],
)

# --- the same sedan, and then some more of it
def stretched(pts, cut_at, by):
    return [(y + (by / 2 if y > cut_at else -by / 2), v) for y, v in pts]


_S = 3.0   # how much longer
def _st(y):
    return y + (_S / 2 if y > -0.25 else -_S / 2)


_b = KINDS["car_sedan"]
KINDS["car_limo"] = dict(
    _b, L=4.5 + _S, plate="SO LONG", yf=_st(1.40), yr=_st(-1.32),
    body=dict(_b["body"], **{q: stretched(_b["body"][q], -0.25, _S) for q in ("top", "bot", "wid", "high", "crown", "r")}, crease=(0.80, 0.012), bow_pow=7.0),
    glass=dict(_b["glass"], y0=_st(-1.95), y1=_st(1.32), top=stretched(_b["glass"]["top"], -0.25, _S), bow_pow=6.0),
    windows=dict(F=(_st(1.12), _st(0.36)), B=(_st(-1.54), _st(-0.87)),
                 side=[("F", _st(-0.21), _st(0.80)), ("Q", -0.10, _st(-0.24) - 0.05), ("P", -1.62, -0.18), ("R", _st(-1.10), _st(-0.29) - 0.02)]),
    doors=[("F", _st(-0.249), _st(0.86)), ("R", _st(-1.17), _st(-0.251))],
    hood=(_st(1.05), _st(2.06), 0.015),
    trunk=dict(kind="lid", y=_st(-1.62), z=0.585, x=0.62, deep=_st(-1.0), floor=0.36),
    BumperF=dict(z=0.505, y=_st(1.80), dark=0.33), BumperR=dict(z=0.555, y=_st(-1.73), dark=0.36),
    mirror=(_st(0.70), 0.97),
    inside=dict(floor=(_st(-1.15), _st(1.0)), dash=_st(0.60), front=_st(0.12), seat=0.50,
                rows=[(_st(-0.60), 0.0, 1.25), (0.78, 0.0, 1.25), (-0.35, 0.0, 1.25)], posts=[_st(-0.249), _st(-0.251), -0.14], shelf=(_st(-1.5), _st(-1.08))),
    strip=(_st(-1.12), _st(0.80)), flap=(_st(-1.62), 0.80), wheels="multi",
    extras=[lambda s: s.add("Antenna", tube([(0.5, _st(-1.75), s.L.top(_st(-1.75))), (0.5, _st(-1.80), s.L.top(_st(-1.75)) + 0.12), (0.42, _st(-1.80), s.L.top(_st(-1.75)) + 0.16), (0.5, _st(-1.80), s.L.top(_st(-1.75)) + 0.2)], 0.005, CHROME, n=5))],
)


if __name__ == "__main__":
    only = [n for n in os.environ.get("ONLY", "").split(",") if n]
    for kind in only or KINDS:
        import time
        t = time.time()
        c = Car(kind, KINDS[kind])
        c.build()
        save(kind, c.far(), c.notes())
        print("CAR %s took %.1f s" % (kind, time.time() - t))
